"""Draws the six ultimate emblems (white on transparent, 256x256) into assets/ults/. Run: python tools/ult_icons.py

Drawn after studying the whole Overwatch ultimate set: one white silhouette that fills the tile, a bold signature object, detail given by thin
equal-width cut lines in the negative space (never outlines), and small accents (sparks, rings, streaks) round the main shape.
`S` paints white, `C` cuts a hole. Everything stays inside a circle of radius ~450 around the centre so the hexagon plate never clips it."""
import math, os, random
from PIL import Image, ImageDraw

N = 1024
CX = CY = N // 2
CUT = 13  # the one width of every cut line
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ults")

def P(r, a, c=(CX, CY)):
    return (c[0]+r*math.cos(math.radians(a)), c[1]+r*math.sin(math.radians(a)))

class Pen:
    def __init__(self):
        self.im = Image.new("L", (N, N), 0)
        self.d = ImageDraw.Draw(self.im)
    def S(self, pts): self.d.polygon(pts, fill=255)
    def C(self, pts): self.d.polygon(pts, fill=0)
    def sc(self, c, r): self.d.ellipse([c[0]-r, c[1]-r, c[0]+r, c[1]+r], fill=255)
    def cc(self, c, r): self.d.ellipse([c[0]-r, c[1]-r, c[0]+r, c[1]+r], fill=0)
    def line(self, a, b, w, fill=255):
        self.d.line([a, b], fill=fill, width=int(w))
        for q in (a, b): self.d.ellipse([q[0]-w/2, q[1]-w/2, q[0]+w/2, q[1]+w/2], fill=fill)
    def path(self, pts, w, fill=255):
        for i in range(len(pts)-1): self.line(pts[i], pts[i+1], w, fill)
    def arc(self, r, a0, a1, w, fill=255, c=(CX, CY)):
        self.path([P(r, a0+(a1-a0)*i/40, c) for i in range(41)], w, fill)
    def save(self, name):
        os.makedirs(OUT, exist_ok=True)
        far = max(math.hypot(x-CX, y-CY) for x in range(0, N, 8) for y in range(0, N, 8) if self.im.getpixel((x, y)) > 128)
        rgba = Image.new("RGBA", (N, N), (255, 255, 255, 0))
        rgba.putalpha(self.im)
        rgba.resize((256, 256), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))
        print(name, "reach", round(far))

def spark(p, c, r):
    p.S([(c[0], c[1]-r*1.7), (c[0]+r*0.35, c[1]-r*0.35), (c[0]+r*1.7, c[1]), (c[0]+r*0.35, c[1]+r*0.35), (c[0], c[1]+r*1.7), (c[0]-r*0.35, c[1]+r*0.35), (c[0]-r*1.7, c[1]), (c[0]-r*0.35, c[1]-r*0.35)])

def tongue(a0, swirl, r0, r1, width, n=14):
    """A curved flame tongue leaving radius r0 and ending in a point at r1, curling by `swirl` degrees."""
    left, right = [], []
    for i in range(n+1):
        t = i/n
        r = r0+(r1-r0)*t
        a = a0+swirl*t**1.4
        w = width*(1-t)**0.85
        left.append(P(r, a+math.degrees(w/r)))
        right.append(P(r, a-math.degrees(w/r)))
    return left+right[::-1]

def shield_pts(cx, top, bottom, w, side_frac=0.45):
    side = top+(bottom-top)*side_frac
    pts = [(cx-w, top), (cx+w, top), (cx+w, side)]
    for i in range(1, 25):
        t = math.radians(90*i/24)
        pts.append((cx+w*math.cos(t), side+(bottom-side)*math.sin(t)))
    for i in range(24, 0, -1):
        t = math.radians(90*i/24)
        pts.append((cx-w*math.cos(t), side+(bottom-side)*math.sin(t)))
    pts.append((cx-w, side))
    return pts

