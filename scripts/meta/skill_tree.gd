extends RefCounted
## P8-08 (v2): Interactive Constellation Graph Skill Tree (76 nodes across 4 radiating branches).
## - 72 SP nodes + 4 Branch-End High-Value Gem Capstone nodes (permanent across all presets).
## - Includes exciting build-changing keystones: 2x/3x speed (3x synced with Shop `speed_3x` pass),
##   4 level-up card choices, 4 special card choices, no common cards, upgradeable per-draw destroy shield (Lv.1..3),
##   elemental masteries (Fire/Ice/Lightning/Hack-Summon), extra rerolls, start revive, and chest luck.
## - Preserves 5 presets (slot 0 free, slots 1..4 cost 50/100/200/400 gems), 10-gem SP reset, and global Meta Caps.

const MetaProgression = preload("res://scripts/meta/meta_progression.gd")
const Economy = preload("res://scripts/meta/economy.gd")

const BRANCHES := [
	{"id": "attack", "name": "화력 · 속성", "color": Color("ff5c77"), "focus": Vector2(-340, -220)},
	{"id": "utility", "name": "전술 · 배속", "color": Color("40dfe8"), "focus": Vector2(340, -220)},
	{"id": "survival", "name": "생존 · 보스", "color": Color("52f497"), "focus": Vector2(-340, 220)},
	{"id": "defense", "name": "방어 · 요새", "color": Color("6a9eff"), "focus": Vector2(340, 220)},
]

const MAX_PRESETS := 5
const PRESET_COSTS := [0, 50, 100, 200, 400]
const RESET_GEM_COST := 10

