"""Readable enemy silhouettes and layered light effects; no external assets."""
import math
import random
from types import SimpleNamespace
import arcade
from config import COLORS, METEORS, WIDTH, HEIGHT, meteor_color
import prism
from engine import Game, direction
from encounters import EXPLOSION_RADIUS,MINE_RADIUS,LENS_RADIUS,SHIELD_RADIUS,WAVE_RADIUS

WHITE=(244,250,255)
ORANGE=(255,157,62)
PURPLE=(205,130,255)

def glow(x,y,r,color):
    batch=getattr(arcade.get_window(),'light_batch',None)
    if batch is not None:
        batch.emit('glow',x,y,max(1,r)*4.6,max(1,r)*4.6,color)
        return
    for scale,alpha in ((2.3,12),(1.55,26),(1,65)):
        arcade.draw_circle_filled(x,y,max(.1,r*scale),(*color[:3],alpha))
    arcade.draw_circle_filled(x,y,max(1,r*.26),WHITE)

def beam(x,y,tx,ty,color,width=3):
    batch=getattr(arcade.get_window(),'light_batch',None)
    if batch is not None:
        batch.emit('beam',(x+tx)/2,(y+ty)/2,math.hypot(tx-x,ty-y),width*4,color,-math.degrees(math.atan2(ty-y,tx-x)))
        return
    for factor,alpha in ((4,18),(2,55),(1,230)):
        arcade.draw_line(x,y,tx,ty,(*color[:3],alpha),width*factor)
    arcade.draw_line(x,y,tx,ty,WHITE,max(1,width*.3))

def ring(x,y,r,color,width=2):
    batch=getattr(arcade.get_window(),'light_batch',None)
    if batch is not None:
        batch.ring(x,y,max(1,r),color,width)
        return
    for factor,alpha in ((4,14),(2,40),(1,210)):
        arcade.draw_circle_outline(x,y,max(1,r),(*color[:3],alpha),width*factor)

def transform(e,points,angle):
    c,s=math.cos(angle),math.sin(angle)
    return [(e.x+(x*c-y*s)*e.r,e.y+(x*s+y*c)*e.r) for x,y in points]

def enemy_color(e):
    return meteor_color(e.kind)

def clipped_segment(x1,y1,x2,y2):
    """Clip a world-space warning line to the playable screen rectangle."""
    left,right,bottom,top=0,WIDTH,0,HEIGHT
    dx,dy=x2-x1,y2-y1
    t0,t1=0.,1.
    for p,q in ((-dx,x1-left),(dx,right-x1),(-dy,y1-bottom),(dy,top-y1)):
        if abs(p)<1e-8:
            if q<0:return None
            continue
        t=q/p
        if p<0:
            if t>t1:return None
            t0=max(t0,t)
        else:
            if t<t0:return None
            t1=min(t1,t)
    return x1+dx*t0,y1+dy*t0,x1+dx*t1,y1+dy*t1

def draw_charge_path(x,y,tx,ty,width,color,pulse=1):
    """Crisp bordered warning corridor with chevrons down the centerline and a
    pulsing diamond at the origin — a cleaner, more deliberate 'danger lane'
    read than a single blurred line."""
    segment=clipped_segment(x,y,tx,ty)
    if not segment:return
    sx,sy,ex,ey=segment
    dx,dy=direction(sx,sy,ex,ey,1)
    nx,ny=-dy,dx
    length=math.hypot(ex-sx,ey-sy)
    half=width*.5
    p1=(sx+nx*half,sy+ny*half);p2=(ex+nx*half,ey+ny*half)
    p3=(ex-nx*half,ey-ny*half);p4=(sx-nx*half,sy-ny*half)
    corners=[p1,p2,p3,p4]
    # Faint tinted fill so the corridor reads as one shape, not just an outline.
    arcade.draw_polygon_filled(corners,(*color,22))
    # Layered outline: a soft outer haze plus a crisp bright edge.
    arcade.draw_polygon_outline(corners,(*color,70),5)
    arcade.draw_polygon_outline(corners,(*color,235),2)
    arcade.draw_polygon_outline(corners,(255,255,255,120),1)
    # Evenly spaced chevrons down the centerline, sized to the corridor width.
    chevron_reach=min(14,half*.55)
    for d in range(28,int(length),100 if width>150 else 44):
        px,py=sx+dx*d,sy+dy*d
        back=(px-dx*chevron_reach,py-dy*chevron_reach)
        left=(back[0]+nx*chevron_reach*.7,back[1]+ny*chevron_reach*.7)
        right=(back[0]-nx*chevron_reach*.7,back[1]-ny*chevron_reach*.7)
        arcade.draw_line(*left,px,py,(*color,230),min(4,max(2,width*.05)))
        arcade.draw_line(*right,px,py,(*color,230),min(4,max(2,width*.05)))
    # Pulsing diamond marker at the origin, like a targeting emblem.
    diamond_r=half*.42+4*pulse
    diamond=[(sx,sy+diamond_r),(sx+diamond_r,sy),(sx,sy-diamond_r),(sx-diamond_r,sy)]
    arcade.draw_polygon_filled(diamond,(*color,60))
    arcade.draw_polygon_outline(diamond,(*color,235),2)
    ring(sx,sy,half*.9+5*pulse,color,2)

