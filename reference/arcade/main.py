"""Meteor Breaker — python main.py로 실행."""
import math
import random
import sys
import copy
import uuid
import os
import pyglet
pyglet.options['debug_gl']=os.environ.get('STELLARIA_DEBUG_GL')=='1'
from collections import OrderedDict
from render_cache import LightBatch, WorldTextBatch, create_space
from pathlib import Path
import arcade
from arcade.gl import geometry
from config import WIDTH, HEIGHT, DURATION, COLORS, RARITIES, METEORS, PLAYER_RADIUS, DEATH_DURATION
from engine import Game, combo_multiplier, direction, BUFF_DATA
from shared_scores import SharedScores as Scores
from upgrades import BY_ID
import visuals
import briefing
import panels
import display
import windows_ime
from performance_monitor import PerformanceMonitor
from badges import BADGES,TIER_NAMES,TIER_COLORS,run_metrics,evaluate,format_value,next_requirement,assign_red_orders
from arcade.camera.default import ViewportProjector
from pyglet.math import Mat4

ROOT=Path(sys.executable).parent if getattr(sys,'frozen',False) else Path(__file__).resolve().parent
INK=(228,239,255)
MUTED=(134,159,185)
CYAN=(72,230,231)
DISPLAY_FONT=('HiKR TTF','하이커TTF ExtraBold','Malgun Gothic')
BODY_FONT=('BM HANNA Pro','배달의민족 한나체 Pro','Malgun Gothic')

def text(value,x,y,size=16,color=INK,**kwargs):
    window=arcade.get_window()
    rw,rh=getattr(window,'render_size',(WIDTH,HEIGHT))
    sx,sy=rw/WIDTH,rh/HEIGHT
    ctx=window.ctx;projection=ctx.projection_matrix
    ctx.projection_matrix=Mat4.orthogonal_projection(0,rw,0,rh,-100,100)
    if 'width' in kwargs: kwargs['width']*=sx
    role=kwargs.pop('font_role',None)
    font_name=BODY_FONT if role=='body' else (DISPLAY_FONT if role=='display' or kwargs.get('bold') or size>=19 else BODY_FONT)
    try:
        cache=window.text_cache
        key=(str(value),size*sy,font_name,tuple(sorted(kwargs.items())))
        label=cache.get(key)
        if label is None:
            label=arcade.Text(str(value),x*sx,y*sy,color,size*sy,font_name=font_name,**kwargs)
            cache[key]=label
            if len(cache)>1024:cache.popitem(last=False)
        else:
            cache.move_to_end(key)
            label.x=x*sx;label.y=y*sy;label.color=color
        label.draw()
    finally: ctx.projection_matrix=projection

def box(x,y,w,h,color): arcade.draw_lbwh_rectangle_filled(x,y,w,h,color)
def time_only(value):
    value=str(value or '')
    return value[11:19] if len(value)>=19 else '--:--:--'

RESULT_TABS=((485,170,150,38),(645,170,150,38))
RESULT_TAB_NAMES=('배지','상세 통계')

