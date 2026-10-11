"""Background leaderboard sync; disk outbox survives offline play and restarts."""
import hashlib
import json
import math
import os
import threading
from urllib.request import Request, urlopen
from urllib.parse import urlsplit
from storage import Scores

DETAIL_FIELDS = ('level','damage','kills','healed','legendary','mythic','divine','max_combo','rush_kills','chests_opened','high_cards','powers_collected','mid_boss_time','final_boss_time','badges','badge_orders')
TIME_FIELDS = ('started_at','ended_at')

def preserve_details(row, fallback):
    """Keep richer local/cache metadata when an older server returns blank columns."""
    result = dict(row)
    if fallback:
        for key in DETAIL_FIELDS:
            if not result.get(key) and fallback.get(key): result[key] = fallback[key]
        for key in TIME_FIELDS:
            if not result.get(key) and fallback.get(key): result[key] = fallback[key]
    return result


def write_json(path, value):
    temp = path.with_suffix('.tmp')
    with temp.open('w', encoding='utf-8') as f:
        json.dump(value, f, ensure_ascii=False)
        f.flush()
        os.fsync(f.fileno())
    os.replace(temp, path)


def valid_rows(rows):
    if not isinstance(rows, list):
        raise ValueError('Invalid rows')
    for r in rows:
        if not isinstance(r, dict) or not all(isinstance(r.get(k), str) for k in ('id','name','date')):
            raise ValueError('Invalid row')
        if type(r.get('score')) is not int or r['score'] < 0 or type(r.get('time')) not in (int,float) or not math.isfinite(r['time']) or r['time'] < 0:
            raise ValueError('Invalid values')
        if type(r.get('level',0)) is not int or r.get('level',0)<0:
            raise ValueError('Invalid level')
        r.setdefault('level',0)
        for key in ('damage','kills','healed','legendary','mythic','divine','max_combo','rush_kills','chests_opened','high_cards','powers_collected'):r.setdefault(key,0)
        for key in ('mid_boss_time','final_boss_time'):r.setdefault(key,None)
        for key in ('badges','badge_orders'):
            if isinstance(r.get(key),str):
                try:r[key]=json.loads(r[key])
                except (ValueError,TypeError):r[key]={}
            if not isinstance(r.get(key),dict):r[key]={}
        for key in ('started_at','ended_at'):r.setdefault(key,'')
    return rows


