extends RefCounted
## P8-07: 16 permanent Base Performance Upgrades with random coin/ticket draw (uniform over
## non-maxed upgrades + full legal probability disclosure) and targeted gem purchase.

const UPGRADES := [
	{"id": "atk", "name": "공격력", "stat": "damage", "step": 0.02, "cap": 20, "fmt": "+%.0f%%", "scale": 100.0, "desc": "모든 기본 무기 및 스킬 피해가 증가합니다."},
	{"id": "rate", "name": "공격 속도", "stat": "rate", "step": 0.015, "cap": 20, "fmt": "+%.1f%%", "scale": 100.0, "desc": "주무기 발사 간격이 짧아집니다."},
	{"id": "crit", "name": "치명타 확률", "stat": "crit", "step": 0.01, "cap": 15, "fmt": "+%.0f%%", "scale": 100.0, "desc": "공격이 치명타로 적중할 확률이 오릅니다."},
	{"id": "crit_dmg", "name": "치명타 피해", "stat": "crit_dmg", "step": 0.05, "cap": 15, "fmt": "+%.0f%%", "scale": 100.0, "desc": "치명타 적중 시 추가 피해 배율이 오릅니다."},
	{"id": "hp", "name": "최대 체력", "stat": "hp", "step": 10.0, "cap": 20, "fmt": "+%.0f", "scale": 1.0, "desc": "출격 시작 최대 체력이 증가합니다."},
	{"id": "shield", "name": "보호막", "stat": "shield", "step": 8.0, "cap": 20, "fmt": "+%.0f", "scale": 1.0, "desc": "출격 시작 최대 보호막이 증가합니다."},
	{"id": "shield_regen", "name": "보호막 재생", "stat": "shield_regen", "step": 0.3, "cap": 15, "fmt": "+%.1f/s", "scale": 1.0, "desc": "초당 보호막 회복 속도가 증가합니다."},
	{"id": "speed", "name": "이동 속도", "stat": "speed", "step": 0.015, "cap": 15, "fmt": "+%.1f%%", "scale": 100.0, "desc": "기체 기본 이동 속도가 증가합니다."},
	{"id": "dash", "name": "대시 회복", "stat": "dash", "step": 0.04, "cap": 10, "fmt": "+%.0f%%", "scale": 100.0, "desc": "대시 스태미나 충전 속도가 빨라집니다."},
	{"id": "xp", "name": "경험치 획득", "stat": "xp", "step": 0.03, "cap": 15, "fmt": "+%.0f%%", "scale": 100.0, "desc": "경험치 수정 획득량이 증가합니다."},
	{"id": "magnet", "name": "자석 범위", "stat": "magnet", "step": 0.08, "cap": 15, "fmt": "+%.0f%%", "scale": 100.0, "desc": "경험치·버프 흡수 범위가 넓어집니다."},
	{"id": "ult", "name": "궁극기 충전", "stat": "ult", "step": 0.03, "cap": 15, "fmt": "+%.0f%%", "scale": 100.0, "desc": "궁극기 게이지 충전 속도가 빨라집니다."},
	{"id": "perk", "name": "특전 게이지", "stat": "perk", "step": 0.03, "cap": 15, "fmt": "+%.0f%%", "scale": 100.0, "desc": "특전 게이지 충전 속도가 빨라집니다."},
	{"id": "boss_dmg", "name": "보스 피해", "stat": "boss_dmg", "step": 0.03, "cap": 15, "fmt": "+%.0f%%", "scale": 100.0, "desc": "중간·최종 보스 및 차원 추격자 피해가 증가합니다."},
	{"id": "dmg_reduce", "name": "받는 피해 감소", "stat": "dmg_reduce", "step": 0.01, "cap": 15, "fmt": "-%.0f%%", "scale": 100.0, "desc": "적의 공격으로 받는 최종 피해가 줄어듭니다."},
	{"id": "coin_gain", "name": "코인 획득", "stat": "coin_gain", "step": 0.04, "cap": 20, "fmt": "+%.0f%%", "scale": 100.0, "desc": "출격 종료 시 획득하는 코인이 증가합니다."},
]

const RANDOM_COIN_BASE := 30
const RANDOM_COIN_STEP := 15
const TARGETED_GEM_BASE := 60
const TARGETED_GEM_STEP := 15

static func by_id(id: String) -> Dictionary:
	for entry: Dictionary in UPGRADES:
		if String(entry.id) == id: return entry
	return {}

static func level_of(profile: Dictionary, id: String) -> int:
	var entry := by_id(id)
	if entry.is_empty(): return 0
	var levels: Dictionary = profile.get("base_upgrades", {})
	return clampi(int(levels.get(id, 0)), 0, int(entry.cap))

