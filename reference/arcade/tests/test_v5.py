import unittest
from config import METEORS,DIFFICULTY_HP,SECTOR_HP_GROWTH
from engine import Game

class V5Tests(unittest.TestCase):
    def test_health_scales_at_each_sector(self):
        for seconds,sector in ((0,0),(30,0),(60,1),(119,1),(120,2),(180,3)):
            g=Game(7);g.elapsed=seconds;e=g.spawn(0)
            expected=METEORS[0][1]*DIFFICULTY_HP*(1+sector*SECTOR_HP_GROWTH)*(.8 if seconds<60 else 1)
            self.assertAlmostEqual(e.max_hp,expected)
