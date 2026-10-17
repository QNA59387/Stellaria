"""Draws the six perk (특전) icons (white on transparent, 256x256) into assets/perks/. Run: python tools/perk_icons.py

In the manner of the Overwatch perk icons: one bold white silhouette with a few equal-width cut lines, filling the tile. They are shown
small (about 34 px) in the in-game perk panel, so every picture is one simple idea:
  perk_dash      섬광 대쉬      a double chevron with speed streaks and a flash
  perk_parry     패링           a round buckler with an arrow turning back
  perk_boomerang 돌아오는 탄    a boomerang with the arc it returns on
  perk_bounce    벽 반사탄      a shot zig-zagging off a wall
  perk_laser     레이저         a beam from a lens that bounces once
  perk_lastword  최후의 반격    a heart cracked open by a blast
"""
import math, os
from PIL import Image, ImageDraw

N = 1024
CX = CY = N // 2
CUT = 20
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "perks")

def P(r, a, c=(CX, CY)):
    return (c[0] + r * math.cos(math.radians(a)), c[1] + r * math.sin(math.radians(a)))

class Pen:
    def __init__(self):
        self.im = Image.new("L", (N, N), 0)
        self.d = ImageDraw.Draw(self.im)
    def S(self, pts): self.d.polygon(pts, fill=255)
    def C(self, pts): self.d.polygon(pts, fill=0)
    def sc(self, c, r): self.d.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill=255)
    def cc(self, c, r): self.d.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill=0)
    def line(self, a, b, w, fill=255):
        self.d.line([a, b], fill=fill, width=int(w))
        for q in (a, b): self.d.ellipse([q[0] - w / 2, q[1] - w / 2, q[0] + w / 2, q[1] + w / 2], fill=fill)
    def path(self, pts, w, fill=255):
        for i in range(len(pts) - 1): self.line(pts[i], pts[i + 1], w, fill)
    def arc(self, r, a0, a1, w, fill=255, c=(CX, CY)):
        self.path([P(r, a0 + (a1 - a0) * i / 40, c) for i in range(41)], w, fill)
    def arrow(self, tip, direction_deg, size, fill=255):
        d = (math.cos(math.radians(direction_deg)), math.sin(math.radians(direction_deg)))
        n = (-d[1], d[0])
        base = (tip[0] - d[0] * size * 1.3, tip[1] - d[1] * size * 1.3)
        self.S([tip, (base[0] + n[0] * size, base[1] + n[1] * size), (base[0] - n[0] * size, base[1] - n[1] * size)]) if fill else self.C([tip, (base[0] + n[0] * size, base[1] + n[1] * size), (base[0] - n[0] * size, base[1] - n[1] * size)])
    def save(self, name):
        os.makedirs(OUT, exist_ok=True)
        far = max(math.hypot(x - CX, y - CY) for x in range(0, N, 8) for y in range(0, N, 8) if self.im.getpixel((x, y)) > 128)
        rgba = Image.new("RGBA", (N, N), (255, 255, 255, 0))
        rgba.putalpha(self.im)
        rgba.resize((256, 256), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))
        print(name, "reach", round(far))

def spark(p, c, r):
    p.S([(c[0], c[1] - r * 1.7), (c[0] + r * 0.35, c[1] - r * 0.35), (c[0] + r * 1.7, c[1]), (c[0] + r * 0.35, c[1] + r * 0.35), (c[0], c[1] + r * 1.7), (c[0] - r * 0.35, c[1] + r * 0.35), (c[0] - r * 1.7, c[1]), (c[0] - r * 0.35, c[1] - r * 0.35)])

def dash():
    p = Pen()
    for k, off in enumerate((-1, 1)):
        x = CX + off * 150
        p.S([(x - 130, 230), (x + 70, CY), (x - 130, 794), (x - 30, 794), (x + 170, CY), (x - 30, 230)])
    for y, length in ((330, 300), (512, 380), (694, 300)):
        p.line((90, y), (90 + length, y), 46)
    spark(p, (840, 220), 44)
    p.save("perk_dash")

def shield_pts(cx, top, bottom, w):
    side = top + (bottom - top) * 0.45
    pts = [(cx - w, top), (cx, top + 40), (cx + w, top), (cx + w, side)]
    for i in range(1, 25):
        t = math.radians(90 * i / 24)
        pts.append((cx + w * math.cos(t), side + (bottom - side) * math.sin(t)))
    for i in range(24, 0, -1):
        t = math.radians(90 * i / 24)
        pts.append((cx - w * math.cos(t), side + (bottom - side) * math.sin(t)))
    pts.append((cx - w, side))
    return pts

def parry():
    p = Pen()
    p.S(shield_pts(CX, 110, 930, 330))
    # the arrow that is turned back: in from the lower left, out to the upper left
    p.path([(150, 770), (520, 520)], 78, 0)
    p.path([(520, 520), (330, 270)], 78, 0)
    p.arrow((290, 215), 232, 120, 0)
    p.save("perk_parry")

def boomerang():
    p = Pen()
    bend = (300, 700)
    for tip in ((220, 140), (880, 760)):
        d = (tip[0] - bend[0], tip[1] - bend[1])
        length = math.hypot(*d)
        n = (-d[1] / length, d[0] / length)
        p.S([(bend[0] + n[0] * 105, bend[1] + n[1] * 105), (tip[0] + n[0] * 38, tip[1] + n[1] * 38), (tip[0] - n[0] * 38, tip[1] - n[1] * 38), (bend[0] - n[0] * 105, bend[1] - n[1] * 105)])
    p.sc(bend, 110)
    p.sc((220, 140), 40)
    p.sc((880, 760), 40)
    # the way it comes back
    p.arc(440, 20, 105, 36, c=(CX - 110, CY + 110))
    p.cc(bend, 38)
    p.save("perk_boomerang")

def bounce():
    p = Pen()
    p.S([(840, 150), (940, 150), (940, 874), (840, 874)])
    p.path([(170, 800), (790, 540)], 74)
    p.path([(790, 540), (330, 250)], 74)
    p.arrow((290, 215), 213, 125)
    spark(p, (800, 540), 60)
    p.sc((170, 800), 62)
    p.save("perk_bounce")

def laser():
    p = Pen()
    p.sc((250, 780), 130)
    p.cc((250, 780), 82)
    p.sc((250, 780), 46)
    p.S([(300, 720), (760, 260), (840, 340), (330, 830)])
    spark(p, (830, 250), 100)
    p.line((560, 520), (700, 380), 40, 0)
    p.save("perk_laser")

def lastword():
    p = Pen()
    for i in range(8):
        a = i * 45 - 90
        p.S([P(380, a - 13), P(500, a), P(380, a + 13)])
    heart = []
    for i in range(121):
        t = math.radians(i * 3)
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        heart.append((CX + x * 19, CY + 15 - y * 19))
    p.S(heart)
    crack = [(CX + 25, 230), (CX - 35, 380), (CX + 35, 490), (CX - 25, 620), (CX + 5, 780)]
    p.path(crack, 30, 0)
    p.save("perk_lastword")

if __name__ == "__main__":
    for f in (dash, parry, boomerang, bounce, laser, lastword): f()
