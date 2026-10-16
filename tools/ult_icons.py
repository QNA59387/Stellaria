"""Draws the six ultimate emblems (white on transparent, 256x256) into assets/ults/. Run: python tools/ult_icons.py
Each is drawn at 1024 and shrunk for smooth edges. `S` is a white shape, `C` cuts a hole. Designed to read at 60 px."""
import math, os
from PIL import Image, ImageDraw

N = 1024
CX = CY = N // 2
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ults")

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
        for p in (a, b): self.d.ellipse([p[0]-w/2, p[1]-w/2, p[0]+w/2, p[1]+w/2], fill=fill)
    def arc(self, r, a0, a1, w, fill=255, c=(CX, CY)):
        pts = [(c[0]+math.cos(math.radians(a0+(a1-a0)*i/48))*r, c[1]+math.sin(math.radians(a0+(a1-a0)*i/48))*r) for i in range(49)]
        for i in range(48): self.line(pts[i], pts[i+1], w, fill)
    def save(self, name):
        os.makedirs(OUT, exist_ok=True)
        big = self.im
        rgba = Image.new("RGBA", (N, N), (255, 255, 255, 0))
        rgba.putalpha(big)
        rgba = rgba.resize((256, 256), Image.LANCZOS)
        rgba.save(os.path.join(OUT, name + ".png"))

def P(r, a, c=(CX, CY)):
    return (c[0]+r*math.cos(math.radians(a)), c[1]+r*math.sin(math.radians(a)))

def shield_pts(cx, cy, w, top, bottom, dip=30):
    side = top + (bottom-top)*0.42
    pts = [(cx-w, top), (cx, top+dip), (cx+w, top), (cx+w, side)]
    for i in range(1, 25):
        t = math.radians(90*i/24)
        pts.append((cx + w*math.cos(t), side + (bottom-side)*math.sin(t)))
    for i in range(24, 0, -1):
        t = math.radians(90*i/24)
        pts.append((cx - w*math.cos(t), side + (bottom-side)*math.sin(t)))
    pts.append((cx-w, side))
    return pts

def arrow_head(p, centre_r, a, size=62, length=95):
    """Arrowhead at angle a on a circle, pointing clockwise along the circle."""
    tip0 = P(centre_r, a)
    t = (-math.sin(math.radians(a)), math.cos(math.radians(a)))
    n = (math.cos(math.radians(a)), math.sin(math.radians(a)))
    p.S([(tip0[0]+n[0]*size, tip0[1]+n[1]*size), (tip0[0]-n[0]*size, tip0[1]-n[1]*size), (tip0[0]+t[0]*length, tip0[1]+t[1]*length)])

def orion():
    p = Pen()
    p.S(shield_pts(CX, CY, 265, 205, 835))
    p.C(shield_pts(CX, CY+2, 205, 262, 770, 24))
    p.S([(CX-48, 330), (CX+48, 330), (CX+48, 440), (CX+158, 440), (CX+158, 536), (CX+48, 536), (CX+48, 646), (CX-48, 646), (CX-48, 536), (CX-158, 536), (CX-158, 440), (CX-48, 440)])
    for a0, a1 in ((192, 268), (12, 88)):
        p.arc(455, a0, a1, 36)
        arrow_head(p, 455, a1)
    for c, r in (((190, 240), 30), ((840, 790), 30)):
        p.S([(c[0], c[1]-r*1.7), (c[0]+r*0.4, c[1]-r*0.4), (c[0]+r*1.7, c[1]), (c[0]+r*0.4, c[1]+r*0.4), (c[0], c[1]+r*1.7), (c[0]-r*0.4, c[1]+r*0.4), (c[0]-r*1.7, c[1]), (c[0]-r*0.4, c[1]-r*0.4)])
    p.save("ult_orion")

def flare():
    p = Pen()
    pts = []
    for i in range(48):
        r = 470 if i % 2 == 0 else 300
        if i % 4 == 0: r = 500
        pts.append(P(r, i*7.5-90))
    p.S(pts)
    p.cc((CX, CY), 255)
    p.sc((CX, CY), 215)
    p.cc((CX, CY), 165)
    # flame in the heart of the sun
    flame = [(CX, CY-150), (CX+70, CY-50), (CX+105, CY+40), (CX+60, CY+130), (CX, CY+150), (CX-60, CY+130), (CX-105, CY+40), (CX-70, CY-50)]
    p.S(flame)
    p.C([(CX, CY-30), (CX+38, CY+40), (CX+20, CY+105), (CX, CY+115), (CX-20, CY+105), (CX-38, CY+40)])
    p.save("ult_flare")

def bolt(c, s, w=1.0):
    x, y = c
    return [(x+0.30*s, y-1.2*s), (x-0.60*s, y+0.08*s), (x-0.05*s, y+0.08*s), (x-0.32*s, y+1.2*s), (x+0.62*s, y-0.30*s), (x+0.05*s, y-0.30*s)]

