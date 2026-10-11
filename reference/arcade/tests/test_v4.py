import unittest,math
from engine import Game
from display import fit,unproject

class V4Tests(unittest.TestCase):
    def test_projectile_speeds(self):
        g=Game(1)
        for kind,expected in ((6,99),(7,99),(8,99),(14,99),(22,840)):
            e=g.spawn(kind);g.enemy_shot(e,0)
            self.assertAlmostEqual(math.hypot(g.hostile[-1].vx,g.hostile[-1].vy),expected)

    def test_start_shooters_sparse_and_limited(self):
        g=Game(3);shooters=0
        for _ in range(4000):
            g.enemies.clear();e=g.spawn();shooters+=e.kind in (6,7,8)
        self.assertTrue(.09<shooters/4000<.15)
        g.enemies.clear();g.spawn(6);g.spawn(7)
        for _ in range(100):self.assertNotIn(g.spawn().kind,(6,7,8))

    def test_display_fit_and_pointer(self):
        for w,h in ((1920,1080),(2560,1440),(1920,1200),(1024,768),(3440,1440)):
            x,y,vw,vh=fit(w,h)
            self.assertAlmostEqual(vw/vh,1280/720,places=2)
            self.assertEqual(unproject(w/2,h/2,w,h,w,h),(640,360))
            gx,gy=unproject(x+vw*.25,y+vh*.75,w,h,w,h)
            self.assertAlmostEqual(gx,320);self.assertAlmostEqual(gy,540)
        self.assertEqual(unproject(480,270,960,540,1920,1080),(640,360))
