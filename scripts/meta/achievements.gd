extends RefCounted
## P8-11: Permanent Achievement system replacing school event badges.
## Tracks cumulative & peak stats, awards gems, and unlocks achievement-only ships (reaper, oracle).

const Economy = preload("res://scripts/meta/economy.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")

## 16 permanent achievements. `unlock_ship` is data-driven (checked via Economy.grant_ship, zero ship-id branches).
const LIST := [
	{"id": "ach_first_run", "name": "첫 출격", "desc": "첫 전투를 완료합니다.", "stat": "total_runs", "target": 1, "gems": 25, "unlock_ship": ""},
	{"id": "ach_kills_300", "name": "운석 청소부", "desc": "누적 운석 300기를 파괴합니다.", "stat": "total_kills", "target": 300, "gems": 30, "unlock_ship": ""},
	{"id": "ach_unlock_reaper", "name": "사신의 계약", "desc": "누적 운석 10,000기를 파괴합니다. (리퍼 해금)", "stat": "total_kills", "target": 10000, "gems": 100, "unlock_ship": "reaper"},
	{"id": "ach_kills_5000", "name": "은하의 포식자", "desc": "누적 운석 5,000기를 파괴합니다.", "stat": "total_kills", "target": 5000, "gems": 80, "unlock_ship": ""},
	{"id": "ach_mid_boss", "name": "파쇄자 격파", "desc": "중간 보스를 1회 처치합니다.", "stat": "mid_boss_kills", "target": 1, "gems": 35, "unlock_ship": ""},
	{"id": "ach_unlock_valkyrie", "name": "전장의 발키리", "desc": "보통 이상 난이도 중간 보스를 처치합니다. (발키리 해금)", "stat": "normal_mid_kills", "target": 1, "gems": 60, "unlock_ship": "valkyrie"},
	{"id": "ach_unlock_oracle", "name": "운명의 예지자", "desc": "보통 이상 난이도 최종 보스를 처치합니다. (오라클 해금)", "stat": "normal_final_kills", "target": 1, "gems": 80, "unlock_ship": "oracle"},
	{"id": "ach_hard_clear", "name": "어려움 정복", "desc": "어려움 난이도 최종 보스를 처치합니다.", "stat": "hard_clears", "target": 1, "gems": 80, "unlock_ship": ""},
	{"id": "ach_unlock_eclipse", "name": "일식의 지배자", "desc": "불가능 난이도 최종 보스를 처치합니다. (이클립스 해금)", "stat": "impossible_clears", "target": 1, "gems": 180, "unlock_ship": "eclipse"},
	{"id": "ach_combo_100", "name": "연쇄 타격", "desc": "최고 콤보 100을 달성합니다.", "stat": "best_combo", "target": 100, "gems": 25, "unlock_ship": ""},
	{"id": "ach_combo_500", "name": "끊이지 않는 선율", "desc": "최고 콤보 500을 달성합니다.", "stat": "best_combo", "target": 500, "gems": 60, "unlock_ship": ""},
	{"id": "ach_score_50k", "name": "별빛 기록", "desc": "단일 판 50,000점을 달성합니다.", "stat": "best_score", "target": 50000, "gems": 30, "unlock_ship": ""},
	{"id": "ach_score_300k", "name": "성계의 영웅", "desc": "단일 판 300,000점을 달성합니다.", "stat": "best_score", "target": 300000, "gems": 70, "unlock_ship": ""},
	{"id": "ach_score_1m", "name": "백만의 전설", "desc": "단일 판 1,000,000점을 달성합니다.", "stat": "best_score", "target": 1000000, "gems": 120, "unlock_ship": ""},
	{"id": "ach_survive_10m", "name": "심우주 생존자", "desc": "단일 판 10분(600초) 이상 생존합니다.", "stat": "best_time", "target": 600, "gems": 50, "unlock_ship": ""},
	{"id": "ach_ships_5", "name": "함대 사령관", "desc": "기체 5종을 보유합니다.", "stat": "ships_owned", "target": 5, "gems": 60, "unlock_ship": ""},
	{"id": "ach_ship_lv10", "name": "숙련 파일럿", "desc": "임의의 기체를 Lv.10까지 성장시킵니다.", "stat": "max_ship_level", "target": 10, "gems": 50, "unlock_ship": ""},
]

static func by_id(id: String) -> Dictionary:
	for item: Dictionary in LIST:
		if String(item.id) == id: return item
	return {}

