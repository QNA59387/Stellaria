import math
import unittest
from pathlib import Path

from engine import Game


class V12Tests(unittest.TestCase):
    def test_drones_orbit_slowly(self):
        g=Game(2);g.player.x=640;g.player.y=340
        first=g.drone_position(0,3);g.elapsed=1;second=g.drone_position(0,3)
        self.assertNotEqual(first,second)
        self.assertAlmostEqual(math.hypot(first[0]-640,first[1]-340),54,delta=5)
        self.assertLess(math.atan2(second[1]-340,second[0]-640),1.0)

    def test_brand_and_body_font_are_bundled(self):
        root=Path(__file__).resolve().parents[1]
        self.assertTrue((root/'BMHANNAPro.ttf').is_file())
        main=(root/'main.py').read_text(encoding='utf-8')
        self.assertIn("'STELLARIA'",main)
        self.assertIn("BODY_FONT=('BM HANNA Pro'",main)