def warnings(e,clock,label):
    c=enemy_color(e)
    pulse=.5+.5*math.sin(clock*9)
    if e.kind in (13,14) and e.warning>0:
        angle=math.atan2(e.aim[1]-e.y,e.aim[0]-e.x)
        dash_warning=(e.kind==13 and e.boss_pattern%3==1) or (e.kind==14 and e.boss_pattern%3==2)
        if dash_warning:
            dx,dy=math.cos(angle),math.sin(angle);length=520 if e.kind==13 else 620;w=e.r+22
            tx,ty=e.x+dx*length,e.y+dy*length
            draw_charge_path(e.x,e.y,tx,ty,w*2,c,pulse)
            title=None
        elif e.kind==13 and e.boss_pattern%3==0:
            tx,ty=e.x+math.cos(angle)*1500,e.y+math.sin(angle)*1500
            draw_charge_path(e.x,e.y,tx,ty,38 if e.phase>=2 else 26,c,pulse)
            title='집속 레이저 · 조준선 이탈'
        else:
            count=20 if e.kind==13 else (48 if e.phase==2 else 36)
            base=e.age if e.kind==13 else e.age*(1.8 if e.boss_pattern%3 else -1.35)
            for index in range(count):
                a=base+index*math.tau/count;tx,ty=e.x+math.cos(a)*480,e.y+math.sin(a)*480
                arcade.draw_line(e.x,e.y,tx,ty,(*c,75),3)
            title='회전 탄막 · 선 사이로 회피'
        ring(e.x,e.y,e.r+15,c,2)
        if title:label(title,max(170,min(1110,e.x)),min(585,e.y+e.r+36),14,c,anchor_x='center')
    if e.kind in (4,5,26) and e.warning>0:
        dx,dy=direction(e.x,e.y,*e.aim,1)
        length=Game.dash_length(e);w=e.r*1.15 if e.kind==26 else e.r+16
        tx,ty=e.x+dx*length,e.y+dy*length
        draw_charge_path(e.x,e.y,tx,ty,w*2,c,pulse)
    if e.kind in (9,13,22) and (e.laser>0 or (e.warning>0 and e.kind in (9,22))):
        vx,vy=direction(e.x,e.y,*e.aim,1600)
        if e.laser>0:
            fade=max(0,min(1,e.laser/.9));width=(20 if e.kind==13 else 14)*(.25+.75*fade)
            arcade.draw_line(e.x,e.y,e.x+vx,e.y+vy,(*c,int(45*fade)),width*2.4)
            arcade.draw_line(e.x,e.y,e.x+vx,e.y+vy,(*c,int(225*fade)),width)
            arcade.draw_line(e.x,e.y,e.x+vx,e.y+vy,(*WHITE,int(245*fade)),max(1,width*.22))
            if fade>.15:glow(e.x,e.y,23*fade,c)
        else:
            if e.kind==9:
                draw_charge_path(e.x,e.y,e.x+vx,e.y+vy,14,c,pulse)
            else:
                arcade.draw_line(e.x,e.y,e.x+vx,e.y+vy,(*c,100),2)
            glow(e.x,e.y,10+6*pulse,c)
    if e.kind==19 and e.warning>0:
        x,y=e.aim;r=e.r+27
        arcade.draw_circle_filled(x,y,r,(*PURPLE,35))
        ring(x,y,r,PURPLE,3);ring(x,y,r+12+5*pulse,PURPLE,1.5)
        ring(x,y,r*max(.05,e.warning/1.2),WHITE,2)
        for i in range(4):
            a=i*math.pi/2
            dx,dy=math.cos(a),math.sin(a)
            beam(x+dx*(r+5),y+dy*(r+5),x+dx*(r+22),y+dy*(r+22),PURPLE,2)
        arcade.draw_line(e.x,e.y,x,y,(*PURPLE,65),2)
        label('도약 도착 지점',x,y+r+31,12,PURPLE,anchor_x='center')
    if e.kind in (12,16,18,25) and e.warning>0:
        r={12:EXPLOSION_RADIUS,16:MINE_RADIUS,18:190,25:WAVE_RADIUS}[e.kind]
        arcade.draw_circle_filled(e.x,e.y,r,(*c,12))
        ring(e.x,e.y,r,c,1.5)
        ring(e.x,e.y,e.r+(r-e.r)*(1-min(1,e.warning)),c,2)
        if e.kind==12:
            charge=max(0,min(1,1-e.warning))
            arcade.draw_circle_filled(e.x,e.y,e.r*1.03,(255,255,255,int(25+145*charge)))
            ring(e.x,e.y,e.r+5,(255,255,255,int(90+160*charge)),2+charge*3)

