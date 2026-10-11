import unittest
from types import SimpleNamespace
from badges import BADGES,evaluate,assign_red_orders

class BadgeTests(unittest.TestCase):
    def test_core_metrics_and_boss_speed(self):
        values={badge.metric:badge.thresholds[3] for badge in BADGES}
        self.assertTrue(all(tier==4 for tier in evaluate(values).values()))
        values.update({badge.metric:badge.thresholds[4] for badge in BADGES})
        self.assertTrue(all(tier==5 for tier in evaluate(values).values()))
        values['mid_boss_time']=None;values['final_boss_time']=241
        result=evaluate(values)
        self.assertEqual(result['mid_speed'],0);self.assertEqual(result['final_speed'],0)

    def test_every_badge_explains_what_is_measured(self):
        self.assertTrue(all(badge.description.strip() for badge in BADGES))

    def test_special_order_is_per_participant_and_not_diamond(self):
        badges={badge.id:(5 if badge.id=='score' else 0) for badge in BADGES}
        rows=[{'name':'diamond only','date':'0','id':'z','badges':{'score':4}},
              {'name':'20501 A','date':'1','id':'a','badges':{'score':5}},
              {'name':'20501 A','date':'2','id':'b','badges':{'score':5}},
              {'name':'20502 B','date':'3','id':'c','badges':{'score':5}}]
        self.assertEqual(assign_red_orders(badges,rows,'20503 C')['score'],3)
        self.assertEqual(assign_red_orders(badges,rows,'20501 A')['score'],1)

if __name__=='__main__':unittest.main()
