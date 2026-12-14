extends RefCounted
## P8-11: Permanent Achievement system replacing school event badges.
## Tracks cumulative & peak stats, awards gems, and unlocks achievement-only ships (reaper, oracle).

const Economy = preload("res://scripts/meta/economy.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")

## 29 permanent achievements for steady F2P gem progression & ship unlocks.
const LIST := [
	{"id": "ach_first_run", "name": "첫 출격", "desc": "첫 전투를 완료합니다.", "stat": "total_runs", "target": 1, "gems": 15, "unlock_ship": ""},
	{"id": "ach_runs_10", "name": "베테랑 조종사", "desc": "전투 출격을 누적 10회 완료합니다.", "stat": "total_runs", "target": 10, "gems": 25, "unlock_ship": ""},
	{"id": "ach_runs_30", "name": "성간 항해사", "desc": "전투 출격을 누적 30회 완료합니다.", "stat": "total_runs", "target": 30, "gems": 40, "unlock_ship": ""},
	{"id": "ach_kills_300", "name": "운석 청소부", "desc": "누적 운석 300기를 파괴합니다.", "stat": "total_kills", "target": 300, "gems": 15, "unlock_ship": ""},
	{"id": "ach_kills_1500", "name": "소행성 분쇄자", "desc": "누적 운석 1,500기를 파괴합니다.", "stat": "total_kills", "target": 1500, "gems": 25, "unlock_ship": ""},
	{"id": "ach_kills_5000", "name": "은하의 포식자", "desc": "누적 운석 5,000기를 파괴합니다.", "stat": "total_kills", "target": 5000, "gems": 40, "unlock_ship": ""},
	{"id": "ach_unlock_reaper", "name": "사신의 계약", "desc": "누적 운석 10,000기를 파괴합니다. (리퍼 해금)", "stat": "total_kills", "target": 10000, "gems": 50, "unlock_ship": "reaper"},
	{"id": "ach_kills_25000", "name": "은하 정복자", "desc": "누적 운석 25,000기를 파괴합니다.", "stat": "total_kills", "target": 25000, "gems": 70, "unlock_ship": ""},
	{"id": "ach_mid_boss", "name": "파쇄자 격파", "desc": "중간 보스를 1회 처치합니다.", "stat": "mid_boss_kills", "target": 1, "gems": 20, "unlock_ship": ""},
	{"id": "ach_mid_boss_10", "name": "보스 사냥꾼", "desc": "중간 보스를 누적 10회 처치합니다.", "stat": "mid_boss_kills", "target": 10, "gems": 40, "unlock_ship": ""},
	{"id": "ach_final_boss_5", "name": "종말의 돌파자", "desc": "최종 보스를 누적 5회 처치합니다.", "stat": "final_boss_kills", "target": 5, "gems": 50, "unlock_ship": ""},
	{"id": "ach_unlock_valkyrie", "name": "전장의 발키리", "desc": "보통 이상 난이도 중간 보스를 처치합니다. (발키리 해금)", "stat": "normal_mid_kills", "target": 1, "gems": 30, "unlock_ship": "valkyrie"},
	{"id": "ach_unlock_oracle", "name": "운명의 예지자", "desc": "보통 이상 난이도 최종 보스를 처치합니다. (오라클 해금)", "stat": "normal_final_kills", "target": 1, "gems": 40, "unlock_ship": "oracle"},
	{"id": "ach_hard_clear", "name": "어려움 정복", "desc": "어려움 난이도 최종 보스를 처치합니다.", "stat": "hard_clears", "target": 1, "gems": 45, "unlock_ship": ""},
	{"id": "ach_nightmare_clear", "name": "악몽의 정복자", "desc": "악몽 난이도 최종 보스를 처치합니다.", "stat": "nightmare_clears", "target": 1, "gems": 60, "unlock_ship": ""},
	{"id": "ach_unlock_eclipse", "name": "일식의 지배자", "desc": "불가능 난이도 최종 보스를 처치합니다. (이클립스 해금)", "stat": "impossible_clears", "target": 1, "gems": 80, "unlock_ship": "eclipse"},
	{"id": "ach_combo_100", "name": "연쇄 타격", "desc": "최고 콤보 100을 달성합니다.", "stat": "best_combo", "target": 100, "gems": 15, "unlock_ship": ""},
	{"id": "ach_combo_500", "name": "끊이지 않는 선율", "desc": "최고 콤보 500을 달성합니다.", "stat": "best_combo", "target": 500, "gems": 30, "unlock_ship": ""},
	{"id": "ach_combo_1000", "name": "천 연쇄의 극치", "desc": "최고 콤보 1,000을 달성합니다.", "stat": "best_combo", "target": 1000, "gems": 55, "unlock_ship": ""},
	{"id": "ach_score_50k", "name": "별빛 기록", "desc": "단일 판 50,000점을 달성합니다.", "stat": "best_score", "target": 50000, "gems": 15, "unlock_ship": ""},
	{"id": "ach_score_300k", "name": "성계의 영웅", "desc": "단일 판 300,000점을 달성합니다.", "stat": "best_score", "target": 300000, "gems": 35, "unlock_ship": ""},
	{"id": "ach_score_1m", "name": "백만의 전설", "desc": "단일 판 1,000,000점을 달성합니다.", "stat": "best_score", "target": 1000000, "gems": 55, "unlock_ship": ""},
	{"id": "ach_survive_10m", "name": "심우주 생존자", "desc": "단일 판 10분(600초) 이상 생존합니다.", "stat": "best_time", "target": 600, "gems": 25, "unlock_ship": ""},
	{"id": "ach_stars_6", "name": "별빛 수집가", "desc": "난이도 마일스톤 별을 누적 6개 획득합니다.", "stat": "total_stars", "target": 6, "gems": 40, "unlock_ship": ""},
	{"id": "ach_stars_12", "name": "별자리 완성자", "desc": "난이도 마일스톤 별을 누적 12개 획득합니다.", "stat": "total_stars", "target": 12, "gems": 75, "unlock_ship": ""},
	{"id": "ach_ships_5", "name": "함대 사령관", "desc": "기체 5종을 보유합니다.", "stat": "ships_owned", "target": 5, "gems": 30, "unlock_ship": ""},
	{"id": "ach_ships_10", "name": "은하 대함대", "desc": "기체 10종을 보유합니다.", "stat": "ships_owned", "target": 10, "gems": 55, "unlock_ship": ""},
	{"id": "ach_ship_lv10", "name": "숙련 파일럿", "desc": "임의의 기체를 Lv.10까지 성장시킵니다.", "stat": "max_ship_level", "target": 10, "gems": 25, "unlock_ship": ""},
	{"id": "ach_ship_lv20", "name": "에이스 파일럿", "desc": "임의의 기체를 Lv.20까지 성장시킵니다.", "stat": "max_ship_level", "target": 20, "gems": 45, "unlock_ship": ""},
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
		elif diff == "nightmare": stats["nightmare_clears"] = int(stats.get("nightmare_clears", 0)) + 1
		elif diff == "impossible": stats["impossible_clears"] = int(stats.get("impossible_clears", 0)) + 1
	return evaluate(profile)

static func evaluate(profile: Dictionary) -> Array[Dictionary]:
	var ach := ensure(profile)
	var stats: Dictionary = ach.stats
	stats["ships_owned"] = Economy.unlocked_list(profile).size()
	stats["total_stars"] = Economy.total_stars(profile)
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
