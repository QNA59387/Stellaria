import unittest

from config import ENEMY_BULLET_SPEED, METEORS
from engine import Game
import panels


class V9Tests(unittest.TestCase):
    def test_opening_has_both_dash_types(self):
        self.assertEqual(METEORS[4][5], 0)
        self.assertEqual(METEORS[5][5], 0)

    def test_opening_shooters_are_single_and_rapid_only(self):
        g=Game(19)
        spawned=[]
        for _ in range(400):
            g.enemies.clear();spawned.append(g.spawn().kind)
        self.assertTrue(set(spawned)&{6,7})
        self.assertFalse(set(spawned)&{8,9,17,22})

    def test_enemy_bullets_are_slower(self):
        self.assertLessEqual(ENEMY_BULLET_SPEED,.50)

    def test_catalog_layout_and_order(self):
        self.assertNotIn('경험치',panels.TABS)
        g=Game(1)
        w=type('W',(),{'panel_tab':4,'game':g})()
        first_times=[row[1][5] for row in panels.entries(w)]
        self.assertEqual(first_times,sorted(first_times))
        w.panel_tab=3
        tiers=[u.tier for u,_ in panels.entries(w)]
        self.assertEqual(tiers,sorted(tiers))