def enemy(e,clock,label,targeted=False):
    if e.kind==26:
        if getattr(e,'rush_stage','dash')=='cooldown':return
        a=math.atan2(e.vy,e.vx);c=(255,80,65)
        shape=transform(e,[(1.25,0),(.35,.9),(-.9,1),(-.65,.35),(-1.1,0),(-.65,-.35),(-.9,-1),(.35,-.9)],a)
        arcade.draw_polygon_filled(shape,(44,17,29));arcade.draw_polygon_outline(shape,c,3)
        for j in (-1,0,1):
            pts=transform(e,[(-.65,j*.55),(.25,j*.55),(.6,0)],a)
            arcade.draw_line(*pts[0],*pts[1],(255,190,90),3)
        glow(e.x,e.y,e.r*.4,(255,100,55))
        if e.dash>0:
            for offset in (-.6,0,.6):
                sx=e.x-math.sin(a)*e.r*offset;sy=e.y+math.cos(a)*e.r*offset
                beam(sx,sy,sx-math.cos(a)*380,sy-math.sin(a)*380,(255,95,55),12)
            ring(e.x,e.y,e.r+12,(255,200,125),3)
        if e.hp<e.max_hp:
            arcade.draw_lbwh_rectangle_filled(e.x-e.r,e.y+e.r+12,e.r*2*max(0,e.hp/e.max_hp),5,c)
        return
    if e.kind==24:
        # 보물 운석은 일반 오각형 대신, 금속 테두리와 잠금 코어가 있는 보물 상자 실루엣이다.
        c=(255,215,100);a=clock*.85
        outer=[(e.x+math.cos(a+i*math.tau/6)*e.r*1.18,e.y+math.sin(a+i*math.tau/6)*e.r*1.18) for i in range(6)]
        inner=[(e.x+math.cos(a+i*math.tau/6)*e.r*.82,e.y+math.sin(a+i*math.tau/6)*e.r*.82) for i in range(6)]
        arcade.draw_polygon_filled(outer,(29,31,42));arcade.draw_polygon_outline(outer,c,2.5)
        arcade.draw_polygon_filled(inner,(70,49,28));arcade.draw_polygon_outline(inner,(255,239,174),2)
        for i in range(3):
            angle=a+i*math.tau/3
            x,y=e.x+math.cos(angle)*e.r*.93,e.y+math.sin(angle)*e.r*.93
            glow(x,y,4,(255,186,68))
        arcade.draw_circle_filled(e.x,e.y,e.r*.34,(18,24,35));ring(e.x,e.y,e.r*.36,(255,242,192),2)
        arcade.draw_polygon_filled([(e.x,e.y+e.r*.2),(e.x+e.r*.16,e.y),(e.x,e.y-e.r*.2),(e.x-e.r*.16,e.y)],(255,220,95))
        glow(e.x,e.y,e.r*.5,(255,210,95));ring(e.x,e.y,e.r+6+2*math.sin(clock*5),(*c,180),1.5)
        label(f'{max(0,getattr(e,"treasure_lifetime",0)-e.age):.1f}s',e.x,e.y-e.r-22,10,c,anchor_x='center')
        label('보물',e.x,e.y+e.r+9,10,c,anchor_x='center')
        if e.hp<e.max_hp:
            arcade.draw_lbwh_rectangle_filled(e.x-e.r,e.y-e.r-9,e.r*2*max(0,e.hp/e.max_hp),3,c)
        return
    if getattr(e,'hatchling',False):
        # Hatchlings share the fast meteor's behavior, but use a luminous seed
        # silhouette so the parent meteor's summons are instantly recognizable.
        c=(139,229,115);a=math.atan2(e.vy,e.vx)
        shell=transform(e,[(1.05,0),(.28,.62),(-.72,.78),(-.48,0),(-.72,-.78),(.28,-.62)],a)
        core=transform(e,[(.42,0),(0,.36),(-.38,0),(0,-.36)],a)
        arcade.draw_polygon_filled(shell,(20,48,39));arcade.draw_polygon_outline(shell,c,3)
        arcade.draw_polygon_filled(core,(205,255,170));arcade.draw_polygon_outline(core,(245,255,225),1.5)
        for side in (-1,1):
            fin=transform(e,[(-.18,side*.3),(-.72,side*1.02),(.22,side*.55)],a)
            arcade.draw_polygon_filled(fin,(48,108,77,220));arcade.draw_polygon_outline(fin,(*c,210),2)
        glow(e.x,e.y,e.r*.7,c);ring(e.x,e.y,e.r+4,(202,255,170,150),1.5)
        label('부화체',e.x,e.y+e.r+9,9,c,anchor_x='center')
        if e.hp<e.max_hp:arcade.draw_lbwh_rectangle_filled(e.x-e.r,e.y-e.r-8,e.r*2*max(0,e.hp/e.max_hp),3,c)
        return
    c=enemy_color(e)
    dense=getattr(arcade.get_window(),'render_dense',False)
    angle=math.atan2(e.aim[1]-e.y,e.aim[0]-e.x) if e.warning>0 or e.laser>0 else math.atan2(e.vy,e.vx)
    rotation=prism.angle(getattr(e,'prism_age',e.age)) if e.kind==17 else (0 if e.kind==10 else e.age*e.spin)
    fixed={4:[(1,0),(-.8,.7),(-.4,0),(-.8,-.7)],
           5:[(1,0),(.3,.8),(-.2,.4),(-.9,.65),(-.6,0),(-.9,-.65),(-.2,-.4),(.3,-.8)],
           9:[(1,.23),(.2,.23),(-.25,.75),(-.85,.65),(-.85,-.65),(-.25,-.75),(.2,-.23),(1,-.23)],
           13:[(1,0),(.45,.22),(.82,.72),(.18,.46),(0,1),(-.22,.42),(-.9,.62),(-.55,0),(-.9,-.62),(-.22,-.42),(0,-1),(.18,-.46),(.82,-.72),(.45,-.22)],
           14:[(1,0),(.62,.38),(.35,.82),(0,.55),(-.42,.92),(-.72,.38),(-1,0),(-.72,-.38),(-.42,-.92),(0,-.55),(.35,-.82),(.62,-.38)],
           19:[(0,1),(.85,0),(0,-1),(-.85,0)],
           22:[(1,.12),(-.1,.12),(-.4,.7),(-.8,0),(-.4,-.7),(-.1,-.12),(1,-.12)],
           24:[(0,1),(.8,.3),(.65,-.65),(-.65,-.65),(-.8,.3)]}
    batch=getattr(arcade.get_window(),'body_batch',None)
    cached=batch is not None and batch.body_key(e,e.kind not in fixed and e.kind!=17) in batch.bodies
    if cached:points=()
    elif e.kind in fixed:
        points=transform(e,fixed[e.kind],angle if e.kind in (4,5,9,22) else rotation)
    elif e.kind==17:
        points=transform(e,[(math.cos(i*math.tau/6),math.sin(i*math.tau/6)) for i in range(6)],rotation)
    else:
        points=[(e.x+math.cos(a+rotation)*r*e.r,e.y+math.sin(a+rotation)*r*e.r) for a,r in e.outline]
    flash=max(0,min(1,getattr(e,'hit_flash',0)*10))
    batch=getattr(arcade.get_window(),'body_batch',None)
    if batch is not None:
        batch.body(e,points,angle if e.kind in (4,5,9,22) else rotation,c,e.kind not in fixed and e.kind!=17,targeted)
    else:
        body=(int(53+(245-53)*flash),int(38+(245-38)*flash),int(63+(245-63)*flash))
        arcade.draw_polygon_filled(points,body)
        arcade.draw_polygon_outline(points,(72,230,231,255) if targeted else c,5 if targeted else 3)
    if batch is None and not dense and e.kind not in fixed and e.kind!=17:
        for i in range(3):
            a=rotation+i*2.1+e.uid
            x,y=e.x+math.cos(a)*e.r*.4,e.y+math.sin(a)*e.r*.4
            arcade.draw_circle_filled(x,y,e.r*(.11+i*.025),(17,24,34))
            arcade.draw_line(e.x,e.y,x,y,(*c,60),1)
    if not dense or e.kind in (9,10,13,14,15,17,23,24,26):glow(e.x,e.y,e.r*.25,c)
    if e.kind==13:
        # Three crushing blades make the Stellar Shatterer readable at a glance.
        blade_count=6 if e.phase>=2 else 3
        for j in range(blade_count):
            a=rotation*(1.45 if e.phase>=2 else 1)+j*math.tau/blade_count
            beam(e.x+math.cos(a)*e.r*.18,e.y+math.sin(a)*e.r*.18,e.x+math.cos(a)*e.r*(1.02 if e.phase>=2 else .82),e.y+math.sin(a)*e.r*(1.02 if e.phase>=2 else .82),(255,196,105),6 if e.phase>=2 else 5)
        ring(e.x,e.y,e.r*.34,(255,225,170),3);glow(e.x,e.y,e.r*.32,(255,105,55))
        if e.phase>=2:
            for j in range(8):
                a=j*math.tau/8-rotation*.45
                beam(e.x+math.cos(a)*e.r*.78,e.y+math.sin(a)*e.r*.78,
                     e.x+math.cos(a)*e.r*1.42,e.y+math.sin(a)*e.r*1.42,(255,76,39,230),7)
            ring(e.x,e.y,e.r*1.28,(255,99,49,235),5)
            ring(e.x,e.y,e.r*.58,(255,235,159,255),5)
            ring(e.x,e.y,e.r+14+4*math.sin(clock*5),(255,103,45,220),4)
            for j in range(3):
                a=-rotation*2+j*math.tau/3
                arcade.draw_polygon_outline(transform(e,[(math.cos(a+k*math.tau/3)*.24+math.cos(a)*1.12,math.sin(a+k*math.tau/3)*.24+math.sin(a)*1.12) for k in range(3)],0),(255,205,105,190),2)
            for j in range(6):
                a=rotation*.8+j*math.tau/6
                arcade.draw_line(e.x+math.cos(a)*e.r*.62,e.y+math.sin(a)*e.r*.62,
                                 e.x+math.cos(a)*e.r*1.24,e.y+math.sin(a)*e.r*1.24,(255,105,55,215),3)
    elif e.kind==14:
        # The End Observer carries a rotating iris and an offset outer halo.
        ring(e.x,e.y,e.r*.72,(255,90,180),4)
        for layer in range(e.phase):
            ring(e.x,e.y,e.r+12+layer*13+5*math.sin(clock*(2.4+layer*.3)),(190+min(50,layer*25),75+layer*18,255,190),2+layer*.7)
        arcade.draw_circle_filled(e.x,e.y,e.r*.28,(18,5,28));arcade.draw_circle_filled(e.x,e.y,e.r*.13,(255,224,245))
        eye_count=6+2*(e.phase-1)
        for j in range(eye_count):
            a=-rotation*(1.8+e.phase*.22)+j*math.tau/eye_count
            glow(e.x+math.cos(a)*e.r*(.58+.08*(e.phase-1)),e.y+math.sin(a)*e.r*(.58+.08*(e.phase-1)),4+e.phase,(255,80,155))
    if e.kind in (13,14) and (e.warning>0 or getattr(e,'special_lock',0)>0):
        charge=.5+.5*math.sin(clock*13)
        glow(e.x,e.y,e.r*(.55+charge*.18),(255,145,72) if e.kind==13 else (255,58,155))
        ring(e.x,e.y,e.r+18+charge*12,(255,205,140,210) if e.kind==13 else (255,115,205,210),3)
    if e.kind in (13,14) and getattr(e,'phase_flash',0)>0:
        progress=1-min(1,e.phase_flash/2)
        evolution=(255,170,80) if e.kind==13 else (255,75,165)
        ring(e.x,e.y,e.r+35+progress*180,(*evolution,int(230*(1-progress))),5)
        ring(e.x,e.y,e.r+70+progress*100,(*evolution,int(165*(1-progress))),3)
        for j in range(8+e.phase*4):
            a=j*math.tau/(8+e.phase*4)+clock*.6
            inner=e.r*.35;outer=e.r*(1.45+progress*.75)
            arcade.draw_line(e.x+math.cos(a)*inner,e.y+math.sin(a)*inner,
                              e.x+math.cos(a)*outer,e.y+math.sin(a)*outer,(*evolution,int(195*(1-progress))),2)
    if e.kind in (13,14) and getattr(e,'overdrive_timer',0)>0:
        pulse=.5+.5*math.sin(clock*15)
        ring(e.x,e.y,e.r+34+6*pulse,(255,45,35,230),5)
        ring(e.x,e.y,e.r+48+8*pulse,(255,118,43,160),3)
        for j in range(12):
            a=j*math.tau/12+clock*2
            glow(e.x+math.cos(a)*(e.r+42),e.y+math.sin(a)*(e.r+42),4,(255,58,32))
    if e.kind==24:
        # Treasure keeps its body glow, but emits no trailing sparks.
        glow(e.x,e.y,e.r*.55,(255,236,190))
    if e.burn_time>0:
        pulse=.5+.5*math.sin(clock*11+e.uid)
        arcade.draw_circle_filled(e.x,e.y,e.r+5,(255,62,16,int(28+32*pulse)))
        ring(e.x,e.y,e.r+5+pulse*4,(255,91,28,245),3.5)
        ring(e.x,e.y,e.r+11,(255,205,72,155),2)
        for j in range(12):
            a=j*math.tau/12+e.uid*.37;inner=e.r*.72;outer=e.r*(1.08+(j%3)*.08)
            flame=outer+e.r*(.18+.12*pulse)*(1 if j%2 else .55)
            beam(e.x+math.cos(a)*inner,e.y+math.sin(a)*inner,e.x+math.cos(a)*flame,e.y+math.sin(a)*flame,(255,110+(j%3)*35,25,225),3)
        glow(e.x,e.y,e.r*(.75+.18*pulse),(255,82,22))
        label('화상',e.x,e.y+e.r+24,10,(255,174,65),anchor_x='center')
    if e.kind in (4,5):
        for j in range(3 if e.kind==5 else 1):
            points=transform(e,[(.55-j*.35,-.2),(.8-j*.35,0),(.55-j*.35,.2)],angle)
            arcade.draw_line(*points[0],*points[1],c,2);arcade.draw_line(*points[1],*points[2],c,2)
        if e.dash>0:
            beam(e.x,e.y,e.x-e.vx*.10,e.y-e.vy*.10,c,e.r*.55)
    if e.kind in (6,7,8,9,22):
        for j in range(3 if e.kind==8 else (2 if e.kind==7 else 1)):
            a=angle+(j-1)*.3 if e.kind==8 else angle
            offset=(j-.5)*.28 if e.kind==7 else 0
            pts=transform(e,[(.15,offset),(.98,offset)],a)
            beam(*pts[0],*pts[1],c,3 if e.kind==9 else 2)
    if e.kind==19:
        for scale in (1.2,1.5):
            pts=transform(e,[(0,scale),(scale,0),(0,-scale),(-scale,0)],-rotation)
            arcade.draw_polygon_outline(pts,(*c,130),2)
    if e.kind==10:
        radius=180;progress=1-max(0,getattr(e,'buff_timer',5))/5
        arcade.draw_circle_outline(e.x,e.y,radius,(*c,65),1)
        arcade.draw_arc_outline(e.x,e.y,(e.r+12)*2,(e.r+12)*2,c,0,progress*360,3)
        for a in (0,math.pi/2,math.pi,math.pi*1.5):
            x,y=e.x+math.cos(a)*e.r*.5,e.y+math.sin(a)*e.r*.5
            arcade.draw_lbwh_rectangle_filled(x-4,y-4,8,8,c)
    if getattr(e,'buff_stacks',0):
        pulse=3+3*math.sin(clock*5+e.uid)
        ring(e.x,e.y,e.r+8+pulse,(173,82,255,225),3)
        ring(e.x,e.y,e.r+16-pulse*.35,(92,34,146,175),2)
        for j in range(6):
            a=clock*(1.8+j*.08)+j*math.tau/6+e.uid
            px=e.x+math.cos(a)*(e.r+13);py=e.y+math.sin(a)*(e.r+13)
            glow(px,py,3+(j%2),(205,118,255))
            arcade.draw_circle_filled(px,py,2,(242,210,255))
        label('증폭',e.x,e.y+e.r+27,10,(220,165,255),anchor_x='center')
    if e.kind==21:
        if e.hatch_count<3:
            attack=getattr(e,'attack',5.625)
            progress=max(0,min(1,1-attack/5.625))
            arcade.draw_arc_outline(e.x,e.y,(e.r+12)*2,(e.r+12)*2,c,0,progress*360,3)
            if attack<1:
                ring(e.x,e.y,e.r+15+4*math.sin(clock*14),c,2)
                label('부화 준비',e.x,e.y+e.r+25,11,c,anchor_x='center')
        for j in range(max(0,3-e.hatch_count)):
            a=j*math.tau/3
            glow(e.x+math.cos(a)*e.r*.5,e.y+math.sin(a)*e.r*.5,5,c)
    if e.kind in (15,18,25):
        ring(e.x,e.y,e.r+7,c,1.5)
        if e.kind==25: ring(e.x,e.y,e.r+14,c,1)
        if e.kind==15:ring(e.x,e.y,75 if getattr(e,'preview',False) else LENS_RADIUS,(*c,65),1)
    for j in range(len(getattr(e,'ally_shields',()))):
        shield=e.ally_shields[j];a=clock*2.1+j*math.tau/max(1,len(e.ally_shields));sx=e.x+math.cos(a)*(e.r+20);sy=e.y+math.sin(a)*(e.r+20)
        arcade.draw_circle_filled(sx,sy,10,(56,73,95));ring(sx,sy,10,(155,219,255,210),2)
        if len(shield)>2:ring(sx,sy,13,(174,184,199,int(80+120*max(0,shield[1]/shield[2]))),1)
    frozen=getattr(e,'frozen_intensity',0)
    if frozen:
        frost=(150,235,255);ring(e.x,e.y,e.r+4,(*frost,int(115+120*frozen)),2.5)
        for j in range(6):
            a=j*math.tau/6+e.uid*.71;inner=e.r*.72;outer=e.r*(1.02+.18*((j*37+e.uid)%5)/4)
            arcade.draw_line(e.x+math.cos(a)*inner,e.y+math.sin(a)*inner,e.x+math.cos(a)*outer,e.y+math.sin(a)*outer,(*frost,210),2)
    if e.kind==23:
        charge=max(0,min(1,1-getattr(e,'support_timer',2)/2))
        ring(e.x,e.y,SHIELD_RADIUS,(*c,65),1)
        ring(e.x,e.y,max(e.r+22,SHIELD_RADIUS*charge),(*c,145),2)
        for j,hp in enumerate(e.satellites):
            if hp>0:
                x,y,r=Game.satellite_position(e,j)
                arcade.draw_circle_filled(x,y,r,(56,73,95));ring(x,y,r,c,1)
    if e.kind==24:
        ring(e.x,e.y,e.r+4,c,1)
        label(f'{max(0,e.treasure_lifetime-e.age):.1f}s',e.x,e.y-e.r-22,10,c,anchor_x='center')
    if e.kind>=4: label(METEORS[e.kind][0],e.x,e.y+e.r+9,10,c,anchor_x='center')
    if e.hp<e.max_hp:
        for ratio,color in ((1,(35,45,62)),(max(0,e.display_hp/e.max_hp),WHITE),(max(0,e.hp/e.max_hp),c)):
            width=e.r*2*ratio
            if batch is not None:
                batch.emit('pixel',e.x-e.r+width/2,e.y-e.r-7.5,width,3,color)
            else:arcade.draw_lbwh_rectangle_filled(e.x-e.r,e.y-e.r-9,width,3,color)

