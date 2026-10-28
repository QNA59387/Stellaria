extends SceneTree
## 2026-10-28 user report: Piercer with 돌아오는 탄 / 반사탄 / 레이저 and 굴절 분열 at the walls.
const State = preload("res://scripts/core/run_state.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func fresh(upgrade: String = "") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 5)
	s.apply_ship("piercer")
	if upgrade != "": s.start_upgrade = upgrade
	s.spawning = false; s.treasure_next = INF
	s.player = Vector2(640, 600); s.hp = 1e6; s.max_hp = 1e6
	return s

## One lance fired straight right from mid-field, run until it is gone or `frames` pass. Returns the events seen.
func fly(s: RefCounted, frames: int = 600) -> Dictionary:
	s.bullets.clear()
	s.fire_bullet(Vector2(640, 360), Vector2.RIGHT, 10.0)
	var lance: Dictionary = s.bullets[0]
	var seen := {"bounced": false, "returned": false, "pieces": 0, "lance_alive_after_split": false, "lance_drawn_as_piece": false}
	var last_vx: float = lance.velocity.x
	for f in frames:
		s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(640, 0), false)
		if not s.bullets.has(lance): break
		if last_vx > 0.0 and lance.velocity.x < 0.0 and not bool(lance.get("returning", false)): seen.bounced = true
		if bool(lance.get("returning", false)): seen.returned = true
		last_vx = lance.velocity.x
		var pieces := 0
		for b: Dictionary in s.bullets:
			if b != lance and bool(b.get("split", false)): pieces += 1
		if bool(lance.get("split", false)): seen.lance_drawn_as_piece = true
		seen.pieces = maxi(int(seen.pieces), pieces)
		if pieces > 0: seen.lance_alive_after_split = true
	return seen

func verify() -> void:
	# 돌아오는 탄: bounces off the first wall, comes back after the next.
	var s := fresh(); s.stats["perk_boomerang"] = 1.0
	var r := fly(s)
	check(r.bounced and r.returned, "returning lance bounces first, then returns (%s)" % str(r))
	# 굴절 분열 + 돌아오는 탄: two pieces split off and the lance itself returns.
	s = fresh("su_piercer_refract"); s.stats["perk_boomerang"] = 1.0
	r = fly(s)
	check(r.pieces == 2 and r.lance_alive_after_split and r.returned and not r.lance_drawn_as_piece, "refract + return: two pieces and the lance comes back (%s)" % str(r))
	# 굴절 분열 + 반사탄: splits at the first wall only, the lance bounces on.
	s = fresh("su_piercer_refract"); s.stats["perk_bounce"] = 1.0
	r = fly(s)
	check(r.pieces == 2 and r.lance_alive_after_split, "refract + bounce: one split, lance bounces on (%s)" % str(r))
	# Laser: one bounce, two with 반사탄; refract adds two pieces at the first wall.
	s = fresh(); s.stats["perk_laser"] = 1.0
	Synergy.fire_beam(s, Vector2(640, 360), Vector2(1, -0.5).normalized(), 10.0)
	check(s.beams.size() == 2, "laser: two segments (one bounce)")
	s = fresh("su_piercer_refract"); s.stats["perk_laser"] = 1.0; s.stats["perk_bounce"] = 1.0
	Synergy.fire_beam(s, Vector2(640, 360), Vector2(1, -0.5).normalized(), 10.0)
	check(s.beams.size() == 3, "laser + 반사탄: three segments (two bounces)")
	check(s.bullets.filter(func(b: Dictionary) -> bool: return bool(b.get("split", false))).size() == 2, "laser + 굴절 분열: two pieces at the first wall")
	var last: Dictionary = s.beams[0]
	check(is_equal_approx(Vector2(last.to).y, s.field.position.y) or is_equal_approx(Vector2(last.to).x, s.field.end.x), "the beam reaches the field edge")
	# Laser + 돌아오는 탄: bounce, then from the next wall straight back to the ship, ending there.
	s = fresh(); s.stats["perk_laser"] = 1.0; s.stats["perk_boomerang"] = 1.0
	Synergy.fire_beam(s, Vector2(640, 360), Vector2(1, -0.5).normalized(), 10.0)
	check(s.beams.size() == 3 and Vector2(s.beams[2].to) == s.player, "laser + return: two walls, then back to the ship and no further")
	print("PIERCER_WALLS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
