"""Widest drawn extent of every codex picture (tests/visual_fixes_capture.gd -- measure).

Reads validation/vf_measure/<kind>-<n>.png (the 630x630 preview viewport over its animation, drawn at
half its codex size so nothing is cut off) and
prints, per kind, the largest distance from the centre at which a pixel is clearly brighter than the
background, as a fraction of the half width, and the zoom factor that keeps it inside with padding.
Run with: python -I tests/vf_preview_bounds.py
"""
from pathlib import Path
from PIL import Image

root = Path(__file__).resolve().parents[1] / "validation" / "vf_measure"
BACK = (5, 8, 23)
PAD = 0.90  # the furthest drawn pixel may reach 90% of the half width
LIMIT = 150  # brightness over the background that counts as drawn (soft glow below it may fade off the edge)
result = {}
for path in sorted(root.glob("*.png")):
    kind = int(path.stem.split("-")[0])
    im = Image.open(path).convert("RGB")
    w, h = im.size
    px = im.load()
    cx, cy = w / 2, h / 2
    far = 0.0
    for y in range(0, h, 3):
        for x in range(0, w, 3):
            r, g, b = px[x, y]
            if abs(r - BACK[0]) + abs(g - BACK[1]) + abs(b - BACK[2]) > LIMIT:
                d = max(abs(x - cx), abs(y - cy)) / (w / 2)
                far = max(far, d)
    result[kind] = max(result.get(kind, 0.0), far * 2.0)  # captured at half size
for kind in sorted(result):
    far = result[kind]
    print(f"{kind}: reach {far:.3f} scale {min(1.0, PAD / far) if far > 0 else 1.0:.3f}")
