import math
import unittest

from config import ENEMY_BULLET_SPEED
from engine import Game
from upgrades import BY_ID
import panels


class V10Tests(unittest.TestCase):
    def test_dash_distances_and_rarity(self):
        g=Game(1);dash=g.spawn(4);chain=g.spawn(5)
        self.assertAlmostEqual(Game.dash_duration(dash),.72)
        self.assertAlmostEqual(Game.dash_duration(chain),.336)
        self.assertEqual(BY_ID['double'].tier,3)
        self.assertEqual(BY_ID['double'].cap,2)

    def test_progression_and_magnet_balance(self):
        self.assertEqual(Game().next_xp,90)
        self.assertGreater(Game.xp_requirement(20),400)
        self.assertEqual(BY_ID['magnet_0'].value,.105)
        self.assertEqual('수집 반경 100 → 110.5 (+10.5%)',panels.comparison(Game(),BY_ID['magnet_0']))

    def test_mouse_guides_homing_and_drone_rounds(self):
        g=Game(3);g.spawn_timer=999;g.treasure_next=999
        a=g.spawn(0,650,350);b=g.spawn(0,1000,600);a.speed=b.speed=0;g.mouse=(1000,600)
        g.player.stats['homing']=1;g.shot(500,350,0,1)
        before=math.atan2(g.bullets[0].vy,g.bullets[0].vx);g.update(.05,firing=False)
        after=math.atan2(g.bullets[0].vy,g.bullets[0].vx)
        self.assertGreater(after,before)
        g.player.stats['drone']=1;g.drone_timer=0;g.update(.02,firing=False)
        self.assertTrue(any(projectile.drone for projectile in g.bullets))

    def test_enemy_projectiles_reduced_again(self):
        self.assertLessEqual(ENEMY_BULLET_SPEED,.38)
