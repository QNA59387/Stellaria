import unittest
from engine import Game,Bullet
import encounters

class EncounterTests(unittest.TestCase):
    def test_shields_cap_expire_and_absorb(self):
        g=Game(7);source=g.spawn(23,100,100);e=g.spawn(0,150,100);outside=g.spawn(0,400,100)
        encounters.support(g,2.)
        self.assertEqual(len(e.ally_shields),1)
        self.assertFalse(outside.ally_shields)
        hp=e.hp
        self.assertEqual(encounters.damage_enemy(e,999,g),0)
        self.assertEqual(e.hp,hp)
        self.assertFalse(e.ally_shields)
        self.assertIn('shield_break',g.events)
        encounters.support(g,2.);source.hp=0;encounters.support(g,4.1)
        self.assertFalse(e.ally_shields)

    def test_lens_smoothly_curves_clear_bullets_and_respects_blockers(self):
        g=Game(7);g.spawn(15,100,100);clear=Bullet(200,100,0,200,10);g.bullets=[clear]
        encounters.support(g,.1)
        self.assertLess(clear.vx,0)
        self.assertGreater(clear.vx,-750)  # no one-frame laser-like snap
        blocker=g.spawn(0,150,100);blocked=Bullet(200,100,0,200,10);g.bullets=[blocked]
        encounters.support(g,.1)
        self.assertLess(abs(blocked.vx),750)

    def test_mine_delays_double_burst_and_expires_after_two_hits(self):
        g=Game(7);g.player.x=g.player.y=100;hits=[]
        def hurt(amount):hits.append(amount);g.player.hp-=amount
        g.hurt=hurt;g.mine_zones=[dict(x=100,y=100,age=0.,next=3.,burst=0,burst_at=0.,hits=0,damage=28)]
        encounters.update_hazards(g,2.99);self.assertFalse(hits)
        encounters.update_hazards(g,.02);self.assertEqual(hits,[28])
        encounters.update_hazards(g,.18);self.assertEqual(hits,[28,28]);self.assertFalse(g.mine_zones)
        g.mine_zones=[dict(x=400,y=100,age=0.,next=3.,burst=0,burst_at=0.,hits=0,damage=28)]
        for _ in range(10):encounters.update_hazards(g,1.)
        self.assertFalse(g.mine_zones);self.assertEqual(len(hits),2)

    def test_boss_patterns_telegraph_and_cleanup(self):
        for kind,count in ((13,6),(14,7)):
            g=Game(7);e=g.spawn(kind,500,500);e.special_timer=0
            encounters.boss_special(g,e,.01,True)
            self.assertEqual(len(g.boss_hazards),9 if count==6 else count)
            self.assertTrue(all(h['delay']>=1.2 for h in g.boss_hazards))
            hits=[];g.hurt=hits.append
            encounters.update_hazards(g,.5);self.assertFalse(hits)
            e.hp=0;encounters.update_hazards(g,.01);self.assertFalse(g.boss_hazards)

    def test_intro_freezes_combat(self):
        g=Game(7);g.spawn(13,500,500);elapsed=g.elapsed
        g.update(.5);self.assertEqual(g.elapsed,elapsed)
        self.assertAlmostEqual(g.boss_intro,1.7)

    def test_radii(self):
        self.assertEqual((encounters.EXPLOSION_RADIUS,encounters.MINE_RADIUS,encounters.WAVE_RADIUS),(150,80,200))

if __name__=='__main__':unittest.main()
