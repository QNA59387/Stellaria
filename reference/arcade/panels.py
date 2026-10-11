"""Settings, complete data-driven encyclopedia, and inventory tooltips."""
import json
import math
import re
from functools import lru_cache
import arcade
from config import COLORS,RARITIES,METEORS,METEOR_MASS,CONTACT_DAMAGE,RANGED_DAMAGE,SECTOR_DAMAGE_GROWTH,DIVINE_LEVEL,meteor_color
from upgrades import UPGRADES,BY_ID,tier_probabilities,special_stage_text
from engine import BUFF_DATA,BUFF_DROP_BASE,SPECIAL_CHEST_CHANCE,COMBO_THRESHOLDS,COMBO_MULTIPLIERS
import visuals
from badges import BADGES,TIER_NAMES,TIER_COLORS,evaluate,run_metrics

DEFAULTS={'master':.7,'music':.35,'draw':.6,'shoot':.3,'enemy':.45,'enemy_shoot':.45,'xp':.45,'kill':.45,'hit':.65,'boss':.65,'level':.55,'animation':1.0,'quality':1.0,'discovered':[]}
SLIDERS=[('master','전체 음량'),('music','배경 음악'),('draw','카드 뽑기'),('shoot','내 총 발사'),('enemy','적 행동'),('enemy_shoot','적 탄환 발사'),('xp','경험치 획득'),('kill','적 처치'),('hit','피격'),('boss','보스 경보'),('level','레벨업'),('animation','뽑기 속도')]
TABS=['설정','현재 스탯','보유 강화','강화 도감','운석 도감','버프 도감','콤보','섹터 정보','배지 도감','뽑기 확률']
TAB_LEFT,TAB_STEP,TAB_WIDTH=72,113,105
SECTORS=[
 ('SECTOR 01 · 00:00','행운 ×1.0',[0,1,2,4,5,6,7,11]),
 ('SECTOR 02 · 01:00','행운 ×1.2',[3,8,10,12,20,21]),
 ('SECTOR 03 · 02:00','행운 ×1.4',[15,22,23,25]),
 ('SECTOR 04 · 03:00','행운 ×1.6',[9,13,16,17,18,19]),
 ('SECTOR 05 · 04:00','행운 ×1.8',[9,17,18,19]),
 ('SECTOR 06 · 05:00','행운 ×2.0',[14,26]),
]
POSITIVE=(103,244,151);NEGATIVE=(255,94,119)
EFFECT_COLORS={'damage':(255,112,91),'rate':(255,203,92),'speed':(91,224,255),'velocity':(104,181,255),
 'hp':(104,244,170),'regen':(99,235,177),'shield':(232,244,255),'shield_regen':(161,255,249),'xp':(179,133,255),'crit':(255,108,190),
 'magnet':(111,226,255),'shots':(255,176,76),'freeze':(126,217,255),'incendiary':(255,126,62),'luck':(151,255,139),'chest_luck':(255,214,104),'buff_drop':(255,214,104)}
KEY_COLORS={'공격력':EFFECT_COLORS['damage'],'공격 속도':EFFECT_COLORS['rate'],'이동 속도':EFFECT_COLORS['speed'],
 '탄환 속도':EFFECT_COLORS['velocity'],'최대 체력':EFFECT_COLORS['hp'],'체력':EFFECT_COLORS['hp'],
 '보호막':EFFECT_COLORS['shield'],'방벽':EFFECT_COLORS['shield'],'경험치':EFFECT_COLORS['xp'],
 '치명타':EFFECT_COLORS['crit'],'드론':(255,189,71),'화염':EFFECT_COLORS['incendiary'],'빙결':EFFECT_COLORS['freeze']}

def rich_card_text(text_fn,value,x,y,width,effect,size=13,line_height=20,max_lines=3):
    """Draw compact card copy with natural word wrapping and colored tokens."""
    # Keep labels apart from their modifier, but bind the sign tightly to its value.
    value=re.sub(r'([가-힣A-Za-z]+)\s*([+\-])\s*(\d)',r'\1 \2 \3',str(value))
    value=re.sub(r'(%p?|초|회|발)(?=[가-힣A-Za-z])',r'\1 ',value)
    lines=[];line='';line_width=0.
    for word in re.findall(r'\S+\s*',str(value)):
        word_width=_segment_width(word,size)
        if line and line_width+word_width>width:
            lines.append(line.rstrip());line=word.lstrip();line_width=_segment_width(line,size)
        else:line+=word;line_width+=word_width
    if line:lines.append(line.rstrip())
    lines=lines[:max_lines]
    end_y=y
    for line_index,line in enumerate(lines):
        end_y=y-line_index*line_height
        _rich_card_line(text_fn,line,x,end_y,effect,size)
    return end_y

def _rich_card_line(text_fn,value,x,y,effect,size):
    pattern=r'([+\-](?=\s*\d)|→|\d+(?:\.\d+)?(?:%p?|초|회|발)|'+'|'.join(map(re.escape,sorted(KEY_COLORS,key=len,reverse=True)))+r')'
    parts=re.split(pattern,str(value));cursor=x
    after_sign=False
    for part in parts:
        if not part:continue
        if after_sign and part.isspace():
            after_sign=False
            continue
        if part=='→':
            start=cursor+2;end=cursor+size*1.5;cy=y+size*.45
            arcade.draw_line(start,cy,end,cy,(164,183,205),2)
            arcade.draw_triangle_filled(end,cy,end-size*.4,cy+size*.32,end-size*.4,cy-size*.32,(164,183,205))
            cursor+=size*1.8
            continue
        if part=='+':
            # The label-to-sign gap is 1.5 normal spaces. The sign-to-number
            # gap is half a space, consistently across every card.
            cursor+=size*.32;color=POSITIVE
            text_fn(part,cursor,y,size,color)
            cursor+=_segment_width(part,size)+size*.32
            after_sign=True
            continue
        elif part=='-':color=NEGATIVE
        elif part in KEY_COLORS:color=KEY_COLORS[part]
        elif re.match(r'^\d',part):color=(238,246,255)
        else:color=(164,183,205)
        text_fn(part,cursor,y,size,color)
        cursor+=_segment_width(part,size)