static func ensure(profile: Dictionary) -> Dictionary:
	var data: Variant = profile.get("achievements")
	if data is not Dictionary:
		data = {"stats": {}, "completed": [], "claimed": []}
		profile["achievements"] = data
	var ach: Dictionary = data
	if ach.get("stats") is not Dictionary: ach["stats"] = {}
	if ach.get("completed") is not Array: ach["completed"] = []
	if ach.get("claimed") is not Array: ach["claimed"] = []
	return ach

static func record_run_and_evaluate(profile: Dictionary, state: Variant) -> Array[Dictionary]:
	var ach := ensure(profile)
	var stats: Dictionary = ach.stats
	stats["total_runs"] = int(stats.get("total_runs", 0)) + 1
	stats["total_kills"] = int(stats.get("total_kills", 0)) + maxi(0, int(state.get("kills")))
	stats["best_score"] = maxi(int(stats.get("best_score", 0)), int(state.get("score")))
	stats["best_combo"] = maxi(int(stats.get("best_combo", 0)), int(state.get("max_combo")))
	stats["best_time"] = maxi(int(stats.get("best_time", 0)), int(floorf(float(state.get("elapsed")))))
	var diff := String(state.get("difficulty_id"))
	var normal_plus := diff in ["normal", "hard", "nightmare", "impossible"]
	if state.get("mid_boss_time") != null:
		stats["mid_boss_kills"] = int(stats.get("mid_boss_kills", 0)) + 1
		if normal_plus: stats["normal_mid_kills"] = int(stats.get("normal_mid_kills", 0)) + 1
	if state.get("final_boss_time") != null:
		stats["final_boss_kills"] = int(stats.get("final_boss_kills", 0)) + 1
		if normal_plus: stats["normal_final_kills"] = int(stats.get("normal_final_kills", 0)) + 1
		if diff == "hard": stats["hard_clears"] = int(stats.get("hard_clears", 0)) + 1
		elif diff == "impossible": stats["impossible_clears"] = int(stats.get("impossible_clears", 0)) + 1
	return evaluate(profile)

static func evaluate(profile: Dictionary) -> Array[Dictionary]:
	var ach := ensure(profile)
	var stats: Dictionary = ach.stats
	stats["ships_owned"] = Economy.unlocked_list(profile).size()
	var max_lv := 0
	for id: String in Economy.unlocked_list(profile):
		max_lv = maxi(max_lv, MetaProgression.ship_level(profile, id))
	stats["max_ship_level"] = max_lv
	var completed: Array = ach.completed
	var newly_completed: Array[Dictionary] = []
	for item: Dictionary in LIST:
		var id := String(item.id)
		if id in completed: continue
		var cur := int(stats.get(String(item.stat), 0))
		if cur >= int(item.target):
			completed.append(id)
			var unlock_ship := String(item.get("unlock_ship", ""))
			if unlock_ship != "":
				Economy.grant_ship(profile, unlock_ship)
			newly_completed.append(item)
	return newly_completed

static func claim(profile: Dictionary, ach_id: String, pc_mode: bool = true) -> Dictionary:
	var item := by_id(ach_id)
	if item.is_empty(): return {"ok": false, "reason": "존재하지 않는 업적입니다.", "gems": 0}
	var ach := ensure(profile)
	var completed: Array = ach.completed
	var claimed: Array = ach.claimed
	if ach_id not in completed: return {"ok": false, "reason": "아직 달성하지 못한 업적입니다.", "gems": 0}
	if ach_id in claimed: return {"ok": false, "reason": "이미 보상을 수령했습니다.", "gems": 0}
	claimed.append(ach_id)
	var gems := Economy.scale_gems(int(item.gems), pc_mode)
	profile["gems"] = int(profile.get("gems", 0)) + gems
	return {"ok": true, "reason": "", "gems": gems, "id": ach_id}

static func unclaimed_count(profile: Dictionary) -> int:
	var ach := ensure(profile)
	var completed: Array = ach.completed
	var claimed: Array = ach.claimed
	var count := 0
	for id: Variant in completed:
		if id not in claimed: count += 1
	return count

static func rows(profile: Dictionary, pc_mode: bool = true) -> Array[Dictionary]:
	var ach := ensure(profile)
	var stats: Dictionary = ach.stats
	var completed: Array = ach.completed
	var claimed: Array = ach.claimed
	var out: Array[Dictionary] = []
	for item: Dictionary in LIST:
		var id := String(item.id)
		var target := int(item.target)
		var cur := mini(target, int(stats.get(String(item.stat), 0)))
		out.append({
			"id": id,
			"name": String(item.name),
			"desc": String(item.desc),
			"current": cur,
			"target": target,
			"completed": id in completed,
			"claimed": id in claimed,
			"gems": Economy.scale_gems(int(item.gems), pc_mode),
			"unlock_ship": String(item.get("unlock_ship", "")),
		})
	return out
