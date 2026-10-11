import unittest
from pathlib import Path

from engine import Game
from upgrades import BY_ID
import panels


class V14Tests(unittest.TestCase):
    def test_upgrade_card_reports_current_total_only(self):
        game=Game()
        for _ in range(3): game.apply(BY_ID['engine_0'])
        shown=panels.comparison(game,BY_ID['engine_0'])
        self.assertEqual('현재 +21.0%',shown)
        self.assertNotIn('선택 후',shown)

    def test_damage_feedback_is_red_hit_number_data(self):
        game=Game();game.hurt(25)
        self.assertEqual((-25,'hit'),(game.numbers[-1][2],game.numbers[-1][-1]))
        game.tick(.1,0,0,False)
        self.assertEqual('hit',game.numbers[-1][-1])

    def test_nebula_shader_keeps_flow_and_menu_support(self):
        source=(Path(__file__).resolve().parents[1]/'space.frag').read_text(encoding='utf-8')
        self.assertIn('vec2 vapor',source)
        self.assertIn('vec3(.28,.045,.46)',source)

    def test_burn_ticks_and_enemy_hits_have_feedback(self):
        from engine import Bullet
        game=Game(2);game.spawn_timer=999;game.treasure_next=999
        enemy=game.spawn(0,100,100)
        game.bullets=[Bullet(100,100,0,0,1,burn=1)]
        game.update(.02,firing=False)
        self.assertGreater(enemy.hit_flash,0)
        game.update(.4,firing=False)
        self.assertTrue(any('burn' in value[4:] for value in game.numbers))

    def test_player_bullet_speed_is_halved(self):
        import math
        game=Game();game.shot(0,0,0,1)
        self.assertAlmostEqual(math.hypot(game.bullets[-1].vx,game.bullets[-1].vy),265)
