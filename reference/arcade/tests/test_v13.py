import unittest
from config import DIFFICULTY_HP,ENEMY_BULLET_SPEED
from engine import Game

class V13Tests(unittest.TestCase):
    def test_balance_and_caps(self):
        self.assertEqual(DIFFICULTY_HP,.271);self.assertEqual(ENEMY_BULLET_SPEED,.30)
        g=Game(1);g.spawn_timer=0;g.update(.01,firing=False);self.assertGreater(g.spawn_timer,.60)
        for _ in range(250):g.shot(0,0,0,1)
        self.assertEqual(len(g.bullets),180)

    def test_base_fire_rate_is_three(self):
        g=Game(2);g.spawn_timer=999;g.treasure_next=999;g.spawn(0,640,500)
        g.update(.01);self.assertAlmostEqual(g.fire_timer,1/3,places=4)
