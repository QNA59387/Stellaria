extends RefCounted
## P8-07 (v2): 5x5 Adjacent-Unlock Permanent Base Upgrade Grid (25 tiles, index 0..24).
## - Center tile (#13, row 2 col 2, id="atk") starts owned at Lv.1 (Red).
## - Only Owned tiles (Red, lv >= 1 & < cap) and orthogonally adjacent Frontier tiles (Orange, lv == 0)
##   are eligible for random coin/ticket draws and direct targeted gem purchases.
## - Unreached tiles (White/Dim) cannot be drawn or bought until an adjacent tile is owned.
## - Tile #3 (row 0 col 2, id="nova_ship") unlocks the special ship `nova_core` on Lv.1, and each
##   subsequent hit (Lv.2..31) directly raises `nova_core`'s ship level (Lv.1..30) — its ONLY way to level up!
## - Higher levels grant progressively larger stat increments: delta(k) = step * (1 + 0.08 * (k - 1)).

const Economy = preload("res://scripts/meta/economy.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")

const GRID_SIZE := 5
const CENTER_ID := "atk"
const SPECIAL_SHIP_TILE_ID := "nova_ship"
const SPECIAL_SHIP_ID := "nova_core"
const LEVEL_GROWTH := 0.08 # +8% larger increment per level step