def enemy_preview(kind,x,y,clock,label):
    """Draw the encyclopedia silhouette with a subtle continuous rotation."""
    row=METEORS[kind];rng=random.Random(9000+kind);count=rng.randint(9,14)
    outline=tuple((i*math.tau/count+rng.uniform(-.10,.10),rng.uniform(.72,1)) for i in range(count))
    facing=-math.pi*.18
    e=SimpleNamespace(kind=kind,x=x,y=y,hp=1,max_hp=1,display_hp=1,aim=(x+95,y),warning=0,laser=0,
        vx=math.cos(facing),vy=math.sin(facing),age=clock*.35,spin=1.0,r=min(42,max(22,row[3])),outline=outline,uid=kind+1,
        burn_time=0,burn_number=0,hit_flash=0,dash=0,attack=5.625,hatch_count=0,satellites=[30,30,30],speed_factor=.18,
        echo_boost=0,treasure_lifetime=6,preview=True,phase=1,boss_pattern=0,ally_shields=[],support_timer=2)
    enemy(e,clock,label)

def projectiles(g):
    window=arcade.get_window()
    detail=0 if getattr(window,'render_dense',False) else window.settings.get('quality',1.)
    if g.boss_arena_radius<700:
        radius=g.boss_arena_radius
        ring(640,350,radius,(255,70,145,235),5)
        ring(640,350,radius+12,(255,70,145,90),14)
        for j in range(24):
            a=j*math.tau/24+g.elapsed*.07
            x,y=640+math.cos(a)*radius,350+math.sin(a)*radius
            arcade.draw_line(x,y,x+math.cos(a)*16,y+math.sin(a)*16,(255,130,180,190),2)
    for core in g.boss_cores:
        c=(255,166,75) if core.kind==13 else (255,78,156)
        owner=next((e for e in g.enemies if e.uid==core.owner and e.hp>0),None)
        if owner:beam(core.x,core.y,owner.x,owner.y,(*c,105),7)
        ring(core.x,core.y,core.r+12,(*c,170),3)
        points=[(core.x+math.cos(j*math.tau/8+g.elapsed*.4)*core.r,
                 core.y+math.sin(j*math.tau/8+g.elapsed*.4)*core.r) for j in range(8)]
        arcade.draw_polygon_filled(points,(18,16,35))
        arcade.draw_polygon_outline(points,(*c,255),4)
        glow(core.x,core.y,core.r*.55,c)
        arcade.draw_circle_filled(core.x,core.y,core.r*.26,(245,242,255))
        arcade.draw_line(core.x-core.r,core.y-core.r-13,
                         core.x-core.r+core.r*2*max(0,core.hp/core.max_hp),core.y-core.r-13,(*c,230),4)
        ring(core.x,core.y,core.r+21,(255,230,245,int(220*min(1,core.life/2))),2)
    for warp in g.boss_teleports:
        radius=68+16*(1-warp['life']/.95)
        ring(warp['x'],warp['y'],radius,(255,156,75,235),4)
        ring(warp['x'],warp['y'],radius*.5,(255,225,180,170),2)
    for b in g.bullets:
        color=(255,218,92) if b.drone else ((255,104,42) if b.burn else ((255,174,65) if b.explosive else ((141,116,255) if b.slow_field else (72,230,231))))
        beam(b.x,b.y,b.x-b.vx*(.020 if b.drone else .035),b.y-b.vy*(.020 if b.drone else .035),color,2 if b.drone else (5 if b.plasma else (4 if b.explosive else 3)))
        if b.drone: arcade.draw_circle_outline(b.x,b.y,3,WHITE,1)
        if b.explosive:ring(b.x,b.y,7,color,1)
    for b in g.hostile:
        if b.source==22:
            # Very fast sniper round: long layered after-image so the speed reads clearly.
            tail=.14
            color=(255,236,120)
            layers=((1.0,2,85),(.72,3,105),(.45,4,135),(.22,5,175)) if detail>=1 else ((1.0,3,105),(.22,5,175))
            for scale,width,alpha in layers:
                beam(b.x,b.y,b.x-b.vx*tail*scale,b.y-b.vy*tail*scale,(*color,alpha),width)
            for scale,radius,alpha in ((.12,4,120),(.24,3,90),(.38,2,60)):
                arcade.draw_circle_filled(b.x-b.vx*tail*scale,b.y-b.vy*tail*scale,radius,(*color,alpha))
            glow(b.x,b.y,b.r+2,color)
            arcade.draw_circle_outline(b.x,b.y,b.r+2,(255,255,255),1)
        else:
            beam(b.x,b.y,b.x-b.vx*.018,b.y-b.vy*.018,(255,88,120),2)
            if detail>0:glow(b.x,b.y,b.r,(255,88,120))
        if b.homing_timer>0:
            beam(b.x,b.y,b.x-b.vx*.045,b.y-b.vy*.045,(255,85,190,180),4)
            ring(b.x,b.y,b.r+5,(255,165,220,220),2)
        frozen=max((power for x,y,r,power,life in g.fields if (b.x-x)**2+(b.y-y)**2<r*r),default=0)
        if frozen:
            frost=(155,237,255);ring(b.x,b.y,b.r+4,(*frost,int(150+100*frozen)),1.5)
            arcade.draw_line(b.x-b.r-3,b.y,b.x+b.r+3,b.y,(*frost,210),1)
            arcade.draw_line(b.x,b.y-b.r-3,b.x,b.y+b.r+3,(*frost,210),1)

