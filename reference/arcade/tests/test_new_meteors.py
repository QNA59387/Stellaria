import unittest
import math
from engine import Game, Bullet
from config import METEORS

class NewMeteorTests(unittest.TestCase):
    def game(self):
        g=Game(19); g.spawn_timer=999; g.treasure_next=999
        g.player.hp=g.player.max_hp=100000
        return g

    def advance(self,g,seconds):
        for _ in range(round(seconds*60)): g.update(1/60,firing=False)

    def test_variation_and_reduction(self):
        g=self.game()
        for kind in range(len(METEORS)):
            for _ in range(10):
                e=g.spawn(kind,100,100)
                self.assertTrue(.8*METEORS[kind][3]<=e.r<=1.2*METEORS[kind][3])
                self.assertTrue(.56*METEORS[kind][2]*1.65<=e.speed<=.84*METEORS[kind][2]*1.65)

    def test_comet_trail_hurts_and_expires(self):
        g=self.game();g.spawn(20,200,200);self.advance(g,.2)
        self.assertTrue(g.trails)
        g.enemies.clear();x,y,_,_=g.trails[0];g.player.x=x;g.player.y=y
        hp=g.player.hp;self.advance(g,.1);self.assertLess(g.player.hp,hp)
        self.advance(g,2.5);self.assertFalse(g.trails)

    def test_hatching_is_capped_and_early_kill_reward(self):
        g=self.game();e=g.spawn(21,100,100);e.speed=0
        self.advance(g,15)
        self.assertEqual(e.hatch_count,3)
        h=self.game();e=h.spawn(21,100,100);e.hp=0;self.advance(h,.02)
        self.assertEqual(h.gems[0][2],12)

    def test_sniper_aim_is_locked(self):
        g=self.game();e=g.spawn(22,200,200);e.attack=0
        self.advance(g,.02);aim=e.aim
        g.player.y=500;self.advance(g,1.2)
        self.assertEqual(e.aim,aim);self.assertEqual(len(g.hostile),1)
        self.assertAlmostEqual(math.hypot(g.hostile[0].vx,g.hostile[0].vy),186)

    def test_satellite_intercepts_and_core_death_removes_it(self):
        g=self.game();e=g.spawn(23,200,200);e.speed=0;e.age=-1/60
        hp=e.hp;g.bullets=[Bullet(e.x+e.r+18,e.y,0,0,100)]
        self.advance(g,1/60)
        self.assertLessEqual(e.satellites[0],0);self.assertEqual(e.hp,hp)
        self.assertFalse(g.bullets)
        e.hp=0;self.advance(g,1/60);self.assertNotIn(e,g.enemies)

    def test_treasure_reward_and_escape(self):
        g=self.game();e=g.spawn(24,100,100);self.assertGreaterEqual(e.treasure_lifetime,7.0);self.assertLessEqual(e.treasure_lifetime,9.0);g.player.hp=20;e.hp=0
        self.advance(g,1/60);self.assertEqual(g.player.hp,35);self.assertEqual(g.gems[0][2],48)
        h=self.game();e=h.spawn(24,100,100);e.vx=e.vy=0
        self.advance(h,13.2);self.assertNotIn(e,h.enemies);self.assertFalse(h.gems)

    def test_wave_is_ring_not_filled_disc(self):
        g=self.game();g.player.x=200;g.player.y=200;g.waves=[[200,200,70,260,False]]
        self.advance(g,.1);self.assertEqual(g.player.hp,100000)
        g.player.x=310;self.advance(g,.2);self.assertEqual(g.player.hp,99972)
        self.advance(g,2);self.assertFalse(g.waves)

    def test_wave_enemy_warns_before_release(self):
        g=self.game();e=g.spawn(25,100,100);e.attack=0;e.speed=0
        self.advance(g,.5);self.assertTrue(e.warning>0);self.assertFalse(g.waves)
        self.advance(g,.6);self.assertTrue(g.waves)

if __name__=='__main__': unittest.main()
