"""카드별 등급 추첨. 효과와 표시 문구는 같은 데이터에서 생성한다."""
from dataclasses import dataclass
import random
from config import WEIGHTS, DIVINE_LEVEL

@dataclass(frozen=True)
class Upgrade:
    id: str
    name: str
    tier: int
    effect: str
    value: float
    description: str
    cap: int = 5

UPGRADES = []
BASE = [
 ('power','항성 화력 증폭','damage',.12,'공격력 +{v}%'),
 ('rapid','초고속 장전','rate',.12,'공격 속도 +{v}%'),
 ('engine','이온 엔진','speed',.07,'이동 속도 +{v}%'),
 ('hull','강화 장갑','hp',15,'최대 체력 +{v}, 같은 양 회복'),
 ('velocity','가속 탄환','velocity',.12,'탄환 속도 +{v}%'),
 ('study','우주 분석','xp',.10,'경험치 획득 +{v}%'),
 ('critical','정밀 조준','crit',.03,'치명타 확률 +{v}%p'),
 ('repair','자가 수리','regen',.3,'초당 체력 +{v} 회복'),
 ('magnet','중력 수집기','magnet',.105,'경험치 수집 반경 +{v}%'),
 ('shield','에너지 방벽','shield',12,'보호막 최대치 +{v}, 즉시 충전'),
 ('shield_charge','쉴드 충전 회로','shield_regen',.06,'쉴드 초당 충전 +{v}'),
 ('supply','보급 탐색','buff_drop',.001,'버프 드롭률 +{v}%p'),
]
for tier in range(5):
    mult = [1,1.5,2.2,3.2,4.5][tier]
    for uid,name,effect,value,desc in BASE:
        raw=value*mult
        if effect in ('hp','shield'):
            val=max(5,round(raw/5)*5)
        elif effect=='buff_drop':
            val=round(raw,4)
        elif effect in ('damage','rate','speed','velocity','xp','crit'):
            val=round(raw*100)/100
        elif effect=='magnet':
            val=round(raw,3)
        elif effect=='shield_regen':
            val=round(raw,2)
        else:
            val=round(raw,1)
        shown = (f'{val*100:.2f}'.rstrip('0').rstrip('.') if effect in ('buff_drop','magnet') else (int(round(val*100)) if effect in ('damage','rate','speed','velocity','xp','crit') else (int(val) if float(val).is_integer() else val)))
        UPGRADES.append(Upgrade(f'{uid}_{tier}',name,tier,effect,val,desc.format(v=shown)))

