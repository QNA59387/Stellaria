import unittest
from types import SimpleNamespace
import display

class DisplayScalingTests(unittest.TestCase):
    def test_actual_gl_screen_wins_over_dpi_report(self):
        window=SimpleNamespace(
            ctx=SimpleNamespace(screen=SimpleNamespace(size=(1600,900))),
            get_framebuffer_size=lambda:(1920,1080))
        self.assertEqual(display.framebuffer_size(window),(1600,900))
        self.assertEqual(display.fit(*display.framebuffer_size(window)),(0,0,1600,900))

    def test_non_widescreen_letterbox_and_mouse_mapping(self):
        self.assertEqual(display.fit(1600,1000),(0,50,1600,900))
        self.assertEqual(display.unproject(800,500,1600,1000,1600,1000),(640,360))

if __name__=='__main__':unittest.main()
