"""Bounded support abilities and telegraphed enemy hazards."""
import math
from dataclasses import dataclass
from config import meteor_color
EXPLOSION_RADIUS=150
MINE_RADIUS=80
LENS_RADIUS=200
SHIELD_RADIUS=100
WAVE_RADIUS=200
BUFF_RADIUS=180
BUFF_PERIOD=5.
BUFF_SPEED=.08
BUFF_HP=.15
BUFF_CAP=1

@dataclass
class BossCore:
    uid: int
    owner: int
    kind: int
    x: float
    y: float
    hp: float
    max_hp: float
    life: float=8.
    r: float=36.

def phase_ceiling(boss):
    if boss.kind==13:return boss.max_hp if boss.phase==1 else boss.max_hp*.5
    return boss.max_hp*(1 if boss.phase==1 else (.67 if boss.phase==2 else .34))

def summon_boss_core(game,boss):
    game.uid+=1
    side=-1 if game.rng.random()<.5 else 1
    x=max(100,min(1180,boss.x+side*210))
    y=max(140,min(570,boss.y+game.rng.uniform(-95,95)))
    if boss.kind==14 and boss.phase==3 and game.boss_arena_radius<700:
        dx,dy=x-640,y-350;distance=math.hypot(dx,dy)
        limit=game.boss_arena_radius-58
        if distance>limit:x,y=640+dx/distance*limit,350+dy/distance*limit
    core_hp=max(50,boss.max_hp*(.015 if boss.kind==14 else .035))
    core=BossCore(-game.uid,boss.uid,boss.kind,x,y,core_hp,core_hp)
    game.boss_cores.append(core)
    boss.special_lock=core.life
    game.flash('burst',x,y,100,0,meteor_color(boss.kind),.6)
    game.events.append('boss')

def break_boss_core(game,core):
    if core not in game.boss_cores:return
    game.boss_cores.remove(core)
    boss=next((e for e in game.enemies if e.uid==core.owner and e.hp>0),None)
    if boss:
        dealt=min(boss.hp,boss.max_hp*.10)
        boss.hp-=dealt
        game.total_damage+=dealt
        game.numbers.append((boss.x,boss.y+boss.r+35,int(dealt),1.,'skill'))
        boss.special_lock=0
        boss.phase_flash=max(boss.phase_flash,.55)
    game.flash('burst',core.x,core.y,125,0,meteor_color(core.kind),.7)
    game.events.append('explosion')

def update_boss_cores(game,dt):
    for core in game.boss_cores[:]:
        boss=next((e for e in game.enemies if e.uid==core.owner and e.hp>0),None)
        if boss is None:
            game.boss_cores.remove(core);continue
        core.life-=dt
        if core.life<=0:
            game.boss_cores.remove(core)
            boss.overdrive_timer=10.
            boss.special_timer=min(boss.special_timer,.55)
            boss.attack=min(boss.attack,.45)
            boss.special_lock=0
            game.flash('burst',boss.x,boss.y,115,0,meteor_color(boss.kind),.55)
            game.events.append('boss')

def damage_enemy(enemy,amount,game=None):
    if game is not None and enemy.kind in (13,14) and any(core.owner==enemy.uid for core in game.boss_cores):
        return 0
    # Orbit shields have real HP and pass only overflow damage to the meteor.
    if enemy.ally_shields:
        shield=enemy.ally_shields[0]
        # 궤도 방패는 체력 수치 없이 한 번의 공격만 막는다.
        absorbed=amount;shield[1]=0;amount=0
        if game is not None:
            game.total_damage+=absorbed
            enemy.armor_damage_accum+=absorbed
            if enemy.armor_damage_timer<=0:
                game.numbers.append((enemy.x,enemy.y+enemy.r+18,max(1,int(round(enemy.armor_damage_accum))),.65,'armor'))
                enemy.armor_damage_accum=0.;enemy.armor_damage_timer=.4
        if shield[1]<=0:
            enemy.ally_shields.pop(0);enemy.shield_broke=True
            if game is not None:
                game.flash('burst',enemy.x,enemy.y,enemy.r+24,0,2,.25)
                game.events.append('shield_break')
        if amount<=0:return 0
    enemy.hp-=amount
    return amount

