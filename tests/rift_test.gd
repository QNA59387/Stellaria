extends SceneTree
## 균열 and 구역 (MASTER_PLAN_V2 P6-02..05, D4 values in docs/ai/RIFTS_ZONES_D4_20261213.md): the table (7 rifts, 암흑 지대 and
## 중력 폭풍 never in it, 감염 급증 not on 쉬움), timing (30 s after the mid boss, one at a time, paused and ended by bosses, never
## twice in a row), each rift's rule, the waiting rewards, the zone cycle and its weights, and a ticked run. Headless.
const State = preload("res://scripts/core/run_state.gd")
const Rifts = preload("res://scripts/combat/rifts.gd")
const Report = preload("res://scripts/meta/report.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")

func fresh(id: String = "normal", seed: int = 7) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, seed)
	s.difficulty_id = id
	s.apply_ship("orion")
	s.spawning = true; s.treasure_next = INF; s.elapsed = 200.0
	s.mid_boss_spawned = true; s.mid_boss_defeated_at = 150.0
	return s

## Steps the rifts only (no ship, spawns or meteors moving), `seconds` long.
func run_rifts(s: RefCounted, seconds: float, dt: float = 0.1) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		s.elapsed += dt
		Rifts.step(s, dt)
		t += dt

func events_of(s: RefCounted) -> Array:
	var seen: Array = []
	s.event.connect(func(kind: String) -> void: seen.append(kind))
	return seen

func ordinary(s: RefCounted, at: Vector2, kind: int = 0) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, kind)
	e.entered = true
	return e

