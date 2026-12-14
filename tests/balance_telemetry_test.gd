extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Telemetry = preload("res://scripts/meta/balance_telemetry.gd")
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, label: String) -> void:
	if not ok: failures += 1; push_error(label)
func verify() -> void:
	var s := State.new(); s.setup(root.get_node("App").source_catalog, 28102026); s.apply_ship("orion")
	s.owned["full_guard"] = 1; s.stats["full_guard"] = 20.0
	s.owned["crisis_atk"] = 1; s.stats["crisis_atk"] = 30.0
	var t := Telemetry.new()
	t.sample(s, 1.0)
	s.hp = s.max_hp * 0.2; s.damage_book["crisis_atk"] = 75.0
	t.sample(s, 1.0)
	var report := t.export(); var by_id := {}
	for row: Dictionary in report.cards: by_id[String(row.id)] = row
	check(by_id.has("full_guard") and is_equal_approx(float(by_id.full_guard.condition_pct), 50.0), "full-health uptime is measured")
	check(by_id.has("crisis_atk") and is_equal_approx(float(by_id.crisis_atk.condition_pct), 50.0), "missing-health uptime is measured")
	check(is_equal_approx(float(by_id.crisis_atk.damage), 75.0), "per-card effect damage delta is measured")
	check(not report.combination_seconds.is_empty(), "card co-ownership time is recorded")
	# 2026-10-28: shared source damage, stat cards marked, segments, the hack condition.
	var u := Telemetry.new()
	var s2 := State.new(); s2.setup(root.get_node("App").source_catalog, 3); s2.apply_ship("orion")
	s2.owned["power_0"] = 1
	s2.owned["missile_a"] = 1; s2.owned["missile_b"] = 1
	u.sample(s2, 1.0)
	s2.damage_book["missile_a"] = 0.0
	var rows := {}
	for row: Dictionary in u.export().cards: rows[String(row.id)] = row
	check(rows.has("power_0") and String(rows.power_0.damage_kind) == "stat", "a plain stat card is marked stat, not 0 damage")
	var shared := Telemetry.new()
	var s3 := State.new(); s3.setup(root.get_node("App").source_catalog, 5); s3.apply_ship("orion")
	s3.owned["x1"] = 1; s3.owned["x2"] = 1
	shared.sample(s3, 1.0)
	shared.cards["x1"].effect = "missile"; shared.cards["x2"].effect = "missile"
	s3.damage_book["missile"] = 0.0
	shared.sample(s3, 1.0)
	s3.damage_book["missile"] = 100.0
	shared.sample(s3, 1.0)
	check(is_equal_approx(float(shared.cards.x1.damage), 50.0) and is_equal_approx(float(shared.cards.x2.damage), 50.0), "two cards of one source share its damage")
	check(shared.segments.size() == 1 and is_equal_approx(float(shared.segments[0].seconds), 3.0), "one owned-set segment while nothing changes")
	s3.owned["x3"] = 1; shared.sample(s3, 1.0)
	check(shared.segments.size() == 2 and shared.combinations().has("x1 + x2"), "a new card opens a segment; pair times still come out")
	var hs := State.new(); hs.setup(root.get_node("App").source_catalog, 4); hs.apply_ship("orion")
	var e: Dictionary = hs.spawn_enemy(Vector2(300, 300), 0); e.hacked_left = 3
	check(bool(Telemetry.condition_state(hs, "hack").active), "a hacked enemy counts as the hack condition")
	hs.combo = 50; hs.score = 300000
	var cs := Telemetry.condition_state(hs, "combo_atk")
	var ss := Telemetry.condition_state(hs, "score_rate")
	check(bool(cs.active) and is_equal_approx(float(cs.strength), 0.5), "combo_atk telemetry tracks linear combo strength")
	check(bool(ss.active) and is_equal_approx(float(ss.strength), 1.0), "score_rate telemetry tracks log score strength")
	print("BALANCE_TELEMETRY failures=%d" % failures)
	quit(1 if failures else 0)