## 25 tiles in row-major order (row = idx / 5, col = idx % 5; 1-based slot = idx + 1).
const UPGRADES := [
	# Row 0 (#1..#5) — #3 is the special ship unlock & level-up tile!
	{"id": "crit_dmg", "slot": 1, "row": 0, "col": 0, "name": "치명타 피해", "stat": "crit_dmg", "step": 0.04, "cap": 15, "fmt": "+%.1f%%", "scale": 100.0, "desc": "치명타 적중 시 추가 피해 배율이 오릅니다."},
	{"id": "boss_dmg", "slot": 2, "row": 0, "col": 1, "name": "보스 피해", "stat": "boss_dmg", "step": 0.025, "cap": 15, "fmt": "+%.1f%%", "scale": 100.0, "desc": "중간·최종 보스 및 차원 추격자 피해가 증가합니다."},
	{"id": "nova_ship", "slot": 3, "row": 0, "col": 2, "name": "★ 슈퍼노바", "stat": "", "step": 1.0, "cap": 31, "fmt": "Lv.%.0f", "scale": 1.0, "special_ship": "nova_core", "desc": "최초 획득 시 특수 기체 [슈퍼노바] 해금! 이후 이 칸을 다시 뽑을 때마다 슈퍼노바 기체 레벨이 +1 상승합니다 (전투 경험치로 레벨업 불가)."},
	{"id": "ult", "slot": 4, "row": 0, "col": 3, "name": "궁극기 충전", "stat": "ult", "step": 0.025, "cap": 15, "fmt": "+%.1f%%", "scale": 100.0, "desc": "궁극기 게이지 충전 속도가 빨라집니다."},
	{"id": "elem_power", "slot": 5, "row": 0, "col": 4, "name": "속성 증폭", "stat": "elem_dmg", "step": 0.025, "cap": 15, "fmt": "+%.1f%%", "scale": 100.0, "desc": "화염·빙결·번개·해킹·소환 등 모든 속성 피해가 증가합니다."},
	# Row 1 (#6..#10)
	{"id": "crit", "slot": 6, "row": 1, "col": 0, "name": "치명타 확률", "stat": "crit", "step": 0.008, "cap": 15, "fmt": "+%.1f%%", "scale": 100.0, "desc": "공격이 치명타로 적중할 확률이 오릅니다."},
	{"id": "rate", "slot": 7, "row": 1, "col": 1, "name": "공격 속도", "stat": "rate", "step": 0.012, "cap": 20, "fmt": "+%.1f%%", "scale": 100.0, "desc": "주무기 발사 간격 및 차징 속도가 빨라집니다."},
	{"id": "perk", "slot": 8, "row": 1, "col": 2, "name": "특전 게이지", "stat": "perk", "step": 0.025, "cap": 15, "fmt": "+%.1f%%", "scale": 100.0, "desc": "특전 게이지 충전 속도가 빨라집니다."},
	{"id": "proj_speed", "slot": 9, "row": 1, "col": 3, "name": "탄속 증가", "stat": "bullet_speed", "step": 0.025, "cap": 12, "fmt": "+%.1f%%", "scale": 100.0, "desc": "발사되는 탄환과 투사체의 비행 속도가 빨라집니다."},
	{"id": "shield_regen", "slot": 10, "row": 1, "col": 4, "name": "보호막 재생", "stat": "shield_regen", "step": 0.25, "cap": 15, "fmt": "+%.1f/s", "scale": 1.0, "desc": "초당 보호막 회복 속도가 증가합니다."},
	# Row 2 (#11..#15) — Center #13 is atk (starts Lv.1!)
	{"id": "pierce_dmg", "slot": 11, "row": 2, "col": 0, "name": "범위·관통력", "stat": "aoe_dmg", "step": 0.025, "cap": 15, "fmt": "+%.1f%%", "scale": 100.0, "desc": "폭발·광선·관통 공격의 피해량이 증가합니다."},
	{"id": "hp", "slot": 12, "row": 2, "col": 1, "name": "최대 체력", "stat": "hp", "step": 8.0, "cap": 20, "fmt": "+%.0f", "scale": 1.0, "desc": "출격 시작 최대 체력이 증가합니다."},
	{"id": "atk", "slot": 13, "row": 2, "col": 2, "name": "공격력", "stat": "damage", "step": 0.018, "cap": 20, "fmt": "+%.1f%%", "scale": 100.0, "starter": true, "desc": "기본 지급 중앙 코어! 모든 기본 무기 및 스킬 피해가 증가합니다."},
	{"id": "shield", "slot": 14, "row": 2, "col": 3, "name": "보호막", "stat": "shield", "step": 6.5, "cap": 20, "fmt": "+%.0f", "scale": 1.0, "desc": "출격 시작 최대 보호막이 증가합니다."},
	{"id": "hp_regen", "slot": 15, "row": 2, "col": 4, "name": "체력 재생", "stat": "hp_regen", "step": 0.12, "cap": 15, "fmt": "+%.2f/s", "scale": 1.0, "desc": "전투 중 초당 체력 자동 회복량이 증가합니다."},
	# Row 3 (#16..#20)
	{"id": "speed", "slot": 16, "row": 3, "col": 0, "name": "이동 속도", "stat": "speed", "step": 0.012, "cap": 15, "fmt": "+%.1f%%", "scale": 100.0, "desc": "기체 기본 이동 속도가 증가합니다."},
	{"id": "dash", "slot": 17, "row": 3, "col": 1, "name": "대시 회복", "stat": "dash", "step": 0.032, "cap": 12, "fmt": "+%.1f%%", "scale": 100.0, "desc": "대시 스태미나 충전 속도가 빨라집니다."},
	{"id": "xp", "slot": 18, "row": 3, "col": 2, "name": "경험치 획득", "stat": "xp", "step": 0.025, "cap": 15, "fmt": "+%.1f%%", "scale": 100.0, "desc": "인게임 레벨업 경험치 획득량이 증가합니다."},
	{"id": "dmg_reduce", "slot": 19, "row": 3, "col": 3, "name": "피해 감소", "stat": "dmg_reduce", "step": 0.008, "cap": 15, "fmt": "-%.1f%%", "scale": 100.0, "desc": "적의 공격으로 받는 최종 피해가 줄어듭니다."},
	{"id": "summon_dmg", "slot": 20, "row": 3, "col": 4, "name": "소환물 강화", "stat": "summon_dmg", "step": 0.03, "cap": 15, "fmt": "+%.1f%%", "scale": 100.0, "desc": "드론·위성·유도탄·소환체 피해가 증가합니다."},
	# Row 4 (#21..#25)
	{"id": "magnet", "slot": 21, "row": 4, "col": 0, "name": "자석 범위", "stat": "magnet", "step": 0.065, "cap": 15, "fmt": "+%.1f%%", "scale": 100.0, "desc": "경험치·버프 흡수 범위가 넓어집니다."},
	{"id": "coin_gain", "slot": 22, "row": 4, "col": 1, "name": "코인 획득", "stat": "coin_gain", "step": 0.03, "cap": 20, "fmt": "+%.1f%%", "scale": 100.0, "desc": "출격 종료 시 획득하는 코인이 증가합니다."},
	{"id": "luck", "slot": 23, "row": 4, "col": 2, "name": "카드 행운", "stat": "luck", "step": 0.015, "cap": 15, "fmt": "+%.1f%%", "scale": 100.0, "desc": "상위 등급 카드 등장 확률과 상자 운이 증가합니다."},
	{"id": "score_gain", "slot": 24, "row": 4, "col": 3, "name": "점수 배율", "stat": "score_gain", "step": 0.025, "cap": 15, "fmt": "+%.1f%%", "scale": 100.0, "desc": "처치 및 보스 격파 시 획득 점수가 증가합니다."},
	{"id": "start_xp", "slot": 25, "row": 4, "col": 4, "name": "초기 가속", "stat": "start_xp", "step": 0.03, "cap": 12, "fmt": "+%.1f%%", "scale": 100.0, "desc": "출격 초반 경험치 획득 및 레벨업 속도가 빨라집니다."},
]