def orion():
    """재정비: a winged shield with a cross, a halo and rising sparks."""
    p = Pen()
    for s in (-1, 1):
        for k in range(6):
            ang = -62+k*14
            if s == -1: ang = 180-ang
            base = (CX+s*110, 500+k*16)
            L = 420-k*22
            d = (math.cos(math.radians(ang)), math.sin(math.radians(ang)))
            n = (-d[1], d[0])
            feather = [(base[0]+n[0]*38, base[1]+n[1]*38), (base[0]+d[0]*L*0.55+n[0]*50, base[1]+d[1]*L*0.55+n[1]*50),
                       (base[0]+d[0]*L, base[1]+d[1]*L), (base[0]+d[0]*L*0.55-n[0]*34, base[1]+d[1]*L*0.55-n[1]*34), (base[0]-n[0]*38, base[1]-n[1]*38)]
            p.S(feather)
            p.path([feather[0], feather[1], feather[2]], 10, 0)
    p.S(shield_pts(CX, 330, 850, 190))
    p.C(shield_pts(CX, 372, 800, 148))
    p.S(shield_pts(CX, 392, 770, 128))
    p.C([(CX-40, 470), (CX+40, 470), (CX+40, 560), (CX+130, 560), (CX+130, 640), (CX+40, 640), (CX+40, 730), (CX-40, 730), (CX-40, 640), (CX-130, 640), (CX-130, 560), (CX-40, 560)])
    p.sc((CX, 210), 82); p.cc((CX, 210), 50)
    for c, r in (((215, 690), 26), ((810, 690), 26), ((215, 280), 20), ((810, 280), 20)): spark(p, c, r)
    p.save("ult_orion")

def flare():
    """태양 폭발: a disc ringed by curling flame tongues."""
    p = Pen()
    for i in range(14):
        p.S(tongue(i*360/14, 32, 215, 462, 52))
    for i in range(14):
        p.S(tongue(i*360/14+360/28, 22, 215, 360, 30))
    p.sc((CX, CY), 250)
    p.cc((CX, CY), 215)
    p.sc((CX, CY), 205)
    p.cc((CX, CY), 160)
    p.sc((CX, CY), 150)
    p.C([(CX, CY-135), (CX+60, CY-45), (CX+95, CY+35), (CX+55, CY+115), (CX, CY+135), (CX-55, CY+115), (CX-95, CY+35), (CX-60, CY-45)])
    p.S([(CX, CY-55), (CX+34, CY+20), (CX+20, CY+85), (CX, CY+95), (CX-20, CY+85), (CX-34, CY+20)])
    p.save("ult_flare")

def bolt(c, s):
    x, y = c
    return [(x+0.32*s, y-1.2*s), (x-0.62*s, y+0.06*s), (x-0.06*s, y+0.06*s), (x-0.34*s, y+1.2*s), (x+0.64*s, y-0.32*s), (x+0.06*s, y-0.32*s)]

def splitter():
    """번개 폭풍: a heavy storm cloud with a jagged underside and three bolts."""
    p = Pen()
    puffs = [((250, 330), 110), ((380, 250), 150), ((560, 225), 165), ((730, 290), 135), ((820, 360), 85)]
    for c, r in puffs: p.sc(c, r)
    p.S([(170, 330), (880, 330), (880, 420), (170, 420)])
    teeth = [(170, 420)]
    for i in range(8):
        x = 170+i*89
        teeth += [(x+30, 470), (x+60, 420)]
    p.S(teeth+[(880, 420)])
    for c, r in puffs[:4]:
        p.arc(r*0.72, 200, 300, CUT, 0, c)
    for c, sz in (((290, 690), 125), ((734, 690), 125), ((512, 665), 205)):
        b = bolt(c, sz)
        p.d.polygon(b, outline=0, width=24)
        p.S(b)
    p.path([(512+0.1*205, 665-0.9*205), (512-0.3*205, 665), (512-0.05*205, 665+0.05*205), (512-0.2*205, 665+0.85*205)], CUT, 0)
    for c, r in (((150, 600), 22), ((880, 600), 22), ((200, 830), 18), ((830, 830), 18)): spark(p, c, r)
    p.save("ult_splitter")

