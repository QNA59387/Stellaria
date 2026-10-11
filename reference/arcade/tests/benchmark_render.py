"""Offline identical-scene render benchmark; GPU completion included."""
import sys,time,statistics,json
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from unittest.mock import Mock,patch
import main,prism
from engine import Game

def summary(values):
    values=sorted(values)
    return {'median_ms':round(statistics.median(values),3),'p95_ms':round(values[int(len(values)*.95)],3)}

with patch.object(main,'Scores',return_value=Mock(load=lambda:[])),patch.object(main.MeteorWindow,'set_music'):
    w=main.MeteorWindow(False)
try:
    w.state='play';w.muted=True;results={}
    for name,count in [('normal',35),('dense',120)]:
        w.game=g=Game(123)
        for i in range(count):g.spawn(i%23,80+(i%14)*80,120+(i//14)*50)
        for i in range(160 if count>100 else 30):
            g.shot(640,360,i*.07,10);g.enemy_shot(g.enemies[i%count],i*.11)
        start=time.perf_counter();w.on_draw();w.ctx.finish()
        results[name+'_first_ms']=round((time.perf_counter()-start)*1000,3)
        samples=[]
        for i in range(100):
            w.clock+=1/60
            start=time.perf_counter();w.on_draw();w.ctx.finish()
            if i>=10:samples.append((time.perf_counter()-start)*1000)
        results[name]=summary(samples)
    w.game=g=Game(777);g.elapsed=250;g.player.invincible=1e9;g.spawn_timer=1e9
    for i in range(120):
        e=g.spawn(i%23,80+(i%14)*80,120+(i//14)*50);e.hp=e.max_hp=1e8
    samples=[]
    for i in range(240):
        g.cards=[];g.xp=0;g.spawn_timer=1e9;g.boss_intro=0;g.boss_spawned=True;g.final_spawned=True
        if i%30==0:
            for j in range(max(0,160-len(g.bullets))):g.shot(640,360,j*.11,10)
        start=time.perf_counter();g.update(1/60,0,0,False)
        samples.append((time.perf_counter()-start)*1000)
    results['simulation']=summary(samples)
    results['simulated_seconds']=round(g.elapsed-250,3)
    print(json.dumps(results))
finally:w.close()