## 76 nodes (72 SP nodes + 4 branch-end high-value Gem capstones).
## Each node defines 2D constellation coordinates `pos` relative to central Core (0, 0),
## `kind` ("small" | "medium" | "keystone" | "gem_cap"), prerequisite `req`, and stat/effect.
const NODES := [
	# ==================== BRANCH 1: ATTACK & ELEMENTS (Top-Left, 18 SP + 1 Gem) ====================
	{"id": "atk_1", "branch": "attack", "tier": 1, "kind": "medium", "pos": Vector2(-120, -75), "name": "정밀 조준", "stat": "damage", "step": 0.02, "cap": 10, "req": "", "desc": "모든 공격력 +2%/레벨"},
	{"id": "atk_2", "branch": "attack", "tier": 1, "kind": "small", "pos": Vector2(-235, -55), "name": "신속 장전", "stat": "rate", "step": 0.015, "cap": 10, "req": "atk_1", "desc": "공격 속도 +1.5%/레벨"},
	{"id": "atk_3", "branch": "attack", "tier": 2, "kind": "small", "pos": Vector2(-190, -165), "name": "급소 간파", "stat": "crit", "step": 0.01, "cap": 10, "req": "atk_1", "desc": "치명타 확률 +1%/레벨"},
	{"id": "atk_4", "branch": "attack", "tier": 2, "kind": "small", "pos": Vector2(-295, -195), "name": "치명 증폭", "stat": "crit_dmg", "step": 0.04, "cap": 10, "req": "atk_3", "desc": "치명타 피해 +4%/레벨"},
	{"id": "atk_5", "branch": "attack", "tier": 2, "kind": "small", "pos": Vector2(-345, -80), "name": "고에너지 포탄", "stat": "damage", "step": 0.025, "cap": 10, "req": "atk_2", "desc": "공격력 +2.5%/레벨"},
	# Elemental mastery cluster
	{"id": "elem_fire_1", "branch": "attack", "tier": 2, "kind": "small", "pos": Vector2(-120, -255), "name": "화염 증폭", "stat": "fire_dmg", "step": 0.05, "cap": 6, "req": "atk_3", "desc": "화염·화상 속성 피해 +5%/레벨"},
	{"id": "elem_fire_2", "branch": "attack", "tier": 3, "kind": "keystone", "pos": Vector2(-120, -355), "name": "★ 초고열 연소", "stat": "fire_dmg", "step": 0.20, "cap": 1, "req": "elem_fire_1", "special": "fire_mastery", "desc": "화염·화상 피해 +20% 및 연소 폭발 위력 강화"},
	{"id": "elem_ice_1", "branch": "attack", "tier": 2, "kind": "small", "pos": Vector2(-245, -295), "name": "빙결 증폭", "stat": "ice_dmg", "step": 0.05, "cap": 6, "req": "atk_3", "desc": "빙결·파쇄 속성 피해 +5%/레벨"},
	{"id": "elem_ice_2", "branch": "attack", "tier": 3, "kind": "keystone", "pos": Vector2(-255, -395), "name": "★ 절대 영점", "stat": "ice_dmg", "step": 0.20, "cap": 1, "req": "elem_ice_1", "special": "ice_mastery", "desc": "빙결·파쇄 피해 +20% 및 둔화 효율 강화"},
	{"id": "elem_bolt_1", "branch": "attack", "tier": 2, "kind": "small", "pos": Vector2(-375, -265), "name": "전격 증폭", "stat": "lightning_dmg", "step": 0.05, "cap": 6, "req": "atk_4", "desc": "번개·전기 아크 피해 +5%/레벨"},
	{"id": "elem_bolt_2", "branch": "attack", "tier": 3, "kind": "keystone", "pos": Vector2(-415, -365), "name": "★ 초전도 과전류", "stat": "lightning_dmg", "step": 0.20, "cap": 1, "req": "elem_bolt_1", "special": "bolt_mastery", "desc": "번개·연쇄 아크 피해 +20% 강화"},
	{"id": "elem_hack_1", "branch": "attack", "tier": 2, "kind": "small", "pos": Vector2(-440, -140), "name": "해킹·소환 증폭", "stat": "hack_dmg", "step": 0.05, "cap": 6, "req": "atk_5", "desc": "해킹·드론·소환체 피해 +5%/레벨"},
	{"id": "elem_hack_2", "branch": "attack", "tier": 3, "kind": "keystone", "pos": Vector2(-545, -155), "name": "★ 군체 오버라이드", "stat": "summon_dmg", "step": 0.22, "cap": 1, "req": "elem_hack_1", "special": "hack_mastery", "desc": "해킹·소환물 피해 +22% 증폭"},
	# Deep firepower spine
	{"id": "atk_6", "branch": "attack", "tier": 3, "kind": "medium", "pos": Vector2(-425, -200), "name": "거신 학살자", "stat": "boss_dmg", "step": 0.04, "cap": 6, "req": "atk_4", "desc": "보스 피해 +4%/레벨"},
	{"id": "atk_7", "branch": "attack", "tier": 3, "kind": "medium", "pos": Vector2(-460, -55), "name": "과부하 연사", "stat": "rate", "step": 0.02, "cap": 6, "req": "atk_5", "desc": "공격 속도 +2%/레벨"},
	{"id": "atk_8", "branch": "attack", "tier": 3, "kind": "small", "pos": Vector2(-535, -255), "name": "절멸 화력", "stat": "crit_dmg", "step": 0.05, "cap": 6, "req": "atk_6", "desc": "치명타 피해 +5%/레벨"},
	{"id": "atk_su_mastery", "branch": "attack", "tier": 4, "kind": "keystone", "pos": Vector2(-575, -75), "name": "★ 시작 강화 증폭", "stat": "damage", "step": 0.05, "cap": 3, "req": "atk_7", "special": "su_boost", "desc": "공격력 +5%/레벨 및 시작 강화 시너지 극대화"},
	{"id": "atk_apex", "branch": "attack", "tier": 4, "kind": "keystone", "pos": Vector2(-625, -315), "name": "★ 성간 초신성", "stat": "boss_dmg", "step": 0.07, "cap": 3, "req": "atk_8", "special": "apex_atk", "desc": "보스 피해 +7%/레벨"},
	{"id": "gem_apex_attack", "branch": "attack", "tier": 5, "kind": "gem_cap", "pos": Vector2(-720, -370), "name": "✦ 초신성 과충전 (보석)", "stat": "damage", "step": 0.12, "extra_stats": {"crit_dmg": 0.25, "boss_dmg": 0.12}, "cap": 1, "req": "atk_apex", "gem_cost": 60, "desc": "[갈래 끝 가성비 보석 강화] 공격력 +12% · 치명타 피해 +25% · 보스 피해 +12% (프리셋 초기화 시 유지)"},

	# ==================== BRANCH 2: TACTICS, CARDS & SPEED (Top-Right, 18 SP + 1 Gem) ====================
	{"id": "util_1", "branch": "utility", "tier": 1, "kind": "medium", "pos": Vector2(120, -75), "name": "성운 수집기", "stat": "xp", "step": 0.03, "cap": 10, "req": "", "desc": "경험치 획득 +3%/레벨"},
	{"id": "util_2", "branch": "utility", "tier": 1, "kind": "small", "pos": Vector2(235, -55), "name": "중력 견인", "stat": "magnet", "step": 0.07, "cap": 10, "req": "util_1", "desc": "자석 범위 +7%/레벨"},
	{"id": "util_3", "branch": "utility", "tier": 2, "kind": "small", "pos": Vector2(190, -165), "name": "황금 항로", "stat": "coin_gain", "step": 0.04, "cap": 10, "req": "util_1", "desc": "코인 획득 +4%/레벨"},
	{"id": "util_4", "branch": "utility", "tier": 2, "kind": "small", "pos": Vector2(345, -75), "name": "궁극 축전기", "stat": "ult", "step": 0.03, "cap": 8, "req": "util_2", "desc": "궁극기 충전 +3%/레벨"},
	{"id": "util_5", "branch": "utility", "tier": 2, "kind": "small", "pos": Vector2(295, -185), "name": "특전 공명", "stat": "perk", "step": 0.03, "cap": 8, "req": "util_3", "desc": "특전 게이지 +3%/레벨"},
	# Speed progression sub-branch (Early 2x -> Full 2x -> Full 3x synced with shop pass!)
	{"id": "spd_2x_early", "branch": "utility", "tier": 2, "kind": "medium", "pos": Vector2(130, -260), "name": "초반 2배속 가속", "stat": "early_speed_2x_min", "step": 3.0, "cap": 2, "req": "util_3", "desc": "게임 시작 후 3분/6분간 전투 2배속 사용 가능"},
	{"id": "spd_2x_full", "branch": "utility", "tier": 3, "kind": "keystone", "pos": Vector2(145, -365), "name": "★ 상시 2배속", "stat": "speed_2x_full", "step": 1.0, "cap": 1, "req": "spd_2x_early", "special": "speed_2x", "desc": "시간 제한 없이 전 구간 전투 2배속 해금"},
	{"id": "spd_3x_full", "branch": "utility", "tier": 4, "kind": "keystone", "pos": Vector2(265, -405), "name": "★ 상시 3배속", "stat": "speed_3x", "step": 1.0, "cap": 1, "req": "spd_2x_full", "special": "speed_3x", "pass_sync": "speed_3x", "desc": "전 구간 전투 3배속 해금 (상점 3배속 즉시 해금 구매 시 자동 완료)"},
	# Exciting Card / Draft / Upgrade manipulation sub-branch
	{"id": "tac_reroll", "branch": "utility", "tier": 2, "kind": "medium", "pos": Vector2(395, -240), "name": "전술 새로고침", "stat": "extra_reroll", "step": 1.0, "cap": 2, "req": "util_5", "desc": "매 레벨업 카드 새로고침 횟수 +1/레벨"},
	{"id": "tac_upgrade_odds", "branch": "utility", "tier": 2, "kind": "small", "pos": Vector2(455, -135), "name": "정밀 강화술", "stat": "upgrade_success_bonus", "step": 0.05, "cap": 3, "req": "util_4", "desc": "카드 등급 상승 성공 확률 +5%/레벨"},
	{"id": "tac_destroy_shield", "branch": "utility", "tier": 3, "kind": "keystone", "pos": Vector2(560, -145), "name": "★ 파괴 방지 보호막", "stat": "destroy_shield", "step": 1.0, "cap": 3, "req": "tac_upgrade_odds", "special": "destroy_shield", "desc": "매 카드 뽑기마다 강화 파괴 방지 보호막 +1회 (강화 전 켜고 끌 수 있음 · 성공 시에도 소모)"},
	{"id": "tac_card_4", "branch": "utility", "tier": 3, "kind": "keystone", "pos": Vector2(495, -275), "name": "★ 확장 드래프트 (4택)", "stat": "extra_card_choice", "step": 1.0, "cap": 1, "req": "tac_reroll", "special": "card_4", "desc": "레벨업 일반 카드 선택지가 3장 → 4장으로 증가!"},
	{"id": "tac_special_4", "branch": "utility", "tier": 4, "kind": "keystone", "pos": Vector2(410, -365), "name": "★ 스페셜 4택", "stat": "extra_special_choice", "step": 1.0, "cap": 1, "req": "tac_card_4", "special": "special_4", "desc": "스페셜 카드 선택지가 3장 → 4장으로 증가!"},
	{"id": "tac_no_common", "branch": "utility", "tier": 4, "kind": "keystone", "pos": Vector2(595, -325), "name": "★ 고급 선별", "stat": "no_common_cards", "step": 1.0, "cap": 1, "req": "tac_card_4", "special": "no_common", "desc": "일반 등급 카드가 더 이상 등장하지 않습니다 (최소 고급 등급 보장)!"},
	# Economy & Growth spine
	{"id": "util_6", "branch": "utility", "tier": 3, "kind": "small", "pos": Vector2(455, -45), "name": "추진기 튜닝", "stat": "speed", "step": 0.02, "cap": 6, "req": "util_4", "desc": "이동 속도 +2%/레벨"},
	{"id": "util_7", "branch": "utility", "tier": 3, "kind": "small", "pos": Vector2(565, -55), "name": "고속 축적", "stat": "xp", "step": 0.04, "cap": 6, "req": "util_6", "desc": "경험치 획득 +4%/레벨"},
	{"id": "util_8", "branch": "utility", "tier": 3, "kind": "small", "pos": Vector2(335, -300), "name": "전술 부스터", "stat": "dash", "step": 0.05, "cap": 6, "req": "util_5", "desc": "대시 회복 +5%/레벨"},
	{"id": "util_apex", "branch": "utility", "tier": 4, "kind": "keystone", "pos": Vector2(655, -210), "name": "★ 성계 지배자", "stat": "coin_gain", "step": 0.08, "cap": 3, "req": "tac_destroy_shield", "special": "apex_util", "desc": "코인 획득 +8%/레벨"},
	{"id": "gem_apex_utility", "branch": "utility", "tier": 5, "kind": "gem_cap", "pos": Vector2(730, -345), "name": "✦ 황금 항성계 (보석)", "stat": "coin_gain", "step": 0.20, "extra_stats": {"xp": 0.15, "luck": 0.12}, "cap": 1, "req": "tac_no_common", "gem_cost": 60, "desc": "[갈래 끝 가성비 보석 강화] 코인 +20% · 경험치 +15% · 카드 행운 +12% (프리셋 초기화 시 유지)"},

	# ==================== BRANCH 3: SURVIVAL & BOSS (Bottom-Left, 18 SP + 1 Gem) ====================
	{"id": "surv_1", "branch": "survival", "tier": 1, "kind": "medium", "pos": Vector2(-120, 75), "name": "선체 보강", "stat": "hp", "step": 10.0, "cap": 10, "req": "", "desc": "최대 체력 +10/레벨"},
	{"id": "surv_2", "branch": "survival", "tier": 1, "kind": "small", "pos": Vector2(-235, 55), "name": "긴급 기동", "stat": "speed", "step": 0.015, "cap": 10, "req": "surv_1", "desc": "이동 속도 +1.5%/레벨"},
	{"id": "surv_3", "branch": "survival", "tier": 2, "kind": "small", "pos": Vector2(-190, 165), "name": "스태미나 뱅크", "stat": "dash", "step": 0.035, "cap": 8, "req": "surv_1", "desc": "대시 회복 +3.5%/레벨"},
	{"id": "surv_4", "branch": "survival", "tier": 2, "kind": "small", "pos": Vector2(-345, 75), "name": "나노 재생", "stat": "hp", "step": 12.0, "cap": 10, "req": "surv_2", "desc": "최대 체력 +12/레벨"},
	{"id": "surv_5", "branch": "survival", "tier": 2, "kind": "small", "pos": Vector2(-295, 195), "name": "회피 기동", "stat": "dmg_reduce", "step": 0.008, "cap": 8, "req": "surv_3", "desc": "받는 피해 -0.8%/레벨"},
	{"id": "surv_regen_1", "branch": "survival", "tier": 2, "kind": "small", "pos": Vector2(-125, 255), "name": "자가 수복", "stat": "hp_regen", "step": 0.15, "cap": 6, "req": "surv_3", "desc": "초당 체력 재생 +0.15/s/레벨"},
	{"id": "surv_regen_2", "branch": "survival", "tier": 3, "kind": "medium", "pos": Vector2(-140, 355), "name": "생체 재생 코어", "stat": "hp_regen", "step": 0.28, "cap": 4, "req": "surv_regen_1", "desc": "초당 체력 재생 +0.28/s/레벨"},
	{"id": "surv_dash_inv", "branch": "survival", "tier": 3, "kind": "keystone", "pos": Vector2(-255, 295), "name": "★ 위상 대시", "stat": "dash_invuln", "step": 0.12, "cap": 2, "req": "surv_5", "special": "phase_dash", "desc": "대시 무적 시간 +0.12초/레벨 연장"},
	{"id": "surv_start_perk", "branch": "survival", "tier": 2, "kind": "medium", "pos": Vector2(-435, 145), "name": "특전 예열", "stat": "start_perk_pct", "step": 0.25, "cap": 2, "req": "surv_4", "desc": "출격 시작 시 특전 게이지 +25%/레벨 충전 상태로 시작"},
	{"id": "surv_boss_guard", "branch": "survival", "tier": 3, "kind": "small", "pos": Vector2(-395, 250), "name": "보스전 장갑", "stat": "boss_dmg", "step": 0.035, "cap": 6, "req": "surv_5", "desc": "보스·추격자 피해 +3.5%/레벨"},
	{"id": "surv_luck", "branch": "survival", "tier": 3, "kind": "small", "pos": Vector2(-265, 395), "name": "보물 탐지기", "stat": "luck", "step": 0.03, "cap": 5, "req": "surv_dash_inv", "desc": "상위 카드·상자 행운 +3%/레벨"},
	{"id": "surv_chest_tier", "branch": "survival", "tier": 4, "kind": "keystone", "pos": Vector2(-395, 385), "name": "★ 황금 보물 운", "stat": "chest_luck", "step": 0.15, "cap": 2, "req": "surv_luck", "special": "chest_luck", "desc": "보스·균열 상자 상위 등급 등장 확률 대폭 상승"},
	{"id": "surv_6", "branch": "survival", "tier": 3, "kind": "small", "pos": Vector2(-460, 55), "name": "비상 추진", "stat": "ult", "step": 0.03, "cap": 6, "req": "surv_4", "desc": "궁극기 충전 +3%/레벨"},
	{"id": "surv_7", "branch": "survival", "tier": 3, "kind": "medium", "pos": Vector2(-535, 210), "name": "생체 합금", "stat": "hp", "step": 18.0, "cap": 6, "req": "surv_start_perk", "desc": "최대 체력 +18/레벨"},
	{"id": "surv_8", "branch": "survival", "tier": 3, "kind": "small", "pos": Vector2(-575, 85), "name": "광속 회피", "stat": "speed", "step": 0.025, "cap": 5, "req": "surv_6", "desc": "이동 속도 +2.5%/레벨"},
	{"id": "surv_momentum", "branch": "survival", "tier": 3, "kind": "small", "pos": Vector2(-510, 310), "name": "가속 추력", "stat": "dash", "step": 0.05, "cap": 5, "req": "surv_boss_guard", "desc": "대시 회복 +5%/레벨"},
	{"id": "surv_revive", "branch": "survival", "tier": 4, "kind": "keystone", "pos": Vector2(-625, 295), "name": "★ 불사조 코어", "stat": "start_revive", "step": 1.0, "extra_stats": {"hp": 35.0}, "cap": 1, "req": "surv_7", "special": "phoenix_core", "desc": "출격당 무료 자동 부활 +1회 및 최대 체력 +35!"},
	{"id": "surv_apex", "branch": "survival", "tier": 4, "kind": "keystone", "pos": Vector2(-665, 165), "name": "★ 영구 기관", "stat": "dash", "step": 0.08, "cap": 3, "req": "surv_8", "special": "apex_surv", "desc": "대시 회복 +8%/레벨"},
	{"id": "gem_apex_survival", "branch": "survival", "tier": 5, "kind": "gem_cap", "pos": Vector2(-725, 360), "name": "✦ 불멸의 심장 (보석)", "stat": "hp", "step": 80.0, "extra_stats": {"hp_regen": 0.6, "speed": 0.08}, "cap": 1, "req": "surv_revive", "gem_cost": 60, "desc": "[갈래 끝 가성비 보석 강화] 최대 체력 +80 · 체력 재생 +0.6/s · 이동 속도 +8% (프리셋 초기화 시 유지)"},

	# ==================== BRANCH 4: DEFENSE & FORTRESS (Bottom-Right, 18 SP + 1 Gem) ====================
	{"id": "def_1", "branch": "defense", "tier": 1, "kind": "medium", "pos": Vector2(120, 75), "name": "에너지 방벽", "stat": "shield", "step": 8.0, "cap": 10, "req": "", "desc": "최대 보호막 +8/레벨"},
	{"id": "def_2", "branch": "defense", "tier": 1, "kind": "small", "pos": Vector2(235, 55), "name": "위상 충전", "stat": "shield_regen", "step": 0.25, "cap": 10, "req": "def_1", "desc": "보호막 재생 +0.25/s/레벨"},
	{"id": "def_3", "branch": "defense", "tier": 2, "kind": "small", "pos": Vector2(190, 165), "name": "충격 흡수", "stat": "dmg_reduce", "step": 0.008, "cap": 8, "req": "def_1", "desc": "받는 피해 -0.8%/레벨"},
	{"id": "def_4", "branch": "defense", "tier": 2, "kind": "small", "pos": Vector2(345, 75), "name": "중장갑 외피", "stat": "shield", "step": 10.0, "cap": 10, "req": "def_2", "desc": "최대 보호막 +10/레벨"},
	{"id": "def_5", "branch": "defense", "tier": 2, "kind": "small", "pos": Vector2(295, 195), "name": "역장 강화", "stat": "shield_regen", "step": 0.3, "cap": 8, "req": "def_3", "desc": "보호막 재생 +0.3/s/레벨"},
	{"id": "def_lock_cut", "branch": "defense", "tier": 2, "kind": "small", "pos": Vector2(125, 255), "name": "방벽 재가동", "stat": "shield_regen", "step": 0.35, "cap": 6, "req": "def_3", "desc": "보호막 재생 +0.35/s/레벨"},
	{"id": "def_score_amp", "branch": "defense", "tier": 2, "kind": "small", "pos": Vector2(245, 295), "name": "전투 숙련", "stat": "score_gain", "step": 0.04, "cap": 6, "req": "def_5", "desc": "획득 점수 +4%/레벨"},
	{"id": "def_combo_keep", "branch": "defense", "tier": 3, "kind": "medium", "pos": Vector2(140, 360), "name": "집중 유지", "stat": "perk", "step": 0.04, "cap": 5, "req": "def_lock_cut", "desc": "특전 게이지 충전 +4%/레벨"},
	{"id": "def_thorns", "branch": "defense", "tier": 3, "kind": "keystone", "pos": Vector2(265, 395), "name": "★ 반격 역장", "stat": "aoe_dmg", "step": 0.14, "cap": 2, "req": "def_score_amp", "special": "thorns_field", "desc": "폭발·광선·범위 피해 +14%/레벨 강화"},
	{"id": "def_barrier_start", "branch": "defense", "tier": 2, "kind": "small", "pos": Vector2(435, 145), "name": "과충전 방벽", "stat": "shield", "step": 14.0, "cap": 6, "req": "def_4", "desc": "최대 보호막 +14/레벨"},
	{"id": "def_elem_ward", "branch": "defense", "tier": 3, "kind": "small", "pos": Vector2(395, 255), "name": "속성 저항막", "stat": "dmg_reduce", "step": 0.01, "cap": 5, "req": "def_5", "desc": "받는 피해 -1%/레벨"},
	{"id": "def_6", "branch": "defense", "tier": 3, "kind": "small", "pos": Vector2(460, 55), "name": "반사 코팅", "stat": "dmg_reduce", "step": 0.01, "cap": 6, "req": "def_4", "desc": "받는 피해 -1%/레벨"},
	{"id": "def_7", "branch": "defense", "tier": 3, "kind": "medium", "pos": Vector2(535, 210), "name": "요새 방벽", "stat": "shield", "step": 16.0, "cap": 6, "req": "def_barrier_start", "desc": "최대 보호막 +16/레벨"},
	{"id": "def_8", "branch": "defense", "tier": 3, "kind": "small", "pos": Vector2(575, 85), "name": "고속 재생 코어", "stat": "shield_regen", "step": 0.45, "cap": 6, "req": "def_6", "desc": "보호막 재생 +0.45/s/레벨"},
	{"id": "def_9", "branch": "defense", "tier": 3, "kind": "small", "pos": Vector2(410, 365), "name": "성채 외장", "stat": "hp", "step": 16.0, "cap": 5, "req": "def_elem_ward", "desc": "최대 체력 +16/레벨"},
	{"id": "def_10", "branch": "defense", "tier": 3, "kind": "small", "pos": Vector2(515, 315), "name": "철벽 방진", "stat": "dmg_reduce", "step": 0.012, "cap": 4, "req": "def_elem_ward", "desc": "받는 피해 -1.2%/레벨"},
	{"id": "def_aegis", "branch": "defense", "tier": 4, "kind": "keystone", "pos": Vector2(625, 295), "name": "★ 이지스 매트릭스", "stat": "dmg_reduce", "step": 0.025, "cap": 2, "req": "def_7", "special": "aegis", "desc": "받는 피해 -2.5%/레벨"},
	{"id": "def_apex", "branch": "defense", "tier": 4, "kind": "keystone", "pos": Vector2(665, 165), "name": "★ 절대 방어막", "stat": "shield", "step": 30.0, "cap": 3, "req": "def_8", "special": "apex_def", "desc": "최대 보호막 +30/레벨"},
	{"id": "gem_apex_defense", "branch": "defense", "tier": 5, "kind": "gem_cap", "pos": Vector2(725, 360), "name": "✦ 절대 요새 코어 (보석)", "stat": "shield", "step": 90.0, "extra_stats": {"shield_regen": 1.8, "dmg_reduce": 0.05}, "cap": 1, "req": "def_aegis", "gem_cost": 60, "desc": "[갈래 끝 가성비 보석 강화] 보호막 +90 · 보호막 재생 +1.8/s · 받는 피해 -5% (프리셋 초기화 시 유지)"},
]

