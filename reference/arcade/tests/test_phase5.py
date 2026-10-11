import unittest
from pathlib import Path

from engine import Game


class Phase5Tests(unittest.TestCase):
    def test_valid_hit_resets_combo_but_invincible_hit_does_not(self):
        game = Game()
        game.combo = 15
        game.hurt(5)
        self.assertEqual(game.combo, 0)
        game.combo = 9
        game.hurt(5)
        self.assertEqual(game.combo, 9)

    def test_give_up_has_confirmation_gate(self):
        root = Path(__file__).resolve().parents[1]
        main_source = (root/"main.py").read_text(encoding="utf-8")
        panel_source = (root/"panels.py").read_text(encoding="utf-8")
        self.assertIn("give_up_confirm=True", main_source)
        self.assertIn("정말로 포기하시겠습니까?", panel_source)
        self.assertIn("confirm_give_up", main_source)

    def test_removed_probability_copy(self):
        source = (Path(__file__).resolve().parents[1]/"panels.py").read_text(encoding="utf-8")
        self.assertNotIn("행운은 상위 등급의 가중치를 직접 높입니다. 추가 추첨은 사용하지 않습니다.", source)
        self.assertIn("text('미리보기'", source)


if __name__ == "__main__":
    unittest.main()