SPECIAL = [
 ('chest_luck','상자 감별',2,'chest_luck',.10,'보물 운석 상자에서 레어 이상이 나올 확률 증가',3),
 ('greater_chest_luck','정밀 감별',4,'chest_luck',.20,'보물 운석 상자에서 레어 이상이 나올 확률 크게 증가',2),
 ('missile','유도 폭발탄',3,'missile',1,'탄환 명중 시 반경 폭발 피해',3),
 ('freeze','빙결 장판',3,'freeze',1,'3초마다 빙결 지대 생성 · 중첩 시 주기 1초 감소, 범위 증가',3),
 ('cascade','연쇄 폭발',4,'cascade',1,'명중 시 가까운 적에게 폭발이 연쇄',3),
 ('incendiary','성운 소이탄',2,'incendiary',1,'3.5초간 적 최대 체력 비례 화염 피해 · 재명중 시 지속시간 갱신',3),
 ('plasma','중입자 플라즈마',3,'plasma',1,'탄환 크기 증가, 공격력 +35%',3),
 ('shrapnel','성간 파편탄',3,'shrapnel',1,'명중 시 사방으로 파편 탄환 방출',3),
 ('leech','생체 흡수탄',3,'leech',1,'운석 처치 시 체력 +2 회복',3),
 ('execute','공허 처형탄',4,'execute',1,'체력이 낮은 일반 적을 즉시 처형',3),
 ('knockback','반중력 탄두',2,'knockback',1,'명중한 적을 우주선 반대 방향으로 밀침',3),
 ('rebound','도탄 코어',3,'rebound',1,'명중 후 가까운 다른 적에게 재발사',3),
 ('double','쌍열 포신',3,'shots',1,'발사 탄환 +1 (기본 강화 최대 3발)',2),
 ('pierce','관통 코어',1,'pierce',1,'탄환 관통 횟수 +1',3),
 ('burst','폭발 탄두',2,'blast',30,'명중 시 반경 30 추가, 주변에 35% 피해',3),
 ('seek','추적 프로세서',2,'homing',1,'마우스 기준 추적 · 최대 유도각 30°',1),
 ('chain','연쇄 번개',2,'chain',1,'명중 시 주변 적 1기 추가에 35% 피해',3),
 ('drone','호위 드론',2,'drone',1,'자동 조준 드론 +1',3),
 ('orbit','궤도 위성',3,'orbit',1,'대형 회전 위성 +1, 접촉 적에게 초당 공격력 700% 피해',3),
 ('nova','정화 파동',3,'nova',1,'8초마다 반경 250에 일반 공격 200% 피해 · 범위 내 적 탄환 제거',3),
 ('gravity','중력 방벽',3,'gravity',1,'궤도 중력구가 적 탄환을 흡수',2),
 ('rage','최후의 저항',3,'rage',1,'체력 40% 이하에서 공격력 +80%',1),
 ('boss','행성 파괴자',4,'boss',1,'보스에게 주는 피해 +100%',2),
 ('twin','분신 전투기',4,'drone',3,'호위 드론 +3',1),
 ('sun','태양광선',5,'sun',1,'3초마다 폭 113의 수직 관통 광선 발사',2),
 ('time','시간 왜곡',5,'slow',.35,'적 이동 및 공격 진행 속도 35% 감소',1),
 ('storm','우주 폭풍',5,'storm',1,'화면 전체 적에게 초당 공격력 80% 피해',2),
 ('revive','불사 프로토콜',5,'revive',1,'사망 시 최대 체력으로 1회 부활',1),
 ('heart','초신성의 심장',5,'heart',1,'체력 +100, 공격력 +80%, 초당 회복 +2',1),
 ('luck','별의 예지',5,'luck',.25,'카드 뽑기 행운 +25% · 추가 추첨 확률이 늘어납니다',3),
 ('meteor','유성우',5,'meteor',1,'7초마다 적 밀집 지역에 유성우 6발을 떨어뜨립니다',1),
 ('aegis','성운 방주',5,'aegis',1,'보호막 +80, 초당 체력 회복 +1.5, 피격 무적 시간 증가',1),
 ('judgment','천상의 심판',6,'judgment',1,'즉시 전체 3000 피해, 이후 5초마다 심판',1),
 ('nebula','무한 성운의 권능',6,'nebula',1,'탄환 +4, 공격 속도 +120%, 이동 속도 +30%',1),
 ('creation','창조의 빛',6,'creation',1,'처치 시 주변 폭발, 체력 +2, 경험치 +50%',1),
 ('ruler','은하 절대자',6,'ruler',1,'공격력 +150%, 드론 +3, 방벽 +100, 부활 +1',1),
 ('celestial_luck','천구의 축복',6,'luck',.60,'카드 뽑기 행운 +60% · 높은 등급 카드 출현 기회 증가',1),
 ('singularity','사건의 지평선',6,'singularity',1,'9초마다 적 탄환을 지우고 모든 적에게 강한 중력 붕괴 피해',1),
 ('cataclysm','별의 종언',6,'cataclysm',1,'즉시 유성우를 호출하고 공격력 +120%, 최대 체력 +120',1),
 ('pulse_cell','과충전 펄스 셀',1,'rate',.18,'공격 속도 +18%',5),
 ('lucky_shard','행운 파편',1,'luck',.04,'카드 뽑기 행운 +4%',5),
 ('alloy','성간 합금',1,'hp',25,'최대 체력 +25',5),
 ('aim_module','궤도 조준기',2,'crit',.07,'치명타 확률 +7%p',4),
 ('charge_core','고밀도 전하핵',2,'damage',.26,'공격력 +26%',4),
  ('vacuum','진공 포획기',2,'magnet',.225,'경험치 수집 반경 +22.5%',4),
 ('scatter','산개 포신',2,'shots',1,'발사 탄환 +1',2),
 ('thermal','열핵 장전',2,'incendiary',1,'화염 피해 +1중첩',3),
 ('reactor','쌍성 반응로',3,'damage',.38,'공격력 +38%',3),
 ('medbay','구조 드론',3,'regen',1.1,'초당 체력 +1.1 회복',3),
 ('glacier','빙하 코어',3,'freeze',1,'빙결 장판 주기 1초 감소',3),
 ('gravity_well','중력 우물',3,'gravity',1,'중력장 위력 +1',2),
 ('flare','플레어 탄두',3,'blast',35,'폭발 반경 +35',3),
 ('bastion','성간 요새',4,'shield',55,'보호막 최대치 +55',3),
 ('hunter','성운 사냥꾼',4,'homing',1,'최대 유도각 +15° (최대 60°)',2),
 ('vanguard','선봉 편대',4,'drone',2,'호위 드론 +2',2),
 ('arc','아크 도약',4,'rebound',1,'도탄 횟수 +1',3),
 ('stellar_drive','항성 도약로',4,'speed',.32,'이동 속도 +32%',3),
 ('solar_forge','태양 단조',5,'damage',.75,'공격력 +75%',2),
 ('astral_fortress','성간 성채',5,'shield',120,'보호막 최대치 +120',2),
 ('eternal_orbit','영원의 궤도',5,'orbit',3,'회전 위성 +3',1),
 ('lucky_constellation','행운 성좌',5,'luck',.35,'카드 뽑기 행운 +35%',2),
 ('void_cannon','공허 포신',5,'pierce',4,'탄환 관통 횟수 +4',1),
 ('nova_engine','천공의 가속',6,'rate',1.44,'공격 속도 +144%',1),
 ('immortal_hull','불멸의 선체',6,'hp',260,'최대 체력 +260',1),
 ('star_luck','별무리의 가호',6,'luck',1.0,'카드 뽑기 행운 +100%',1),
 ('celestial_orbit','천체 고리',6,'orbit',6,'회전 위성 +6',1),
]
# Stronger luck upgrades, with descriptions generated from the applied value.
SPECIAL=[(uid,name,tier,effect,round(value*3,3),
          f'카드 뽑기 행운 +{value*300:g}%' if effect=='luck' else desc,cap)
         if effect=='luck' else (uid,name,tier,effect,value,desc,cap)
         for uid,name,tier,effect,value,desc,cap in SPECIAL]
