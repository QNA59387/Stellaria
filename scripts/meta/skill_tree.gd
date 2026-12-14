extends RefCounted
## P8-08: Shared Skill Tree across all ships using pooled Skill Points (max 420 SP = 14 ships x 30).
## 4 branches (attack, utility, survival, defense) x 10 nodes = 40 nodes / 420 total SP cost.
## Includes 5 presets (slot 0 free, slots 1..4 cost 50/100/200/400 gems), gem reset (10 gems),
## and global Meta Cap clamping.

const MetaProgression = preload("res://scripts/meta/meta_progression.gd")

const BRANCHES := [
	{"id": "attack", "name": "공격", "color": Color("ff5c77")},
	{"id": "utility", "name": "유틸리티", "color": Color("40dfe8")},
	{"id": "survival", "name": "생존", "color": Color("52f497")},
	{"id": "defense", "name": "방어", "color": Color("5aa8ff")},
]

const MAX_PRESETS := 5
const PRESET_COSTS := [0, 50, 100, 200, 400]
const RESET_GEM_COST := 10

## 40 nodes total: each branch has 10 nodes summing to 105 SP -> 4 x 105 = 420 SP.
## req: prerequisite node id (must have >= 1 point), "" for root nodes.
const NODES := [
	# --- ATTACK (105 SP) ---
	{"id": "atk_1", "branch": "attack", "tier": 1, "name": "정밀 조준", "stat": "damage", "step": 0.02, "cap": 15, "req": "", "desc": "공격력 +2%/레벨"},
	{"id": "atk_2", "branch": "attack", "tier": 1, "name": "신속 장전", "stat": "rate", "step": 0.015, "cap": 15, "req": "atk_1", "desc": "공격 속도 +1.5%/레벨"},
	{"id": "atk_3", "branch": "attack", "tier": 2, "name": "급소 간파", "stat": "crit", "step": 0.01, "cap": 15, "req": "atk_1", "desc": "치명타 확률 +1%/레벨"},
	{"id": "atk_4", "branch": "attack", "tier": 2, "name": "치명 증폭", "stat": "crit_dmg", "step": 0.04, "cap": 15, "req": "atk_3", "desc": "치명타 피해 +4%/레벨"},
	{"id": "atk_5", "branch": "attack", "tier": 2, "name": "고에너지 포탄", "stat": "damage", "step": 0.025, "cap": 15, "req": "atk_2", "desc": "공격력 +2.5%/레벨"},
	{"id": "atk_6", "branch": "attack", "tier": 3, "name": "거신 학살자", "stat": "boss_dmg", "step": 0.04, "cap": 8, "req": "atk_4", "desc": "보스 피해 +4%/레벨"},
	{"id": "atk_7", "branch": "attack", "tier": 3, "name": "과부하 연사", "stat": "rate", "step": 0.02, "cap": 8, "req": "atk_5", "desc": "공격 속도 +2%/레벨"},
	{"id": "atk_8", "branch": "attack", "tier": 3, "name": "절멸 화력", "stat": "crit_dmg", "step": 0.05, "cap": 8, "req": "atk_6", "desc": "치명타 피해 +5%/레벨"},
	{"id": "atk_su_mastery", "branch": "attack", "tier": 4, "name": "시작 강화 증폭", "stat": "damage", "step": 0.04, "cap": 3, "req": "atk_7", "special": "su_boost", "desc": "공격력 +4%/레벨 및 시작 강화 시너지 강화"},
	{"id": "atk_apex", "branch": "attack", "tier": 4, "name": "성간 초신성", "stat": "boss_dmg", "step": 0.06, "cap": 3, "req": "atk_8", "special": "apex_atk", "desc": "보스 피해 +6%/레벨"},

	# --- UTILITY (105 SP) ---
	{"id": "util_1", "branch": "utility", "tier": 1, "name": "성운 수집기", "stat": "xp", "step": 0.025, "cap": 15, "req": "", "desc": "경험치 획득 +2.5%/레벨"},
	{"id": "util_2", "branch": "utility", "tier": 1, "name": "중력 견인", "stat": "magnet", "step": 0.06, "cap": 15, "req": "util_1", "desc": "자석 범위 +6%/레벨"},
	{"id": "util_3", "branch": "utility", "tier": 2, "name": "황금 항로", "stat": "coin_gain", "step": 0.04, "cap": 15, "req": "util_1", "desc": "코인 획득 +4%/레벨"},
	{"id": "util_4", "branch": "utility", "tier": 2, "name": "궁극 축전기", "stat": "ult", "step": 0.025, "cap": 15, "req": "util_2", "desc": "궁극기 충전 +2.5%/레벨"},
	{"id": "util_5", "branch": "utility", "tier": 2, "name": "특전 공명", "stat": "perk", "step": 0.025, "cap": 15, "req": "util_3", "desc": "특전 게이지 +2.5%/레벨"},
	{"id": "util_6", "branch": "utility", "tier": 3, "name": "추진기 튜닝", "stat": "speed", "step": 0.02, "cap": 8, "req": "util_4", "desc": "이동 속도 +2%/레벨"},
	{"id": "util_7", "branch": "utility", "tier": 3, "name": "고속 축적", "stat": "xp", "step": 0.035, "cap": 8, "req": "util_5", "desc": "경험치 획득 +3.5%/레벨"},
	{"id": "util_8", "branch": "utility", "tier": 3, "name": "전술 부스터", "stat": "dash", "step": 0.05, "cap": 8, "req": "util_6", "desc": "대시 회복 +5%/레벨"},
	{"id": "util_perk_slot", "branch": "utility", "tier": 4, "name": "특전 확장", "stat": "perk", "step": 0.06, "cap": 3, "req": "util_7", "special": "perk_expand", "desc": "특전 게이지 +6%/레벨 · 빠른 특전 해금"},
	{"id": "util_apex", "branch": "utility", "tier": 4, "name": "성계 지배자", "stat": "coin_gain", "step": 0.08, "cap": 3, "req": "util_8", "special": "apex_util", "desc": "코인 획득 +8%/레벨"},

	# --- SURVIVAL (105 SP) ---
	{"id": "surv_1", "branch": "survival", "tier": 1, "name": "선체 보강", "stat": "hp", "step": 10.0, "cap": 15, "req": "", "desc": "최대 체력 +10/레벨"},
	{"id": "surv_2", "branch": "survival", "tier": 1, "name": "긴급 기동", "stat": "speed", "step": 0.015, "cap": 15, "req": "surv_1", "desc": "이동 속도 +1.5%/레벨"},
	{"id": "surv_3", "branch": "survival", "tier": 2, "name": "스태미나 뱅크", "stat": "dash", "step": 0.03, "cap": 15, "req": "surv_1", "desc": "대시 회복 +3%/레벨"},
	{"id": "surv_4", "branch": "survival", "tier": 2, "name": "나노 재생", "stat": "hp", "step": 12.0, "cap": 15, "req": "surv_2", "desc": "최대 체력 +12/레벨"},
	{"id": "surv_5", "branch": "survival", "tier": 2, "name": "회피 기동", "stat": "dmg_reduce", "step": 0.008, "cap": 15, "req": "surv_3", "desc": "받는 피해 -0.8%/레벨"},
	{"id": "surv_6", "branch": "survival", "tier": 3, "name": "비상 추진", "stat": "ult", "step": 0.03, "cap": 8, "req": "surv_4", "desc": "궁극기 충전 +3%/레벨"},
	{"id": "surv_7", "branch": "survival", "tier": 3, "name": "생체 합금", "stat": "hp", "step": 15.0, "cap": 8, "req": "surv_5", "desc": "최대 체력 +15/레벨"},
	{"id": "surv_8", "branch": "survival", "tier": 3, "name": "광속 회피", "stat": "speed", "step": 0.02, "cap": 8, "req": "surv_6", "desc": "이동 속도 +2%/레벨"},
	{"id": "surv_revive", "branch": "survival", "tier": 4, "name": "불사조 코어", "stat": "hp", "step": 25.0, "cap": 3, "req": "surv_7", "special": "phoenix_core", "desc": "최대 체력 +25/레벨"},
	{"id": "surv_apex", "branch": "survival", "tier": 4, "name": "영구 기관", "stat": "dash", "step": 0.08, "cap": 3, "req": "surv_8", "special": "apex_surv", "desc": "대시 회복 +8%/레벨"},

	# --- DEFENSE (105 SP) ---
	{"id": "def_1", "branch": "defense", "tier": 1, "name": "에너지 방벽", "stat": "shield", "step": 8.0, "cap": 15, "req": "", "desc": "최대 보호막 +8/레벨"},
	{"id": "def_2", "branch": "defense", "tier": 1, "name": "위상 충전", "stat": "shield_regen", "step": 0.25, "cap": 15, "req": "def_1", "desc": "보호막 재생 +0.25/s/레벨"},
	{"id": "def_3", "branch": "defense", "tier": 2, "name": "충격 흡수", "stat": "dmg_reduce", "step": 0.008, "cap": 15, "req": "def_1", "desc": "받는 피해 -0.8%/레벨"},
	{"id": "def_4", "branch": "defense", "tier": 2, "name": "중장갑 외피", "stat": "shield", "step": 10.0, "cap": 15, "req": "def_2", "desc": "최대 보호막 +10/레벨"},
	{"id": "def_5", "branch": "defense", "tier": 2, "name": "역장 강화", "stat": "shield_regen", "step": 0.3, "cap": 15, "req": "def_3", "desc": "보호막 재생 +0.3/s/레벨"},
	{"id": "def_6", "branch": "defense", "tier": 3, "name": "반사 코팅", "stat": "dmg_reduce", "step": 0.01, "cap": 8, "req": "def_4", "desc": "받는 피해 -1%/레벨"},
	{"id": "def_7", "branch": "defense", "tier": 3, "name": "요새 방벽", "stat": "shield", "step": 14.0, "cap": 8, "req": "def_5", "desc": "최대 보호막 +14/레벨"},
	{"id": "def_8", "branch": "defense", "tier": 3, "name": "고속 재생 코어", "stat": "shield_regen", "step": 0.4, "cap": 8, "req": "def_6", "desc": "보호막 재생 +0.4/s/레벨"},
	{"id": "def_aegis", "branch": "defense", "tier": 4, "name": "이지스 매트릭스", "stat": "dmg_reduce", "step": 0.02, "cap": 3, "req": "def_7", "special": "aegis", "desc": "받는 피해 -2%/레벨"},
	{"id": "def_apex", "branch": "defense", "tier": 4, "name": "절대 방어막", "stat": "shield", "step": 25.0, "cap": 3, "req": "def_8", "special": "apex_def", "desc": "최대 보호막 +25/레벨"},
]