## Global Meta Cap (+BAL-META-CAP): prevents total combined meta stats from breaking combat pacing.
const META_CAPS := {
	"damage": 1.40,
	"rate": 0.75,
	"crit": 0.40,
	"crit_dmg": 1.80,
	"hp": 520.0,
	"shield": 420.0,
	"shield_regen": 12.0,
	"hp_regen": 5.0,
	"speed": 0.45,
	"dash": 0.90,
	"xp": 1.20,
	"magnet": 2.20,
	"ult": 0.85,
	"perk": 0.85,
	"boss_dmg": 0.95,
	"dmg_reduce": 0.35,
	"coin_gain": 1.80,
	"fire_dmg": 0.70,
	"ice_dmg": 0.70,
	"lightning_dmg": 0.70,
	"hack_dmg": 0.70,
	"summon_dmg": 0.70,
	"elem_dmg": 0.60,
	"aoe_dmg": 0.60,
	"luck": 0.50,
	"score_gain": 0.60,
	"bullet_speed": 0.50,
}

static func is_gem_node(node: Dictionary) -> bool:
	return int(node.get("gem_cost", 0)) > 0

static func max_tree_cost() -> int:
	var sum := 0
	for node: Dictionary in NODES:
		if is_gem_node(node): continue
		sum += int(node.cap)
	return sum

