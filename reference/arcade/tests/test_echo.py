import unittest
import math
from config import METEORS
from engine import Game

class EchoTests(unittest.TestCase):
    def test_name_speed_and_unlock(self):
        self.assertEqual(METEORS[11][0],'가속')
        self.assertEqual(METEORS[11][2],30)
        self.assertEqual(METEORS[11][5],180)

    def test_exponential_acceleration_and_wall_bounce_reset(self):
        g=Game(2);g.spawn_timer=g.treasure_next=999
        e=g.spawn(11,300,300)
        for _ in range(60): g.update(1/60,firing=False)
        self.assertAlmostEqual(math.hypot(e.vx,e.vy),30,delta=0.5)
        e.x=e.r+0.1; e.y=200; e.vx=-30; e.vy=0
        g.update(1/60,firing=False)
        self.assertGreater(e.vx,0)
        self.assertAlmostEqual(math.hypot(e.vx,e.vy),30,delta=0.5)
        for _ in range(107): g.update(1/60,firing=False)
        speed=math.hypot(e.vx,e.vy)
        self.assertGreater(speed,120)
        self.assertLessEqual(speed,150.001)

if __name__ == '__main__':
    unittest.main()
