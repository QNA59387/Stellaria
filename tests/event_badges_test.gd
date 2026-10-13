extends SceneTree
## P6-08 checkpoint A (user decisions 2026-10-13): five event badges with bronze, silver and
## gold, the boss badge by stage, gold with its acquisition order, and the five-tab leaderboard.
## Pure functions only; no file access.
const Badges = preload("res://scripts/meta/badges.gd")
const Report = preload("res://scripts/meta/report.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func row(name: String, date: String, score: int, time: float, kills: int, combo: int, mid: Variant, final: Variant) -> Dictionary:
	return {"id": "id-" + name, "name": name, "date": date, "score": score, "time": time, "kills": kills, "max_combo": combo, "mid_boss_time": mid, "final_boss_time": final}

func names(rows: Array) -> Array:
	return rows.map(func(r: Dictionary) -> String: return r.name)

func verify() -> void:
	var ids: Array = Badges.EVENT_BADGES.map(func(b: Dictionary) -> String: return b.id)
	check(ids == ["score","survival","kills","combo","boss"] and Badges.EVENT_TIER_NAMES == ["미획득","동","은","금"] and Badges.GOLD == 3,"five badges, three grades")
	check(Badges.EVENT_BADGES.all(func(b: Dictionary) -> bool: return b.thresholds.size() == 3 and not b.lower_is_better),"every badge has three rising thresholds")
	check(Report.EVENT_RANK_TABS == Badges.EVENT_BADGES.map(func(b: Dictionary) -> String: return b.name),"the leaderboard tabs are the five badges")
	# Boundaries of the four number badges: just below, on and just above each threshold.
	for badge: Dictionary in Badges.EVENT_BADGES.slice(0,4):
		for index in 3:
			var need := float(badge.thresholds[index])
			check(Badges.tier_for(badge,need-0.01) == index and Badges.tier_for(badge,need) == index+1 and Badges.tier_for(badge,need+1) == index+1,"%s threshold %d" % [badge.id,index])
	# Boss badge: mid boss bronze, final boss silver, final boss within the limit gold.
	check(Badges.boss_stage(null,null) == 0 and Badges.boss_stage(41.5,null) == 1 and Badges.boss_stage(41.5,300.0) == 2,"boss stages without the time bonus")
	check(Badges.boss_stage(41.5,Badges.BOSS_GOLD_SECONDS) == 3 and Badges.boss_stage(41.5,Badges.BOSS_GOLD_SECONDS+0.01) == 2 and Badges.boss_stage(null,60.0) == 3 and Badges.boss_stage(null,0.0) == 3,"the final boss inside the limit is gold; the limit itself counts")
	var boss: Dictionary = Badges.EVENT_BADGES[4]
	check(Badges.evaluate(Badges.EVENT_BADGES,Badges.event_row_metrics(row("a","d",0,0,0,0,null,null))).boss == 0 and Badges.event_row_badges(row("a","d",0,0,0,0,50.0,null)).boss == 1 and Badges.event_row_badges(row("a","d",0,0,0,0,50.0,200.0)).boss == 2 and Badges.event_row_badges(row("a","d",0,0,0,0,50.0,90.0)).boss == 3,"saved rows get their boss grade from the two boss times")
	check(Badges.event_value(boss,Badges.event_row_metrics(row("a","d",0,0,0,0,null,null))) == "미격파" and Badges.event_value(boss,Badges.event_row_metrics(row("a","d",0,0,0,0,50.0,null))) == "중간 보스 격파" and Badges.event_value(boss,Badges.event_row_metrics(row("a","d",0,0,0,0,50.0,200.25))) == "최종 보스 격파 (200.2초)" and Badges.event_value(boss,Badges.event_row_metrics(row("a","d",0,0,0,0,50.0,90.0))) == "최종 보스 신속 격파 (90.0초)","boss value text")
	check(Badges.event_condition(boss,0) == "중간 보스 격파" and Badges.event_condition(boss,1) == "최종 보스 격파" and Badges.event_condition(boss,2) == "최종 보스를 120초 안에 격파","boss conditions")
	check(Badges.event_next(Badges.EVENT_BADGES[0],0) == "10,000 이상" and Badges.event_next(Badges.EVENT_BADGES[1],1) == "450초 이상" and Badges.event_next(boss,2) == "최종 보스를 120초 안에 격파" and Badges.event_next(boss,3) == "최고 등급 달성","next condition per grade")
	# A stored grade is never trusted: the numbers decide.
	var forged := row("x","d",5,5,5,5,null,null); forged["badges"] = {"score":3,"boss":3}
	check(Badges.event_row_badges(forged) == {"score":0,"survival":0,"kills":0,"combo":0,"boss":0},"grades come from the record's numbers, not from a stored field")
	check(Badges.event_row_badges({}) == {"score":0,"survival":0,"kills":0,"combo":0,"boss":0} and Badges.event_value(boss,Badges.event_row_metrics({})) == "미격파","an empty record has no badge and no error")

	# Gold order: place among distinct names with gold in that badge, by date then id.
	var rows := [
		row("11111 가","2026-10-13T10:00:00",150000,100,10,10,null,null),
		row("22222 나","2026-10-13T09:00:00",200000,700,10,10,40.0,100.0),
		row("11111 가","2026-10-13T11:00:00",300000,100,950,10,null,null),
		row("33333 다","2026-10-13T12:00:00",139999,100,10,10,40.0,121.0),
	]
	var all_gold := {"score":3,"survival":3,"kills":3,"combo":3,"boss":3}
	check(Badges.gold_orders(all_gold,rows,"99999 새") == {"score":3,"survival":2,"kills":2,"combo":1,"boss":2},"a new holder takes the next number in each badge")
	check(Badges.gold_orders(all_gold,rows,"22222 나").score == 1 and Badges.gold_orders(all_gold,rows,"11111 가").score == 2 and Badges.gold_orders(all_gold,rows,"11111 가").kills == 1,"an earlier holder keeps the place of the first gold record; one name counts once")
	check(Badges.gold_orders({"score":2,"boss":3,"kills":0},rows,"33333 다") == {"boss":2},"only gold gets a number")
	check(Badges.gold_orders(all_gold,[],"99999 새") == {"score":1,"survival":1,"kills":1,"combo":1,"boss":1} and Badges.gold_orders({},rows,"99999 새").is_empty(),"first holder is #1; no gold, no numbers")
	var same_time := [row("b","2026-10-13T10:00:00",150000,0,0,0,null,null),row("a","2026-10-13T10:00:00",150000,0,0,0,null,null)]
	check(Badges.gold_orders({"score":3},same_time,"b").score == 2,"equal dates fall back to the record id")

	# Leaderboard order per tab.
	var board := [
		row("A","d1",500,300.0,40,7,null,null),
		row("B","d2",900,100.0,10,9,50.0,null),
		row("C","d3",900,90.0,80,9,50.0,200.0),
		row("D","d4",100,400.0,80,2,50.0,110.0),
		row("E","d5",100,400.0,5,2,null,150.0),
	]
	check(names(Report.event_ranking_rows(board,0)) == ["C","B","A","D","E"],"score tab: higher score, then the shorter run, then the earlier record")
	check(names(Report.event_ranking_rows(board,1)) == ["D","E","A","B","C"],"survival tab: longer run, then score, then date")
	check(names(Report.event_ranking_rows(board,2)) == ["C","D","A","B","E"],"meteor tab: more kills, then score")
	check(names(Report.event_ranking_rows(board,3)) == ["B","C","A","D","E"],"combo tab: higher combo, then score, then date")
	check(names(Report.event_ranking_rows(board,4)) == ["D","E","C","B","A"],"boss tab: stage, then the faster final boss (E 150 s before C 200 s), then score")
	check(Report.event_ranking_rows([],2).is_empty() and names(Report.event_ranking_rows([{"name":"only"}],4)) == ["only"],"empty and bare records sort without error")
	var ties: Array = []
	for i in 30: ties.append(row("t%02d" % i,"same",100,10.0,3,3,null,null))
	var stable := true
	for tab in 5: stable = stable and names(Report.event_ranking_rows(ties,tab)) == names(ties)
	check(stable,"fully tied records keep their stored order on every tab")
	check(names(board) == ["A","B","C","D","E"],"sorting does not change the given list")
	print("EVENT_BADGES checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