## Global Meta Cap (+BAL-META-CAP): prevents total combined meta stats from breaking combat pacing.
const META_CAPS := {
	"damage": 1.20,
	"rate": 0.70,
	"crit": 0.35,
	"crit_dmg": 1.50,
	"hp": 450.0,
	"shield": 350.0,
	"shield_regen": 10.0,
	"speed": 0.45,
	"dash": 0.80,
	"xp": 1.00,
	"magnet": 2.00,
	"ult": 0.80,
	"perk": 0.80,
	"boss_dmg": 0.80,
	"dmg_reduce": 0.30,
	"coin_gain": 1.50,
}

static func max_tree_cost() -> int:
	var sum := 0
	for node: Dictionary in NODES: sum += int(node.cap)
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
		st = {"active_preset": 0, "unlocked_presets": 1, "presets": [{}]}
		profile["skill_tree"] = st
	var tree: Dictionary = st
	var unlocked := clampi(int(tree.get("unlocked_presets", 1)), 1, MAX_PRESETS)
	tree["unlocked_presets"] = unlocked
	var presets: Variant = tree.get("presets", [])
	var list: Array = presets if presets is Array else []
	while list.size() < unlocked: list.append({})
	tree["presets"] = list
	tree["active_preset"] = clampi(int(tree.get("active_preset", 0)), 0, unlocked - 1)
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
		spent += clampi(int(alloc.get(String(node.id), 0)), 0, int(node.cap))
	return spent

