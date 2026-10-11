import unittest
from pathlib import Path


class V11Tests(unittest.TestCase):
    def test_hiker_font_is_bundled_and_selected(self):
        root=Path(__file__).resolve().parents[1]
        self.assertTrue((root/'HiKR-ExtraBold.ttf').is_file())
        source=(root/'main.py').read_text(encoding='utf-8')
        self.assertIn("DISPLAY_FONT=('HiKR TTF'",source)
        self.assertIn("ROOT/'HiKR-ExtraBold.ttf'",source)
