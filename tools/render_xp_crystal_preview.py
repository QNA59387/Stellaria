"""Render the generated XP crystal geometry to one quiet comparison sheet."""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

from generate_xp_crystals import COLORS, ROOT, normalize, tier_geometry


OUT = ROOT / "validation" / "xp3d_preview.png"
CELL_W, CELL_H = 280, 340
MARGIN = 28


def view(point):
    x, y, z = point
    yaw, pitch = math.radians(-24), math.radians(-8)
    cy, sy = math.cos(yaw), math.sin(yaw)
    x, z = x * cy + z * sy, -x * sy + z * cy
    cp, sp = math.cos(pitch), math.sin(pitch)
    y, z = y * cp - z * sp, y * sp + z * cp
    return x, y, z


def face_normal(tri):
    a, b, c = tri
    ab = (b[0] - a[0], b[1] - a[1], b[2] - a[2])
    ac = (c[0] - a[0], c[1] - a[1], c[2] - a[2])
    return normalize((ab[1] * ac[2] - ab[2] * ac[1], ab[2] * ac[0] - ab[0] * ac[2], ab[0] * ac[1] - ab[1] * ac[0]))


def render_tier(tier):
    tris = [[view(p) for p in tri] for tri in tier_geometry(tier)]
    xs = [p[0] for tri in tris for p in tri]
    ys = [p[1] for tri in tris for p in tri]
    scale = min((CELL_W - 50) / (max(xs) - min(xs)), (CELL_H - 78) / (max(ys) - min(ys)))
    cx = CELL_W * 0.5 - (min(xs) + max(xs)) * 0.5 * scale
    cy = CELL_H * 0.48 + (min(ys) + max(ys)) * 0.5 * scale

    base = tuple(int(c * 255) for c in COLORS[tier][:3])
    glow = Image.new("RGBA", (CELL_W, CELL_H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    box = (36, 18, CELL_W - 36, CELL_H - 38)
    gd.ellipse(box, fill=(*base, 32))
    glow = glow.filter(ImageFilter.GaussianBlur(24))

    image = Image.new("RGBA", (CELL_W, CELL_H), (6, 9, 18, 255))
    image.alpha_composite(glow)
    draw = ImageDraw.Draw(image)
    light = normalize((-0.45, 0.75, 0.85))
    for tri in sorted(tris, key=lambda t: sum(p[2] for p in t) / 3.0):
        n = face_normal(tri)
        lambert = max(0.0, sum(n[i] * light[i] for i in range(3)))
        depth = max(-0.35, min(0.35, sum(p[2] for p in tri) / 3.0 * 0.08))
        shade = 0.34 + 0.62 * lambert + depth
        fill = tuple(max(0, min(255, int(v * shade + 20))) for v in base)
        pts = [(cx + p[0] * scale, cy - p[1] * scale) for p in tri]
        draw.polygon(pts, fill=(*fill, 235))
        draw.line((*pts, pts[0]), fill=(225, 240, 255, 115), width=1)
    draw.text((CELL_W // 2, CELL_H - 24), f"TIER {tier + 1}", anchor="mm", fill=(190, 205, 225, 210))
    return image


def main():
    sheet = Image.new("RGBA", (MARGIN * 2 + CELL_W * 5, CELL_H + MARGIN * 2), (3, 5, 12, 255))
    for tier in range(5):
        sheet.alpha_composite(render_tier(tier), (MARGIN + tier * CELL_W, MARGIN))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()
