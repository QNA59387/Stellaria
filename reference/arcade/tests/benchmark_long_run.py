"""Deterministic 11-minute accumulation check for late-game performance."""
import json
import statistics
import time

from engine import Game


game=Game(913)
game.player.max_hp=game.player.hp=10**9
game.player.stats.update(damage=8,rate=2,shots=2,pierce=2,orbit=2,storm=1,freeze=1)
game.spawn_timer=0
samples=[]
peaks={'enemies':0,'bullets':0,'hostile':0,'effects':0,'fields':0,'prism':0,'zones':0}
while game.elapsed<660 and not game.over:
    if game.cards:
        game.apply(game.cards[0])
        continue
    start=time.perf_counter()
    game.update(1/30,0,0,True)
    samples.append((time.perf_counter()-start)*1000)
    values=(len(game.enemies),len(game.bullets),len(game.hostile),len(game.effects),len(game.fields),len(game.prism_waves),len(game.mine_zones))
    for key,value in zip(peaks,values):peaks[key]=max(peaks[key],value)
result={'simulated_seconds':round(game.elapsed,2),'median_update_ms':round(statistics.median(samples),3),
        'p95_update_ms':round(statistics.quantiles(samples,n=20)[18],3),'peak_counts':peaks}
print(json.dumps(result,ensure_ascii=False))
