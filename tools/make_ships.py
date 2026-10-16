import os
from PIL import Image, ImageDraw, ImageFilter, ImageChops
os.chdir(r"C:\Users\김은준PC\Documents\Codex\2026-09-11\new-chat\Stellaria_Godot")
os.makedirs('assets/ships', exist_ok=True)
S = 1024
K = 16.0  # px per ship unit at 4x
def P(s, f): return (512 + s * K, 600 - f * K)
def H(c):
    c = c.lstrip('#'); return tuple(int(c[i:i+2], 16) for i in (0, 2, 4))
def mix(a, b, t): return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))
def dark(c, t): return mix(c, (0, 0, 0), t * 0.62)
def light(c, t): return mix(c, (255, 255, 255), t)

class Canvas:
    def __init__(self):
        self.base = Image.new('RGBA', (S, S), (0, 0, 0, 0))
        self.glow = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    def poly(self, pts, top, bottom, edge=None, ew=7, glow=True):
        pts = [P(*p) for p in pts]
        ys = [p[1] for p in pts]; y0, y1 = min(ys), max(ys)
        mask = Image.new('L', (S, S), 0)
        ImageDraw.Draw(mask).polygon(pts, fill=255)
        grad = Image.new('RGBA', (S, S))
        gd = ImageDraw.Draw(grad)
        for y in range(int(y0), int(y1) + 2):
            t = (y - y0) / max(1, (y1 - y0))
            gd.line([(0, y), (S, y)], fill=mix(top, bottom, t) + (255,))
        self.base.paste(grad, (0, 0), mask)
        if edge:
            d = ImageDraw.Draw(self.base)
            d.line(pts + [pts[0]], fill=edge + (255,), width=ew, joint='curve')
            if glow:
                g = ImageDraw.Draw(self.glow)
                g.line(pts + [pts[0]], fill=edge + (255,), width=ew * 3, joint='curve')
    def line(self, a, b, col, w=5, glow=False):
        ImageDraw.Draw(self.base).line([P(*a), P(*b)], fill=col + (255,), width=w)
        if glow: ImageDraw.Draw(self.glow).line([P(*a), P(*b)], fill=col + (255,), width=w * 3)
    def dot(self, c, r, col, glow=True):
        x, y = P(*c)
        ImageDraw.Draw(self.base).ellipse([x - r, y - r, x + r, y + r], fill=col + (255,))
        if glow: ImageDraw.Draw(self.glow).ellipse([x - r * 2.2, y - r * 2.2, x + r * 2.2, y + r * 2.2], fill=col + (255,))
    def gem(self, c, length, width, tint):
        f0, s0 = c
        pts = [(s0, f0 + length / 2), (s0 + width / 2, f0), (s0, f0 - length / 2), (s0 - width / 2, f0)]
        self.poly(pts, light(tint, 0.25), dark(tint, 0.35), edge=light(tint, 0.6), ew=4, glow=False)
        self.poly([pts[0], pts[1], pts[2]], light(tint, 0.55), tint, edge=None)
        self.dot((s0 + width * 0.1, f0 + length * 0.12), 5, (255, 255, 255), glow=False)
    def finish(self, name):
        gl = self.glow.filter(ImageFilter.GaussianBlur(22))
        a = gl.split()[3].point(lambda v: int(v * 0.95))
        gl.putalpha(a)
        out = Image.alpha_composite(gl, self.base)
        out = out.resize((256, 256), Image.LANCZOS)
        out.save(f'assets/ships/ship_{name}.png')
        return out

def spec(cv, a, b):  # a thin specular ridge
    cv.line(a, b, (255, 255, 255), 4)

def orion():
    c = Canvas(); hull = H('#eaf4ff'); neon = H('#46e4ff')
    for k in (-1, 1):
        fr, fo, tip, bk = (4 * k, 3), (12 * k, -4), (19 * k, -15), (6 * k, -12)
        c.poly([fr, fo, bk], mix(hull, neon, .15), dark(hull, .45), edge=neon)
        c.poly([fo, tip, bk], dark(hull, .45), dark(hull, .75), edge=neon)
        c.dot(tip, 8, H('#7dff9c') if k > 0 else H('#ff6b80'))
    c.poly([(0, 22), (6.5, 1), (4, -13), (0, -11), (-4, -13), (-6.5, 1)], hull, dark(hull, .5), edge=neon, ew=8)
    c.poly([(0, 22), (-6.5, 1), (-4, -13), (0, -11)], dark(hull, .3), dark(hull, .6), edge=None)
    spec(c, (0, 21), (0, -9)); c.gem((7, 0), 12, 6, H('#62d8ff')); return c

def flare():
    c = Canvas(); hull = H('#fff1e6'); neon = H('#ff7048')
    for k in (-1, 1):
        blade = [(4 * k, -8), (12 * k, -14), (21 * k, -4), (19 * k, 10), (9 * k, 2)]
        c.poly(blade, mix(hull, neon, .25), dark(neon, .55), edge=neon)
        c.poly([(4 * k, -8), (9 * k, 2), (19 * k, 10)], hull, mix(hull, neon, .35), edge=None)
        c.line((21 * k, -4), (19 * k, 10), H('#ffd98a'), 8, glow=True)
    body = [(0, 21), (7, 6), (6, -8), (0, -13), (-6, -8), (-7, 6)]
    c.poly(body, hull, dark(mix(hull, neon, .4), .35), edge=neon, ew=8)
    c.poly([(0, 21), (-7, 6), (-6, -8), (0, -13)], dark(hull, .25), dark(neon, .6), edge=None)
    spec(c, (0, 20), (0, -11)); c.dot((-9, 0), 12, neon); c.gem((8, 0), 11, 5, H('#ffb76a')); return c