static func total_levels(profile: Dictionary) -> int:
	var total := 0
	for entry: Dictionary in UPGRADES:
		total += level_of(profile, String(entry.id))
	return total

static func max_total_levels() -> int:
	var total := 0
	for entry: Dictionary in UPGRADES:
		total += int(entry.cap)
	return total

static func eligible_ids(profile: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for entry: Dictionary in UPGRADES:
		var id := String(entry.id)
		if level_of(profile, id) < int(entry.cap): out.append(id)
	return out

static func random_coin_cost(profile: Dictionary) -> int:
	return RANDOM_COIN_BASE + total_levels(profile) * RANDOM_COIN_STEP

static func targeted_gem_cost(profile: Dictionary, id: String) -> int:
	return TARGETED_GEM_BASE + level_of(profile, id) * TARGETED_GEM_STEP

## Legal probability disclosure: returns all 16 entries with exact probability (0.0 for maxed).
static func probabilities(profile: Dictionary) -> Array[Dictionary]:
	var elig := eligible_ids(profile)
	var p := 1.0 / float(elig.size()) if not elig.is_empty() else 0.0
	var out: Array[Dictionary] = []
	for entry: Dictionary in UPGRADES:
		var id := String(entry.id)
		var lv := level_of(profile, id)
		var cap := int(entry.cap)
		out.append({
			"id": id,
			"name": String(entry.name),
			"level": lv,
			"cap": cap,
			"prob": p if lv < cap else 0.0,
		})
	return out

static func format_value(entry: Dictionary, level: int) -> String:
	var value := float(entry.step) * float(level) * float(entry.scale)
	return String(entry.fmt) % value

static func draw_random(profile: Dictionary, use_ticket: bool = false, rng: RandomNumberGenerator = null) -> Dictionary:
	var elig := eligible_ids(profile)
	if elig.is_empty():
		return {"ok": false, "reason": "모든 기본 강화가 최대 레벨입니다.", "id": "", "level": 0, "cost": 0}
	var cost := 0
	if use_ticket:
		var tickets := int(profile.get("tickets", 0))
		if tickets <= 0:
			return {"ok": false, "reason": "기본 강화 뽑기권이 부족합니다.", "id": "", "level": 0, "cost": 0}
		profile["tickets"] = tickets - 1
	else:
		cost = random_coin_cost(profile)
		var coins := int(profile.get("coins", 0))
		if coins < cost:
			return {"ok": false, "reason": "코인이 부족합니다.", "id": "", "level": 0, "cost": cost}
		profile["coins"] = coins - cost
	var idx := rng.randi_range(0, elig.size() - 1) if rng != null else randi_range(0, elig.size() - 1)
	var picked := elig[idx]
	var levels: Dictionary = profile.get("base_upgrades", {})
	var next_lv := level_of(profile, picked) + 1
	levels[picked] = next_lv
	profile["base_upgrades"] = levels
	var entry := by_id(picked)
	return {"ok": true, "reason": "", "id": picked, "name": String(entry.name), "level": next_lv, "cap": int(entry.cap), "cost": cost, "used_ticket": use_ticket}

static func buy_targeted(profile: Dictionary, id: String, discount_pct: int = 0) -> Dictionary:
	var entry := by_id(id)
	if entry.is_empty():
		return {"ok": false, "reason": "알 수 없는 업그레이드입니다.", "cost": 0}
	var lv := level_of(profile, id)
	var cap := int(entry.cap)
	if lv >= cap:
		return {"ok": false, "reason": "이미 최대 레벨입니다.", "cost": 0}
	var raw_cost := targeted_gem_cost(profile, id)
	var cost := maxi(1, int(round(float(raw_cost) * (1.0 - clampf(float(discount_pct), 0.0, 90.0) / 100.0))))
	var gems := int(profile.get("gems", 0))
	if gems < cost:
		return {"ok": false, "reason": "보석이 부족합니다.", "cost": cost}
	profile["gems"] = gems - cost
	var levels: Dictionary = profile.get("base_upgrades", {})
	levels[id] = lv + 1
	profile["base_upgrades"] = levels
	return {"ok": true, "reason": "", "id": id, "name": String(entry.name), "level": lv + 1, "cap": cap, "cost": cost}

static func stat_mods(profile: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for entry: Dictionary in UPGRADES:
		var lv := level_of(profile, String(entry.id))
		if lv <= 0: continue
		var key := String(entry.stat)
		out[key] = float(out.get(key, 0.0)) + float(entry.step) * float(lv)
	return out