def titan():
    """철벽 요새: a riveted tower shield with a castle top and a gate, in front of a barrier arc."""
    p = Pen()
    for a0, a1 in ((140, 220), (-40, 40)):
        p.arc(435, a0, a1, 44)
    top, bottom, w = 300, 880, 215
    p.S(shield_pts(CX, top+70, bottom, w))
    x = CX-w
    while x < CX+w-1:
        p.S([(x, top), (min(x+60, CX+w), top), (min(x+60, CX+w), top+80), (x, top+80)])
        x += 100
    p.path([(CX-w, 560), (CX+w, 560)], CUT, 0)
    p.path([(CX-w+30, 700), (CX+w-30, 700)], CUT, 0)
    p.path([(CX, 700), (CX, 830)], CUT, 0)
    arch = lambda rr, cy: [(CX+rr*math.cos(math.radians(a)), cy-rr*math.sin(math.radians(a))) for a in range(180, -1, -12)]
    p.C([(CX-95, 560), (CX-95, 450)]+arch(95, 450)+[(CX+95, 450), (CX+95, 560)])
    p.S([(CX-60, 560), (CX-60, 460)]+arch(60, 460)+[(CX+60, 460), (CX+60, 560)])
    p.path([(CX, 400), (CX, 560)], CUT-3, 0)
    for rx, ry in ((CX-165, 500), (CX+165, 500), (CX-165, 640), (CX+165, 640)): p.cc((rx, ry), 14)
    for c, r in (((110, 330), 20), ((914, 330), 20), ((105, 700), 18), ((920, 700), 18)): spark(p, c, r)
    p.save("ult_titan")

def swift():
    """절대영도: a heavy snowflake whose heart is a stopped clock."""
    p = Pen()
    for k in range(6):
        a = k*60-90
        d = (math.cos(math.radians(a)), math.sin(math.radians(a))); n = (-d[1], d[0])
        tip = (CX+d[0]*440, CY+d[1]*440)
        p.S([(CX+n[0]*38, CY+n[1]*38), (CX+d[0]*380+n[0]*34, CY+d[1]*380+n[1]*34), tip, (CX+d[0]*380-n[0]*34, CY+d[1]*380-n[1]*34), (CX-n[0]*38, CY-n[1]*38)])
        for r, l in ((230, 150), (330, 100)):
            m = (CX+d[0]*r, CY+d[1]*r)
            for side in (50, -50):
                dn = (math.cos(math.radians(a+side)), math.sin(math.radians(a+side))); nn = (-dn[1], dn[0])
                e = (m[0]+dn[0]*l, m[1]+dn[1]*l)
                p.S([(m[0]+nn[0]*26, m[1]+nn[1]*26), (e[0]+nn[0]*20, e[1]+nn[1]*20), (e[0]+dn[0]*34, e[1]+dn[1]*34), (e[0]-nn[0]*20, e[1]-nn[1]*20), (m[0]-nn[0]*26, m[1]-nn[1]*26)])
        p.path([P(120, a), P(300, a)], CUT-3, 0)
    p.S([P(190, 60*i) for i in range(6)])
    p.C([P(165, 60*i) for i in range(6)])
    p.S([P(150, 60*i) for i in range(6)])
    p.cc((CX, CY), 108); p.sc((CX, CY), 92)
    p.path([(CX, CY), (CX, CY-70)], 18, 0)
    p.path([(CX, CY), (CX+50, CY)], 18, 0)
    p.save("ult_swift")

def piercer():
    """절대 균열: a shattered disc, cracks running out of a dark core, matter spiralling in round it."""
    p = Pen()
    p.sc((CX, CY), 345)
    rnd = random.Random(7)
    for i in range(9):
        a = i*40+8
        pts = [(CX, CY)]
        r = 0
        while r < 360:
            r += rnd.uniform(60, 95)
            pts.append(P(r, a+rnd.uniform(-9, 9)))
        p.path(pts, 22-i % 3*4, 0)
    p.cc((CX, CY), 85); p.sc((CX, CY), 52)
    for i in range(4):
        a0 = i*90+20
        p.arc(420, a0, a0+58, 40)
        tip = P(420, a0+58)
        d = (-math.sin(math.radians(a0+58)), math.cos(math.radians(a0+58)))
        n = (math.cos(math.radians(a0+58)), math.sin(math.radians(a0+58)))
        p.S([(tip[0]+n[0]*58, tip[1]+n[1]*58), (tip[0]-n[0]*58, tip[1]-n[1]*58), (tip[0]+d[0]*100, tip[1]+d[1]*100)])
    p.save("ult_piercer")

if __name__ == "__main__":
    for f in (orion, flare, splitter, titan, swift, piercer): f()