static func available_points(profile: Dictionary) -> int:
	return maxi(0, MetaProgression.total_skill_points(profile) - spent_points(profile))

static func node_level(profile: Dictionary, node_id: String) -> int:
	var node := node_by_id(node_id)
	if node.is_empty(): return 0
	return clampi(int(active_alloc(profile).get(node_id, 0)), 0, int(node.cap))

static func can_invest(profile: Dictionary, node_id: String) -> Dictionary:
	var node := node_by_id(node_id)
	if node.is_empty(): return {"ok": false, "reason": "존재하지 않는 노드입니다."}
	var lv := node_level(profile, node_id)
	if lv >= int(node.cap): return {"ok": false, "reason": "최대 레벨입니다."}
	var req := String(node.get("req", ""))
	if req != "" and node_level(profile, req) <= 0:
		var req_node := node_by_id(req)
		return {"ok": false, "reason": "선행 노드(%s)가 필요합니다." % String(req_node.get("name", req))}
	if available_points(profile) <= 0:
		return {"ok": false, "reason": "스킬 포인트가 부족합니다."}
	return {"ok": true, "reason": ""}

static func invest(profile: Dictionary, node_id: String) -> Dictionary:
	var check := can_invest(profile, node_id)
	if not bool(check.ok): return check
	var alloc := active_alloc(profile)
	var next_lv := node_level(profile, node_id) + 1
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
	var alloc := active_alloc(profile)
	var out: Dictionary = {}
	for node: Dictionary in NODES:
		var lv := clampi(int(alloc.get(String(node.id), 0)), 0, int(node.cap))
		if lv <= 0: continue
		var key := String(node.stat)
		out[key] = float(out.get(key, 0.0)) + float(node.step) * float(lv)
	return out

static func clamp_meta_mods(mods: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: Variant in mods:
		var k := String(key)
		var v := float(mods[key])
		if META_CAPS.has(k): out[k] = minf(v, float(META_CAPS[k]))
		else: out[k] = v
	return out
