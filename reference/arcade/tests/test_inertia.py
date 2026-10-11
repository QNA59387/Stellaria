import unittest
from engine import Game

class InertiaTests(unittest.TestCase):
    def test_turn_retains_momentum(self):
        g=Game(2);e=g.spawn(0,100,100)
        for _ in range(60): g.drift(e,100,0,1/60)
        x=e.x;g.drift(e,-100,0,1/60)
        self.assertGreater(e.x,x);self.assertGreater(e.vx,0)
        for _ in range(120): g.drift(e,-100,0,1/60)
        self.assertLess(e.vx,0)

    def test_inertia_is_frame_independent(self):
        g=Game(2);a=g.spawn(0,100,100);b=g.spawn(0,100,100)
        for _ in range(60): g.drift(a,120,45,1/60)
        for _ in range(30): g.drift(b,120,45,1/30)
        self.assertAlmostEqual(a.x,b.x);self.assertAlmostEqual(a.vx,b.vx)

    def test_chain_dash_three_short_segments(self):
        g=Game(2);g.spawn_timer=999;g.treasure_next=999
        e=g.spawn(5,100,100);e.attack=.01
        g.player.hp=100000;g.player.max_hp=100000
        segments=[];start=None
        for _ in range(300):
            active=e.dash>0
            g.update(1/60,firing=False)
            if not active and e.dash>0: start=(e.x,e.y)
            if active and e.dash==0:
                segments.append(((e.x-start[0])**2+(e.y-start[1])**2)**.5)
        self.assertGreaterEqual(len(segments),3)
        for length in segments[:3]: self.assertAlmostEqual(length,780*e.speed_factor*.336,places=5)

    def test_outline_stable_and_unique(self):
        g=Game(2);a=g.spawn(0,100,100);b=g.spawn(0,100,100)
        old=a.outline;g.update(.1,firing=False)
        self.assertEqual(a.outline,old);self.assertNotEqual(a.outline,b.outline)
        self.assertTrue(all(.72<=r<=1 for _,r in a.outline))

    def test_teleport_resets_velocity_after_visible_warning(self):
        g=Game(2);g.spawn_timer=999;g.treasure_next=999
        e=g.spawn(19,100,100);e.attack=1.2;e.screen_time=3
        g.update(1/60,firing=False);self.assertGreater(e.warning,1)
        for _ in range(80):
            old=e.warning;target=e.aim;g.update(1/60,firing=False)
            if old>0 and e.warning<=0:
                self.assertEqual((e.x,e.y),target);self.assertEqual((e.vx,e.vy),(0,0));break
        else: self.fail('Teleport never completed')