def flashes(g):
    batch=arcade.get_window().light_batch
    for zone in g.mine_zones:
        x,y=zone['x'],zone['y'];progress=(zone['age']%3)/3
        charge=1-progress
        # The outer boundary is the exact damage radius. The orange core and
        # contracting spokes make the next double detonation readable.
        batch.emit('disc',x,y,MINE_RADIUS*2,MINE_RADIUS*2,(69,18,104,155))
        batch.emit('disc',x,y,MINE_RADIUS*1.42,MINE_RADIUS*1.42,(255,71,63,105))
        batch.emit('glow',x,y,MINE_RADIUS*1.28,MINE_RADIUS*1.28,(255,119,34,120))
        ring(x,y,MINE_RADIUS,(197,64,255,245),4)
        ring(x,y,MINE_RADIUS-7,(255,61,91,220),2)
        ring(x,y,max(12,MINE_RADIUS*(.28+.62*charge)),(255,183,70,235),3)
        for j in range(10):
            a=j*math.tau/10-zone['age']*1.35
            inner=22+9*math.sin(zone['age']*4+j)
            outer=MINE_RADIUS-11
            arcade.draw_line(x+math.cos(a)*inner,y+math.sin(a)*inner,x+math.cos(a)*outer,y+math.sin(a)*outer,(214,92,255,145),2)
    for h in g.boss_hazards:
        warning=h['age']<h['delay'];color=(255,143,75) if h['kind']==13 else (255,73,141)
        if h.get('tether'):
            if warning:draw_charge_path(*h['line'],14,color,.5+.5*math.sin(g.elapsed*9))
            else:
                beam(*h['line'],(*color,75),20)
                beam(*h['line'],(*color,230),10)
                beam(*h['line'],(255,238,205,230),3)
            continue
        if h.get('rotating'):
            if warning:draw_charge_path(*h['line'],34,color,.5+.5*math.sin(g.elapsed*9))
            else:
                beam(*h['line'],(*color,80),48);beam(*h['line'],(*color,245),27);beam(*h['line'],(255,235,248,245),6)
                glow(h['line'][0],h['line'][1],38,color)
        else:
            fade=1 if warning else max(0,1-(h['age']-h['delay'])/.65)
            width=h.get('width',28)
            if warning:draw_charge_path(*h['line'],width,color,.5+.5*math.sin(g.elapsed*9))
            else:beam(*h['line'],(*color,int(255*fade)),width*max(.1,fade))
    for marker in g.boss_summons:
        if marker['delay']>.7:continue
        x,y=marker['x'],marker['y'];progress=1-max(0,marker['delay'])/.7
        arcade.draw_circle_filled(x,y,33,(255,91,47,35))
        ring(x,y,35,(255,121,64,220),3)
        ring(x,y,max(5,34*(1-progress)),(255,225,178,235),3)
    for mark in g.boss_marks:
        progress=min(1,mark['age']/mark['delay']);color=(255,143,75)
        arcade.draw_circle_filled(mark['x'],mark['y'],mark['radius'],(*color,int(18+28*progress)))
        ring(mark['x'],mark['y'],mark['radius'],(*color,220),3)
        ring(mark['x'],mark['y'],max(8,mark['radius']*(1-progress)),(255,235,190,240),3)
        for j in range(6):
            a=j*math.tau/6+g.elapsed*.25
            inner=mark['radius']*.45;outer=mark['radius']*.86
            arcade.draw_line(mark['x']+math.cos(a)*inner,mark['y']+math.sin(a)*inner,mark['x']+math.cos(a)*outer,mark['y']+math.sin(a)*outer,(*color,160),2)
    for x,y,r,power,life in g.fields:
        arcade.draw_circle_filled(x,y,r,(36,145,186,42))
        ring(x,y,r,(108,225,255,230),2.5);ring(x,y,max(2,r-5),(181,246,255,105),1)
        seed=int(abs(x*31+y*17))
        for j in range(20):
            jitter=((seed+j*73)%101)/101-.5;a=j*math.tau/20+jitter*.20
            inner=r*(.16+((seed+j*29)%23)/100);outer=r*(.48+((seed+j*47)%42)/100)
            width=1.2+((seed+j*19)%3)*.45
            x1,y1=x+math.cos(a)*inner,y+math.sin(a)*inner;x2,y2=x+math.cos(a)*outer,y+math.sin(a)*outer
            arcade.draw_line(x1,y1,x2,y2,(130,230,255,175),width)
            if j%3==0:
                branch=a+(.35 if j%2 else -.35)
                arcade.draw_line(x2,y2,x2+math.cos(branch)*r*.09,y2+math.sin(branch)*r*.09,(190,247,255,150),1)
    for kind,x,y,tx,ty,c,life in g.flashes:
        color=COLORS[c] if isinstance(c,int) else c
        if kind=='shield_hit':
            progress=1-min(1,life/.35);ring(x,y,28+progress*18,(235,246,255,int(230*(1-progress))),3)
            for j in range(6):
                a=j*math.tau/6+progress*.4;beam(x+math.cos(a)*20,y+math.sin(a)*20,x+math.cos(a)*(32+progress*15),y+math.sin(a)*(32+progress*15),(225,241,255,int(180*(1-progress))),2)
        elif kind=='player_shield_break':
            progress=1-min(1,life/.85);radius=30+progress*78
            ring(x,y,radius,(225,241,255,int(245*(1-progress))),4)
            for j in range(14):
                a=j*math.tau/14+j*.19;inner=28+progress*34;outer=inner+18+progress*28
                beam(x+math.cos(a)*inner,y+math.sin(a)*inner,x+math.cos(a)*outer,y+math.sin(a)*outer,(225,241,255,int(235*(1-progress))),2.5)
        elif kind=='chain':
            pts=[(x,y)]+[(x+(tx-x)*i/5+math.sin(i*19+x)*9,y+(ty-y)*i/5+math.cos(i*17+y)*9) for i in range(1,5)]+[(tx,ty)]
            for a,b in zip(pts,pts[1:]): beam(*a,*b,color,2)
        elif kind=='sun': beam(x,0,x,720,color,75*min(1,life*4))
        elif kind=='burn':
            progress=max(0,min(1,1-life/.65));radius=tx*(.35+.65*progress)
            ring(x,y,radius,(255,88,24,int(255*(1-progress))),4)
            ring(x,y,max(2,radius-8),(255,205,82,int(220*(1-progress))),2)
            for j in range(10):
                a=j*math.tau/10+j*.17;beam(x+math.cos(a)*radius*.45,y+math.sin(a)*radius*.45,x+math.cos(a)*radius,y+math.sin(a)*radius,(255,112,35,int(210*(1-progress))),2)
        elif kind=='nova':
            progress=max(0,min(1,1-life/.7));radius=tx*progress
            # Faint fixed boundary communicates the exact collision radius.
            ring(x,y,tx,(123,94,255,int(95*life/.7)),2)
            if radius>2:
                batch.emit('disc',x,y,radius*2,radius*2,(62,68,210,int(65*(1-progress))))
                ring(x,y,radius,(116,218,255,int(255*(1-progress*.55))),7)
                ring(x,y,max(2,radius-12),(193,113,255,int(225*(1-progress*.6))),3)
                for j in range(12):
                    a=j*math.tau/12+progress*.8
                    beam(x+math.cos(a)*radius*.72,y+math.sin(a)*radius*.72,x+math.cos(a)*radius,y+math.sin(a)*radius,(161,119,255,int(190*(1-progress))),2)
        elif kind=='debris':
            progress=1-min(1,life/.48)
            radius=tx
            size=max(4,radius*(.35+progress*2.5)*2)
            batch.emit('burst',x,y,size,size,(*color,int(210*(1-progress))))
        else:
            r=max(2,tx*(1-min(1,life)))
            glow(x,y,r*.5,color);ring(x,y,r,color,2)
