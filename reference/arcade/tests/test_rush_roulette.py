import unittest
from engine import Game
import rush
from upgrades import tier_probabilities

class RushRouletteTests(unittest.TestCase):
    def test_expired_first_attack_still_warns(self):
        for kind in (4,5):
            g=Game(2);e=g.spawn(kind,400,400);e.attack=-10;e.screen_time=4
            g.player.invincible=100;g.spawn_timer=100
            g.update(.01,firing=False)
            self.assertGreater(e.warning,.8);self.assertEqual(e.dash,0)
            for _ in range(40):g.update(.01,firing=False)
            self.assertGreater(e.warning,.3);self.assertEqual(e.dash,0)
            for _ in range(50):g.update(.01,firing=False)
            self.assertGreater(e.dash,0)

    # The old tenth-draw roulette and instant reposition assertions were
    # superseded by tests.test_live_rework's level-based reveal and full loop.
