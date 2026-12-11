extends SceneTree
## 360-degree flame optimization guard: pool cap/reuse plus returning and wall-reflection damage semantics.
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh(ring := false) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 30102026)
	s.apply_ship("flare")
	s.spawning = false
	s.player = Vector2(640, 360)
	s.aim = Vector2.RIGHT
	s.stats.crit = -0.05
	if ring: s.start_upgrade = "su_flare_ring"
	return s
func target(s: RefCounted, at: Vector2) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, 0)
	e.pos = at; e.speed = 0.0; e.hp = 1e9; e.max_hp = 1e9
	return e
func verify() -> void:
	# Ring flame never gains the wall-reflection modifier, but returning flame still makes the full second pass.
	var s := fresh(true)
	s.player = Vector2(1200, 360)
	s.stats.perk_bounce = 1.0
	s.stats.perk_boomerang = 1.0
	var ring_target := target(s, Vector2(1100, 360))
	var ring_base: float = float(s.flame_dps()) * float(s.FLAME_TICK)
	var ring_enemy_factor: float = 1.0 + float(s.StartUpgrades.value(s, "su_flare_ring", "enemy_damage", 0.05))
	check(s.flame_reflected_covers(ring_target.pos, ring_target.radius), "360 flame builds a real one-bounce wall path")
	s.flame_on = true
	s._flamethrower(s.FLAME_TICK)
	check(is_equal_approx(float(ring_target.max_hp - ring_target.hp), ring_base * ring_enemy_factor * 2.0 * 1.5),
		"360 flame combines returning 100% damage with the wall-reflection +50% bonus")
	# Cone flame still follows its reflected segment and keeps the reflected-only +50% damage.
	s = fresh(false)
	s.player = Vector2(1200, 360)
	s.stats.perk_bounce = 1.0
	var reflected := target(s, Vector2(1100, 360))
	var cone_base: float = float(s.flame_dps()) * float(s.FLAME_TICK)
	check(not s.flame_covers(reflected.pos, reflected.radius) and s.flame_reflected_covers(reflected.pos, reflected.radius),
		"test target lies only on the reflected cone path")
	s.flame_on = true
	s._flamethrower(s.FLAME_TICK)
	check(is_equal_approx(float(reflected.max_hp - reflected.hp), cone_base * 1.5),
		"cone wall reflection keeps its +50% damage")
	# The high-rate ring reuses a fixed visual pool, and returning puffs still turn back toward the ship.
	s = fresh(true)
	s.stats.perk_boomerang = 1.0
	s.stats.rate = 20.0
	s.flame_on = true
	for i in 180: s._flamethrower(1.0 / 60.0)
	check(s.flame_puffs.size() <= 70, "360 flame visual pool stays capped at 70")
	check(s.flame_puffs.any(func(p: Dictionary) -> bool: return bool(p.get("returning", false))), "pooled puffs preserve returning-shot state")
	for i in 100:
		s.flame_on = false
		s._flamethrower(1.0 / 60.0)
	check(s.flame_puffs.is_empty() or s.flame_puffs.any(func(p: Dictionary) -> bool: return bool(p.get("turned", false))),
		"returning puffs turn toward the ship before removal")
	print("FLARE_PERF checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