const RANDOM_COIN_BASE := 40
const RANDOM_COIN_UNLOCK_STEP := 15 # +15 C per unlocked tile beyond starter #13
const RANDOM_COIN_DRAW_STEP := 3 # +3 C per total drawn level (gentle long-term slope)
const FRONTIER_WEIGHT := 2.0 # Orange (unowned adjacent) tiles are 2x more likely to be drawn
const TARGETED_GEM_BASE := 35
const TARGETED_GEM_STEP := 8

static func by_id(id: String) -> Dictionary:
	for entry: Dictionary in UPGRADES:
		if String(entry.id) == id: return entry
	return {}

static func by_pos(row: int, col: int) -> Dictionary:
	if row < 0 or row >= GRID_SIZE or col < 0 or col >= GRID_SIZE: return {}
	return UPGRADES[row * GRID_SIZE + col]

static func ensure(profile: Dictionary) -> void:
	if profile.get("base_upgrades") is not Dictionary:
		profile["base_upgrades"] = {}
	var levels: Dictionary = profile["base_upgrades"]
	if int(levels.get(CENTER_ID, 0)) < 1:
		levels[CENTER_ID] = 1

static func level_of(profile: Dictionary, id: String) -> int:
	var entry := by_id(id)
	if entry.is_empty(): return 0
	var levels: Dictionary = profile.get("base_upgrades", {})
	var raw := int(levels.get(id, 1 if id == CENTER_ID else 0))
	if id == CENTER_ID: raw = maxi(1, raw)
	return clampi(raw, 0, int(entry.cap))

static func total_levels(profile: Dictionary) -> int:
	var total := 0
	for entry: Dictionary in UPGRADES:
		total += level_of(profile, String(entry.id))
	return total

static func drawn_levels(profile: Dictionary) -> int:
	return maxi(0, total_levels(profile) - 1)

static func unlocked_count(profile: Dictionary) -> int:
	var n := 0
	for entry: Dictionary in UPGRADES:
		if level_of(profile, String(entry.id)) >= 1: n += 1
	return maxi(1, n)

static func max_total_levels() -> int:
	var total := 0
	for entry: Dictionary in UPGRADES:
		total += int(entry.cap)
	return total

## Returns tile state: "owned" (Red, lv >= 1), "frontier" (Orange, lv == 0 adjacent to Red), or "locked" (White/Dim).
static func tile_state(profile: Dictionary, id: String) -> String:
	var entry := by_id(id)
	if entry.is_empty(): return "locked"
	if level_of(profile, id) >= 1: return "owned"
	var r := int(entry.row)
	var c := int(entry.col)
	for off: Array in [[-1, 0], [1, 0], [0, -1], [0, 1]]:
		var nb := by_pos(r + int(off[0]), c + int(off[1]))
		if not nb.is_empty() and level_of(profile, String(nb.id)) >= 1:
			return "frontier"
	return "locked"

static func is_reachable(profile: Dictionary, id: String) -> bool:
	return tile_state(profile, id) != "locked"

