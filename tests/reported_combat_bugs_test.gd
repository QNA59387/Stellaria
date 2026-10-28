extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh(ship := "orion") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 24102026)
	s.apply_ship(ship)
	s.spawning = false
	return s
func verify() -> void:
	var s := fresh()
	s.stats.revive = 1.0
	s.hp = 10.0
	s.hurt(75.0, true)
	check(not s.dying and not s.over and s.hp == s.max_hp and s.stat("revive") == 0.0 and s.invincible >= 3.0, "a lethal cutter hit consumes revive and restores the player")
	s = fresh()
	s.stats.revive = 1.0
	s.hp = 10.0
	s.player = Vector2(640,360)
	var cutter: Dictionary = s.spawn_enemy(Vector2(500,360),26)
	cutter.pos = Vector2(500,360)
	cutter.rush_stage = "dash"
	cutter.velocity = Vector2(2000,0)
	Special.step_rush(s,cutter,0.15)
	check(not s.dying and s.hp == s.max_hp and s.stat("revive") == 0.0, "the actual swept cutter path also revives")
	s = fresh("piercer")
	s.stats.perk_bounce = 1.0
	s.fire_bullet(s.player, Vector2.UP, 10.0)
	check(s.bullets.size() == 1 and int(s.bullets[0].bounce_left) == 2, "Piercer base bounce plus perk gives two bounces")
	s = fresh("flare")
	s.stats.perk_bounce = 1.0
	s.stats.perk_boomerang = 1.0
	s.aim = Vector2.RIGHT
	s.player = Vector2(1200, 360)
	check(s.flame_reflected_covers(Vector2(1100, 360), 12.0), "Flare flame uses the wall-reflection path")
	var flare_reflection: Dictionary = s.flame_reflection()
	var flare_segments: Array = s.flame_ray_segments(s.aim)
	var reflected_path_length := Vector2(flare_segments[0].from).distance_to(flare_segments[0].to) + Vector2(flare_segments[1].from).distance_to(flare_segments[1].to)
	check(not flare_reflection.is_empty() and is_equal_approx(reflected_path_length, s.flame_reach()), "Flare preserves its total range across the wall-reflection path")
	# Laser Flare uses five-degree rays, keeps the ordinary flame as its baseline,
	# then receives the laser perk's own +30% damage.
	var laser_flare := fresh("flare")
	laser_flare.stats.perk_laser = 1.0
	laser_flare.stats.crit = -0.05
	laser_flare.aim = Vector2.RIGHT
	laser_flare.player = Vector2(640, 360)
	var laser_target: Dictionary = laser_flare.spawn_enemy(Vector2(800, 360), 0)
	laser_target.speed = 0.0
	var laser_base: float = float(laser_flare.flame_dps()) * float(laser_flare.FLAME_TICK)
	laser_flare.flame_on = true
	laser_flare._flamethrower(laser_flare.FLAME_TICK)
	check(is_equal_approx(laser_target.max_hp - laser_target.hp, laser_base * 1.3), "Laser Flare keeps base DPS and adds the perk's +30% damage")
	s.fire_bullet(Vector2(1200, 360), Vector2.RIGHT, 100.0)
	var flare_bullet: Dictionary = s.bullets[0]
	Synergy.boomerang_turn(flare_bullet)
	check(is_equal_approx(float(flare_bullet.damage), 100.0) and int(flare_bullet.pierce) >= 1_000_000, "returning Flare-compatible shot has full damage and unlimited penetration")
	s = fresh()
	s.field = Rect2(18,22,1244,674)
	Synergy.fire_beam(s,Vector2(640,300),Vector2.UP,10.0)
	check(s.beams.size() == 2 and is_equal_approx(Vector2(s.beams[0].to).y,22.0), "laser reaches the real upper wall before reflecting")
	s.bounce_box = Rect2(100,120,400,300)
	s.beams.clear()
	Synergy.fire_beam(s,Vector2(300,250),Vector2.UP,10.0)
	check(is_equal_approx(Vector2(s.beams[0].to).y,120.0), "tutorial/custom wall is also respected")
	print("REPORTED_COMBAT_BUGS checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
