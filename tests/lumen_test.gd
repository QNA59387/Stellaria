extends SceneTree
## 루멘 (2026-12-12, docs/ai/MOBILE_PLAN.md): the ramping beam, 과열, the three start upgrades, 태양 렌즈 and the four perks. Headless.
const State = preload("res://scripts/core/run_state.gd")
const Lumen = preload("res://scripts/ships/lumen.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh(upgrade: String = "") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 11)
	s.apply_ship("lumen")
	s.start_upgrade = upgrade
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.stats["crit"] = -1.0 # no crits: the numbers below compare exact damage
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
	check(s.ship_module != null and s.ship_module.own_gun(), "루멘 fires its own beam")
	var near := rock(s, Vector2(640, 300))
	step(s, 0.5)
	check(s.bullets.filter(func(b: Dictionary) -> bool: return not bool(b.get("drone", false))).is_empty(), "no bullets")
	var early: float = near.max_hp - near.hp
	check(early > 0.0, "the beam hurts its target (%.1f in 0.5 s)" % early)
	near.hp = near.max_hp
	step(s, 0.5)
	var mid: float = near.max_hp - near.hp
	near.hp = near.max_hp
	step(s, 1.0)
	var late: float = (near.max_hp - near.hp) * 0.5
	check(late > mid * 1.2, "the beam ramps up on one target (%.1f -> %.1f per 0.5 s)" % [mid, late])
	check(is_equal_approx(s.ship_module.ramp_of(s.ship_module.slots[0]), Lumen.RAMP_MAX), "full ramp after %.1f s" % Lumen.RAMP_TIME)
	step(s, Lumen.OVERHEAT)
	check(float(near.get("burn_time", 0.0)) > 0.0, "과열: a second at full ramp sets it burning")
	var far := rock(s, Vector2(640, 560 - Lumen.BEAM_RANGE - 120.0))
	near.hp = 0.0
	step(s, 1.0 / 60.0)
	step(s, 0.3)
	check(far.hp == far.max_hp, "nothing is hit beyond reach (%.0f)" % Lumen.BEAM_RANGE)
	# A new target starts the ramp again.
	s = fresh()
	var a := rock(s, Vector2(560, 300))
	var b := rock(s, Vector2(720, 300))
	step(s, 2.0, true, Vector2(560, 300))
	step(s, 0.05, true, Vector2(720, 300))
	check(s.ship_module.ramp_of(s.ship_module.slots[0]) < Lumen.RAMP_MAX * 0.2, "a new target starts the ramp again")
	# 분광: three beams on three targets.
	s = fresh("su_lumen_prism")
	var three: Array = []
	for k in 3: three.append(rock(s, Vector2(500 + 140 * k, 320)))
	step(s, 0.6)
	check(three.all(func(e: Dictionary) -> bool: return e.hp < e.max_hp), "분광: three targets at once")
	check(s.ship_module.slots.size() == 3 and three.all(func(e: Dictionary) -> bool: return s.ship_module.slots.filter(func(slot: Dictionary) -> bool: return int(slot.target_id) == int(e.id)).size() == 1),
		"분광: one beam each when there are three")
	# 분광 (2026-12-13 user): with fewer enemies the beams double up -- one enemy takes all three.
	s = fresh("su_lumen_prism")
	var alone := rock(s, Vector2(640, 300))
	step(s, 0.6)
	check(s.ship_module.slots.size() == 3 and s.ship_module.slots.all(func(slot: Dictionary) -> bool: return int(slot.target_id) == int(alone.id)),
		"분광: one enemy takes all three beams")
	step(s, 0.2) # all three at full ramp (twice as fast: 0.75 s); 과열 starts burning at 1.75 s, so measure before that
	alone.hp = alone.max_hp
	step(s, 0.8)
	var tripled: float = alone.max_hp - alone.hp
	var plain_s := fresh()
	var plain := rock(plain_s, Vector2(640, 300))
	step(plain_s, 1.6)
	plain.hp = plain.max_hp
	step(plain_s, 0.8)
	var single: float = plain.max_hp - plain.hp
	check(absf(tripled / single - 3.0 * Lumen.PRISM_SHARE) < 0.08, "three doubled beams = 3 x 45%% of one beam at full ramp (%.2f)" % (tripled / single))
	s = fresh("su_lumen_prism")
	var pair: Array = [rock(s, Vector2(600, 300)), rock(s, Vector2(680, 300))]
	step(s, 0.3)
	var on_first: int = s.ship_module.slots.filter(func(slot: Dictionary) -> bool: return int(slot.target_id) == int(pair[0].id)).size()
	var on_second: int = s.ship_module.slots.filter(func(slot: Dictionary) -> bool: return int(slot.target_id) == int(pair[1].id)).size()
	check(on_first + on_second == 3 and on_first >= 1 and on_second >= 1, "two enemies: the three beams split 2 + 1 (%d, %d)" % [on_first, on_second])
	s = fresh()
	rock(s, Vector2(640, 300))
	s.stats["shots"] = 2.0
	step(s, 0.3)
	check(s.ship_module.slots.filter(func(slot: Dictionary) -> bool: return Vector2(slot.to) != Vector2.INF).size() == 1, "without 분광 extra beams still want an enemy of their own")
	# 집속 렌즈: +250% and a share of maximum health at full ramp.
	s = fresh("su_lumen_focus")
	var big := rock(s, Vector2(640, 300), 1.0e6)
	step(s, 1.6)
	check(is_equal_approx(s.ship_module.ramp_of(s.ship_module.slots[0]), Lumen.FOCUS_RAMP), "집속 렌즈: up to +250%")
	big.hp = big.max_hp
	step(s, 1.0)
	check(big.max_hp - big.hp >= big.max_hp * Lumen.FOCUS_HP * 0.95, "and 3%% of maximum health a second (%.0f)" % (big.max_hp - big.hp))
	# 연쇄 점화: a kill passes the beam on with its ramp.
	s = fresh("su_lumen_chain")
	var first := rock(s, Vector2(640, 320), 1.0e6)
	var second := rock(s, Vector2(700, 330), 1.0e6)
	step(s, 1.6)
	first.hp = 1.0
	step(s, 0.2)
	check(int(s.ship_module.slots[0].target_id) == int(second.id) and s.ship_module.ramp_of(s.ship_module.slots[0]) >= Lumen.RAMP_MAX * 0.9, "연쇄 점화: the beam moves on with its ramp")
	# 태양 렌즈: a thick beam through everything in its line.
	s = fresh()
	var line: Array = []
	for k in 3: line.append(rock(s, Vector2(640, 420 - 120 * k)))
	s.ult_charge = s.Ultimates.MAX
	check(s.try_ultimate(), "fixture: 태양 렌즈 fires")
	step(s, 1.0)
	check(line.all(func(e: Dictionary) -> bool: return e.hp < e.max_hp), "태양 렌즈 pierces the whole line")
	check(is_equal_approx(s.Ultimates.charge_rate("lumen"), 1.3 * 1.3), "the ultimate charges 30% faster than the fastest other ship")
	# Perks.
	s = fresh()
	s.stats["perk_lumen_branch"] = 1.0
	var main := rock(s, Vector2(640, 320))
	var side := rock(s, Vector2(760, 320))
	step(s, 1.8)
	check(side.hp < side.max_hp, "광선 분기: the beam forks to the next enemy")
	s = fresh()
	s.stats["perk_lumen_nova"] = 1.0
	var core := rock(s, Vector2(640, 320))
	var close := rock(s, Vector2(700, 320))
	close.hp = close.max_hp
	step(s, 3.0, true, Vector2(640, 320))
	check(close.hp < close.max_hp, "초신성: the target bursts at full ramp")
	s = fresh()
	s.stats["perk_lumen_eclipse"] = 1.0
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0
	s.hurt(1000.0)
	check(not s.dying and s.invincible >= Lumen.ECLIPSE_TIME, "일식: a fatal hit is held off, 3 s invulnerable")
	step(s, Lumen.ECLIPSE_TIME + 0.1, false)
	check(absf(s.hp - 40.0) < 1.0, "and the ship comes back at 40%% health (%.1f)" % s.hp)
	check(not s.card_compatible({"id": "pierce", "effect": "pierce"}), "bullet-only cards are not offered")
	print("LUMEN checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
