extends SceneTree
## P5-03 강화 연출 [CARD-ENH-FX]: the 등급 상승 charge is longer the rarer the card (CardView.LIFT_CHARGE_BY_TIER), a failing gauge
## climbs almost to the top and drops before the red / black flash, and the result's sound waits for the flash on the run screen.
## Timetable checks on the pure functions, then one real lift on the run scene. No pixels (headless): the look stays a human check.
const CardView = preload("res://scripts/ui/card_view.gd")
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("run")
func frames(n: int) -> void:
	for i in n: await process_frame

func timetable() -> void:
	# Charge by rarity: 일반 keeps the old 0.8 s, every step up is longer, 신화 (the last that can be lifted) the longest.
	check(is_equal_approx(CardView.lift_charge(0), 0.8), "a 일반 card charges 0.8 s as before")
	for tier in range(1, 6):
		check(CardView.lift_charge(tier) > CardView.lift_charge(tier - 1), "rarity %d charges longer than %d" % [tier, tier - 1])
	check(CardView.lift_charge(5) >= 1.5 and CardView.lift_charge(5) <= 2.0, "a 신화 lift charges 1.5-2 s")
	check(is_equal_approx(CardView.lift_charge(9), CardView.lift_charge(5)) and is_equal_approx(CardView.lift_charge(-1), 0.8), "out-of-range rarities clamp")
	check(is_equal_approx(CardView.fx_charge({"UPGRADE_CHARGE": 0.8}, {"charge": 1.25}), 1.25), "a lift carries its own charge")
	# Success: a steady fill to the top.
	var last := -1.0
	var steady := true
	for i in 101:
		var g := CardView.lift_gauge(float(i) / 100.0, "success")
		if g < last: steady = false
		last = g
	check(steady and is_equal_approx(CardView.lift_gauge(1.0, "success"), 1.0) and is_equal_approx(CardView.lift_gauge(1.0, "jackpot"), 1.0), "a success fills steadily to the top")
	# Fail and break: up to the peak, never the top, then down.
	for result: String in ["fail", "break"]:
		var peak := 0.0
		var peak_at := 0.0
		var top := false
		for i in 1001:
			var u := float(i) / 1000.0
			var g := CardView.lift_gauge(u, result)
			if g >= 0.999: top = true
			if g > peak: peak = g; peak_at = u
		check(not top, "%s: the gauge never reaches the top" % result)
		check(peak >= 0.9 and peak < 1.0, "%s: it climbs almost to the top (%.2f)" % [result, peak])
		check(peak_at >= 0.7 and peak_at <= 0.85, "%s: the peak comes late in the charge (at %.0f%%)" % [result, peak_at * 100.0])
		check(CardView.lift_gauge(1.0, result) <= 0.25, "%s: it has fallen by the flash (%.2f)" % [result, CardView.lift_gauge(1.0, result)])
		check(CardView.lift_gauge(0.5, result) > CardView.lift_gauge(0.5, "success"), "%s: it climbs faster than a success at first (it looks like it will make it)" % result)
		# It hangs near the peak before it drops: a fifth of the way down the drop it is still above 85%.
		check(CardView.lift_gauge(CardView.LIFT_FAIL_TURN + (1.0 - CardView.LIFT_FAIL_TURN) * 0.3, result) > 0.85, "%s: it hangs at the top before it drops" % result)
	# A bare state still sounds the result at once (other screens and tools).
	var bare := State.new()
	check(not bare.upgrade_sound_deferred, "a bare state sounds the lift itself")

func run() -> void:
	timetable()
	root.get_node("App").ask_start_upgrade = false
	var r: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(r)
	await frames(4)
	var s = r.state
	check(s.upgrade_sound_deferred, "the run screen holds the lift's sound for the flash")
	var heard: Array = []
	s.event.connect(func(kind: String) -> void: if kind.begins_with("card_upgrade_"): heard.append([kind, float(r.card_age)]))
	s.spawning = false; s.invincible = 1e9
	s.stats.special_upgrade = 3.0
	s.xp = s.next_xp
	await frames(200)
	check(r.modal_kind == "cards" and s.cards.size() == 3 and s.level_upgrades_left >= 1, "a level-up draw with lifts")
	for i in r.manual_reveals.size(): r.manual_reveals[i] = 0.0
	await frames(30)
	var tier := int(s.cards[0].tier)
	r._upgrade_level_card(0)
	check(not r.upgrade_fx.is_empty(), "the lift runs")
	var fx: Dictionary = r.upgrade_fx
	var charge := float(fx.charge)
	check(is_equal_approx(charge, CardView.lift_charge(tier)), "the lift's charge follows the card's rarity %d (%.2f s)" % [tier, charge])
	check(heard.is_empty(), "no result sound while the gauge climbs")
	var start := float(fx.start)
	var guard := Time.get_ticks_msec() + 6000
	while r.card_age - start < charge * 0.5 and Time.get_ticks_msec() < guard: await process_frame
	check(heard.is_empty() and r._cards_busy(1), "halfway: still silent, the other cards wait")
	while heard.is_empty() and Time.get_ticks_msec() < guard: await process_frame
	check(heard.size() == 1 and String(heard[0][0]) == "card_upgrade_" + String(fx.result), "the result sound plays once: %s" % str(heard))
	check(not heard.is_empty() and float(heard[0][1]) - start >= charge and float(heard[0][1]) - start < charge + 0.2, "it plays as the charge ends, with the flash")
	while r._cards_busy(1) and Time.get_ticks_msec() < guard: await process_frame
	var took: float = r.card_age - start
	check(took >= charge + r.UPGRADE_FLASH + r.UPGRADE_CLEAR - 0.05 and took < charge + r.UPGRADE_FLASH + r.UPGRADE_CLEAR + 0.2, "the cards are free once charge + flash + clear have passed (%.2f s)" % took)
	await frames(10)
	check(heard.size() == 1, "and it never plays twice")
	print("LIFT_FX checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
