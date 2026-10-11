"""Low-overhead in-game profiler exported as a shareable JSON report."""
from __future__ import annotations
import cProfile
import json
import math
import os
import platform
import pstats
import statistics
import sys
import time
from datetime import datetime
from pathlib import Path

def percentile(values,q):
    if not values:return 0.
    ordered=sorted(values);index=min(len(ordered)-1,max(0,math.ceil(len(ordered)*q)-1))
    return ordered[index]

def metric(values):
    return {key:round(value,3) for key,value in (
        ('average_ms',statistics.fmean(values) if values else 0),
        ('median_ms',statistics.median(values) if values else 0),
        ('p95_ms',percentile(values,.95)),('p99_ms',percentile(values,.99)),
        ('maximum_ms',max(values,default=0)))}

class PerformanceMonitor:
    def __init__(self,root):
        self.root=Path(root);self.active=False;self.report_path=None
        self._update_start=0;self._draw_start=0;self._frame=0;self._profile=None;self._profiling=False

    def start(self,window):
        self.active=True;self.started_wall=time.time();self.started_clock=window.clock
        self.update=[];self.draw=[];self.gpu_wait=[];self.seconds=[];self.slow=[]
        self.current=None;self.latest_update=0.;self._frame=0
        self._profile=cProfile.Profile();self._profiling=False;self.report_path=None

    def toggle(self,window):
        if self.active:return 'saved',self.stop(window)
        self.start(window);return 'started',None

    def begin_update(self):
        if self.active:self._update_start=time.perf_counter_ns()

    def end_update(self,dt):
        if not self.active:return
        self.latest_update=(time.perf_counter_ns()-self._update_start)/1e6
        self.update.append(self.latest_update);self.latest_dt=float(dt)

    def begin_draw(self):
        if not self.active:return
        self._draw_start=time.perf_counter_ns();self._frame+=1
        # One sampled Python call profile every three seconds. Sampled frames are
        # excluded from normal render timing so profiler overhead cannot look like lag.
        self._profiling=self._frame%180==0
        if self._profiling:self._profile.enable()

    def end_draw(self,window):
        if not self.active:return
        if self._profiling:self._profile.disable()
        draw=(time.perf_counter_ns()-self._draw_start)/1e6
        if not self._profiling:self.draw.append(draw)
        wait=0.
        if self._frame%60==0:
            before=time.perf_counter_ns();window.ctx.finish();wait=(time.perf_counter_ns()-before)/1e6
            self.gpu_wait.append(wait)
        g=window.game
        counts={'enemies':len(g.enemies),'visible_enemies':sum(-90<e.x<1290 and -90<e.y<810 for e in g.enemies),
                'player_bullets':len(g.bullets),'enemy_bullets':len(g.hostile),'trails':len(g.trails),
                'gems':len(g.gems),'merge_orbs':sum(len(m['orbs']) for m in g.gem_merges),
                'prism_edges':len(g.prism_waves),'mine_zones':len(g.mine_zones),
                'effects':len(g.effects)+len(g.flashes)+len(g.fields)}
        second=int(window.clock-self.started_clock)
        if self.current is None or self.current['second']!=second:
            if self.current:self.seconds.append(self.current)
            self.current={'second':second,'state':window.state,'update_max_ms':0.,'draw_max_ms':0.,
                          'gpu_wait_ms':0.,**counts}
        else:
            for key,value in counts.items():self.current[key]=max(self.current[key],value)
        self.current['state']=window.state
        self.current['update_max_ms']=round(max(self.current['update_max_ms'],self.latest_update),3)
        self.current['draw_max_ms']=round(max(self.current['draw_max_ms'],draw if not self._profiling else 0),3)
        self.current['gpu_wait_ms']=round(max(self.current['gpu_wait_ms'],wait),3)
        total=self.latest_update+(draw if not self._profiling else 0)+wait
        if not self._profiling and total>=16.67:
            row={'second':round(window.clock-self.started_clock,3),'frame_ms':round(total,3),
                 'update_ms':round(self.latest_update,3),'draw_ms':round(draw,3),'gpu_wait_ms':round(wait,3),**counts}
            self.slow.append(row);self.slow=sorted(self.slow,key=lambda item:item['frame_ms'],reverse=True)[:40]

    def hotspots(self):
        if not self._profile or not self._profile.getstats():return []
        stats=pstats.Stats(self._profile).stats;rows=[]
        for (filename,line,function),(primitive,calls,self_time,total_time,_) in stats.items():
            if total_time<=0:continue
            rows.append({'file':Path(filename).name,'line':line,'function':function,'calls':calls,
                         'self_ms':round(self_time*1000,3),'total_ms':round(total_time*1000,3)})
        return sorted(rows,key=lambda row:row['total_ms'],reverse=True)[:35]

    def stop(self,window):
        if not self.active:return self.report_path
        if self.current:self.seconds.append(self.current)
        self.active=False;duration=max(.001,time.time()-self.started_wall)
        combined=[u+d for u,d in zip(self.update,self.draw)]
        counts={key:{'average':round(statistics.fmean(row.get(key,0) for row in self.seconds),2),
                     'maximum':max((row.get(key,0) for row in self.seconds),default=0)}
                for key in ('enemies','visible_enemies','player_bullets','enemy_bullets','trails','gems','merge_orbs','prism_edges','mine_zones','effects')}
        report={'format':'stellaria-performance-v1','created_at':datetime.now().astimezone().isoformat(timespec='seconds'),
                'duration_seconds':round(duration,2),'frames_measured':len(self.draw),
                'system':{'platform':platform.platform(),'python':sys.version.split()[0],
                          'processor':platform.processor() or os.environ.get('PROCESSOR_IDENTIFIER','unknown'),
                          'framebuffer':list(window.get_framebuffer_size()),'internal_render_size':list(window.render_size),
                          'graphics_quality':window.settings.get('quality',1.)},
                'timing':{'update':metric(self.update),'draw_cpu_submission':metric(self.draw),
                          'update_plus_draw':metric(combined),'gpu_sync_wait':metric(self.gpu_wait),
                          'frames_over_16_67_ms':sum(v>16.67 for v in combined),
                          'frames_over_33_33_ms':sum(v>33.33 for v in combined)},
                'object_counts_per_second':counts,'slowest_frames':self.slow,
                'one_second_timeline':self.seconds,'sampled_python_hotspots':self.hotspots(),
                'notes':['F3 profiling samples are excluded from frame timing.',
                         'gpu_sync_wait is sampled once per 60 frames.',
                         'Send this JSON file without editing it.']}
        folder=self.root/'performance-reports';folder.mkdir(exist_ok=True)
        stamp=datetime.now().strftime('%Y%m%d-%H%M%S')
        self.report_path=folder/f'stellaria-performance-{stamp}.json'
        self.report_path.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
        return self.report_path
