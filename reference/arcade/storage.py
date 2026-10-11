"""원자적 저장 및 손상 파일 보존. 실제 경로는 실행 파일 위치 기준."""
import json
import os
import math
from datetime import datetime
from pathlib import Path

class Scores:
    def __init__(self,path):
        self.path=Path(path)
        self.warning=''

    def load(self):
        if not self.path.exists(): return []
        try:
            rows=json.loads(self.path.read_text(encoding='utf-8'))
            if not isinstance(rows,list): raise ValueError('랭킹 형식 오류')
            for row in rows:
                if not isinstance(row,dict) or not isinstance(row.get('name'),str): raise ValueError('이름 오류')
                if type(row.get('score')) is not int or row['score']<0: raise ValueError('점수 오류')
                if not isinstance(row.get('time'),(int,float)) or not math.isfinite(row['time']) or row['time']<0: raise ValueError('시간 오류')
                if type(row.get('level',0)) is not int or row.get('level',0)<0: raise ValueError('레벨 오류')
                row.setdefault('level',0)
            return sorted(rows,key=lambda r:(-r['score'],r['time'],r.get('date','')))
        except (ValueError,OSError,TypeError):
            self.warning='랭킹 파일 손상: 원본 보존 후 새 기록을 저장합니다.'
            return []

    def save(self,name,score,elapsed,run_id,build):
        rows=self.load()
        if any(r.get('id')==run_id for r in rows): return rows
        if self.warning and self.path.exists():
            backup=self.path.with_name('scores-corrupt-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f')+'.json')
            backup.write_bytes(self.path.read_bytes())
        meta=build if isinstance(build,dict) else {'level':build if type(build) is int else 0}
        rows.append(dict(id=run_id,name=name.strip()[:24] or 'PLAYER',score=int(score),time=round(elapsed,3),date=datetime.now().isoformat(timespec='seconds'),**meta))
        rows.sort(key=lambda r:(-r['score'],r['time'],r['date']))
        self.path.parent.mkdir(parents=True,exist_ok=True)
        temp=self.path.with_suffix('.tmp')
        with temp.open('w',encoding='utf-8') as f:
            json.dump(rows,f,ensure_ascii=False,indent=2)
            f.flush()
            os.fsync(f.fileno())
        os.replace(temp,self.path)
        return rows