@lru_cache(maxsize=1024)
def _segment_width(value,size):
    # Use the same font metrics as the card renderer; hand-estimated widths
    # compressed Korean words and made modifiers appear glued to their labels.
    try:return arcade.Text(value,0,0,(255,255,255),size,font_name=('BM HANNA Pro','배달의민족 한나체 Pro','Malgun Gothic')).content_width
    except Exception:return sum(size*(1.25 if ord(char)>127 else (.65 if char.isspace() else .7)) for char in value)
ENEMIES=[
 '기본 추적형. 방향을 바꿀 때 관성이 남습니다. 옆으로 선회해 피하세요.',
 '작고 빠른 추적형. 체력은 낮으므로 다가오기 전에 제거하세요.',
 '크고 튼튼하지만 느리게 선회합니다. 몸체의 옆을 돌아가세요.',
 '처치하면 소형 운석 2개가 나옵니다. 가까이서 파괴할 때 주의하세요.',
 '주황색 통로를 예고한 뒤 매우 빠르게 장거리 돌진합니다. 통로의 옆으로 즉시 빠져나가세요.',
 '빠른 장거리 돌진을 계속 연쇄 사용합니다. 매번 0.45초 동안 다음 방향을 예고합니다.',
 '플레이어 방향으로 한 발씩 발사합니다. 시작부터 등장합니다.',
 '짧은 간격으로 연속 사격합니다. 한 자리에 멈추지 마세요.',
 '5발의 부채꼴 탄환을 발사합니다. 멀리서 탄환 사이를 통과하세요.',
 '분홍색 두 줄 예고 후 굵은 레이저를 발사합니다. 조준선 옆으로 이동하세요.',
 '5초마다 반경 180의 일반 적 강화\n이속 +8% / 최대 체력 +15%\n영구 유지 · 중첩 불가 · 매우 희귀하게 등장',
 '3분부터 등장합니다. 벽에 부딪힐 때마다 다시 가속하므로 이동 경로에서 벗어나세요.',
 '플레이어가 반경 150 안에 들어오면 정지합니다. 1초 동안 하얗게 충전한 뒤 폭발하며, 먼저 파괴해도 같은 범위가 폭발합니다.',
  '성간 파쇄자\n1단계 (100~50%): 레이저 3연사 · 돌진 · 탄막 · 플레이어 위치에 운석 소환\n소환 운석과 본체가 가는 레이저로 연결됩니다.\n2단계 (50% 이하): 탄막 지속 발사 · 넓은 레이저 · 운석을 3초 간격으로 3개 소환\n흡수 코어: 살아 있는 동안 본체 무적 · 파괴 시 보스 최대 체력 10% 피해\n8초 내 파괴 실패 시 보스가 10초 동안 공격을 더 자주 사용합니다.',
  '종말의 관측자\n1단계 (100~67%): 탄막 · 돌진 · 격자 레이저 · 유도탄\n2단계 (67% 이하): 회전 레이저 1개 추가\n3단계 (34% 이하): 회전 레이저 2개 · 공간 압축\n흡수 코어: 살아 있는 동안 본체 무적 · 파괴 시 보스 최대 체력 10% 피해\n8초 내 파괴 실패 시 보스가 10초 동안 공격을 더 자주 사용합니다.',
 '반경 200 안에서 앞을 막는 운석이 없으면 플레이어 탄환을 강제로 자기 코어에 꽂히게 합니다. 다른 운석이 경로를 막으면 끌림이 약해집니다.',
 '3초마다 파란 공허 장판을 남깁니다. 장판은 따당 두 번 연속 폭발한 직후 사라집니다.',
 '육각 파동 18개 변을 각각 파괴\n파동 속도 26 / 39 / 65\n회전 42°/초 · 매초 +5°/초',
 '예고 후 반경 190의 범위 피해와 24방향 탄막을 동시에 발사합니다.',
 '보라색 원에 순간이동하고 8방향 탄환을 발사합니다. 도착 지점을 미리 피하세요.',
 '이동 거리를 기준으로 자기 크기와 같은 불꽃을 일정 간격으로 남깁니다. 접촉 피해 30 후 5초 동안 초당 1의 화상 피해를 주며, 불길은 점점 작아집니다.',
 '5.6초마다 전용 외형의 빠른 부화체 3기를 최대 3회 생성합니다. 본체가 파괴될 때도 부화체 2기가 나옵니다.',
 '거리를 유지하며 조준 위치로 매우 빠른 한 발을 쏩니다. 발사음과 긴 탄환 잔상이 있으며 조준 후 방향은 고정됩니다.',
 '위성 3개로 자신을 보호합니다. 2초마다 주변 운석에 자신의 최대 체력 50%인 대형 방패를 4초간 줍니다.',
 '약 7~9초 안에 처치하면 등급 상자와 체력 15를 얻습니다. 상자는 같은 등급의 카드 3장을 숨겨 보여주며 선택한 한 장만 획득합니다.',
 '예고 후 반경 200까지 충격파가 퍼집니다. 고리 가장자리를 피해 이동하세요.',
 '화면 밖 접근 → 1.35초 경고\n초고속 돌진 → 5초 추격\n이탈 후 반복 · 통로 옆으로 회피'
]
EXPLAIN={
 'gravity':'큰 중력구가 적 탄환을 강하게 끌어당겨 흡수합니다. 중첩 시 중력구가 하나씩 늘어납니다.',
 'magnet':'적이 아니라 경험치 구슬의 수집 범위를 늘립니다. 한 번 끌리기 시작한 구슬은 가속해 따라옵니다.',
 'slow':'적 이동과 공격 주기를 늦춥니다. 플레이어는 정상 속도로 움직입니다.',
 'blast':'명중한 적 주변에 탄환 피해의 35%를 추가로 줍니다. 중첩하면 폭발 반경이 늘어납니다.',
 'chain':'명중한 적 가까이의 다른 적에게 탄환 피해의 35%를 전달합니다.',
 'orbit':'우주선 주위를 도는 위성이 닿은 적에게 지속 피해를 줍니다.',
 'nova':'8초마다 반경 250 안의 적에게 일반 공격 200% 피해를 주고, 같은 범위의 적 탄환을 지웁니다.',
 'storm':'화면 전체의 적에게 지속 피해를 줍니다. 따로 조준할 필요가 없습니다.',
 'sun':'3초마다 우주선 위치를 지나는 폭 113의 수직 광선으로 공격합니다.',
 'homing':'마우스 포인터에서 가장 가까운 적을 추적합니다. 기본 최대 유도각 30°, 추적 중첩당 +15°, 최대 60°입니다.',
 'drone':'호위 드론이 가까운 적을 자동 공격합니다. 표시되는 드론은 최대 7기입니다.',
 'creation':'적 처치 시 주변 폭발과 체력 회복이 발생하며 경험치 보너스가 증가합니다.',
 'judgment':'선택 즉시 전체 피해, 이후 5초마다 전체 공격이 발동합니다.',
 'shield':'체력보다 먼저 피해를 흡수합니다. 흰색 바와 +수치로 표시되고 기본 초당 0.5씩 재충전됩니다.',
 'shield_regen':'쉴드의 초당 재충전량을 늘립니다. 기본 재충전 0.5에 카드 수치가 더해집니다.',
 'pierce':'탄환이 적을 맞히고도 추가 적을 통과합니다. 궤도형 위성은 탄환을 막습니다.'}
