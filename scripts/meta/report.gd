extends RefCounted
## Text data for the result screen and the ranking screen. Port of main.py
## stat_time, result_stat_groups, ranking_rows and the groups of draw_ranking_detail.
## Pure functions that return strings and sorted rows; drawing is left to the UI.
const Badges = preload("res://scripts/meta/badges.gd")
const Ships = preload("res://scripts/core/ships.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")
const Difficulty = preload("res://scripts/core/difficulty.gd")
const RANK_TABS := ["점수", "생존 시간", "레벨", "배지"]
# Leaderboard of the game (user decision 2026-10-13): one tab per event badge.
const EVENT_RANK_TABS := ["최고 점수", "생존 시간", "운석 파괴", "최고 콤보", "보스 격파"]

static func stat_time(seconds: Variant) -> String:
	if seconds == null: return "미달성"
	var minutes := int(floorf(float(seconds) / 60.0))
	var rest := float(seconds) - minutes * 60.0
	return "%d분 %s초" % [minutes, Badges.fixed1(rest).pad_zeros(2)] if minutes != 0 else Badges.fixed1(rest) + "초"

static func whole(value: Variant) -> String:
	# Python f'{int(round(v)):,}'; round() takes an exact half to the even neighbour.
	var number := float(value)
	var rounded := roundf(number)
	if absf(number - floorf(number) - 0.5) < 1e-12: rounded = floorf(number) if int(floorf(number)) % 2 == 0 else floorf(number) + 1
	return Badges.with_commas(int(rounded))

static func time_only(value: Variant) -> String:
	var text := "" if value == null else str(value)
	return text.substr(11, 8) if text.length() >= 19 else "--:--:--"

static func result_stat_groups(s: RefCounted, catalog: Dictionary, run_badges: Dictionary, event_set: bool = false) -> Array:
	# Four groups of (label, value) rows, all read from this run's counters.
	var elapsed: float = maxf(s.elapsed, 0.001)
	var tiers := {}
	for card: Dictionary in catalog.upgrades: tiers[card.id] = int(card.tier)
	var tier_counts := {}
	var stages := 0
	for id: Variant in s.owned:
		stages += int(s.owned[id])
		if tiers.has(id): tier_counts[tiers[id]] = int(tier_counts.get(tiers[id], 0)) + int(s.owned[id])
	var top_text := "-"
	var top_count := 0
	for kind: Variant in s.kills_by_kind:
		if int(s.kills_by_kind[kind]) > top_count:
			top_count = int(s.kills_by_kind[kind])
			top_text = "%s ×%s" % [String(catalog.meteors[int(kind)].name), Badges.with_commas(top_count)]
	var earned := 0
	var diamonds := 0
	for tier: Variant in run_badges.values():
		if int(tier) > 0: earned += 1
		if int(tier) >= (Badges.GOLD if event_set else 4): diamonds += 1
	var growth: Array = [["획득 경험치", whole(s.xp_gained)], ["수집한 오브", whole(s.orbs_collected)], ["선택한 카드", whole(stages)],
		["카드 종류", whole(s.owned.size())], ["고등급 카드", whole(s.high_cards)]]
	for tier: int in [4, 5, 6]: growth.append([String(catalog.rarities[tier]) + " 카드", whole(tier_counts.get(tier, 0))])
	return [
		["전투 기록", [["결과", "임무 완료" if s.won else "신호 소실"], ["최종 점수", whole(s.score)], ["생존 시간", stat_time(s.elapsed)],
			["기체", String(Ships.by_id(s.ship_id if String(s.ship_id) != "" else "orion").name)], ["특성", perk_text(s)], ["도달 레벨", str(int(s.level))], ["처치한 운석", whole(s.kills)], ["총 피해량", whole(s.total_damage)],
			["초당 피해", whole(s.total_damage / elapsed)], ["발사한 탄환", whole(s.shots_fired)], ["최고 콤보", whole(s.max_combo)]]],
		["생존 기록", [["받은 피해", whole(s.damage_taken)], ["쉴드가 막은 피해", whole(s.shield_absorbed)], ["피격 횟수", whole(s.hits_taken)],
			["무적 방어", whole(s.phase_blocks)], ["콤보 끊김", whole(s.combo_breaks)], ["회복량", whole(s.healed)],
			["최대 체력", whole(s.max_hp)], ["쉴드 능력치", whole(s.stat("shield"))]]],
		["성장 기록", growth],
		["보스 · 기타", [["중간 보스 처치", stat_time(s.mid_boss_time)], ["최종 보스 처치", stat_time(s.final_boss_time)],
			["차원 추격자 처치", whole(s.rush_kills)], ["균열 사건", whole(s.rift_log.size()) if s.get("rift_log") != null else "0"],
			["균열 보상 (대기)", rift_rewards(s)], ["보물 상자 획득", whole(s.chests_opened)], ["파워 획득", whole(s.powers_collected)],
			["가장 많이 처치", top_text], ["획득 배지", "%d / %d" % [earned, Badges.EVENT_BADGES.size() if event_set else catalog.badges.size()]], ["금 배지" if event_set else "다이아 이상", str(diamonds)]]],
	]

## The rift rewards waiting for the coin and chest systems (P6-04 -> P8-04 / P8-10): "코인 150 · 엘리트 상자 1", or "없음".
static func rift_rewards(s: RefCounted) -> String:
	if s.get("rift_rewards") == null: return "없음"
	var text: String = s.Rifts.rewards_text(s)
	return text if text != "" else "없음"

