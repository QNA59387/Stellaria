extends SceneTree
## 스플리터's own perks (MASTER_PLAN_V2 P3-03; docs/ai/SHIP_PERKS_OLD4_SPEC_20261212.md): 연쇄 번개탄, 과충전, 레일건, 비상 방전.
## Headless.
const State = preload("res://scripts/core/run_state.gd")
const Splitter = preload("res://scripts/ships/splitter.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh(upgrade: String = "") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 11)
	s.apply_ship("splitter")
	s.start_upgrade = upgrade
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.stats["crit"] = -1.0
	s.player = Vector2(640, 560)
	return s
func step(s: RefCounted, seconds: float, firing: bool = true, mouse: Vector2 = Vector2(640, 300)) -> void:
	for f in int(round(seconds * 60.0)):
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, mouse, firing)
		if s.cards.size() > 0: s.cards.clear()
func rock(s: RefCounted, at: Vector2, hp: float = 1.0e7) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, 0)
	e.max_hp = hp; e.hp = hp; e.speed = 0.0; e.entered = true
	return e

func verify() -> void:
	var s := fresh()
	var pairs: Dictionary = s.Synergy.pairs_for("splitter")
	check((pairs[20] as Array).map(func(p: Dictionary) -> String: return String(p.id)) == ["perk_chain_bolt", "perk_overcharge"], "스플리터's tier 2: 연쇄 번개탄 / 과충전")
	check((pairs[30] as Array).map(func(p: Dictionary) -> String: return String(p.id)) == ["perk_railgun", "perk_discharge"], "and tier 3: 레일건 / 비상 방전")
	# --- 연쇄 번개탄 ---------------------------------------------------------------------------------------------------------
	s = fresh()
	s.stats["perk_chain_bolt"] = 1.0
	var struck := rock(s, Vector2(640, 300))
	var nearby := rock(s, Vector2(780, 300))
	var bullet := {"pos": Vector2(640, 300), "velocity": Vector2.UP * 500.0, "damage": 100.0, "radius": 4.0, "hit": {}, "pierce": 0, "age": 0.0, "crit": false, "drone": false}
	s.Effects.impact(s, bullet, struck)
	check(absf((nearby.max_hp - nearby.hp) - 70.0) < 0.5, "연쇄 번개탄: the first hit leaps to the next enemy for 70%% (%.1f)" % (nearby.max_hp - nearby.hp))
	nearby.hp = nearby.max_hp
	s.Effects.impact(s, bullet, struck)
	check(nearby.hp == nearby.max_hp, "once a bullet")
	var drone_shot := {"pos": Vector2(640, 300), "velocity": Vector2.UP * 500.0, "damage": 100.0, "radius": 4.0, "hit": {}, "pierce": 0, "age": 0.0, "crit": false, "drone": true}
	s.Effects.impact(s, drone_shot, struck)
	check(nearby.hp == nearby.max_hp, "drone shots do not leap")
	# --- 과충전 ---------------------------------------------------------------------------------------------------------------
	var plain := fresh()
	var bursts_plain: Array = []
	for k in 4: bursts_plain.append(plain.ShipKits.extra_shots(plain))
	check(bursts_plain == [0, 0, 0, 3], "without it: 분열 every 4th pull")
	s = fresh()
	s.stats["perk_overcharge"] = 1.0
	var bursts: Array = []
	for k in 3: bursts.append(s.ShipKits.extra_shots(s))
	check(bursts == [0, 0, 3] and s.ship_module.charged, "과충전: every 3rd, and that pull is charged")
	var triple := fresh("su_splitter_triple")
	triple.stats["perk_overcharge"] = 1.0
	var triple_bursts: Array = []
	for k in 3: triple_bursts.append(triple.ShipKits.extra_shots(triple))
	check(triple_bursts[2] == 3, "삼중 분열 too: four a tap on its pull (+%d)" % int(triple_bursts[2]))
	var aimed := rock(s, Vector2(640, 250))
	s.target_id = int(aimed.id)
	s.ship_module.charged = true
	var charged_shot := {"pos": Vector2(600, 540), "velocity": Vector2(0.3, -1).normalized() * 300.0, "damage": 10.0, "radius": 4.0, "aim_id": int(aimed.id)}
	s.ship_module.shaped(charged_shot)
	check(is_equal_approx(float(charged_shot.damage), 13.0) and is_equal_approx(float(charged_shot.radius), 4.0 * Splitter.OVERCHARGE_SIZE), "a charged shot: 130%, 40% larger")
	check(Vector2(charged_shot.velocity).normalized().distance_to(Vector2(600, 540).direction_to(aimed.pos)) < 0.001, "and straight at the aim point")
	# --- 레일건 -----------------------------------------------------------------------------------------------------------------
	s = fresh()
	s.stats["perk_railgun"] = 1.0
	var line: Array = []
	for k in 15: line.append(rock(s, Vector2(640, 500 - 30 * k)))
	step(s, 1.0 / 60.0)
	var rails: Array = s.bullets.filter(func(b: Dictionary) -> bool: return bool(b.get("rail", false)))
	check(rails.size() == 1 and s.bullets.size() == 1, "레일건: one rail a tap, no shots (%d rails, %d bullets)" % [rails.size(), s.bullets.size()])
	var unit: float = s.attack_damage() * float(s.ShipKits.weapon("splitter").damage) * float(s.ShipKits.attack_factor(s))
	check(not rails.is_empty() and absf(float(rails[0].damage) - unit * Splitter.RAIL_SHARE) < 0.5, "140%% of the shot it replaces (%.1f)" % (float(rails[0].damage) if not rails.is_empty() else -1.0))
	step(s, 0.6, false)
	check(line.all(func(e: Dictionary) -> bool: return e.hp < e.max_hp), "it goes through everything")
	check(not s.card_compatible({"id": "pierce", "effect": "pierce"}), "no pierce cards with it")
	# --- 비상 방전 ---------------------------------------------------------------------------------------------------------------
	s = fresh()
	s.stats["perk_discharge"] = 1.0
	var close := rock(s, Vector2(660, 540))
	var near_far := rock(s, Vector2(640, 200))
	var beyond := rock(s, Vector2(100, 60))
	var boss: Dictionary = s.spawn_enemy(Vector2(800, 300), 13)
	boss.max_hp = 1.0e8; boss.hp = 1.0e8
	s.hostile.append({"pos": Vector2(640, 400), "velocity": Vector2.ZERO, "damage": 1.0, "radius": 5.0, "source": 0, "age": 0.0, "owner": -1})
	s.BossMoves.begin(s, boss, s.BossFlow.BossPatterns.next(s.rng, boss, int(boss.phase))) # in its first telegraph
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0; s.shield_lock = 99.0
	s.hurt(1000.0)
	check(not s.dying and absf(s.hp - 50.0) < 0.5, "비상 방전: back at half health")
	step(s, 1.0 / 60.0, false)
	check(s.hostile.is_empty(), "the enemy shots near are gone")
	check(near_far.max_hp - near_far.hp >= s.attack_damage() * Splitter.DISCHARGE_DAMAGE * 0.99 and bool(near_far.get("stun_hold", false)), "enemies within 450 take 600% and are stunned")
	check(beyond.hp == beyond.max_hp, "not beyond 450")
	check(Vector2(close.pos).distance_to(s.player) >= Splitter.CLEAR_GAP + float(close.radius) - 1.0, "one right beside the ship is set apart first")
	check(float(boss.get("seal_until", -1.0)) > s.elapsed and not bool(boss.get("stun_hold", false)), "a boss is sealed, not stunned")
	check(int(boss.get("move", 0)) == 0, "and its telegraphed move is dropped, not fired")
	var held_at := Vector2(near_far.pos)
	near_far.velocity = Vector2(100, 0)
	step(s, 1.0, false)
	check(Vector2(near_far.pos).distance_to(held_at) < 0.5, "a stunned meteor does not move")
	step(s, 1.2, false)
	check(not bool(near_far.get("stun_hold", false)), "and is free after 2 s")
	print("SPLITTER_PERKS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
