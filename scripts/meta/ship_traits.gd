extends RefCounted
## P8-09 (User Rework v3): 168 Bespoke Ship Level Special Upgrades (14 ships x 12 levels across Lv.3..30).
## - Every ship has tailored signature upgrades on BOTH non-5-multiple (Lv.3, 8, 12, 18, 22, 27) and 5-multiple
##   (Lv.5, 10, 15, 20, 25, 30) levels that amplify its own kit strengths & open diverse builds.
## - Rules enforced by unit tests:
##   * No ship ever holds both `close_dmg` and `far_dmg`.
##   * No useless weapon mismatches (e.g. Flare never gets `bonus_shots`; Titan never gets `dash_atk`).
##   * Lv.0..2 grants empty trait mods so fresh Lv.0 baseline/snapshot runs stay 100% unchanged.

const Ships = preload("res://scripts/core/ships.gd")

const MILESTONES := [3, 5, 8, 10, 12, 15, 18, 20, 22, 25, 27, 30]

const TRAITS := {
	"orion": [
		{"lv": 3, "id": "tr_orion_3", "name": "집중 조준 강화", "desc": "[기체 강화] 집중 상태 공격력 보너스 +15% 추가", "mods": {"mech_focus_atk": 0.15}},
		{"lv": 5, "id": "tr_orion_5", "name": "균형 추진", "desc": "[기체 강화] 대시 스태미나 +1칸", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 8, "id": "tr_orion_8", "name": "빠른 집중", "desc": "[기체 강화] 집중 발동 대기시간 3초 → 2초 단축", "mods": {"mech_focus_fast": 1.0}},
		{"lv": 10, "id": "tr_orion_10", "name": "궤도 가속", "desc": "특전 게이지 충전 +20%", "mods": {"perk": 0.20}},
		{"lv": 12, "id": "tr_orion_12", "name": "확장 포열", "desc": "[무기 강화] 주포 발사 수 +1발", "mods": {"bonus_shots": 1.0}},
		{"lv": 15, "id": "tr_orion_15", "name": "시간 왜곡 증폭", "desc": "[궁 강화] 역행 충격파 피해 +50% · 봉쇄 +1초", "mods": {"ult_power": 0.50, "ult_dur": 1.0}},
		{"lv": 18, "id": "tr_orion_18", "name": "원거리 정밀 탄두", "desc": "[특수] 420px 이상 먼 적에게 추가 피해 +18%", "mods": {"far_dmg": 0.18}},
		{"lv": 20, "id": "tr_orion_20", "name": "시간 동조", "desc": "궁극기 충전 +15%", "mods": {"ult": 0.15}},
		{"lv": 22, "id": "tr_orion_22", "name": "선제 조준", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +20%", "mods": {"first_hit_dmg": 0.20}},
		{"lv": 25, "id": "tr_orion_25", "name": "성간 내구", "desc": "받는 피해 -4%", "mods": {"dmg_reduce": 0.04}},
		{"lv": 27, "id": "tr_orion_27", "name": "시간 방벽", "desc": "[기체 강화] 역행 도착 후 2초간 받는 피해 50% 감소", "mods": {"mech_rewind_guard": 2.0}},
		{"lv": 30, "id": "tr_orion_30", "name": "완벽한 항성", "desc": "[마스터리] 출격 시작 시 궁극기 50% 충전 · 공격력 +10%", "mods": {"start_ult_pct": 0.50, "damage": 0.10}},
	],
	"flare": [
		{"lv": 3, "id": "tr_flare_3", "name": "초근접 열풍", "desc": "[특수] 260px 이내 가까운 적에게 화염 추가 피해 +16%", "mods": {"close_dmg": 0.16}},
		{"lv": 5, "id": "tr_flare_5", "name": "고압 연료관", "desc": "[기체 강화] 화염 방사 사거리 +18%", "mods": {"mech_1": 1.0}},
		{"lv": 8, "id": "tr_flare_8", "name": "화상 가속 연소", "desc": "[기체 강화] 화상 상태 적에게 모든 피해 +20%", "mods": {"burn_target_dmg": 0.20}},
		{"lv": 10, "id": "tr_flare_10", "name": "열기 가속", "desc": "특전 게이지 충전 +20%", "mods": {"perk": 0.20}},
		{"lv": 12, "id": "tr_flare_12", "name": "광각 화염 노즐", "desc": "[무기 강화] 화염 방사 부채꼴 각도 +30% 확장", "mods": {"mech_2": 1.0}},
		{"lv": 15, "id": "tr_flare_15", "name": "태양 플레어", "desc": "[궁 강화] 태양 폭발 지속 +2.5초 · 화염 피해 +25%", "mods": {"ult_dur": 2.5, "ult_power": 0.25}},
		{"lv": 18, "id": "tr_flare_18", "name": "지속 점화", "desc": "[기체 강화] 화염 방사의 화상 지속시간 +1.5초", "mods": {"mech_3": 1.5}},
		{"lv": 20, "id": "tr_flare_20", "name": "태양 코어", "desc": "궁극기 충전 +15%", "mods": {"ult": 0.15}},
		{"lv": 22, "id": "tr_flare_22", "name": "재 점화", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +25%", "mods": {"low_hp_dmg": 0.25}},
		{"lv": 25, "id": "tr_flare_25", "name": "화염 폭풍", "desc": "보스 피해 +12%", "mods": {"boss_dmg": 0.12}},
		{"lv": 27, "id": "tr_flare_27", "name": "화염 폭주", "desc": "[무기 강화] 화염 방사 기본 피해 +20%", "mods": {"mech_4": 0.20}},
		{"lv": 30, "id": "tr_flare_30", "name": "초신성 점화", "desc": "[마스터리] 출격 시작 시 궁극기 50% 충전 · 대시 +1칸", "mods": {"start_ult_pct": 0.50, "bonus_dash_cells": 1.0}},
	],
	"splitter": [
		{"lv": 3, "id": "tr_splitter_3", "name": "근접 산개탄", "desc": "[특수] 260px 이내 가까운 적에게 추가 피해 +15%", "mods": {"close_dmg": 0.15}},
		{"lv": 5, "id": "tr_splitter_5", "name": "과충전 축전기", "desc": "[기체 강화] 특전 게이지 충전 +25%", "mods": {"perk": 0.25}},
		{"lv": 8, "id": "tr_splitter_8", "name": "탄속 분열기", "desc": "[무기 강화] 탄속 +20% · 치명타 피해 +15%", "mods": {"velocity": 0.20, "crit_dmg": 0.15}},
		{"lv": 10, "id": "tr_splitter_10", "name": "다중 동기화", "desc": "치명타 확률 +4%", "mods": {"crit": 0.04}},
		{"lv": 12, "id": "tr_splitter_12", "name": "보조 분열구", "desc": "[무기 강화] 주포 발사 수 +1발", "mods": {"bonus_shots": 1.0}},
		{"lv": 15, "id": "tr_splitter_15", "name": "다중 펄스", "desc": "[무기 강화] 주기적 4발 연발이 5발 연발로 증가", "mods": {"mech_1": 1.0}},
		{"lv": 18, "id": "tr_splitter_18", "name": "선제 전격", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +20%", "mods": {"first_hit_dmg": 0.20}},
		{"lv": 20, "id": "tr_splitter_20", "name": "치명 방전", "desc": "궁극기 충전 +15%", "mods": {"ult": 0.15}},
		{"lv": 22, "id": "tr_splitter_22", "name": "전하 회수", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.5", "mods": {"kill_ult": 1.5}},
		{"lv": 25, "id": "tr_splitter_25", "name": "고속 연쇄", "desc": "치명타 피해 +20%", "mods": {"crit_dmg": 0.20}},
		{"lv": 27, "id": "tr_splitter_27", "name": "다중 낙뢰", "desc": "[궁 강화] 번개 폭풍 틱당 낙뢰 대상 3기 → 4기 증가", "mods": {"mech_2": 1.0}},
		{"lv": 30, "id": "tr_splitter_30", "name": "폭풍의 심장", "desc": "[궁 강화] 번개 폭풍 지속 +1.5초 · 번개 피해 +35%", "mods": {"ult_dur": 1.5, "ult_power": 0.35}},
	],
	"titan": [
		{"lv": 3, "id": "tr_titan_3", "name": "근접 화력 집중", "desc": "[특수] 260px 이내 가까운 적에게 탄환 추가 피해 +16%", "mods": {"close_dmg": 0.16}},
		{"lv": 5, "id": "tr_titan_5", "name": "보조 추진기", "desc": "[기체 강화] 대시 스태미나 +1칸 (2칸 → 3칸)", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 8, "id": "tr_titan_8", "name": "강철 충각", "desc": "[기체 강화] 몸통 들이받기 피해 +50%", "mods": {"mech_ram_dmg": 0.50}},
		{"lv": 10, "id": "tr_titan_10", "name": "방벽 증폭", "desc": "보호막 재생 +1.0/s", "mods": {"shield_regen": 1.0}},
		{"lv": 12, "id": "tr_titan_12", "name": "이중 중포신", "desc": "[무기 강화] 주포 발사 수 +1발", "mods": {"bonus_shots": 1.0}},
		{"lv": 15, "id": "tr_titan_15", "name": "중장갑 격벽", "desc": "[기체 강화] 보호막 파괴 재충전 대기시간 -25%", "mods": {"shield_lock_scale": 0.75}},
		{"lv": 18, "id": "tr_titan_18", "name": "반격 충격파", "desc": "[기체 강화] 보호막으로 피해 흡수 시 궁극기 충전 +4", "mods": {"mech_2": 4.0}},
		{"lv": 20, "id": "tr_titan_20", "name": "충격 분산", "desc": "특전 게이지 충전 +20%", "mods": {"perk": 0.20}},
		{"lv": 22, "id": "tr_titan_22", "name": "파쇄 충각", "desc": "[기체 강화] 몸통 들이받기 피해 +60% 추가", "mods": {"mech_ram_dmg": 0.60}},
		{"lv": 25, "id": "tr_titan_25", "name": "강철 결계", "desc": "받는 피해 -5%", "mods": {"dmg_reduce": 0.05}},
		{"lv": 27, "id": "tr_titan_27", "name": "요새 중포", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +25%", "mods": {"low_hp_dmg": 0.25}},
		{"lv": 30, "id": "tr_titan_30", "name": "절대 요새", "desc": "[궁 강화] 철벽 요새 지속 +1.5초 · 저장 상한 +300%", "mods": {"ult_dur": 1.5, "ult_power": 0.30}},
	],
	"swift": [
		{"lv": 3, "id": "tr_swift_3", "name": "고속 기습", "desc": "[특수] 대시 직후 2초간 공격력 +22%", "mods": {"dash_atk": 0.22}},
		{"lv": 5, "id": "tr_swift_5", "name": "초경량 기체", "desc": "[기체 강화] 대시 스태미나 +1칸 (4칸 → 5칸)", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 8, "id": "tr_swift_8", "name": "동상 증폭", "desc": "[기체 강화] 빙결·감속 상태 적에게 추가 피해 +18%", "mods": {"chill_target_dmg": 0.18}},
		{"lv": 10, "id": "tr_swift_10", "name": "냉기 가속", "desc": "대시 회복 속도 +18%", "mods": {"dash": 0.18}},
		{"lv": 12, "id": "tr_swift_12", "name": "쌍발 냉기포", "desc": "[무기 강화] 주포 발사 수 +1발", "mods": {"bonus_shots": 1.0}},
		{"lv": 15, "id": "tr_swift_15", "name": "만년설 파쇄", "desc": "[기체 강화] 빙결 파쇄 피해 150% → 210%", "mods": {"mech_1": 1.0}},
		{"lv": 18, "id": "tr_swift_18", "name": "근접 급냉", "desc": "[특수] 260px 이내 가까운 적에게 추가 피해 +16%", "mods": {"close_dmg": 0.16}},
		{"lv": 20, "id": "tr_swift_20", "name": "치명 활강", "desc": "치명타 피해 +18%", "mods": {"crit_dmg": 0.18}},
		{"lv": 22, "id": "tr_swift_22", "name": "극저온 파쇄", "desc": "[기체 강화] 빙결 파쇄 피해 +40% 추가 (→ 250%)", "mods": {"mech_3": 1.0}},
		{"lv": 25, "id": "tr_swift_25", "name": "스태미나 순환", "desc": "특전 게이지 충전 +25%", "mods": {"perk": 0.25}},
		{"lv": 27, "id": "tr_swift_27", "name": "서리 마무리", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +25%", "mods": {"low_hp_dmg": 0.25}},
		{"lv": 30, "id": "tr_swift_30", "name": "영구 동토", "desc": "[궁 강화] 절대영도 지속 +1.5초 · 시작 궁극기 50%", "mods": {"ult_dur": 1.5, "start_ult_pct": 0.50}},
	],
	"piercer": [
		{"lv": 3, "id": "tr_piercer_3", "name": "초장거리 저격", "desc": "[특수] 420px 이상 먼 적에게 추가 피해 +20%", "mods": {"far_dmg": 0.20}},
		{"lv": 5, "id": "tr_piercer_5", "name": "예리한 창날", "desc": "[무기 강화] 기본 관통 횟수 +1회", "mods": {"pierce": 1.0}},
		{"lv": 8, "id": "tr_piercer_8", "name": "관통 선제타", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +22%", "mods": {"first_hit_dmg": 0.22}},
		{"lv": 10, "id": "tr_piercer_10", "name": "약점 포착", "desc": "치명타 확률 +5%", "mods": {"crit": 0.05}},
		{"lv": 12, "id": "tr_piercer_12", "name": "이중 창열", "desc": "[무기 강화] 주포 발사 수 +1발", "mods": {"bonus_shots": 1.0}},
		{"lv": 15, "id": "tr_piercer_15", "name": "유도 증폭", "desc": "[기체 강화] 처치 유도 소환체 피해 +35%", "mods": {"mech_1": 1.0}},
		{"lv": 18, "id": "tr_piercer_18", "name": "고속 창투", "desc": "[무기 강화] 탄속 +30% · 관통 횟수 +1회 추가", "mods": {"velocity": 0.30, "pierce": 1.0}},
		{"lv": 20, "id": "tr_piercer_20", "name": "치명 쇄도", "desc": "보스 피해 +12%", "mods": {"boss_dmg": 0.12}},
		{"lv": 22, "id": "tr_piercer_22", "name": "균열 흡수", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.6", "mods": {"kill_ult": 1.6}},
		{"lv": 25, "id": "tr_piercer_25", "name": "혈류 가속", "desc": "특전 게이지 충전 +25%", "mods": {"perk": 0.25}},
		{"lv": 27, "id": "tr_piercer_27", "name": "원거리 정밀 창", "desc": "[특수] 420px 이상 먼 적에게 추가 피해 +20%", "mods": {"far_dmg": 0.20}},
		{"lv": 30, "id": "tr_piercer_30", "name": "심연 균열", "desc": "[궁 강화] 절대 균열 지속 +1.5초 · 보스 최대 체력 컷 +5%", "mods": {"ult_dur": 1.5, "ult_power": 0.20}},
	],
	"swarm": [
		{"lv": 3, "id": "tr_swarm_3", "name": "드론 화력 보강", "desc": "[기체 강화] 드론 공격 속도 +15%", "mods": {"mech_2": 0.15}},
		{"lv": 5, "id": "tr_swarm_5", "name": "군체 증원", "desc": "[기체 강화] 출격 시작 기본 드론 +1대 (3대 → 4대)", "mods": {"drone": 1.0}},
		{"lv": 8, "id": "tr_swarm_8", "name": "근접 호위 진형", "desc": "[특수] 260px 이내 가까운 적에게 추가 피해 +16%", "mods": {"close_dmg": 0.16}},
		{"lv": 10, "id": "tr_swarm_10", "name": "드론 충전", "desc": "자석 범위 +25%", "mods": {"magnet": 0.25}},
		{"lv": 12, "id": "tr_swarm_12", "name": "군체 추가 편성", "desc": "[기체 강화] 출격 시작 기본 드론 +1대 추가 (4대 → 5대)", "mods": {"drone": 1.0}},
		{"lv": 15, "id": "tr_swarm_15", "name": "하이브 사령부", "desc": "[기체 강화] 특전 게이지 +30% · 드론 공격 속도 +20%", "mods": {"perk": 0.30, "mech_1": 1.0}},
		{"lv": 18, "id": "tr_swarm_18", "name": "추격 소탕", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +25%", "mods": {"low_hp_dmg": 0.25}},
		{"lv": 20, "id": "tr_swarm_20", "name": "하이브 방벽", "desc": "궁극기 충전 +18%", "mods": {"ult": 0.18}},
		{"lv": 22, "id": "tr_swarm_22", "name": "군체 수확", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.8", "mods": {"kill_ult": 1.8}},
		{"lv": 25, "id": "tr_swarm_25", "name": "여왕의 명령", "desc": "대시 스태미나 +1칸", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 27, "id": "tr_swarm_27", "name": "독성 과부하", "desc": "[기체 강화] 모든 소환 드론 공격력 +25%", "mods": {"mech_summon_dmg": 0.25}},
		{"lv": 30, "id": "tr_swarm_30", "name": "무한 군단", "desc": "[궁 강화] 군단 호출 지속 +2초 · 종료 자폭 피해 +100%", "mods": {"ult_dur": 2.0, "ult_power": 0.33}},
	],
	"lumen": [
		{"lv": 3, "id": "tr_lumen_3", "name": "원거리 집광", "desc": "[특수] 420px 이상 먼 적에게 광선 추가 피해 +18%", "mods": {"far_dmg": 0.18}},
		{"lv": 5, "id": "tr_lumen_5", "name": "고출력 프리즘", "desc": "[무기 강화] 주광선 사거리 +18%", "mods": {"mech_1": 1.0}},
		{"lv": 8, "id": "tr_lumen_8", "name": "화상 공명 광선", "desc": "[기체 강화] 화상 상태 적에게 추가 피해 +20%", "mods": {"burn_target_dmg": 0.20}},
		{"lv": 10, "id": "tr_lumen_10", "name": "광선 안정화", "desc": "궁극기 충전 +15%", "mods": {"ult": 0.15}},
		{"lv": 12, "id": "tr_lumen_12", "name": "초점 증폭기", "desc": "[무기 강화] 주광선 최대 가열 배율 +30%", "mods": {"mech_3": 0.30}},
		{"lv": 15, "id": "tr_lumen_15", "name": "광선 가속", "desc": "[기체 강화] 최대 위력 도달 시간 -25% · 특전 충전 +20%", "mods": {"mech_2": 1.0, "perk": 0.20}},
		{"lv": 18, "id": "tr_lumen_18", "name": "초점 선제 조사", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +20%", "mods": {"first_hit_dmg": 0.20}},
		{"lv": 20, "id": "tr_lumen_20", "name": "태양 축전", "desc": "보스 피해 +14%", "mods": {"boss_dmg": 0.14}},
		{"lv": 22, "id": "tr_lumen_22", "name": "광자 회수", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.6", "mods": {"kill_ult": 1.6}},
		{"lv": 25, "id": "tr_lumen_25", "name": "굴절 가속", "desc": "대시 스태미나 +1칸", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 27, "id": "tr_lumen_27", "name": "초장거리 초점", "desc": "[특수] 420px 이상 먼 적에게 광선 추가 피해 +18%", "mods": {"far_dmg": 0.18}},
		{"lv": 30, "id": "tr_lumen_30", "name": "태양 초점", "desc": "[궁 강화] 태양 렌즈 지속 +2초 · 광선 피해 +35%", "mods": {"ult_dur": 2.0, "ult_power": 0.35}},
	],
	"mirror": [
		{"lv": 3, "id": "tr_mirror_3", "name": "대형 원반", "desc": "[무기 강화] 반사 원반 크기 +22%", "mods": {"mech_disc_size": 0.22}},
		{"lv": 5, "id": "tr_mirror_5", "name": "반사 코팅", "desc": "[기체 강화] 보호막·패링 반사탄 피해 +35%", "mods": {"mech_1": 1.0}},
		{"lv": 8, "id": "tr_mirror_8", "name": "근접 반사파", "desc": "[특수] 260px 이내 가까운 적에게 추가 피해 +16%", "mods": {"close_dmg": 0.16}},
		{"lv": 10, "id": "tr_mirror_10", "name": "반사 재생", "desc": "보호막 재생 +1.0/s", "mods": {"shield_regen": 1.0}},
		{"lv": 12, "id": "tr_mirror_12", "name": "추가 반사 원반", "desc": "[무기 강화] 기본 반사 원반 +1개 추가", "mods": {"mech_disc_add": 1.0}},
		{"lv": 15, "id": "tr_mirror_15", "name": "복제 프리즘", "desc": "[기체 강화] 대시 스태미나 +1칸 · 받아치기 지속 +0.15초", "mods": {"bonus_dash_cells": 1.0, "mech_2": 1.0}},
		{"lv": 18, "id": "tr_mirror_18", "name": "고속 회전 원반", "desc": "[무기 강화] 반사 원반 이동 속도 +25%", "mods": {"mech_disc_spd": 0.25}},
		{"lv": 20, "id": "tr_mirror_20", "name": "위상 결계", "desc": "궁극기 충전 +18%", "mods": {"ult": 0.18}},
		{"lv": 22, "id": "tr_mirror_22", "name": "거울 흡수", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.6", "mods": {"kill_ult": 1.6}},
		{"lv": 25, "id": "tr_mirror_25", "name": "광학 가속", "desc": "특전 게이지 충전 +25%", "mods": {"perk": 0.25}},
		{"lv": 27, "id": "tr_mirror_27", "name": "반사 과부하", "desc": "[기체 강화] 보호막·패링 반사탄 피해 +40% 추가", "mods": {"mech_reflect_2": 0.40}},
		{"lv": 30, "id": "tr_mirror_30", "name": "무한 거울", "desc": "[궁 강화] 거울 결계 지속 +1.5초 · 유령 원반 +1개 추가", "mods": {"ult_dur": 1.5, "mech_3": 1.0}},
	],
	"reaper": [
		{"lv": 3, "id": "tr_reaper_3", "name": "사신의 마무리", "desc": "[특수] 체력 35% 이하 적에게 추가 피해 +24%", "mods": {"low_hp_dmg": 0.24}},
		{"lv": 5, "id": "tr_reaper_5", "name": "영혼 사슬", "desc": "[무기 강화] 필드 최대 낫 보유 수 +2개 (10 → 12개)", "mods": {"mech_1": 1.0}},
		{"lv": 8, "id": "tr_reaper_8", "name": "깊은 출혈", "desc": "[기체 강화] 낫 출혈 피해 +35%", "mods": {"mech_bleed": 0.35}},
		{"lv": 10, "id": "tr_reaper_10", "name": "사신의 발걸음", "desc": "대시 스태미나 +1칸", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 12, "id": "tr_reaper_12", "name": "회수 절단", "desc": "[무기 강화] 우클릭 낫 회수 피해 +40%", "mods": {"mech_recall": 0.40}},
		{"lv": 15, "id": "tr_reaper_15", "name": "사신의 표식", "desc": "[기체 강화] 기본 처형 기준 체력 +4% (10% → 14%)", "mods": {"exec_base": 0.04}},
		{"lv": 18, "id": "tr_reaper_18", "name": "영혼 흡수", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.8", "mods": {"kill_ult": 1.8}},
		{"lv": 20, "id": "tr_reaper_20", "name": "처형 가속", "desc": "궁극기 충전 +18%", "mods": {"ult": 0.18}},
		{"lv": 22, "id": "tr_reaper_22", "name": "근접 참격", "desc": "[특수] 260px 이내 가까운 적에게 추가 피해 +18%", "mods": {"close_dmg": 0.18}},
		{"lv": 25, "id": "tr_reaper_25", "name": "영혼 수확", "desc": "특전 게이지 충전 +25%", "mods": {"perk": 0.25}},
		{"lv": 27, "id": "tr_reaper_27", "name": "처형인 본능", "desc": "[기체 강화] 기본 처형 기준 체력 +3% 추가 (→ 17%)", "mods": {"exec_base": 0.03}},
		{"lv": 30, "id": "tr_reaper_30", "name": "죽음의 수확", "desc": "[궁 강화] 붉은 처형 낫 +1개 추가 · 보스 컷 +2%", "mods": {"mech_3": 1.0, "ult_power": 0.25}},
	],
	"oracle": [
		{"lv": 3, "id": "tr_oracle_3", "name": "원거리 성좌 조준", "desc": "[특수] 420px 이상 먼 적에게 추가 피해 +18%", "mods": {"far_dmg": 0.18}},
		{"lv": 5, "id": "tr_oracle_5", "name": "시간 지각", "desc": "[기체 강화] 주변 적 탄 감속 영역 반경 +25%", "mods": {"mech_1": 1.0}},
		{"lv": 8, "id": "tr_oracle_8", "name": "예견된 일격", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +22%", "mods": {"first_hit_dmg": 0.22}},
		{"lv": 10, "id": "tr_oracle_10", "name": "별빛 방벽", "desc": "대시 스태미나 +1칸", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 12, "id": "tr_oracle_12", "name": "쌍성 발사", "desc": "[무기 강화] 주포 발사 수 +1발", "mods": {"bonus_shots": 1.0}},
		{"lv": 15, "id": "tr_oracle_15", "name": "예지 통찰", "desc": "[기체 강화] 특전 게이지 +30% · 궁극기 충전 +20%", "mods": {"perk": 0.30, "ult": 0.20}},
		{"lv": 18, "id": "tr_oracle_18", "name": "시간 왜곡 심화", "desc": "[기체 강화] 감속 영역 내 적 탄 감속률 +12% 추가", "mods": {"mech_slow_add": 0.12}},
		{"lv": 20, "id": "tr_oracle_20", "name": "운명 감지", "desc": "받는 피해 -4%", "mods": {"dmg_reduce": 0.04}},
		{"lv": 22, "id": "tr_oracle_22", "name": "운명 회수", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.8", "mods": {"kill_ult": 1.8}},
		{"lv": 25, "id": "tr_oracle_25", "name": "성좌 공명", "desc": "코인 획득 +20%", "mods": {"coin_gain": 0.20}},
		{"lv": 27, "id": "tr_oracle_27", "name": "종언의 예언", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +25%", "mods": {"low_hp_dmg": 0.25}},
		{"lv": 30, "id": "tr_oracle_30", "name": "운명의 별자리", "desc": "[궁 강화] 예언의 별 피해 +35% · 시작 궁극기 50%", "mods": {"ult_power": 0.35, "start_ult_pct": 0.50}},
	],
	"phantom": [
		{"lv": 3, "id": "tr_phantom_3", "name": "점멸 암습", "desc": "[특수] 점멸(대시) 직후 2초간 공격력 +25%", "mods": {"dash_atk": 0.25}},
		{"lv": 5, "id": "tr_phantom_5", "name": "잔광 보폭", "desc": "[기체 강화] 순간이동 대시 스태미나 +1칸 (4칸 → 5칸)", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 8, "id": "tr_phantom_8", "name": "도탄 가속", "desc": "[무기 강화] 단검 도탄 횟수 +1회 (3회 → 4회)", "mods": {"mech_bounce_add": 1.0}},
		{"lv": 10, "id": "tr_phantom_10", "name": "잔상 치명", "desc": "치명타 확률 +5%", "mods": {"crit": 0.05}},
		{"lv": 12, "id": "tr_phantom_12", "name": "초근접 급소", "desc": "[특수] 260px 이내 가까운 적에게 추가 피해 +18%", "mods": {"close_dmg": 0.18}},
		{"lv": 15, "id": "tr_phantom_15", "name": "오연 섬광", "desc": "[무기 강화] 단검 4연발 → 5연발로 증가!", "mods": {"mech_1": 1.0}},
		{"lv": 18, "id": "tr_phantom_18", "name": "연쇄 도탄 칼날", "desc": "[무기 강화] 단검 도탄 피해 유지율 75% → 95%", "mods": {"mech_bounce_dmg": 0.20}},
		{"lv": 20, "id": "tr_phantom_20", "name": "고속 회피", "desc": "특전 게이지 충전 +25%", "mods": {"perk": 0.25}},
		{"lv": 22, "id": "tr_phantom_22", "name": "그림자 처단", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +25%", "mods": {"low_hp_dmg": 0.25}},
		{"lv": 25, "id": "tr_phantom_25", "name": "번개 일섬", "desc": "대시 회복 속도 +20%", "mods": {"dash": 0.20}},
		{"lv": 27, "id": "tr_phantom_27", "name": "암살 연쇄", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.8", "mods": {"kill_ult": 1.8}},
		{"lv": 30, "id": "tr_phantom_30", "name": "만 개의 섬광", "desc": "[궁 강화] 천 개의 섬광 점멸 40회 → 52회 · 피해 +25%", "mods": {"mech_3": 1.0, "ult_power": 0.25}},
	],
	"graviton": [
		{"lv": 3, "id": "tr_graviton_3", "name": "중력 포격", "desc": "[특수] 420px 이상 먼 적에게 추가 피해 +18%", "mods": {"far_dmg": 0.18}},
		{"lv": 5, "id": "tr_graviton_5", "name": "중력 압축", "desc": "[기체 강화] 특이점 흡인 반경 +20%", "mods": {"mech_1": 1.0}},
		{"lv": 8, "id": "tr_graviton_8", "name": "특이점 유지", "desc": "[기체 강화] 특이점 지속시간 +0.5초", "mods": {"mech_sing_time": 0.5}},
		{"lv": 10, "id": "tr_graviton_10", "name": "사건 외피", "desc": "대시 스태미나 +1칸", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 12, "id": "tr_graviton_12", "name": "붕괴 증폭", "desc": "[무기 강화] 특이점 소멸 붕괴 폭발 피해 +35%", "mods": {"mech_burst": 0.35}},
		{"lv": 15, "id": "tr_graviton_15", "name": "사건 가속", "desc": "[무기 강화] 중력탄 탄속 +25% · 특전 게이지 +25%", "mods": {"velocity": 0.25, "perk": 0.25}},
		{"lv": 18, "id": "tr_graviton_18", "name": "질량 충격", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +22%", "mods": {"first_hit_dmg": 0.22}},
		{"lv": 20, "id": "tr_graviton_20", "name": "중력 견인", "desc": "자석 범위 +35%", "mods": {"magnet": 0.35}},
		{"lv": 22, "id": "tr_graviton_22", "name": "질량 흡수", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.8", "mods": {"kill_ult": 1.8}},
		{"lv": 25, "id": "tr_graviton_25", "name": "항성 질량", "desc": "받는 피해 -4%", "mods": {"dmg_reduce": 0.04}},
		{"lv": 27, "id": "tr_graviton_27", "name": "초압축 특이점", "desc": "[기체 강화] 특이점 지속 틱 피해 +30%", "mods": {"mech_sing_dps": 0.30}},
		{"lv": 30, "id": "tr_graviton_30", "name": "초거대 블랙홀", "desc": "[궁 강화] 블랙홀 지속 +1.5초 · 반경 +100px · 피해 +35%", "mods": {"ult_dur": 1.5, "ult_power": 0.35}},
	],
	"spectre": [
		{"lv": 3, "id": "tr_spectre_3", "name": "원격 취약점 침투", "desc": "[특수] 420px 이상 먼 적에게 추가 피해 +18%", "mods": {"far_dmg": 0.18}},
		{"lv": 5, "id": "tr_spectre_5", "name": "멀티 스레드", "desc": "[기체 강화] 동시 해킹 최대 수 +1기 (5 → 6기)", "mods": {"mech_1": 1.0}},
		{"lv": 8, "id": "tr_spectre_8", "name": "지속 백도어", "desc": "[기체 강화] 해킹 지속시간 +25%", "mods": {"mech_hack_len": 0.25}},
		{"lv": 10, "id": "tr_spectre_10", "name": "봇넷 가속", "desc": "대시 스태미나 +1칸", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 12, "id": "tr_spectre_12", "name": "이중 유탄 발사기", "desc": "[무기 강화] 주포 발사 수 +1발", "mods": {"bonus_shots": 1.0}},
		{"lv": 15, "id": "tr_spectre_15", "name": "오버클럭 펌웨어", "desc": "[무기 강화] 특전 게이지 +25% · 해킹 유탄 사거리 +20%", "mods": {"perk": 0.25, "mech_2": 1.0}},
		{"lv": 18, "id": "tr_spectre_18", "name": "해제 폭주 코드", "desc": "[기체 강화] 해킹 해제 폭발 피해 +30%", "mods": {"mech_hack_burst": 0.30}},
		{"lv": 20, "id": "tr_spectre_20", "name": "침투 축전", "desc": "궁극기 충전 +20%", "mods": {"ult": 0.20}},
		{"lv": 22, "id": "tr_spectre_22", "name": "데이터 수확", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.8", "mods": {"kill_ult": 1.8}},
		{"lv": 25, "id": "tr_spectre_25", "name": "시스템 과부하", "desc": "보스 피해 +14%", "mods": {"boss_dmg": 0.14}},
		{"lv": 27, "id": "tr_spectre_27", "name": "제로데이 선제타", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +22%", "mods": {"first_hit_dmg": 0.22}},
		{"lv": 30, "id": "tr_spectre_30", "name": "절대 관리자", "desc": "[궁 강화] 시스템 장악 지속 +2초 · 해제 폭발 피해 +40%", "mods": {"ult_dur": 2.0, "ult_power": 0.40}},
	],
	"nova_core": [
		{"lv": 3, "id": "tr_nova_core_3", "name": "원거리 플라즈마 조준", "desc": "[특수] 420px 이상 먼 적에게 추가 피해 +18%", "mods": {"far_dmg": 0.18}},
		{"lv": 5, "id": "tr_nova_core_5", "name": "고속 축전 코어", "desc": "[무기 강화] 레이저 차징 속도 +15%", "mods": {"mech_charge": 0.15}},
		{"lv": 8, "id": "tr_nova_core_8", "name": "광역 플라즈마 구경", "desc": "[무기 강화] 차징 레이저 폭 및 판정 +25%", "mods": {"mech_width": 0.25}},
		{"lv": 10, "id": "tr_nova_core_10", "name": "노바 안정 추진", "desc": "대시 스태미나 +1칸", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 12, "id": "tr_nova_core_12", "name": "선제 광선", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +22%", "mods": {"first_hit_dmg": 0.22}},
		{"lv": 15, "id": "tr_nova_core_15", "name": "정지 과충전 강화", "desc": "[기체 강화] 정지 가속 최대 보너스 +45% → +70%", "mods": {"mech_still": 0.25}},
		{"lv": 18, "id": "tr_nova_core_18", "name": "붕괴 영역 압박", "desc": "[궁 강화] 붕괴 영역 외곽 틱 피해 +50%", "mods": {"mech_zone_tick": 0.50}},
		{"lv": 20, "id": "tr_nova_core_20", "name": "항성 축전", "desc": "궁극기 충전 +18%", "mods": {"ult": 0.18}},
		{"lv": 22, "id": "tr_nova_core_22", "name": "초신성 회수", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.6", "mods": {"kill_ult": 1.6}},
		{"lv": 25, "id": "tr_nova_core_25", "name": "거대 항성 사냥", "desc": "보스 피해 +14%", "mods": {"boss_dmg": 0.14}},
		{"lv": 27, "id": "tr_nova_core_27", "name": "코어 특전 가속", "desc": "특전 게이지 충전 +25%", "mods": {"perk": 0.25}},
		{"lv": 30, "id": "tr_nova_core_30", "name": "절대 초신성", "desc": "[궁 강화] 초신성 폭발 피해 +35% · 시작 궁극기 50%", "mods": {"ult_power": 0.35, "start_ult_pct": 0.50}},
	],
	"valkyrie": [
		{"lv": 3, "id": "tr_valkyrie_3", "name": "근접 도끼 참격", "desc": "[특수] 260px 이내 가까운 적에게 추가 피해 +16%", "mods": {"close_dmg": 0.16}},
		{"lv": 5, "id": "tr_valkyrie_5", "name": "강철 방패판", "desc": "[기체 강화] 받는 피해 추가 -5%", "mods": {"dmg_reduce": 0.05}},
		{"lv": 8, "id": "tr_valkyrie_8", "name": "확장 도끼 사거리", "desc": "[무기 강화] 도끼 베기 반경 +15%", "mods": {"mech_cleave_r": 0.15}},
		{"lv": 10, "id": "tr_valkyrie_10", "name": "전장의 추진", "desc": "대시 스태미나 +1칸", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 12, "id": "tr_valkyrie_12", "name": "회전 가속 도끼", "desc": "[기체 강화] 회전 도끼 회전·타격 속도 +25%", "mods": {"mech_orbit_spd": 0.25}},
		{"lv": 15, "id": "tr_valkyrie_15", "name": "치명 투척술", "desc": "[무기 강화] 우클릭 투척 도끼 피해 +30%", "mods": {"mech_throw_dmg": 0.30}},
		{"lv": 18, "id": "tr_valkyrie_18", "name": "표식 공명 도끼", "desc": "[기체 강화] 적 표식 회전 도끼 피해 +25%", "mods": {"mech_mark_dmg": 0.25}},
		{"lv": 20, "id": "tr_valkyrie_20", "name": "방벽 재생력", "desc": "보호막 재생 +1.2/s", "mods": {"shield_regen": 1.2}},
		{"lv": 22, "id": "tr_valkyrie_22", "name": "전사의 마무리", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +25%", "mods": {"low_hp_dmg": 0.25}},
		{"lv": 25, "id": "tr_valkyrie_25", "name": "전장의 열기", "desc": "특전 게이지 충전 +25%", "mods": {"perk": 0.25}},
		{"lv": 27, "id": "tr_valkyrie_27", "name": "전투 순환", "desc": "궁극기 충전 +20%", "mods": {"ult": 0.20}},
		{"lv": 30, "id": "tr_valkyrie_30", "name": "불멸의 발키리", "desc": "[궁 강화] 전장의 여신 지속 +1초 · 회전 도끼 피해 +25%", "mods": {"ult_dur": 1.0, "ult_power": 0.25}},
	],
	"eclipse": [
		{"lv": 3, "id": "tr_eclipse_3", "name": "원거리 일식 조준", "desc": "[특수] 420px 이상 먼 적에게 추가 피해 +18%", "mods": {"far_dmg": 0.18}},
		{"lv": 5, "id": "tr_eclipse_5", "name": "빠른 태세 전환", "desc": "[기체 강화] 빛↔어둠 전환 가속 램프 시간 -25%", "mods": {"mech_ramp_fast": 0.25}},
		{"lv": 8, "id": "tr_eclipse_8", "name": "타오르는 빛 잔상", "desc": "[무기 강화] 빛 모드 잔상 지속시간 0.2초 → 0.35초", "mods": {"mech_trail_life": 0.15}},
		{"lv": 10, "id": "tr_eclipse_10", "name": "일식의 보폭", "desc": "대시 스태미나 +1칸", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 12, "id": "tr_eclipse_12", "name": "화상 공명 일식", "desc": "[기체 강화] 화상 상태 적에게 추가 피해 +20%", "mods": {"burn_target_dmg": 0.20}},
		{"lv": 15, "id": "tr_eclipse_15", "name": "심연 곡선 가속", "desc": "[무기 강화] 어둠 곡선탄 기본 탄속 +25%", "mods": {"mech_dark_spd": 0.25}},
		{"lv": 18, "id": "tr_eclipse_18", "name": "교차 표식 증폭", "desc": "[기체 강화] 빛→어둠 교차 콤보 피해 +35%", "mods": {"mech_combo_dmg": 0.35}},
		{"lv": 20, "id": "tr_eclipse_20", "name": "일식 동조", "desc": "궁극기 충전 +18%", "mods": {"ult": 0.18}},
		{"lv": 22, "id": "tr_eclipse_22", "name": "황혼 수확", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.8", "mods": {"kill_ult": 1.8}},
		{"lv": 25, "id": "tr_eclipse_25", "name": "쌍극 특전", "desc": "특전 게이지 충전 +25%", "mods": {"perk": 0.25}},
		{"lv": 27, "id": "tr_eclipse_27", "name": "성광 선제타", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +22%", "mods": {"first_hit_dmg": 0.22}},
		{"lv": 30, "id": "tr_eclipse_30", "name": "영원한 개기일식", "desc": "[궁 강화] 개기 일식 기본 지속 +1.5초 · 장판 피해 +30%", "mods": {"ult_dur": 1.5, "ult_power": 0.30}},
	],
	"bastion": [
		{"lv": 3, "id": "tr_bastion_3", "name": "원거리 시즈 화망", "desc": "[특수] 420px 이상 먼 적에게 추가 피해 +16%", "mods": {"far_dmg": 0.16}},
		{"lv": 5, "id": "tr_bastion_5", "name": "고속 포탑 서보", "desc": "[무기 강화] 모든 포탑 공격 속도 +15%", "mods": {"mech_turret_rate": 0.15}},
		{"lv": 8, "id": "tr_bastion_8", "name": "울타리 출력 증폭", "desc": "[기체 강화] 전기 울타리 피해 +22%", "mods": {"mech_fence_dmg": 0.22}},
		{"lv": 10, "id": "tr_bastion_10", "name": "시즈 추진기", "desc": "대시 스태미나 +1칸", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 12, "id": "tr_bastion_12", "name": "확장 연결망", "desc": "[기체 강화] 포탑 간 전기 울타리 연결 거리 +15%", "mods": {"mech_link_range": 0.15}},
		{"lv": 15, "id": "tr_bastion_15", "name": "추가 포탑 슬롯", "desc": "[기체 강화] 최대 포탑 설치 상한 +1대", "mods": {"mech_turret_cap": 1.0}},
		{"lv": 18, "id": "tr_bastion_18", "name": "소환 병기 조율", "desc": "[무기 강화] 소환수·포탑 피해 +18%", "mods": {"summon_dmg": 0.18}},
		{"lv": 20, "id": "tr_bastion_20", "name": "요새 동력원", "desc": "궁극기 충전 +18%", "mods": {"ult": 0.18}},
		{"lv": 22, "id": "tr_bastion_22", "name": "강철 방어막", "desc": "보호막 재생 +1.2/s", "mods": {"shield_regen": 1.2}},
		{"lv": 25, "id": "tr_bastion_25", "name": "거대 표적 포격", "desc": "보스 피해 +14%", "mods": {"boss_dmg": 0.14}},
		{"lv": 27, "id": "tr_bastion_27", "name": "요새 특전 가속", "desc": "특전 게이지 충전 +25%", "mods": {"perk": 0.25}},
		{"lv": 30, "id": "tr_bastion_30", "name": "철옹성 궤도포", "desc": "[궁 강화] 궤도 레일건 피해 +35% · 시작 궁극기 40%", "mods": {"ult_power": 0.35, "start_ult_pct": 0.40}},
	],
	"virus": [
		{"lv": 3, "id": "tr_virus_3", "name": "선제 감염 패킷", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +20%", "mods": {"first_hit_dmg": 0.20}},
		{"lv": 5, "id": "tr_virus_5", "name": "고독성 코드", "desc": "[기체 강화] 악성코드 지속 피해 +22%", "mods": {"mech_virus_dot": 0.22}},
		{"lv": 8, "id": "tr_virus_8", "name": "취약점 분석", "desc": "[기체 강화] 악성코드 중첩당 취약 효과 +2% 추가", "mods": {"mech_virus_vuln": 0.02}},
		{"lv": 10, "id": "tr_virus_10", "name": "우회 프로토콜", "desc": "대시 스태미나 +1칸", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 12, "id": "tr_virus_12", "name": "강제 실행 증폭", "desc": "[무기 강화] 우클릭 [강제 실행] 폭파 피해 +25%", "mods": {"mech_detonate_dmg": 0.25}},
		{"lv": 15, "id": "tr_virus_15", "name": "스택 오버플로우", "desc": "[기체 강화] 악성코드 최대 중첩 상한 +1", "mods": {"mech_virus_cap": 1.0}},
		{"lv": 18, "id": "tr_virus_18", "name": "치명적 마무리", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +22%", "mods": {"low_hp_dmg": 0.22}},
		{"lv": 20, "id": "tr_virus_20", "name": "제로데이 축적", "desc": "궁극기 충전 +18%", "mods": {"ult": 0.18}},
		{"lv": 22, "id": "tr_virus_22", "name": "패킷 수확", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.6", "mods": {"kill_ult": 1.6}},
		{"lv": 25, "id": "tr_virus_25", "name": "보스 루트킷", "desc": "보스 피해 +14%", "mods": {"boss_dmg": 0.14}},
		{"lv": 27, "id": "tr_virus_27", "name": "해킹 특전 가속", "desc": "특전 게이지 충전 +25%", "mods": {"perk": 0.25}},
		{"lv": 30, "id": "tr_virus_30", "name": "글로벌 팬데믹", "desc": "[궁 강화] 역해킹 파편 피해 +35% · 시작 궁극기 40%", "mods": {"ult_power": 0.35, "start_ult_pct": 0.40}},
	],
	"chronos": [
		{"lv": 3, "id": "tr_chronos_3", "name": "시간선 원거리 조준", "desc": "[특수] 420px 이상 먼 적에게 추가 피해 +16%", "mods": {"far_dmg": 0.16}},
		{"lv": 5, "id": "tr_chronos_5", "name": "분신 동기화 I", "desc": "[기체 강화] 과거 분신 사격 위력 +12%", "mods": {"mech_clone_dmg": 0.12}},
		{"lv": 8, "id": "tr_chronos_8", "name": "냉기 파동 공명", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +20%", "mods": {"first_hit_dmg": 0.20}},
		{"lv": 10, "id": "tr_chronos_10", "name": "시간의 보폭", "desc": "대시 스태미나 +1칸", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 12, "id": "tr_chronos_12", "name": "분신 동기화 II", "desc": "[기체 강화] 과거 분신 사격 위력 +15% 추가", "mods": {"mech_clone_dmg": 0.15}},
		{"lv": 15, "id": "tr_chronos_15", "name": "시공 가속기", "desc": "이동 속도 +12% · 보호막 재생 +0.8/s", "mods": {"speed": 0.12, "shield_regen": 0.8}},
		{"lv": 18, "id": "tr_chronos_18", "name": "시간 절단", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +22%", "mods": {"low_hp_dmg": 0.22}},
		{"lv": 20, "id": "tr_chronos_20", "name": "영겁의 태엽", "desc": "궁극기 충전 +20%", "mods": {"ult": 0.20}},
		{"lv": 22, "id": "tr_chronos_22", "name": "시간 회수", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.8", "mods": {"kill_ult": 1.8}},
		{"lv": 25, "id": "tr_chronos_25", "name": "시공 특전 가속", "desc": "특전 게이지 충전 +25%", "mods": {"perk": 0.25}},
		{"lv": 27, "id": "tr_chronos_27", "name": "거대 특이점 타격", "desc": "보스 피해 +14%", "mods": {"boss_dmg": 0.14}},
		{"lv": 30, "id": "tr_chronos_30", "name": "절대 시간 지배자", "desc": "[궁 강화] 종료 분신 대폭발 피해 +40% · 시작 궁극기 45%", "mods": {"ult_power": 0.40, "start_ult_pct": 0.45}},
	],
}

static func of(ship_id: String) -> Array:
	return TRAITS.get(Ships.safe_id(ship_id), [])

static func at_level(ship_id: String, target_level: int) -> Dictionary:
	for entry: Dictionary in of(ship_id):
		if int(entry.lv) == target_level: return entry
	return {}

static func total_count() -> int:
	var n := 0
	for sid: String in Ships.ids():
		n += of(sid).size()
	return n

static func unlocked_traits(ship_id: String, ship_level: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in of(ship_id):
		if ship_level >= int(entry.lv): out.append(entry)
	return out

static func active_mods(ship_id: String, ship_level: int) -> Dictionary:
	if ship_level < 3: return {}
	var out: Dictionary = {}
	for entry: Dictionary in unlocked_traits(ship_id, ship_level):
		var m: Dictionary = entry.mods
		for key: Variant in m:
			var k := String(key)
			out[k] = float(out.get(k, 0.0)) + float(m[key])
	return out
