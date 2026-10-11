"""Run badge definitions, evaluation and compact display helpers."""
from dataclasses import dataclass

@dataclass(frozen=True)
class Badge:
    id: str
    name: str
    metric: str
    thresholds: tuple
    lower_is_better: bool=False
    description: str=''

BADGES=(
 Badge('score','최고 점수','score',(10_000,30_000,70_000,140_000,280_000),False,'한 번의 출격에서 획득한 최종 점수입니다.'),
 Badge('survival','생존 시간','elapsed',(180,300,450,600,780),False,'한 번의 출격에서 살아남은 시간입니다.'),
 Badge('kills','운석 파괴','kills',(100,250,500,900,1_500),False,'플레이어가 직접 파괴한 모든 운석 수입니다.'),
 Badge('damage','누적 피해','damage',(25_000,80_000,200_000,500_000,1_000_000),False,'플레이어가 적에게 준 총 피해량입니다.'),
 Badge('combo','최고 콤보','max_combo',(50,125,300,700,1_500),False,'피해로 끊기기 전에 이어간 최고 연속 처치 수입니다.'),
 Badge('mid_speed','중간 보스','mid_boss_time',(120,90,65,45,30),True,'중간 보스를 제한 시간 안에 처치하면 획득합니다.'),
 Badge('final_speed','최종 보스','final_boss_time',(240,180,135,95,65),True,'최종 보스를 제한 시간 안에 처치하면 획득합니다.'),
 Badge('rush','급속 돌진체','rush_kills',(1,2,4,8,15),False,'최종 보스 이후 등장하는 초고속 연쇄 돌진 운석 처치 수입니다.'),
 Badge('chests','보물 상자','chests_opened',(1,3,6,10,18),False,'보스 또는 보물 운석이 떨어뜨린 상자를 연 횟수입니다.'),
 Badge('cards','고등급 카드','high_cards',(1,3,6,10,18),False,'전설·신화·신성·스페셜 카드를 획득한 수입니다.'),
 Badge('powers','파워 획득','powers_collected',(2,5,10,16,25),False,'운석이 떨어뜨린 일시 강화 버프를 획득한 수입니다.'),
 Badge('level','도달 레벨','level',(10,20,30,45,60),False,'한 번의 출격에서 도달한 최고 레벨입니다.'),
)

TIER_NAMES=('미획득','동','은','금','다이아','스페셜')
TIER_COLORS=((82,91,105),(197,119,68),(205,218,235),(255,196,56),(116,238,255),(255,67,139))

def run_metrics(game):
    return dict(score=int(game.score),elapsed=round(game.elapsed,2),kills=game.kills,
        damage=int(game.total_damage),max_combo=game.max_combo,mid_boss_time=game.mid_boss_time,
        final_boss_time=game.final_boss_time,rush_kills=game.rush_kills,
        chests_opened=game.chests_opened,high_cards=game.high_cards,
        powers_collected=game.powers_collected,level=game.level)

def tier_for(badge,value):
    if value is None:return 0
    if badge.lower_is_better:
        return max((i+1 for i,need in enumerate(badge.thresholds) if value<=need),default=0)
    return max((i+1 for i,need in enumerate(badge.thresholds) if value>=need),default=0)

def evaluate(metrics):
    return {badge.id:tier_for(badge,metrics.get(badge.metric)) for badge in BADGES}

def format_value(badge,value):
    if value is None:return '미달성'
    if badge.metric in ('elapsed','mid_boss_time','final_boss_time'):
        return f'{value:.1f}초'
    return f'{int(value):,}'

def next_requirement(badge,tier):
    if tier>=5:return '최고 등급 달성'
    need=badge.thresholds[tier]
    return f'{need:g}초 이내' if badge.lower_is_better else f'{need:,} 이상'

def assign_red_orders(current_badges,rows,participant_name):
    """Special-badge ordinal is acquisition order, never the metric ranking."""
    result={}
    for badge in BADGES:
        if current_badges.get(badge.id,0)<5:continue
        prior=[]
        for row in sorted(rows,key=lambda r:(r.get('date',''),r.get('id',''))):
            if (row.get('badges') or {}).get(badge.id,0)>=5 and row.get('name') not in prior:
                prior.append(row.get('name'))
        if participant_name in prior:result[badge.id]=prior.index(participant_name)+1
        else:result[badge.id]=len(prior)+1
    return result
