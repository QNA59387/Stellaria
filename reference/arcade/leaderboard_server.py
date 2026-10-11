"""Shared event leaderboard. Run behind HTTPS with persistent /data storage."""
import hmac
import json
import math
import os
import sqlite3
import threading
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path


def create_server(address, database, token):
    if not token or len(token) < 24:
        raise ValueError('LEADERBOARD_TOKEN must contain at least 24 characters')
    db = sqlite3.connect(database, check_same_thread=False)
    db.execute('PRAGMA journal_mode=WAL')
    db.execute('CREATE TABLE IF NOT EXISTS scores (event TEXT, id TEXT, name TEXT, score INTEGER, time REAL, level INTEGER NOT NULL DEFAULT 0, date TEXT, PRIMARY KEY(event,id))')
    if 'level' not in {r[1] for r in db.execute('PRAGMA table_info(scores)')}:
        db.execute('ALTER TABLE scores ADD COLUMN level INTEGER NOT NULL DEFAULT 0')
    db.commit()
    lock = threading.Lock()

    class Handler(BaseHTTPRequestHandler):
        def setup(self):
            super().setup()
            self.connection.settimeout(8)

        def log_message(self, *args):
            pass

        def reply(self, status, payload):
            data = json.dumps(payload, ensure_ascii=False).encode('utf-8')
            self.send_response(status)
            self.send_header('Content-Type', 'application/json; charset=utf-8')
            self.send_header('Content-Length', str(len(data)))
            self.send_header('Cache-Control', 'no-store')
            self.end_headers()
            self.wfile.write(data)

        def event(self):
            supplied = self.headers.get('Authorization', '').encode('utf-8')
            if not hmac.compare_digest(supplied, ('Bearer ' + token).encode('utf-8')):
                self.reply(401, {'error': 'Unauthorized'})
                return None
            event = self.headers.get('X-Event-ID', '')
            if not event or len(event) > 80:
                self.reply(400, {'error': 'Invalid event'})
                return None
            return event

        def do_GET(self):
            if self.path == '/health':
                return self.reply(200, {'ok': True})
            if self.path != '/scores':
                return self.reply(404, {'error': 'Not found'})
            event = self.event()
            if event is None:
                return
            with lock:
                rows = db.execute('SELECT id,name,score,time,level,date FROM scores WHERE event=? ORDER BY score DESC,time,date,id LIMIT 1000', (event,)).fetchall()
            self.reply(200, {'rows': [dict(zip(('id','name','score','time','level','date'), row)) for row in rows]})

        def do_POST(self):
            if self.path != '/scores':
                return self.reply(404, {'error': 'Not found'})
            event = self.event()
            if event is None:
                return
            try:
                size = int(self.headers.get('Content-Length', '0'))
                if not 0 < size <= 4096:
                    raise ValueError()
                row = json.loads(self.rfile.read(size))
                uid, name, score, elapsed = (row[k] for k in ('id','name','score','time'))
                level = row.get('level',0)
                if not isinstance(uid, str) or not 0 < len(uid) <= 100:
                    raise ValueError()
                if not isinstance(name, str) or not name.isprintable():
                    raise ValueError()
                if type(score) is not int or not 0 <= score <= 10**15:
                    raise ValueError()
                if type(elapsed) not in (int, float) or not math.isfinite(elapsed) or not 0 <= elapsed <= 86400:
                    raise ValueError()
                if type(level) is not int or not 0 <= level <= 100000:
                    raise ValueError()
                with lock, db:
                    db.execute('INSERT OR IGNORE INTO scores(event,id,name,score,time,level,date) VALUES (?,?,?,?,?,?,?)', (event, uid, name.strip()[:24] or 'PLAYER', score, elapsed, level, datetime.now(timezone.utc).isoformat()))
                self.reply(200, {'id': uid, 'saved': True})
            except (ValueError, TypeError, KeyError):
                self.reply(400, {'error': 'Invalid score'})

    server = ThreadingHTTPServer(address, Handler)
    server.daemon_threads = True
    server.database = db
    return server


if __name__ == '__main__':
    path = Path(os.environ.get('LEADERBOARD_DB', '/data/leaderboard.sqlite3'))
    path.parent.mkdir(parents=True, exist_ok=True)
    server = create_server(('0.0.0.0', int(os.environ.get('PORT', '8080'))), str(path), os.environ.get('LEADERBOARD_TOKEN', ''))
    print('Leaderboard listening on port', server.server_port, flush=True)
    try:
        server.serve_forever()
    finally:
        server.server_close()
        server.database.close()