def splitter():
    c = Canvas(); hull = H('#e8fff0'); neon = H('#7dff9c')
    c.poly([(10, 4), (-10, 4), (-9, -8), (9, -8)], dark(hull, .55), dark(hull, .8), edge=neon, ew=5)
    for k in (-1, 1):
        pod = [(9 * k, 22), (14 * k, 6), (12 * k, -12), (6 * k, -14), (4.5 * k, 6)]
        c.poly(pod, hull, dark(hull, .5), edge=neon, ew=7)
        c.poly([pod[0], pod[4], pod[3], pod[2]], dark(hull, .4), dark(hull, .7), edge=None)
        c.line((9 * k, 22), (9 * k, 29), H('#ffffff'), 10); c.dot((9 * k, 29), 6, neon)
    c.gem((3, 0), 11, 6, H('#7dffb0')); return c

def titan():
    c = Canvas(); hull = H('#d8e4f5'); neon = H('#5aa8ff')
    for k in (-1, 1):
        pod = [(12 * k, 6), (21 * k, 3), (21 * k, -10), (12 * k, -13)]
        c.poly(pod, mix(hull, neon, .2), dark(hull, .55), edge=neon, ew=7)
        c.line((21 * k, 2), (21 * k, -8), H('#ffffff'), 5)
    hp = [(5, 18), (13, 9), (14, -7), (9, -14), (-9, -14), (-14, -7), (-13, 9), (-5, 18)]
    c.poly(hp, hull, dark(hull, .5), edge=neon, ew=9)
    c.poly([(5, 18), (13, 9), (14, -7), (9, -14), (0, -14), (0, 18)], light(hull, .1), dark(hull, .3), edge=None)
    c.line((13, 9), (-13, 9), neon, 5); c.line((14, -7), (-14, -7), neon, 5)
    c.poly([(4.5, 3), (3.5, -2), (0, -6), (-3.5, -2), (-4.5, 3), (0, 6)], mix(neon, (255, 255, 255), .2), dark(neon, .3), edge=light(neon, .5), ew=4)
    c.gem((11, 0), 8, 5, H('#9ad0ff')); return c

def swift():
    c = Canvas(); hull = H('#fffbe0'); neon = H('#ffe45c')
    for k in (-1, 1):
        wing = [(3 * k, 2), (24 * k, -20), (8 * k, -17), (3 * k, -8)]
        c.poly(wing, hull, dark(mix(hull, neon, .3), .5), edge=neon, ew=7)
        c.poly([wing[0], wing[1], wing[2]], light(hull, .1), mix(hull, neon, .4), edge=None)
        c.dot((24 * k, -20), 9, neon)
        c.poly([(2 * k, 13), (9 * k, 9), (2 * k, 7)], hull, dark(hull, .4), edge=neon, ew=5, glow=False)
    body = [(0, 26), (4, 6), (3, -13), (-3, -13), (-4, 6)]
    c.poly(body, hull, dark(hull, .45), edge=neon, ew=8)
    c.poly([(0, 26), (-4, 6), (-3, -13), (0, -11)], dark(hull, .3), dark(hull, .6), edge=None)
    spec(c, (0, 24), (0, -10)); c.gem((9, 0), 10, 4.5, H('#fff1a0')); return c

def piercer():
    c = Canvas(); hull = H('#efe6ff'); neon = H('#b58cff')
    for k in (-1, 1):
        c.poly([(3 * k, -4), (14 * k, -14), (4 * k, -15)], mix(hull, neon, .25), dark(hull, .55), edge=neon, ew=6)
        c.poly([(2.5 * k, 8), (8 * k, 15), (8.5 * k, -2), (3 * k, -4)], dark(hull, .55), dark(hull, .8), edge=neon, ew=5, glow=False)
    lance = [(0, 31), (4.5, 10), (3.5, -13), (-3.5, -13), (-4.5, 10)]
    c.poly(lance, hull, dark(hull, .5), edge=neon, ew=8)
    c.poly([(0, 31), (-4.5, 10), (-3.5, -13), (0, -11)], dark(hull, .3), dark(hull, .6), edge=None)
    spec(c, (0, 29), (0, -10)); c.line((0, 22), (0, 33), neon, 12, glow=True); c.dot((0, 31), 9, light(neon, .5))
    c.gem((4, 0), 10, 4.5, H('#c9a8ff')); return c

names = ['orion', 'flare', 'splitter', 'titan', 'swift', 'piercer']
imgs = []
for n in names:
    imgs.append(globals()[n]().finish(n))
sheet = Image.new('RGBA', (256 * 3, 256 * 2), (6, 10, 22, 255))
for i, im in enumerate(imgs):
    sheet.alpha_composite(im, ((i % 3) * 256, (i // 3) * 256))
sheet.convert('RGB').save('validation/20261016-ship-sprites-sheet.png')
print('done')
