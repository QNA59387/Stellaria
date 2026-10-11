"""Three rotating hexagons, eighteen independently destructible edges."""
import math
from dataclasses import dataclass

def angle(age):
    # Keep the previous 30% base-speed reduction, then gain exactly 5 deg/s
    # of angular velocity for every second the prism survives.
    return math.radians(42*age+2.5*age*age)

@dataclass
class Edge:
    owner:int
    tier:int
    side:int
    radius:float
    hp:float
    max_hp:float
    age:float=0.
    line:tuple=(0.,0.,0.,0.)
    old:tuple=(0.,0.,0.,0.)
    damage_accum:float=0.
    damage_timer:float=0.

def emit(game,e):
    if sum(w.owner==e.uid for w in game.prism_waves)>=18:return
    if len(game.prism_waves)>=216:return
    for tier,factor in enumerate((.5,.75,1.)):
        hp=(2,3,4.5)[tier]*max(1,e.max_hp/100)
        for side in range(6):
            w=Edge(e.uid,tier,side,e.r*factor,hp,hp)
            w.line=w.old=geometry(e,w)
            game.prism_waves.append(w)
    game.events.append('wave')

def geometry(e,w):
    a=angle(getattr(e,'prism_age',e.age))+w.side*math.tau/6
    b=a+math.tau/6
    return (e.x+math.cos(a)*w.radius,e.y+math.sin(a)*w.radius,
            e.x+math.cos(b)*w.radius,e.y+math.sin(b)*w.radius)

def point_distance(x,y,line):
    ax,ay,bx,by=line;dx,dy=bx-ax,by-ay
    t=max(0,min(1,((x-ax)*dx+(y-ay)*dy)/max(1e-12,dx*dx+dy*dy)))
    return math.hypot(x-ax-t*dx,y-ay-t*dy)

def intersects(a,b,r):
    ax,ay,bx,by=a;cx,cy,dx,dy=b
    def cross(x,y,z,w):return x*w-y*z
    den=cross(bx-ax,by-ay,dx-cx,dy-cy)
    if abs(den)>1e-9:
        t=cross(cx-ax,cy-ay,dx-cx,dy-cy)/den
        u=cross(cx-ax,cy-ay,bx-ax,by-ay)/den
        if 0<=t<=1 and 0<=u<=1:return True
    return min(point_distance(ax,ay,b),point_distance(bx,by,b),
               point_distance(cx,cy,a),point_distance(dx,dy,a))<=r

def update(game,dt):
    owners={e.uid:e for e in game.enemies if e.kind==17 and e.hp>0}
    game.prism_waves[:]=[w for w in game.prism_waves if w.hp>0 and w.owner in owners and w.age<6.5]
    for w in game.prism_waves:
        old_timer=w.damage_timer;w.age+=dt;w.damage_timer=max(0,w.damage_timer-dt);w.radius+=(19.5,29.25,48.75)[w.tier]*dt
        if old_timer>0 and w.damage_timer==0 and w.damage_accum>0:
            mx,my=(w.line[0]+w.line[2])/2,(w.line[1]+w.line[3])/2
            game.numbers.append((mx,my,max(1,int(round(w.damage_accum))),.65,'armor'));w.damage_accum=0.
        w.old=w.line;w.line=geometry(owners[w.owner],w)
        if point_distance(game.player.x,game.player.y,w.line)<=game.player.r+3+w.tier:
            game.hurt(game.enemy_damage(17,True)*(1+w.tier*.3))

def intercept(game,dt):
    # Bounded edge count plus AABB rejection avoids testing far-away bullets.
    cells={}
    size=96
    for index,w in enumerate(game.prism_waves):
        if w.hp<=0:continue
        xs=w.line[::2]+w.old[::2];ys=w.line[1::2]+w.old[1::2]
        for cx in range(math.floor((min(xs)-8)/size),math.floor((max(xs)+8)/size)+1):
            for cy in range(math.floor((min(ys)-8)/size),math.floor((max(ys)+8)/size)+1):
                cells.setdefault((cx,cy),[]).append(index)
    for bullet in game.bullets:
        if bullet.damage<=0:continue
        path=(bullet.x-bullet.vx*dt,bullet.y-bullet.vy*dt,bullet.x,bullet.y)
        candidates=set()
        for cx in range(math.floor((min(path[::2])-bullet.r)/size),math.floor((max(path[::2])+bullet.r)/size)+1):
            for cy in range(math.floor((min(path[1::2])-bullet.r)/size),math.floor((max(path[1::2])+bullet.r)/size)+1):
                candidates.update(cells.get((cx,cy),()))
        for index in sorted(candidates):
            w=game.prism_waves[index]
            key=('prism',w.owner,w.tier,w.side)
            if w.hp<=0 or key in bullet.hit:continue
            r=bullet.r+3+w.tier
            xs=w.line[::2]+w.old[::2];ys=w.line[1::2]+w.old[1::2]
            if max(path[::2])<min(xs)-r or min(path[::2])>max(xs)+r:continue
            if max(path[1::2])<min(ys)-r or min(path[1::2])>max(ys)+r:continue
            sweep1=(*w.old[:2],*w.line[:2]);sweep2=(*w.old[2:],*w.line[2:])
            if not any(intersects(path,line,r) for line in (w.line,w.old,sweep1,sweep2)):continue
            # Every edge is a one-hit wall. The projectile is consumed even when it
            # has pierce, so the wall cannot be bypassed by a high-pierce volley.
            dealt=min(w.hp,bullet.damage);w.hp=0;bullet.hit.add(key)
            mx,my=(w.line[0]+w.line[2])/2,(w.line[1]+w.line[3])/2
            w.damage_accum+=dealt
            if w.damage_timer<=0:
                game.numbers.append((mx,my,max(1,int(round(w.damage_accum))),.65,'armor'))
                w.damage_accum=0.;w.damage_timer=.4
            game.total_damage+=dealt
            if w.hp<=0:
                game.flash('burst',(w.line[0]+w.line[2])/2,(w.line[1]+w.line[3])/2,12,0,2,.2)
                game.events.append('shield_break')
            bullet.damage=0;bullet.y=-1000;break