EXPLAIN.update({
 'missile':'모든 플레이어 탄환이 명중 지점에서 범위 피해를 줍니다. 유도와 함께 쓰면 추적 폭발탄이 됩니다.',
 'freeze':'고정 반경의 얼음 지대를 생성해 운석과 적 탄환을 둔화시킵니다. 중첩하면 주기·범위·둔화율이 강화됩니다.',
 'cascade':'가까운 적으로 폭발이 연쇄됩니다. 중첩할 때마다 한 단계 더 이어집니다.',
 'incendiary':'3.5초간 적 최대 체력 비례 화염 피해를 줍니다. 화상 적은 모든 공격에 8% 더 큰 피해를 받고, 재명중하면 지속시간이 갱신됩니다.',
 'plasma':'탄환 크기와 직접 피해를 높입니다.',
 'shrapnel':'명중 지점에서 여러 방향으로 작은 탄환을 방출합니다.'})
EXPLAIN.update({
 'leech':'명중 피해 일부를 체력으로 회복합니다. 최대 체력을 넘지 않습니다.',
 'execute':'일반 적의 남은 체력이 기준 이하이면 즉시 처치합니다. 중첩하면 기준이 올라갑니다.',
 'knockback':'명중한 적의 관성에 우주선 반대 방향 힘을 더합니다.',
 'rebound':'명중 후 가장 가까운 다른 적에게 약한 탄환을 재발사합니다. 중첩하면 더 이어집니다.'})
EXPLAIN.update({
 'luck':'행운이 높을수록 상위 등급 카드의 가중치가 증가합니다.',
 'meteor':'7초마다 화면 안의 적 6기에게 유성이 떨어져 강한 폭발 피해를 줍니다.',
 'aegis':'보호막을 늘리고 체력 회복과 피격 후 무적 시간을 강화합니다.',
 'singularity':'9초마다 적 탄환을 소거하고 모든 적을 붕괴시켜 강한 피해를 줍니다.',
 'cataclysm':'선택 즉시 유성우를 호출하고 공격력과 최대 체력을 크게 강화합니다.'})

def load(path):
    values=DEFAULTS.copy()
    try:
        data=json.loads(path.read_text(encoding='utf-8'))
        if not isinstance(data,dict): return values
        for key in values:
            v=data.get(key,values[key])
            if isinstance(v,(int,float)) and math.isfinite(v): values[key]=max(1 if key=='animation' else 0,min(4 if key=='animation' else 1,v))
        found=data.get('discovered',[])
        if isinstance(found,list):values['discovered']=sorted({int(v) for v in found if isinstance(v,int) and 0<=v<len(METEORS)})
    except (OSError,ValueError,TypeError): pass
    return values

def save(w):
    try:
        temp=w.settings_path.with_suffix('.tmp')
        temp.write_text(json.dumps(w.settings,ensure_ascii=False,indent=2),encoding='utf-8')
        temp.replace(w.settings_path);w.settings_error=''
    except OSError: w.settings_error='설정 저장 실패: 이번 실행에만 적용됩니다.'