static func eligible_ids(profile: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for entry: Dictionary in UPGRADES:
		var id := String(entry.id)
		if level_of(profile, id) >= int(entry.cap): continue
		if is_reachable(profile, id): out.append(id)
	return out

static func random_coin_cost(profile: Dictionary) -> int:
	return RANDOM_COIN_BASE + maxi(0, unlocked_count(profile) - 1) * RANDOM_COIN_UNLOCK_STEP + drawn_levels(profile) * RANDOM_COIN_DRAW_STEP

static func targeted_gem_cost(profile: Dictionary, id: String) -> int:
	var lv := level_of(profile, id)
	var base := TARGETED_GEM_BASE
	if id == SPECIAL_SHIP_TILE_ID: base = 60
	return base + lv * TARGETED_GEM_STEP

static func _draw_weight(profile: Dictionary, id: String) -> float:
	var entry := by_id(id)
	if entry.is_empty() or level_of(profile, id) >= int(entry.cap): return 0.0
	var st := tile_state(profile, id)
	if st == "frontier": return FRONTIER_WEIGHT
	if st == "owned": return 1.0
	return 0.0

## Legal probability disclosure: returns all 25 tiles with exact draw probability (frontier 2x weight, 0.0 for locked or maxed).
static func probabilities(profile: Dictionary) -> Array[Dictionary]:
	var total_w := 0.0
	var weights := {}
	for entry: Dictionary in UPGRADES:
		var id := String(entry.id)
		var w := _draw_weight(profile, id)
		weights[id] = w
		total_w += w
	var out: Array[Dictionary] = []
	for entry: Dictionary in UPGRADES:
		var id := String(entry.id)
		var lv := level_of(profile, id)
		var cap := int(entry.cap)
		var st := tile_state(profile, id)
		var w := float(weights.get(id, 0.0))
		out.append({
			"id": id,
			"slot": int(entry.slot),
			"name": String(entry.name),
			"level": lv,
			"cap": cap,
			"state": st,
			"prob": (w / total_w) if total_w > 0.0 else 0.0,
		})
	return out

## Increment gained when reaching level `k` (1-based). Grows +8% per level so higher levels feel stronger.
static func level_delta(entry: Dictionary, k: int) -> float:
	if k <= 0: return 0.0
	if String(entry.id) == SPECIAL_SHIP_TILE_ID: return 1.0
	return float(entry.step) * (1.0 + LEVEL_GROWTH * float(k - 1))

static func total_value(entry: Dictionary, level: int) -> float:
	if level <= 0: return 0.0
	if String(entry.id) == SPECIAL_SHIP_TILE_ID: return float(level)
	var sum := 0.0
	for k in range(1, level + 1):
		sum += level_delta(entry, k)
	return sum

static func format_value(entry: Dictionary, level: int) -> String:
	if String(entry.id) == SPECIAL_SHIP_TILE_ID:
		if level <= 0: return "미해금"
		if level == 1: return "해금 (Lv.0)"
		return "기체 Lv.%d" % (level - 1)
	var value := total_value(entry, level) * float(entry.scale)
	return String(entry.fmt) % value

static func format_next_delta(entry: Dictionary, current_level: int) -> String:
	var cap := int(entry.cap)
	if current_level >= cap: return "MAX"
	if String(entry.id) == SPECIAL_SHIP_TILE_ID:
		return "슈퍼노바 기체 해금!" if current_level == 0 else "슈퍼노바 Lv.%d 달성" % current_level
	var delta := level_delta(entry, current_level + 1) * float(entry.scale)
	return String(entry.fmt) % delta

static func _apply_special_tile_reward(profile: Dictionary, id: String, next_lv: int, pc_mode: bool = true) -> Dictionary:
	if id != SPECIAL_SHIP_TILE_ID: return {}
	if next_lv == 1:
		Economy.grant_ship(profile, SPECIAL_SHIP_ID)
		return {"unlocked_ship": SPECIAL_SHIP_ID, "ship_level": 0}
	var target_ship_lv := mini(MetaProgression.SHIP_MAX_LEVEL, next_lv - 1)
	var lv_res := MetaProgression.grant_grid_ship_level(profile, SPECIAL_SHIP_ID, target_ship_lv, pc_mode)
	return {"unlocked_ship": "", "ship_level": int(lv_res.level_after), "level_reward": lv_res}

static func draw_random(profile: Dictionary, use_ticket: bool = false, rng: RandomNumberGenerator = null, pc_mode: bool = true) -> Dictionary:
	ensure(profile)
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
	var total_w := 0.0
	var weights: Array[float] = []
	for id: String in elig:
		var w := _draw_weight(profile, id)
		weights.append(w)
		total_w += w
	var roll := (rng.randf() if rng != null else randf()) * total_w
	var picked := elig[elig.size() - 1]
	for i in elig.size():
		roll -= weights[i]
		if roll <= 0.0:
			picked = elig[i]
			break
	var levels: Dictionary = profile.get("base_upgrades", {})
	var next_lv := level_of(profile, picked) + 1
	levels[picked] = next_lv
	profile["base_upgrades"] = levels
	var entry := by_id(picked)
	var special := _apply_special_tile_reward(profile, picked, next_lv, pc_mode)
	return {
		"ok": true, "reason": "", "id": picked, "name": String(entry.name),
		"level": next_lv, "cap": int(entry.cap), "cost": cost, "used_ticket": use_ticket,
		"special": special,
	}

static func buy_targeted(profile: Dictionary, id: String, discount_pct: int = 0, pc_mode: bool = true) -> Dictionary:
	ensure(profile)
	var entry := by_id(id)
	if entry.is_empty():
		return {"ok": false, "reason": "알 수 없는 업그레이드입니다.", "cost": 0}
	if not is_reachable(profile, id):
		return {"ok": false, "reason": "인접한 칸을 먼저 해금해야 구매할 수 있습니다.", "cost": 0}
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
	var next_lv := lv + 1
	levels[id] = next_lv
	profile["base_upgrades"] = levels
	var special := _apply_special_tile_reward(profile, id, next_lv, pc_mode)
	return {"ok": true, "reason": "", "id": id, "name": String(entry.name), "level": next_lv, "cap": cap, "cost": cost, "special": special}

static func stat_mods(profile: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for entry: Dictionary in UPGRADES:
		var stat_key := String(entry.get("stat", ""))
		if stat_key == "": continue
		var id := String(entry.id)
		var lv := level_of(profile, id)
		if lv <= 0: continue
		# Note: starter Lv.1 center tile (`atk`) grants its bonus once player owns any upgrades;
		# keep exact value = total_value(entry, lv) so center Lv.1 genuinely gives +1.8% atk.
		out[stat_key] = float(out.get(stat_key, 0.0)) + total_value(entry, lv)
	return out