static func ranking_rows(rows: Array, tab: int, badges: Array, badge_index: int = 0) -> Array:
	# Tabs: 0 score, 1 survival time, 2 level, 3 one badge (tier, then its metric, then date).
	var sorted := rows.duplicate()
	var key := func(row: Dictionary) -> Array:
		var score := int(row.get("score", 0))
		var time := float(row.get("time", 0))
		var date := String(row.get("date", ""))
		match tab:
			0: return [-score, time, date]
			1: return [-time, -score, date]
			2: return [-int(row.get("level", 0)), -score, time]
		var badge: Dictionary = badges[badge_index]
		var tier := int(Badges.row_badges(badges, row).get(badge.id, 0))
		var value: Variant = Badges.row_metric(row, badge)
		var metric: float = (INF if value == null else float(value)) if bool(badge.lower_is_better) else -(0.0 if value == null else float(value))
		return [-tier, metric, date]
	# Python sorted() is stable; a merge of equal keys must keep the incoming order.
	var keyed: Array = []
	for i in sorted.size(): keyed.append([key.call(sorted[i]), i, sorted[i]])
	keyed.sort_custom(func(a: Array, b: Array) -> bool:
		if a[0] == b[0]: return int(a[1]) < int(b[1])
		return a[0] < b[0])
	var out: Array = []
	for item: Array in keyed: out.append(item[2])
	return out

## P0-03: the records of one difficulty. A record saved before rankings were split (no difficulty field) was a 보통 run.
static func rows_of_difficulty(rows: Array, difficulty: String) -> Array:
	var wanted := Difficulty.safe_id(difficulty)
	return rows.filter(func(row: Dictionary) -> bool: return row_difficulty(row) == wanted)

## A record's difficulty id; missing or not a known id means 보통 (records from before P0-03).
static func row_difficulty(row: Dictionary) -> String:
	var id: Variant = row.get("difficulty", "normal")
	return Difficulty.safe_id(id) if id is String else Difficulty.DEFAULT

## Leaderboard order of one event tab: the tab's own number first, then score, then the
## earlier record. The boss tab ranks by stage, then by the faster final boss.
static func event_ranking_rows(rows: Array, tab: int) -> Array:
	var key := func(row: Dictionary) -> Array:
		var score := int(row.get("score", 0))
		var time := float(row.get("time", 0))
		var date := String(row.get("date", ""))
		match tab:
			0: return [-score, time, date]
			1: return [-time, -score, date]
			2: return [-int(row.get("kills", 0)), -score, date]
			3: return [-int(row.get("max_combo", 0)), -score, date]
		var final_time: Variant = row.get("final_boss_time")
		return [-Badges.boss_stage(row.get("mid_boss_time"), final_time), INF if final_time == null else float(final_time), -score, date]
	var keyed: Array = []
	for i in rows.size(): keyed.append([key.call(rows[i]), i, rows[i]])
	keyed.sort_custom(func(a: Array, b: Array) -> bool:
		if a[0] == b[0]: return int(a[1]) < int(b[1])
		return a[0] < b[0])
	var out: Array = []
	for item: Array in keyed: out.append(item[2])
	return out

## The perks picked this run, or a dash.
static func perk_text(s: RefCounted) -> String:
	var names: Array[String] = []
	for pair: Array in Synergy.pairs_for(String(s.ship_id)).values():
		for perk: Dictionary in pair:
			if s.perks.has(perk.id): names.append(String(perk.name))
	return " / ".join(names) if not names.is_empty() else "-"

static func ranking_detail_groups(row: Dictionary) -> Array:
	if load("res://scripts/meta/shared_run_report.gd").valid_groups(row.get("report_groups")):
		var groups: Array = row.report_groups.duplicate(true)
		# P0-03: release wording (the school event's 참가 기록 / 학번 · 이름 / 참가자) and the run's difficulty.
		groups.push_front(["기록", [["닉네임", String(row.get("name", "플레이어"))],
			["기체", String(Ships.by_id(row.get("ship", "orion")).name)],
			["난이도", String(Difficulty.NAMES[row_difficulty(row)])],
			["시작", String(row.get("started_at", "기록 없음"))], ["종료", String(row.get("ended_at", "기록 없음"))]]])
		return groups
	var n := func(key: String) -> String: return Badges.with_commas(int(row.get(key, 0)))
	return [
		["전투 기록", [["점수", n.call("score")], ["생존 시간", Badges.fixed1(float(row.get("time", 0))) + "초"], ["레벨", str(int(row.get("level", 0)))],
			["처치", n.call("kills")], ["총 피해", n.call("damage")], ["최고 콤보", n.call("max_combo")]]],
		["생존 기록", [["받은 피해", n.call("damage_taken")], ["쉴드 흡수", n.call("shield_absorbed")], ["피격", n.call("hits_taken")],
			["회복", n.call("healed")], ["콤보 끊김", n.call("combo_breaks")], ["무적 방어", n.call("phase_blocks")]]],
		["성장 기록", [["획득 경험치", n.call("xp_gained")], ["수집 오브", n.call("orbs_collected")], ["고등급 카드", n.call("high_cards")],
			["파워 획득", n.call("powers_collected")], ["보물 상자", n.call("chests_opened")], ["차원 추격자", n.call("rush_kills")]]],
		["보스 기록", [["중간 보스", stat_time(row.get("mid_boss_time"))], ["최종 보스", stat_time(row.get("final_boss_time"))],
			["전설 카드", str(int(row.get("legendary", 0)))], ["신화 카드", str(int(row.get("mythic", 0)))], ["신성 카드", str(int(row.get("divine", 0)))],
			["플레이", "%s ~ %s" % [time_only(row.get("started_at")), time_only(row.get("ended_at"))]]]],
	]
