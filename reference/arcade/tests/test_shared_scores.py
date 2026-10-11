import json
from pathlib import Path
import threading
import time
import unittest
import uuid
import shutil
from contextlib import contextmanager
from urllib.error import HTTPError
from leaderboard_server import create_server
from shared_scores import SharedScores


@contextmanager
def test_directory():
    # Windows sandbox accounts need inherited ACLs; tempfile uses private mode 0700.
    root=Path(__file__).resolve().parents[1]
    directory=root/('leaderboard-test-'+uuid.uuid4().hex)
    directory.mkdir(mode=0o755)
    try:
        yield directory
    finally:
        assert directory.resolve().parent==root.resolve()
        shutil.rmtree(directory)


class SharedLeaderboardTest(unittest.TestCase):
    def test_two_clients_retry_and_event_isolation(self):
        with test_directory() as directory:
            root = Path(directory)
            token = 'test-token-at-least-24-characters'
            server = create_server(('127.0.0.1',0), str(root/'scores.db'), token)
            thread = threading.Thread(target=server.serve_forever, daemon=True)
            thread.start()
            clients = []

            def client(name, event='test', secret=token):
                folder=root/name
                folder.mkdir(exist_ok=True)
                (folder/'leaderboard.json').write_text(json.dumps(dict(url=f'http://127.0.0.1:{server.server_port}',event=event,token=secret)), encoding='utf-8')
                c=SharedScores(folder/'scores.json')
                clients.append(c)
                return c

            def until(predicate):
                deadline=time.monotonic()+8
                while time.monotonic()<deadline:
                    if predicate(): return
                    time.sleep(.05)
                self.fail('Sync did not complete')

            try:
                a,b,other=client('a'),client('b'),client('other','separate')
                a.save('첫 참가자',500,32,'run-a',7)
                until(lambda: not a.pending)
                b.refresh()
                until(lambda: len(b.load())==1)
                b.save('둘째',900,40,'run-b',{})
                until(lambda: not b.pending)
                a.refresh()
                until(lambda: len(a.load())==2)
                self.assertEqual(a.load()[0]['name'],'둘째')
                self.assertEqual(next(r for r in a.load() if r['id']=='run-a')['level'],7)
                with a.lock:
                    next(r for r in a.remote if r['id']=='run-a').update(level=0,damage=0,started_at='')
                preserved=next(r for r in a.load() if r['id']=='run-a')
                self.assertEqual(preserved['level'],7)
                a.save('첫 참가자',500,32,'run-a',{})
                until(lambda: not a.pending)
                self.assertEqual(len(b.request()['rows']),2)
                self.assertEqual(other.request()['rows'],[])
                bad=client('bad',secret='incorrect')
                with self.assertRaises(HTTPError) as caught: bad.request()
                self.assertEqual(caught.exception.code,401)
                def offline(row=None):
                    raise OSError('Simulated connection loss')
                a.request=offline
                a.refresh()
                until(lambda: '연결 끊김' in a.status)
                a.save('오프라인',1000,50,'run-offline',{})
                until(lambda: '연결 끊김' in a.status)
                self.assertIn('run-offline',a.pending)
                a.close();a.worker.join(5)
                resumed=client('a')
                resumed.refresh()
                until(lambda: not resumed.pending)
                b.refresh()
                until(lambda: len(b.load())==3)
                self.assertEqual(b.load()[0]['id'],'run-offline')
                self.assertEqual(len(resumed.request()['rows']),3)
                with self.assertRaises(HTTPError) as caught:
                    b.request(dict(id='bad',name='bad',score=-1,time=0))
                self.assertEqual(caught.exception.code,400)
            finally:
                for c in clients: c.close()
                for c in clients:
                    if hasattr(c,'worker'): c.worker.join(5)
                server.shutdown();thread.join();server.server_close();server.database.close()

    def test_no_config_preserves_local_mode(self):
        with test_directory() as directory:
            store=SharedScores(Path(directory)/'scores.json')
            self.assertFalse(store.enabled)
            store.save('LOCAL',10,3,'local',{})
            self.assertEqual(store.load()[0]['score'],10)

    def test_offline_admin_rename_preserves_details(self):
        with test_directory() as directory:
            store=SharedScores(Path(directory)/'scores.json')
            store.save('20509 김은찬',10,3,'local',{'level':4,'damage':120})
            row=store.load()[0]
            store.admin_update(row,'20509 김')
            updated=store.load()[0]
            self.assertEqual(updated['name'],'20509 김')
            self.assertEqual(updated['damage'],120)
            self.assertEqual(updated['level'],4)
            with self.assertRaises(ValueError):store.admin_update(updated,' ')
            self.assertEqual(store.load()[0]['name'],'20509 김')


if __name__=='__main__': unittest.main()
