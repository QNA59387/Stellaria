import json
import time
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch
from performance_monitor import PerformanceMonitor

class Context:
    def finish(self):pass

class PerformanceMonitorTests(unittest.TestCase):
    def test_records_counts_timings_hotspots_and_report(self):
        with patch.object(Path,'mkdir'),patch.object(Path,'write_text') as write:
            enemy=SimpleNamespace(x=100,y=100)
            game=SimpleNamespace(enemies=[enemy],bullets=[1,2],hostile=[1],trails=[],gems=[],
                gem_merges=[{'orbs':[1,2,3]}],prism_waves=[1],mine_zones=[],effects=[1],flashes=[],fields=[])
            window=SimpleNamespace(clock=10.,state='play',game=game,ctx=Context(),render_size=(960,540),
                settings={'quality':.5},get_framebuffer_size=lambda:(1280,720))
            monitor=PerformanceMonitor('test-output');monitor.start(window)
            for frame in range(181):
                window.clock+=1/60
                monitor.begin_update();sum(i*i for i in range(20));monitor.end_update(1/60)
                monitor.begin_draw();sum(i*i for i in range(20));monitor.end_draw(window)
            path=monitor.stop(window);self.assertEqual(path.suffix,'.json')
            report=json.loads(write.call_args.args[0])
            self.assertEqual(report['format'],'stellaria-performance-v1')
            self.assertEqual(report['object_counts_per_second']['player_bullets']['maximum'],2)
            self.assertEqual(report['object_counts_per_second']['merge_orbs']['maximum'],3)
            self.assertTrue(report['sampled_python_hotspots'])
            self.assertGreater(report['frames_measured'],170)

if __name__=='__main__':unittest.main()