class MeteorWindow(arcade.Window):
    def __init__(self,visible=True):
        super().__init__(
            WIDTH,
            HEIGHT,
            'STELLARIA',
            visible=visible,
            vsync=True,
            resizable=True,
            fullscreen=visible,
        )
        self.background_color=(5,10,23)
        self.text_cache=OrderedDict()
        self.input_width_cache=OrderedDict()
        self.guide_page=0; self.guide_return='play'; self.guide_from_menu=True; self.guide_snaps={}
        self.result_tab=0;self.enter_pending=None;self.last_submit=-10.;self.last_commit=('',-10.)
        self.state='menu'; self.game=Game(); self.keys=set(); self.auto=True
        self.store=Scores(ROOT/'scores.json'); self.rows=self.store.load()
        self.name=''; self.saved=False; self.message=''; self.run_id=''
        self.result_page='stats';self.run_badges={};self.badge_orders={}
        self.rank_tab=0;self.rank_badge_index=0;self.rank_detail=None;self.rank_detail_tab=0
        self.rank_scroll=0;self.student_id='';self.input_stage='id';self.admin_state='';self.admin_text='';self.admin_row=None;self.backspace_hold=0.
        self.admin_cursor=0;self.admin_anchor=0;self.admin_drag=False;self.admin_composition='';self.name_composition='';self.last_hangul='';self.last_hangul_time=-10.;self.last_shift_time=-10.
        self.settings_path=ROOT/'settings.json';self.settings=panels.load(self.settings_path)
        self.game.discovered.update(self.settings.get('discovered',[]))
        self.settings_error='';self.panel_tab=0;self.panel_page=0;self.panel_cursor=0;self.panel_scroll=0.;self.panel_scroll_target=0.;self.slider=None;self.pause_return='play';self.give_up_confirm=False
        self.inventory_scroll=0;self.inventory_hits=[];self.hit_feedback=0;self.catalog_drag=False
        self.music={};self.music_player=None;self.music_key=None
        self.camera=(0.,0.)
        self.clock=0; self.muted=False; self.sounds={}; self.sound_time={}
        self.performance=PerformanceMonitor(ROOT);self.performance_message='';self.performance_message_time=0.
        self.manual_reveals=[None,None,None]
        self.mouse=(640,360); self.card_age=0; self.card_key=None; self.revealed=0; self.card_probability=False
        self.hovered_card=-1; self.card_hover_scale=[0.,0.,0.]
        self.set_mouse_visible(False)
        try:
            arcade.load_font(str(ROOT/'HiKR-ExtraBold.ttf'))
            arcade.load_font(str(ROOT/'BMHANNAPro.ttf'))
        except Exception: pass
        try: self.cover_texture=arcade.load_texture(ROOT/'assets'/'stellaria-menu-logo.png')
        except Exception: self.cover_texture=None
        chest_names=('common','uncommon','rare','epic','legendary','mythic','divine','special')
        badge_tiers=('locked','bronze','silver','gold','diamond','red_diamond')
        try:
            self.chest_textures=[arcade.load_texture(ROOT/'assets'/'ui'/'chests'/f'chest_{name}.png') for name in chest_names]
            self.badge_textures={badge.id:[arcade.load_texture(ROOT/'assets'/'ui'/'badges'/f'badge_{badge.id}_{tier}.png') for tier in badge_tiers] for badge in BADGES}
        except Exception:
            self.chest_textures=[];self.badge_textures={}
        self.quad=geometry.quad_2d_fs()
        self.space,self.nebula_texture=create_space(self.ctx,self.quad,(ROOT/'space.frag').read_text(encoding='utf-8'),WIDTH,HEIGHT)
        self.light_batch=LightBatch()
        self.body_batch=LightBatch(stream=False)
        self.world_text=WorldTextBatch()
        self.render_size=(WIDTH,HEIGHT)
        self.scene_texture=self.ctx.texture((WIDTH,HEIGHT),components=4)
        self.scene=self.ctx.framebuffer(color_attachments=[self.scene_texture])
        self.scene_camera=ViewportProjector(arcade.LBWH(0,0,WIDTH,HEIGHT),context=self.ctx)
        self.present=self.ctx.program(vertex_shader='#version 330\nin vec2 in_vert;out vec2 uv;void main(){uv=in_vert*.5+.5;gl_Position=vec4(in_vert,0.,1.);}',fragment_shader='#version 330\nuniform sampler2D scene;in vec2 uv;out vec4 color;void main(){color=texture(scene,uv);}')
        self.present['scene']=0
        for key,path in [('shoot','shot.wav'),('enemy_shoot','enemy-shot.wav'),('sniper','sniper.wav'),('xp','xp.wav'),('kill','kill.wav'),('chain','chain.wav'),('laser','laser-new.wav'),('boss_laser','boss-laser.wav'),('teleport','teleport.wav'),('dash','dash.wav'),('mine','mine-soft.wav'),('wave','boss-alert.wav'),('hatch','card.wav'),('ability','xp.wav'),('shield_charge','shield-charge.wav'),('shield_cast','shield-cast.wav'),('shield_hit','shield-cast.wav'),('shield_break','shield-break.wav'),('player_shield_break','shield-break.wav'),('gravity_pull','gravity-pull.wav'),('explosion','dash.wav'),('hit','hit.wav'),('level','level.wav'),('upgrade','card.wav'),('hover','card.wav'),('divine','card-rare.wav'),('boss','boss-alert.wav')]:
            try: self.sounds[key]=arcade.load_sound(ROOT/path if (ROOT/path).exists() else ':resources:sounds/'+path)
            except Exception: pass  # 오디오 장치가 없어도 게임은 동작한다.

        try:
            for sector in ('early','mid','late','boss'):
                for variant in (1,2):
                    key=f'{sector}{variant}';self.music[key]=arcade.load_sound(ROOT/f'music-{key}.wav')
            self.set_music('early1')
        except Exception: pass

        self.warm_rendering()
        if 'dash' in self.sounds:self.sounds['rush']=self.sounds['dash']
        windows_ime.install(self)

    def warm_rendering(self):
        """Pay initial font/atlas uploads during loading instead of the first fight."""
        self.scene.use();self.scene_camera.use()
        self.ctx.viewport=(0,0,*self.render_size)
        for row in METEORS:
            self.world_text.emit(row[0],-2000,-2000,10,INK,font_name=BODY_FONT,anchor_x='center')
        for value in range(100):
            self.world_text.emit(value,-2000,-2000,15 if value<30 else 20,INK,font_name=DISPLAY_FONT,anchor_x='center',bold=True)
        self.world_text.flush()
        for kind in tuple(self.light_batch.textures):self.light_batch.emit(kind,-2000,-2000,8,8,INK)
        for width in range(1,25):self.light_batch.ring(-2000,-2000,64,INK,width)
        self.light_batch.flush()
        visuals.enemy_preview(0,-2000,-2000,0,lambda *a,**k:None)
        self.body_batch.flush();self.light_batch.flush();self.ctx.finish()
        self.ctx.screen.use()

    def set_music(self,key):
        if key==self.music_key or key not in self.music:return
        if self.music_player is not None:
            try: arcade.stop_sound(self.music_player)
            except Exception: pass
        self.music_key=key
        self.music_player=self.music[key].play(volume=0 if self.muted else self.settings['master']*self.settings['music'],loop=True)

    def ensure_render_target(self):
        frame_size=display.framebuffer_size(self)
        _,_,rw,rh=display.fit(*frame_size)
        scale=.75+.25*self.settings.get('quality',1.)
        rw=max(1,round(rw*scale));rh=max(1,round(rh*scale))
        if (rw,rh)!=self.render_size:
            self.ctx.screen.use()
            self.scene.delete();self.scene_texture.delete()
            self.space.delete();self.nebula_texture.delete()
            self.render_size=(rw,rh)
            self.scene_texture=self.ctx.texture(self.render_size,components=4)
            self.scene=self.ctx.framebuffer(color_attachments=[self.scene_texture])
            self.space,self.nebula_texture=create_space(
                self.ctx,self.quad,(ROOT/'space.frag').read_text(encoding='utf-8'),rw,rh)
            self.text_cache.clear()

    def game_position(self,x,y):
        fw,fh=display.framebuffer_size(self)
        return display.unproject(x,y,self.width,self.height,fw,fh)

    def on_resize(self,width,height):
        super().on_resize(width,height)
        self.set_mouse_visible(False)
        # super().__init__ can dispatch resize before the render objects exist.
        if hasattr(self,'scene'):
            self.ensure_render_target()
            self.mouse=self.game_position(width*.5,height*.5)

    def toggle_fullscreen(self):
        state=self.state
        self.set_fullscreen(not self.fullscreen)
        self.set_mouse_visible(False)
        self.state=state;self.keys.clear()

    def on_activate(self):
        self.set_mouse_visible(False)

    def on_mouse_enter(self,x,y):
        self.set_mouse_visible(False)

    def sync_music(self):
        if self.music_player is not None:
            self.music_player.volume=0 if self.muted else self.settings['master']*self.settings['music']

    def open_settings(self):
        self.settings['discovered']=sorted(self.game.discovered);panels.save(self)
        self.pause_return=self.state;self.state='pause';self.panel_tab=0;self.panel_page=0;self.panel_cursor=0;self.panel_scroll=self.panel_scroll_target=0.;self.give_up_confirm=False;self.keys.clear()

    def confirm_give_up(self):
        self.give_up_confirm=False
        self.game.finish(False);self.state='result';self.result_page='stats';self.prepare_result();self.keys.clear();self.store.refresh();self.set_music('early1')

    def start(self):
        self.game=Game(); self.state='briefing'; self.guide_page=0; self.guide_return='play'; self.guide_from_menu=True; self.guide_snaps={}; self.result_tab=0;self.enter_pending=None;self.last_submit=-10.;self.last_commit=('',-10.); self.name='';self.student_id='';self.input_stage='id'; self.saved=False;self.result_page='stats';self.run_badges={};self.badge_orders={}
        self.game.discovered.update(self.settings.get('discovered',[]))
        self.name_composition='';self.message=''; self.run_id=str(uuid.uuid4()); self.keys.clear();self.hit_feedback=0;self.inventory_scroll=0;self.card_probability=False
        self.card_age=0.;self.card_key=None
        self.tutorial_cards_forced=False;self.tutorial_card_selected=False;self.tutorial_card_choice=-1;self.tutorial_dash_hit=False;self.tutorial_hit_total=0.
        self.game.spawn_timer=self.game.treasure_next=9999;self.game.boss_spawned=self.game.final_spawned=True
        self.game.next_xp=18;self.game.player.stats['damage']=1.5
        for x,y in ((360,470),(650,535),(930,430)):
            enemy=self.game.spawn(0,x,y);enemy.hp=enemy.max_hp=8;enemy.display_hp=enemy.observed_hp=8;enemy.speed=0
        self.guide_snap(0)

    def guide_ready(self):
        """Tutorial steps are acknowledged by the player after their live goal is met."""
        if self.guide_page==1:return bool(self.game.cards)
        if self.guide_page==2:return self.tutorial_card_choice>=0
        if self.guide_page==4:return self.tutorial_dash_hit
        return True

    def guide_next(self):
        if not self.guide_ready():return
        if self.guide_page==0:
            for enemy in self.game.enemies:enemy.speed=22
            self.guide_page=1;self.keys.clear();return
        if self.guide_page==1:
            self.guide_page=2;self.keys.clear();self.guide_snap(2);return
        if self.guide_page==2:
            selected=self.game.cards[self.tutorial_card_choice]
            self.game.apply(selected)
            # The tutorial deliberately shows that 85 shield blocks one 100-damage hit.
            self.game.player.stats['shield']=85;self.game.player.shield=85
            self.tutorial_card_selected=True;self.game.combo=3;self.game.combo_timer=999;self.game.destination=None
            self.guide_page=3;self.keys.clear();self.guide_snap(3);return
        if self.guide_page==3:
            self.guide_page=4;self.keys.clear();self.game.destination=None;self.game.player.invincible=0
            p=self.game.player;p.x=WIDTH/2;p.y=HEIGHT/2;p.vx=p.vy=0
            enemy=self.game.spawn(4,p.x,min(HEIGHT-115,p.y+180));enemy.hp=enemy.max_hp=9999;enemy.display_hp=enemy.observed_hp=9999
            enemy.speed=0;enemy.vx=enemy.vy=0;enemy.aim=(p.x,p.y);enemy.warning=.85;enemy.attack=2.6;enemy.screen_time=3;enemy.contact_damage_override=100
            self.tutorial_hit_total=p.hp+p.shield;self.tutorial_dash_hit=False
            self.guide_snap(4)
            return
        if self.guide_page<len(briefing.STEPS)-1:
            self.guide_page+=1
        else:
            discovered=set(self.game.discovered)
            self.settings['discovered']=sorted(discovered);panels.save(self)
            self.game=Game();self.game.discovered.update(discovered);self.state=self.guide_return; self.keys.clear()

    def guide_snap(self,page):
        """Remember the tutorial state at the start of a page so 이전으로 can rewind to it."""
        self.guide_snaps[page]=(copy.deepcopy(self.game),dict(
            cards_forced=self.tutorial_cards_forced,card_selected=self.tutorial_card_selected,
            card_choice=self.tutorial_card_choice,dash_hit=self.tutorial_dash_hit,
            hit_total=self.tutorial_hit_total,card_age=self.card_age))

    def guide_restore(self,page):
        snap=self.guide_snaps.get(page)
        if snap is None:return False
        game,flags=snap
        self.game=copy.deepcopy(game)
        self.tutorial_cards_forced=flags['cards_forced'];self.tutorial_card_selected=flags['card_selected']
        self.tutorial_card_choice=flags['card_choice'];self.tutorial_dash_hit=flags['dash_hit']
        self.tutorial_hit_total=flags['hit_total'];self.card_age=flags['card_age']
        self.game.destination=None;self.game.mouse=self.mouse
        return True

    def guide_back(self):
        page=self.guide_page
        if page<=0:
            self.leave_tutorial();return
        if page==2:
            # Cards are still on the table and nothing has been applied yet.
            self.tutorial_card_choice=-1;self.guide_page=1;self.keys.clear();return
        self.guide_restore(page-1)
        self.guide_page=page-1;self.keys.clear()

    def leave_tutorial(self):
        self.keys.clear();self.guide_page=0
        if self.guide_from_menu:
            self.game=Game();self.state='menu'
        else:
            self.state=self.guide_return

    def tutorial_card(self,index):
        if self.state!='briefing' or self.guide_page!=2 or not self.game.cards or not self.cards_ready():return
        if 0<=index<len(self.game.cards):
            self.tutorial_card_choice=index;self.keys.clear()

    def on_close(self):
        if self.performance.active:self.performance.stop(self)
        self.store.close()
        super().on_close()

    def submit_admin_pin(self):
        if self.admin_text=='1128':
            self.admin_state='active';self.message='';self.admin_text=''
        else:
            self.message='PIN이 올바르지 않습니다.';self.admin_text=''

    @staticmethod
    def char_width(char,size=18): return size*(1.25 if ord(char)>127 else .62)

    def editor_width(self,value,size=18):
        if not value:return 0.
        scale=self.render_size[1]/HEIGHT
        font=DISPLAY_FONT if size>=19 else BODY_FONT
        key=(value,size,self.render_size)
        if key in self.input_width_cache:return self.input_width_cache[key]
        label=arcade.Text(value,0,0,INK,size*scale,font_name=font)
        width=label.content_width/(self.render_size[0]/WIDTH)
        self.input_width_cache[key]=width
        if len(self.input_width_cache)>256:self.input_width_cache.popitem(last=False)
        return width

    def editor_index(self,x,left=360):
        for i in range(len(self.admin_text)):
            a=self.editor_width(self.admin_text[:i]);b=self.editor_width(self.admin_text[:i+1])
            if x<left+(a+b)/2:return i
        return len(self.admin_text)

    def editor_delete_selection(self):
        lo,hi=sorted((self.admin_anchor,self.admin_cursor))
        if lo!=hi:self.admin_text=self.admin_text[:lo]+self.admin_text[hi:];self.admin_cursor=self.admin_anchor=lo;return True
        return False

    def editor_insert(self,value):
        self.admin_cursor=max(0,min(len(self.admin_text),self.admin_cursor))
        self.admin_anchor=max(0,min(len(self.admin_text),self.admin_anchor))
        self.editor_delete_selection();room=max(0,24-len(self.admin_text))
        value=value[:room];i=self.admin_cursor
        self.admin_text=self.admin_text[:i]+value+self.admin_text[i:]
        self.admin_cursor=i+len(value);self.admin_anchor=self.admin_cursor

    @staticmethod
    def hangul_parts(char):
        if len(char)!=1:return None
        code=ord(char)
        if 0xAC00<=code<=0xD7A3:
            value=code-0xAC00;return value//588,(value%588)//28,value%28
        return None

    @staticmethod
    def jamo_initial(char):
        initials='ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ'
        return initials.find(char) if len(char)==1 else -1

    def replace_hangul_composition(self,value,target='admin'):
        """Replace Korean IME progression (e.g. ㄱ→기→김) instead of appending it."""
        previous=self.last_hangul
        replace=False
        new_parts=self.hangul_parts(value);old_parts=self.hangul_parts(previous)
        if previous and self.clock-self.last_hangul_time<1.5:
            if len(value)>1 or len(previous)>1:
                common=0
                for a,b in zip(previous,value):
                    if a!=b:break
                    common+=1
                replace=bool(value.startswith(previous) or previous.startswith(value) or common)
            elif new_parts:
                initial=self.jamo_initial(previous)
                replace=(initial==new_parts[0]) if initial>=0 else bool(old_parts and previous!=value and old_parts[:2]==new_parts[:2])
        self.last_hangul=value;self.last_hangul_time=self.clock
        if target=='admin':
            left=self.admin_text[:self.admin_cursor];right=self.admin_text[self.admin_cursor:]
            if replace and left.endswith(previous):
                left=left[:-len(previous)]+value;self.admin_text=(left+right)[:24];self.admin_cursor=len(left);self.admin_anchor=self.admin_cursor
            else:self.editor_insert(value)
        else:
            if replace and self.name.endswith(previous):self.name=(self.name[:-len(previous)]+value)[:12]
            else:self.name=(self.name+value)[:12]

    def save(self):
        if self.saved: return
        try:
            tiers=[BY_ID[k].tier for k in self.game.owned if k in BY_ID]
            participant=(self.student_id+' '+self.name.strip()).strip()
            self.badge_orders=assign_red_orders(self.run_badges,self.rows,participant)
            metrics=run_metrics(self.game)
            for key in ('score','elapsed','level','kills','damage'):metrics.pop(key,None)  # meta에서 따로 넣는 값과 중복되면 TypeError
            meta=dict(level=self.game.level,started_at=self.game.started_at,ended_at=self.game.ended_at,
                damage=int(self.game.total_damage),kills=self.game.kills,healed=int(self.game.healed),
                legendary=sum(t==4 for t in tiers),mythic=sum(t==5 for t in tiers),divine=sum(t==6 for t in tiers),
                **metrics,badges=self.run_badges,badge_orders=self.badge_orders)
            self.rows=self.store.save(participant,self.game.score,self.game.elapsed,self.run_id,meta)
            rank=next(i+1 for i,r in enumerate(self.rows) if r['id']==self.run_id)
            self.message=f'기록 저장 완료 · 현재 {rank}위'; self.saved=True;self.result_page='stats'
        except OSError: self.message='저장 실패: 폴더 쓰기 권한 확인 후 Enter로 재시도'
        except Exception as error:
            # 예외가 조용히 사라지면 Enter가 먹통처럼 보이므로 화면에 알리고 원인을 파일에 남긴다.
            import traceback
            self.message=f'저장 중 오류({type(error).__name__}) · Enter로 다시 시도'
            try:(ROOT/'save-error.txt').write_text(traceback.format_exc(),encoding='utf-8')
            except OSError:pass

    def prepare_result(self):
        self.run_badges=evaluate(run_metrics(self.game));self.badge_orders={};self.result_tab=0

    def result_action(self):
        """결과 화면의 ENTER/버튼 공용 처리. 이름 칸은 입력값 그대로 두고 학번은 저장할 때만 합친다."""
        if self.clock-self.last_submit<.25:return  # IME가 ENTER를 두 번 전달해도 한 번만 처리
        self.last_submit=self.clock
        if self.result_page=='stats':
            if self.saved:self.state='menu'
            else:self.result_page='identity';self.message=''
        elif self.saved:self.result_page='stats'
        elif self.input_stage=='id':
            if len(self.student_id)==5:self.input_stage='name';self.message=''
            else:self.message='학번은 숫자 5자리로 입력해주세요.'
        elif self.name.strip():self.save()
        else:self.message='이름을 입력해주세요.'

    def on_update(self,dt):
        self.performance.begin_update()
        self.clock+=dt
        if self.enter_pending is not None:
            if self.state!='result':self.enter_pending=None
            elif not self.name_composition:self.enter_pending=None;self.result_action()
            elif self.clock-self.enter_pending>.4:
                # 조합 상태가 풀리지 않으면 화면에 보이던 글자를 확정하고 진행한다.
                self.name=(self.name+self.name_composition)[:12];self.name_composition='';self.enter_pending=None;self.result_action()
        if self.state=='ranking' and self.admin_state=='edit' and arcade.key.BACKSPACE in self.keys:
            self.backspace_hold+=dt
            if self.backspace_hold>.38:
                count=max(1,int((self.backspace_hold-.38)/.045))
                for _ in range(count):
                    if not self.editor_delete_selection() and self.admin_cursor>0:
                        i=self.admin_cursor;self.admin_text=self.admin_text[:i-1]+self.admin_text[i:];self.admin_cursor-=1;self.admin_anchor=self.admin_cursor
                self.backspace_hold-=count*.045
        else:self.backspace_hold=0.
        if self.store.enabled and self.state in ('ranking','result'):
            if getattr(self,'score_version',-1)!=self.store.version:
                self.score_version=self.store.version
                self.rows=self.store.load()
        if self.state=='pause':
            self.panel_scroll+=(self.panel_scroll_target-self.panel_scroll)*(1-math.exp(-dt*18))
        if self.state=='briefing' and self.guide_page in (0,1,2,4):
            k=self.keys;native_x,native_y=windows_ime.movement_state()
            locked=self.guide_page in (2,4)
            mx=0 if locked else int(native_x>0 or arcade.key.D in k or arcade.key.RIGHT in k)-int(native_x<0 or arcade.key.A in k or arcade.key.LEFT in k)
            my=0 if locked else int(native_y>0 or arcade.key.W in k or arcade.key.UP in k)-int(native_y<0 or arcade.key.S in k or arcade.key.DOWN in k)
            if self.guide_page==4:
                p=self.game.player;p.x=WIDTH/2;p.y=HEIGHT/2;p.vx=p.vy=0.;self.game.destination=None
            self.game.mouse=self.mouse;self.game.update(dt,mx,my,self.guide_page==1)
            if self.guide_page==4:
                p=self.game.player;p.x=WIDTH/2;p.y=HEIGHT/2;p.vx=p.vy=0.;self.game.destination=None
            if self.guide_page==1 and self.game.combo:self.game.combo_timer=999
            if self.guide_page in (1,2) and self.game.cards:
                if not self.tutorial_cards_forced:
                    tiers=self.game.rng.sample(range(4),2)
                    self.game.cards=[BY_ID['shield_4'],BY_ID[f'shield_{tiers[0]}'],BY_ID[f'shield_{tiers[1]}']]
                    self.game.rng.shuffle(self.game.cards);self.tutorial_cards_forced=True;self.card_age=0
                self.card_age+=dt*self.settings['animation']
            if self.guide_page==4 and self.game.player.hp+self.game.player.shield<self.tutorial_hit_total:
                self.tutorial_dash_hit=True
        elif self.state=='briefing' and self.guide_page==5:
            self.game.combo_break=max(0,self.game.combo_break-dt);self.hit_feedback=max(0,self.hit_feedback-dt)
        if self.state=='play': self.hit_feedback=max(0,self.hit_feedback-dt)
        g=self.game if self.state=='play' else None
        if g and g.dying:
            dx,dy=g.death_pos[0]-WIDTH/2,g.death_pos[1]-HEIGHT/2
            target=(dx/WIDTH*.55,dy/HEIGHT*.55)
            blend=1-math.exp(-dt*1.6)
        elif g:
            target=((g.player.x-WIDTH/2)/WIDTH,(g.player.y-HEIGHT/2)/HEIGHT)
            blend=1-math.exp(-dt*4)
        else:
            target=self.camera; blend=0
        if blend: self.camera=tuple(a+(b-a)*blend for a,b in zip(self.camera,target))
        if self.state=='play':
            card_key=(self.game.level,tuple(c.id for c in self.game.cards)) if self.game.cards else None
            if card_key!=self.card_key:
                self.card_age=0; self.revealed=0; self.card_key=card_key; self.card_probability=False
                self.manual_reveals=[None,None,None]
            self.card_age+=dt*self.settings['animation']
            if self.game.cards:
                delay=.3
                count=max(0,min(3,int((self.card_age-delay)/.55)+1)) if self.card_age>=delay else 0
                if not self.game.luck_roulette and count>self.revealed:
                    self.game.events.append('divine' if self.game.cards[count-1].tier>=5 else 'upgrade')
                    self.revealed=count
                hover=-1
                if not self.card_probability and self.cards_ready():
                    for i in range(3):
                        if 155+i*325<=self.mouse[0]<=445+i*325 and 220<=self.mouse[1]<=465:
                            hover=i;break
                if hover!=self.hovered_card:
                    if hover>=0:self.game.events.append('hover')
                    self.hovered_card=hover
                for i in range(3):
                    target=1.0 if i==hover else 0.0
                    self.card_hover_scale[i]+=(target-self.card_hover_scale[i])*(1-math.exp(-dt*15))
            else:
                self.hovered_card=-1; self.card_hover_scale=[0.,0.,0.]
            k=self.keys
            native_x,native_y=windows_ime.movement_state()
            mx=int(native_x>0 or arcade.key.D in k or arcade.key.RIGHT in k)-int(native_x<0 or arcade.key.A in k or arcade.key.LEFT in k)
            my=int(native_y>0 or arcade.key.W in k or arcade.key.UP in k)-int(native_y<0 or arcade.key.S in k or arcade.key.DOWN in k)
            self.game.mouse=self.mouse
            self.game.update(dt,mx,my,True)
            final_boss=any(e.kind==14 for e in self.game.enemies)
            mid_boss=any(e.kind==13 for e in self.game.enemies)
            if final_boss:music_key='boss2'
            elif mid_boss:music_key='boss1'
            else:
                sector='late' if self.game.elapsed>=240 else ('mid' if self.game.elapsed>=90 else 'early')
                music_key=sector+str(1+(int(self.game.elapsed/60)%2))
            self.set_music(music_key)
            if self.game.over:self.state='result';self.result_page='stats';self.prepare_result();self.keys.clear();self.store.refresh();self.set_music('early1')
        if 'hit' in self.game.events: self.hit_feedback=.45
        for event in set(self.game.events):
            if not self.muted and event in self.sounds and self.clock-self.sound_time.get(event,-10)>.12:
                category='draw' if event in ('upgrade','divine','hover') else ('enemy' if event in ('laser','boss_laser','teleport','dash','mine','wave','hatch','shield_charge','shield_cast','shield_break','gravity_pull','explosion') else ('hit' if event in ('shield_hit','player_shield_break') else ('level' if event=='level' else event)))
                gain={'shoot':.70,'enemy':.72,'enemy_shoot':.62,'sniper':.34,'xp':.78,'kill':.90,'chain':.52,'hit':.82,'draw':.72,'level':.76,'boss':.85,
                    'mine':.20,'shield_charge':.28,'shield_cast':.34,'shield_hit':.24,'shield_break':.30,'player_shield_break':.38,'gravity_pull':.22}.get(event,{'enemy':.55}.get(category,.75))
                try: arcade.play_sound(self.sounds[event],volume=min(1,self.settings['master']*self.settings.get(category,.5)*gain))
                except Exception: pass
                self.sound_time[event]=self.clock
        self.game.events.clear()
        self.performance.end_update(dt)
        if self.performance_message_time>0:self.performance_message_time=max(0,self.performance_message_time-dt)

    def on_deactivate(self):
        self.keys.clear()
        if self.state=='play': self.open_settings()

    def on_key_press(self,key,modifiers):
        if key==arcade.key.F3:
            status,path=self.performance.toggle(self)
            self.performance_message=('성능 측정 시작 · 다시 F3을 누르면 저장' if status=='started' else f'저장: performance-reports / {path.name}')
            self.performance_message_time=5.;return
        if key in (arcade.key.LSHIFT,arcade.key.RSHIFT):self.last_shift_time=self.clock
        if (self.admin_composition and self.state=='ranking' and self.admin_state=='edit') or (self.name_composition and self.state=='result' and self.result_page=='identity' and self.input_stage=='name'):
            if key in (arcade.key.BACKSPACE,arcade.key.DELETE,arcade.key.LEFT,arcade.key.RIGHT,arcade.key.ENTER,arcade.key.NUM_ENTER):
                # 한글 조합이 끝나기 전에 ENTER가 먼저 오면 버리지 않고, 조합 확정 직후에 처리한다.
                if key in (arcade.key.ENTER,arcade.key.NUM_ENTER) and self.state=='result':self.enter_pending=self.clock
                return
        if self.state=='ranking' and self.admin_state in ('pin','edit','delete'):
            number_row=(arcade.key.KEY_0,arcade.key.KEY_1,arcade.key.KEY_2,arcade.key.KEY_3,arcade.key.KEY_4,arcade.key.KEY_5,arcade.key.KEY_6,arcade.key.KEY_7,arcade.key.KEY_8,arcade.key.KEY_9)
            number_pad=(arcade.key.NUM_0,arcade.key.NUM_1,arcade.key.NUM_2,arcade.key.NUM_3,arcade.key.NUM_4,arcade.key.NUM_5,arcade.key.NUM_6,arcade.key.NUM_7,arcade.key.NUM_8,arcade.key.NUM_9)
            if self.admin_state=='pin' and key in number_row+number_pad:
                self.admin_text+=str((number_row+number_pad).index(key)%10)
                self.admin_text=self.admin_text[:4]
                return
            if key==arcade.key.ESCAPE:self.admin_state='';self.admin_text='';self.admin_composition=''
            elif self.admin_state=='edit' and key==arcade.key.A and modifiers&arcade.key.MOD_CTRL:self.admin_anchor=0;self.admin_cursor=len(self.admin_text)
            elif self.admin_state=='edit' and key in (arcade.key.LEFT,arcade.key.RIGHT,arcade.key.HOME,arcade.key.END):
                if key==arcade.key.LEFT:self.admin_cursor=max(0,self.admin_cursor-1)
                elif key==arcade.key.RIGHT:self.admin_cursor=min(len(self.admin_text),self.admin_cursor+1)
                elif key==arcade.key.HOME:self.admin_cursor=0
                else:self.admin_cursor=len(self.admin_text)
                if not modifiers&arcade.key.MOD_SHIFT:self.admin_anchor=self.admin_cursor
            elif key==arcade.key.BACKSPACE:
                if self.admin_state=='edit':
                    if not self.editor_delete_selection() and self.admin_cursor>0:
                        i=self.admin_cursor;self.admin_text=self.admin_text[:i-1]+self.admin_text[i:];self.admin_cursor-=1;self.admin_anchor=self.admin_cursor
                else:self.admin_text=self.admin_text[:-1]
                self.keys.add(key)
            elif self.admin_state=='edit' and key==arcade.key.DELETE:
                if not self.editor_delete_selection() and self.admin_cursor<len(self.admin_text):
                    i=self.admin_cursor;self.admin_text=self.admin_text[:i]+self.admin_text[i+1:]
            elif key in (arcade.key.ENTER,arcade.key.NUM_ENTER):
                if self.admin_state=='pin':self.submit_admin_pin()
                elif self.admin_row:
                    try:
                        self.store.admin_update(self.admin_row,self.admin_text,False) if self.admin_state=='edit' else self.store.admin_update(self.admin_row,delete=True)
                        self.rows=self.store.load();self.admin_state='active';self.message=''
                    except Exception as exc:
                        self.message=f'관리자 변경 실패: {str(exc)[:80]}'
                        return
                    self.admin_text='';self.admin_row=None
            return
        if self.state=='pause' and self.give_up_confirm:
            if key in (arcade.key.Q,arcade.key.ENTER):self.confirm_give_up()
            elif key==arcade.key.ESCAPE:self.give_up_confirm=False;self.keys.clear()
            return
        if key==arcade.key.F11:
            self.toggle_fullscreen();return
        self.keys.add(key)
        if key==arcade.key.M: self.muted=not self.muted;self.sync_music()
        if self.state=='briefing':
            if self.guide_page==2 and key in (arcade.key.KEY_1,arcade.key.KEY_2,arcade.key.KEY_3):self.tutorial_card((arcade.key.KEY_1,arcade.key.KEY_2,arcade.key.KEY_3).index(key))
            elif key==arcade.key.ENTER or (key==arcade.key.RIGHT and self.guide_page>=2): self.guide_next()
            elif key==arcade.key.LEFT and self.guide_page>=2: self.guide_back()
            elif key==arcade.key.ESCAPE:
                if self.guide_page==5:
                    self.open_settings();self.panel_tab=4
                else:self.keys.discard(key)
        elif key==arcade.key.H and self.state in ('play','pause'):
            self.guide_return=self.state; self.guide_from_menu=False; self.guide_snaps={}; self.state='briefing'; self.guide_page=0; self.keys.clear()
        elif self.state=='menu':
            if key==arcade.key.ENTER: self.start()
            elif key==arcade.key.R: self.rows=self.store.load(); self.state='ranking'
            elif key==arcade.key.ESCAPE: self.open_settings()
        elif self.state=='play':
            if key==arcade.key.ESCAPE: self.open_settings()
            elif self.game.cards and not self.game.chest_draw and key==arcade.key.P: self.card_probability=not self.card_probability;self.keys.clear()
            elif self.game.cards and key in (arcade.key.KEY_1,arcade.key.KEY_2,arcade.key.KEY_3) and not self.card_probability:
                index=(arcade.key.KEY_1,arcade.key.KEY_2,arcade.key.KEY_3).index(key)
                self.card_action(index)
        elif self.state=='pause':
            if self.give_up_confirm:
                if key in (arcade.key.Q,arcade.key.ENTER):self.confirm_give_up()
                elif key==arcade.key.ESCAPE:self.give_up_confirm=False;self.keys.clear()
            elif key in (arcade.key.ESCAPE,arcade.key.ENTER): self.state=self.pause_return; self.keys.clear();panels.save(self)
            elif key==arcade.key.Q and self.pause_return=='play':self.give_up_confirm=True;self.keys.clear()
        elif self.state=='result':
            if key in (arcade.key.ENTER,arcade.key.NUM_ENTER):self.result_action()
            elif key in (arcade.key.TAB,arcade.key.LEFT,arcade.key.RIGHT) and self.result_page=='stats':self.result_tab=1-self.result_tab
            elif key==arcade.key.BACKSPACE and not self.saved:
                if self.input_stage=='id':self.student_id=self.student_id[:-1]
                else:self.name=self.name[:-1]
        elif self.state=='ranking':
            if self.rank_detail is not None:
                if key in (arcade.key.ESCAPE,arcade.key.ENTER):self.rank_detail=None
                elif key in (arcade.key.TAB,arcade.key.LEFT,arcade.key.RIGHT):self.rank_detail_tab=1-self.rank_detail_tab
                return
            shifted=bool(modifiers&arcade.key.MOD_SHIFT or arcade.key.LSHIFT in self.keys or arcade.key.RSHIFT in self.keys)
            if key==arcade.key.E and shifted:self.admin_state='pin';self.admin_text='';self.admin_composition=''
            if key in (arcade.key.ESCAPE,arcade.key.ENTER): self.state='menu';self.admin_state='';self.admin_text='';self.admin_row=None;self.set_music('early1')
            elif key in (arcade.key.KEY_1,arcade.key.KEY_2,arcade.key.KEY_3,arcade.key.KEY_4): self.rank_tab=(arcade.key.KEY_1,arcade.key.KEY_2,arcade.key.KEY_3,arcade.key.KEY_4).index(key);self.rank_scroll=0

    def on_key_release(self,key,modifiers): self.keys.discard(key)

    def on_text(self,value):
        # Korean IME reports the physical E key as ㄷ/ㄸ. Detect it while either
        # Shift key is held so Caps Lock and the active input language do not matter.
        if self.state=='ranking' and not self.admin_state and value in ('e','E','ㄷ','ㄸ') and (arcade.key.LSHIFT in self.keys or arcade.key.RSHIFT in self.keys or self.clock-self.last_shift_time<1):
            self.admin_state='pin';self.admin_text='';self.admin_composition='';return
        if self.state=='ranking' and self.admin_state in ('pin','edit'):
            if self.admin_state=='pin' and not self.admin_text and value.lower()=='e':return
            # Normal number keys already arrived through on_key_press. Keep this
            # path for pasted PINs and text input used by the name editor.
            if self.admin_state=='pin' and len(value)==1 and value.isdigit():return
            allowed=''.join(c for c in value if c.isdigit()) if self.admin_state=='pin' else ''.join(c for c in value if c.isprintable())
            if self.admin_state=='pin':self.admin_text=(self.admin_text+allowed)[:4]
            else:self.editor_insert(allowed)
            self.admin_composition='';return
        if self.state=='result' and self.result_page=='identity' and not self.saved:
            if self.input_stage=='id':self.student_id+=''.join(c for c in value if c.isdigit())[:max(0,5-len(self.student_id))]
            else:
                allowed=''.join(c for c in value if c.isprintable())
                last,when=self.last_commit
                if allowed and allowed==last and self.clock-when<(.3 if len(allowed)>1 else .05):
                    self.name_composition='';return  # 같은 확정 문자열이 연달아 두 번 전달된 경우
                self.last_commit=(allowed,self.clock)
                self.name+=allowed[:max(0,12-len(self.name))]
                self.name_composition=''

    def on_text_edit(self,value,start,end):
        self.set_preedit(value)

    def set_preedit(self,value):
        if self.state=='ranking' and self.admin_state=='edit':
            if value and not self.admin_composition:self.editor_delete_selection()
            self.admin_composition=value
        elif self.state=='result' and self.input_stage=='name':self.name_composition=value

    def on_mouse_press(self,x,y,button,modifiers):
        x,y=self.game_position(x,y)
        if not (0<=x<=WIDTH and 0<=y<=HEIGHT): return
        if button not in (arcade.MOUSE_BUTTON_LEFT,arcade.MOUSE_BUTTON_RIGHT): return
        if button==arcade.MOUSE_BUTTON_RIGHT and not (self.state=='ranking' or (self.state=='play' and self.game.cards)):return
        if button==arcade.MOUSE_BUTTON_LEFT:self.keys.add(-1)
        if self.state=='ranking' and button==arcade.MOUSE_BUTTON_LEFT and self.admin_state=='pin':
            for digit,(bx,by) in enumerate(((490,400),(600,400),(710,400),(490,325),(600,325),(710,325),(490,250),(600,250),(710,250),(600,175)),1):
                value=0 if digit==10 else digit
                if bx<=x<=bx+80 and by<=y<=by+58:self.admin_text=(self.admin_text+str(value))[:4];return
            if 490<=x<=570 and 175<=y<=233:self.admin_text=self.admin_text[:-1];return
            if 710<=x<=790 and 175<=y<=233:self.submit_admin_pin();return
            return
        if self.state=='ranking' and button==arcade.MOUSE_BUTTON_LEFT and self.rank_detail is not None:
            if 470<=x<=630 and 92<=y<=132:self.rank_detail_tab=0
            elif 650<=x<=810 and 92<=y<=132:self.rank_detail_tab=1
            elif 1050<=x<=1185 and 92<=y<=142:self.rank_detail=None
            return
        if self.state=='ranking' and button==arcade.MOUSE_BUTTON_LEFT and self.admin_state=='edit' and 340<=x<=940 and 30<=y<=74:
            self.admin_cursor=self.editor_index(x);self.admin_anchor=self.admin_cursor;self.admin_drag=True;return
        if self.state=='pause': panels.click(self,x,y)
        elif self.state=='briefing':
            hit=briefing.hit(x,y)
            if hit=='next':self.guide_next()
            elif hit=='prev':self.guide_back()
            elif self.guide_page==2 and self.game.cards:
                for i in range(3):
                    if 155+i*325<x<445+i*325 and 220<y<465:self.tutorial_card(i);break
            elif self.guide_page in (0,1):
                self.game.destination=(max(18,min(WIDTH-18,x)),max(24,min(HEIGHT-95,y)))
        elif self.state=='menu':
            if 465<x<815 and 195<y<253: self.start()
            elif 465<x<815 and 117<y<173: self.rows=self.store.load(); self.state='ranking'
        elif self.state=='play' and self.game.cards:
            if button==arcade.MOUSE_BUTTON_RIGHT:
                for i in range(len(self.game.cards)):
                    if 155+i*325<x<445+i*325 and 220<y<465:
                        if self.game.reroll_card(i):self.card_age=0;self.manual_reveals=[None,None,None]
                        return
            if self.game.chest_draw and self.game.chest_selected>=0 and self.game.chest_reveal_timer>=1.55 and 465<x<815 and 105<y<163:
                self.game.confirm_chest_card();self.keys.clear();return
            if not self.game.chest_draw and 465<x<815 and 105<y<163:
                self.card_probability=not self.card_probability;self.keys.clear();return
            if self.card_probability:return
            for i,u in enumerate(self.game.cards):
                if 155+i*325<x<445+i*325 and 220<y<465:
                    self.card_action(i);break
        elif self.state=='play':
            if any(rx<=x<=rx+rw and ry<=y<=ry+rh for rx,ry,rw,rh,*_ in self.inventory_hits): return
            self.game.destination=(max(18,min(WIDTH-18,x)),max(24,min(HEIGHT-95,y)))
        elif self.state=='result' and self.result_page=='stats' and any(tx<=x<=tx+tw and ty<=y<=ty+th for tx,ty,tw,th in RESULT_TABS):
            self.result_tab=next(i for i,(tx,ty,tw,th) in enumerate(RESULT_TABS) if tx<=x<=tx+tw and ty<=y<=ty+th)
        elif self.state=='result' and 465<x<815 and ((82<y<140) if self.result_page=='stats' else (142<y<200)):
            self.result_action()
        elif self.state=='ranking' and 577<y<617:
            for i in range(4):
                if 300+i*170<x<460+i*170:self.rank_tab=i;self.rank_scroll=0;break
        elif self.state=='ranking' and self.rank_tab==3 and 493<y<557:
            row=0 if y>=525 else 1
            for col in range(6):
                if 88+col*184<=x<=264+col*184:
                    self.rank_badge_index=row*6+col;self.rank_scroll=0;break
        elif self.state=='ranking' and not self.admin_state:
            ranked=self.ranking_rows();limit=8 if self.rank_tab==3 else 10
            start_y=425 if self.rank_tab==3 else 489
            for visible,row in enumerate(ranked[self.rank_scroll:self.rank_scroll+limit]):
                row_y=start_y-visible*41
                if 75<=x<=1200 and row_y-12<=y<=row_y+31:self.rank_detail=row;self.rank_detail_tab=0;break
        elif self.state=='ranking' and self.admin_state=='active':
            ranked=self.ranking_rows();selected=None
            for visible,row in enumerate(ranked[self.rank_scroll:self.rank_scroll+10]):
                row_y=489-visible*41
                if 75<=x<=1200 and row_y-12<=y<=row_y+31:selected=row;break
            if selected is not None:
                self.admin_row=selected
                if button==arcade.MOUSE_BUTTON_RIGHT:self.admin_state='delete';self.admin_text=''
                else:
                    self.admin_state='edit';self.admin_text=self.admin_row['name'];self.admin_cursor=self.admin_anchor=len(self.admin_text);self.admin_composition='';self.last_hangul=''

    def on_mouse_release(self,x,y,button,modifiers):
        self.keys.discard(-1)
        self.catalog_drag=False
        self.admin_drag=False
        if self.slider is not None: self.slider=None;panels.save(self)

    def on_mouse_motion(self,x,y,dx,dy):
        self.mouse=self.game_position(x,y)
        if -1 in self.keys and self.state in ('play','briefing') and (self.state=='play' or self.guide_page in (0,1)):
            px,py=self.mouse
            self.game.destination=(max(18,min(WIDTH-18,px)),max(24,min(HEIGHT-95,py)))

    def on_mouse_drag(self,x,y,dx,dy,buttons,modifiers):
        if self.state=='pause' and self.give_up_confirm:return
        x,y=self.game_position(x,y)
        self.mouse=(x,y)
        if self.state=='ranking' and self.admin_state=='edit' and self.admin_drag:
            self.admin_cursor=self.editor_index(x);return
        if self.state=='pause': panels.drag(self,x,y)
        elif buttons&arcade.MOUSE_BUTTON_LEFT and self.state in ('play','briefing') and (self.state=='play' or self.guide_page in (0,1)):
            self.game.destination=(max(18,min(WIDTH-18,x)),max(24,min(HEIGHT-95,y)))

    def on_mouse_scroll(self,x,y,scroll_x,scroll_y):
        if self.state=='pause' and self.give_up_confirm:return
        x,y=self.game_position(x,y)
        if self.state=='ranking' and self.rank_detail is None:
            limit=8 if self.rank_tab==3 else 10
            self.rank_scroll=max(0,min(max(0,len(self.rows)-limit),self.rank_scroll-int(scroll_y)))
        elif self.state=='play' and x>1010 and y<275:
            self.inventory_scroll=max(0,min(max(0,len(self.game.owned)-10),self.inventory_scroll-int(scroll_y)))
        elif self.state=='pause' and self.panel_tab>0:
            total=len(panels.entries(self))
            self.panel_scroll_target=max(0,min(max(0,total-11),self.panel_scroll_target-scroll_y*2.6))

    def card_reveal_age(self,index):
        if self.game.chest_draw:
            if self.game.special_draw:return self.card_age-.35-index*.22
            if self.game.chest_selected<0:return -1
            elapsed=self.game.chest_reveal_timer
            if index==self.game.chest_selected:return -1 if elapsed<.4 else elapsed-.4
            return -1 if elapsed<1.4 else elapsed-1.4
        if self.game.luck_roulette:
            started=self.manual_reveals[index]
            return -1 if started is None else self.card_age-started
        return self.card_age-.3-index*.55

    def cards_ready(self):
        if self.game.chest_draw:
            return all(self.card_reveal_age(i)>=1.0 for i in range(len(self.game.cards))) if self.game.special_draw else self.game.chest_selected<0
        return bool(self.game.cards) and all(self.card_reveal_age(i)>=1.35 for i in range(len(self.game.cards)))

    def card_action(self,index):
        if not 0<=index<len(self.game.cards):return
        if self.game.chest_draw:
            if self.game.special_draw and not self.cards_ready():return
            self.game.choose_chest_card(index)
        elif self.game.luck_roulette and self.manual_reveals[index] is None:
            self.manual_reveals[index]=self.card_age
            self.game.events.append('divine' if self.game.cards[index].tier>=5 else 'upgrade')
        elif self.cards_ready():
            self.game.apply(self.game.cards[index])
        self.keys.clear()

    def ranking_rows(self):
        sorters=(lambda r:(-r['score'],r['time'],r.get('date','')),lambda r:(-r['time'],-r['score'],r.get('date','')),lambda r:(-r.get('level',0),-r['score'],r['time']))
        if self.rank_tab<3:return sorted(self.rows,key=sorters[self.rank_tab])
        badge=BADGES[self.rank_badge_index]
        def badge_key(row):
            tiers=self.row_badges(row);tier=tiers.get(badge.id,0);value=self.row_metric(row,badge)
            metric=(float('inf') if value is None else value) if badge.lower_is_better else -(value or 0)
            return (-tier,metric,row.get('date',''))
        return sorted(self.rows,key=badge_key)

    @staticmethod
    def row_metric(row,badge):
        aliases={'elapsed':'time','damage':'damage'}
        return row.get(aliases.get(badge.metric,badge.metric))

    def row_badges(self,row):
        stored=row.get('badges') or {}
        if stored:return stored
        metrics={badge.metric:self.row_metric(row,badge) for badge in BADGES}
        return evaluate(metrics)

    def row_has_special(self,row):
        return any(tier>=5 for tier in self.row_badges(row).values())

    def button(self,label,x,y,w=350,enabled=True,font_size=17,h=58):
        hover=x<=self.mouse[0]<=x+w and y<=self.mouse[1]<=y+h
        active=enabled and hover
        fill=(25,69,88) if active else ((12,35,53) if enabled else (12,20,32))
        color=CYAN if enabled else (72,94,112)
        box(x,y,w,h,fill);box(x,y,w,2,color);box(x,y+h-2,w,2,(*color,150))
        if active:arcade.draw_lbwh_rectangle_outline(x-3,y-3,w+6,h+6,CYAN,2)
        text(('[  ' if active else '')+label+('  ]' if active else ''),x+w/2,y+h*.33,font_size,color if enabled else (100,118,135),anchor_x='center')

    def draw_badge(self,badge,tier,value,x,y,order=None):
        """Compact flat badge. Locked badges remain readable in graphite gray."""
        shown_tier=5 if tier>=5 else tier;color=TIER_COLORS[shown_tier]
        locked=tier==0;fill=(23,28,38) if locked else (11,23,38)
        box(x,y,260,102,(8,16,28,235));arcade.draw_lbwh_rectangle_outline(x,y,260,102,(62,70,84) if locked else (*color,220),2)
        cx,cy=x+49,y+57
        sprite_column=5 if tier>=5 else max(0,min(4,tier))
        texture_list=self.badge_textures.get(badge.id,())
        if len(texture_list)>sprite_column:
            texture=texture_list[sprite_column];aspect=texture.width/max(1,texture.height)
            height=86;width=min(105,height*aspect)
            arcade.draw_texture_rect(texture,arcade.XYWH(cx,cy,width,height))
            if tier>=5 and order:text(f'#{order}',cx,cy-34,9,(255,235,245),anchor_x='center',bold=True)
        else:
            arcade.draw_circle_filled(cx,cy,31,fill);arcade.draw_circle_outline(cx,cy,31,color if not locked else (92,101,116),3)
            glyph={'score':'★','survival':'◷','kills':'◆','damage':'✦','combo':'×','mid_speed':'M','final_speed':'F','rush':'»','chests':'▣','cards':'◇','powers':'⚡','level':'↑'}[badge.id]
            text(glyph,cx,cy-9,22,(112,121,135) if locked else color,anchor_x='center',bold=True)
        # High-rarity art is wide: keep a clear text gutter to the right.
        text(badge.name,x+116,y+70,14,(143,151,164) if locked else INK,bold=True)
        text(format_value(badge,value),x+116,y+45,13,(105,115,130) if locked else color)
        label=('미획득 · '+next_requirement(badge,0)) if locked else ('' if tier>=5 else TIER_NAMES[tier]+' · '+next_requirement(badge,tier))
        if label:text(label,x+116,y+19,10,(110,119,133) if locked else color)

    def draw_badge_requirement_popup(self,badge):
        """Shared hover panel for rank-board badge category buttons."""
        mx,my=self.mouse;x=mx+18 if mx+18+430<=1170 else mx-448
        y=my+18 if my+18+172<=565 else my-190
        x=max(65,min(740,x));y=max(145,min(390,y))
        box(x,y,430,196,(5,15,29,250));arcade.draw_lbwh_rectangle_outline(x,y,430,196,CYAN,2)
        text(badge.name+' · 등급 조건',x+16,y+164,16,INK,bold=True)
        text(badge.description,x+16,y+139,11,MUTED,width=398)
        for index,need in enumerate(badge.thresholds):
            condition=f'{need:g}초 이내' if badge.lower_is_better else f'{need:,} 이상'
            text(f'{TIER_NAMES[index+1]}  {condition}',x+18+(index%2)*200,y+91-(index//2)*30,13,TIER_COLORS[index+1])

    @staticmethod
    def stat_time(seconds):
        if seconds is None:return '미달성'
        minutes,rest=divmod(float(seconds),60)
        return f'{int(minutes)}분 {rest:04.1f}초' if minutes else f'{rest:.1f}초'

    def result_stat_groups(self,g):
        """결과 화면 상세 통계. 값은 모두 이번 판의 Game 카운터에서 읽는다."""
        p=g.player;el=max(g.elapsed,.001);n=lambda v:f'{int(round(v)):,}'
        tier_counts={}
        for key,count in g.owned.items():
            card=BY_ID.get(key)
            if card:tier_counts[card.tier]=tier_counts.get(card.tier,0)+count
        top_kind=max(g.kills_by_kind.items(),key=lambda kv:kv[1],default=None)
        top_text=f'{METEORS[top_kind[0]][0]} ×{top_kind[1]:,}' if top_kind else '-'
        earned=sum(1 for v in self.run_badges.values() if v>0);diamonds=sum(1 for v in self.run_badges.values() if v>=4)
        return (
            ('전투 기록',[('결과','임무 완료' if g.won else '신호 소실'),('최종 점수',n(g.score)),('생존 시간',self.stat_time(g.elapsed)),
                ('도달 레벨',str(g.level)),('처치한 운석',n(g.kills)),('총 피해량',n(g.total_damage)),
                ('초당 피해',n(g.total_damage/el)),('발사한 탄환',n(g.shots_fired)),('최고 콤보',n(g.max_combo))]),
            ('생존 기록',[('받은 피해',n(g.damage_taken)),('쉴드가 막은 피해',n(g.shield_absorbed)),('피격 횟수',n(g.hits_taken)),
                ('위상 방어',n(g.phase_blocks)),('콤보 끊김',n(g.combo_breaks)),('회복량',n(g.healed)),
                ('최대 체력',n(p.max_hp)),('쉴드 능력치',n(p.stats.get('shield',0)))]),
            ('성장 기록',[('획득 경험치',n(g.xp_gained)),('수집한 오브',n(g.orbs_collected)),('선택한 카드',n(sum(g.owned.values()))),
                ('카드 종류',n(len(g.owned))),('고등급 카드',n(g.high_cards)),
                *[(RARITIES[t]+' 카드',n(tier_counts.get(t,0))) for t in (4,5,6)]]),
            ('보스 · 기타',[('중간 보스 처치',self.stat_time(g.mid_boss_time)),('최종 보스 처치',self.stat_time(g.final_boss_time)),
                ('급속 돌진체 처치',n(g.rush_kills)),('보물 상자 획득',n(g.chests_opened)),('파워 획득',n(g.powers_collected)),
                ('가장 많이 처치',top_text),('획득 배지',f'{earned} / {len(BADGES)}'),('다이아 이상',str(diamonds))]),
        )

    def draw_stat_panel(self,x,y,w,h,title,rows):
        box(x,y,w,h,(8,16,28,235));arcade.draw_lbwh_rectangle_outline(x,y,w,h,(48,72,96),2)
        box(x,y+h-38,w,38,(13,30,48,245));box(x,y+h-38,w,2,CYAN)
        text(title,x+16,y+h-27,15,CYAN,bold=True)
        top=y+h-68
        for i,(label,value) in enumerate(rows):
            yy=top-i*31
            if i%2==0:box(x+8,yy-9,w-16,28,(12,24,38,200))
            text(label,x+16,yy,12,MUTED)
            text(value,x+w-16,yy,14,INK,anchor_x='right')

    def draw_result_tabs(self):
        for i,(x,y,w,h) in enumerate(RESULT_TABS):
            selected=i==self.result_tab;hover=x<=self.mouse[0]<=x+w and y<=self.mouse[1]<=y+h
            box(x,y,w,h,(25,69,88) if selected else ((18,44,62) if hover else (10,24,38)))
            box(x,y+h-3,w,3,CYAN if selected else (44,64,84))
            text(RESULT_TAB_NAMES[i],x+w/2,y+12,14,CYAN if selected else MUTED,anchor_x='center',bold=selected)

    def draw_result_stats(self,g):
        metrics=run_metrics(g)
        text('MISSION REPORT',640,674,29,CYAN,anchor_x='center',bold=True)
        text(f'{g.score:,}점  ·  {g.elapsed:.1f}초  ·  LEVEL {g.level}  ·  처치 {g.kills:,}  ·  피해 {int(g.total_damage):,}',640,640,14,MUTED,anchor_x='center')
        if self.result_tab==0:
            hovered_badge=None
            for i,badge in enumerate(BADGES):
                col=i%4;row=i//4;x=60+col*305;y=492-row*120
                self.draw_badge(badge,self.run_badges.get(badge.id,0),metrics.get(badge.metric),x,y,self.badge_orders.get(badge.id))
                if x<=self.mouse[0]<=x+260 and y<=self.mouse[1]<=y+102:hovered_badge=badge
            if hovered_badge is not None:self.draw_badge_requirement_popup(hovered_badge)
        else:
            for i,(title,rows) in enumerate(self.result_stat_groups(g)):
                self.draw_stat_panel(60+i*292,232,280,360,title,rows)
        self.draw_result_tabs()
        text('TAB / ← → 로 배지와 상세 통계 전환',640,150,11,MUTED,anchor_x='center')
        self.button('메인 메뉴 / ENTER' if self.saved else '기록 입력 / ENTER',465,82)
        if self.message:text(self.message,640,55,13,COLORS[4],anchor_x='center')

    def draw_ranking_detail(self,row):
        """Saved-run report using the same badge/stat language as results."""
        box(35,45,1210,640,(3,9,20,252));arcade.draw_lbwh_rectangle_outline(35,45,1210,640,CYAN,2)
        name_color=TIER_COLORS[5] if self.row_has_special(row) else CYAN
        text(row.get('name','참가자'),70,638,27,name_color,bold=True)
        text(f"{row.get('score',0):,}점  ·  {row.get('time',0):.1f}초  ·  LEVEL {row.get('level',0)}",70,606,14,MUTED)
        if self.rank_detail_tab==0:
            tiers=self.row_badges(row);orders=row.get('badge_orders') or {}
            hovered_badge=None
            for index,badge in enumerate(BADGES):
                col=index%4;grid_row=index//4;x=70+col*292;y=460-grid_row*116
                self.draw_badge(badge,tiers.get(badge.id,0),self.row_metric(row,badge),x,y,orders.get(badge.id))
                if x<=self.mouse[0]<=x+260 and y<=self.mouse[1]<=y+102:hovered_badge=badge
            if hovered_badge is not None:self.draw_badge_requirement_popup(hovered_badge)
        else:
            groups=(
                ('전투 기록',[('점수',f"{row.get('score',0):,}"),('생존 시간',f"{row.get('time',0):.1f}초"),('레벨',str(row.get('level',0))),('처치',f"{row.get('kills',0):,}"),('총 피해',f"{row.get('damage',0):,}"),('최고 콤보',f"{row.get('max_combo',0):,}")]),
                ('생존 기록',[('받은 피해',f"{row.get('damage_taken',0):,}"),('쉴드 흡수',f"{row.get('shield_absorbed',0):,}"),('피격',f"{row.get('hits_taken',0):,}"),('회복',f"{row.get('healed',0):,}"),('콤보 끊김',f"{row.get('combo_breaks',0):,}"),('위상 방어',f"{row.get('phase_blocks',0):,}")]),
                ('성장 기록',[('획득 경험치',f"{row.get('xp_gained',0):,}"),('수집 오브',f"{row.get('orbs_collected',0):,}"),('고등급 카드',f"{row.get('high_cards',0):,}"),('파워 획득',f"{row.get('powers_collected',0):,}"),('보물 상자',f"{row.get('chests_opened',0):,}"),('급속 돌진체',f"{row.get('rush_kills',0):,}")]),
                ('보스 기록',[('중간 보스',self.stat_time(row.get('mid_boss_time'))),('최종 보스',self.stat_time(row.get('final_boss_time'))),('전설 카드',str(row.get('legendary',0))),('신화 카드',str(row.get('mythic',0))),('신성 카드',str(row.get('divine',0))),('플레이',f"{time_only(row.get('started_at'))} ~ {time_only(row.get('ended_at'))}")]),
            )
            for index,(title,rows) in enumerate(groups):self.draw_stat_panel(70+index*288,220,276,330,title,rows)
        for index,(label,x) in enumerate((('배지',470),('상세 통계',650))):
            selected=index==self.rank_detail_tab;box(x,92,160,40,(24,65,82) if selected else (12,30,47));text(label,x+80,104,14,CYAN if selected else MUTED,anchor_x='center')
        self.button('닫기 / ESC',1050,92,135,font_size=12,h=50)

    def on_draw(self):
        self.performance.begin_draw()
        self.ensure_render_target()
        self.scene.use();self.scene_camera.use()
        self.scene.clear(color=self.background_color)
        self.ctx.viewport=(0,0,*self.render_size)
        if self.state=='play' and not self.game.cards and (self.hit_feedback>0 or self.game.boss_shake>0):
            amp=max(7*self.hit_feedback/.45,9*min(1,self.game.boss_shake/.6))
            self.ctx.viewport=(int(math.sin(self.clock*83)*amp*self.render_size[0]/WIDTH),int(math.cos(self.clock*97)*amp*self.render_size[1]/HEIGHT),*self.render_size)
        self.space['resolution']=self.render_size
        self.nebula_texture.use(1)
        self.quad.render(self.space)
        if self.state=='briefing': briefing.draw(self,text,box)
        elif self.state in ('play','pause'): self.draw_game()
        elif self.state=='menu':
            if self.cover_texture:
                arcade.draw_texture_rect(self.cover_texture,arcade.XYWH(640,470,960,320))
            else:
                text('S T E L L A R I A',640,404,70,CYAN,anchor_x='center',bold=True,font_role='display')
                text('INTO THE CELESTIAL STORM',640,366,13,COLORS[3],anchor_x='center')
            self.button('출격  /  ENTER',465,195)
            self.button('리더보드  /  R',465,117)
            text('BUILD v30.0',WIDTH-18,18,10,MUTED,anchor_x='right')
        elif self.state=='ranking':
            text('LEADERBOARD',90,630,36,CYAN,bold=True)
            tabs=(('점수',COLORS[4]),('생존 시간',CYAN),('레벨',(87,235,151)),('배지',TIER_COLORS[5]))
            for j,(label,color) in enumerate(tabs):
                x=300+j*170; selected=j==self.rank_tab
                box(x,577,160,40,(20,47,67) if selected else (12,30,47))
                if selected:box(x,577,160,3,color)
                text(label,x+80,589,15,color if selected else MUTED,anchor_x='center')
            if self.rank_tab==3:
                badge_hover=None
                for index,badge in enumerate(BADGES):
                    col=index%6;row=index//6;x=88+col*184;y=527-row*34;selected=index==self.rank_badge_index
                    box(x,y,176,29,(47,31,57) if selected else (13,29,45))
                    if selected:arcade.draw_lbwh_rectangle_outline(x,y,176,29,TIER_COLORS[5],2)
                    text(badge.name,x+88,y+7,11,TIER_COLORS[5] if selected else MUTED,anchor_x='center')
                    if x<=self.mouse[0]<=x+176 and y<=self.mouse[1]<=y+29:badge_hover=badge
                header_y=458;start_y=425;limit=8
                text('순위',110,header_y,15,MUTED,anchor_x='center');text('참가자',225,header_y,15,MUTED)
                text('기록',880,header_y,15,MUTED,anchor_x='center');text('획득 순서',1120,header_y,15,MUTED,anchor_x='center')
            else:
                header_y=535;start_y=489;limit=10
                text('순위',110,header_y,17,MUTED,anchor_x='center');text('참가자',225,header_y,17,MUTED)
                text('점수',700,header_y,17,MUTED,anchor_x='center');text('생존 시간',925,header_y,17,MUTED,anchor_x='center');text('레벨',1115,header_y,17,MUTED,anchor_x='center')
            all_ranked=self.ranking_rows();ranked=all_ranked[self.rank_scroll:self.rank_scroll+limit]
            medals=((255,190,55),(205,215,230),(205,132,73))
            for visible,row in enumerate(ranked):
                i=self.rank_scroll+visible;y=start_y-visible*41
                if i%2==0: box(85,y-9,1100,39,(14,25,42))
                rank_color=medals[i] if i<3 else (112,126,145)
                score_color=medals[i] if i<3 else (238,245,255)
                if 85<=self.mouse[0]<=1185 and y-9<=self.mouse[1]<=y+30:
                    arcade.draw_lbwh_rectangle_outline(82,y-12,1106,45,rank_color,3)
                text(str(i+1),110,y,18,rank_color,anchor_x='center')
                name_color=TIER_COLORS[5] if self.row_has_special(row) else INK
                if self.rank_tab==3:
                    badge=BADGES[self.rank_badge_index];tier=self.row_badges(row).get(badge.id,0)
                    name_color=TIER_COLORS[min(5,tier)]
                else:name_color=INK
                text(row['name'],225,y,18,name_color)
                if self.rank_tab==3:
                    badge=BADGES[self.rank_badge_index];tier=self.row_badges(row).get(badge.id,0);value=self.row_metric(row,badge);order=(row.get('badge_orders') or {}).get(badge.id)
                    text(format_value(badge,value),880,y,16,INK,anchor_x='center')
                    text(f'#{order}' if tier>=5 and order else '-',1120,y,16,TIER_COLORS[5] if order else MUTED,anchor_x='center')
                else:
                    text(f"{row['score']:,}",700,y,18,score_color,anchor_x='center');text(f"{row['time']:.1f}s",925,y,18,INK,anchor_x='center')
                    text(str(row.get('level',0)),1112,y,18,(75,225,139),anchor_x='right');text('Lv',1118,y,14,(163,244,193))
            if not self.admin_state:text('기록을 클릭하면 배지와 상세 통계를 확인할 수 있습니다.',640,52,12,MUTED,anchor_x='center')
            if self.rank_tab==3 and badge_hover is not None:self.draw_badge_requirement_popup(badge_hover)
            if self.admin_state:
                if self.admin_state=='pin':
                    box(420,120,440,440,(4,12,24));arcade.draw_lbwh_rectangle_outline(420,120,440,440,CYAN,2)
                    text('관리자 PIN 입력',640,520,20,CYAN,anchor_x='center')
                    text(self.admin_text or '숫자 4자리',640,480,18,INK if self.admin_text else MUTED,anchor_x='center')
                    buttons=[('1',490,400),('2',600,400),('3',710,400),('4',490,325),('5',600,325),('6',710,325),('7',490,250),('8',600,250),('9',710,250),('지움',490,175),('0',600,175),('확인',710,175)]
                    for label,bx,by in buttons:
                        box(bx,by,80,58,(15,36,55));arcade.draw_lbwh_rectangle_outline(bx,by,80,58,CYAN,1);text(label,bx+40,by+19,15,INK,anchor_x='center')
                else:
                    box(390,22,500,100,(4,12,24,248));arcade.draw_lbwh_rectangle_outline(390,22,500,100,CYAN,2)
                    title={'active':'관리자 모드 · 좌클릭 수정 / 우클릭 삭제','edit':'이름 수정 후 ENTER','delete':'정말 삭제하시겠습니까?  ENTER'}[self.admin_state]
                    text(title,640,82,15,CYAN,anchor_x='center')
                    if self.admin_state=='edit':
                        box(340,30,600,43,(13,29,46));arcade.draw_lbwh_rectangle_outline(340,30,600,43,CYAN,1)
                        lo,hi=sorted((self.admin_anchor,self.admin_cursor));left=360
                        before=self.admin_text[:lo];selected=self.admin_text[lo:hi]
                        if selected:box(left+self.editor_width(before),39,max(2,self.editor_width(selected)),24,(36,103,135))
                        display_text=self.admin_text[:self.admin_cursor]+self.admin_composition+self.admin_text[self.admin_cursor:]
                        text(display_text,left,43,18,INK)
                        caret_x=left+self.editor_width(self.admin_text[:self.admin_cursor])
                        if self.admin_composition:
                            end_x=left+self.editor_width(self.admin_text[:self.admin_cursor]+self.admin_composition)
                            arcade.draw_line(caret_x,38,end_x,38,CYAN,2);caret_x=end_x
                        if self.admin_cursor==len(self.admin_text):caret_x+=2
                        if int(self.clock*2)%2==0:arcade.draw_line(caret_x,38,caret_x,63,CYAN,2)
                        if self.message:text(self.message,640,132,12,(255,110,130),anchor_x='center')
            elif self.message:text(self.message,640,35,13,COLORS[5],anchor_x='center')
            if not self.rows: text('아직 기록이 없습니다. 첫 번째 파일럿이 되어보세요.',120,490,20)
            text('ENTER / ESC 돌아가기',90,55,16,MUTED)
            if self.rank_detail is not None:self.draw_ranking_detail(self.rank_detail)
        elif self.state=='result':
            g=self.game
            if self.result_page=='stats':self.draw_result_stats(g)
            else:
                text('MISSION COMPLETE' if g.won else 'SIGNAL LOST',640,568,35,CYAN,anchor_x='center')
                text(f'{g.score:,}',640,445,76,anchor_x='center',bold=True)
                text(f'최종 점수  /  {g.elapsed:.1f}초 생존  /  LEVEL {g.level}',640,400,18,MUTED,anchor_x='center')
                prompt='학번을 입력하세요  예) 20509' if self.input_stage=='id' else '이름을 입력하세요  예) 김은찬'
                text(prompt,640,339,17,anchor_x='center')
                box(415,268,450,51,(20,38,57))
                entered=self.student_id if self.input_stage=='id' else self.name+self.name_composition
                text(entered,640,282,22,CYAN,anchor_x='center')
                if not self.saved and int(self.clock*2)%2==0:
                    caret_x=640+self.editor_width(entered,22)/2+6
                    arcade.draw_line(caret_x,278,caret_x,307,CYAN,2)
                text(self.message,640,224,16,COLORS[4],anchor_x='center')
                self.button('기록 저장 / ENTER',465,142)
                text('본게임 기록만 저장됩니다 · 저장 후 획득 배지를 다시 확인합니다.',640,90,13,MUTED,anchor_x='center')
        self.ctx.viewport=(0,0,*self.render_size)
        self.body_batch.flush()
        self.light_batch.flush()
        panels.tooltip(self,text,box)
        x,y=self.mouse
        cursor_color=(255,72,86)
        # 작은 정사각형 브래킷과 중앙 점: 전투 화면을 가리지 않는 조준점.
        for sx,sy,dx,dy in ((-10,10,6,0),(-10,10,0,-6),(10,10,-6,0),(10,10,0,-6),(-10,-10,6,0),(-10,-10,0,6),(10,-10,-6,0),(10,-10,0,6)):
            arcade.draw_line(x+sx,y+sy,x+sx+dx,y+sy+dy,cursor_color,2)
        arcade.draw_circle_filled(x,y,1.5,cursor_color)
        if self.performance.active:
            text('● 성능 측정 중 · F3 저장',WIDTH-24,18,11,(112,255,157),anchor_x='right')
        elif self.performance_message_time>0:
            text(self.performance_message,WIDTH-24,18,11,(112,255,157),anchor_x='right')
        self.ctx.screen.use()
        self.ctx.screen.clear(color=(0,0,0,255))
        self.ctx.viewport=display.fit(*display.framebuffer_size(self))
        self.scene_texture.use(0)
        self.quad.render(self.present)
        self.performance.end_draw(self)

    def draw_game(self):
        g=self.game; p=g.player
        visible_enemies=[e for e in g.enemies if -90<e.x<WIDTH+90 and -90<e.y<HEIGHT+90]
        render_pressure=len(visible_enemies)+len(g.bullets)+len(g.hostile)+len(g.trails)+len(g.effects)+len(g.numbers)
        # Preserve native resolution and gameplay while dropping only redundant
        # overdraw during extreme barrages.
        self.render_dense=render_pressure>260
        trail_step=2 if self.render_dense and len(g.trails)>80 else 1
        visible_trails=g.trails[::trail_step]
        for x,y,r,life,owner in visible_trails:
            fade=min(1,life/.9);alpha=int(235*fade);current_r=r*math.sqrt(max(0,life/4.095))
            # 원형 흔적은 유지하되, 붉은 외염과 밝은 황색 중심으로 불꽃 깊이를 만든다.
            self.light_batch.emit('glow',x,y,current_r*3.35,current_r*3.35,(255,38,12,int(alpha*.82)))
            self.light_batch.emit('glow',x,y,current_r*1.7,current_r*1.7,(255,205,62,alpha))
        for x,y,r,limit,hit in g.waves:
            visuals.ring(x,y,r,(139,208,255),4)
            visuals.ring(x,y,max(1,r-8),(139,208,255),1)
        for merge in g.gem_merges:
            x,y=merge['x'],merge['y'];color=COLORS[g.gem_tier(merge['value'])]
            arcade.draw_circle_filled(x,y,5,(5,9,20,180))
            arcade.draw_circle_outline(x,y,7,(*color,100),1)
            for ox,oy,start_x,start_y,value in merge['orbs']:
                c=COLORS[g.gem_tier(value)]
                arcade.draw_line(ox,oy,ox+(start_x-ox)*.10,oy+(start_y-oy)*.10,(*c,65),1)
                arcade.draw_circle_filled(ox,oy,2.5,(*c,190))
        for gem in g.gems:
            x,y=gem[:2];tier=g.gem_tier(gem[2]);color=COLORS[tier];r=5+tier*.7
            self.light_batch.emit(('gem',tier),x,y,r*3.4,r*3.4,color)
        # Queue and flush every halo before drawing any chest. This guarantees
        # overlapping pickup effects also stay behind all chest sprites.
        for x,y,tier,age in g.chests:
            visuals.glow(x,y,25+tier*1.5,COLORS[tier])
        self.light_batch.flush()
        for x,y,tier,age in g.chests:
            color=COLORS[tier]
            if tier<len(self.chest_textures):
                texture=self.chest_textures[tier]
                if tier<=2:
                    # Match the green chest's visible body size across the base tiers.
                    width,height=44,50
                elif tier==3:
                    width,height=44,56
                else:
                    width=(50+tier*2)*.8
                    height=width*texture.height/max(1,texture.width)
                    if height>69:width*=69/height;height=69
                # Anchor the base of every chest at the same point; higher-tier
                # crowns extend upward instead of making the box sink downward.
                arcade.draw_texture_rect(texture,arcade.XYWH(x,y-21+height/2,width,height))
            else:
                arcade.draw_polygon_filled(((x,y+22),(x+27,y+5),(x+22,y-20),(x-22,y-20),(x-27,y+5)),(9,18,32))
                arcade.draw_polygon_outline(((x,y+22),(x+27,y+5),(x+22,y-20),(x-22,y-20),(x-27,y+5)),color,2)
        for x,y,kind,age,spin in g.buff_pickups:
            name,duration,color=BUFF_DATA[kind];bob=math.sin(age*5)*4
            visuals.glow(x,y+bob,24,color);visuals.ring(x,y+bob,13+2*math.sin(age*7),(*color,175),2)
            points=[]
            for j in range(6):
                a=spin+j*math.tau/6;points.append((x+math.cos(a)*9,y+bob+math.sin(a)*9))
            arcade.draw_polygon_filled(points,(7,15,29,235));arcade.draw_polygon_outline(points,color,2)
            if kind=='luck':text('★',x,y+bob-6,13,color,anchor_x='center')
            elif kind=='explosion':
                for j in range(4):
                    a=spin+j*math.pi/2;arcade.draw_line(x+math.cos(a)*3,y+bob+math.sin(a)*3,x+math.cos(a)*10,y+bob+math.sin(a)*10,color,2)
            elif kind=='repair':text('+',x,y+bob-7,17,color,anchor_x='center',bold=True)
            elif kind=='phase':visuals.ring(x,y+bob,6,color,1)
            elif kind=='rapid':
                arcade.draw_line(x-6,y+bob+4,x+6,y+bob+4,color,2);arcade.draw_line(x-8,y+bob-3,x+4,y+bob-3,color,2)
            elif kind=='triple':
                arcade.draw_points(((x-5,y+bob),(x,y+bob+5),(x+5,y+bob)),color,4)
            elif kind=='pierce':arcade.draw_line(x-7,y+bob-6,x+7,y+bob+6,color,3)
            elif kind=='overcharge':
                arcade.draw_polygon_outline(((x-3,y+bob+7),(x+2,y+bob+1),(x-1,y+bob+1),(x+4,y+bob-7)),color,2)
            elif kind=='absorb':
                for j in range(3):visuals.ring(x,y+bob,4+j*3,(*color,160-j*40),1)
            text(name,x,y+bob+18,9,color,anchor_x='center')
        if g.destination:
            x,y=g.destination
            arcade.draw_line(p.x,p.y,x,y,(*CYAN,65),1)
            for i in range(3): arcade.draw_circle_outline(x,y,8+((self.clock*23+i*10)%30),(*CYAN,130-i*30),1.5)
            text('MOVING',x,y+40,10,CYAN,anchor_x='center')
        for e in g.enemies:
            if e.warning>0 or (-90<e.x<WIDTH+90 and -90<e.y<HEIGHT+90):visuals.warnings(e,self.clock,text)
        for lens in (e for e in visible_enemies if e.kind==15):
            phase=(self.clock*.8)%1
            visuals.ring(lens.x,lens.y,35+phase*165,(86,238,190,int(120*(1-phase))),2)
            for bullet in g.bullets:
                distance=math.hypot(bullet.x-lens.x,bullet.y-lens.y)
                if distance>=200:continue
                pull=max(0,1-distance/200)
                visuals.ring(bullet.x,bullet.y,5+pull*7,(112,255,218,int(100+120*pull)),1.5)
                for trail_step in (0.025,0.05,0.075):
                    arcade.draw_circle_filled(bullet.x-bullet.vx*trail_step,bullet.y-bullet.vy*trail_step,2,(86,238,190,int(55+90*pull)))
            for target in visible_enemies:
                if target is lens or math.hypot(target.x-lens.x,target.y-lens.y)>200:continue
                dx,dy=lens.x-target.x,lens.y-target.y;length=math.hypot(dx,dy) or 1
                visuals.beam(target.x,target.y,target.x+dx/length*20,target.y+dy/length*20,(86,238,190,75),1)
        visuals.projectiles(g)
        self.light_batch.flush()
        def world_text(value,x,y,size,color,**kwargs):
            self.world_text.emit(value,x,y,size,color,font_name=DISPLAY_FONT if kwargs.get('bold') or size>=19 else BODY_FONT,**kwargs)
        for edge in g.prism_waves:
            if edge.hp<=0:continue
            colors=((88,142,180),(95,195,240),(195,245,255))
            arcade.draw_line(*edge.line,colors[edge.tier],2+edge.tier*1.5)
            if edge.hp<edge.max_hp:
                x,y,tx,ty=edge.line
                arcade.draw_line(x,y,x+(tx-x)*max(0,edge.hp/edge.max_hp),y+(ty-y)*max(0,edge.hp/edge.max_hp),(255,255,255),1)
        for e in visible_enemies: visuals.enemy(e,self.clock,world_text,e is g.target)
        self.body_batch.flush()
        visuals.flashes(g)
        self.light_batch.flush()
        visible_effects=g.effects[-48:] if self.render_dense else g.effects
        for x,y,r,c,life in visible_effects:
            alpha=int(min(1,life*2)*255)
            size=max(4,r*(2-life)*2)
            color=COLORS[c] if isinstance(c,int) else c
            # Resolution-independent vector bursts stay crisp at native/fullscreen sizes.
            arcade.draw_circle_filled(x,y,max(2,size*.18),(*color,max(12,alpha//6)))
            arcade.draw_circle_outline(x,y,max(2,size*.32),(*color,max(18,alpha//2)),max(1,min(4,size*.035)))
            arcade.draw_circle_outline(x,y,max(3,size*.48),(*color,max(10,alpha//4)),1.25)
        visible_numbers=g.numbers[-42:] if self.render_dense else g.numbers
        for number in visible_numbers:
            x,y,value,life,*flags=number
            hit='hit' in flags;burn='burn' in flags;skill='skill' in flags;armor='armor' in flags;heal='heal' in flags;phase='phase' in flags;shield_hit='shield' in flags
            color=(225,241,255) if shield_hit else ((82,244,151) if heal else ((179,133,255) if phase else ((255,80,95) if hit else ((255,116,47) if burn else ((174,184,199) if armor else ((104,225,255) if skill else (COLORS[4] if isinstance(value,(int,float)) and value>=30 else INK)))))))
            large=isinstance(value,(int,float)) and abs(value)>=30
            world_text(value,x,y,20 if large else 15,(*color,int(min(1,life*3)*255)),anchor_x='center',bold=True)
        self.world_text.flush()
        for i in range(int(p.stats['orbit'])):
            a=g.elapsed*3+i*math.tau/max(1,p.stats['orbit'])
            visuals.glow(p.x+math.cos(a)*90,p.y+math.sin(a)*90,20,COLORS[3])
            arcade.draw_circle_filled(p.x+math.cos(a)*90,p.y+math.sin(a)*90,13,COLORS[3])
        drone_count=min(7,int(p.stats['drone']))
        # Simulation already selected the mouse-nearest live target this frame.
        drone_target=g.target if g.target and g.target.hp>0 else None
        for i in range(drone_count):
            x,y=g.drone_position(i,drone_count)
            aim=math.atan2(drone_target.y-y,drone_target.x-x) if drone_target else g.elapsed*.72+math.pi/2
            visuals.glow(x,y,9,COLORS[4])
            local=[(11,0),(-7,8),(-4,2),(-9,0),(-4,-2),(-7,-8)]
            ca,sa=math.cos(aim),math.sin(aim);shape=[(x+px*ca-py*sa,y+px*sa+py*ca) for px,py in local]
            arcade.draw_polygon_filled(shape,(47,60,81));arcade.draw_polygon_outline(shape,COLORS[4],2)
            visuals.glow(x-math.cos(aim)*7,y-math.sin(aim)*7,3,(255,112,55))
        if p.stats['gravity']:
            count=min(4,int(p.stats['gravity']))
            for i in range(count):
                a=g.elapsed*1.8+i*math.tau/count;x,y=p.x+math.cos(a)*84,p.y+math.sin(a)*84
                visuals.glow(x,y,25,(124,76,255)); visuals.ring(x,y,22,(184,150,255),1.5)
                arcade.draw_circle_filled(x,y,10,(35,23,72));arcade.draw_circle_outline(x,y,10,(226,214,255),1)
        if p.stats['storm']:
            for i in range(4):
                a=self.clock*1.7+i*math.tau/4;r=42+8*math.sin(self.clock*3+i)
                visuals.beam(p.x+math.cos(a)*25,p.y+math.sin(a)*25,p.x+math.cos(a)*r,p.y+math.sin(a)*r,(110,180,255),1.5)
        if g.phase_charges:
            for j in range(g.phase_charges):visuals.ring(p.x,p.y,31+j*5,(179,133,255,190-j*35),1.5)
        if g.active_buffs.get('rapid',0)>0:
            for side in (-1,0,1):
                offset=side*8;visuals.beam(p.x-math.cos(g.angle)*24-math.sin(g.angle)*offset,p.y-math.sin(g.angle)*24+math.cos(g.angle)*offset,p.x-math.cos(g.angle)*(62+8*math.sin(self.clock*13+side)),p.y-math.sin(g.angle)*(62+8*math.sin(self.clock*13+side))+math.cos(g.angle)*offset,(72,230,231,130),2)
        if g.active_buffs.get('overcharge',0)>0:visuals.ring(p.x,p.y,35+4*math.sin(self.clock*8),(255,92,165,165),2)
        if g.active_buffs.get('luck',0)>0:
            for j in range(3):
                a=self.clock*.9+j*math.tau/3;arcade.draw_circle_filled(p.x+math.cos(a)*40,p.y+math.sin(a)*40,2,(151,255,139,210))
        if g.active_buffs.get('triple',0)>0:
            for side in (-1,0,1):arcade.draw_circle_outline(p.x+math.cos(g.angle)*29-math.sin(g.angle)*side*7,p.y+math.sin(g.angle)*29+math.cos(g.angle)*side*7,2,(255,189,71,180),1)
        shield_max=max(0,p.stats['shield']);shield_ratio=p.shield/shield_max if shield_max>0 else 0
        if p.shield>0:
            shield_r=29*PLAYER_RADIUS/13
            arcade.draw_circle_filled(p.x,p.y,shield_r,(235,246,255,24))
            visuals.ring(p.x,p.y,shield_r,(235,246,255,220),2)
            crack_count=0 if shield_ratio>.75 else (2 if shield_ratio>.5 else (4 if shield_ratio>.25 else 7))
            for j in range(crack_count):
                a=j*2.399+1.1;inner=shield_r*(.35+(j%2)*.12);outer=shield_r*(.76+(j%3)*.06)
                mx=p.x+math.cos(a+.22)*shield_r*.58;my=p.y+math.sin(a+.22)*shield_r*.58
                arcade.draw_line(p.x+math.cos(a)*inner,p.y+math.sin(a)*inner,mx,my,(115,137,163,220),1.5)
                arcade.draw_line(mx,my,p.x+math.cos(a+.36)*outer,p.y+math.sin(a+.36)*outer,(115,137,163,220),1.5)
        show_ship=not g.dying or g.death_timer>DEATH_DURATION-.35
        if show_ship and (p.invincible<=0 or int(self.clock*12)%2==0):
            ship_scale=PLAYER_RADIUS/13
            def ship(points):
                return [(p.x+f*ship_scale*math.cos(g.angle)-s*ship_scale*math.sin(g.angle),p.y+f*ship_scale*math.sin(g.angle)+s*ship_scale*math.cos(g.angle)) for f,s in points]
            ship_color=(169,112,255);ship_core=(224,210,255)
            arcade.draw_circle_filled(p.x,p.y,38*ship_scale,(*ship_color,18))
            arcade.draw_polygon_filled(ship([(31,0),(8,-8),(-10,-19),(-6,-7),(-22,-11),(-15,0),(-22,11),(-6,7),(-10,19),(8,8)]),ship_core)
            arcade.draw_polygon_outline(ship([(31,0),(8,-8),(-10,-19),(-6,-7),(-22,-11),(-15,0),(-22,11),(-6,7),(-10,19),(8,8)]),ship_color,2)
            arcade.draw_polygon_filled(ship([(22,0),(3,-6),(-8,0),(3,6)]),(150,82,245))
            for side in (-1,1):
                arcade.draw_polygon_filled(ship([(-7,side*8),(-18,side*13),(-17,side*6)]),(72,92,120))
                visuals.beam(*ship([(-16,side*7)])[0],*ship([(-31-math.sin(self.clock*35)*4,side*7)])[0],(255,157,62),4*ship_scale)
            visuals.beam(*ship([(-15,0)])[0],*ship([(-38-math.sin(self.clock*42)*5,0)])[0],ship_color,5*ship_scale)
        self.ctx.viewport=(0,0,*self.render_size)
        self.light_batch.flush()
        if g.dying:
            progress=1-g.death_timer/DEATH_DURATION
            fade=int(min(210,progress*240))
            box(0,0,WIDTH,HEIGHT,(8,4,12,fade))
            for j in range(8):
                inset=j*28;alpha=int(fade*(.35+j*.08))
                box(inset,inset,WIDTH-inset*2,HEIGHT-inset*2,(0,0,0,alpha))
            pulse=.5+.5*math.sin(self.clock*9)
            text('SIGNAL LOST',640,392,44+progress*18,(255,48,58,int(255*min(1,progress*1.35)*pulse)),anchor_x='center',bold=True)
            text('전투기 격추',640,344,16,(180,190,210,int(180*progress)),anchor_x='center')
        elif self.hit_feedback>0:
            strength=self.hit_feedback/.45
            for j in range(10):
                inset=j*5;alpha=int(65*strength*(1-j/10))
                box(inset,inset,WIDTH-inset*2,5,(235,25,45,alpha))
                box(inset,HEIGHT-inset-5,WIDTH-inset*2,5,(235,25,45,alpha))
                box(inset,inset,5,HEIGHT-inset*2,(235,25,45,alpha))
                box(WIDTH-inset-5,inset,5,HEIGHT-inset*2,(235,25,45,alpha))
        box(0,HEIGHT-78,WIDTH,78,(8,18,32,245))
        text('HEALTH',17,HEIGHT-21,9,MUTED,font_role='body')
        box(17,HEIGHT-37,188,9,(45,36,50));box(17,HEIGHT-37,188*max(0,p.hp/p.max_hp),9,CYAN)
        text(f'{int(p.hp)} / {int(p.max_hp)}',215,HEIGHT-39,10,CYAN)
        locked=g.shield_lock>0;shield_color=(38,42,50) if locked else (232,244,255)
        text('SHIELD',17,HEIGHT-50,9,(76,82,94) if locked else (194,217,242),font_role='body')
        box(17,HEIGHT-66,188,9,(5,7,11) if locked else (28,38,55))
        if locked:
            box(17,HEIGHT-66,188*(1-g.shield_lock/10),9,(34,39,48))
        else:box(17,HEIGHT-66,188*max(0,min(1,shield_ratio)),9,(*shield_color,225))
        shield_suffix=f'{g.shield_lock:.1f}s' if locked else f'+{.5+p.stats["shield_regen"]:.1f}/s'
        text(f'{int(p.shield)} / {int(shield_max)}   {shield_suffix}',215,HEIGHT-68,10,(73,79,91) if locked else (225,239,255))
        text(f'{g.score:,}',490,HEIGHT-52,29,COLORS[4],bold=True)
        elapsed=int(g.elapsed)
        text(f'{elapsed//60:02}:{elapsed%60:02}',890,HEIGHT-53,30,COLORS[5] if elapsed>=300 else CYAN,font_role='body')
        boss_timer=g.boss_timer_text()
        if self.state=='play':
            if boss_timer:text(boss_timer,825,HEIGHT-72,10,(255,180,105),anchor_x='center',font_role='body')
            text(g.treasure_timer_text(),965,HEIGHT-72,10,(255,215,100),anchor_x='center',font_role='body')
        text(f'LV {g.level:02}',1130,HEIGHT-36,19,COLORS[3])
        text(f'LUCK ×{1+int(g.elapsed//60)*.2:.1f}',1130,HEIGHT-58,10,COLORS[4],font_role='body')
        box(0,HEIGHT-80,WIDTH*min(1,g.xp/g.next_xp),3,COLORS[3])
        bosses=[e for e in g.enemies if e.kind in (13,14)]
        for i,boss in enumerate(bosses):
            y=HEIGHT-120-i*38;color=(255,151,72) if boss.kind==13 else (255,65,151);left=365 if boss.kind==13 else 335;width=550 if boss.kind==13 else 610
            box(left-8,y-8,width+16,25,(7,8,18,225));box(left,y,width,10,(44,24,35))
            box(left,y,width*max(0,boss.display_hp/boss.max_hp),10,(232,238,248));box(left,y,width*max(0,boss.hp/boss.max_hp),10,color)
            if boss.kind==13:
                box(left+width*.5-2,y-3,4,16,(255,218,150))
                arcade.draw_lbwh_rectangle_outline(left-5,y-5,width+10,20,(*color,220),2)
            else:
                for fraction in (.34,.67):box(left+width*fraction-2,y-3,4,16,(255,190,220))
                for inset in (3,7):arcade.draw_lbwh_rectangle_outline(left-inset,y-inset,width+inset*2,10+inset*2,(*color,180-inset*10),2)
                visuals.ring(left-20,y+5,7,color,2);visuals.ring(left+width+20,y+5,7,color,2)
            text(METEORS[boss.kind][0],640,y+18,11,color,anchor_x='center',bold=True)
            core=next((c for c in g.boss_cores if c.owner==boss.uid),None)
            if core:text(f'코어 흡수 {core.life:.1f}초  ·  보스 보호 중',640,y-23,11,color,anchor_x='center',bold=True)
            elif boss.overdrive_timer>0:text(f'과부하  {boss.overdrive_timer:.1f}초  ·  연속 공격',640,y-23,12,(255,75,47),anchor_x='center',bold=True)
        if elapsed>=300: text('OVERDRIVE · 적 지속 강화',25,HEIGHT-143,12,COLORS[5])
        if g.combo>0:
            multiplier=combo_multiplier(g.combo)
            color_tier=0 if multiplier<=1.2 else (1 if multiplier<=1.4 else (2 if multiplier<=1.6 else (3 if multiplier<=1.8 else (4 if multiplier<=2 else (5 if multiplier<=3 else 6)))))
            text(f'COMBO {g.combo}  ×{multiplier:g}',25,HEIGHT-118,19,COLORS[color_tier],bold=True)
        if g.combo_break>0:
            progress=1-g.combo_break/.85;broken=combo_multiplier(g.combo_break_value)
            tier=0 if broken<=1.2 else (1 if broken<=1.4 else (2 if broken<=1.6 else (3 if broken<=1.8 else (4 if broken<=2 else (5 if broken<=3 else 6)))))
            color=COLORS[tier];radius=28+progress*95
            visuals.ring(p.x,p.y,radius,(*color,int(220*(1-progress))),3)
            for shard in range(8):
                a=shard*math.tau/8+progress;inner=24+progress*45;outer=inner+18
                arcade.draw_line(p.x+math.cos(a)*inner,p.y+math.sin(a)*inner,p.x+math.cos(a)*outer,p.y+math.sin(a)*outer,(*color,int(220*(1-progress))),3)
            text('COMBO BREAK',p.x,p.y+52+progress*28,18,(*color,int(255*(1-progress))),anchor_x='center',bold=True)
        text('WASD / CLICK MOVE · H 도움말 · M '+('음소거' if self.muted else '사운드'),25,29,11,MUTED,font_role='body')
        panels.cooldowns(self,text,box)
        panels.buff_status(self,text,box)
        panels.inventory(self,text,box)
        show_cards=bool(g.cards) and not (self.state=='briefing' and self.guide_page<2)
        if show_cards:
            box(0,0,WIDTH,HEIGHT,(2,7,18,205))
            text((RARITIES[g.chest_tier]+' TREASURE CHEST') if g.chest_draw else 'SYSTEM UPGRADE',640,565,28,COLORS[g.chest_tier] if g.chest_draw else CYAN,anchor_x='center',bold=True)
            if not g.chest_draw and not g.luck_roulette:text(f'행운 ×{g.luck_multiplier:.1f}',640,491,14,(151,255,139),anchor_x='center')
            help_text=(f'스페셜 효과를 3번 선택하세요 · {g.special_picks}/3' if g.special_draw else ('한 장을 선택하세요' if g.chest_selected<0 else ('에너지 집중 중…' if g.chest_reveal_timer<.4 else ('선택 카드 공개' if g.chest_reveal_timer<1.4 else '획득할 카드를 확인하세요')))) if g.chest_draw else ('3장을 모두 공개하세요 · 클릭 또는 1 / 2 / 3' if g.luck_roulette and not self.cards_ready() else '카드 한 장 선택 · 클릭 또는 1 / 2 / 3')
            if g.card_rerolls>0 and not g.special_draw:help_text+=f' · 우클릭 재추첨 {g.card_rerolls}회'
            text(help_text,640,520,13,MUTED,anchor_x='center')
            for i,u in enumerate(g.cards):
                x=155+i*325; c=COLORS[u.tier]
                tutorial_selected=self.state=='briefing' and self.guide_page==2 and self.tutorial_card_choice==i
                age=self.card_reveal_age(i)
                if age<0:
                    box(x,220,290,245,(13,19,34))
                    if g.chest_draw:
                        for inset in (4,13,22):
                            arcade.draw_lbwh_rectangle_outline(x+inset,220+inset,290-inset*2,245-inset*2,(*c,210-inset*4),2)
                        text('◆',x+145,318,40,c,anchor_x='center')
                        if g.chest_selected==i:
                            charge=max(0,min(1,g.chest_reveal_timer/.4))
                            for ray in range(12):
                                a=ray*math.tau/12+self.clock*.8;outer=125-charge*70
                                arcade.draw_line(x+145+math.cos(a)*outer,342+math.sin(a)*outer*.72,x+145+math.cos(a)*(outer-20),342+math.sin(a)*(outer-20)*.72,(*c,int(80+charge*160)),2)
                            visuals.ring(x+145,342,35+charge*65,(*c,int(220*(1-charge*.4))),2+charge*3)
                            box(x,220,290,245,(*c,int(25+charge*55)))
                    elif g.luck_roulette:
                        for inset in (3,12,21):
                            arcade.draw_lbwh_rectangle_outline(x+inset,220+inset,290-inset*2,245-inset*2,(151,255,139,180),2)
                        text('◆',x+145,320,38,(151,255,139),anchor_x='center')
                    else:text('✦',x+145,320,38,MUTED,anchor_x='center')
                    continue
                if u.tier>=3 and age<1.1:
                    intensity=max(0,1-age/1.1)
                    cx,cy=x+145,340
                    ray_points=[]
                    ray_count=8+u.tier*3
                    for j in range(ray_count):
                        a=j*math.tau/ray_count+age*.4
                        inner=35+age*80;outer=inner+50+u.tier*12
                        ray_points.append((cx+math.cos(a)*inner,cy+math.sin(a)*inner))
                        ray_points.append((cx+math.cos(a)*outer,cy+math.sin(a)*outer))
                    if ray_points: arcade.draw_lines(ray_points,(*c,int(150*intensity)),2)
                    if u.tier>=4: visuals.ring(cx,cy,70+age*170,c,2)
                    if u.tier>=5:
                        for side in (-1,1): arcade.draw_line(cx+side*160,205,cx+side*160,485+age*120,(*c,int(200*intensity)),5)
                glow=min(1,age*4)
                hover=(not self.card_probability and self.cards_ready() and x<=self.mouse[0]<=x+290 and 220<=self.mouse[1]<=465)
                selected_chest=g.chest_draw and g.chest_selected>=0 and not g.special_draw
                selected=i==g.chest_selected
                scale=(1.07 if selected_chest and selected else (.91 if selected_chest else 1))+.085*self.card_hover_scale[i]
                left=x-145*(scale-1);bottom=220-122.5*(scale-1);card_w=290*scale;card_h=245*scale
                def sx(px): return left+(px-x)*scale
                def sy(py): return bottom+(py-220)*scale
                def card_box(px,py,pw,ph,color): box(sx(px),sy(py),pw*scale,ph*scale,color)
                def card_text(value,px,py,size=16,color=INK,**kwargs): text(value,sx(px),sy(py),size,color,**kwargs)
                if hover:
                    # Ease-out hover expansion, while keeping the rarity identity intact.
                    grow=6+15*self.card_hover_scale[i]
                    for j in range(3):
                        arcade.draw_lbwh_rectangle_outline(x-grow-j*3,220-grow-j*3,290+(grow+j*3)*2,245+(grow+j*3)*2,(*c,155-j*38),2)
                    visuals.glow(x+145,342,105+12*self.card_hover_scale[i],c)
                if tutorial_selected:
                    visuals.glow(x+145,342,118,c)
                    for inset in (2,8,14):arcade.draw_lbwh_rectangle_outline(x-inset,220-inset,290+inset*2,245+inset*2,(*c,225-inset*7),3 if inset==2 else 2)
                self.light_batch.flush()
                for j in range(4,0,-1):
                    arcade.draw_lbwh_rectangle_outline(left-j*3,bottom-j*3,card_w+j*6,card_h+j*6,(*c,int((18+u.tier*6)*glow)),2)
                card_box(x,220,290,245,(15,29,47) if not selected_chest or selected else (8,14,25)); card_box(x,459,290,6,c)
                if u.tier>=4:
                    # Nested rarity outlines form a clean gold/pink/cyan gradient.
                    edge_start=(255,215,105) if u.tier==4 else ((255,130,175) if u.tier==5 else (205,255,250))
                    for j in range(5):
                        mix=j/4
                        edge=tuple(int(edge_start[k]*(1-mix)+c[k]*mix) for k in range(3))
                        arcade.draw_lbwh_rectangle_outline(sx(x-j*2),sy(220-j*2),(290+j*4)*scale,(245+j*4)*scale,(*edge,215-j*25),1.5)
                if age<.25: card_box(x,220,290,245,(*c,int((1-age/.25)*170)))
                if selected_chest and not selected:card_box(x,220,290,245,(58,61,69,105))
                if u.tier>=3:
                    sparkle_points=[(sx(x+((j*79+age*19)%290)),sy(225+((j*43+age*50)%225))) for j in range(10+u.tier*3)]
                    arcade.draw_points(sparkle_points,(*c,100),(1+(u.tier>=5))*scale*2)
                if u.tier>=4 and age<1.35:
                    reveal=min(1,age/1.35);cover_alpha=int(255*(1-reveal)**1.8)
                    gold=(255,202,65)
                    card_box(x,220,290,245,(*gold,cover_alpha))
                    for j in range(3):
                        arcade.draw_lbwh_rectangle_outline(sx(x+12+j*6),sy(232+j*6),(266-j*12)*scale,(221-j*12)*scale,(*gold,int(220*(1-reveal*.35))),2)
                    if cover_alpha>90:
                        card_text('LEGENDARY SIGNAL' if u.tier==4 else 'MYTHIC AWAKENING',x+145,352,14,(*INK,int(cover_alpha)),anchor_x='center')
                        card_text('◆',x+145,315+reveal*18,40,(*gold,int(cover_alpha)),anchor_x='center')
                    if reveal>.68:
                        impact=(reveal-.68)/.32
                        impact_count=16+u.tier*3
                        impact_points=[]
                        for j in range(impact_count):
                            angle=j*math.tau/impact_count+age*1.7
                            radius=30+impact*160+(j%3)*8
                            impact_points.append((x+145+math.cos(angle)*radius*.35,342+math.sin(angle)*radius*.35))
                            impact_points.append((x+145+math.cos(angle)*radius,342+math.sin(angle)*radius))
                        if impact_points: arcade.draw_lines(impact_points,(*gold,int(185*(1-impact))),2)
                        visuals.ring(x+145,342,28+impact*135,gold,3)
                card_text(f'0{i+1}  /  {RARITIES[u.tier]}',x+20,423,14,c)
                card_text(u.name,x+20,374,20,INK,bold=True)
                detail=u.description;change=panels.comparison(g,u)
                detail_bottom=panels.rich_card_text(card_text,detail,x+20,331,250,u.effect,13,19,max_lines=3)
                if change:panels.rich_card_text(card_text,change,x+20,detail_bottom-25,250,u.effect,12,18,max_lines=1)
                status=(f'{g.owned.get(u.id,0)}단계 / 최대 {u.cap}단계   [{i+1}] 강화' if g.special_draw else (('선택한 카드' if i==g.chest_selected else '') if g.chest_draw else f'보유 {g.owned.get(u.id,0)} / {u.cap}   [{i+1}] 선택'))
                card_text(status,x+20,242,12,c)
            if g.chest_draw and not g.special_draw and g.chest_selected>=0 and g.chest_reveal_timer>=1.55:self.button('획득하기',465,105,350)
            elif not g.chest_draw:self.button('확률  /  P',465,105,350)
            if self.card_probability:panels.draw_card_probability(self,text,box)
        self.light_batch.flush()
        if g.boss_intro>0:
            progress=1-g.boss_intro/2.2
            edge=min(1,progress*5,(1-progress)*6)
            c=(255,155,75) if g.boss_intro_kind==13 else (255,70,135)
            box(0,0,WIDTH,HEIGHT,(3,5,13,140))
            box(0,0,WIDTH,80*edge,(0,0,0,240));box(0,HEIGHT-80*edge,WIDTH,80*edge,(0,0,0,240))
            box(160,285,960,150,(8,12,25,235))
            box(160,285,960*edge,3,c);box(WIDTH-160-960*edge,432,960*edge,3,c)
            text('WARNING / MASSIVE SIGNAL',640,405,18,c,anchor_x='center')
            text('성간 파쇄자 · 삼중 섬멸포' if g.boss_intro_kind==13 else '종말의 관측자 · 종말 격자',640,350,32,INK,anchor_x='center',bold=True)
            text('연속 조준선을 벗어나세요' if g.boss_intro_kind==13 else '세로 · 가로 순차 포격 / 선 사이로 이동',640,308,16,c,anchor_x='center')
        if self.state=='pause': panels.draw(self,text,box)

if __name__=='__main__':
    window=MeteorWindow()
    arcade.run()
