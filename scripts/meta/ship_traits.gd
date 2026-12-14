extends RefCounted
## P8-09 (User Rework v2): 168 Ship Level Special Upgrades (14 ships x 12 levels across Lv.3..30).
## - Non-multiple-of-5 levels (Lv.3, 8, 12, 18, 22, 27) unlock tactical/build-diversifying special upgrades
##   (bonus main-gun shots, close-range / long-range bonus damage, first-hit / finisher damage, dash burst, kill ult).
## - Multiple-of-5 levels (Lv.5, 10, 15, 20, 25, 30) keep the signature mechanical & ultimate upgrades.
## - Ships at Lv.0..2 receive empty mods so fresh Lv.0 baseline/snapshot runs remain 100% unchanged.

const Ships = preload("res://scripts/core/ships.gd")

const MILESTONES := [3, 5, 8, 10, 12, 15, 18, 20, 22, 25, 27, 30]

const TRAITS := {
	"orion": [
		{"lv": 3, "id": "tr_orion_3", "name": "선제 조준", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +18%", "mods": {"first_hit_dmg": 0.18}},
		{"lv": 5, "id": "tr_orion_5", "name": "균형 추진", "desc": "[기체 강화] 대시 스태미나 +1칸", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 8, "id": "tr_orion_8", "name": "기동 사격", "desc": "[특수] 대시 직후 2초간 공격력 +20%", "mods": {"dash_atk": 0.20}},
		{"lv": 10, "id": "tr_orion_10", "name": "궤도 가속", "desc": "특전 게이지 충전 +20%", "mods": {"perk": 0.20}},
		{"lv": 12, "id": "tr_orion_12", "name": "확장 포열", "desc": "[무기 강화] 주포 발사 수 +1발", "mods": {"bonus_shots": 1.0}},
		{"lv": 15, "id": "tr_orion_15", "name": "시간 왜곡 증폭", "desc": "[궁 강화] 역행 충격파 피해 +50% · 봉쇄 +1초", "mods": {"ult_power": 0.50, "ult_dur": 1.0}},
		{"lv": 18, "id": "tr_orion_18", "name": "원거리 정밀 탄두", "desc": "[특수] 420px 이상 먼 적에게 추가 피해 +18%", "mods": {"far_dmg": 0.18}},
		{"lv": 20, "id": "tr_orion_20", "name": "시간 동조", "desc": "궁극기 충전 +15%", "mods": {"ult": 0.15}},
		{"lv": 22, "id": "tr_orion_22", "name": "연쇄 충전", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.5", "mods": {"kill_ult": 1.5}},
		{"lv": 25, "id": "tr_orion_25", "name": "성간 내구", "desc": "받는 피해 -4%", "mods": {"dmg_reduce": 0.04}},
		{"lv": 27, "id": "tr_orion_27", "name": "결정타", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +22%", "mods": {"low_hp_dmg": 0.22}},
		{"lv": 30, "id": "tr_orion_30", "name": "완벽한 항성", "desc": "[마스터리] 출격 시작 시 궁극기 50% 충전 · 공격력 +10%", "mods": {"start_ult_pct": 0.50, "damage": 0.10}},
	],
	"flare": [
		{"lv": 3, "id": "tr_flare_3", "name": "초근접 열풍", "desc": "[특수] 260px 이내 가까운 적에게 추가 피해 +16%", "mods": {"close_dmg": 0.16}},
		{"lv": 5, "id": "tr_flare_5", "name": "고압 연료관", "desc": "[기체 강화] 화염 방사 사거리 +18%", "mods": {"mech_1": 1.0}},
		{"lv": 8, "id": "tr_flare_8", "name": "돌진 점화", "desc": "[특수] 대시 직후 2초간 공격력 +22%", "mods": {"dash_atk": 0.22}},
		{"lv": 10, "id": "tr_flare_10", "name": "열기 가속", "desc": "특전 게이지 충전 +20%", "mods": {"perk": 0.20}},
		{"lv": 12, "id": "tr_flare_12", "name": "이중 노즐", "desc": "[무기 강화] 주포 화염 발사 수 +1", "mods": {"bonus_shots": 1.0}},
		{"lv": 15, "id": "tr_flare_15", "name": "태양 플레어", "desc": "[궁 강화] 태양 폭발 지속 +2.5초 · 화염 피해 +25%", "mods": {"ult_dur": 2.5, "ult_power": 0.25}},
		{"lv": 18, "id": "tr_flare_18", "name": "재 점화", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +24%", "mods": {"low_hp_dmg": 0.24}},
		{"lv": 20, "id": "tr_flare_20", "name": "태양 코어", "desc": "궁극기 충전 +15%", "mods": {"ult": 0.15}},
		{"lv": 22, "id": "tr_flare_22", "name": "연소 순환", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.5", "mods": {"kill_ult": 1.5}},
		{"lv": 25, "id": "tr_flare_25", "name": "화염 폭풍", "desc": "보스 피해 +12%", "mods": {"boss_dmg": 0.12}},
		{"lv": 27, "id": "tr_flare_27", "name": "열핵 근접파", "desc": "[특수] 260px 이내 가까운 적에게 추가 피해 +16%", "mods": {"close_dmg": 0.16}},
		{"lv": 30, "id": "tr_flare_30", "name": "초신성 점화", "desc": "[마스터리] 출격 시작 시 궁극기 50% 충전 · 대시 +1칸", "mods": {"start_ult_pct": 0.50, "bonus_dash_cells": 1.0}},
	],
	"splitter": [
		{"lv": 3, "id": "tr_splitter_3", "name": "근접 산개탄", "desc": "[특수] 260px 이내 가까운 적에게 추가 피해 +15%", "mods": {"close_dmg": 0.15}},
		{"lv": 5, "id": "tr_splitter_5", "name": "과충전 축전기", "desc": "[기체 강화] 특전 게이지 충전 +25%", "mods": {"perk": 0.25}},
		{"lv": 8, "id": "tr_splitter_8", "name": "선제 전격", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +20%", "mods": {"first_hit_dmg": 0.20}},
		{"lv": 10, "id": "tr_splitter_10", "name": "다중 동기화", "desc": "치명타 확률 +4%", "mods": {"crit": 0.04}},
		{"lv": 12, "id": "tr_splitter_12", "name": "보조 분열구", "desc": "[무기 강화] 주포 발사 수 +1발", "mods": {"bonus_shots": 1.0}},
		{"lv": 15, "id": "tr_splitter_15", "name": "다중 펄스", "desc": "[무기 강화] 주기적 4발 연발이 5발 연발로 증가", "mods": {"mech_1": 1.0}},
		{"lv": 18, "id": "tr_splitter_18", "name": "전술 기동 방전", "desc": "[특수] 대시 직후 2초간 공격력 +22%", "mods": {"dash_atk": 0.22}},
		{"lv": 20, "id": "tr_splitter_20", "name": "치명 방전", "desc": "궁극기 충전 +15%", "mods": {"ult": 0.15}},
		{"lv": 22, "id": "tr_splitter_22", "name": "전하 회수", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.5", "mods": {"kill_ult": 1.5}},
		{"lv": 25, "id": "tr_splitter_25", "name": "고속 연쇄", "desc": "치명타 피해 +20%", "mods": {"crit_dmg": 0.20}},
		{"lv": 27, "id": "tr_splitter_27", "name": "과부하 마무리", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +22%", "mods": {"low_hp_dmg": 0.22}},
		{"lv": 30, "id": "tr_splitter_30", "name": "폭풍의 심장", "desc": "[궁 강화] 번개 폭풍 지속 +1.5초 · 번개 피해 +35%", "mods": {"ult_dur": 1.5, "ult_power": 0.35}},
	],
	"titan": [
		{"lv": 3, "id": "tr_titan_3", "name": "근접 화력 집중", "desc": "[특수] 260px 이내 가까운 적에게 탄환 추가 피해 +15%", "mods": {"close_dmg": 0.15}},
		{"lv": 5, "id": "tr_titan_5", "name": "보조 추진기", "desc": "[기체 강화] 대시 스태미나 +1칸 (2칸 → 3칸)", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 8, "id": "tr_titan_8", "name": "전술 돌격 사격", "desc": "[특수] 대시 직후 2초간 공격력 +22%", "mods": {"dash_atk": 0.22}},
		{"lv": 10, "id": "tr_titan_10", "name": "방벽 증폭", "desc": "보호막 재생 +1.0/s", "mods": {"shield_regen": 1.0}},
		{"lv": 12, "id": "tr_titan_12", "name": "이중 중포신", "desc": "[무기 강화] 주포 발사 수 +1발", "mods": {"bonus_shots": 1.0}},
		{"lv": 15, "id": "tr_titan_15", "name": "중장갑 격벽", "desc": "[기체 강화] 보호막 파괴 재충전 대기시간 -25%", "mods": {"shield_lock_scale": 0.75}},
		{"lv": 18, "id": "tr_titan_18", "name": "근접 분쇄탄", "desc": "[특수] 260px 이내 가까운 적에게 탄환 추가 피해 +15%", "mods": {"close_dmg": 0.15}},
		{"lv": 20, "id": "tr_titan_20", "name": "충격 분산", "desc": "특전 게이지 충전 +20%", "mods": {"perk": 0.20}},
		{"lv": 22, "id": "tr_titan_22", "name": "전투 재충전", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.5", "mods": {"kill_ult": 1.5}},
		{"lv": 25, "id": "tr_titan_25", "name": "강철 결계", "desc": "받는 피해 -5%", "mods": {"dmg_reduce": 0.05}},
		{"lv": 27, "id": "tr_titan_27", "name": "결전 화력", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +25%", "mods": {"low_hp_dmg": 0.25}},
		{"lv": 30, "id": "tr_titan_30", "name": "절대 요새", "desc": "[궁 강화] 철벽 요새 지속 +1.5초 · 저장 상한 +300%", "mods": {"ult_dur": 1.5, "ult_power": 0.30}},
	],
	"swift": [
		{"lv": 3, "id": "tr_swift_3", "name": "고속 기습", "desc": "[특수] 대시 직후 2초간 공격력 +22%", "mods": {"dash_atk": 0.22}},
		{"lv": 5, "id": "tr_swift_5", "name": "초경량 기체", "desc": "[기체 강화] 대시 스태미나 +1칸 (4칸 → 5칸)", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 8, "id": "tr_swift_8", "name": "근접 냉기탄", "desc": "[특수] 260px 이내 가까운 적에게 추가 피해 +16%", "mods": {"close_dmg": 0.16}},
		{"lv": 10, "id": "tr_swift_10", "name": "냉기 가속", "desc": "대시 회복 속도 +18%", "mods": {"dash": 0.18}},
		{"lv": 12, "id": "tr_swift_12", "name": "쌍발 냉기포", "desc": "[무기 강화] 주포 발사 수 +1발", "mods": {"bonus_shots": 1.0}},
		{"lv": 15, "id": "tr_swift_15", "name": "만년설 파쇄", "desc": "[기체 강화] 빙결 파쇄 피해 150% → 210%", "mods": {"mech_1": 1.0}},
		{"lv": 18, "id": "tr_swift_18", "name": "서리 마무리", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +24%", "mods": {"low_hp_dmg": 0.24}},
		{"lv": 20, "id": "tr_swift_20", "name": "치명 활강", "desc": "치명타 피해 +18%", "mods": {"crit_dmg": 0.18}},
		{"lv": 22, "id": "tr_swift_22", "name": "빙결 회수", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.5", "mods": {"kill_ult": 1.5}},
		{"lv": 25, "id": "tr_swift_25", "name": "스태미나 순환", "desc": "특전 게이지 충전 +25%", "mods": {"perk": 0.25}},
		{"lv": 27, "id": "tr_swift_27", "name": "선제 동결탄", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +20%", "mods": {"first_hit_dmg": 0.20}},
		{"lv": 30, "id": "tr_swift_30", "name": "영구 동토", "desc": "[궁 강화] 절대영도 지속 +1.5초 · 시작 궁극기 50%", "mods": {"ult_dur": 1.5, "start_ult_pct": 0.50}},
	],
	"piercer": [
		{"lv": 3, "id": "tr_piercer_3", "name": "초장거리 저격", "desc": "[특수] 420px 이상 먼 적에게 추가 피해 +18%", "mods": {"far_dmg": 0.18}},
		{"lv": 5, "id": "tr_piercer_5", "name": "예리한 창날", "desc": "[무기 강화] 기본 관통 횟수 +1회", "mods": {"pierce": 1.0}},
		{"lv": 8, "id": "tr_piercer_8", "name": "관통 선제타", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +22%", "mods": {"first_hit_dmg": 0.22}},
		{"lv": 10, "id": "tr_piercer_10", "name": "약점 포착", "desc": "치명타 확률 +5%", "mods": {"crit": 0.05}},
		{"lv": 12, "id": "tr_piercer_12", "name": "이중 창열", "desc": "[무기 강화] 주포 발사 수 +1발", "mods": {"bonus_shots": 1.0}},
		{"lv": 15, "id": "tr_piercer_15", "name": "유도 증폭", "desc": "[기체 강화] 처치 유도 소환체 피해 +35%", "mods": {"mech_1": 1.0}},
		{"lv": 18, "id": "tr_piercer_18", "name": "돌파 기동", "desc": "[특수] 대시 직후 2초간 공격력 +22%", "mods": {"dash_atk": 0.22}},
		{"lv": 20, "id": "tr_piercer_20", "name": "치명 쇄도", "desc": "보스 피해 +12%", "mods": {"boss_dmg": 0.12}},
		{"lv": 22, "id": "tr_piercer_22", "name": "균열 흡수", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.5", "mods": {"kill_ult": 1.5}},
		{"lv": 25, "id": "tr_piercer_25", "name": "혈류 가속", "desc": "특전 게이지 충전 +25%", "mods": {"perk": 0.25}},
		{"lv": 27, "id": "tr_piercer_27", "name": "정밀 원격 조준", "desc": "[특수] 420px 이상 먼 적에게 추가 피해 +18%", "mods": {"far_dmg": 0.18}},
		{"lv": 30, "id": "tr_piercer_30", "name": "심연 균열", "desc": "[궁 강화] 절대 균열 지속 +1.5초 · 보스 최대 체력 컷 +5%", "mods": {"ult_dur": 1.5, "ult_power": 0.20}},
	],
	"swarm": [
		{"lv": 3, "id": "tr_swarm_3", "name": "포위 집중 사격", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +18%", "mods": {"first_hit_dmg": 0.18}},
		{"lv": 5, "id": "tr_swarm_5", "name": "군체 증원", "desc": "[기체 강화] 출격 시작 기본 드론 +1대 (3대 → 4대)", "mods": {"drone": 1.0}},
		{"lv": 8, "id": "tr_swarm_8", "name": "근접 호위 진형", "desc": "[특수] 260px 이내 가까운 적에게 추가 피해 +16%", "mods": {"close_dmg": 0.16}},
		{"lv": 10, "id": "tr_swarm_10", "name": "드론 충전", "desc": "자석 범위 +25%", "mods": {"magnet": 0.25}},
		{"lv": 12, "id": "tr_swarm_12", "name": "보조 발사관", "desc": "[무기 강화] 주포 발사 수 +1발", "mods": {"bonus_shots": 1.0}},
		{"lv": 15, "id": "tr_swarm_15", "name": "하이브 사령부", "desc": "[기체 강화] 특전 게이지 +30% · 드론 공격 속도 +20%", "mods": {"perk": 0.30, "mech_1": 1.0}},
		{"lv": 18, "id": "tr_swarm_18", "name": "추격 소탕", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +24%", "mods": {"low_hp_dmg": 0.24}},
		{"lv": 20, "id": "tr_swarm_20", "name": "하이브 방벽", "desc": "궁극기 충전 +18%", "mods": {"ult": 0.18}},
		{"lv": 22, "id": "tr_swarm_22", "name": "군체 수확", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.8", "mods": {"kill_ult": 1.8}},
		{"lv": 25, "id": "tr_swarm_25", "name": "여왕의 명령", "desc": "대시 스태미나 +1칸", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 27, "id": "tr_swarm_27", "name": "기동 지휘", "desc": "[특수] 대시 직후 2초간 공격력 +22%", "mods": {"dash_atk": 0.22}},
		{"lv": 30, "id": "tr_swarm_30", "name": "무한 군단", "desc": "[궁 강화] 군단 호출 지속 +2초 · 종료 자폭 피해 +100%", "mods": {"ult_dur": 2.0, "ult_power": 0.33}},
	],
	"lumen": [
		{"lv": 3, "id": "tr_lumen_3", "name": "원거리 집광", "desc": "[특수] 420px 이상 먼 적에게 광선 추가 피해 +18%", "mods": {"far_dmg": 0.18}},
		{"lv": 5, "id": "tr_lumen_5", "name": "고출력 프리즘", "desc": "[무기 강화] 주광선 사거리 +18%", "mods": {"mech_1": 1.0}},
		{"lv": 8, "id": "tr_lumen_8", "name": "초점 선제 조사", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +20%", "mods": {"first_hit_dmg": 0.20}},
		{"lv": 10, "id": "tr_lumen_10", "name": "광선 안정화", "desc": "궁극기 충전 +15%", "mods": {"ult": 0.15}},
		{"lv": 12, "id": "tr_lumen_12", "name": "근접 과열 광선", "desc": "[특수] 260px 이내 가까운 적에게 추가 피해 +18%", "mods": {"close_dmg": 0.18}},
		{"lv": 15, "id": "tr_lumen_15", "name": "광선 가속", "desc": "[기체 강화] 최대 위력 도달 시간 -25% · 특전 충전 +20%", "mods": {"mech_2": 1.0, "perk": 0.20}},
		{"lv": 18, "id": "tr_lumen_18", "name": "굴절 기동 출력", "desc": "[특수] 대시 직후 2초간 공격력 +22%", "mods": {"dash_atk": 0.22}},
		{"lv": 20, "id": "tr_lumen_20", "name": "태양 축전", "desc": "보스 피해 +14%", "mods": {"boss_dmg": 0.14}},
		{"lv": 22, "id": "tr_lumen_22", "name": "광자 회수", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.5", "mods": {"kill_ult": 1.5}},
		{"lv": 25, "id": "tr_lumen_25", "name": "굴절 가속", "desc": "대시 스태미나 +1칸", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 27, "id": "tr_lumen_27", "name": "태양 소각", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +25%", "mods": {"low_hp_dmg": 0.25}},
		{"lv": 30, "id": "tr_lumen_30", "name": "태양 초점", "desc": "[궁 강화] 태양 렌즈 지속 +2초 · 광선 피해 +35%", "mods": {"ult_dur": 2.0, "ult_power": 0.35}},
	],
	"mirror": [
		{"lv": 3, "id": "tr_mirror_3", "name": "근접 반사파", "desc": "[특수] 260px 이내 가까운 적에게 추가 피해 +16%", "mods": {"close_dmg": 0.16}},
		{"lv": 5, "id": "tr_mirror_5", "name": "반사 코팅", "desc": "[기체 강화] 보호막·패링 반사탄 피해 +35%", "mods": {"mech_1": 1.0}},
		{"lv": 8, "id": "tr_mirror_8", "name": "위상 반격", "desc": "[특수] 대시 직후 2초간 공격력 +22%", "mods": {"dash_atk": 0.22}},
		{"lv": 10, "id": "tr_mirror_10", "name": "반사 재생", "desc": "보호막 재생 +1.0/s", "mods": {"shield_regen": 1.0}},
		{"lv": 12, "id": "tr_mirror_12", "name": "원거리 반사 조준", "desc": "[특수] 420px 이상 먼 적에게 추가 피해 +18%", "mods": {"far_dmg": 0.18}},
		{"lv": 15, "id": "tr_mirror_15", "name": "복제 프리즘", "desc": "[기체 강화] 대시 스태미나 +1칸 · 받아치기 지속 +0.15초", "mods": {"bonus_dash_cells": 1.0, "mech_2": 1.0}},
		{"lv": 18, "id": "tr_mirror_18", "name": "선제 굴절타", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +20%", "mods": {"first_hit_dmg": 0.20}},
		{"lv": 20, "id": "tr_mirror_20", "name": "위상 결계", "desc": "궁극기 충전 +18%", "mods": {"ult": 0.18}},
		{"lv": 22, "id": "tr_mirror_22", "name": "거울 흡수", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.6", "mods": {"kill_ult": 1.6}},
		{"lv": 25, "id": "tr_mirror_25", "name": "광학 가속", "desc": "특전 게이지 충전 +25%", "mods": {"perk": 0.25}},
		{"lv": 27, "id": "tr_mirror_27", "name": "파편 마무리", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +24%", "mods": {"low_hp_dmg": 0.24}},
		{"lv": 30, "id": "tr_mirror_30", "name": "무한 거울", "desc": "[궁 강화] 거울 결계 지속 +1.5초 · 유령 원반 +1개 추가", "mods": {"ult_dur": 1.5, "mech_3": 1.0}},
	],
	"reaper": [
		{"lv": 3, "id": "tr_reaper_3", "name": "사신의 마무리", "desc": "[특수] 체력 35% 이하 적에게 추가 피해 +22%", "mods": {"low_hp_dmg": 0.22}},
		{"lv": 5, "id": "tr_reaper_5", "name": "영혼 사슬", "desc": "[무기 강화] 필드 최대 낫 보유 수 +2개 (10 → 12개)", "mods": {"mech_1": 1.0}},
		{"lv": 8, "id": "tr_reaper_8", "name": "근접 참격", "desc": "[특수] 260px 이내 가까운 적에게 추가 피해 +18%", "mods": {"close_dmg": 0.18}},
		{"lv": 10, "id": "tr_reaper_10", "name": "사신의 발걸음", "desc": "대시 스태미나 +1칸", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 12, "id": "tr_reaper_12", "name": "유령 돌진", "desc": "[특수] 대시 직후 2초간 공격력 +24%", "mods": {"dash_atk": 0.24}},
		{"lv": 15, "id": "tr_reaper_15", "name": "사신의 표식", "desc": "[기체 강화] 기본 처형 기준 체력 +4% (10% → 14%)", "mods": {"exec_base": 0.04}},
		{"lv": 18, "id": "tr_reaper_18", "name": "영혼 흡수", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.8", "mods": {"kill_ult": 1.8}},
		{"lv": 20, "id": "tr_reaper_20", "name": "처형 가속", "desc": "궁극기 충전 +18%", "mods": {"ult": 0.18}},
		{"lv": 22, "id": "tr_reaper_22", "name": "첫 수확", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +20%", "mods": {"first_hit_dmg": 0.20}},
		{"lv": 25, "id": "tr_reaper_25", "name": "영혼 수확", "desc": "특전 게이지 충전 +25%", "mods": {"perk": 0.25}},
		{"lv": 27, "id": "tr_reaper_27", "name": "종말의 낫", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +22%", "mods": {"low_hp_dmg": 0.22}},
		{"lv": 30, "id": "tr_reaper_30", "name": "죽음의 수확", "desc": "[궁 강화] 붉은 처형 낫 +1개 추가 · 보스 컷 +2%", "mods": {"mech_3": 1.0, "ult_power": 0.25}},
	],
	"oracle": [
		{"lv": 3, "id": "tr_oracle_3", "name": "원거리 성좌 조준", "desc": "[특수] 420px 이상 먼 적에게 추가 피해 +18%", "mods": {"far_dmg": 0.18}},
		{"lv": 5, "id": "tr_oracle_5", "name": "시간 지각", "desc": "[기체 강화] 주변 적 탄 감속 영역 반경 +25%", "mods": {"mech_1": 1.0}},
		{"lv": 8, "id": "tr_oracle_8", "name": "예견된 일격", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +20%", "mods": {"first_hit_dmg": 0.20}},
		{"lv": 10, "id": "tr_oracle_10", "name": "별빛 방벽", "desc": "대시 스태미나 +1칸", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 12, "id": "tr_oracle_12", "name": "쌍성 발사", "desc": "[무기 강화] 주포 발사 수 +1발", "mods": {"bonus_shots": 1.0}},
		{"lv": 15, "id": "tr_oracle_15", "name": "예지 통찰", "desc": "[기체 강화] 특전 게이지 +30% · 궁극기 충전 +20%", "mods": {"perk": 0.30, "ult": 0.20}},
		{"lv": 18, "id": "tr_oracle_18", "name": "운명 회수", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.8", "mods": {"kill_ult": 1.8}},
		{"lv": 20, "id": "tr_oracle_20", "name": "운명 감지", "desc": "받는 피해 -4%", "mods": {"dmg_reduce": 0.04}},
		{"lv": 22, "id": "tr_oracle_22", "name": "시간 도약 화력", "desc": "[특수] 대시 직후 2초간 공격력 +22%", "mods": {"dash_atk": 0.22}},
		{"lv": 25, "id": "tr_oracle_25", "name": "성좌 공명", "desc": "코인 획득 +20%", "mods": {"coin_gain": 0.20}},
		{"lv": 27, "id": "tr_oracle_27", "name": "종언의 예언", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +24%", "mods": {"low_hp_dmg": 0.24}},
		{"lv": 30, "id": "tr_oracle_30", "name": "운명의 별자리", "desc": "[궁 강화] 예언의 별 피해 +35% · 시작 궁극기 50%", "mods": {"ult_power": 0.35, "start_ult_pct": 0.50}},
	],
	"phantom": [
		{"lv": 3, "id": "tr_phantom_3", "name": "점멸 암습", "desc": "[특수] 대시(점멸) 직후 2초간 공격력 +24%", "mods": {"dash_atk": 0.24}},
		{"lv": 5, "id": "tr_phantom_5", "name": "잔광 보폭", "desc": "[기체 강화] 순간이동 대시 스태미나 +1칸 (4칸 → 5칸)", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 8, "id": "tr_phantom_8", "name": "초근접 급소", "desc": "[특수] 260px 이내 가까운 적에게 추가 피해 +18%", "mods": {"close_dmg": 0.18}},
		{"lv": 10, "id": "tr_phantom_10", "name": "잔상 치명", "desc": "치명타 확률 +5%", "mods": {"crit": 0.05}},
		{"lv": 12, "id": "tr_phantom_12", "name": "암살 선제타", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +22%", "mods": {"first_hit_dmg": 0.22}},
		{"lv": 15, "id": "tr_phantom_15", "name": "오연 섬광", "desc": "[무기 강화] 단검 4연발 → 5연발로 증가!", "mods": {"mech_1": 1.0}},
		{"lv": 18, "id": "tr_phantom_18", "name": "그림자 처단", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +25%", "mods": {"low_hp_dmg": 0.25}},
		{"lv": 20, "id": "tr_phantom_20", "name": "고속 회피", "desc": "특전 게이지 충전 +25%", "mods": {"perk": 0.25}},
		{"lv": 22, "id": "tr_phantom_22", "name": "섬광 회수", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.8", "mods": {"kill_ult": 1.8}},
		{"lv": 25, "id": "tr_phantom_25", "name": "번개 일섬", "desc": "대시 회복 속도 +20%", "mods": {"dash": 0.20}},
		{"lv": 27, "id": "tr_phantom_27", "name": "근접 칼춤", "desc": "[특수] 260px 이내 가까운 적에게 추가 피해 +16%", "mods": {"close_dmg": 0.16}},
		{"lv": 30, "id": "tr_phantom_30", "name": "만 개의 섬광", "desc": "[궁 강화] 천 개의 섬광 점멸 40회 → 52회 · 피해 +25%", "mods": {"mech_3": 1.0, "ult_power": 0.25}},
	],
	"graviton": [
		{"lv": 3, "id": "tr_graviton_3", "name": "중력 포격", "desc": "[특수] 420px 이상 먼 적에게 추가 피해 +18%", "mods": {"far_dmg": 0.18}},
		{"lv": 5, "id": "tr_graviton_5", "name": "중력 압축", "desc": "[기체 강화] 특이점 흡인 반경 +20%", "mods": {"mech_1": 1.0}},
		{"lv": 8, "id": "tr_graviton_8", "name": "질량 충격", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +22%", "mods": {"first_hit_dmg": 0.22}},
		{"lv": 10, "id": "tr_graviton_10", "name": "사건 외피", "desc": "대시 스태미나 +1칸", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 12, "id": "tr_graviton_12", "name": "근접 압괴", "desc": "[특수] 260px 이내 가까운 적에게 추가 피해 +18%", "mods": {"close_dmg": 0.18}},
		{"lv": 15, "id": "tr_graviton_15", "name": "사건 가속", "desc": "[무기 강화] 중력탄 탄속 +25% · 특전 게이지 +25%", "mods": {"velocity": 0.25, "perk": 0.25}},
		{"lv": 18, "id": "tr_graviton_18", "name": "중력 추진 화력", "desc": "[특수] 대시 직후 2초간 공격력 +22%", "mods": {"dash_atk": 0.22}},
		{"lv": 20, "id": "tr_graviton_20", "name": "중력 견인", "desc": "자석 범위 +35%", "mods": {"magnet": 0.35}},
		{"lv": 22, "id": "tr_graviton_22", "name": "질량 흡수", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.8", "mods": {"kill_ult": 1.8}},
		{"lv": 25, "id": "tr_graviton_25", "name": "항성 질량", "desc": "받는 피해 -4%", "mods": {"dmg_reduce": 0.04}},
		{"lv": 27, "id": "tr_graviton_27", "name": "붕괴 마무리", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +25%", "mods": {"low_hp_dmg": 0.25}},
		{"lv": 30, "id": "tr_graviton_30", "name": "초거대 블랙홀", "desc": "[궁 강화] 블랙홀 지속 +1.5초 · 반경 +100px · 피해 +35%", "mods": {"ult_dur": 1.5, "ult_power": 0.35}},
	],
	"spectre": [
		{"lv": 3, "id": "tr_spectre_3", "name": "제로데이 침투", "desc": "[특수] 체력 90% 이상 적 첫 타격 피해 +20%", "mods": {"first_hit_dmg": 0.20}},
		{"lv": 5, "id": "tr_spectre_5", "name": "멀티 스레드", "desc": "[기체 강화] 동시 해킹 최대 수 +1기 (5 → 6기)", "mods": {"mech_1": 1.0}},
		{"lv": 8, "id": "tr_spectre_8", "name": "패킷 쇄도", "desc": "[특수] 대시 직후 2초간 공격력 +22%", "mods": {"dash_atk": 0.22}},
		{"lv": 10, "id": "tr_spectre_10", "name": "봇넷 가속", "desc": "대시 스태미나 +1칸", "mods": {"bonus_dash_cells": 1.0}},
		{"lv": 12, "id": "tr_spectre_12", "name": "이중 유탄 발사기", "desc": "[무기 강화] 주포 발사 수 +1발", "mods": {"bonus_shots": 1.0}},
		{"lv": 15, "id": "tr_spectre_15", "name": "오버클럭 펌웨어", "desc": "[무기 강화] 특전 게이지 +25% · 해킹 유탄 사거리 +20%", "mods": {"perk": 0.25, "mech_2": 1.0}},
		{"lv": 18, "id": "tr_spectre_18", "name": "원격 취약점 공격", "desc": "[특수] 420px 이상 먼 적에게 추가 피해 +18%", "mods": {"far_dmg": 0.18}},
		{"lv": 20, "id": "tr_spectre_20", "name": "침투 축전", "desc": "궁극기 충전 +20%", "mods": {"ult": 0.20}},
		{"lv": 22, "id": "tr_spectre_22", "name": "데이터 수확", "desc": "[특수] 적 처치 시 궁극기 추가 충전 +1.8", "mods": {"kill_ult": 1.8}},
		{"lv": 25, "id": "tr_spectre_25", "name": "시스템 과부하", "desc": "보스 피해 +14%", "mods": {"boss_dmg": 0.14}},
		{"lv": 27, "id": "tr_spectre_27", "name": "강제 종료", "desc": "[특수] 체력 35% 이하 적에게 마무리 피해 +25%", "mods": {"low_hp_dmg": 0.25}},
		{"lv": 30, "id": "tr_spectre_30", "name": "절대 관리자", "desc": "[궁 강화] 시스템 장악 지속 +2초 · 해제 폭발 피해 +40%", "mods": {"ult_dur": 2.0, "ult_power": 0.40}},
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