def splitter():
    p = Pen()
    for c, r in (((300, 300), 115), ((420, 240), 150), ((590, 235), 160), ((730, 300), 120)):
        p.sc(c, r)
    p.S([(230, 300), (810, 300), (810, 400), (230, 400)])
    p.sc((230, 350), 50); p.sc((810, 350), 50)
    for c, sz in (((285, 700), 135), ((739, 700), 135), ((512, 690), 215)):
        b = bolt(c, sz)
        p.d.polygon(b, outline=0, width=26)
        p.S(b)
    for c in ((170, 880), (860, 880), (512, 960)):
        p.S([(c[0], c[1]-34), (c[0]+10, c[1]-10), (c[0]+34, c[1]), (c[0]+10, c[1]+10), (c[0], c[1]+34), (c[0]-10, c[1]+10), (c[0]-34, c[1]), (c[0]-10, c[1]-10)])
    p.save("ult_splitter")

def titan():
    """철벽 요새: a hexagon-panelled barrier dome on a wall; three shots hit it and glance off."""
    p = Pen()
    dc = (CX, 690); R = 330
    dome = [(dc[0]+R*math.cos(math.radians(a)), dc[1]-R*math.sin(math.radians(a))) for a in range(0, 181, 4)]
    p.S(dome)
    # a rim and a core: the barrier and the damage it keeps inside
    p.C([(dc[0]+(R-48)*math.cos(math.radians(a)), dc[1]-(R-48)*math.sin(math.radians(a))) for a in range(0, 181, 4)])
    core = [(dc[0]+205*math.cos(math.radians(a)), dc[1]-205*math.sin(math.radians(a))) for a in range(0, 181, 4)]
    p.S(core)
    p.C([(dc[0]+105*math.cos(math.radians(a)), dc[1]-105*math.sin(math.radians(a))) for a in range(0, 181, 4)])
    p.sc((dc[0], dc[1]-8), 52)
    # the wall it stands on
    p.S([(150, 690), (874, 690), (874, 800), (150, 800)])
    for x in (330, 512, 694):
        p.C([(x-5, 690), (x+5, 690), (x+5, 800), (x-5, 800)])
    # three shots coming in, each with a spark where it is turned away
    for a in (-125, -90, -55):
        start = P(450, a, dc); end = P(R+45, a, dc)
        p.line(start, end, 38)
        d = (math.cos(math.radians(a)), math.sin(math.radians(a)))
        n = (-d[1], d[0])
        tip = P(R+8, a, dc)
        p.S([(end[0]+n[0]*52, end[1]+n[1]*52), (end[0]-n[0]*52, end[1]-n[1]*52), (tip[0], tip[1])])
        for side in (1, -1):
            q = P(R+75, a+side*17, dc)
            p.line(q, (q[0]+n[0]*side*55 - d[0]*0, q[1]+n[1]*side*55), 18)
    p.save("ult_titan")

def swift():
    p = Pen()
    for i in range(12):
        a = i*30-90
        p.line(P(430, a), P(480 if i % 3 == 0 else 462, a), 30 if i % 3 == 0 else 18)
    p.arc(395, 0, 360, 22)
    for k in range(6):
        a = k*60-90
        tip = P(335, a)
        p.line((CX, CY), tip, 44)
        for r, l, w in ((185, 105, 30), (265, 70, 26)):
            m = P(r, a)
            for side in (50, -50):
                p.line(m, (m[0]+math.cos(math.radians(a+side))*l, m[1]+math.sin(math.radians(a+side))*l), w)
        p.S([P(40, a+90, tip), P(55, a, tip), P(40, a-90, tip), P(55, a+180, tip)])
    p.S([P(105, 60*i) for i in range(6)])
    p.C([P(52, 60*i) for i in range(6)])
    p.save("ult_swift")

def piercer():
    """절대 균열: a heart split by a crack (maximum health cut away), inside a dashed ring (the field); plus signs rise to the ship (health regained)."""
    p = Pen()
    for i in range(14):
        p.arc(400, i*360/14, i*360/14+17, 26)
    heart = []
    for i in range(121):
        t = math.radians(i*3)
        x = 16*math.sin(t)**3
        y = 13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t)
        heart.append((CX+x*19, 500-y*19))
    p.S(heart)
    crack = [(CX+35, 200), (CX-25, 330), (CX+50, 430), (CX-30, 540), (CX+40, 650), (CX-5, 800)]
    for i in range(len(crack)-1): p.line(crack[i], crack[i+1], 34, 0)
    p.line(crack[-1], (CX+10, 840), 34, 0)
    for c, r in (((290, 735), 34), ((735, 735), 34)):
        p.S([(c[0]-r*0.4, c[1]-r*1.5), (c[0]+r*0.4, c[1]-r*1.5), (c[0]+r*0.4, c[1]-r*0.4), (c[0]+r*1.5, c[1]-r*0.4), (c[0]+r*1.5, c[1]+r*0.4), (c[0]+r*0.4, c[1]+r*0.4), (c[0]+r*0.4, c[1]+r*1.5), (c[0]-r*0.4, c[1]+r*1.5), (c[0]-r*0.4, c[1]+r*0.4), (c[0]-r*1.5, c[1]+r*0.4), (c[0]-r*1.5, c[1]-r*0.4), (c[0]-r*0.4, c[1]-r*0.4)])
    p.save("ult_piercer")

if __name__ == "__main__":
    for f in (orion, flare, splitter, titan, swift, piercer): f()
    print("done")
