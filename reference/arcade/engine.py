"""그래픽과 분리된 전투 시뮬레이션. 시간은 초, 좌표는 픽셀."""
import math
import random
from datetime import datetime
from dataclasses import dataclass, field
from collections import defaultdict
from config import WIDTH, HEIGHT, DURATION, METEORS, METEOR_MASS, METEOR_SPEED_MULTIPLIER, METEOR_VARIATION, DIFFICULTY_HP, XP_THRESHOLDS, ENEMY_BULLET_SPEED, SINGLE_BULLET_SPEED, SHOTGUN_BULLET_SPEED, BURST_BULLET_SPEED, SNIPER_BULLET_SPEED, PLAYER_RADIUS, DEATH_DURATION, CONTACT_DAMAGE, RANGED_DAMAGE, SECTOR_HP_GROWTH, SECTOR_DAMAGE_GROWTH, meteor_color
from upgrades import choices, tier_probabilities, available_cards, special_choices
import prism
from performance import SpatialHash, circles_overlap, integrate
from native_accel import tick_combo
import encounters

NOVA_RADIUS = 250
SPECIAL_PERIODS = {'nova':8, 'sun':3, 'judgment':5, 'meteor':7, 'singularity':9}
# Hard age caps so a bullet that never leaves screen bounds (e.g. trapped in a
# gravity-well orbit, or stalled by opposing knockback/pull forces) is still
# guaranteed to despawn instead of lingering forever as a "residual" sprite.
PLAYER_BULLET_LIFETIME = 6.0
HOSTILE_BULLET_LIFETIME = 16.0  # generous: early-game enemy bullets can be very slow
MAX_ENEMIES = 20
BUFF_DROP_BASE = .01
SPECIAL_CHEST_CHANCE = .01
BUFF_DATA = {
    'luck': ('행운', 18., (151,255,139)),
    'explosion': ('폭발', 0., (255,112,72)),
    'repair': ('수리', 0., (82,244,151)),
    'phase': ('위상', 0., (179,133,255)),
    'rapid': ('급속', 12., (72,230,231)),
    'triple': ('삼중', 12., (255,189,71)),
    'pierce': ('관통', 14., (104,181,255)),
    'overcharge': ('과충전', 10., (255,92,165)),
    'absorb': ('흡수', 0., (190,130,255)),
}
# 5분(300초) 이후로는 매 분 증가폭 자체가 2배로 뛴다 (누적 배율은 계속 이어짐).
SPIKE_TIME = 300.0

def _spiked_scale(elapsed, per_minute_growth):
    """1 + per_minute_growth 만큼 매분 증가하다가, SPIKE_TIME 이후로는 같은 증가폭이 2배가 된다."""
    minutes = elapsed / 60
    if elapsed <= SPIKE_TIME:
        return 1 + minutes * per_minute_growth
    base_at_spike = 1 + (SPIKE_TIME / 60) * per_minute_growth
    extra_minutes = (elapsed - SPIKE_TIME) / 60
    # 후반은 5분 시점 배율을 기준으로 생존 1초마다 1%씩 선형 증가합니다.
    return base_at_spike * (1 + (elapsed-SPIKE_TIME)*.01)

def _speed_scale(elapsed):
    """1 + min(2, elapsed/500) 형태의 기존 속도 배율. 5분 이후로는 상한 없이 증가폭 2배로 계속 상승."""
    if elapsed <= SPIKE_TIME:
        return 1 + min(2, elapsed / 500)
    base_at_spike = 1 + min(2, SPIKE_TIME / 500)
    return base_at_spike + (elapsed - SPIKE_TIME) / 500 * 2

def distance(a,b): return math.hypot(a.x-b.x,a.y-b.y)
def direction(x,y,tx,ty,speed):
    d=max(1,math.hypot(tx-x,ty-y))
    return (tx-x)/d*speed,(ty-y)/d*speed

COMBO_THRESHOLDS=(5,15,30,50,80,120,175,250,350,500,700,950,1250,1650,2200,3000)
COMBO_MULTIPLIERS=(1.1,1.2,1.3,1.4,1.5,1.6,1.7,1.8,1.9,2.,2.5,3.,3.5,4.,4.5,5.)
def combo_multiplier(combo):
    index=max((i for i,need in enumerate(COMBO_THRESHOLDS) if combo>=need),default=-1)
    return 1. if index<0 else COMBO_MULTIPLIERS[index]

@dataclass
class Player:
    x: float=640
    y: float=340
    vx: float=0
    vy: float=0
    r: float=PLAYER_RADIUS
    hp: float=100
    max_hp: float=100
    invincible: float=0
    shield: float=25
    stats: dict=field(default_factory=lambda:defaultdict(float,{'shield':25.0}))

@dataclass
class Bullet:
    x: float
    y: float
    vx: float
    vy: float
    damage: float
    r: float=4
    pierce: int=0
    hit: set=field(default_factory=set)
    explosive: float=0
    slow_field: float=0
    chain_blast: int=0
    burn: float=0
    plasma: float=0
    shrapnel: int=0
    leech: float=0
    execute: float=0
    knockback: float=0
    rebound: int=0
    drone: bool=False
    source: int=0
    age: float=0
    launch_angle: float=0
    target_uid: int=0
    homing_timer: float=0.

@dataclass
class Meteor:
    kind: int
    x: float
    y: float
    hp: float
    max_hp: float
    speed: float
    r: float
    uid: int
    age: float=0
    attack: float=1.5
    dash: float=0
    vx: float=0
    vy: float=0
    aim: tuple=(0,0)
    warning: float=0
    laser: float=0
    phase: int=1
    speed_factor: float=1
    trail_timer: float=0
    trail_x: float=0.
    trail_y: float=0.
    trail_started: bool=False
    hatch_count: int=0
    screen_time: float=0
    echo_boost: float=0
    echo_boost_active: bool=False
    treasure_lifetime: float=7.0
    satellites: list=field(default_factory=list)
    outline: tuple=()
    dash_left: int=0
    rush_stage: str='cooldown'
    rush_timer: float=0.
    spin: float=.3
    display_hp: float=0
    observed_hp: float=0
    damage_idle: float=0
    damage_batch: float=0
    drain: float=0
    boss_pattern: int=0
    burn: float=0
    burn_time: float=0
    burn_number: float=0
    hit_flash: float=0
    skill_damage_accum: float=0
    skill_damage_timer: float=0
    ally_shields: list=field(default_factory=list)
    support_timer: float=2.
    charge_announced: bool=False
    lens_sound_timer: float=0.
    shield_broke: bool=False
    special_timer: float=6.
    special_lock: float=0.
    mass: float=1.
    difficulty_scale: float=1.
    buff_stacks: int=0
    armor_damage_accum: float=0.
    armor_damage_timer: float=0.
    phase_flash: float=0.
    core_cycle: int=0
    overdrive_timer: float=0.
    mid_barrage_timer: float=0.
    summon_timer: float=5.
    contact_damage_override: float=0.
    hatchling: bool=False

