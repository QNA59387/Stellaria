import unittest
import tempfile
import random
from pathlib import Path
from engine import Game
from upgrades import choices, UPGRADES, BY_ID
from config import WEIGHTS
from storage import Scores

class GameTests(unittest.TestCase):
    def test_arena_mouse_target_and_click(self):
        g=Game(5); g.spawn(0,150,150); g.spawn(0,900,500)
        g.mouse=(910,500); g.update(.02)
        self.assertEqual(g.target.uid,2)
        g.destination=(700,340); x=g.player.x; g.update(.1)
        self.assertGreater(g.player.x,x)
        g.update(.02,-1,0); self.assertIsNone(g.destination)
        h=Game(7)
        for _ in range(100): h.spawn(0)
        self.assertTrue(any(e.x<0 for e in h.enemies))
        self.assertTrue(any(e.x>1280 for e in h.enemies))
        self.assertTrue(any(e.y<0 for e in h.enemies))
        self.assertTrue(any(e.y>720 for e in h.enemies))

    def test_floor_xp_and_lucky(self):
        g=Game(); g.gems=[[50,50,6]]; g.update(.2)
        self.assertEqual(g.gems,[[50,50,6]])
        g.level=4; g.elapsed=60; g.xp=999; g.update(.02)
        self.assertEqual(g.level,5); self.assertTrue(g.lucky);self.assertEqual(g.luck_multiplier,1.2)

    def test_catalog(self):
        self.assertEqual(sum(WEIGHTS),1000)
        self.assertEqual(len(UPGRADES),119)
        self.assertEqual(len(BY_ID),119)

    def test_cards(self):
        rng=random.Random(4)
        for _ in range(1000):
            cards=choices({},1,rng)
            self.assertEqual(len({c.id for c in cards}),3)
            self.assertTrue(all(c.tier<6 for c in cards))
        owned={'ruler':1}
        for _ in range(100): self.assertTrue(all(c.tier<6 for c in choices(owned,30,rng)))

    def test_pause_and_end(self):
        g=Game(1); g.cards=choices({},1)
        g.update(.2); self.assertEqual(g.elapsed,0)
        g.cards=[]; g.elapsed=299.99; g.update(.1)
        self.assertFalse(g.over); self.assertGreater(g.elapsed,300)
        self.assertTrue(g.final_spawned)
        g.finish(False); score=g.score; g.finish(False); self.assertEqual(score,g.score)

    def test_revive(self):
        g=Game(); g.player.stats['revive']=1
        g.hurt(999); self.assertFalse(g.over)
        g.player.invincible=0; g.hurt(999); self.assertTrue(g.over)

    def test_every_upgrade_and_full_run(self):
        g=Game(42)
        for u in UPGRADES: g.apply(u)
        g.player.max_hp=g.player.hp=1000000
        for kind in range(14): g.spawn(kind,640,550)
        for i in range(18001):
            if g.cards: g.apply(g.cards[0])
            g.update(1/60, (i//180)%3-1,0)
            g.events.clear()
            if g.over: break
        self.assertFalse(g.over)
        self.assertGreater(g.score,6000)

    def test_boss_schedule_and_phase(self):
        g=Game(); g.elapsed=179.99; g.update(.02)
        self.assertTrue(any(e.kind==13 for e in g.enemies))
        g.elapsed=299.99; g.update(.02)
        boss=next(e for e in g.enemies if e.kind==14)
        boss.hp=boss.max_hp*.49; g.update(.02)
        self.assertEqual(boss.phase,2)
        g.elapsed=700; g.update(.02); self.assertFalse(g.over)

    def test_storage(self):
        with tempfile.TemporaryDirectory() as tmp:
            path=Path(tmp)/'scores.json'; s=Scores(path)
            s.save('A',100,630,'a',{})
            s.save('B',100,20,'b',{})
            rows=s.save('B',100,20,'b',{})
            self.assertEqual(len(rows),2); self.assertEqual(rows[0]['name'],'B')
            path.write_text('{broken',encoding='utf-8')
            self.assertEqual(s.load(),[])
            s.save('C',200,10,'c',{})
            self.assertEqual(len(list(Path(tmp).glob('scores-corrupt-*'))),1)
            self.assertEqual(s.load()[0]['name'],'C')

if __name__=='__main__': unittest.main()
