import unittest
from engine import Game,Bullet
from config import METEORS,XP_THRESHOLDS
from upgrades import UPGRADES
import panels
import tempfile
from pathlib import Path

class V3Tests(unittest.TestCase):
    def game(self):
        g=Game(3);g.spawn_timer=999;g.treasure_next=999;return g

    def test_no_small_white_hit_rings(self):
        g=self.game();e=g.spawn(0,100,100);g.bullets=[Bullet(100,100,0,0,1)]
        g.update(1/60,firing=False)
        self.assertFalse(g.flashes)

    def test_difficulty_and_early_shooters(self):
        g=self.game();e=g.spawn(0)
        self.assertAlmostEqual(e.max_hp,METEORS[0][1]*.271*.8)
        self.assertTrue(all(METEORS[k][5]==0 for k in (6,7)))
        self.assertEqual(METEORS[8][5],60)

    def test_xp_thresholds_and_growth(self):
        self.assertEqual([Game.gem_tier(v) for v in XP_THRESHOLDS],list(range(7)))
        self.assertEqual(Game.gem_tier(10),1);self.assertEqual(Game.gem_tier(40),3)
        self.assertGreater(Game.xp_requirement(30)-Game.xp_requirement(29),Game.xp_requirement(9)-Game.xp_requirement(8))
        g=self.game();e=g.spawn(0);g.drop_gem(e);early=g.gems[-1][2]
        g.elapsed=600;g.drop_gem(e);self.assertGreater(g.gems[-1][2],early)

    def test_gem_ejection_and_accelerating_collection(self):
        g=self.game();e=g.spawn(0,100,100);g.drop_gem(e)
        old=g.gems[0][:2];g.update(.1,firing=False)
        self.assertNotEqual(g.gems[0][:2],old)
        g.gems=[[g.player.x+120,g.player.y,6,0,0,0]]
        g.update(.1,firing=False);slow=abs(g.gems[0][3])
        g.update(.2,firing=False);self.assertGreater(abs(g.gems[0][3]),slow)
        for _ in range(120):g.update(1/60,firing=False)
        self.assertFalse(g.gems);self.assertEqual(g.xp,6)

    def test_health_trail_resets_during_continuous_hits(self):
        g=self.game();e=g.spawn(13,100,100);initial=e.hp
        e.hp-=100;g.update_health_trail(e,.016)
        self.assertEqual(e.display_hp,initial)
        for _ in range(190):
            e.hp-=1;g.update_health_trail(e,1/60)
        self.assertLess(e.display_hp,initial-100)
        for _ in range(70):g.update_health_trail(e,1/60)
        self.assertAlmostEqual(e.display_hp,e.hp)

    def test_boss_warning_and_alternating_attacks(self):
        g=self.game();e=g.spawn(13,200,200);e.attack=.9;e.speed=0
        g.update(.1,firing=False);self.assertGreater(e.warning,0);self.assertFalse(g.hostile)
        for _ in range(60):g.update(1/60,firing=False)
        self.assertEqual(e.boss_pattern,1);self.assertGreater(e.laser,0)

    def test_complete_encyclopedia(self):
        self.assertEqual(len(panels.ENEMIES),len(METEORS))
        self.assertTrue(all(panels.ENEMIES))
        self.assertTrue(all(panels.description(u) for u in UPGRADES))

    def test_settings_invalid_shape_and_limits(self):
        with tempfile.TemporaryDirectory() as tmp:
            path=Path(tmp)/'settings.json';path.write_text('[]')
            self.assertEqual(panels.load(path),panels.DEFAULTS)
            path.write_text('{"music": 8, "animation": -3}')
            self.assertEqual(panels.load(path)['music'],1)
            self.assertEqual(panels.load(path)['animation'],1)

if __name__=='__main__':unittest.main()
