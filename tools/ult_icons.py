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

def arrow_on_ring(p, r, a, size=60, length=100):
    """Arrowhead on a circle at angle a, pointing clockwise."""
    tip = P(r, a)
    d = (-math.sin(math.radians(a)), math.cos(math.radians(a)))
    n = (math.cos(math.radians(a)), math.sin(math.radians(a)))
    p.S([(tip[0]+n[0]*size, tip[1]+n[1]*size), (tip[0]-n[0]*size, tip[1]-n[1]*size), (tip[0]+d[0]*length, tip[1]+d[1]*length)])

def orion():
    """재정비: a shield with a cross (guard and heal), two arrows circling it (repair, again and again) and sparks of healing."""
    p = Pen()
    for a0 in (200, 20):
        p.arc(400, a0, a0+95, 38)
        arrow_on_ring(p, 400, a0+95, 56, 92)
    p.S(shield_pts(CX, 250, 840, 235))
    p.C(shield_pts(CX, 295, 790, 190))
    p.S(shield_pts(CX, 318, 760, 168))
    p.C([(CX-48, 400), (CX+48, 400), (CX+48, 520), (CX+158, 520), (CX+158, 616), (CX+48, 616), (CX+48, 736), (CX-48, 736), (CX-48, 616), (CX-158, 616), (CX-158, 520), (CX-48, 520)])
    for c, r in (((190, 300), 22), ((835, 740), 22), ((860, 250), 16), ((170, 770), 16)): spark(p, c, r)
    p.save("ult_orion")

def flare():
    """태양 폭발: a sun whose long pointed rays and short flames burst outward, with a flame in its heart."""
    p = Pen()
    for i in range(16):
        a = i*22.5-90
        L = 465 if i % 2 == 0 else 375
        p.S([P(235, a-9), P(L, a), P(235, a+9)])
        if i % 2 == 0:
            p.S([P(255, a-11), P(L, a), P(255, a+11)])
    for i in range(16):
        a = i*22.5-90+11.25
        p.S([P(235, a-7), P(330, a), P(235, a+7)])
    p.sc((CX, CY), 260)
    p.cc((CX, CY), 222)
    p.sc((CX, CY), 210)
    p.cc((CX, CY), 165)
    p.sc((CX, CY), 153)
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
    """철벽 요새: a huge shield with a honeycomb of barrier cells; three shots break against it and a shockwave ring spreads from it."""
    p = Pen()
    p.arc(430, 218, 322, 30)
    top, bottom, w = 235, 845, 262
    p.S(shield_pts(CX, top, bottom, w, 0.5))
    p.C(shield_pts(CX, top+42, bottom-48, w-42, 0.5))
    p.S(shield_pts(CX, top+60, bottom-66, w-60, 0.5))
    c = (CX, 500)
    hexr = 96
    cells = [(0, 0)]+[(math.cos(math.radians(60*i+30))*hexr*1.78, math.sin(math.radians(60*i+30))*hexr*1.78) for i in range(6)]
    for dx, dy in cells:
        pts = [(c[0]+dx+hexr*math.cos(math.radians(60*i)), c[1]+dy+hexr*math.sin(math.radians(60*i))) for i in range(6)]
        p.C(pts)
        p.S([(c[0]+dx+(hexr-CUT*1.2)*math.cos(math.radians(60*i)), c[1]+dy+(hexr-CUT*1.2)*math.sin(math.radians(60*i))) for i in range(6)])
    p.C([(c[0]+(hexr-CUT*1.2-22)*math.cos(math.radians(60*i)), c[1]+(hexr-CUT*1.2-22)*math.sin(math.radians(60*i))) for i in range(6)])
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

def heart(p, c, k, fill=255):
    pts = []
    for i in range(121):
        t = math.radians(i*3)
        x = 16*math.sin(t)**3
        y = 13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t)
        pts.append((c[0]+x*k, c[1]-y*k))
    (p.S if fill else p.C)(pts)

def piercer():
    """절대 균열: a dimensional rift torn open in a ground field; hearts rise out of it toward the ship (health drained and regained)."""
    p = Pen()
    for rx, ry, w in ((345, 100, 24), (235, 66, 18)):
        pts = [(CX+rx*math.cos(math.radians(a)), 800+ry*math.sin(math.radians(a))) for a in range(0, 361, 6)]
        p.path(pts, w)
    lens_l = [(CX+10, 130), (CX-70, 250), (CX-10, 340), (CX-95, 470), (CX-25, 560), (CX-105, 690), (CX-30, 800), (CX, 880)]
    lens_r = [(CX+10, 130), (CX+85, 250), (CX+25, 350), (CX+110, 480), (CX+35, 570), (CX+95, 700), (CX+30, 810), (CX, 880)]
    p.S(lens_l+lens_r[::-1][1:])
    inner_l = [(CX+8, 205), (CX-38, 280), (CX+2, 350), (CX-58, 470), (CX-12, 560), (CX-62, 690), (CX-10, 790)]
    inner_r = [(CX+8, 205), (CX+52, 285), (CX+14, 355), (CX+68, 480), (CX+22, 570), (CX+56, 700), (CX+10, 790)]
    p.C(inner_l+inner_r[::-1][1:])
    heart(p, (255, 440), 8)
    heart(p, (780, 360), 9)
    heart(p, (300, 265), 5)
    heart(p, (750, 560), 6)
    p.save("ult_piercer")

if __name__ == "__main__":
    for f in (orion, flare, splitter, titan, swift, piercer): f()