def support(game,dt):
    living=[e for e in game.enemies if e.hp>0]
    for e in living:e.ally_shields[:]=[[shield[0]-dt,*shield[1:]] for shield in e.ally_shields if shield[0]>dt and shield[1]>0]
    for e in living:
        if e.kind==10:
            e.buff_timer=getattr(e,'buff_timer',BUFF_PERIOD)-dt
            if e.buff_timer<=0:
                e.buff_timer+=BUFF_PERIOD
                for target in living:
                    if target.kind in (10,13,14,26) or math.hypot(e.x-target.x,e.y-target.y)>BUFF_RADIUS:continue
                    if getattr(target,'buff_stacks',0):continue
                    target.buff_stacks=1
                    extra=target.max_hp*BUFF_HP
                    target.max_hp+=extra;target.hp+=extra
                    target.speed*=1+BUFF_SPEED;target.speed_factor*=1+BUFF_SPEED
                    game.flash('burst',target.x,target.y,target.r+12,0,meteor_color(target.kind),.35)
                game.flash('burst',e.x,e.y,BUFF_RADIUS,0,meteor_color(e.kind),.5)
                game.events.append('shield_cast')
        if e.kind==15:
            e.lens_sound_timer-=dt
            pulled=False
            for target in game.bullets:
                dx,dy=e.x-target.x,e.y-target.y;d=math.hypot(dx,dy)
                if 1<d<LENS_RADIUS:
                    # With a clear lane, the lens seizes the round outright and
                    # bends it directly into the core. A meteor intersecting that
                    # lane can still body-block the captured shot.
                    blocked=False
                    for blocker in living:
                        if blocker is e or blocker.hp<=0:continue
                        bx,by=blocker.x-target.x,blocker.y-target.y
                        projection=(bx*dx+by*dy)/max(1,d*d)
                        if not 0<projection<1:continue
                        nearest_x=target.x+dx*projection;nearest_y=target.y+dy*projection
                        if math.hypot(blocker.x-nearest_x,blocker.y-nearest_y)<blocker.r+target.r:
                            blocked=True;break
                    if not blocked:
                        # Curve into the lens over time instead of replacing the
                        # velocity in one frame (which looked like teleporting).
                        current=max(260,math.hypot(target.vx,target.vy))
                        desired=min(820,current*1.06)
                        blend=1-math.exp(-4.2*dt)
                        target.vx+=(dx/d*desired-target.vx)*blend
                        target.vy+=(dy/d*desired-target.vy)*blend
                        target.target_uid=e.uid;target.launch_angle=math.atan2(target.vy,target.vx)
                    else:
                        strength=1500*(1-d/LENS_RADIUS)**2+350
                        target.vx+=dx/d*strength*dt;target.vy+=dy/d*strength*dt
                    pulled=True
            if pulled and e.lens_sound_timer<=0:
                e.lens_sound_timer=1.25;game.events.append('gravity_pull')
        if e.kind==23:
            e.support_timer-=dt
            if not e.charge_announced:
                e.charge_announced=True;game.events.append('shield_charge')
            if e.support_timer<=0:
                e.support_timer+=2.;e.charge_announced=False
                for target in living:
                    if target is e or math.hypot(e.x-target.x,e.y-target.y)>SHIELD_RADIUS:continue
                    target.ally_shields[:]=[[4.,1.,1.]]
                game.events.append('shield_cast')

