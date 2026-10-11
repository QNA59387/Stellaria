import unittest
from pathlib import Path

from config import METEORS
from engine import Bullet,Game
from upgrades import choices,tier_probabilities


class CountingRandom:
    def __init__(self,roll):self.roll=roll;self.draws=0
    def random(self):return self.roll
    def choices(self,values,weights):self.draws+=1;return [values[0]]
    def choice(self,values):return values[0]


class V16Tests(unittest.TestCase):
    def test_progression_and_boss_health(self):
        self.assertEqual(Game().next_xp,90)
        self.assertEqual(METEORS[13][1],22500)
        self.assertEqual(METEORS[14][1],42000)
        game=Game();self.assertEqual(game.damage(),10)
        self.assertNotEqual(game.enemy_damage(6,True),game.enemy_damage(9,True))
        early=game.enemy_damage(4);game.elapsed=120
        self.assertGreater(game.enemy_damage(4),early)

    def test_luck_multiplier_weights_higher_rarities(self):
        base=tier_probabilities({},10,1.0)
        lucky=tier_probabilities({},10,1.8)
        self.assertGreater(lucky[5],base[5])
        random_source=CountingRandom(.1);choices({},10,random_source,1.2)
        self.assertEqual(random_source.draws,3)
        self.assertAlmostEqual(sum(tier_probabilities({},10,1.8).values()),1.0)

    def test_special_attacks_wait_until_visible(self):
        game=Game(3);game.spawn_timer=999;game.treasure_next=999
        laser=game.spawn(9,-50,300);dash=game.spawn(4,-50,300)
        laser.speed=dash.speed=0;laser.attack=dash.attack=0
        game.update(1,firing=False)
        self.assertEqual((laser.warning,laser.laser,dash.warning,dash.dash),(0,0,0,0))

    def test_freeze_period_and_percent_burn(self):
        game=Game(4);game.spawn_timer=999;game.treasure_next=999;game.player.stats['freeze']=1
        target=game.spawn(0,300,300);target.speed=0
        game.update(.02,firing=False)
        self.assertTrue(game.fields);self.assertAlmostEqual(game.freeze_timer,3,delta=.03)
        game.player.stats['freeze']=3;game.freeze_timer=0;game.update(.02,firing=False)
        self.assertAlmostEqual(game.freeze_timer,1,delta=.03)
        game.bullets=[Bullet(target.x,target.y,0,0,1,burn=2)];game.update(.02,firing=False)
        self.assertAlmostEqual(target.burn,target.max_hp*.0085)

    def test_action_sounds_are_bundled(self):
        root=Path(__file__).resolve().parents[1]
        for name in ('laser.wav','teleport.wav','dash.wav'):
            self.assertGreater((root/name).stat().st_size,1000)


if __name__=='__main__':unittest.main()
