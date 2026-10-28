extends SceneTree
## 2026-10-28: Flare's laser rays reach the wall (and the next with 벽 반사탄); more rays on one enemy hurt more, at most 2x.
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 9)
	s.apply_ship("flare")
	s.spawning = false; s.player = Vector2(640, 500); s.aim = Vector2.UP
	s.stats["perk_laser"] = 1.0
	return s
func verify() -> void:
	var s := fresh()
	var seg: Array = s.flame_ray_segments(Vector2.UP)
	check(seg.size() == 1 and Vector2(seg[0].to).y <= s.field.position.y + 5.0 and Vector2(seg[0].to).distance_to(s.player) > s.flame_reach() * 1.2, "a laser ray runs to the wall, far past the flame's reach")
	s.stats["perk_bounce"] = 1.0
	seg = s.flame_ray_segments(Vector2(0.3, -1.0).normalized())
	check(seg.size() == 2 and bool(seg[1].reflected), "with 벽 반사탄 it bounces on to the next wall")
	check(is_equal_approx(State.laser_ray_factor(1), 1.0) and is_equal_approx(State.laser_ray_factor(3), 1.5) and is_equal_approx(State.laser_ray_factor(20), 2.0), "per-ray damage: +25% a ray, 2x at most")
	s = fresh()
	var near: Dictionary = s.spawn_enemy(Vector2(640, 420), 0)
	near.pos = Vector2(640, 420)
	var hits: Dictionary = s.flame_laser_hits(near.pos, float(near.radius))
	check(int(hits.rays) >= 2, "a close enemy is crossed by several rays (%d)" % int(hits.rays))
	var far: Dictionary = s.spawn_enemy(Vector2(640, 90), 0)
	far.pos = Vector2(640, 90)
	check(int(s.flame_laser_hits(far.pos, float(far.radius)).rays) >= 1, "an enemy far beyond the flame's old reach is hit")
	print("FLARE_LASER checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