static func node_by_id(id: String) -> Dictionary:
	for node: Dictionary in NODES:
		if String(node.id) == id: return node
	return {}

static func nodes_in_branch(branch_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for node: Dictionary in NODES:
		if String(node.branch) == branch_id: out.append(node)
	return out

static func ensure(profile: Dictionary) -> Dictionary:
	var st: Variant = profile.get("skill_tree")
	if st is not Dictionary:
		st = {"active_preset": 0, "unlocked_presets": 1, "presets": [{}], "gem_nodes": {}}
		profile["skill_tree"] = st
	var tree: Dictionary = st
	var unlocked := clampi(int(tree.get("unlocked_presets", 1)), 1, MAX_PRESETS)
	tree["unlocked_presets"] = unlocked
	var presets: Variant = tree.get("presets", [])
	var list: Array = presets if presets is Array else []
	while list.size() < unlocked: list.append({})
	tree["presets"] = list
	tree["active_preset"] = clampi(int(tree.get("active_preset", 0)), 0, unlocked - 1)
	if tree.get("gem_nodes") is not Dictionary:
		tree["gem_nodes"] = {}
	return tree

static func active_alloc(profile: Dictionary) -> Dictionary:
	var tree := ensure(profile)
	var idx := int(tree.active_preset)
	var presets: Array = tree.presets
	var alloc: Variant = presets[idx]
	if alloc is not Dictionary:
		presets[idx] = {}
		return presets[idx]
	return alloc as Dictionary

static func spent_points(profile: Dictionary) -> int:
	var alloc := active_alloc(profile)
	var spent := 0
	for node: Dictionary in NODES:
		if is_gem_node(node): continue
		spent += clampi(int(alloc.get(String(node.id), 0)), 0, int(node.cap))
	return spent

static func available_points(profile: Dictionary) -> int:
	return maxi(0, MetaProgression.total_skill_points(profile) - spent_points(profile))

static func is_synced_by_pass(profile: Dictionary, node: Dictionary) -> bool:
	var pass_id := String(node.get("pass_sync", ""))
	return pass_id != "" and Economy.has_pass(profile, pass_id)

static func node_level(profile: Dictionary, node_id: String) -> int:
	var node := node_by_id(node_id)
	if node.is_empty(): return 0
	if is_synced_by_pass(profile, node):
		return int(node.cap)
	var tree := ensure(profile)
	if is_gem_node(node):
		var gn: Dictionary = tree.get("gem_nodes", {})
		return clampi(int(gn.get(node_id, 0)), 0, int(node.cap))
	return clampi(int(active_alloc(profile).get(node_id, 0)), 0, int(node.cap))

static func can_invest(profile: Dictionary, node_id: String) -> Dictionary:
	var node := node_by_id(node_id)
	if node.is_empty(): return {"ok": false, "reason": "존재하지 않는 노드입니다."}
	var lv := node_level(profile, node_id)
	if lv >= int(node.cap):
		if is_synced_by_pass(profile, node):
			return {"ok": false, "reason": "상점 패스로 이미 영구 해금됨!"}
		return {"ok": false, "reason": "최대 레벨입니다."}
	var req := String(node.get("req", ""))
	if req != "" and node_level(profile, req) <= 0:
		var req_node := node_by_id(req)
		return {"ok": false, "reason": "선행 노드(%s)가 필요합니다." % String(req_node.get("name", req))}
	if is_gem_node(node):
		var gcost := int(node.get("gem_cost", 60))
		if int(profile.get("gems", 0)) < gcost:
			return {"ok": false, "reason": "보석이 부족합니다 (%d★ 필요)." % gcost}
		return {"ok": true, "reason": "", "gem_cost": gcost}
	if available_points(profile) <= 0:
		return {"ok": false, "reason": "스킬 포인트가 부족합니다."}
	return {"ok": true, "reason": ""}

static func invest(profile: Dictionary, node_id: String) -> Dictionary:
	var check := can_invest(profile, node_id)
	if not bool(check.ok): return check
	var node := node_by_id(node_id)
	var next_lv := node_level(profile, node_id) + 1
	if is_gem_node(node):
		var gcost := int(node.get("gem_cost", 60))
		profile["gems"] = int(profile.get("gems", 0)) - gcost
		var tree := ensure(profile)
		var gn: Dictionary = tree.get("gem_nodes", {})
		gn[node_id] = next_lv
		tree["gem_nodes"] = gn
		return {"ok": true, "reason": "", "node_id": node_id, "level": next_lv, "gem_cost": gcost, "available": available_points(profile)}
	var alloc := active_alloc(profile)
	alloc[node_id] = next_lv
	return {"ok": true, "reason": "", "node_id": node_id, "level": next_lv, "available": available_points(profile)}

static func select_preset(profile: Dictionary, index: int) -> bool:
	var tree := ensure(profile)
	if index < 0 or index >= int(tree.unlocked_presets): return false
	tree["active_preset"] = index
	return true

static func next_preset_cost(profile: Dictionary) -> int:
	var tree := ensure(profile)
	var unlocked := int(tree.unlocked_presets)
	if unlocked >= MAX_PRESETS: return 0
	return int(PRESET_COSTS[unlocked])

static func unlock_preset(profile: Dictionary) -> Dictionary:
	var tree := ensure(profile)
	var unlocked := int(tree.unlocked_presets)
	if unlocked >= MAX_PRESETS:
		return {"ok": false, "reason": "최대 프리셋(5개)을 모두 해금했습니다.", "cost": 0}
	var cost := int(PRESET_COSTS[unlocked])
	var gems := int(profile.get("gems", 0))
	if gems < cost:
		return {"ok": false, "reason": "보석이 부족합니다.", "cost": cost}
	profile["gems"] = gems - cost
	tree["unlocked_presets"] = unlocked + 1
	var presets: Array = tree.presets
	presets.append({})
	tree["active_preset"] = unlocked
	return {"ok": true, "reason": "", "cost": cost, "unlocked_presets": unlocked + 1}

static func reset_active(profile: Dictionary) -> Dictionary:
	if spent_points(profile) <= 0:
		return {"ok": false, "reason": "초기화할 스킬 포인트가 없습니다.", "cost": 0}
	var gems := int(profile.get("gems", 0))
	if gems < RESET_GEM_COST:
		return {"ok": false, "reason": "보석이 부족합니다.", "cost": RESET_GEM_COST}
	profile["gems"] = gems - RESET_GEM_COST
	var tree := ensure(profile)
	var presets: Array = tree.presets
	presets[int(tree.active_preset)] = {}
	return {"ok": true, "reason": "", "cost": RESET_GEM_COST, "available": available_points(profile)}

static func stat_mods(profile: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for node: Dictionary in NODES:
		var lv := node_level(profile, String(node.id))
		if lv <= 0: continue
		var key := String(node.get("stat", ""))
		if key != "":
			out[key] = float(out.get(key, 0.0)) + float(node.step) * float(lv)
		var extras: Variant = node.get("extra_stats", {})
		if extras is Dictionary:
			for ek: Variant in (extras as Dictionary):
				var sk := String(ek)
				out[sk] = float(out.get(sk, 0.0)) + float((extras as Dictionary)[ek]) * float(lv)
	return out

static func clamp_meta_mods(mods: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: Variant in mods:
		var k := String(key)
		var v := float(mods[key])
		if META_CAPS.has(k): out[k] = minf(v, float(META_CAPS[k]))
		else: out[k] = v
	return out