UPGRADES += [Upgrade(*row) for row in SPECIAL]

# 스페셜은 일반~신성의 상하 관계에 포함되지 않는 별도 규칙 카드다.
# value는 단계당 적용량이며, 같은 카드를 다시 선택하면 다음 단계가 열린다.
SPECIAL_UPGRADES = [
 Upgrade('special_reroll','선택 재구성',7,'special_reroll',1,'카드 한 장을 우클릭해 다시 뽑는 횟수 +1',3),
 Upgrade('special_score','점수 증폭',7,'special_score',.5,'현재 점수를 즉시 1.5배로 증폭합니다.',3),
 Upgrade('special_wish','소원 성취',7,'special_wish',1,'다음 뽑기에서 전설 이하 고등급 카드 3장을 제시합니다.',3),
 Upgrade('special_combo','콤보 보존',7,'special_combo',1,'피해로 인한 콤보 초기화를 1회 막습니다.',3),
]
UPGRADES += SPECIAL_UPGRADES
BY_ID = {u.id:u for u in UPGRADES}

def available_cards(owned,level,min_tier=0):
    return [u for u in UPGRADES if min_tier<=u.tier<7 and owned.get(u.id,0)<u.cap
            and (u.tier!=6 or level>=DIVINE_LEVEL)]

def special_choices(owned,rng=None):
    rng=rng or random
    pool=[u for u in SPECIAL_UPGRADES if owned.get(u.id,0)<u.cap]
    return rng.sample(pool,min(3,len(pool)))

def special_stage_text(u,stage):
    stage=max(0,min(u.cap,stage))
    if u.effect=='special_reroll': values=('선택 재추첨 1회','선택 재추첨 2회','선택 재추첨 3회')
    elif u.effect=='special_score': values=('현재 점수 ×1.5','현재 점수 ×2.25','현재 점수 ×3.38')
    elif u.effect=='special_wish': values=('다음 뽑기 전설 선택','다음 뽑기 신화 선택','다음 뽑기 신성 선택')
    elif u.effect=='special_combo': values=('콤보 보호 1회','콤보 보호 2회','콤보 보호 3회')
    else: values=('1단계','2단계','3단계')
    current='미보유' if stage==0 else values[stage-1]
    next_value='최대 단계' if stage>=u.cap else values[stage]
    return f'{stage}단계: {current}  →  {min(u.cap,stage+1)}단계: {next_value}'

def rarity_distribution(counts,lucky=1.0):
    """One weighting rule for both real draws and exact displayed marginals."""
    bonus=max(0.,float(lucky)-1.)
    weights={t:WEIGHTS[t]*(1+bonus*t*.75) for t,n in enumerate(counts) if n}
    total=sum(weights.values())
    return {t:w/total for t,w in weights.items()} if total else {}

def tier_probabilities(owned,level,lucky=1.0,min_tier=0):
    # Exact expected distribution across three shuffled, non-duplicate cards.
    # Enumerating tier counts also handles a tier with only one card remaining.
    from functools import lru_cache
    pool=available_cards(owned,level,min_tier)
    counts=tuple(sum(u.tier==t for u in pool) for t in range(7))
    count=min(3,len(pool))
    @lru_cache(None)
    def expected(counts,left):
        result=[0.]*7
        if not left:return tuple(result)
        for tier,prob in rarity_distribution(counts,lucky).items():
            remaining=list(counts);remaining[tier]-=1
            tail=expected(tuple(remaining),left-1)
            for t in range(7):result[t]+=prob*((t==tier)+tail[t])
        return tuple(result)
    return {t:v/count for t,v in enumerate(expected(counts,count)) if v>0} if count else {}

def choices(owned,level,rng=None,lucky=1.0,min_tier=0):
    rng=rng or random
    pool=available_cards(owned,level,min_tier)
    result=[]
    for _ in range(min(3,len(pool))):
        counts=tuple(sum(u.tier==t for u in pool) for t in range(7))
        probs=rarity_distribution(counts,lucky)
        tier=rng.choices(list(probs),weights=list(probs.values()))[0]
        card=rng.choice([u for u in pool if u.tier==tier])
        result.append(card);pool.remove(card)
    (rng.shuffle if hasattr(rng,'shuffle') else random.shuffle)(result)
    return result
