import unittest
from engine import Game,Bullet
from upgrades import BY_ID

class V6Tests(unittest.TestCase):
    def game(self):
        g=Game(4);g.spawn_timer=999;g.treasure_next=999;return g
    def test_new_weapon_payloads(self):
        g=self.game()
        for uid in ('missile','freeze','cascade','incendiary','plasma','shrapnel','leech','execute','knockback','rebound'):g.apply(BY_ID[uid])
        g.shot(100,100,0,10);b=g.bullets[-1]
        self.assertTrue(b.explosive and b.slow_field and b.chain_blast and b.burn and b.plasma and b.shrapnel and b.leech and b.execute and b.knockback and b.rebound)
    def test_hit_creates_field_burn_and_fragments(self):
        g=self.game();g.player.stats['freeze']=1;e=g.spawn(0,100,100);n=g.spawn(0,130,100)
        g.bullets=[Bullet(100,100,0,0,20,explosive=1,slow_field=1,chain_blast=1,burn=1,shrapnel=1)]
        g.update(1/60,firing=False)
        self.assertTrue(g.fields);self.assertGreater(e.burn_time,0);self.assertTrue(g.bullets)
        self.assertLess(n.hp,n.max_hp)
    def test_xp_sound_event(self):
        g=self.game();g.gems=[[g.player.x,g.player.y,6,0,0,0]];g.update(1/60,firing=False)
        self.assertIn('xp',g.events)
    def test_kill_has_short_lived_death_animation(self):
        g=self.game();e=g.spawn(0,100,100);e.hp=0;g.update(1/60,firing=False)
        self.assertTrue(g.effects);self.assertTrue(any(f[0]=='debris' for f in g.flashes))
