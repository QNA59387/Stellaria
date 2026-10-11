import math
import random
import unittest
from collections import Counter
from engine import Game,Bullet
from upgrades import choices,tier_probabilities,BY_ID
import rush,prism,encounters

class LiveReworkTests(unittest.TestCase):
    def test_rush_physical_approach_locked_warning_full_cycle(self):
        g=Game(4);e=g.spawn(26);self.assertEqual(e.rush_stage,'approach')
        self.assertTrue(rush.outside(e))
        start=e.x,e.y
        rush.update(g,e,.01)
        self.assertGreater(math.dist(start,(e.x,e.y)),0)
        for _ in range(100):
            rush.update(g,e,.01)
            if e.rush_stage=='warning':break
        self.assertEqual(e.warning,rush.WARNING)
        aim=e.aim;velocity=e.vx,e.vy
        g.player.x+=70;rush.update(g,e,.5)
        self.assertEqual(e.aim,aim);self.assertEqual((e.vx,e.vy),velocity)
        for _ in range(200):
            rush.update(g,e,.01)
            if e.rush_stage=='chase':break
        self.assertEqual(e.rush_timer,5.)
        for _ in range(499):rush.update(g,e,.01)
        self.assertEqual(e.rush_stage,'chase')
        for _ in range(3):rush.update(g,e,.01)
        self.assertEqual(e.rush_stage,'exit')
        for _ in range(100):
            rush.update(g,e,.01)
            if e.rush_stage=='approach':break
        self.assertEqual(e.rush_stage,'approach')

    def test_rush_multiple_and_minimum_spawn_interval(self):
        g=Game(2);g.spawn(26);g.elapsed=301;g.rush_next=300;g.spawn_timer=100
        g.update(.01,firing=False)
        self.assertEqual(sum(e.kind==26 for e in g.enemies),2)
        self.assertEqual(rush.spawn_interval(300),36)
        self.assertEqual(rush.spawn_interval(600),24)
        self.assertEqual(rush.spawn_interval(100000),12)

    def test_luck_is_level_not_draw_count_and_queues(self):
        g=Game(3);g.level=9;g.draw_count=2;g.spawn_timer=100;g.player.stats['luck']=.5
        g.xp=g.next_xp*100;g.update(.01,firing=False)
        self.assertEqual(g.level,10);self.assertEqual(g.luck_multiplier,15)
        self.assertTrue(all(u.tier>=2 for u in g.cards))
        before=list(g.cards);g.update(1,firing=False)
        self.assertEqual(g.cards,before);self.assertEqual(g.level,10)
        self.assertAlmostEqual(sum(g.card_probabilities.values()),1)
        self.assertEqual(g.card_probabilities,tier_probabilities(g.owned,10,15,2))
        g.apply(g.cards[0]);g.update(.01,firing=False)
        self.assertEqual(g.level,11);self.assertFalse(g.luck_roulette)

    def test_sampling_matches_displayed_probabilities(self):
        expected=tier_probabilities({},10,10,2);rng=random.Random(81);counts=Counter()
        for _ in range(6000):
            cards=choices({},10,rng,10,2)
            self.assertEqual(len({u.id for u in cards}),3)
            counts.update(u.tier for u in cards)
        for tier,p in expected.items():self.assertAlmostEqual(counts[tier]/18000,p,delta=.015)

    def test_prism_eighteen_edges_independent_and_expire(self):
        g=Game(4);e=g.spawn(17,500,400);prism.emit(g,e)
        self.assertEqual(len(g.prism_waves),18)
        w=g.prism_waves[0];x,y,tx,ty=w.line
        g.bullets=[Bullet((x+tx)/2,(y+ty)/2,0,0,1000,r=1)]
        prism.intercept(g,.01)
        self.assertEqual(sum(edge.hp<=0 for edge in g.prism_waves),1)
        self.assertLess(g.bullets[0].y,0)
        prism.update(g,.1);self.assertEqual(len(g.prism_waves),17)
        e.hp=0;prism.update(g,.1);self.assertFalse(g.prism_waves)

    def test_prism_individual_age_rotation_and_speeds(self):
        g=Game(1);g.elapsed=500;e=g.spawn(17,500,400);prism.emit(g,e)
        radii=[g.prism_waves[i*6].radius for i in range(3)]
        e.prism_age=2;prism.update(g,1)
        for i,speed in enumerate((19.5,29.25,48.75)):
            self.assertAlmostEqual(g.prism_waves[i*6].radius-radii[i],speed)
        self.assertAlmostEqual(math.degrees(prism.angle(2)),94.0)

    def test_buff_permanent_capped_and_range(self):
        g=Game(5);source=g.spawn(10,200,200);target=g.spawn(0,250,200);far=g.spawn(0,900,200)
        hp,speed=target.max_hp,target.speed;farhp=far.max_hp
        for _ in range(6):encounters.support(g,5)
        self.assertEqual(target.buff_stacks,1)
        self.assertAlmostEqual(target.max_hp,hp*1.15);self.assertAlmostEqual(target.speed,speed*1.08)
        self.assertEqual(far.max_hp,farhp)
        source.hp=0;encounters.support(g,20)
        self.assertAlmostEqual(target.max_hp,hp*1.15)

if __name__=='__main__':unittest.main()
