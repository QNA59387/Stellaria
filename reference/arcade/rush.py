"""Independent approach, locked warning, dash, chase and exit cycle."""
import math
from config import WIDTH,HEIGHT
SPEED=4200.
WARNING=1.35
COOLDOWN=5.
def spawn_interval(elapsed):
    return max(12.,36.-max(0.,elapsed-300.)*.04)
def outside(e,margin=0):
    return not (-e.r-margin<e.x<WIDTH+e.r+margin and -e.r-margin<e.y<HEIGHT+e.r+margin)
def prepare(game,e):
    angle=game.rng.uniform(0,math.tau)
    dx,dy=math.cos(angle),math.sin(angle)
    px,py=game.player.x,game.player.y
    distances=[]
    if dx>0:distances.append((px+e.r+20)/dx)
    elif dx<0:distances.append((WIDTH+e.r+20-px)/-dx)
    if dy>0:distances.append((py+e.r+20)/dy)
    elif dy<0:distances.append((HEIGHT+e.r+20-py)/-dy)
    distance=min(distances)
    e.rush_entry=(px-dx*distance,py-dy*distance)
    e.x=e.rush_entry[0]-dx*max(WIDTH,HEIGHT)*.65
    e.y=e.rush_entry[1]-dy*max(WIDTH,HEIGHT)*.65
    e.rush_stage='approach';e.warning=0;e.dash=0
    e.vx=dx*SPEED;e.vy=dy*SPEED
def update(game,e,dt):
    p=game.player
    if e.rush_stage=='approach':
        dx,dy=e.rush_entry[0]-e.x,e.rush_entry[1]-e.y
        distance=math.hypot(dx,dy)
        if distance<=SPEED*dt:
            e.x,e.y=e.rush_entry;e.aim=(p.x,p.y)
            angle=math.atan2(p.y-e.y,p.x-e.x)
            e.vx=math.cos(angle)*SPEED;e.vy=math.sin(angle)*SPEED
            e.warning=WARNING;e.rush_stage='warning'
        else:
            e.x+=dx/distance*SPEED*dt;e.y+=dy/distance*SPEED*dt
        return
    if e.rush_stage=='warning':
        e.warning=max(0,e.warning-dt)
        if e.warning==0:
            e.rush_stage='dash';e.dash=1.;game.events.append('rush')
            game.boss_shake=max(game.boss_shake,.3)
        return
    if e.rush_stage in ('chase','cooldown'):
        e.rush_timer=max(0,e.rush_timer-dt)
        if e.rush_timer==0:
            angle=math.atan2(e.y-HEIGHT*.5,e.x-WIDTH*.5)
            e.vx=math.cos(angle)*SPEED;e.vy=math.sin(angle)*SPEED
            e.rush_stage='exit'
        else:
            dx,dy=p.x-e.x,p.y-e.y;d=max(1,math.hypot(dx,dy))
            game.drift(e,dx/d*e.speed*.65,dy/d*e.speed*.65,dt,3)
        return
    ox,oy=e.x,e.y;e.x+=e.vx*dt;e.y+=e.vy*dt
    if e.rush_stage=='exit':
        if outside(e,120):prepare(game,e)
        return
    dx,dy=e.x-ox,e.y-oy
    t=max(0,min(1,((p.x-ox)*dx+(p.y-oy)*dy)/max(1,dx*dx+dy*dy)))
    if math.hypot(p.x-ox-dx*t,p.y-oy-dy*t)<e.r+p.r:game.hurt(game.enemy_damage(26))
    if outside(e,50):
        e.rush_stage='chase';e.rush_timer=COOLDOWN;e.dash=0;e.vx=e.vy=0
