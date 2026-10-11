import unittest
from types import SimpleNamespace
from engine import Game, Bullet
from performance import SpatialHash
import panels

class FixTests(unittest.TestCase):
    def test_satellite_outside_core_cell(self):
        g=Game(1);g.spawn_timer=999;g.treasure_next=999
        e=g.spawn(23,250,200);e.speed=0;e.age=-1/60
        x=e.x+e.r+18+e.r*.28-1
        g.bullets=[Bullet(x,200,0,0,100)]
        hp=e.hp;g.update(1/60,firing=False)
        self.assertLessEqual(e.satellites[0],0)
        self.assertEqual(e.hp,hp)
        self.assertFalse(g.bullets)

    def test_modal_blocks_background_and_cancel(self):
        w=SimpleNamespace(give_up_confirm=True,keys=set(),state='pause')
        panels.click(w,1000,100)
        self.assertEqual(w.state,'pause')
        panels.click(w,700,300)
        self.assertFalse(w.give_up_confirm)

    def test_grid_contains_all_circle_candidates(self):
        import random
        rng=random.Random(4)
        objects=[SimpleNamespace(x=rng.uniform(-200,1500),y=rng.uniform(-200,900),r=rng.uniform(1,160)) for _ in range(140)]
        grid=SpatialHash().rebuild(objects)
        radius=max(o.r for o in objects)
        for _ in range(200):
            x,y=rng.uniform(-200,1500),rng.uniform(-200,900)
            candidates=list(grid.query(x,y,radius+5))
            self.assertEqual(len(candidates),len({id(o) for o in candidates}))
            for o in objects:
                if (o.x-x)**2+(o.y-y)**2<(o.r+5)**2:
                    self.assertIn(o,candidates)