def comparison(game,u):
    s=game.player.stats;effect=u.effect
    if effect.startswith('special_'):
        return special_stage_text(u,game.owned.get(u.id,0))
    if effect=='magnet':
        before=100*(1+s['magnet']);after=100*(1+s['magnet']+u.value)
        return f'수집 반경 {before:g} → {after:g} (+{u.value*100:g}%)'
    if effect=='chest_luck':
        before=sum(value for tier,value in game.chest_tier_probabilities().items() if 2<=tier<=6)
        after=sum(value for tier,value in game.chest_tier_probabilities(luck_override=s['chest_luck']+u.value).items() if 2<=tier<=6)
        return f'레어 이상 상자 {before*100:.1f}% → {after*100:.1f}%'
    if effect=='shots':
        before=min(5,1+int(s['shots']))
        return f'발사 탄환 {before}발 → {min(5,before+int(u.value))}발'
    if effect=='freeze':
        rank=min(3,int(s['freeze']));radius=int((110+30*rank)*.75);slow=min(.90,(.30+.12*rank)*1.30)
        return f'현재 {max(1,4-rank)}초마다 · 반경 {radius} · 둔화 {slow*100:.0f}%'
    if effect=='incendiary':
        return f'현재 초당 최대 체력의 {(0.5+0.25*s["incendiary"]):.2f}% · 3.5초'
    if effect=='luck':
        before=1+int(game.elapsed//60)*.2+s['luck']
        return f'카드 행운 ×{before:.2f} → ×{before+u.value:.2f}'
    before=s[effect]
    if effect=='hp':before=game.player.max_hp
    percent={'damage','rate','speed','velocity','xp','crit','slow','leech','execute','knockback','buff_drop'}
    if effect in percent:
        unit='%p' if effect in ('crit','buff_drop') else '%'
        return f'현재 +{before*100:g}{unit} → +{(before+u.value)*100:g}{unit}'
    if effect=='hp':return f'최대 체력 {before:.0f} → {before+u.value:.0f}'
    if effect=='shield':return f'보호막 {before:.0f} → {before+u.value:.0f}'
    if effect in {'magnet','blast','hp','shield'}:return f'현재 +{before:.1f}' if effect=='magnet' and before%1 else f'현재 +{before:.0f}'
    if effect=='shield_regen':return f'초당 충전 {0.5+before:.1f} → {0.5+before+u.value:.1f}'
    count=game.owned.get(u.id,0)
    return f'현재 {count}중첩'

def description(u,count=0,game=None):
    result=u.description
    explanation=EXPLAIN.get(u.effect)
    if explanation and explanation!=u.description: result+='\n'+explanation
    if game is not None:
        change=comparison(game,u)
        if change:result+='\n'+change
    if count:
        result+=f'\n현재 보유: {count}장 / 중첩 한도 {u.cap}'
        if count>1: result+=f'\n한 장의 효과가 {count}회 적용되었습니다.'
    return result

def inventory(w,text,box):
    items=list(w.game.owned.items());w.inventory_hits=[]
    offset=min(w.inventory_scroll,max(0,len(items)-10));hovered=None
    for i,(uid,count) in enumerate(items[offset:offset+10]):
        u=BY_ID[uid];y=31+i*21
        label=f'{u.name} ×{count}';width=max(82,min(252,34+len(label)*12));left=1271-width
        if left<=w.mouse[0]<=1272 and y-3<=w.mouse[1]<=y+18:
            arcade.draw_lbwh_rectangle_outline(left,y-4,width,22,COLORS[u.tier],2);hovered=offset+i+1
        text(label,1260,y,11,COLORS[u.tier],anchor_x='right')
        w.inventory_hits.append((left,y-3,width,21,u,count))
    if hovered is not None:
        text(f'{hovered}/{len(items)}',1260,247,12,(72,230,231),anchor_x='right')
    elif len(items)>10:
        text('휠로 보유 카드 스크롤',1260,247,10,(155,175,195),anchor_x='right')

def cooldowns(w,text,box):
    """Bottom skill slots for passive skills that fire on a timer."""
    effects=[];seen=set()
    timed={'freeze','nova','sun','judgment','meteor','singularity'}
    for uid in w.game.owned:
        u=BY_ID.get(uid)
        if u and u.effect in timed and u.effect not in seen:
            effects.append((u.effect,u));seen.add(u.effect)
    if not effects:return
    size=48;gap=9;total=len(effects)*size+(len(effects)-1)*gap;start=640-total/2
    for i,(effect,u) in enumerate(effects):
        x=start+i*(size+gap);y=8
        remaining,period=w.game.cooldown_remaining(effect)
        ratio=0 if period<=0 else max(0,min(1,remaining/period))
        box(x,y,size,size,(10,20,34,235))
        # Dark cooldown curtain shrinks toward the bottom as the next activation approaches.
        if ratio>0:box(x,y,size,size*ratio,(2,6,13,175))
        arcade.draw_lbwh_rectangle_outline(x,y,size,size,COLORS[u.tier],2)
        text(u.name[:2],x+size/2,y+29,10,COLORS[u.tier],anchor_x='center')
        text(f'{remaining:.1f}',x+size/2,y+10,11,(235,244,255),anchor_x='center',bold=True)
        if x<=w.mouse[0]<=x+size and y<=w.mouse[1]<=y+size:
            tw=max(130,34+len(u.name)*13);tx=max(8,min(1272-tw,x+size/2-tw/2))
            box(tx,y+size+7,tw,27,(8,18,31,245));text(f'{u.name} · {remaining:.1f}초',tx+tw/2,y+size+14,11,COLORS[u.tier],anchor_x='center')

def buff_status(w,text,box):
    items=[(kind,left) for kind,left in w.game.active_buffs.items() if left>0]
    if w.game.phase_charges:items.insert(0,('phase',float(w.game.phase_charges)))
    if not items:return
    x=22;y=548
    for index,(kind,value) in enumerate(items[:9]):
        name,duration,color=BUFF_DATA[kind];left=x+index*58
        box(left,y,50,42,(7,16,30,225));arcade.draw_lbwh_rectangle_outline(left,y,50,42,color,2)
        text(name,left+25,y+22,10,color,anchor_x='center',bold=True)
        text(f'×{int(value)}' if kind=='phase' else f'{value:.1f}',left+25,y+6,9,(235,244,255),anchor_x='center')
        if left<=w.mouse[0]<=left+50 and y<=w.mouse[1]<=y+42:
            details={'luck':'버프 드롭률 +3%p','explosion':'화면 전체에 공격력 500% 피해','repair':'최대 체력의 25% 수리',
             'phase':'다음 피해 완전 차단 · 콤보 유지','rapid':'이동 속도 +40%','triple':'발사 탄환 +2',
             'pierce':'관통 +3','overcharge':'공격력 +50%','absorb':'모든 경험치 즉시 흡수'}
            label=details[kind];tw=max(190,44+len(label)*11);tx=max(8,min(1272-tw,left+25-tw/2))
            box(tx,y+49,tw,48,(7,16,30,248));arcade.draw_lbwh_rectangle_outline(tx,y+49,tw,48,color,2)
            suffix=f' · {int(value)}회' if kind=='phase' else f' · {value:.1f}초'
            text(name+suffix,tx+12,y+77,11,color,bold=True);text(label,tx+12,y+58,10,(225,237,248))

def tooltip(w,text,box):
    if w.state!='play' or w.game.cards: return
    x,y=w.mouse
    for rx,ry,rw,rh,u,count in w.inventory_hits:
        if rx<=x<=rx+rw and ry<=y<=ry+rh:
            tx=max(12,min(850,x-385));ty=max(42,min(465,y+12))
            box(tx,ty,380,185,(9,20,35,248))
            text(u.name+' / '+RARITIES[u.tier],tx+15,ty+152,16,COLORS[u.tier])
            text(description(u,count,w.game),tx+15,ty+121,13,(225,234,244),width=345,multiline=True,anchor_y='top')
            return

def entries(w):
    if w.panel_tab==2: return sorted(((BY_ID[k],n) for k,n in w.game.owned.items()),key=lambda v:(v[0].tier,v[0].name))
    if w.panel_tab==3: return [(u,w.game.owned.get(u.id,0)) for u in sorted(UPGRADES,key=lambda u:(u.tier,u.name,u.id))]
    if w.panel_tab==4:return sorted(enumerate(METEORS),key=lambda v:(v[1][5],v[0]))
    return []

def drag(w,x,y=None):
    if getattr(w,'catalog_drag',False) and y is not None:
        data=entries(w)
        if len(data)>11:
            max_scroll=max(0,len(data)-11);ratio=max(0,min(1,(500-y)/320))
            w.panel_scroll=w.panel_scroll_target=ratio*max_scroll
        return
    if w.slider is None:return
    value=max(0,min(1,(x-445)/530))
    w.settings[w.slider]=1+value*3 if w.slider=='animation' else value
    w.sync_music()

def click(w,x,y):
    if getattr(w,'give_up_confirm',False):
        if 275<=y<=333 and 390<=x<=620:w.confirm_give_up();return
        if 275<=y<=333 and 660<=x<=890:w.give_up_confirm=False;w.keys.clear();return
        return
    if 80<=y<=138 and 945<=x<=1185:
        w.state=w.pause_return;w.keys.clear();save(w);return
    if w.pause_return=='play' and 80<=y<=138 and 690<=x<=930:
        w.give_up_confirm=True;w.keys.clear();return
    for left,bottom,width,height,kind in getattr(w,'sector_hits',[]):
        if left<=x<=left+width and bottom<=y<=bottom+height:
            ordered=[index for index,_ in sorted(enumerate(METEORS),key=lambda value:(value[1][5],value[0]))]
            w.panel_tab=4;w.panel_cursor=ordered.index(kind);w.panel_scroll=w.panel_scroll_target=max(0,w.panel_cursor-4);return
    if 572<=y<=615:
        tab=int((x-TAB_LEFT)//TAB_STEP)
        if 0<=tab<len(TABS) and x<=TAB_LEFT+tab*TAB_STEP+TAB_WIDTH:w.panel_tab=tab;w.panel_page=0;w.panel_cursor=0;w.panel_scroll=w.panel_scroll_target=0
        return
    if w.panel_tab==0:
        if 165<=y<=191:
            for value,left in ((0.,445),(.5,615),(1.,785)):
                if left<=x<=left+155:
                    w.settings['quality']=value;save(w);return
        for i,(key,_) in enumerate(SLIDERS):
            if abs(y-(525-i*29))<13 and 430<=x<=995:
                w.slider=key;drag(w,x);return
    else:
        if 560<=x<=585 and 180<=y<=500:
            w.catalog_drag=True;drag(w,x,y);return

def display_percentages(probabilities):
    # Allocate the final rounding hundredths so displayed rows total 100.00%.
    points={t:int(p*10000) for t,p in probabilities.items()}
    missing=10000-sum(points.values()) if points else 0
    order=sorted(points,key=lambda t:probabilities[t]*10000-points[t],reverse=True)
    for t in order[:missing]:points[t]+=1
    return {t:p/100 for t,p in points.items()}

def current_probabilities(game):
    if game.cards and game.card_probabilities:return game.card_probabilities
    luck=1+int(game.elapsed//60)*.2+game.player.stats['luck']
    return tier_probabilities(game.owned,game.level,luck)

def draw_card_probability(w,text,box):
    """Compact probability overlay available directly from the upgrade screen."""
    probabilities=current_probabilities(w.game)
    displayed=display_percentages(probabilities)
    base_displayed=display_percentages(w.game.card_base_probabilities)
    box(330,145,620,338,(5,14,29,253))
    arcade.draw_lbwh_rectangle_outline(330,145,620,338,(72,230,231),2)
    text('현재 카드 뽑기 확률',640,438,24,(72,230,231),anchor_x='center')
    text(f'행운 ×{w.game.luck_multiplier:.2f}' + (' · 적용 전 → 10배 적용 후' if w.game.luck_roulette else ' · 상위 등급 가중치 보정'),640,410,14,(151,255,139),anchor_x='center')
    for tier in range(7):
        y=375-tier*27;chance=probabilities.get(tier,0.0);color=COLORS[tier]
        box(375,y,430,18,(28,44,63));box(375,y,430*chance,18,(*color,185))
        text(RARITIES[tier],390,y+3,13,(238,246,255))
        if chance:
            value=f'{displayed[tier]:.2f}%'
            if w.game.luck_roulette:
                base=base_displayed.get(tier,0)
                value=f'{base:.2f}% → {displayed[tier]:.2f}%'
            text(value,905 if w.game.luck_roulette else 785,y+3,13,color,anchor_x='right')
        else:
            locked='LV 8 잠금' if tier==6 and w.game.level<DIVINE_LEVEL else ('신성 카드 보유 중' if tier==6 else '선택 불가')
            text(f'0.00% · {locked}',785,y+3,12,(137,157,181),anchor_x='right')
    text(f'카드 1장 기준 평균 · 합계 {sum(probabilities.values())*100:.2f}%',640,187,14,(255,189,71),anchor_x='center')
    text('확률 버튼 또는 P를 눌러 닫기',640,159,12,(164,183,205),anchor_x='center')

def draw(w,text,box):
    box(50,65,1180,600,(6,15,29,250));text('일시정지 / 설정과 도감',90,632,23,(232,243,255))
    for i,name in enumerate(TABS):
        x=TAB_LEFT+i*TAB_STEP;box(x,572,TAB_WIDTH,43,(23,53,71) if w.panel_tab==i else (15,28,43))
        text(name,x+TAB_WIDTH/2,586,10,(100,231,230) if w.panel_tab==i else (184,201,222),anchor_x='center')
    if w.panel_tab==0:
        for i,(key,title) in enumerate(SLIDERS):
            y=525-i*29;v=w.settings[key];ratio=(v-1)/3 if key=='animation' else v
            text(title,110,y-5,15,(228,239,250))
            box(445,y-3,530,6,(43,59,76));box(445,y-3,530*ratio,6,(75,220,222))
            arcade.draw_circle_filled(445+530*ratio,y,8,(240,247,255))
            text(f'{v:.1f}×' if key=='animation' else f'{v*100:.0f}%',1060,y-6,14,(228,239,250))
        text('그래픽 품질',110,172,14,(228,239,250))
        for value,left,label in ((0.,445,'낮음'),(.5,615,'보통'),(1.,785,'높음')):
            active=w.settings.get('quality',1)==value
            box(left,165,155,26,(35,78,89) if active else (21,35,52))
            text(label,left+77,171,12,(100,231,230) if active else (184,201,222),anchor_x='center')
        text(w.settings_error or '드래그해 조절 · 자동 저장 · M 음소거 · F11 전체화면 / 창 모드',110,141,11,(164,183,205))
    elif w.panel_tab==1:
        stats=w.game.player.stats
        rows=[('공격력',f"{w.game.damage():.1f}"),('공격 속도',f"{2*min(4,1+stats['rate']):.1f}/초"),('탄환 수',str(1+int(stats['shots']))),('치명타',f"{min(80,5+stats['crit']*100):.1f}%"),('이동 속도',f"{210*min(2.2,1+stats['speed']):.0f}"),('최대 체력',f"{w.game.player.max_hp:.0f}"),('초당 수리',f"{stats['regen']:.1f}"),('쉴드',f"{w.game.player.shield:.0f}/{stats['shield']:.0f}"),('쉴드 충전',f"{.5+stats['shield_regen']:.1f}/초"),('관통',str(int(stats['pierce']))),('경험치 보너스',f"{stats['xp']*100:.0f}%"),('버프 드롭',f"{w.game.buff_drop_chance()*100:.1f}%"),('상자 감별',f"+{stats['chest_luck']*100:.0f}점"),('특수 효과',', '.join(BY_ID[k].name for k in w.game.owned if BY_ID[k].effect in ('gravity','nova','storm','sun','missile','freeze','cascade')) or '없음')]
        rows.insert(12,('경험치 수집',f"{100*(1+stats['magnet']):g} (+{stats['magnet']*100:g}%)"))
        stat_colors={'공격력':EFFECT_COLORS['damage'],'공격 속도':EFFECT_COLORS['rate'],'탄환 수':EFFECT_COLORS['shots'],
         '치명타':EFFECT_COLORS['crit'],'이동 속도':EFFECT_COLORS['speed'],'최대 체력':EFFECT_COLORS['hp'],
         '초당 수리':EFFECT_COLORS['regen'],'쉴드':EFFECT_COLORS['shield'],'관통':EFFECT_COLORS['velocity'],
         '경험치 보너스':EFFECT_COLORS['xp'],'드론':(255,189,71),'특수 효과':(179,115,255)}
        for i,(name,value) in enumerate(rows):
            x=105+(i//5)*360;y=520-(i%5)*68
            c=stat_colors.get(name,(72,230,231))
            box(x,y-12,330,48,(13,29,45));text(name,x+15,y+9,13,c);text(value,x+315,y+9,15,c,anchor_x='right')
    elif w.panel_tab in (2,3,4):
        data=entries(w);w.panel_cursor=max(0,min(w.panel_cursor,max(0,len(data)-1)))
        max_scroll=max(0,len(data)-11);w.panel_scroll=max(0,min(w.panel_scroll,max_scroll));w.panel_scroll_target=max(0,min(w.panel_scroll_target,max_scroll))
        start=int(w.panel_scroll);fraction=w.panel_scroll-start;visible=data[start:min(len(data),start+12)];selected=data[w.panel_cursor] if data else None
        for i,item in enumerate(visible):
            y=525-(i-fraction)*33
            if y<190 or y>540:continue
            if w.panel_tab in (2,3):
                u,count=item;name=u.name+(f'  ·  보유 중 ×{count}' if count else '');c=COLORS[u.tier]
            else:
                known=item[0] in w.game.discovered;name=item[1][0] if known else '???';c=meteor_color(item[0]) if known else (112,128,148)
            hover=not getattr(w,'give_up_confirm',False) and 90<w.mouse[0]<550 and y-7<w.mouse[1]<y+24
            active=(start+i)==w.panel_cursor
            if hover:w.panel_cursor=start+i;selected=item;active=True
            if active:box(90,y-7,460,30,(30,56,76));arcade.draw_lbwh_rectangle_outline(90,y-7,460,30,c,2)
            text(name,105,y,14,c)
            if w.panel_tab in (2,3): text(RARITIES[item[0].tier],530,y,11,c,anchor_x='right')
        if len(data)>11:
            track_y,track_h=180,320;thumb_h=max(34,track_h*11/len(data));thumb_y=track_y+(track_h-thumb_h)*(1-w.panel_scroll/max(1,max_scroll))
            box(560,track_y,8,track_h,(31,48,67));box(558,thumb_y,12,thumb_h,(72,230,231));arcade.draw_lbwh_rectangle_outline(558,thumb_y,12,thumb_h,(210,250,255),1)
        if selected is not None:
            if w.panel_tab in (2,3):
                u,count=selected;title=u.name;body=description(u,count,w.game);c=COLORS[u.tier]
                text(RARITIES[u.tier]+(' · 보유 중' if count else ''),595,487,12,c)
            else:
                i,row=selected;known=i in w.game.discovered;title=row[0] if known else '???';c=meteor_color(i) if known else (112,128,148)
                body=ENEMIES[i] if known else '아직 발견하지 못한 운석입니다.'
            text(title,595,518,22,c)
            boss_entry=w.panel_tab==4 and i in (13,14)
            text(body,595,467,12 if boss_entry else (14 if w.panel_tab==4 else 16),(211,226,240),width=550 if boss_entry else (275 if w.panel_tab==4 else 550),multiline=True,anchor_y='top')
            if w.panel_tab==4 and i in w.game.discovered:
                sector=int(w.game.elapsed//60);multiplier=(.8 if sector==0 else 1+sector*SECTOR_DAMAGE_GROWTH)
                contact=CONTACT_DAMAGE[i]*multiplier;ranged=RANGED_DAMAGE[i]*multiplier
                base_hp=row[1];low,high=base_hp*.8,base_hp*1.2
                bonus=(multiplier-1)*100
                sign='+' if bonus>=0 else ''
                stat_y=315 if i in (13,14) else 362
                text(f'접촉 피해  {contact:.0f}',595,stat_y,14,(255,93,130))
                text(f'주 공격 피해  {ranged:.0f}',595,stat_y-28,14,(255,189,71))
                text(f'체력  {low:.0f} - {high:.0f}  [ {sign}{bonus:.0f}% ]',595,stat_y-56,14,(104,244,170))
                mass='고정' if not math.isfinite(METEOR_MASS[i]) else f'{METEOR_MASS[i]:g}'
                text(f'최초 등장 {row[5]}초 · 크기별 ±20%',595,stat_y-84,13,(72,230,231))
                text(f'질량 {mass}',595,stat_y-112,13,(72,230,231))
                boss_preview=i in (13,14)
                preview_y=165 if boss_preview else 287
                preview_h=165
                box(925,preview_y,225,preview_h,(10,23,39))
                text('미리보기',1037,preview_y+preview_h-28,11,(145,174,201),anchor_x='center')
                visuals.enemy_preview(selected[0],1037,preview_y+(57 if boss_preview else 55),w.clock,text)
                if i==26:
                    text('등장 간격: max(12, 36 - 0.04 × (생존초 - 300))초',595,218,12,(164,183,205))
                    text('300초부터 등장 · 동시 1기 제한 없음',595,196,12,(164,183,205))
                elif i==17:
                    text('초기 크기: 본체의 0.5 / 0.75 / 1배',595,218,12,(164,183,205))
                    text('개체 생존 시간 기준 가속 · 본체 처치 시 파동 소멸',595,196,12,(164,183,205))
                elif i==10:
                    text('중첩 불가: 이속 +8% / 최대 체력 +15%',595,218,12,(164,183,205))
                    text('강화원·보스·급속 돌진체는 강화 제외',595,196,12,(164,183,205))
        else:text('아직 획득한 업그레이드가 없습니다.',110,485,17,(190,210,230))
        text(f'{w.panel_cursor+1} / {max(1,len(data))} · 휠 또는 스크롤 바',90,100,12,(72,230,231))
    elif w.panel_tab==5:
        text('버프 도감',105,522,24,(255,214,104));text(f'운석 처치 시 기본 {BUFF_DROP_BASE*100:.0f}% · 카드로 증가',105,478,13,(164,183,205))
        details={
         'luck':'18초 동안 버프 드롭률 +3%p', 'explosion':'획득 즉시 화면 전체 적에게 공격력 500% 피해',
         'repair':'획득 즉시 최대 체력의 25% 수리 · 실제 회복량 표시', 'phase':'다음 피해 완전 차단 · 콤보 유지 · 최대 3회',
         'rapid':'12초 동안 이동 속도 +40%', 'triple':'12초 동안 발사 탄환 +2',
         'pierce':'14초 동안 관통 +3', 'overcharge':'10초 동안 공격력 +50%',
         'absorb':'화면의 모든 경험치 구슬을 즉시 끌어당김'}
        for i,(kind,(name,duration,color)) in enumerate(BUFF_DATA.items()):
            col=i%3;row=i//3;x=105+col*355;y=380-row*101
            box(x,y,325,82,(12,28,44));arcade.draw_lbwh_rectangle_outline(x,y,325,82,color,2)
            text(name,x+18,y+52,16,color,bold=True);text(details[kind],x+18,y+19,11,(215,228,241),width=290,multiline=True)
    elif w.panel_tab==6:
        combo_tiers=(0,0,1,1,2,2,3,3,4,4,4,5,5,5,5,6)
        text('콤보',105,522,24,(72,230,231));text('운석을 연속으로 처치하면 점수 배율이 상승합니다. 피해를 받으면 초기화됩니다.',105,478,13,(164,183,205))
        for i,(need,mult) in enumerate(zip(COMBO_THRESHOLDS,COMBO_MULTIPLIERS)):
            col=i//8;row=i%8;x=105+col*540;y=432-row*42
            tier=combo_tiers[i]
            color=COLORS[tier];box(x,y,490,30,(13,29,45));box(x,y,5,30,color)
            text(f'{need:,} 콤보',x+18,y+7,13,color);text(f'{mult:g}x · {RARITIES[tier]}',x+470,y+7,13,color,anchor_x='right')
        text('위상 버프가 막은 피해는 콤보를 끊지 않습니다.',105,88,13,BUFF_DATA['phase'][2])
    elif w.panel_tab==7:
        w.sector_hits=[]
        text('섹터 예보',105,526,25,(72,230,231));text('운석 이름을 클릭하면 운석 도감으로 이동합니다.',105,495,13,(164,183,205))
        for row,(title,luck,kinds) in enumerate(SECTORS):
            y=450-row*61;color=COLORS[min(6,row+2)]
            box(90,y-10,1060,56,(13,29,45));text(title,110,y+19,15,color);text(luck,300,y+19,14,(151,255,139))
            cursor=410
            for kind in kinds:
                name=METEORS[kind][0] if kind in w.game.discovered else '???';width=max(54,20+len(name)*14)
                box(cursor,y+3,width,25,(24,48,65));text(name,cursor+width/2,y+9,12,meteor_color(kind),anchor_x='center')
                w.sector_hits.append((cursor,y+3,width,25,kind));cursor+=width+8
        text('매 분 행운이 +20%씩 상승하며, 카드 행운 강화는 이 값에 추가됩니다.',105,112,14,(211,226,240))
    elif w.panel_tab==8:
        metrics=run_metrics(w.game);earned=evaluate(metrics)
        text('배지 도감',90,526,25,(72,230,231))
        text(f'현재 출격에서 달성한 배지 {sum(tier>0 for tier in earned.values())} / {len(BADGES)} · 더 높은 조건을 달성하면 등급이 올라갑니다.',90,494,13,(164,183,205))
        hovered=None
        for index,badge in enumerate(BADGES):
            col=index%4;row=index//4
            x,y=90+col*280,370-row*112
            w.draw_badge(badge,earned.get(badge.id,0),metrics.get(badge.metric),x,y)
            if x<=w.mouse[0]<=x+260 and y<=w.mouse[1]<=y+102:hovered=badge
        if hovered is not None:
            # Follow the cursor, then flip to the other side only at an edge.
            mx,my=w.mouse;tx=mx+18 if mx+18+430<=1170 else mx-448
            ty=my+18 if my+18+172<=565 else my-190
            tx=max(65,min(740,tx));ty=max(145,min(390,ty))
            box(tx,ty,430,196,(5,15,29,250));arcade.draw_lbwh_rectangle_outline(tx,ty,430,196,(72,230,231),2)
            text(hovered.name+' · 등급 조건',tx+16,ty+164,16,(232,243,255),bold=True)
            text(hovered.description,tx+16,ty+139,11,(164,183,205),width=398)
            for index,need in enumerate(hovered.thresholds):
                label=TIER_NAMES[index+1]
                condition=f'{need:g}초 이내' if hovered.lower_is_better else f'{need:,} 이상'
                text(f'{label}  {condition}',tx+18+(index%2)*200,ty+91-(index//2)*30,13,TIER_COLORS[index+1])
    else:
        probabilities=current_probabilities(w.game)
        lucky=tier_probabilities(w.game.owned,w.game.level,max(1,w.game.luck_multiplier)*10,2)
        chest=w.game.chest_tier_probabilities('treasure')
        columns=((105,'현재 카드',probabilities),(465,'10배 카드',lucky),(825,'보물 상자',chest))
        text('뽑기 확률',105,526,25,(72,230,231))
        text(f'카드 행운 ×{w.game.luck_multiplier:.2f} · 상자 감별 +{w.game.player.stats["chest_luck"]*100:.0f}점 · 스페셜 {SPECIAL_CHEST_CHANCE*100:.0f}% 고정',105,493,14,(151,255,139))
        for x,title,values in columns:
            shown=display_percentages(values);text(title,x,452,16,(238,246,255),bold=True)
            for tier in range(8 if title=='보물 상자' else 7):
                chance=values.get(tier,0);y=408-tier*38;color=COLORS[tier]
                box(x,y,315,25,(18,34,50));box(x,y,315*chance,25,(*color,150))
                text(RARITIES[tier],x+10,y+5,12,color);text(f'{shown.get(tier,0):.2f}%',x+302,y+5,12,(238,246,255),anchor_x='right')
        text('10배 카드는 레어 이상 보장 · 보물 상자 확률은 현재 섹터 기준',105,92,12,(164,183,205))
    w.button('계속 / ESC',945,80,240)
    if w.pause_return=='play':w.button('포기 / Q',690,80,240)
    if getattr(w,'give_up_confirm',False):
        box(0,0,1280,720,(0,0,0,175));box(350,235,580,250,(10,23,39,250))
        arcade.draw_lbwh_rectangle_outline(350,235,580,250,(72,230,231),2)
        text('정말로 포기하시겠습니까?',640,410,24,(238,246,255),anchor_x='center',bold=True)
        text('현재 진행 상황을 종료하고 결과 화면으로 이동합니다.',640,365,14,(164,183,205),anchor_x='center')
        w.button('포기하기 / Q',390,275,230);w.button('취소 / ESC',660,275,230)
