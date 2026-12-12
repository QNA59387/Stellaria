extends SceneTree
## 플레어's own perks (MASTER_PLAN_V2 P3-02; docs/ai/SHIP_PERKS_OLD4_SPEC_20261212.md): 불길 지대, 들불, 용의 숨결, 불사조. Headless.
const State = preload("res://scripts/core/run_state.gd")
const Flare = preload("res://scripts/ships/flare.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 11)
	s.apply_ship("flare")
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
	var pairs: Dictionary = s.Synergy.pairs_for("flare")
	check((pairs[20] as Array).map(func(p: Dictionary) -> String: return String(p.id)) == ["perk_fire_field", "perk_wildfire"], "플레어's tier 2: 불길 지대 / 들불")
	check((pairs[30] as Array).map(func(p: Dictionary) -> String: return String(p.id)) == ["perk_dragon_breath", "perk_phoenix"], "and tier 3: 용의 숨결 / 불사조")
	check(String(pairs[10][0].id) == "perk_dash", "tier 1 stays shared")
	# --- 불길 지대 -------------------------------------------------------------------------------------------------------------
	s = fresh()
	var m: RefCounted = s.ship_module
	s.stats["perk_fire_field"] = 1.0
	var ahead := rock(s, Vector2(640, 410))
	step(s, 0.4)
	check(not m.cells.is_empty(), "the flame lights the ground (%d cells)" % m.cells.size())
	check(m._on_fire_ground(Vector2(ahead.pos), float(ahead.radius) + Flare.FIELD_BODY), "under the meteor it burns")
	check(not m._on_fire_ground(Vector2(640, 700), 5.0), "nothing behind the ship")
	# Aim away: the ground keeps burning a moment, then goes out.
	ahead.hp = ahead.max_hp
	step(s, 0.6, true, Vector2(100, 560))
	check(ahead.hp < ahead.max_hp, "the burning ground hurts what stands on it after the flame has gone")
	step(s, 2.0, false)
	check(m.cells.is_empty(), "and it goes out after 1.5 s")
	# Under the flame the ground always burns, past the cap too: the cells left behind go out first.
	for k in Flare.FIELD_CAP + 50: m.cells[Vector2i(-100 - k, -100)] = 0.5 + 0.001 * float(k)
	s.aim = Vector2.UP
	m._lay_field()
	var under: int = 0
	for key: Vector2i in m.cells:
		if float(m.cells[key]) == Flare.FIELD_LIFE: under += 1
	check(under > 0 and m.cells.size() == Flare.FIELD_CAP and not m.cells.has(Vector2i(-100, -100)), "past the cap the oldest left-behind cells go out, the flame's stay (%d under the flame)" % under)
	m.cells.clear()
	var walker := rock(s, Vector2(400, 300))
	m.cells[Vector2i(int(400.0 / Flare.FIELD_CELL), int(300.0 / Flare.FIELD_CELL))] = 1.0
	m.field_clock = 0.0
	step(s, 1.0 / 60.0, false)
	check(float(walker.get("burn_time", 0.0)) >= 2.4 and walker.has("burn"), "it sets what steps on it alight")
	var ally := rock(s, Vector2(400, 300))
	ally.hacked_left = 50
	m.cells[Vector2i(int(400.0 / Flare.FIELD_CELL), int(300.0 / Flare.FIELD_CELL))] = 1.0
	m.field_clock = 0.0
	var debt_before: float = s.Hack.outstanding_debt(ally)
	step(s, 1.0 / 60.0, false)
	check(s.Hack.outstanding_debt(ally) == debt_before and float(ally.get("burn_time", 0.0)) <= 0.0, "a hacked meteor is spared")
	# --- 들불 ------------------------------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	s.stats["perk_wildfire"] = 1.0
	var first := rock(s, Vector2(300, 250))
	var second := rock(s, Vector2(500, 250))
	var third := rock(s, Vector2(700, 250))
	var far := rock(s, Vector2(1100, 600))
	m.ignite(first, 10.0)
	m.wild_clock = 0.0
	step(s, 1.0 / 60.0, false)
	check(float(second.get("wild_until", -1.0)) > s.elapsed and float(third.get("wild_until", -1.0)) < s.elapsed, "a burning meteor sets the next one alight (one hop a pass)")
	step(s, Flare.WILD_TICK, false)
	check(float(third.get("wild_until", -1.0)) > s.elapsed and int(third.get("wild_gen", 0)) == 2, "and the fire spreads on (generation %d)" % int(third.get("wild_gen", 0)))
	check(float(far.get("wild_until", -1.0)) < s.elapsed, "not past 240")
	second.hp = second.max_hp
	step(s, 1.0, false)
	check(second.hp < second.max_hp, "the spread fire burns")
	check(Flare.WILD_MAX_GEN == 3, "three hops at most")
	# A touch of the flame ends the spread fire (it never stacks with the flame) and makes the enemy a generation-0 source.
	m.on_hit({"flame": true}, third)
	check(float(third.get("wild_until", 0.0)) < s.elapsed and m._generation(third) == 0, "the flame's touch ends the spread fire on it")
	# --- 용의 숨결 ---------------------------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	var plain_reach: float = s.flame_reach()
	s.stats["perk_dragon_breath"] = 1.0
	check(is_equal_approx(s.flame_reach(), plain_reach * Flare.BREATH_REACH), "용의 숨결: twice the reach")
	s.aim = Vector2.UP
	check(s.flame_covers(Vector2(640, 560 - plain_reach * 1.6), 20.0), "a jet reaching past the cone")
	check(not s.flame_covers(Vector2(640, 560) + Vector2.UP.rotated(0.45) * 200.0, 10.0), "but narrow near the ship (25 degrees off is outside)")
	var target := rock(s, Vector2(640, 380), 2000.0) # small: the burn's 1% of maximum health a second would hide the flame
	step(s, 0.5)
	var with_breath: float = target.max_hp - target.hp
	var t := fresh()
	var plain_target := rock(t, Vector2(640, 380), 2000.0)
	step(t, 0.5)
	var without: float = plain_target.max_hp - plain_target.hp
	check(with_breath > without * 1.3, "it burns harder (%.0f vs %.0f)" % [with_breath, without])
	# --- 불사조 -----------------------------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	s.stats["perk_phoenix"] = 1.0
	var a := rock(s, Vector2(300, 200))
	var b := rock(s, Vector2(900, 200))
	s.hostile.append({"pos": Vector2(640, 400), "velocity": Vector2.ZERO, "damage": 1.0, "radius": 5.0, "source": 0, "age": 0.0, "owner": -1})
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0; s.shield_lock = 99.0
	s.hurt(1000.0)
	check(not s.dying and absf(s.hp - 50.0) < 0.5, "불사조: back at half health")
	check(s.hostile.size() == 1 and float(a.get("phoenix_until", -1.0)) < 0.0, "the fire comes on the next tick, not inside hurt()")
	step(s, 1.0 / 60.0, false)
	check(s.hostile.is_empty(), "then every enemy shot is gone")
	check(float(a.get("phoenix_until", -1.0)) > s.elapsed and float(b.get("phoenix_until", -1.0)) > s.elapsed and float(a.get("burn_time", 0.0)) >= Flare.PHOENIX_TIME - 0.05, "and every enemy burns")
	var hp_a: float = a.hp
	step(s, Flare.PHOENIX_TIME, false)
	var burned: float = hp_a - a.hp
	var expected: float = s.attack_damage() * Flare.PHOENIX_BURN * Flare.PHOENIX_TIME * float(s.Synergy.burn_scale(s))
	check(burned >= expected * 0.95, "at 400%% of the attack a second for 5 s (%.0f >= %.0f)" % [burned, expected])
	s.hp = 5.0; s.invincible = 0.0
	s.hurt(1000.0)
	check(s.dying, "every 120 s")
	print("FLARE_PERKS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
