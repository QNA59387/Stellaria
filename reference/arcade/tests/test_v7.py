import unittest
from engine import Game

class V7Tests(unittest.TestCase):
    def test_flashes_expire_during_gameplay(self):
        g=Game(1);g.spawn_timer=999;g.treasure_next=999
        g.flash('chain',10,10,20,20,2,.12);g.flash('debris',10,10,8,0,4,.25)
        for _ in range(20):g.update(1/60,firing=False)
        self.assertFalse(g.flashes)

    def test_effect_caps(self):
        g=Game(1)
        for _ in range(300):g.flash('debris',0,0,1,0,0,1)
        self.assertEqual(len(g.flashes),160)
        g.bullets=[]
        for _ in range(400):g.shot(0,0,0,1)
        self.assertEqual(len(g.bullets),180)

    def test_freeze_fields_merge_and_cap(self):
        from engine import Bullet
        g=Game(2);g.spawn_timer=999;g.treasure_next=999
        for i in range(30):
            e=g.spawn(0,100+(i%10)*200,100+(i//10)*200)
            g.bullets=[Bullet(e.x,e.y,0,0,1,slow_field=1)]
            g.update(1/60,firing=False)
        self.assertLessEqual(len(g.fields),8)
