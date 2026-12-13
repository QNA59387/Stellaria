extends SceneTree
## 협동 rules (P12-02 layer, scripts/mp/coop_rules.gd): difficulty per pilot, the level-up draft that waits for everyone, the perk
## pause, the special vote with random ties, personal scores and the contribution report; and RunState's coop_pilots hook
## (1 pilot = the single-player game unchanged).
const Coop = preload("res://scripts/mp/coop_rules.gd")
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(what)

func _initialize() -> void: call_deferred("go")

func go() -> void:
	# --- difficulty per pilot ---
	check(is_equal_approx(Coop.hp_scale(1), 1.0) and is_equal_approx(Coop.spawn_gap_scale(1), 1.0), "one pilot: the single-player game")
	check(is_equal_approx(Coop.hp_scale(2), 1.6) and is_equal_approx(Coop.hp_scale(4), 2.8), "enemy health +60% per extra pilot")
	check(is_equal_approx(1.0 / Coop.spawn_gap_scale(2), 1.25) and is_equal_approx(1.0 / Coop.spawn_gap_scale(4), 1.75), "spawns +25% per extra pilot")
	check(is_equal_approx(Coop.hp_scale(9), Coop.hp_scale(4)) and is_equal_approx(Coop.hp_scale(0), 1.0), "pilots are 1 to 4")

	# --- level-up draft ---
	var draft := Coop.new_draft([[{"id": "a"}, {"id": "b"}, {"id": "c"}], [{"id": "d"}, {"id": "e"}, {"id": "f"}], [{"id": "g"}, {"id": "h"}, {"id": "i"}]])
	check(not Coop.draft_done(draft) and Coop.waiting(draft) == [0, 1, 2], "each pilot has their own cards and the draft waits for all")
	check(Coop.pick(draft, 1, 2) and Coop.waiting(draft) == [0, 2], "a pick marks that pilot done")
	check(not Coop.pick(draft, 1, 0), "a pilot picks once")
	check(not Coop.pick(draft, 0, 3) and not Coop.pick(draft, 5, 0), "out-of-range picks are refused")
	Coop.pick(draft, 0, 0)
	check(not Coop.draft_done(draft), "still waiting for the last pilot")
	Coop.pick(draft, 2, 1)
	check(Coop.draft_done(draft) and draft.picks == [0, 2, 1], "everyone chose: the game goes on")

	# --- perk window ---
	check(not Coop.perk_pause([true, false]) and Coop.perk_pause([true, true]) and not Coop.perk_pause([]), "the perk window pauses only when everyone has it open")

	# --- special vote ---
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	check(Coop.vote(3, [1, 1, 2], rng) == 1, "most votes wins")
	var seen := {}
	for i in 200: seen[Coop.vote(3, [0, 2], rng)] = true
	check(seen.size() == 2 and seen.has(0) and seen.has(2), "a tie is settled at random among the tied only")
	seen.clear()
	for i in 200: seen[Coop.vote(3, [-1, -1], rng)] = true
	check(seen.size() == 3, "no votes: any of the three")
	check(Coop.vote(0, [0], rng) == -1, "nothing offered, nothing chosen")
	check(Coop.SPECIAL_PICKS == 3, "a special draw keeps its three picks")

	# --- scores and contribution ---
	check(Coop.kill_score(100, 1.5) == 150 and Coop.kill_score(100, 0.0) == 100, "a score multiplier counts only for its owner's kills")
	var tally := Coop.new_tally(3)
	Coop.add(tally, 0, "damage", 300.0); Coop.add(tally, 1, "damage", 600.0); Coop.add(tally, 2, "damage", 100.0)
	Coop.add(tally, 1, "kills", 4); Coop.add(tally, 0, "revives", 1); Coop.add(tally, 7, "damage", 50.0)
	var rows := Coop.report(tally)
	check(int(rows[0].pilot) == 1 and is_equal_approx(float(rows[0].share), 0.6) and int(rows[0].kills) == 4, "the report ranks by damage with each share")
	check(int(rows[2].pilot) == 2 and is_equal_approx(float(rows[2].share), 0.1), "down to the least")
	check(int(rows[1].revives) == 1, "revives are counted")
	var empty := Coop.report(Coop.new_tally(2))
	check(is_equal_approx(float(empty[0].share), 0.5), "no damage at all: equal shares")

	# --- RunState hook ---
	var catalog: Dictionary = root.get_node("App").source_catalog
	var solo := State.new()
	solo.setup(catalog, 77)
	var duo := State.new()
	duo.setup(catalog, 77)
	duo.coop_pilots = 2
	var a: Dictionary = solo.spawn_enemy(Vector2(300, 300), 0)
	var b: Dictionary = duo.spawn_enemy(Vector2(300, 300), 0)
	check(is_equal_approx(float(b.max_hp), float(a.max_hp) * 1.6) and is_equal_approx(float(b.hp), float(b.max_hp)), "co-op enemies have the extra health (%.1f vs %.1f)" % [b.max_hp, a.max_hp])
	check(float(a.score_health) > 0.0 and is_equal_approx(float(b.score_health), float(a.score_health)), "their kill score keeps the one-pilot value")
	var boss_solo: Dictionary = solo.spawn_enemy(Vector2(640, 200), 13)
	var boss_duo: Dictionary = duo.spawn_enemy(Vector2(640, 200), 13)
	check(is_equal_approx(float(boss_duo.max_hp), float(boss_solo.max_hp) * 1.6), "bosses too")
	solo.coop_pilots = 1
	check(is_equal_approx(Coop.spawn_gap_scale(solo.coop_pilots), 1.0), "a single-player run keeps coop_pilots 1")
	print("COOP_TEST checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