func verify() -> void:
	# --- the table ---
	check(Rifts.ORDER.size() == 7 and Rifts.TABLE.size() == 7, "seven rifts")
	for dropped: String in Rifts.DROPPED:
		check(not Rifts.TABLE.has(dropped) and dropped not in Rifts.ORDER, "%s is not in the table (RIFT-DROPPED)" % dropped)
	check("infected_surge" not in Rifts.table_for(fresh("easy")) and Rifts.table_for(fresh("easy")).size() == 6, "쉬움: no 감염 급증")
	check("infected_surge" in Rifts.table_for(fresh("normal")), "보통: 감염 급증 is in")

	# --- timing ---
	var s := fresh()
	s.mid_boss_defeated_at = -1.0
	run_rifts(s, 300.0, 0.5)
	check(s.rift.is_empty() and s.rift_log.is_empty() and is_inf(float(s.rift_next)), "no rift before the mid boss falls")
	s = fresh()
	var seen := events_of(s)
	s.elapsed = 170.0
	Rifts.step(s, 0.1)
	check(is_equal_approx(float(s.rift_next), 180.0), "the first rift is due 30 s after the mid boss (%.1f)" % float(s.rift_next))
	run_rifts(s, 9.0)
	check(s.rift.is_empty(), "not before then")
	run_rifts(s, 1.5)
	check(not s.rift.is_empty() and "rift_start" in seen, "it starts on time with a banner event")
	var first := String(s.rift.id)
	s.encounter_stage = "final_boss"
	Rifts.step(s, 0.1)
	check(s.rift.is_empty() and String(s.rift_log[0].result) == "boss", "a boss ends the running rift")
	var due := float(s.rift_next)
	check(due - float(s.elapsed) >= Rifts.GAP_MIN - 0.01 and due - float(s.elapsed) <= Rifts.GAP_MAX + 0.01, "the next comes 60-90 s later")
	run_rifts(s, 120.0, 0.5)
	check(s.rift.is_empty() and is_equal_approx(float(s.rift_next) - due, 120.0), "the countdown waits out the boss fight")
	s.encounter_stage = "ordinary"
	s.elapsed = float(s.rift_next)
	Rifts.step(s, 0.1)
	check(not s.rift.is_empty() and String(s.rift.id) != first, "then the next rift, never the same twice in a row")
	var repeats := 0
	for i in 60:
		var previous := String(s.rift.id)
		Rifts.end(s, "done")
		Rifts.start(s, Rifts.pick(s))
		if String(s.rift.id) == previous: repeats += 1
	check(repeats == 0, "60 picks without a repeat")
	var off := fresh()
	off.spawning = false
	Rifts.start(off, "rush")
	Rifts.step(off, 0.1)
	check(off.rift.is_empty(), "no rifts where nothing spawns (tutorial, test zone)")

	# --- 운석 러쉬 ---
	s = fresh()
	var calm_speed := float(fresh("normal", 11).spawn_enemy(Vector2.INF, 0).speed)
	Rifts.start(s, "rush")
	check(is_equal_approx(Rifts.spawn_gap_scale(s), 0.55) and Rifts.extra_cap(s) == 5, "운석 러쉬: gap x0.55, five more on the field")
	var rush_state := fresh("normal", 11)
	Rifts.start(rush_state, "rush")
	check(absf(float(rush_state.spawn_enemy(Vector2.INF, 0).speed) / calm_speed - 1.25) < 0.001, "운석 러쉬: its meteors move x1.25")
	for i in 12: ordinary(s, Vector2(200 + 60 * i, 300))
	check(s.has_spawn_slot(), "12 ordinary meteors still leave a slot during the rush (cap 15)")
	Rifts.end(s, "done")
	check(not s.has_spawn_slot(), "and none after it (cap 10)")

	# --- 시간 가속 ---
	s = fresh()
	Rifts.start(s, "time_accel")
	var rock := ordinary(s, Vector2(400, 400))
	check(is_equal_approx(Rifts.time_scale(s, rock), 1.3) and is_equal_approx(Rifts.time_scale(s, {"kind": 13}), 1.0) and is_equal_approx(Rifts.time_scale(s, {"kind": 26}), 1.0), "시간 가속: meteors x1.3, bosses and 차원 추격자 not")
	var plain := fresh()
	var plain_rock := ordinary(plain, Vector2(400, 400))
	var before: int = plain.score
	plain._record_defeat(plain_rock)
	var plain_gain: int = plain.score - before
	before = s.score
	s._record_defeat(rock)
	check(plain_gain > 0 and s.score - before == plain_gain * 2, "시간 가속: kill score x2 (%d vs %d)" % [s.score - before, plain_gain])
	check(is_equal_approx(Rifts.reward_scale(s), 2.0) and is_equal_approx(Rifts.reward_scale(plain), 1.0), "and experience x2")

	# --- 감염 급증 ---
	s = fresh()
	var natural := 0
	for i in 400:
		if s._roll_infected_spawn(): natural += 1
	Rifts.start(s, "infected_surge")
	var surged := 0
	for i in 400:
		if s._roll_infected_spawn(): surged += 1
	check(natural == 0 and surged > 25 and surged < 80, "감염 급증: infected before the final boss, about 12%% (%d / 400)" % surged)
	for i in 3:
		var sick := ordinary(s, Vector2(300 + 80 * i, 300), 6)
		sick.infected = true
	var capped := 0
	for i in 200:
		if s._roll_infected_spawn(): capped += 1
	check(capped == 0, "감염 급증 keeps the cap of 3 infected")
	var easy := fresh("easy")
	Rifts.start(easy, "infected_surge") # forced: the 쉬움 table never rolls it
	var easy_sick := 0
	for i in 200:
		if easy._roll_infected_spawn(): easy_sick += 1
	check(easy_sick == 0, "쉬움 never gets infected meteors, even forced")

	# --- 유성우 ---
	s = fresh()
	s.player = Vector2(640, 420)
	Rifts.start(s, "shower")
	run_rifts(s, 6.0)
	check(s.rift_rocks.size() >= 3, "유성우: rocks keep falling (%d now)" % s.rift_rocks.size())
	s.rift_rocks.clear()
	s.shield = 0.0; s.invincible = 0.0
	var hp_before: float = s.hp
	var victim := ordinary(s, Vector2(900, 300), 2)
	var boss: Dictionary = s.spawn_enemy(Vector2(905, 305), 13) # the body alone, no boss fight (the rocks are stepped directly)
	var victim_hp := float(victim.hp)
	var boss_hp := float(boss.hp)
	s.rift_rocks.append({"pos": s.hit_center(), "left": 0.05, "total": 1.2, "radius": 70.0, "boom": 0.0})
	s.rift_rocks.append({"pos": Vector2(900, 300), "left": 0.05, "total": 1.2, "radius": 70.0, "boom": 0.0})
	Rifts._step_rocks(s, 0.1)
	check(absf((hp_before - float(s.hp)) - float(s.max_hp) * 0.08) < 0.5, "유성우: the ship loses 8%% of its max health (%.1f)" % (hp_before - float(s.hp)))
	check(absf((victim_hp - float(victim.hp)) - float(victim.max_hp) * 0.15) < 0.5, "a meteor loses 15% of its max health")
	check(is_equal_approx(float(boss.hp), boss_hp), "a boss is not hit")
	check(s.damage_book.has("rift_shower"), "booked as the rift's damage in the damage record")

	# --- 차원 붕괴 ---
	s = fresh()
	Rifts.start(s, "collapse")
	check(Rifts.collapse_amount(s) < 0.01, "차원 붕괴 eases in from the whole field")
	run_rifts(s, 5.0)
	var area: Rect2 = s.player_bounds()
	var safe: Rect2 = Rifts.collapse_rect(s)
	check(absf(safe.size.x / area.size.x - 0.6) < 0.001 and absf(safe.size.y / area.size.y - 0.6) < 0.001 and safe.get_center().distance_to(area.get_center()) < 0.01, "its sides shrink 40% round the centre")
	s.player = safe.get_center()
	s.shield = 0.0; s.invincible = 0.0
	hp_before = s.hp
	run_rifts(s, 2.0)
	check(is_equal_approx(float(s.hp), hp_before), "inside: no damage")
	s.player = Vector2(area.position.x + 30.0, area.get_center().y)
	run_rifts(s, 0.2)
	check(float(s.hp) < hp_before, "outside: the zone hurts")
	run_rifts(s, 20.0)
	check(s.rift.is_empty() and String(s.rift_log.back().result) == "done", "it ends on time")

	# --- 엘리트 침공 ---
	for id: String in ["easy", "normal", "hard", "impossible"]:
		var e_state := fresh(id)
		Rifts.start(e_state, "elite")
		var count := 0
		for e: Dictionary in e_state.enemies:
			if String(e.get("elite", "")) in Rifts.ELITE_AFFIXES: count += 1
		check(count == int(Rifts.ELITE_COUNT[id]) and e_state.rift.elites.size() == count, "%s: %d elites" % [id, count])
	s = fresh("normal", 21)
	var normal_hp := float(fresh("normal", 21).spawn_enemy(Vector2.INF, -1, false).max_hp)
	Rifts.start(s, "elite")
	var elite: Dictionary = s.enemies[0]
	check(absf(float(elite.max_hp) / normal_hp - 4.0) < 0.01, "an elite has x4 health (%.2f)" % (float(elite.max_hp) / normal_hp))
	var guard := ordinary(s, Vector2(640, 300))
	Rifts.make_elite(s, guard, "shield")
	check(guard.ally_shields.size() == 3, "보호막: three plates")
	s.Effects.damage(s, guard, 10.0)
	check(guard.ally_shields.size() == 2, "a hit takes one")
	run_rifts(s, 2.1)
	check(guard.ally_shields.size() == 3, "one is back after 2 s")
	var leech := ordinary(s, Vector2(700, 300))
	Rifts.make_elite(s, leech, "leech")
	leech.hp = float(leech.max_hp) * 0.5
	Rifts.on_ship_hit(s, leech)
	check(is_equal_approx(float(leech.hp), float(leech.max_hp) * 0.65), "흡혈: a body hit on the ship heals 15%")
	# Kill the rift's elites through the real death loop.
	s = fresh("normal", 22)
	s.player = Vector2(640, 600)
	Rifts.start(s, "elite")
	for id: int in s.rift.elites:
		for e: Dictionary in s.enemies:
			if int(e.id) == id: e.hp = 0.0
	s.tick(1.0 / 60.0, Vector2.ZERO, s.player, false)
	s.tick(1.0 / 60.0, Vector2.ZERO, s.player, false)
	check(s.rift.is_empty() and String(s.rift_log.back().result) == "cleared", "all elites down: cleared")
	check(s.rift_rewards.size() == 1 and String(s.rift_rewards[0].kind) == "elite_chest", "an elite chest waits as the reward")

	# --- 현상금 ---
	for id: String in ["normal", "hard"]:
		s = fresh(id, 30)
		s.player = Vector2(640, 650)
		ordinary(s, Vector2(400, 300)); ordinary(s, Vector2(800, 300))
		Rifts.start(s, "bounty")
		var marked: Array = []
		for e: Dictionary in s.enemies:
			if bool(e.get("bounty", false)): marked.append(e)
		check(marked.size() == 1 and int(s.rift.target) == int(marked[0].id), "%s: one meteor is marked" % id)
		marked[0].hp = 0.0
		s.tick(1.0 / 60.0, Vector2.ZERO, s.player, false)
		var expected := 150 if id == "normal" else 225
		check(String(s.rift_log.back().result) == "claimed" and int(s.rift_rewards.back().amount) == expected, "%s: killed in time, %d coins wait" % [id, expected])
	s = fresh("normal", 31)
	Rifts.start(s, "bounty")
	check(int(s.rift.target) == -1, "현상금 with an empty field waits for a meteor")
	var late := ordinary(s, Vector2(500, 300))
	Rifts.step(s, 0.1)
	check(bool(late.get("bounty", false)), "and marks the first one that comes")
	s.enemies.erase(late)
	Rifts.step(s, 0.1)
	check(s.rift.is_empty() and String(s.rift_log.back().result) == "failed" and s.rift_rewards.is_empty(), "lost when it leaves the field")
	check(Report.rift_rewards(s) == "없음", "the report says 없음 without rewards")
	s.rift_rewards.assign([{"kind": "bounty_coins", "amount": 150}, {"kind": "elite_chest"}])
	check(Report.rift_rewards(s) == "코인 150 · 엘리트 상자 1", "and lists them (%s)" % Report.rift_rewards(s))

	# --- 구역 ---
	s = fresh()
	s.elapsed = 0.0
	s.mid_boss_defeated_at = -1.0
	seen = events_of(s)
	check(int(s.zone_index) == 0 and String(Rifts.zone(s).name) == "성운", "the run opens in 성운")
	run_rifts(s, 239.0, 0.5)
	check(int(s.zone_index) == 0, "still 성운 before 4 minutes")
	run_rifts(s, 1.5, 0.5)
	check(int(s.zone_index) == 1 and String(Rifts.zone(s).name) == "블랙홀 지대" and "zone_change" in seen, "블랙홀 지대 after 4 minutes, with a banner event")
	s.encounter_stage = "final_boss"
	run_rifts(s, 300.0, 0.5)
	check(int(s.zone_index) == 1, "zones wait out boss fights")
	s.encounter_stage = "ordinary"
	run_rifts(s, 241.0, 0.5)
	check(int(s.zone_index) == 2 and String(Rifts.zone(s).name) == "차원 경계", "then 차원 경계")
	run_rifts(s, 241.0, 0.5)
	check(int(s.zone_index) == 0, "and back to 성운")
	check(Rifts.zone_tint(s).a <= Rifts.ZONES[2].tint.a + 0.001, "the wash fades between zones")
	var holes := func(zone: int) -> int:
		var z := fresh("normal", 50)
		z.zone_index = zone
		z.elapsed = 200.0
		var count := 0
		for i in 3000:
			if z.EnemyCombat.roll_kind(z) == 15: count += 1
		return count
	var calm: int = holes.call(0)
	var dark: int = holes.call(1)
	check(dark > calm * 2, "블랙홀 지대: far more 블랙홀 (%d vs %d of 3000)" % [dark, calm])
	var early := fresh("normal", 51)
	early.zone_index = 1
	early.elapsed = 30.0
	var too_soon := 0
	for i in 2000:
		if early.EnemyCombat.roll_kind(early) == 15: too_soon += 1
	check(too_soon == 0, "a zone never brings a kind before its time")

	# --- a ticked run: rifts come and go with everything else running ---
	s = fresh("normal", 77)
	s.tutorial_safe = true # the hull stays above zero; nothing else changes
	s.elapsed = 150.0
	s.mid_boss_defeated_at = 150.0
	var dt := 1.0 / 30.0
	var t := 0.0
	var aim := Vector2(640, 360)
	while t < 330.0 and not s.over:
		s.tick(dt, Vector2(sin(t * 0.7), cos(t * 0.5)), aim, true)
		if not s.cards.is_empty(): s.choose_card(0)
		t += dt
	check(not s.over, "the ticked run is still going")
	check(s.rift_log.size() >= 3, "several rifts came in 330 s (%d: %s)" % [s.rift_log.size(), ", ".join(s.rift_log.map(func(r: Dictionary) -> String: return "%s/%s" % [r.id, r.result]))])
	check(int(s.zone_index) >= 1, "and the zone moved on")

	print("RIFT_TEST checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
