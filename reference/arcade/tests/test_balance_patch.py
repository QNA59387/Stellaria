import unittest

import panels
import math
import encounters
import prism
from config import CONTACT_DAMAGE, METEORS, METEOR_MASS, RANGED_DAMAGE
from engine import Bullet,Game,MAX_ENEMIES,combo_multiplier,_spiked_scale
from upgrades import BY_ID, UPGRADES


class BalancePatchTests(unittest.TestCase):
    def test_removed_end_meteor_keeps_data_tables_aligned(self):
        self.assertNotIn('종결 운석', [row[0] for row in METEORS])
        self.assertEqual(len(METEORS), len(panels.ENEMIES))
        self.assertEqual(len(METEORS), len(METEOR_MASS))
        self.assertEqual(len(METEORS), len(CONTACT_DAMAGE))
        self.assertEqual(len(METEORS), len(RANGED_DAMAGE))

    def test_health_cards_use_five_point_steps(self):
        for card in UPGRADES:
            if card.effect == 'hp':
                self.assertEqual(card.value % 5, 0, card.name)

    def test_attack_speed_card_efficiency(self):
        self.assertEqual(BY_ID['rapid_0'].value, .12)
        self.assertEqual(BY_ID['nova_engine'].value, 1.44)

    def test_prism_original_health_and_faster_wave(self):
        game=Game(4); enemy=game.spawn(17,500,400)
        prism.emit(game,enemy)
        self.assertEqual([game.prism_waves[i*6].hp for i in range(3)], [2,3,4.5])
        radii=[game.prism_waves[i*6].radius for i in range(3)]
        enemy.prism_age=2; prism.update(game,1)
        self.assertEqual([game.prism_waves[i*6].radius-radii[i] for i in range(3)], [19.5,29.25,48.75])

    def test_final_boss_and_rush_follow_mid_boss_kills(self):
        game=Game(8); game.elapsed=180; game.boss_spawned=True
        mid=game.spawn(13,1100,650); game.boss_intro=0; mid.hp=0
        game.update(.01,False)
        self.assertAlmostEqual(game.final_due,game.elapsed+120)
        game.elapsed=game.final_due; game.update(.01,False)
        final=next(enemy for enemy in game.enemies if enemy.kind==14)
        game.boss_intro=0; final.hp=0; game.update(.02,False)
        self.assertAlmostEqual(game.rush_next-game.elapsed,30,delta=.02)

    def test_boss_mass_and_late_growth(self):
        self.assertTrue(math.isinf(METEOR_MASS[13]))
        self.assertTrue(math.isinf(METEOR_MASS[14]))
        at_five=_spiked_scale(300,.18)
        self.assertAlmostEqual(_spiked_scale(400,.18),at_five*2)

    def test_homing_round_keeps_launch_target(self):
        game=Game(3);game.player.stats['homing']=1
        first=game.spawn(0,200,200);second=game.spawn(0,900,500)
        game.target=first;game.shot(640,340,0,10)
        self.assertEqual(game.bullets[-1].target_uid,first.uid)
        game.target=second
        self.assertEqual(game.bullets[-1].target_uid,first.uid)

    def test_orbit_shield_blocks_one_hit_without_health_pool(self):
        game=Game(5);source=game.spawn(23,200,200);target=game.spawn(0,230,200)
        source.support_timer=0;encounters.support(game,.01)
        self.assertEqual(target.ally_shields[0][1],1)
        before=target.hp;encounters.damage_enemy(target,10,game)
        self.assertEqual(target.hp,before);self.assertFalse(target.ally_shields)

    def test_leech_heals_on_kill_instead_of_hit(self):
        game=Game(6);game.player.hp=50;game.player.max_hp=100;game.player.stats['leech']=2
        enemy=game.spawn(0,1100,650);enemy.hp=0;game.spawn_timer=999;game.treasure_next=999
        game.update(.02,False)
        self.assertAlmostEqual(game.player.hp,54,delta=.05)

    def test_runtime_enemy_cap_and_two_shots_per_second(self):
        game=Game(7);game.player.hp=game.player.max_hp=10**6;game.player.invincible=99
        for index in range(MAX_ENEMIES):game.spawn(0,80+(index%10)*100,150+(index//10)*180)
        game.spawn_timer=0;game.treasure_next=999;game.update(.02,False)
        self.assertLessEqual(len(game.enemies),MAX_ENEMIES)
        game.enemies=game.enemies[:1];game.fire_timer=0;game.update(.02,True)
        self.assertAlmostEqual(game.fire_timer,.5,delta=.03)

    def test_orbit_shield_breaks_on_first_attack(self):
        game=Game(9);source=game.spawn(23,200,200);target=game.spawn(0,230,200)
        source.support_timer=0;encounters.support(game,.01)
        before=target.hp;encounters.damage_enemy(target,2,game);encounters.damage_enemy(target,3,game)
        self.assertFalse(target.ally_shields)
        self.assertEqual(target.hp,before-3)

    def test_combo_curve_reaches_five_at_three_thousand(self):
        expected=(1.1,1.2,1.3,1.4,1.5,1.6,1.7,1.8,1.9,2,2.5,3,3.5,4,4.5,5)
        thresholds=(5,15,30,50,80,120,175,250,350,500,700,950,1250,1650,2200,3000)
        self.assertEqual(tuple(combo_multiplier(value) for value in thresholds),expected)
        self.assertLess(combo_multiplier(2999),5)


if __name__ == '__main__':
    unittest.main()