class Game:
    def __init__(self,seed=None):
        self.rng=random.Random(seed)
        self.player=Player()
        self.enemies=[]
        self.bullets=[]
        self.hostile=[]
        self.trails=[]
        self.mine_zones=[]
        self.boss_hazards=[]
        self.boss_marks=[]
        self.boss_cores=[]
        self.boss_summons=[]
        self.boss_teleports=[]
        self.boss_arena_radius=730.
        self.boss_intro=0.
        self.boss_intro_kind=13
        self.boss_shake=0.
        self.waves=[]
        self.prism_waves=[]
        self.fields=[]
        self.flashes=[]
        self.treasure_next=35
        self.gems=[]
        self.chests=[]
        self.buff_pickups=[]
        self.active_buffs={}
        self.phase_charges=0
        self.gem_merges=[]
        self.gem_merge_timer=0.
        self.effects=[]
        self.events=[]
        self.owned={}
        self.discovered=set()
        self.elapsed=0
        self.score=0
        self.level=1
        self.xp=0
        self.next_xp=90
        self.combo=0
        self.combo_timer=0
        self.combo_break=0.;self.combo_break_value=0
        self.cards=[]
        self.chest_draw=False
        self.chest_tier=-1
        self.chest_selected=-1
        self.chest_reveal_timer=0.
        self.special_draw=False
        self.special_picks=0
        self.combo_guards=0
        self.card_rerolls=0
        self.wish_tokens=0
        self.pending_boss_volleys=[]
        self.shield_lock=0.
        self.player_burn_ticks=0
        self.player_burn_timer=0.
        self.over=False
        self.won=False
        self.dying=False
        self.death_timer=0.
        self.death_pos=(640.,340.)
        self.spawn_timer=0
        self.fire_timer=0
        self.special_timer=0
        self.freeze_timer=0
        self.drone_timer=0
        self.uid=0
        self.boss_spawned=False
        self.final_spawned=False
        self.mid_boss_defeated_at=None
        self.final_due=None
        self.mouse=(640,500)
        self.destination=None
        self.angle=math.pi/2
        self.target=None
        self.numbers=[]
        self.lucky=False
        self.draw_count=0
        self.luck_roulette=False
        self.card_probabilities={}
        self.card_base_probabilities={}
        # 급속 돌진체는 최종 보스 처치 30초 뒤부터 등장한다.
        self.rush_next=math.inf
        self.luck_multiplier=1.0
        self.enemy_grid=SpatialHash(128)
        self.max_enemy_radius=0.0
        self.numpy_active=False
        self.started_at=datetime.now().isoformat(timespec='seconds')
        self.ended_at='';self.total_damage=0.;self.kills=0;self.healed=0.
        self.max_combo=0;self.chests_opened=0;self.powers_collected=0;self.high_cards=0;self.rush_kills=0
        self.mid_boss_started_at=None;self.final_boss_started_at=None
        self.mid_boss_time=None;self.final_boss_time=None
        # 결과 화면 상세 통계용 카운터
        self.shots_fired=0;self.damage_taken=0.;self.shield_absorbed=0.;self.hits_taken=0;self.phase_blocks=0
        self.combo_breaks=0;self.xp_gained=0.;self.orbs_collected=0;self.kills_by_kind={}

    def heal(self,amount):
        before=self.player.hp
        self.player.hp=min(self.player.max_hp,self.player.hp+max(0,amount))
        self.healed+=self.player.hp-before
        return self.player.hp-before

    def buff_drop_chance(self):
        return min(.08,BUFF_DROP_BASE+self.player.stats['buff_drop']+(.03 if self.active_buffs.get('luck',0)>0 else 0))

    def drop_buff(self,e,forced=None):
        if len(self.buff_pickups)>=8:return
        kind=forced or self.rng.choice(tuple(BUFF_DATA))
        self.buff_pickups.append([e.x,e.y,kind,0.,self.rng.uniform(0,math.tau)])

    def collect_buff(self,kind):
        name,duration,color=BUFF_DATA[kind]
        self.powers_collected+=1
        p=self.player
        if kind=='explosion':
            for enemy in self.enemies:
                if enemy.hp>0:self.skill_damage(enemy,max(45,self.damage()*5))
            self.flash('burst',p.x,p.y,520,0,color,.75);self.events.append('explosion')
        elif kind=='repair':
            restored=self.heal(max(20,p.max_hp*.25))
            if restored>0:self.numbers.append((p.x,p.y+28,f'+{int(round(restored))}',1.0,'heal'))
            self.flash('burst',p.x,p.y,55,0,color,.55)
        elif kind=='phase':
            self.phase_charges=min(3,self.phase_charges+1)
            self.flash('burst',p.x,p.y,62,0,color,.6);self.events.append('shield_cast')
        elif kind=='absorb':
            for gem in self.gems:
                if len(gem)==3:gem.extend([0.,0.,0.])
                gem[5]=max(gem[5],1.2)
            for merge in self.gem_merges:
                merge['age']=max(merge['age'],1.05)
            self.flash('burst',p.x,p.y,330,0,color,.7);self.events.append('gravity_pull')
        else:
            self.active_buffs[kind]=max(duration,self.active_buffs.get(kind,0.)+duration*.35)
            self.flash('burst',p.x,p.y,48,0,color,.5);self.events.append('ability')

    def spawn(self,kind=None,x=None,y=None):
        if kind is None:
            prism_count=sum(e.kind==17 and e.hp>0 for e in self.enemies)
            available=[i for i,v in enumerate(METEORS) if i not in (13,14,24,26) and v[5]<=self.elapsed and not (i==17 and prism_count>=2)]
            opening_shooters=(6,7)
            all_shooters=(6,7,8,9,22)
            shooter_kinds=opening_shooters if self.elapsed<60 else all_shooters
            shooters=[i for i in available if i in shooter_kinds]
            others=[i for i in available if i not in all_shooters]
            chance=.12 if self.elapsed<60 else (.22 if self.elapsed<180 else .30)
            capped=self.elapsed<60 and sum(e.kind in opening_shooters and e.hp>0 for e in self.enemies)>=2
            if shooters and not capped and self.rng.random()<chance:
                kind=self.rng.choices(shooters,weights=[3 if i==6 else (.6 if i==8 else (1.5 if i in (9,22) else 1)) for i in shooters])[0]
            else:
                early=self.elapsed<60
                weights=[(.30 if i==2 else ((.17 if early else .34) if i==4 else ((.06 if early else .12) if i==5 else (.08 if i==10 else (.5 if i==21 else 1.0)))))*(.5 if i in (12,17,25) else 1) for i in others]
                kind=self.rng.choices(others,weights=weights)[0]
        if kind==17 and sum(e.kind==17 and e.hp>0 for e in self.enemies)>=2:return None
        _,hp,speed,r,_,_=METEORS[kind]
        scale=_spiked_scale(self.elapsed,SECTOR_HP_GROWTH)
        if self.elapsed<60:scale*=.8
        self.uid+=1
        if x is None and y is None:
            side=self.rng.randrange(4)
            x,y=[(-45,self.rng.uniform(40,620)),(WIDTH+45,self.rng.uniform(40,620)),(self.rng.uniform(30,1250),-45),(self.rng.uniform(30,1250),HEIGHT+45)][side]
        is_boss=kind in (13,14)
        variation=1.0 if is_boss else self.rng.uniform(1-METEOR_VARIATION,1+METEOR_VARIATION)
        size=1.0 if is_boss else self.rng.uniform(1-METEOR_VARIATION,1+METEOR_VARIATION)
        # Larger variants are visibly tougher: size and base health use the same ±20% roll.
        # Bosses skip the random roll entirely (fixed size/HP) and get a flat 1.5x HP buff.
        scaled_hp=hp*size*scale*DIFFICULTY_HP*(1.5 if is_boss else 1)
        if kind==15:scaled_hp*=1.25
        spawn_speed=speed*1.65*_speed_scale(self.elapsed)*METEOR_SPEED_MULTIPLIER*variation
        speed_factor=METEOR_SPEED_MULTIPLIER*variation
        if kind==11:
            spawn_speed=45.0
            speed_factor=1.0
        first_attack=.8 if kind in (4,5) else self.rng.uniform(.8,1.6)
        self.enemies.append(Meteor(kind,x if x is not None else self.rng.uniform(60,WIDTH-60),y if y is not None else HEIGHT+60,scaled_hp,scaled_hp,spawn_speed,r*size,self.uid,attack=first_attack,speed_factor=speed_factor))
        e=self.enemies[-1]
        e.mass=METEOR_MASS[kind];e.difficulty_scale=scale
        if kind in (13,14):
            self.boss_intro=2.2;self.boss_intro_kind=kind;self.boss_shake=.6
            self.player.invincible=max(self.player.invincible,2.5)
        e.display_hp=e.observed_hp=e.hp
        shape_rng=random.Random(e.uid*7919+kind*101)
        count=shape_rng.randint(9,14)
        e.outline=tuple((i*math.tau/count+shape_rng.uniform(-.10,.10),shape_rng.uniform(.72,1)) for i in range(count))
        e.spin=shape_rng.uniform(-.55,.55)
        if kind==23: e.satellites=[55*scale]*3
        if kind==26:
            import rush
            e.hp=e.max_hp=1100*size*scale*DIFFICULTY_HP;e.display_hp=e.observed_hp=e.hp
            rush.prepare(self,e)
        if kind==21: e.attack=5.625
        if kind==11:
            e.echo_boost=0.0
            e.echo_boost_active=False
        if kind==24:
            e.treasure_lifetime=self.rng.uniform(7.0,9.0)
            e.vx,e.vy=direction(e.x,e.y,WIDTH-e.x,HEIGHT-e.y,e.speed)
        return e

    @staticmethod
    def drift(e,vx,vy,dt,response=1.5):
        # Exponential response with exact displacement, independent of frame rate.
        decay=math.exp(-response*dt)
        e.x+=vx*dt+(e.vx-vx)*(1-decay)/response
        e.y+=vy*dt+(e.vy-vy)*(1-decay)/response
        e.vx=vx+(e.vx-vx)*decay
        e.vy=vy+(e.vy-vy)*decay

    @staticmethod
    def dash_duration(e): return (.336*.7 if e.kind==5 else .72)*.625  # 연쇄 돌진 거리 -30%

    @staticmethod
    def dash_speed(e): return 780*2.5 if e.kind==26 else 1560

    @staticmethod
    def dash_length(e): return math.hypot(WIDTH,HEIGHT)*2 if e.kind==26 else Game.dash_speed(e)*e.speed_factor*Game.dash_duration(e)

    def flash(self,kind,x,y,tx,ty,color,life=.25):
        if len(self.flashes)<160: self.flashes.append((kind,x,y,tx,ty,color,life))

    @staticmethod
    def satellite_position(e,index):
        count=max(1,len(e.satellites))
        a=e.age*1.8+index*math.tau/count
        return e.x+math.cos(a)*(e.r+18), e.y+math.sin(a)*(e.r+18), e.r*.28

    def drone_position(self,index,count):
        angle=self.elapsed*.72+index*math.tau/max(1,count)
        radius=54+4*math.sin(self.elapsed*1.1+index)
        return self.player.x+math.cos(angle)*radius,self.player.y+math.sin(angle)*radius

    @staticmethod
    def xp_requirement(level): return int(2*(36+level*9+max(0,level-8)**1.6*3))

    @staticmethod
    def gem_tier(value): return max(i for i,v in enumerate(XP_THRESHOLDS) if value>=v)

    def drop_gem(self,e):
        base=48 if e.kind==24 else (12 if e.kind==21 and e.hatch_count==0 else (180 if e.kind in (13,14) else 6))
        value=int(base*(1+self.elapsed/180)**1.25)
        a=self.rng.uniform(0,math.tau);speed=self.rng.uniform(70,150)
        self.gems.append([e.x,e.y,value,math.cos(a)*speed+e.vx*.12,math.sin(a)*speed+e.vy*.12,0.])

    def chest_tier_roll(self,source):
        if source in ('mid_boss','final_boss'):return 7
        if self.rng.random()<SPECIAL_CHEST_CHANCE:return 7
        sector=min(3,int(self.elapsed//90))
        treasure=((62,25,9,3,.8,.18,.02),(48,29,15,6,1.6,.35,.05),(36,30,20,9,3.5,1.2,.3),(25,27,24,14,6.5,2.8,.7))[sector]
        boss=(30,34,23,10,2.7,.28,.02) if source=='mid_boss' else (18,30,28,17,6,.9,.1)
        weights=list(boss if source!='treasure' else treasure)
        bonus=max(0,self.player.stats['chest_luck'])*100
        weights=[weight+(bonus if tier>=2 else 0) for tier,weight in enumerate(weights)]
        return self.rng.choices(range(7),weights=weights)[0]

    def chest_tier_probabilities(self,source='treasure',luck_override=None):
        if source in ('mid_boss','final_boss'):return {7:1.}
        sector=min(3,int(self.elapsed//90))
        treasure=((62,25,9,3,.8,.18,.02),(48,29,15,6,1.6,.35,.05),(36,30,20,9,3.5,1.2,.3),(25,27,24,14,6.5,2.8,.7))[sector]
        boss=(30,34,23,10,2.7,.28,.02) if source=='mid_boss' else (18,30,28,17,6,.9,.1)
        luck=max(0,self.player.stats['chest_luck'] if luck_override is None else luck_override)
        weights=[v+(luck*100 if t>=2 else 0) for t,v in enumerate(treasure if source=='treasure' else boss)]
        total=sum(weights)
        return {**{tier:value/total*(1-SPECIAL_CHEST_CHANCE) for tier,value in enumerate(weights)},7:SPECIAL_CHEST_CHANCE}

    def drop_chest(self,e,source):
        self.chests.append([e.x,e.y,self.chest_tier_roll(source),0.])

    def open_chest(self,tier):
        if tier==7:
            self.cards=special_choices(self.owned,self.rng)
            if not self.cards:return False
            self.chest_draw=True;self.special_draw=True;self.special_picks=0
            self.chest_tier=7;self.chest_selected=-1;self.chest_reveal_timer=2.
            self.chests_opened+=1
            self.luck_roulette=False;self.card_probabilities={};self.card_base_probabilities={}
            self.events.append('divine');return True
        pool=[u for u in available_cards(self.owned,self.level) if u.tier==tier]
        if not pool:return False
        self.cards=self.rng.sample(pool,min(3,len(pool)))
        self.chests_opened+=1
        self.chest_draw=True;self.special_draw=False;self.chest_tier=tier;self.chest_selected=-1;self.chest_reveal_timer=0.
        self.luck_roulette=False;self.card_probabilities={};self.card_base_probabilities={}
        self.events.append('divine' if tier>=5 else 'upgrade')
        return True

    def choose_chest_card(self,index):
        if not self.chest_draw or not 0<=index<len(self.cards):return
        if self.special_draw:
            self.apply_special(self.cards[index]);return
        if self.chest_selected>=0:return
        self.chest_selected=index;self.chest_reveal_timer=0.

    def apply_special(self,u):
        stage=self.owned.get(u.id,0)
        if stage>=u.cap:return
        self.owned[u.id]=stage+1;self.player.stats[u.effect]+=u.value
        self.high_cards+=1
        if u.effect=='special_score':self.score=int(round(self.score*1.5))
        elif u.effect=='special_combo':self.combo_guards+=1
        elif u.effect=='special_reroll':self.card_rerolls+=1
        elif u.effect=='special_wish':self.wish_tokens+=1
        self.special_picks+=1;self.events.append('divine')
        if self.special_picks>=3:
            self.cards=[];self.chest_draw=False;self.special_draw=False;self.chest_selected=-1;return
        replacements=special_choices(self.owned,self.rng)
        for i,card in enumerate(self.cards):
            if self.owned.get(card.id,0)>=card.cap and replacements:
                self.cards[i]=next((v for v in replacements if v not in self.cards),replacements[0])

    def reroll_card(self,index):
        if self.card_rerolls<=0 or self.special_draw or not 0<=index<len(self.cards):return False
        old=self.cards[index]
        pool=[u for u in available_cards(self.owned,self.level) if u not in self.cards]
        if self.chest_draw:pool=[u for u in pool if u.tier==old.tier]
        if not pool:return False
        self.cards[index]=self.rng.choice(pool);self.card_rerolls-=1
        self.events.append('upgrade');return True

    def confirm_chest_card(self):
        if not self.chest_draw or self.chest_selected<0 or self.chest_reveal_timer<1.55:return False
        selected=self.cards[self.chest_selected]
        self.apply(selected)
        return True

    @staticmethod
    def update_health_trail(e,dt):
        hp=max(0,e.hp)
        if hp<e.observed_hp: e.damage_idle=0
        else: e.damage_idle+=dt
        if e.display_hp>hp:
            e.damage_batch+=dt
            if e.damage_idle>=.45 or e.damage_batch>=2.5: e.drain=max(e.drain,.35)
        if e.drain>0:
            e.display_hp=max(hp,e.display_hp-e.max_hp*dt*3)
            e.drain=max(0,e.drain-dt)
            if e.display_hp<=hp+.01: e.display_hp=hp;e.damage_batch=0
        e.display_hp=max(hp,e.display_hp)
        e.observed_hp=hp

    def apply(self,u):
        p=self.player
        self.owned[u.id]=self.owned.get(u.id,0)+1
        if u.tier>=4:self.high_cards+=1
        s=p.stats
        s[u.effect]+=u.value
        if u.effect=='hp': p.max_hp+=u.value; p.hp=min(p.max_hp,p.hp+u.value)
        if u.effect=='shield' and self.shield_lock<=0:p.shield=s['shield']
        if u.effect=='heart':
            p.max_hp+=100; p.hp=min(p.max_hp,p.hp+100); s['damage']+=.8; s['regen']+=2
        if u.effect=='nebula': s['shots']+=4; s['rate']+=1.2; s['speed']+=.3
        if u.effect=='creation': s['xp']+=.5
        if u.effect=='ruler':
            s['damage']+=1.5;s['drone']+=3;s['shield']+=100
            if self.shield_lock<=0:p.shield=s['shield']
            s['revive']+=1
        if u.effect=='aegis':
            s['shield']+=80
            if self.shield_lock<=0:p.shield=s['shield']
            s['regen']+=1.5;p.invincible=max(p.invincible,1.4)
        if u.effect=='cataclysm':
            s['damage']+=1.2; p.max_hp+=120; p.hp=min(p.max_hp,p.hp+120); self.meteor_strike(10)
        if u.effect=='judgment':
            for e in self.enemies:
                if e.hp>0:self.skill_damage(e,3000)
        self.events.append('divine' if u.tier==6 else 'upgrade')
        self.cards=[]
        self.chest_draw=False;self.chest_selected=-1
        self.luck_multiplier=1+int(self.elapsed//60)*.2+s['luck']
        self.luck_roulette=False

    def damage(self):
        p=self.player
        return 10*(1+p.stats['damage'])*(1.8 if p.stats['rage'] and p.hp<p.max_hp*.4 else 1)*(1.5 if self.active_buffs.get('overcharge',0)>0 else 1)

    def damage_number(self,e,amount,flag='skill'):
        """Show one compact floating number for player-skill damage."""
        if amount<=0:return
        self.numbers.append((e.x+self.rng.uniform(-8,8),e.y+e.r+8,max(1,int(round(amount))),.7,flag))

    def skill_damage(self,e,amount,continuous=False):
        """Apply skill damage and ensure it always has a readable damage indicator.

        Continuous effects are accumulated briefly so storm/orbit do not create 60 numbers/sec.
        """
        if amount<=0 or e.hp<=0:return
        # Burning targets take a modest amount of extra damage from every player source.
        amount*=1.08 if e.burn_time>0 else 1
        amount=encounters.damage_enemy(e,amount,self)
        self.total_damage+=max(0,amount)
        if continuous:
            e.skill_damage_accum+=amount
            if e.skill_damage_timer<=0:
                self.damage_number(e,e.skill_damage_accum)
                e.skill_damage_accum=0
                e.skill_damage_timer=.28
        else:
            self.damage_number(e,amount)

    def cooldown_remaining(self,effect):
        """Return (remaining, period) for automatic cooldown skills used by the HUD."""
        if effect=='freeze':
            rank=min(3,int(self.player.stats['freeze']))
            period=max(1,4-rank)
            return max(0,self.freeze_timer),period
        period=SPECIAL_PERIODS.get(effect)
        if not period:return 0,0
        return max(0,period-(self.special_timer%period)),period

    def meteor_strike(self,count=6):
        """Drop a compact visible barrage across currently visible enemies."""
        targets=[e for e in self.enemies if e.hp>0 and 0<e.x<WIDTH and 0<e.y<HEIGHT]
        for e in self.rng.sample(targets,min(count,len(targets))):
            self.skill_damage(e,self.damage()*15)
            self.flash('debris',e.x,e.y,52,0,4,.55)
            self.effects.append((e.x,e.y,70,4,.45))

    def enemy_damage(self,kind,ranged=False):
        base=(RANGED_DAMAGE if ranged else CONTACT_DAMAGE)[kind]
        return base*_spiked_scale(self.elapsed,SECTOR_DAMAGE_GROWTH)

    def boss_timer_text(self):
        if not self.boss_spawned:return f'중간 보스 {max(0,180-int(self.elapsed))//60:02}:{max(0,180-int(self.elapsed))%60:02}'
        if self.final_due is None:return '중간 보스 전투 중'
        if not self.final_spawned:
            left=max(0,int(math.ceil(self.final_due-self.elapsed)));return f'최종 보스 {left//60:02}:{left%60:02}'
        if any(e.kind==14 and e.hp>0 for e in self.enemies):return '최종 보스 전투 중'
        if math.isfinite(self.rush_next):
            left=max(0,int(math.ceil(self.rush_next-self.elapsed)))
            return f'급속 돌진체 {left//60:02}:{left%60:02}' if left else '급속 돌진체 출현 중'
        return ''

    def treasure_timer_text(self):
        live=[e for e in self.enemies if e.kind==24 and e.hp>0]
        if live:
            left=max(0,int(math.ceil(min(e.treasure_lifetime-e.age for e in live))))
            return f'보물 운석 소멸 {left//60:02}:{left%60:02}'
        left=max(0,int(math.ceil(self.treasure_next-self.elapsed)))
        return f'보물 운석 {left//60:02}:{left%60:02}'

    def start_death(self):
        if self.dying or self.over: return
        p=self.player; p.hp=0
        self.dying=True; self.death_timer=DEATH_DURATION; self.death_pos=(p.x,p.y)
        self.combo=0
        for scale,color,life in ((1.0,5,.75),(1.6,4,.95),(2.3,0,1.15)):
            self.effects.append((p.x,p.y,42*scale,color,life))
        self.flash('debris',p.x,p.y,85,0,5,.85)
        self.events.append('kill')

    def hurt(self,amount):
        p=self.player
        if p.invincible>0 or self.over or self.dying: return
        if self.phase_charges>0:
            self.phase_charges-=1;p.invincible=.25;self.phase_blocks+=1
            self.numbers.append((p.x,p.y+24,'BLOCK',.8,'phase'))
            self.flash('burst',p.x,p.y,65,0,BUFF_DATA['phase'][2],.55);self.events.append('shield_break')
            return
        if p.shield>0 and self.shield_lock<=0:
            self.shield_absorbed+=min(p.shield,max(0,amount));self.hits_taken+=1
            p.shield=max(0,p.shield-amount);p.invincible=.28
            self.numbers.append((p.x,p.y+24,f'-{int(round(amount))}',.7,'shield'))
            if p.shield<=0:
                self.shield_lock=10.;self.events.append('player_shield_break')
                self.flash('player_shield_break',p.x,p.y,72,0,(235,246,255),.85)
            else:
                self.events.append('shield_hit');self.flash('shield_hit',p.x,p.y,38,0,(235,246,255),.35)
            return
        p.hp-=amount;p.invincible=1.0;self.damage_taken+=max(0,amount);self.hits_taken+=1
        if self.combo and self.combo_guards>0:
            self.combo_guards-=1
            self.numbers.append((p.x,p.y+42,'COMBO SAFE',.8,'phase'))
            self.events.append('shield_break')
        elif self.combo:
            self.combo_breaks+=1
            self.combo_break=.85;self.combo_break_value=self.combo;self.events.append('combo_break')
            self.combo=0
        self.numbers.append((p.x,p.y+22,-int(amount),.7,'hit'))
        self.events.append('hit')
        if p.hp<=0:
            if p.stats['revive']>0:
                p.stats['revive']-=1; p.hp=p.max_hp; p.invincible=3
                self.events.append('upgrade')
            else: self.start_death()

    def finish(self,won):
        if self.over: return
        self.over=True; self.won=won
        self.score+=int(self.elapsed)*10+(3000 if won else 0)
        self.ended_at=datetime.now().isoformat(timespec='seconds')

    def shot(self,x,y,angle,damage,drone=False):
        if len(self.bullets)>=180:return
        self.shots_fired+=1
        speed=265*1.15*(1+self.player.stats['velocity'])
        s=self.player.stats
        damage*=1+.35*s['plasma']
        target_uid=self.target.uid if s['homing'] and self.target and self.target.hp>0 else 0
        temporary_pierce=3 if self.active_buffs.get('pierce',0)>0 else 0
        self.bullets.append(Bullet(x,y,math.cos(angle)*speed,math.sin(angle)*speed,damage,r=4+s['plasma'],pierce=int(s['pierce'])+temporary_pierce,explosive=s['missile'],slow_field=s['freeze'],chain_blast=int(s['cascade']),burn=s['incendiary'],plasma=s['plasma'],shrapnel=int(s['shrapnel']),leech=s['leech'],execute=s['execute'],knockback=s['knockback'],rebound=int(s['rebound']),drone=drone,launch_angle=angle,target_uid=target_uid))

    def enemy_shot(self,e,angle,origin=None):
        if len(self.hostile)<240:
            base={6:SINGLE_BULLET_SPEED,7:BURST_BULLET_SPEED,8:SHOTGUN_BULLET_SPEED,17:SHOTGUN_BULLET_SPEED,22:SNIPER_BULLET_SPEED}.get(e.kind,SINGLE_BULLET_SPEED)
            speed=base*(1+min(1,self.elapsed/600))*ENEMY_BULLET_SPEED
            radius=3 if e.kind==22 else 5
            x,y=origin if origin else (e.x,e.y)
            self.hostile.append(Bullet(x,y,math.cos(angle)*speed,math.sin(angle)*speed,self.enemy_damage(e.kind,True),r=radius,source=e.kind))
            self.events.append('sniper' if e.kind==22 else 'enemy_shoot')

    def update(self,dt,mx=0,my=0,firing=True):
        selected_reveal=self.chest_draw and self.chest_selected>=0
        if self.over or (self.cards and not selected_reveal):return
        self.boss_shake=max(0,self.boss_shake-dt)
        if self.boss_intro>0:
            self.boss_intro=max(0,self.boss_intro-dt)
            return
        if self.dying:
            self.death_timer=max(0,self.death_timer-dt)
            remaining=min(dt,.25)
            while remaining>1e-8 and self.dying:
                step=min(remaining,1/60)
                self.tick(step*0.28,0,0,False,dying=True)
                remaining-=step
            if self.death_timer<=0:
                self.dying=False; self.finish(False)
            return
        if self.over or (self.cards and not selected_reveal): return
        remaining=min(dt,.25)
        while remaining>1e-8 and not self.over and (not self.cards or selected_reveal):
            if self.boss_intro>0:break
            step=min(remaining,1/60)
            self.tick(step,mx,my,firing)
            remaining-=step

    def update_gem_merges(self,dt):
        # Reserve each cluster until every orb arrives; XP is never discarded.
        for merge in self.gem_merges[:]:
            merge['age']+=dt
            progress=min(1.,(merge['age']/1.4)**2.6)
            for orb in merge['orbs']:
                orb[0]=orb[2]+(merge['x']-orb[2])*progress
                orb[1]=orb[3]+(merge['y']-orb[3])*progress
            if progress>=1:
                self.gems.append([merge['x'],merge['y'],merge['value'],0.,0.,0.])
                self.gem_merges.remove(merge)
        self.gem_merge_timer-=dt
        if self.gem_merge_timer>0:return
        self.gem_merge_timer=1.
        cells=defaultdict(list)
        for gem in self.gems:
            if (len(gem)<6 or gem[5]<=0) and math.hypot(gem[0]-self.player.x,gem[1]-self.player.y)>140*(1+self.player.stats['magnet']):
                cells[(int(gem[0]//130),int(gem[1]//130))].append(gem)
        reserved=set()
        for group in cells.values():
            if len(group)<6 or len(self.gem_merges)>=4:continue
            x=sum(g[0] for g in group)/len(group);y=sum(g[1] for g in group)/len(group)
            self.gem_merges.append(dict(x=x,y=y,age=0.,value=sum(g[2] for g in group),orbs=[[g[0],g[1],g[0],g[1],g[2]] for g in group]))
            reserved.update(id(g) for g in group)
        if reserved:self.gems=[g for g in self.gems if id(g) not in reserved]

    def tick(self,dt,mx,my,firing,dying=False):
        if self.chest_draw and self.chest_selected>=0:
            self.chest_reveal_timer=min(3.,self.chest_reveal_timer+dt)
            return
        encounters.support(self,dt)
        encounters.update_hazards(self,dt)
        for volley in self.pending_boss_volleys[:]:
            volley[0]-=dt
            if volley[0]<=0:
                owner=next((e for e in self.enemies if e.uid==volley[1] and e.hp>0),None)
                if owner:
                    for angle in volley[2]:
                        # 속사 탄막은 포구가 살짝 흔들리며 서로 다른 지점에서 퍼진다.
                        a=self.rng.uniform(0,math.tau);r=self.rng.uniform(0,owner.r*.34)
                        origin=(owner.x+math.cos(a)*r,owner.y+math.sin(a)*r)
                        self.enemy_shot(owner,angle+self.rng.uniform(-.025,.025),origin)
                    self.flash('burst',owner.x,owner.y,owner.r+24,0,meteor_color(owner.kind),.3)
                self.pending_boss_volleys.remove(volley)
        if not dying: self.elapsed+=dt
        p=self.player; s=p.stats
        if not dying:
            for kind in tuple(self.active_buffs):
                self.active_buffs[kind]-=dt
                if self.active_buffs[kind]<=0:del self.active_buffs[kind]
        if mx or my: self.destination=None
        elif self.destination:
            dx,dy=self.destination[0]-p.x,self.destination[1]-p.y
            if math.hypot(dx,dy)<6: self.destination=None
            else: mx,my=direction(p.x,p.y,*self.destination,1)
        eligible=[e for e in self.enemies if e.hp>0 and 0<e.x<WIDTH and 0<e.y<HEIGHT-78]
        eligible.extend(core for core in self.boss_cores if core.hp>0)
        self.target=min(eligible,key=lambda e:math.hypot(e.x-self.mouse[0],e.y-self.mouse[1]),default=None)
        if self.target: self.angle=math.atan2(self.target.y-p.y,self.target.x-p.x)
        else: self.angle=math.atan2(self.mouse[1]-p.y,self.mouse[0]-p.x)
        self.numbers=[(x,y+28*dt,v,life-dt,*rest) for x,y,v,life,*rest in self.numbers if life>dt][-100:]
        if not dying:
            length=max(1,math.hypot(mx,my))
            speed=210*min(2.2,1+s['speed'])*(1.4 if self.active_buffs.get('rapid',0)>0 else 1)
            target_vx,target_vy=mx/length*speed,my/length*speed
            self.drift(p,target_vx,target_vy,dt,response=4.5)
            p.x=max(18,min(WIDTH-18,p.x))
            p.y=max(24,min(HEIGHT-95,p.y))
            if self.boss_arena_radius<700:
                dx,dy=p.x-WIDTH/2,p.y-HEIGHT/2
                dist=math.hypot(dx,dy)
                limit=self.boss_arena_radius-p.r
                if dist>limit:
                    p.x=WIDTH/2+dx/dist*limit;p.y=HEIGHT/2+dy/dist*limit
            p.invincible=max(0,p.invincible-dt)
            self.shield_lock=max(0,self.shield_lock-dt)
            if self.player_burn_ticks:
                self.player_burn_timer-=dt
                if self.player_burn_timer<=0:
                    self.player_burn_timer+=1.;self.player_burn_ticks-=1
                    self.hurt(1);self.flash('burn',p.x,p.y,p.r*2,0,(255,91,28),.35)
            self.heal(s['regen']*dt)
            if self.shield_lock<=0:p.shield=min(s['shield'],p.shield+dt*(.5+s['shield_regen']))
        self.combo,self.combo_timer=tick_combo(self.combo,self.combo_timer,dt)
        self.combo_break=max(0,self.combo_break-dt)
        self.flashes=[(*f[:-1],f[-1]-dt) for f in self.flashes if f[-1]>dt]
        self.effects=[(x,y,r,c,life-dt) for x,y,r,c,life in self.effects if life>dt]
        self.fields=[(x,y,r,power,life-dt) for x,y,r,power,life in self.fields if life>dt]
        self.fire_timer-=dt
        if not dying and firing and self.fire_timer<=0 and self.target:
            self.fire_timer=1/(2*min(4,1+s['rate']))
            n=min(7,1+int(s['shots'])+(2 if self.active_buffs.get('triple',0)>0 else 0))
            for i in range(n):
                damage=self.damage()*(2 if self.rng.random()<min(.8,.05+s['crit']) else 1)
                self.shot(p.x+math.cos(self.angle)*20,p.y+math.sin(self.angle)*20,self.angle+(i-(n-1)/2)*.12,damage)
            self.events.append('shoot')
        self.spawn_timer-=dt
        boss_active=any(e.kind in (13,14) and e.hp>0 for e in self.enemies)
        final_boss_active=any(e.kind==14 and e.hp>0 for e in self.enemies)
        if not boss_active and self.elapsed>=self.rush_next and len(self.enemies)<MAX_ENEMIES:
            import rush
            self.spawn(26);self.rush_next=self.elapsed+rush.spawn_interval(self.elapsed)
        if self.spawn_timer<=0:
            self.spawn_timer=max(.13,.62-self.elapsed*.001)
            if boss_active:self.spawn_timer=.5
            else:
                if len(self.enemies)<MAX_ENEMIES: self.spawn()
        if self.elapsed>=180 and not self.boss_spawned and len(self.enemies)<MAX_ENEMIES:
            for old in self.enemies:
                self.flash('debris',old.x,old.y,old.r*1.2,0,meteor_color(old.kind),.4)
            self.enemies.clear();self.hostile.clear()
            self.spawn(13,WIDTH/2,HEIGHT+60); self.boss_spawned=True;self.mid_boss_started_at=self.elapsed; self.events.append('boss')
        if self.final_due is not None and self.elapsed>=self.final_due and not self.final_spawned:
            # Final boss entrance starts a clean one-on-one duel.
            for old in self.enemies[:]:
                self.flash('debris',old.x,old.y,old.r*1.5,0,meteor_color(old.kind),.5)
            self.enemies.clear();self.hostile.clear();self.pending_boss_volleys.clear();self.boss_hazards.clear();self.boss_marks.clear();self.boss_cores.clear();self.boss_teleports.clear();self.boss_summons.clear()
            self.spawn(14,WIDTH/2,HEIGHT+60); self.final_spawned=True;self.final_boss_started_at=self.elapsed; self.events.append('boss')
        if not self.final_spawned and not boss_active and self.elapsed>=self.treasure_next:
            if len(self.enemies)<MAX_ENEMIES: self.spawn(24)
            self.treasure_next=self.elapsed+self.rng.uniform(35,50)
        slow=max(.3,1-s['slow'])
        self.trails=[(x,y,r,life-dt*slow,owner) for x,y,r,life,owner in self.trails if life>dt*slow]
        for x,y,r,life,owner in self.trails:
            current_r=r*math.sqrt(max(0,life/4.095))
            if math.hypot(p.x-x,p.y-y)<p.r+current_r:
                self.hurt(self.enemy_damage(20,True))
                if not self.player_burn_ticks:
                    self.player_burn_ticks=5;self.player_burn_timer=1.
                    self.flash('burn',p.x,p.y,p.r*2.4,0,(255,91,28),.55)
        for wave in self.waves:
            old_radius=wave[2]
            wave[2]=min(wave[3],wave[2]+160*dt*slow)
            d=math.hypot(p.x-wave[0],p.y-wave[1])
            if not wave[4] and old_radius-p.r-6<=d<=wave[2]+p.r+6:
                self.hurt(self.enemy_damage(25,True)); wave[4]=True
        self.waves=[w for w in self.waves if w[2]<w[3]]
        desired_enemy_scale=_spiked_scale(self.elapsed,SECTOR_HP_GROWTH)
        for e in self.enemies[:]:
            # Enemies already alive keep scaling after five minutes instead of only
            # newly spawned enemies receiving the late-game 1% per-second growth.
            desired_scale=desired_enemy_scale
            if desired_scale>e.difficulty_scale:
                ratio=desired_scale/e.difficulty_scale
                e.max_hp*=ratio;e.hp*=ratio;e.display_hp*=ratio;e.difficulty_scale=desired_scale
            field_slow=min((power for x,y,r,power,life in self.fields if math.hypot(e.x-x,e.y-y)<r),default=0)
            e.frozen_intensity=field_slow
            local_slow=slow*(1-field_slow)
            e.age+=dt*local_slow; e.attack-=dt*local_slow
            if e.kind==17:e.prism_age=getattr(e,'prism_age',0.)+dt
            e.hit_flash=max(0,e.hit_flash-dt)
            e.phase_flash=max(0,e.phase_flash-dt)
            old_armor_timer=e.armor_damage_timer;e.armor_damage_timer=max(0,e.armor_damage_timer-dt)
            if old_armor_timer>0 and e.armor_damage_timer==0 and e.armor_damage_accum>0:
                self.numbers.append((e.x,e.y+e.r+18,max(1,int(round(e.armor_damage_accum))),.65,'armor'))
                e.armor_damage_accum=0.
            e.special_lock=max(0,e.special_lock-dt)
            e.skill_damage_timer=max(0,e.skill_damage_timer-dt)
            if e.skill_damage_timer<=0 and e.skill_damage_accum>0:
                self.damage_number(e,e.skill_damage_accum);e.skill_damage_accum=0;e.skill_damage_timer=.28
            if e.burn_time>0:
                burn_damage=e.burn*dt;encounters.damage_enemy(e,burn_damage,self);e.burn_time-=dt;e.burn_number-=dt
                if e.burn_number<=0:
                    self.numbers.append((e.x+self.rng.uniform(-7,7),e.y+e.r+12,max(1,int(e.burn*.35)),.55,'burn'))
                    e.burn_number=.35
            in_bounds=0<e.x<WIDTH and 78<e.y<HEIGHT
            e.screen_time=e.screen_time+dt*local_slow if in_bounds else 0
            combat_ready=in_bounds and e.screen_time>=(.15 if e.kind in (4,5) else 3)
            if e.kind==13 and e.phase==1 and e.hp<=e.max_hp*.5:
                e.phase=2;e.speed*=1.18;e.attack=.45;e.phase_flash=1.5;e.mid_barrage_timer=.3;e.summon_timer=2.
                self.hostile.clear();self.boss_shake=max(self.boss_shake,.75);self.events.append('boss')
                self.effects.extend(((e.x,e.y,170,4,.65),(e.x,e.y,250,3,.85)))
            elif e.kind==14 and e.phase==1 and e.hp<=e.max_hp*.67:
                e.phase=2; e.speed*=1.28; e.attack=.65;e.phase_flash=1.7
                self.hostile.clear(); self.events.append('boss')
                self.effects.append((e.x,e.y,180,5,.5))
                encounters.install_rotating_lasers(self,e,1)
            elif e.kind==14 and e.phase==2 and e.hp<=e.max_hp*.34:
                e.phase=3;e.speed*=1.18;e.attack=.30;e.phase_flash=2.
                self.hostile.clear();self.boss_shake=max(self.boss_shake,.8);self.events.append('boss')
                self.effects.extend(((e.x,e.y,220,5,.7),(e.x,e.y,320,4,.9)))
                encounters.install_rotating_lasers(self,e,2)
                self.boss_arena_radius=700.
            if e.hp<=0: continue
            if e.kind==24:
                e.x+=e.vx*dt*local_slow; e.y+=e.vy*dt*local_slow
                if e.age>e.treasure_lifetime or (e.age>1.5 and not -70<e.y<HEIGHT+70):
                    color=meteor_color(e.kind)
                    self.flash('debris',e.x,e.y,e.r*1.7,0,color,.55)
                    self.effects.append((e.x,e.y,e.r*2.4,color,.48))
                    self.enemies.remove(e); continue
            elif e.kind in (13,14) and e.dash>0:
                step=min(dt*local_slow,e.dash);e.x+=e.vx*step;e.y+=e.vy*step;e.dash=max(0,e.dash-step)
                if e.dash<=1e-8:e.vx*=.12;e.vy*=.12;e.attack=1.8 if e.kind==14 and e.phase==2 else 2.5
            elif e.kind==26:
                import rush
                rush.update(self,e,dt)
            elif e.kind in (4,5):
                if e.dash>0:
                    step=min(dt*local_slow,e.dash)
                    e.x+=e.vx*step; e.y+=e.vy*step; e.dash=max(0,e.dash-step)
                    if e.dash<=1e-8:
                        e.dash=0; e.vx*=.12; e.vy*=.12
                        if e.kind==5:
                            e.dash_left=1;e.attack=.45
                        else:e.attack=.30 if e.dash_left>0 else 2.6
                else:
                    lead=.45 if e.kind==5 else (.30 if e.dash_left>0 else .85)
                    if e.warning>0:
                        e.warning=max(0,e.warning-dt*local_slow)
                        self.drift(e,0,0,dt*local_slow,6)
                        if e.warning==0:
                            if e.kind==5:e.dash_left=1
                            else:
                                if e.dash_left==0:e.dash_left=1
                                e.dash_left-=1
                            e.vx,e.vy=direction(e.x,e.y,*e.aim,self.dash_speed(e)*e.speed_factor)
                            e.dash=self.dash_duration(e)
                            self.flash('burst',e.x,e.y,25,0,4);self.events.append('dash')
                    elif e.attack<=lead and combat_ready:
                        e.aim=(p.x,p.y);e.warning=lead
                        e.vx=e.vy=0
                    else:
                        vx,vy=direction(e.x,e.y,p.x,p.y,e.speed*(.5 if e.attack>lead else 1))
                        self.drift(e,vx,vy,dt*local_slow)
            elif e.kind==10:
                vx,vy=direction(e.x,e.y,p.x,p.y,e.speed*.7)
                self.drift(e,vx,vy,dt*local_slow,1.5)
            elif e.kind==11:
                # 반향: 평소에는 30으로 이동하고, 벽에 튕긴 직후부터 약 1.8초 동안 30 → 150으로 지수 가속합니다.
                if e.vx==0 and e.vy==0:
                    e.vx,e.vy=direction(e.x,e.y,p.x,p.y,30.0)
                if e.echo_boost_active:
                    e.echo_boost=min(1.0,e.echo_boost+dt*local_slow/1.8)
                current_speed=min(150.0,30.0*(5.0**e.echo_boost))
                norm=math.hypot(e.vx,e.vy) or 1.0
                e.vx=e.vx/norm*current_speed; e.vy=e.vy/norm*current_speed
                e.x+=e.vx*dt*local_slow; e.y+=e.vy*dt*local_slow
                hit_x=e.x<e.r or e.x>WIDTH-e.r
                hit_y=e.y<e.r or e.y>HEIGHT-e.r
                if hit_x or hit_y:
                    e.x=max(e.r,min(WIDTH-e.r,e.x)); e.y=max(e.r,min(HEIGHT-e.r,e.y))
                    if hit_x: e.vx=-e.vx
                    if hit_y: e.vy=-e.vy
                    e.echo_boost=0.0
                    e.echo_boost_active=True
                    norm=math.hypot(e.vx,e.vy) or 1.0
                    e.vx=e.vx/norm*30.0; e.vy=e.vy/norm*30.0
            else:
                factor=1 if e.kind in (13,14) else .7
                if e.kind==22:
                    dist=distance(e,p)
                    factor=1 if dist>380 else (-.65 if dist<260 else 0)
                if e.kind in (9,12,13,14,19,22) and (e.warning>0 or e.laser>0): factor=0
                if e.special_lock>0:factor=0
                vx,vy=direction(e.x,e.y,p.x,p.y,e.speed*factor)
                response=.85 if e.kind in (2,13,14,20) else 1.5
                self.drift(e,vx,vy,dt*local_slow,response)
            if e.kind==14 and e.phase==3 and self.boss_arena_radius<700:
                dx,dy=e.x-WIDTH/2,e.y-HEIGHT/2
                dist=math.hypot(dx,dy)
                limit=self.boss_arena_radius-e.r-18
                if dist>limit:
                    e.x=WIDTH/2+dx/dist*limit;e.y=HEIGHT/2+dy/dist*limit
                    e.vx*=.25;e.vy*=.25
            if e.kind==20:
                # Emit by distance travelled, not by frame time. This keeps the
                # circles evenly spaced when late-game speed scaling accelerates it.
                if not e.trail_started:
                    e.trail_x,e.trail_y=e.x,e.y;e.trail_started=True
                    if len(self.trails)<220:self.trails.append((e.x,e.y,e.r,4.095,e.uid))
                spacing=max(16,e.r*1.35)
                dx,dy=e.x-e.trail_x,e.y-e.trail_y;travel=math.hypot(dx,dy)
                while travel>=spacing and len(self.trails)<220:
                    ratio=spacing/travel
                    e.trail_x+=dx*ratio;e.trail_y+=dy*ratio
                    self.trails.append((e.trail_x,e.trail_y,e.r,4.095,e.uid))
                    dx,dy=e.x-e.trail_x,e.y-e.trail_y;travel=math.hypot(dx,dy)
            if e.kind==21 and e.attack<=0 and e.hatch_count<3:
                for offset in (-1,0,1):
                    if len(self.enemies)<MAX_ENEMIES:
                        child=self.spawn(1,e.x+offset*e.r,e.y)
                        if child is not None:child.hatchling=True
                e.hatch_count+=1; e.attack=5.625
                self.effects.append((e.x,e.y,e.r*2.5,1,.7))
                self.flash('burst',e.x,e.y,e.r*2,0,1,.65)
                self.events.append('hatch')
            if e.kind==22:
                if e.attack<=0 and e.warning<=0 and combat_ready:
                    e.aim=(p.x,p.y);e.warning=.805;e.attack=2.52
                if e.warning>0:
                    e.warning-=dt*slow
                    if e.warning<=0:
                        self.enemy_shot(e,math.atan2(e.aim[1]-e.y,e.aim[0]-e.x))
            if e.kind==25:
                if e.attack<=0 and e.warning<=0 and combat_ready:
                    e.warning=1.0; e.attack=4.0
                if e.warning>0:
                    e.warning-=dt*slow
                    if e.warning<=0 and len(self.waves)<24:
                        self.waves.append([e.x,e.y,e.r,encounters.WAVE_RADIUS,False])
                        self.events.append('wave')
            if e.kind in (13,14):
                e.overdrive_timer=max(0,e.overdrive_timer-dt)
                encounters.boss_special(self,e,dt*(2.4 if e.overdrive_timer>0 else 1),combat_ready)
                if e.overdrive_timer>0:e.attack-=dt*1.4
            if e.kind==13 and combat_ready:
                e.summon_timer-=dt
                if e.summon_timer<=0:
                    encounters.summon_mid_meteors(self,e)
                    e.summon_timer=11. if e.phase>=2 else 9.
                if e.phase>=2:
                    e.mid_barrage_timer-=dt
                    if e.mid_barrage_timer<=0:
                        count=14 if e.overdrive_timer>0 else 10
                        for j in range(count):self.enemy_shot(e,e.age*.8+j*math.tau/count)
                        e.mid_barrage_timer=.38 if e.overdrive_timer>0 else .75
            if e.kind==13:
                if e.laser>0:
                    e.laser=max(0,e.laser-dt*slow);vx,vy=direction(e.x,e.y,*e.aim,1);dx,dy=p.x-e.x,p.y-e.y
                    if dx*vx+dy*vy>0 and abs(dx*vy-dy*vx)<p.r+12:self.hurt(self.enemy_damage(13,True))
                warning_time=.60 if e.phase>=2 and e.boss_pattern%3==1 else .95
                if e.attack<=warning_time and e.warning<=0 and e.laser<=0 and e.dash<=0 and combat_ready:
                    e.aim=(p.x,p.y);e.warning=warning_time
                if e.warning>0:
                    e.warning-=dt*slow
                    if e.warning<=0:
                        pattern=e.boss_pattern%3
                        if pattern==0:
                            encounters.mid_triple_laser(self,e)
                            e.attack=2.35 if e.phase>=2 else 2.7;self.events.append('boss_laser')
                        elif pattern==1:
                            dash_speed=850 if e.phase>=2 else 570
                            e.vx,e.vy=direction(e.x,e.y,*e.aim,dash_speed);e.dash=.62;e.attack=2.35 if e.phase>=2 else 3;self.events.append('dash')
                        else:
                            # Third pattern: a dense ring burst for extra variety/difficulty.
                            base=e.age;volleys=5 if e.phase>=2 else 4;count=17 if e.phase>=2 else 14
                            for volley in range(volleys):
                                angles=[base+volley*.11+index*math.tau/count for index in range(count)]
                                self.pending_boss_volleys.append([volley*(.78 if e.phase>=2 else 1.0),e.uid,angles])
                            e.attack=2.4;self.flash('burst',e.x,e.y,60,0,meteor_color(e.kind),.3)
                        self.flash('burst',e.x,e.y,45,0,meteor_color(e.kind),.25);e.boss_pattern+=1
            if e.kind==14:
                if e.attack<=.8 and e.warning<=0 and e.dash<=0 and combat_ready:
                    e.aim=(p.x,p.y);e.warning=.8
                if e.warning>0:
                    e.warning-=dt*slow
                    if e.warning<=0:
                        pattern=e.boss_pattern%5
                        if pattern==2:
                            e.vx,e.vy=direction(e.x,e.y,*e.aim,680);e.dash=.58;self.events.append('dash')
                        elif pattern==3:
                            aimed=math.atan2(p.y-e.y,p.x-e.x)
                            for volley in range(4):
                                self.pending_boss_volleys.append([volley*.82,e.uid,[aimed+index*.12 for index in range(-4,5)]])
                            self.flash('burst',e.x,e.y,85,0,meteor_color(e.kind),.35)
                        elif pattern==4:
                            for ring_index in range(3):
                                count=20;base=e.age*(-1 if ring_index%2 else 1)+ring_index*math.pi/20
                                self.pending_boss_volleys.append([ring_index*1.1,e.uid,[base+index*math.tau/count for index in range(count)]])
                            self.boss_shake=max(self.boss_shake,.35);self.flash('burst',e.x,e.y,110,0,meteor_color(e.kind),.42)
                        else:
                            count=20 if e.phase==3 else (18 if e.phase==2 else 16);base=e.age*(1.8 if pattern else -1.35)
                            for volley in range(4):
                                self.pending_boss_volleys.append([volley*1.0,e.uid,[base+volley*.09+index*math.tau/count for index in range(count)]])
                            self.flash('burst',e.x,e.y,70,0,meteor_color(e.kind),.35)
                        e.boss_pattern+=1;e.attack=1.1 if e.phase==3 else (1.45 if e.phase==2 else 2.1)
            if e.kind==17 and e.attack<=0 and combat_ready:
                prism.emit(self,e);e.attack=10.
            if e.kind in (6,7,8) and e.attack<=0 and combat_ready:
                angle=math.atan2(p.y-e.y,p.x-e.x)
                # 프리즘: 12방향 회전탄, 시간이 지날수록 회전 속도가 상승.
                prism_spin=e.age*(1+min(3,e.age*.05))
                offsets={6:[0],7:[0],8:[i*.16 for i in range(-2,3)],17:[i*math.tau/12+prism_spin for i in range(12)]}[e.kind]
                for offset in offsets: self.enemy_shot(e,angle+offset)
                # Enemy fire rate (RPM): single 30, burst 100, shotgun 30.
                e.attack={6:2.0,7:0.6,8:2.0,17:1.15}[e.kind]
            if e.kind==16:
                # 공허 지뢰: 생성 직후 두 번 연속 폭발한 뒤 장판이 사라진다.
                if e.attack<=0 and e.warning<=0 and combat_ready:
                    e.warning=.35; e.attack=3.0
                if e.warning>0:
                    e.warning-=dt*local_slow
                    if e.warning<=0:
                        radius=encounters.MINE_RADIUS
                        self.effects.append((e.x,e.y,radius,2,.35))
                        if len(self.mine_zones)<24:self.mine_zones.append(dict(x=e.x,y=e.y,age=0.,next=999.,burst=2,burst_at=0.,hits=0,damage=self.enemy_damage(16,True),instant=True))
            if e.kind==18 and e.attack<=0 and combat_ready:
                e.warning=.9; e.attack=3.4
            if e.kind==18 and e.warning>0:
                e.warning-=dt
                if e.warning<=0:
                    radius=190
                    self.effects.append((e.x,e.y,radius,5,.5))
                    if distance(e,p)<radius: self.hurt(self.enemy_damage(18,True))
                    for i in range(24): self.enemy_shot(e,i*math.tau/24)
            if e.kind==12:
                # 플레이어가 실제 폭발 반경에 들어오면 정지하고 1초 동안 하얗게 충전한다.
                if e.warning<=0 and combat_ready and distance(e,p)<encounters.EXPLOSION_RADIUS:
                    e.warning=1.0;e.attack=5;e.vx=e.vy=0
                if e.warning>0:
                    e.warning-=dt*local_slow
                    e.vx=e.vy=0;e.hit_flash=max(e.hit_flash,max(0,1-e.warning)*.1)
                    if e.warning<=0:
                        radius=encounters.EXPLOSION_RADIUS
                        self.effects.append((e.x,e.y,radius,5,.5))
                        if distance(e,p)<radius: self.hurt(self.enemy_damage(12,True))
                        e.exploded=True;e.hp=0;self.events.append('explosion')
            if e.kind==19:
                if e.attack<=1.2 and e.warning<=0 and combat_ready:
                    e.aim=(max(35,min(WIDTH-35,p.x+math.cos(e.age)*150)),max(35,min(HEIGHT-100,p.y+math.sin(e.age)*150)))
                    e.warning=1.2
                if e.warning>0:
                    e.warning-=dt
                    if e.warning<=0:
                        self.effects.append((e.x,e.y,45,3,.4)); e.x,e.y=e.aim; e.attack=3; e.vx=e.vy=0;self.events.append('teleport')
                        self.flash('burst',e.x,e.y,75,0,3,.45)
                        for i in range(8): self.enemy_shot(e,i*math.tau/8)
            if e.kind==9:
                if e.attack<=.85 and e.warning<=0 and e.laser<=0 and combat_ready:
                    e.aim=(p.x,p.y); e.warning=.85
                if e.warning>0:
                    e.warning-=dt*slow
                    if e.warning<=0: e.laser=.9; e.attack=3;self.events.append('laser')
                if e.laser>0:
                    e.laser-=dt*slow
                    vx,vy=direction(e.x,e.y,*e.aim,1)
                    dx,dy=p.x-e.x,p.y-e.y
                    if dx*vx+dy*vy>0 and abs(dx*vy-dy*vx)<p.r+7: self.hurt(self.enemy_damage(9,True))
            if s['storm']: self.skill_damage(e,self.damage()*.8*s['storm']*dt,continuous=True)
            for i in range(int(s['orbit'])):
                a=self.elapsed*3+i*math.tau/max(1,s['orbit'])
                if math.hypot(e.x-p.x-math.cos(a)*90,e.y-p.y-math.sin(a)*90)<e.r+16: self.skill_damage(e,self.damage()*7*dt,continuous=True)
            for j,hp in enumerate(e.satellites):
                if hp>0:
                    x,y,r=self.satellite_position(e,j)
                    if math.hypot(p.x-x,p.y-y)<p.r+r: self.hurt(self.enemy_damage(23))
            if distance(e,p)<e.r+p.r:
                contact=e.contact_damage_override or self.enemy_damage(e.kind)
                self.hurt(contact)
                if e.kind not in (4,5,26):encounters.damage_enemy(e,25,self)
        self.drone_timer-=dt
        if s['drone'] and self.drone_timer<=0 and (self.enemies or self.boss_cores):
            self.drone_timer=.55
            count=min(7,int(s['drone']))
            for i in range(count):
                x,y=self.drone_position(i,count)
                targets=self.boss_cores if self.boss_cores else self.enemies
                target=min(targets,key=lambda e:math.hypot(e.x-self.mouse[0],e.y-self.mouse[1]))
                self.shot(x,y,math.atan2(target.y-y,target.x-x),self.damage()*.6,drone=True)
        old=self.special_timer; self.special_timer+=dt
        self.freeze_timer-=dt
        if s['freeze'] and self.freeze_timer<=0:
            rank=min(3,int(s['freeze']));period=max(1,4-rank);radius=(110+30*rank)*.75
            target=self.target;x=target.x if target else p.x;y=target.y if target else p.y
            if len(self.fields)<8:self.fields.append((x,y,radius,min(.90,(.30+.12*rank)*1.30),3.4))
            self.events.append('ability')
            self.flash('freeze',x,y,radius,0,(112,220,255),.45);self.freeze_timer=period
        for effect,period in SPECIAL_PERIODS.items():
            if s[effect] and int(old/period)<int(self.special_timer/period):
                if effect=='nova':
                    # Purification Wave: one shared radius drives collision and visuals.
                    self.hostile=[b for b in self.hostile if math.hypot(b.x-p.x,b.y-p.y)>NOVA_RADIUS]
                    self.flash('nova',p.x,p.y,NOVA_RADIUS,0,(146,105,255),.7)
                    for e in self.enemies:
                        if e.hp>0 and math.hypot(e.x-p.x,e.y-p.y)<=NOVA_RADIUS+e.r:
                            self.skill_damage(e,self.damage()*2)
                    continue
                if effect=='singularity': self.hostile.clear()
                if effect=='meteor':
                    self.meteor_strike(6*int(s[effect]))
                    continue
                self.flash('sun' if effect=='sun' else 'burst',p.x,p.y,500,0,6,.5)
                self.effects.append((p.x,p.y,600,6,.5))
                for e in self.enemies:
                    if e.hp<=0:continue
                    if effect=='sun' and abs(e.x-p.x)>=56.25+e.r:continue
                    amount=1000 if effect=='judgment' else (self.damage()*28 if effect=='singularity' else self.damage()*5*s[effect])
                    self.skill_damage(e,amount)
        live_enemies=[e for e in self.enemies if e.hp>0]
        enemies_by_uid={e.uid:e for e in live_enemies}
        enemies_by_uid.update((core.uid,core) for core in self.boss_cores if core.hp>0)
        enemy_grid=self.enemy_grid.rebuild(live_enemies)
        self.max_enemy_radius=max((enemy.r+18+enemy.r*.28 if any(hp>0 for hp in enemy.satellites) else enemy.r for enemy in live_enemies),default=0.0)
        def nearby_enemies(obj,radius):
            """Use the frame's spatial grid for dense-area effects instead of scanning every enemy."""
            for candidate in enemy_grid.query(obj.x,obj.y,radius+self.max_enemy_radius):
                if candidate.hp>0 and distance(candidate,obj)<radius:yield candidate
        for b in self.bullets:
            treasures=[e for e in live_enemies if e.kind==24 and math.hypot(e.x-b.x,e.y-b.y)<150]
            if treasures:
                treasure=min(treasures,key=lambda e:math.hypot(e.x-b.x,e.y-b.y))
                speed=math.hypot(b.vx,b.vy);desired=math.atan2(treasure.y-b.y,treasure.x-b.x)
                blend=min(1,dt*3.5);b.vx+=(math.cos(desired)*speed-b.vx)*blend;b.vy+=(math.sin(desired)*speed-b.vy)*blend
            if s['homing'] and b.target_uid:
                # A guided round owns its launch target. If that target dies, the
                # round continues straight and never snaps to another meteor.
                target=enemies_by_uid.get(b.target_uid)
                if target is None:continue
                desired=math.atan2(target.y-b.y,target.x-b.x);cap=math.radians(min(60,30+15*(s['homing']-1)))
                delta=(desired-b.launch_angle+math.pi)%(math.tau)-math.pi
                aimed=b.launch_angle+max(-cap,min(cap,delta));speed=math.hypot(b.vx,b.vy)
                vx,vy=math.cos(aimed)*speed,math.sin(aimed)*speed
                b.vx+=(vx-b.vx)*min(1,dt*5); b.vy+=(vy-b.vy)*min(1,dt*5)
        prism.update(self,dt)
        self.numpy_active=integrate(self.bullets,dt)
        prism.intercept(self,dt)
        for b in self.bullets[:]:
            core_hit=False
            for core in self.boss_cores[:]:
                if core.hp>0 and core.uid not in b.hit and math.hypot(b.x-core.x,b.y-core.y)<b.r+core.r:
                    b.hit.add(core.uid);core.hp-=b.damage
                    self.total_damage+=min(b.damage,b.damage+max(0,core.hp))
                    self.numbers.append((core.x,core.y+core.r,int(b.damage),.7))
                    core_hit=True
                    if core.hp<=0:encounters.break_boss_core(self,core)
                    if len(b.hit)>b.pierce:b.y=-1000
                    break
            if core_hit:continue
            for e in enemy_grid.query(b.x,b.y,b.r+self.max_enemy_radius):
                if e.hp<=0 or e.uid in b.hit: continue
                intercepted=False
                for j,hp in enumerate(e.satellites):
                    if hp<=0: continue
                    x,y,r=self.satellite_position(e,j)
                    if math.hypot(b.x-x,b.y-y)<r+b.r:
                        e.satellites[j]-=b.damage
                        b.y=-1000;intercepted=True;break
                if intercepted: break
                if circles_overlap(e,b) or (e.kind==24 and distance(e,b)<e.r+b.r+10):
                    b.hit.add(e.uid)
                    hit_damage=b.damage*(1+s['boss'] if e.kind in (13,14) else 1)*(1.08 if e.burn_time>0 else 1)
                    hit_damage=encounters.damage_enemy(e,hit_damage,self)
                    self.total_damage+=max(0,hit_damage)
                    e.hit_flash=.11
                    if b.explosive:
                        radius=55+20*b.explosive;self.flash('burst',e.x,e.y,radius,0,4,.32)
                        for n in nearby_enemies(e,radius):
                            if n is not e:self.skill_damage(n,b.damage*(.45+.1*b.explosive))
                    if b.chain_blast:
                        source=e
                        for _ in range(min(4,b.chain_blast)):
                            targets=[n for n in nearby_enemies(source,145) if n is not source]
                            if not targets:break
                            n=min(targets,key=lambda q:distance(q,source));self.skill_damage(n,b.damage*.55)
                            n.hit_flash=.08;self.flash('chain',source.x,source.y,n.x,n.y,2,.22);self.flash('burst',n.x,n.y,32,0,2,.22);self.events.append('chain');source=n
                    if b.burn:
                        # Each stack raises the DoT rate; re-hitting refreshes the 3.5s duration.
                        first_ignite=e.burn_time<=0
                        e.burn=max(e.burn,e.max_hp*(.005+.0025*b.burn));e.burn_time=3.5
                        if first_ignite:self.flash('burn',e.x,e.y,e.r*2.2,0,(255,91,28),.65);self.events.append('ability')
                    if b.execute and e.kind not in (13,14) and e.hp>0 and e.hp/e.max_hp<min(.3,.10+.05*b.execute):
                        execute_damage=e.hp; e.hp=0; self.damage_number(e,execute_damage); self.flash('burst',e.x,e.y,e.r*2,0,3,.35)
                    if b.knockback:
                        if math.isfinite(e.mass):
                            kvx,kvy=direction(p.x,p.y,e.x,e.y,55*b.knockback/max(.25,e.mass));e.vx+=kvx;e.vy+=kvy
                    if b.rebound and len(self.bullets)<180:
                        targets=[n for n in self.enemies if n is not e and n.hp>0 and n.uid not in b.hit]
                        if targets:
                            n=min(targets,key=lambda q:distance(q,e));rvx,rvy=direction(e.x,e.y,n.x,n.y,470)
                            self.bullets.append(Bullet(e.x,e.y,rvx*.5,rvy*.5,b.damage*.45,r=3,rebound=max(0,b.rebound-1)))
                    if b.shrapnel and len(self.bullets)<180:
                        for j in range(min(8,2+b.shrapnel*2)):
                            a=j*math.tau/(2+b.shrapnel*2)
                            self.bullets.append(Bullet(e.x,e.y,math.cos(a)*180,math.sin(a)*180,b.damage*.24,r=3))
                    if hit_damage>0:self.numbers.append((e.x+self.rng.uniform(-8,8),e.y+e.r,int(hit_damage),.7))
                    nearby=[]
                    if s['blast'] or s['chain']:
                        nearby=[n for n in nearby_enemies(e,max(130,s['blast'])) if n is not e]
                        if s['chain']:nearby.sort(key=lambda n:(n.x-e.x)**2+(n.y-e.y)**2)
                    for index,n in enumerate(nearby):
                        if distance(n,e)<s['blast'] or index<int(s['chain']):
                            self.skill_damage(n,b.damage*.35)
                            if index<int(s['chain']): n.hit_flash=.08;self.flash('chain',e.x,e.y,n.x,n.y,2,.18);self.events.append('chain')
                    if s['blast']: self.flash('burst',e.x,e.y,s['blast'],0,4,.2)
                    if len(b.hit)>b.pierce:
                        b.y=-1000;break
        self.bullets=[b for b in self.bullets if b.age<(2.4 if b.drone else PLAYER_BULLET_LIFETIME) and -40<b.x<WIDTH+40 and -40<b.y<HEIGHT+50][-180:]
        # Frozen zones slow hostile projectiles too. At most eight fields and 240
        # bullets are retained, keeping this bounded even in late-game barrages.
        for b in self.hostile:
            if b.homing_timer>0:
                b.homing_timer=max(0,b.homing_timer-dt)
                speed=math.hypot(b.vx,b.vy)
                desired=math.atan2(p.y-b.y,p.x-b.x)
                current=math.atan2(b.vy,b.vx)
                turn=(desired-current+math.pi)%math.tau-math.pi
                angle=current+max(-1.4*dt,min(1.4*dt,turn))
                b.vx,b.vy=math.cos(angle)*speed,math.sin(angle)*speed
            frozen=max((power for x,y,r,power,life in self.fields if (b.x-x)**2+(b.y-y)**2<r*r),default=0)
            step=dt*slow*(1-frozen);b.x+=b.vx*step;b.y+=b.vy*step;b.age+=dt
        for b in self.hostile:
            if not dying and distance(b,p)<b.r+p.r: self.hurt(b.damage); b.y=-100
        # Gravity fields are orbiting projectile absorbers, never enemy pull effects.
        gravity_count=min(4,int(s['gravity']))
        if gravity_count:
            orbit_r=84
            absorb_r=22
            pull_r=110
            for b in self.hostile:
                for i in range(gravity_count):
                    a=self.elapsed*1.8+i*math.tau/gravity_count
                    ox,oy=p.x+math.cos(a)*orbit_r,p.y+math.sin(a)*orbit_r
                    dist=math.hypot(b.x-ox,b.y-oy)
                    if dist<absorb_r+b.r:
                        self.flash('burst',ox,oy,18,0,3,.18); b.y=-100; break
                    if dist<pull_r:
                        pull_dx,pull_dy=direction(b.x,b.y,ox,oy,1)
                        strength=(1-dist/pull_r)**2*1900
                        b.vx+=pull_dx*strength*dt; b.vy+=pull_dy*strength*dt
                        break
        self.hostile=[b for b in self.hostile if b.age<HOSTILE_BULLET_LIFETIME and -40<b.x<WIDTH+40 and -40<b.y<HEIGHT+50][-240:]
        for e in self.enemies[:]:
            if e.hp<=0:
                self.enemies.remove(e)
                if e.kind==13 and self.final_due is None:self.final_due=self.elapsed+120
                if e.kind==14:self.rush_next=self.elapsed+30
                if e.kind==26:pass  # Independent survival-time spawn schedule.
                self.combo+=1; self.combo_timer=2.5
                self.max_combo=max(self.max_combo,self.combo)
                self.kills+=1;self.kills_by_kind[e.kind]=self.kills_by_kind.get(e.kind,0)+1
                self.discovered.add(e.kind)
                if e.kind==13 and self.mid_boss_started_at is not None:self.mid_boss_time=self.elapsed-self.mid_boss_started_at
                elif e.kind==14 and self.final_boss_started_at is not None:self.final_boss_time=self.elapsed-self.final_boss_started_at
                elif e.kind==26:self.rush_kills+=1
                if e.kind!=24 and self.rng.random()<self.buff_drop_chance():self.drop_buff(e)
                if s['leech']:self.heal(2*s['leech'])
                self.score+=int(METEORS[e.kind][4]*combo_multiplier(self.combo))
                if e.kind==24:self.drop_chest(e,'treasure');self.heal(15)
                else:self.drop_gem(e)
                if e.kind==13:self.drop_chest(e,'mid_boss')
                elif e.kind==14:self.drop_chest(e,'final_boss')
                color=meteor_color(e.kind)
                self.flash('debris',e.x,e.y,e.r,0,color,.48);self.effects.append((e.x,e.y,e.r*1.8,color,.34)); self.events.append('kill')
                if e.kind==3:
                    for offset in (-20,20):
                        if len(self.enemies)<MAX_ENEMIES:self.spawn(1,e.x+offset,e.y)
                if e.kind==21:
                    for offset in (-.55,.55):
                        if len(self.enemies)<MAX_ENEMIES:
                            child=self.spawn(1,e.x+offset*e.r,e.y)
                            if child is not None:child.hatchling=True
                if e.kind==12 or s['creation']:
                    for n in nearby_enemies(e,100):
                        if n is not e:self.skill_damage(n,self.damage()*1.5)
                    if e.kind==12 and not getattr(e,'exploded',False) and distance(e,p)<encounters.EXPLOSION_RADIUS:self.hurt(self.enemy_damage(12,True))
                    if s['creation']: self.heal(2)
            elif e.kind not in (11,13,14,26) and (e.y< -100 or e.x< -150 or e.x>WIDTH+150): self.enemies.remove(e)
        for e in self.enemies: self.update_health_trail(e,dt)
        self.update_gem_merges(dt)
        for chest in self.chests[:]:
            chest[3]+=dt
            if math.hypot(chest[0]-p.x,chest[1]-p.y)<p.r+24 and self.open_chest(chest[2]):
                self.chests.remove(chest);break
        for pickup in self.buff_pickups[:]:
            pickup[3]+=dt;pickup[4]+=dt*1.8
            d=math.hypot(pickup[0]-p.x,pickup[1]-p.y)
            if d<145:
                vx,vy=direction(pickup[0],pickup[1],p.x,p.y,min(650,90+(145-d)*5))
                pickup[0]+=vx*dt;pickup[1]+=vy*dt
            if d<p.r+14:
                self.collect_buff(pickup[2]);self.buff_pickups.remove(pickup)
            elif pickup[3]>12:self.buff_pickups.remove(pickup)
        for gem in self.gems[:]:
            d=math.hypot(gem[0]-p.x,gem[1]-p.y)
            if len(gem)==3 and d>=100*(1+s['magnet']): continue
            if len(gem)==3: gem.extend([0.,0.,0.])
            if d<100*(1+s['magnet']) or gem[5]>0:
                gem[5]+=dt
                speed=min(1150,70+gem[5]*gem[5]*1400)
                vx,vy=direction(gem[0],gem[1],p.x,p.y,speed)
                blend=1-math.exp(-dt*7)
                gem[3]+=(vx-gem[3])*blend;gem[4]+=(vy-gem[4])*blend
            else:
                drag=math.exp(-dt*3.8);gem[3]*=drag;gem[4]*=drag
            # Swept segment collection prevents high-speed orbs skipping the ship.
            ox,oy=gem[0],gem[1]
            gem[0]=max(12,min(WIDTH-12,ox+gem[3]*dt))
            gem[1]=max(12,min(HEIGHT-90,oy+gem[4]*dt))
            dx,dy=gem[0]-ox,gem[1]-oy
            t=max(0,min(1,((p.x-ox)*dx+(p.y-oy)*dy)/max(1e-8,dx*dx+dy*dy)))
            if math.hypot(ox+dx*t-p.x,oy+dy*t-p.y)<20:
                gain=gem[2]*(1+s['xp']);self.xp+=gain;self.xp_gained+=gain;self.orbs_collected+=1;self.gems.remove(gem)
                self.events.append('xp')
        if not self.over and self.xp>=self.next_xp:
            self.xp-=self.next_xp; self.level+=1; self.next_xp=self.xp_requirement(self.level)
            self.luck_multiplier=1+int(self.elapsed//60)*.2+self.player.stats['luck'];self.lucky=self.luck_multiplier>1
            self.draw_count+=1;self.luck_roulette=self.level%10==0
            min_tier=2 if self.luck_roulette else 0
            self.card_base_probabilities=tier_probabilities(self.owned,self.level,self.luck_multiplier,min_tier)
            if self.luck_roulette:self.luck_multiplier*=10;self.events.append('divine')
            self.card_probabilities=tier_probabilities(self.owned,self.level,self.luck_multiplier,min_tier)
            self.cards=choices(self.owned,self.level,self.rng,lucky=self.luck_multiplier,min_tier=min_tier)
            if self.wish_tokens>0:
                ceiling=min(6,3+int(self.player.stats['special_wish']))
                pool=[u for u in available_cards(self.owned,self.level) if 4<=u.tier<=ceiling]
                if pool:
                    top=max(u.tier for u in pool);pool=[u for u in pool if u.tier==top]
                    self.cards=self.rng.sample(pool,min(3,len(pool)))
                    self.wish_tokens-=1
            self.events.append('level')
