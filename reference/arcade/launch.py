"""동봉된 Arcade를 우선 사용하고 실패 원인을 파일에 보존한다."""
import sys
import traceback
from pathlib import Path

ROOT = Path(__file__).resolve().parent
PACKAGES = ROOT / 'runtime' / 'Lib' / 'site-packages'
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(PACKAGES))

try:
    import os
    import pyglet
    pyglet.options['debug_gl']=os.environ.get('STELLARIA_DEBUG_GL')=='1'
    import arcade
    from arcade.gl import geometry
    from main import MeteorWindow
    window = MeteorWindow()
    arcade.run()
except Exception:
    report = 'Python: ' + sys.executable + '\n'
    report += 'Arcade: ' + str(getattr(sys.modules.get('arcade'), '__file__', 'not loaded')) + '\n'
    report += traceback.format_exc()
    (ROOT / 'launch-error.txt').write_text(report, encoding='utf-8')
    print(report)
    raise SystemExit(1)