def update_hazards(game,dt):
    p=game.player
    update_boss_cores(game,dt)
    for marker in game.boss_summons[:]:
        owner=next((e for e in game.enemies if e.uid==marker['owner'] and e.hp>0),None)
        if owner is None:game.boss_summons.remove(marker);continue
        if marker['delay']>.7:
            marker['x']=max(65,min(1215,p.x));marker['y']=max(100,min(620,p.y))
        marker['delay']-=dt
        if marker['delay']<=0:
            child=game.spawn(0,marker['x'],marker['y'])
            if child:
                child.speed=0;child.vx=child.vy=0;child.max_hp*=3;child.hp=child.max_hp
                game.boss_hazards.append(dict(owner=owner.uid,child_uid=child.uid,line=(owner.x,owner.y,child.x,child.y),delay=.4,age=0.,hit=False,kind=13,damage=game.enemy_damage(13,True)*.8,tether=True,hit_cooldown=0.))
                game.flash('burst',child.x,child.y,65,0,meteor_color(13),.35)
            game.boss_summons.remove(marker)
    if any(e.kind==14 and e.phase==3 and e.hp>0 for e in game.enemies):
        if not game.boss_cores:game.boss_arena_radius=max(285.,game.boss_arena_radius-27*dt)
    else:game.boss_arena_radius=730.
    for warp in game.boss_teleports[:]:
        owner=next((e for e in game.enemies if e.uid==warp['owner'] and e.hp>0),None)
        if owner is None:game.boss_teleports.remove(warp);continue
        warp['life']-=dt
        if warp['life']<=0:
            owner.x,owner.y=warp['x'],warp['y']
            owner.vx=owner.vy=0
            if math.hypot(p.x-owner.x,p.y-owner.y)<owner.r+p.r+24:game.hurt(game.enemy_damage(owner.kind,True))
            game.flash('burst',owner.x,owner.y,owner.r+55,0,meteor_color(owner.kind),.55)
            game.boss_teleports.remove(warp)
            game.events.append('boss')
    for zone in game.mine_zones[:]:
        zone['age']+=dt
        if zone['age']>=zone['next'] and zone['next']<=9:
            zone['next']+=3.;zone['burst']=2;zone['burst_at']=zone['age']
        if zone['burst'] and zone['age']>=zone['burst_at']:
            zone['burst']-=1;zone['burst_at']+=.16
            before=p.hp+p.shield
            if math.hypot(p.x-zone['x'],p.y-zone['y'])<=MINE_RADIUS+p.r:
                if zone.get('instant'):p.invincible=0
                game.hurt(zone['damage'])
            if p.hp+p.shield<before:zone['hits']+=1
            game.flash('burst',zone['x'],zone['y'],MINE_RADIUS,0,2,.3);game.events.append('mine')
        instant_done=zone.get('instant') and not zone['burst']
        if instant_done or (zone['age']>=9 and not zone['burst']) or zone['hits']>=2:game.mine_zones.remove(zone)
    for h in game.boss_hazards[:]:
        owner=next((e for e in game.enemies if e.uid==h['owner'] and e.hp>0),None)
        if owner is None:
            game.boss_hazards.remove(h);continue
        if h.get('tether'):
            child=next((e for e in game.enemies if e.uid==h['child_uid'] and e.hp>0),None)
            if child is None:game.boss_hazards.remove(h);continue
            h['line']=(owner.x,owner.y,child.x,child.y)
            h['age']+=dt;h['hit_cooldown']=max(0,h['hit_cooldown']-dt)
            if h['age']>=h['delay'] and h['hit_cooldown']<=0:
                x,y,tx,ty=h['line'];dx,dy=tx-x,ty-y
                t=max(0,min(1,((p.x-x)*dx+(p.y-y)*dy)/max(1,dx*dx+dy*dy)))
                if math.hypot(p.x-x-dx*t,p.y-y-dy*t)<p.r+7:
                    game.hurt(h['damage']);h['hit_cooldown']=.7
            continue
        if h.get('rotating'):
            h['age']+=dt;h['hit_cooldown']=max(0,h.get('hit_cooldown',0)-dt)
            angle=h['start']+h['speed']*max(0,h['age']-h['delay'])
            h['line']=(owner.x,owner.y,owner.x+math.cos(angle)*1800,owner.y+math.sin(angle)*1800)
            if h['age']>=h['delay']:
                x,y,tx,ty=h['line'];dx,dy=tx-x,ty-y
                t=max(0,min(1,((p.x-x)*dx+(p.y-y)*dy)/max(1,dx*dx+dy*dy)))
                if h['hit_cooldown']<=0 and math.hypot(p.x-x-dx*t,p.y-y-dy*t)<p.r+17:
                    game.hurt(h['damage']);h['hit_cooldown']=.65
            continue
        previous=h['age'];h['age']+=dt
        if previous<h['delay']<=h['age']:
            game.events.append('boss_laser');game.boss_shake=max(game.boss_shake,.30)
        if h['delay']<=h['age']<h['delay']+.65 and not h['hit']:
            x,y,tx,ty=h['line'];dx,dy=tx-x,ty-y
            t=max(0,min(1,((p.x-x)*dx+(p.y-y)*dy)/max(1,dx*dx+dy*dy)))
            if math.hypot(p.x-x-dx*t,p.y-y-dy*t)<p.r+h.get('width',28)/2:
                game.hurt(h['damage']);h['hit']=True
        if h['age']>=h['delay']+.65:game.boss_hazards.remove(h)
    for mark in game.boss_marks[:]:
        if not any(e.uid==mark['owner'] and e.hp>0 for e in game.enemies):
            game.boss_marks.remove(mark);continue
        mark['age']+=dt
        if mark['age']>=mark['delay'] and not mark['hit']:
            mark['hit']=True
            if math.hypot(p.x-mark['x'],p.y-mark['y'])<mark['radius']+p.r:game.hurt(mark['damage'])
            game.flash('burst',mark['x'],mark['y'],mark['radius'],0,4,.4);game.events.append('explosion')
        if mark['age']>=mark['delay']+.45:game.boss_marks.remove(mark)

