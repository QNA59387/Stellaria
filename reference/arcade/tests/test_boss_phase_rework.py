import math
import unittest

import encounters
from engine import Bullet, Game
from upgrades import UPGRADES, SPECIAL_UPGRADES


class BossPhaseReworkTests(unittest.TestCase):
    def test_mid_boss_summons_three_tough_meteors_three_seconds_apart(self):
        game = Game(11)
        boss = game.spawn(13, 640, 400)
        boss.phase = 2
        encounters.summon_mid_meteors(game, boss)
        self.assertEqual(sorted(round(mark['delay'], 1) for mark in game.boss_summons), [.7, 3.7, 6.7])
        for expected in (1, 2, 3):
            encounters.update_hazards(game, .7 if expected == 1 else 3.)
            self.assertEqual(len([h for h in game.boss_hazards if h.get('tether')]), expected)
        for hazard in game.boss_hazards:
            if hazard.get('tether'):
                child = next(enemy for enemy in game.enemies if enemy.uid == hazard['child_uid'])
                self.assertEqual(child.hp, child.max_hp)
                self.assertGreater(child.max_hp, game.spawn(0, 100, 100).max_hp)

    def test_chest_luck_adds_points_and_obsolete_cards_are_gone(self):
        game = Game(12)
        game.player.stats['chest_luck'] = .05
        probabilities = game.chest_tier_probabilities()
        self.assertAlmostEqual(probabilities[2] / probabilities[0], 14 / 62)
        self.assertAlmostEqual(probabilities[7], .01)
        self.assertAlmostEqual(sum(probabilities.values()), 1)
        self.assertNotIn('chest_drop', [card.effect for card in UPGRADES])
        self.assertNotIn('special_seal', [card.effect for card in SPECIAL_UPGRADES])
        self.assertNotIn('special_treasure', [card.effect for card in SPECIAL_UPGRADES])

    def test_special_reroll_and_wish_have_playable_effects(self):
        game=Game(13);game.level=20
        reroll=next(card for card in SPECIAL_UPGRADES if card.effect=='special_reroll')
        wish=next(card for card in SPECIAL_UPGRADES if card.effect=='special_wish')
        game.apply_special(reroll);self.assertEqual(game.card_rerolls,1)
        game.cards=game.rng.sample([card for card in UPGRADES if card.tier<7],3)
        old=game.cards[0];self.assertTrue(game.reroll_card(0));self.assertNotEqual(game.cards[0],old);self.assertEqual(game.card_rerolls,0)
        game.cards=[];game.special_draw=True;game.special_picks=0
        game.apply_special(wish);self.assertEqual(game.wish_tokens,1)

        draw=Game(15);draw.level=19;draw.player.stats['special_wish']=1;draw.wish_tokens=1
        draw.xp=draw.next_xp
        draw.tick(.01,0,0,False)
        self.assertTrue(draw.cards)
        self.assertTrue(all(card.tier==4 for card in draw.cards))
        self.assertEqual(draw.wish_tokens,0)

    def test_score_and_combo_specials_stack_every_pick(self):
        game=Game(16);game.score=1000
        score=next(card for card in SPECIAL_UPGRADES if card.effect=='special_score')
        combo=next(card for card in SPECIAL_UPGRADES if card.effect=='special_combo')
        game.apply_special(score);game.apply_special(score)
        self.assertEqual(game.score,2250)
        game.special_picks=0;game.special_draw=True;game.cards=[]
        game.apply_special(combo);game.apply_special(combo)
        self.assertEqual(game.combo_guards,2)

    def test_meteor_catalog_unlocks_on_kill_not_sight(self):
        game=Game(14);enemy=game.spawn(0,500,400);enemy.screen_time=4
        game.tick(.01,0,0,False);self.assertNotIn(0,game.discovered)
        enemy.hp=0;game.tick(.01,0,0,False);self.assertIn(0,game.discovered)

    def test_final_core_is_much_weaker_than_mid_core_relative_to_boss_health(self):
        game = Game(9)
        mid = game.spawn(13, 500, 400)
        final = game.spawn(14, 700, 400)
        encounters.summon_boss_core(game, mid)
        encounters.summon_boss_core(game, final)
        mid_core, final_core = game.boss_cores
        self.assertAlmostEqual(mid_core.max_hp / mid.max_hp, .035)
        self.assertAlmostEqual(final_core.max_hp / final.max_hp, .015)

    def test_core_blocks_damage_then_deals_ten_percent_on_break(self):
        game = Game(3)
        game.elapsed = 61
        boss = game.spawn(13, 650, 400)
        boss.core_cycle = 2
        boss.special_timer = 0
        encounters.boss_special(game, boss, .01, True)
        self.assertEqual(len(game.boss_cores), 1)
        starting_hp = boss.hp
        self.assertEqual(encounters.damage_enemy(boss, 500, game), 0)
        self.assertEqual(boss.hp, starting_hp)
        core = game.boss_cores[0]
        game.bullets.append(Bullet(core.x, core.y, 0, 0, core.hp + 1))
        game.tick(.01, 0, 0, False)
        self.assertFalse(game.boss_cores)
        self.assertAlmostEqual(boss.hp / boss.max_hp, .90)

    def test_absorption_triggers_overdrive_without_healing(self):
        for kind, phase, ceiling in ((13, 2, .5), (14, 2, .67), (14, 3, .34)):
            with self.subTest(kind=kind, phase=phase):
                game = Game(4)
                boss = game.spawn(kind, 650, 400)
                boss.phase = phase
                boss.hp = boss.max_hp * (ceiling - .02)
                encounters.summon_boss_core(game, boss)
                game.boss_cores[0].life = .01
                encounters.update_boss_cores(game, .02)
                self.assertAlmostEqual(boss.hp, boss.max_hp * (ceiling - .02))
                self.assertEqual(boss.overdrive_timer, 10)
                self.assertFalse(game.boss_cores)

    def test_final_arena_shrinks_and_pauses_for_core(self):
        game = Game(5)
        boss = game.spawn(14, 650, 400)
        boss.phase = 3
        game.boss_arena_radius = 500
        encounters.update_hazards(game, 1.)
        self.assertLess(game.boss_arena_radius, 500)
        encounters.summon_boss_core(game, boss)
        radius = game.boss_arena_radius
        core = game.boss_cores[0]
        self.assertLess(math.hypot(core.x - 640, core.y - 350) + core.r, radius)
        encounters.update_hazards(game, 1.)
        self.assertEqual(game.boss_arena_radius, radius)

    def test_boss_specific_specials_and_no_ambient_spawns(self):
        mid = Game(6)
        mid.elapsed = 181
        mid.boss_spawned = True
        boss = mid.spawn(13, 650, 400)
        boss.core_cycle = 1
        boss.special_timer = 0
        encounters.boss_special(mid, boss, .01, True)
        self.assertEqual(len(mid.boss_teleports), 1)
        mid.spawn_timer = 0
        mid.tick(.01, 0, 0, False)
        self.assertEqual([enemy.kind for enemy in mid.enemies], [13])

        final = Game(7)
        boss = final.spawn(14, 650, 400)
        boss.core_cycle = 1
        boss.special_timer = 0
        encounters.boss_special(final, boss, .01, True)
        self.assertEqual(len(final.hostile), 5)
        self.assertTrue(all(bullet.homing_timer > 0 for bullet in final.hostile))


if __name__ == '__main__':
    unittest.main()
