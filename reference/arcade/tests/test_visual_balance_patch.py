import math
import unittest
import encounters
import prism
from engine import Game, NOVA_RADIUS
from upgrades import BY_ID

class VisualBalancePatchTests(unittest.TestCase):
    def test_nova_uses_one_exact_250_radius(self):
        self.assertEqual(NOVA_RADIUS,250)
        game=Game(2);game.spawn_timer=game.treasure_next=999
        game.player.stats['nova']=1;game.special_timer=7.99
        inside=game.spawn(0,game.player.x+250,game.player.y)
        outside=game.spawn(0,game.player.x+250+inside.r+2,game.player.y)
        inside.hp=outside.hp=inside.max_hp=outside.max_hp=999
        inside.speed=outside.speed=0;inside.vx=inside.vy=outside.vx=outside.vy=0
        game.update(.02,False)
        self.assertLess(inside.hp,inside.max_hp);self.assertEqual(outside.hp,outside.max_hp)
        nova=next(f for f in game.flashes if f[0]=='nova')
        self.assertEqual(nova[3],250)

    def test_amplification_never_stacks(self):
        game=Game(3);source=game.spawn(10,300,300);target=game.spawn(0,340,300)
        hp,speed=target.max_hp,target.speed
        for _ in range(10):encounters.support(game,5)
        self.assertEqual(target.buff_stacks,1)
        self.assertAlmostEqual(target.max_hp,hp*1.15)
        self.assertAlmostEqual(target.speed,speed*1.08)

    def test_prism_health_and_acceleration(self):
        game=Game(4);enemy=game.spawn(17,500,400);prism.emit(game,enemy)
        self.assertEqual([game.prism_waves[i*6].hp for i in range(3)],[2,3,4.5])
        speed_at_two=(math.degrees(prism.angle(2.001)-prism.angle(1.999))/.002)
        speed_at_four=(math.degrees(prism.angle(4.001)-prism.angle(3.999))/.002)
        self.assertAlmostEqual(speed_at_two,52.0,places=2)
        self.assertAlmostEqual(speed_at_four-speed_at_two,10.0,places=2)

    def test_shield_recharge_and_pickup_radius_cards(self):
        game=Game(5);game.spawn_timer=game.treasure_next=999
        game.player.stats['shield']=100;game.player.shield=0
        game.tick(1,0,0,False)
        self.assertAlmostEqual(game.player.shield,.5)
        game.apply(BY_ID['shield_charge_0']);game.tick(1,0,0,False)
        self.assertAlmostEqual(game.player.shield,1.06)
        self.assertEqual(BY_ID['magnet_0'].value,.105)
        self.assertEqual(BY_ID['vacuum'].value,.225)

    def test_orb_attraction_starts_at_100_and_scales_by_percent(self):
        game=Game(6);game.spawn_timer=game.treasure_next=999
        x,y=game.player.x,game.player.y
        gem=[x+105,y,6]
        game.gems.append(gem)
        game.tick(.01,0,0,False)
        self.assertEqual(len(gem),3)
        game.player.stats['magnet']=.105
        game.tick(.01,0,0,False)
        self.assertEqual(len(gem),6)

if __name__=='__main__':unittest.main()
