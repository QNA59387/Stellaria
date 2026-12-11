"""Composite the real generated crystal geometry at the game's 30..54 px sizes."""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

from generate_xp_crystals import COLORS, ROOT, normalize, tier_geometry
from render_xp_crystal_preview import face_normal, view


SOURCE = ROOT / "validation" / "20261022-perf-mixed.png"
OUT = ROOT / "validation" / "xp3d_ingame_preview.png"


def icon(tier, size):
    ss = 5
    canvas = size * ss
    tris = [[view(p) for p in tri] for tri in tier_geometry(tier)]
    xs = [p[0] for tri in tris for p in tri]
    ys = [p[1] for tri in tris for p in tri]
    scale = min(canvas * 0.78 / (max(xs) - min(xs)), canvas * 0.82 / (max(ys) - min(ys)))
    cx = canvas * 0.5 - (min(xs) + max(xs)) * 0.5 * scale
    cy = canvas * 0.5 + (min(ys) + max(ys)) * 0.5 * scale
    base = tuple(int(c * 255) for c in COLORS[tier][:3])
    glow = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((canvas * 0.17, canvas * 0.10, canvas * 0.83, canvas * 0.90), fill=(*base, 115))
    glow = glow.filter(ImageFilter.GaussianBlur(max(2, canvas // 14)))
    out = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    out.alpha_composite(glow)
    draw = ImageDraw.Draw(out)
    light = normalize((-0.45, 0.75, 0.85))
    for tri in sorted(tris, key=lambda t: sum(p[2] for p in t) / 3.0):
        n = face_normal(tri)
        lambert = max(0.0, sum(n[i] * light[i] for i in range(3)))
        shade = 0.50 + 0.72 * lambert
        fill = tuple(max(0, min(255, int(v * shade + 30))) for v in base)
        pts = [(cx + p[0] * scale, cy - p[1] * scale) for p in tri]
        draw.polygon(pts, fill=(*fill, 242))
        draw.line((*pts, pts[0]), fill=(238, 248, 255, 205), width=max(2, ss // 2))
    return out.resize((size, size), Image.Resampling.LANCZOS)


def main():
    background = Image.open(SOURCE).convert("RGBA").resize((1280, 720), Image.Resampling.LANCZOS)
    # A quiet strip uses the game's own dark translucent UI language while leaving the battle visible.
    panel = Image.new("RGBA", background.size, (0, 0, 0, 0))
    pd = ImageDraw.Draw(panel)
    pd.rounded_rectangle((82, 70, 1198, 196), radius=18, fill=(3, 8, 22, 205), outline=(64, 220, 238, 145), width=2)
    pd.text((106, 88), "EXPERIENCE CRYSTAL · IN-GAME SIZE", fill=(205, 240, 248, 235))
    background.alpha_composite(panel)
    draw = ImageDraw.Draw(background)
    sizes = [30, 36, 42, 48, 54]
    centers = [190, 410, 630, 850, 1070]
    for tier, (size, x) in enumerate(zip(sizes, centers)):
        sprite = icon(tier, size)
        background.alpha_composite(sprite, (x - size // 2, 116 - size // 2))
        draw.text((x, 160), f"{tier + 1}단계  {size}px", anchor="mm", fill=(210, 220, 235, 230))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    background.save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()