class SharedScores(Scores):
    def __init__(self, path):
        super().__init__(path)
        self.enabled = False
        self.status = '이 컴퓨터 기록 · 공유 서버 미설정'
        self.version = 0
        self.lock = threading.RLock()
        self.wake = threading.Event()
        self.stopped = False
        self.refresh_requested = False
        self.remote = []
        self.pending = {}
        config_path = self.path.parent / 'leaderboard.json'
        if not config_path.exists():
            return
        try:
            self.config = json.loads(config_path.read_text(encoding='utf-8-sig'))
            if not all(isinstance(self.config.get(k), str) and self.config[k] for k in ('url','event','token')):
                raise ValueError()
            if not self.config['event'].isascii() or len(self.config['event'])>80 or not self.config['token'].isascii():
                raise ValueError()
            url = urlsplit(self.config['url'])
            if url.scheme != 'https' and not (url.scheme == 'http' and url.hostname in ('127.0.0.1','localhost')):
                raise ValueError()
            namespace = hashlib.sha256((self.config['url']+'|'+self.config['event']).encode()).hexdigest()[:16]
            self.outbox = self.path.parent / ('score-outbox-'+namespace+'.json')
            self.cache = self.path.parent / ('score-cache-'+namespace+'.json')
            if self.outbox.exists():
                rows = valid_rows(json.loads(self.outbox.read_text(encoding='utf-8')))
                self.pending = {r['id']:r for r in rows}
            if self.cache.exists():
                try:
                    self.remote = valid_rows(json.loads(self.cache.read_text(encoding='utf-8')))
                except (ValueError, OSError):
                    self.remote = []
        except (ValueError, OSError, AttributeError):
            self.status = '공유 설정 또는 전송 대기 파일 오류 · 원본 보존'
            return
        self.enabled = True
        self.status = '공유 서버 연결 중'
        self.worker = threading.Thread(target=self.sync, daemon=True)
        self.worker.start()

    def refresh(self):
        """Fetch the shared ranking once (called when a run ends)."""
        if not self.enabled:
            return
        with self.lock:
            self.refresh_requested = True
        self.wake.set()

    def load(self):
        if not self.enabled:
            return super().load()
        local = {r['id']:r for r in super().load()}
        with self.lock:
            rows = {r['id']:preserve_details(r,local.get(r['id'])) for r in self.remote}
            rows.update(self.pending)
        return sorted(rows.values(), key=lambda r:(-r['score'],r['time'],r['date'],r['id']))

    def save(self, name, score, elapsed, run_id, build):
        local = Scores(self.path)
        rows = local.save(name, score, elapsed, run_id, build)
        self.warning = local.warning
        if not self.enabled:
            return rows
        row = next(r for r in rows if r['id'] == run_id)
        fields=('id','name','score','time','level','date','started_at','ended_at','damage','kills','healed','legendary','mythic','divine','max_combo','rush_kills','chests_opened','high_cards','powers_collected','mid_boss_time','final_boss_time','badges','badge_orders')
        row = {k:row.get(k,0 if k not in ('id','name','date','started_at','ended_at') else '') for k in fields}
        with self.lock:
            self.pending[run_id] = row
            write_json(self.outbox, list(self.pending.values()))
            self.status = '기록 보관 완료 · 공유 전송 대기'
            self.version += 1
        self.wake.set()
        return self.load()

    def request(self, row=None, method=None):
        data = None if row is None else json.dumps(row).encode('utf-8')
        req = Request(self.config['url'].rstrip('/')+'/scores', data=data, method=method,headers={
            'Authorization':'Bearer '+self.config['token'],
            'X-Event-ID':self.config['event'],
            'Content-Type':'application/json',
            'User-Agent':'Stellaria/30 leaderboard-client'
        })
        with urlopen(req, timeout=4) as response:
            return json.load(response)

    def admin_update(self,row,name=None,delete=False):
        payload=dict(row)
        if name is not None:payload['name']=name.strip()[:24]
        if not delete and not payload['name']:raise ValueError('이름을 입력해주세요.')
        result=self.request(payload,'DELETE' if delete else 'PATCH') if self.enabled else {'id':row['id'],'deleted' if delete else 'updated':True}
        if result.get('id')!=row['id'] or result.get('deleted' if delete else 'updated') is not True:
            raise ValueError('서버가 변경을 확인하지 않았습니다.')
        with self.lock:
            local=Scores(self.path).load()
            if delete:local=[r for r in local if r.get('id')!=row['id']]
            else:
                for r in local:
                    if r.get('id')==row['id']:r['name']=payload['name']
            write_json(self.path,local)
            if row['id'] in self.pending:
                if delete:del self.pending[row['id']]
                else:self.pending[row['id']]['name']=payload['name']
                if self.enabled:write_json(self.outbox,list(self.pending.values()))
            if delete:self.remote=[r for r in self.remote if r['id']!=row['id']]
            else:
                for r in self.remote:
                    if r['id']==row['id']:r['name']=payload['name']
            if self.enabled:write_json(self.cache,self.remote)
            self.version+=1
        return result

    def sync(self):
        while not self.stopped:
            self.wake.wait()
            self.wake.clear()
            if self.stopped:
                break
            try:
                with self.lock:
                    pending = list(self.pending.values())
                    refresh = self.refresh_requested
                    self.refresh_requested = False
                sent = []
                for row in pending:
                    result = self.request(row)
                    if result.get('id') != row['id'] or result.get('saved') is not True:
                        raise ValueError('Upload failed')
                    sent.append(row['id'])
                rows = valid_rows(self.request()['rows']) if refresh else None
                if rows is not None:
                    local = {r['id']:r for r in super().load()}
                    cached = {r['id']:r for r in self.remote}
                    rows = [preserve_details(r,local.get(r['id']) or cached.get(r['id'])) for r in rows]
                if rows is not None and rows != self.remote:
                    write_json(self.cache, rows)
                with self.lock:
                    if sent:
                        remaining = {k:v for k,v in self.pending.items() if k not in sent}
                        write_json(self.outbox, list(remaining.values()))
                        self.pending = remaining
                        # Keep a successfully uploaded score visible without another GET.
                        merged = {r['id']:r for r in self.remote}
                        merged.update({r['id']:r for r in pending if r['id'] in sent})
                        self.remote = sorted(merged.values(),key=lambda r:(-r['score'],r['time'],r['date'],r['id']))[:10]
                        write_json(self.cache,self.remote)
                    status = '공유 연결됨'
                    if rows is not None and rows != self.remote:
                        self.remote = rows
                    if rows is not None or sent or status != self.status:
                        self.status = status
                        self.version += 1
            except Exception as exc:
                with self.lock:
                    self.status = '공유 인증 실패 · 설정 확인' if getattr(exc,'code',0) == 401 else '공유 연결 끊김 · 기록 보관 후 자동 재전송'
                    self.version += 1
    def close(self):
        self.stopped = True
        self.wake.set()