def install_rotating_lasers(game,e,count):
    """Install the final boss pressure beam(s), replacing the previous phase set."""
    game.boss_hazards[:]=[h for h in game.boss_hazards if not (h.get('rotating') and h['owner']==e.uid)]
    base=math.atan2(game.player.y-e.y,game.player.x-e.x)
    for index in range(count):
        angle=base+index*math.tau/count
        game.boss_hazards.append(dict(owner=e.uid,line=(e.x,e.y,e.x,e.y),delay=1.25,age=0.,hit=False,
            kind=e.kind,damage=game.enemy_damage(e.kind,True)*.55,rotating=True,start=angle,speed=.20,hit_cooldown=0.))

def summon_mid_meteors(game,boss):
    p=game.player
    for index in range(3 if boss.phase>=2 else 1):
        delay=.7+index*3.
        game.boss_summons.append(dict(owner=boss.uid,x=max(65,min(1215,p.x)),
            y=max(100,min(620,p.y)),delay=delay,initial=.7))
    game.events.append('boss')

def mid_triple_laser(game,boss):
    angle=math.atan2(boss.aim[1]-boss.y,boss.aim[0]-boss.x)
    width=38 if boss.phase>=2 else 26
    for index,offset in enumerate((-.16,0,.16)):
        a=angle+offset
        game.boss_hazards.append(dict(owner=boss.uid,line=(boss.x,boss.y,boss.x+math.cos(a)*1600,boss.y+math.sin(a)*1600),
            delay=.08+index*.48,age=0.,hit=False,kind=13,damage=game.enemy_damage(13,True),
            width=width))

def boss_special(game,e,dt,ready):
    e.special_timer-=dt
    if not ready or e.special_timer>0 or e.dash>0 or e.laser>0 or e.warning>0 or any(core.owner==e.uid for core in game.boss_cores):return
    e.special_timer=(7.2 if e.phase>=2 else 10) if e.kind==13 else (6.5 if e.phase>=3 else 8)
    e.core_cycle+=1
    if e.core_cycle%3==0:
        summon_boss_core(game,e)
        e.attack=max(e.attack,2.)
        return
    e.attack=4.;e.special_lock=3.2;e.vx=e.vy=0
    p=game.player;lines=[]
    if e.kind==13:
        if e.core_cycle%2==0:
            game.boss_teleports.append(dict(owner=e.uid,x=max(80,min(1200,p.x)),y=max(105,min(600,p.y)),life=.95))
            game.events.append('boss')
            return
        # Shatter marks give this boss a spatial attack beyond lasers/dashes.
        mark_count=2 if e.phase>=2 else 1
        for index in range(mark_count):
            lead=.34+index*.42
            x=max(70,min(1210,p.x+p.vx*lead));y=max(110,min(620,p.y+p.vy*lead))
            game.boss_marks.append(dict(owner=e.uid,x=x,y=y,radius=82 if e.phase==1 else 94,
                delay=1.05-index*.12,age=0.,hit=False,damage=game.enemy_damage(e.kind,True)*.9))
        base=math.atan2(p.y-e.y,p.x-e.x);line_count=15 if e.phase>=2 else 9
        for index in range(line_count):
            a=base+index*math.tau/line_count
            lines.append(((e.x,e.y,e.x+math.cos(a)*1600,e.y+math.sin(a)*1600),1.30+(index%3)*.36))
    else:
        if e.core_cycle%2==0:
            base=math.atan2(p.y-e.y,p.x-e.x)
            for offset in (-.45,-.22,0,.22,.45):
                game.enemy_shot(e,base+offset)
                game.hostile[-1].homing_timer=2.2 if e.phase>=3 else 1.6
            game.events.append('boss')
            return
        variant=e.boss_pattern%3
        if variant==0:
            for x in (180,480,780,1080):lines.append(((x,0,x,642),1.35))
            for y in (140,340,540):lines.append(((0,y,1280,y),2.35))
        elif variant==1:
            # Crossing diagonal execution lanes force a different dodge rhythm.
            for offset in (-320,0,320):
                lines.append(((-160+offset,0,1120+offset,642),1.25))
                lines.append(((1440-offset,0,160-offset,642),2.05))
        else:
            # A closing cage leaves one shifting safe lane instead of repeating a grid.
            for x in (120,320,520,760,960,1160):lines.append(((x,0,x,642),1.15+abs(640-x)/900))
            for y in (110,260,410,560):lines.append(((0,y,1280,y),2.15+(y%3)*.12))
    game.boss_hazards.extend(dict(owner=e.uid,line=line,delay=delay,age=0.,hit=False,kind=e.kind,damage=game.enemy_damage(e.kind,True)*(0.85 if e.kind==13 else 1.1)) for line,delay in lines)
    game.events.append('boss');game.boss_shake=max(game.boss_shake,.25)
