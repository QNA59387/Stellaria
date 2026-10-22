extends SceneTree
## Boss attack mechanics shared by the pattern library (boss redesign v2, BOSS_DESIGN.md): lasers
## hit once and expire, programmed shots (stop-turn, formation, split orb), shaped zones, safe
## circles, lingering fields and summoned rocks' bursts. The old fixed rotations this suite used to
## check were replaced by the library (W3).
const State = preload("res://scripts/core/run_state.gd")
const Boss = preload("res://scripts/combat/boss_flow.gd")
const Moves = preload("res://scripts/combat/boss_moves.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh(kind: int, phase: int = 1) -> Array:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 11102026 + kind * 10 + phase)
	s.elapsed = 180 if kind == 13 else 320
	s.spawning = false; s.player = Vector2(900, 320)
	s.hp = 1000; s.max_hp = 1000; s.shield = 0; s.invincible = 0
	var e: Dictionary = Boss.begin(s, kind)
	e.pos = Vector2(300, 320); e.speed = 0; e.velocity = Vector2.ZERO
	s.invincible = 0; s.boss_intro = 0
	e.screen_time = 3; e.phase = phase; e.attack = 100; e.warning = 0; e.dash = 0
	return [s, e]

func verify() -> void:
	# --- A laser corridor hurts once on activation and expires ---
	var pair := fresh(13)
	var s: RefCounted = pair[0]; var e: Dictionary = pair[1]
	s.BossSpecial.beam(s, e, e.pos, Vector2(1600, 320), 0.5, 32.0, 26)
	var hp: float = s.hp
	Boss.advance_attacks(s, 0.4)
	check(s.hp == hp, "no damage before the laser fires")
	Boss.advance_attacks(s, 0.15)
	check(s.hp == hp - 32.0, "the laser hurts on activation")
	Boss.advance_attacks(s, 0.2)
	check(s.hp == hp - 32.0, "a laser corridor hurts at most once")
	Boss.advance_attacks(s, 1.0)
	check(s.boss_hazards.is_empty(), "the laser expires")

	# --- Stop-turn shot: stops, waits, goes on turned ---
	pair = fresh(13)
	s = pair[0]; e = pair[1]
	s.player = Vector2(640, 700)
	var shot := Moves.shot(s, e, Vector2(640, 300), 0.0, 1.0, {"program": "stop_turn", "stops": [0.5], "pause": 0.4, "turn": deg_to_rad(30.0)})
	var speed: float = shot.velocity.length()
	for i in 36: s.Effects.hostile_step(s, 1.0 / 60.0)
	check(shot.velocity == Vector2.ZERO, "stop-turn shot stands still after its stop time")
	for i in 24: s.Effects.hostile_step(s, 1.0 / 60.0)
	check(is_equal_approx(shot.velocity.length(), speed) and absf(wrapf(shot.velocity.angle() - deg_to_rad(30.0), -PI, PI)) < 0.01, "then goes on, turned 30 degrees")

	# --- Formation shots keep their place in a turning shape ---
	pair = fresh(14)
	s = pair[0]; e = pair[1]
	var anchor := Vector2(400, 300)
	var a := Moves.shot(s, e, anchor + Vector2(30, 0), 0.0, 1.0, {"program": "formation", "anchor": anchor, "anchor_velocity": Vector2(60, 0), "offset": Vector2(30, 0), "spin": 1.0})
	var b := Moves.shot(s, e, anchor + Vector2(-30, 0), 0.0, 1.0, {"program": "formation", "anchor": anchor, "anchor_velocity": Vector2(60, 0), "offset": Vector2(-30, 0), "spin": 1.0})
	for i in 30: s.Effects.hostile_step(s, 1.0 / 60.0)
	check(is_equal_approx(Vector2(a.pos).distance_to(b.pos), 60.0) and Vector2(a.pos).lerp(b.pos, 0.5).distance_to(anchor + Vector2(30, 0)) < 1.0, "the shape keeps its size and drifts with its centre")

	# --- Split orb: tracks, then bursts into pieces ---
	pair = fresh(14)
	s = pair[0]; e = pair[1]
	s.hostile.clear()
	Moves.shot(s, e, Vector2(640, 200), 0.0, 0.5, {"program": "split", "track_time": 0.5, "turn_rate": 2.0, "pieces": 8, "radius": 15.0, "orb": true})
	for i in 40: s.Effects.hostile_step(s, 1.0 / 60.0)
	check(s.hostile.size() == 8, "the orb bursts into its pieces (%d)" % s.hostile.size())

	# --- Zone shapes ---
	check(Moves.in_zone({"shape": "ring", "pos": Vector2.ZERO, "inner": 50.0, "outer": 100.0}, Vector2(75, 0)) and not Moves.in_zone({"shape": "ring", "pos": Vector2.ZERO, "inner": 50.0, "outer": 100.0}, Vector2(20, 0)), "ring zone: the band hurts, the middle is safe")
	check(Moves.in_zone({"shape": "cross", "pos": Vector2.ZERO, "angle": 0.0, "width": 40.0}, Vector2(300, 10)) and not Moves.in_zone({"shape": "cross", "pos": Vector2.ZERO, "angle": 0.0, "width": 40.0}, Vector2(100, 100)), "cross zone: arms hurt, corners are safe")
	check(Moves.in_zone({"shape": "fan", "pos": Vector2.ZERO, "angle": 0.0, "spread": 1.0, "reach": 500.0}, Vector2(200, 30)) and not Moves.in_zone({"shape": "fan", "pos": Vector2.ZERO, "angle": 0.0, "spread": 1.0, "reach": 500.0}, Vector2(-200, 0)), "fan zone: only its wedge")

	# --- Safe circle: outside takes damage when the count ends ---
	pair = fresh(13, 2)
	s = pair[0]; e = pair[1]
	s.boss_safe.append({"owner": int(e.id), "pos": Vector2(640, 400), "radius": 120.0, "velocity": Vector2.ZERO, "delay": 1.0, "start": 0.0, "age": 0.0, "hit": false, "damage": 40.0})
	s.player = Vector2(640, 420)
	hp = s.hp
	for i in 70: Moves.advance(s, 1.0 / 60.0)
	check(s.hp == hp, "inside the safe circle: no damage")
	s.boss_safe.append({"owner": int(e.id), "pos": Vector2(640, 400), "radius": 120.0, "velocity": Vector2.ZERO, "delay": 1.0, "start": 0.0, "age": 0.0, "hit": false, "damage": 40.0})
	s.player = Vector2(100, 700)
	for i in 70: Moves.advance(s, 1.0 / 60.0)
	check(s.hp == hp - 40.0, "outside: the hit lands")

	# --- Lingering field: hurts every 0.5 s while inside ---
	pair = fresh(13)
	s = pair[0]; e = pair[1]
	s.player = Vector2(500, 500)
	s.boss_fields.append({"owner": int(e.id), "kind": "ember", "pos": Vector2(500, 500), "radius": 30.0, "life": 3.0, "total": 3.0, "tick": 0.0, "damage": 5.0})
	hp = s.hp
	for i in 70:
		s.invincible = 0.0 # the hit frames are counted down by tick(), not called here
		Moves.advance(s, 1.0 / 60.0)
	check(is_equal_approx(s.hp, hp - 15.0), "embers burn every 0.5 s (3 ticks in 1.17 s)")

	# --- Summoned rock bursts if not destroyed in time ---
	pair = fresh(13, 2)
	s = pair[0]; e = pair[1]
	Moves.begin(s, e, 8); Moves.fire(s, e)
	var rocks: Array = s.enemies.filter(func(x: Dictionary) -> bool: return x.has("burst_timer"))
	check(rocks.size() == 4 and s.boss_hazards.filter(func(h: Dictionary) -> bool: return h.get("tether", false)).size() == 4, "phase 2: four tethered rocks")
	s.hostile.clear()
	for i in 6 * 60 + 2: Moves.advance(s, 1.0 / 60.0)
	check(s.enemies.filter(func(x: Dictionary) -> bool: return x.has("burst_timer")).size() == 4 and s.hostile.size() >= 4 * 10, "after 6 s each rock bursts into shots and stays (2026-10-22: rocks stack)")
	check(rocks.all(func(x: Dictionary) -> bool: return is_equal_approx(float(x.max_hp), 100.0)), "the rocks have 100 health")
	for k in 6: Moves.fire(s, e)
	check(s.enemies.filter(func(x: Dictionary) -> bool: return x.has("burst_timer")).size() == Moves.LINK_ROCK_CAP, "more casts stack them up to 20")
	check(s.kills == 0, "a burst is not a kill")

	# --- Corner sweeps still kill on touch ---
	pair = fresh(14)
	s = pair[0]; e = pair[1]
	Boss.start_corner_sweeps(s, 2)
	check(s.corner_sweeps.size() == 2 and s.corner_sweeps[0].corner == 2, "sweeps start bottom-left first")

	print("BOSS_ATTACK_PATTERNS: ", "PASS" if failures == 0 else "FAIL", " (", checks, " checks, ", failures, " failures)")
	quit(0 if failures == 0 else 1)
