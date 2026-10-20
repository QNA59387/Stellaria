"""Joins the boss pattern frames from tests/boss_gif_capture.gd into GIFs (BOSS_DESIGN.md section 8).

validation/boss_gifs/frames/<id>-s<phase>-<kind>/NNN.png -> validation/boss_gifs/<id>-<name>-s<phase>.gif
Frames are scaled to 640x360 so the files stay small. Run with: python -I tests/boss_gif_make.py
"""
from pathlib import Path
from PIL import Image

NAMES = {1: "조준레이저", 2: "돌진", 3: "정지전환링", 4: "나선", 5: "표시폭발", 6: "AoE연속", 7: "안전한원",
         8: "소환체연결", 9: "약점노출", 10: "예측부채꼴", 11: "도형탄막", 12: "추적분열구", 13: "시계레이저",
         14: "레이저격자", 15: "따라오는장판", 16: "중력우물", 17: "구역소멸", 18: "모서리쓸기", 19: "방패사격", 20: "분신", 21: "유성낙하", 22: "탄막커튼"}
BOSS = {"13": "중간", "14": "최종"}

root = Path(__file__).resolve().parents[1] / "validation" / "boss_gifs"
made = 0
for folder in sorted((root / "frames").iterdir()):
    if not folder.is_dir():
        continue
    id_text, phase_text, kind = folder.name.split("-")
    frames = [Image.open(p).convert("RGB").resize((640, 360), Image.LANCZOS) for p in sorted(folder.glob("*.png"))]
    if not frames:
        continue
    pattern = int(id_text)
    out = root / f"{pattern:02d}-{NAMES[pattern]}-{BOSS[kind]}-{phase_text}.gif"
    frames[0].save(out, save_all=True, append_images=frames[1:], duration=int(1000 / 12), loop=0, optimize=True)
    made += 1
print(f"GIFS {made}")
