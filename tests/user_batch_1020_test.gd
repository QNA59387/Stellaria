extends SceneTree
## User batch 2026-10-20: the two bosses share only the weak point, the final boss's new patterns
## (#21 falling stars, #22 bullet curtain), the closing arena, boss bar numbers with commas,
## 상태 이상 차단 (방벽), and the new 무속성 lines (연속 사격, 치명 피해, 집중 사격).
const State = preload("res://scripts/core/run_state.gd")
const Patterns = preload("res://scripts/combat/boss_patterns.gd")
const BossBar = preload("res://scripts/ui/boss_bar.gd")
const CardLines = preload("res://scripts/core/card_lines.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 1020)
	s.spawning = false
	return s

func verify() -> void:
	# --- Boss bar numbers ---
	check(BossBar.grouped(15000) == "15,000" and BossBar.grouped(999) == "999" and BossBar.grouped(1234567) == "1,234,567" and BossBar.grouped(0) == "0", "health numbers get a comma every three digits")

	# --- #21 falling stars: three waves, one star of each on the player, all inside the arena ---
	var s := fresh()
	var e: Dictionary = s.BossFlow.begin(s, 14)
	e.pos = Vector2(640, 260); e.phase = 3; e.bar = 2; e.screen_time = 5.0; e.age = 5.0
	s.player = Vector2(900, 500); s.max_hp = 1.0e9; s.hp = 1.0e9
	s.invincible = 0.0; s.boss_intro = 0.0 # no arrival grace for this check
	s.BossMoves.begin(s, e, 21)
	var stars: Array = s.boss_zones.filter(func(z: Dictionary) -> bool: return str(z.shape) == "meteor")
	check(stars.size() == 3 * Patterns.count(21, 3), "falling stars: three waves (%d)" % stars.size())
	check(stars.filter(func(z: Dictionary) -> bool: return Vector2(z.pos).distance_to(s.player) < 1.0).size() == 3, "one star of every wave lands on the player")
	for i in 120: s.tick(1.0 / 30.0, Vector2.ZERO, s.player, false)
	check(float(s.damage_taken) + float(s.shield_absorbed) > 0.0, "a star that lands on the player hurts")

	# --- #22 bullet curtain: walls with one gap each ---
	s = fresh()
	e = s.BossFlow.begin(s, 14)
	e.pos = Vector2(640, 260); e.phase = 3; e.bar = 2; e.screen_time = 5.0; e.age = 5.0
	s.player = Vector2(640, 500); s.max_hp = 1.0e9; s.hp = 1.0e9
	s.BossMoves.begin(s, e, 22)
	e.warning = 0.0
	s.BossMoves.fire(s, e)
	s.BossMoves.during(s, e, 0.01)
	# 2026-10-29: the wall is one laser with its gap (it was ~50 shots).
	var walls: Array = s.boss_waves.filter(func(w: Dictionary) -> bool: return w.get("curtain", false))
	check(walls.size() == 1 and s.hostile.filter(func(b: Dictionary) -> bool: return b.get("curtain", false)).is_empty(), "a curtain wall is one laser, no shots")
	var wall: Dictionary = walls[0] if not walls.is_empty() else {}
	check(not wall.is_empty() and float(wall.gap_to) - float(wall.gap_from) > 60.0, "the laser wall has one gap")
	# Standing in the gap the wall passes; outside it, it hits once.
	if not wall.is_empty():
		var area: Rect2 = wall.area
		var vertical := absf(Vector2(wall.dir).y) > 0.5
		var mid := (float(wall.gap_from) + float(wall.gap_to)) * 0.5
		s.player = Vector2(area.position.x + mid, area.position.y + 300.0) if vertical else Vector2(area.position.x + 300.0, area.position.y + mid)
		var before: float = float(s.damage_taken) + float(s.shield_absorbed)
		for i in 600: s.BossMoves._advance_dash_gimmicks(s, 1.0 / 60.0)
		check(float(s.damage_taken) + float(s.shield_absorbed) == before, "the ship in the gap is not hit")
	s.boss_waves.clear()
	s.BossMoves.begin(s, e, 22); e.warning = 0.0; s.BossMoves.fire(s, e); s.BossMoves.during(s, e, 0.01)
	wall = s.boss_waves[0]
	var area2: Rect2 = wall.area
	var outside := float(wall.gap_to) + 80.0 if float(wall.gap_to) + 80.0 < (area2.size.x if absf(Vector2(wall.dir).y) > 0.5 else area2.size.y) else float(wall.gap_from) - 80.0
	s.player = Vector2(area2.position.x + outside, area2.position.y + 300.0) if absf(Vector2(wall.dir).y) > 0.5 else Vector2(area2.position.x + 300.0, area2.position.y + outside)
	s.shield = 0.0; s.invincible = 0.0; var taken_before: float = float(s.damage_taken) + float(s.shield_absorbed)
	for i in 600: s.BossMoves._advance_dash_gimmicks(s, 1.0 / 60.0)
	check(float(s.damage_taken) + float(s.shield_absorbed) > taken_before, "the ship beside the gap is hit")

	# --- 상태 이상 차단: burns do nothing while the shield holds ---
	s = fresh()
	s.stats.barrier_ward = 1.0
	s.shield = 20.0; s.shield_lock = 0.0
	s.player_burn_ticks = 5; s.player_burn_timer = 0.01
	var hp0: float = s.hp
	s.tick(0.05, Vector2.ZERO, s.player, false)
	check(s.hp == hp0 and s.shield >= 20.0 and s.player_burn_ticks == 0, "the ward stops a burn while the shield holds")
	s.stats.barrier_ward = 0.0
	s.invincible = 0.0
	s.player_burn_ticks = 5; s.player_burn_timer = 0.01
	var shield0: float = s.shield
	s.tick(0.05, Vector2.ZERO, s.player, false)
	check(s.shield < shield0 or s.hp < hp0, "without the ward a burn still bites")
	var ward_line := CardLines.line_by_id("barrier_ward")
	check(not ward_line.is_empty() and ward_line.attr == "방벽", "상태 이상 차단 is a 방벽 line")

	# --- 연속 사격: a second volley 0.08 s later; its damage follows 쌍열 포신's stage (30% / 50% / 100%, 2026-10-29) ---
	s = fresh()
	s.stats.double_tap = 1.0
	s.owned["line:double_tap"] = 1
	s.player = Vector2(640, 600)
	var target: Dictionary = s.spawn_enemy(Vector2(640, 150), 0)
	target.speed = 0.0; target.velocity = Vector2.ZERO
	target.max_hp = 1.0e6; target.hp = 1.0e6
	s.fire_timer = 0.0
	s.tick(0.01, Vector2.ZERO, target.pos, true)
	var first: int = s.bullets.size()
	var first_damage := float(s.bullets[0].damage) if first > 0 else 0.0
	s.tick(0.05, Vector2.ZERO, target.pos, true)
	check(s.bullets.size() == first, "nothing more before 0.08 s")
	s.tick(0.05, Vector2.ZERO, target.pos, true)
	check(first > 0 and s.bullets.size() == first * 2, "the follow-up volley leaves 0.08 s later (%d -> %d)" % [first, s.bullets.size()])
	var follow_damage := float(s.bullets[s.bullets.size() - 1].damage)
	check(first > 0 and absf(follow_damage - first_damage * 0.3) < first_damage * 0.02 or s.bullets[s.bullets.size() - 1].crit or s.bullets[0].crit, "the follow-up shot does 30%% at the first stage (%.2f)" % (follow_damage / maxf(0.001, first_damage)))

	# --- 치명 피해 and 집중 사격 ---
	s = fresh()
	s.stats.crit = 1.0 # crit chance is capped at 80%
	s.stats.crit_dmg = 50.0
	var crits := 0
	var plain_damage: float = s.attack_damage()
	for i in 40:
		s.bullets.clear()
		s._volley(target, 1.0)
		for b: Dictionary in s.bullets:
			if b.crit:
				crits += 1
				check(absf(float(b.damage) - plain_damage * 2.5 * float(s.ShipKits.weapon(s.ship_id).get("damage", 1.0)) * (1.0 + 0.35 * s.stat("plasma"))) < 0.01, "crit damage 250%% with +50 (ratio %.3f, the ship's gun factor included)" % (float(b.damage) / plain_damage))
				break
		if crits > 0: break
	check(crits > 0, "a crit happened")
	s = fresh()
	s.stats.focus_fire = 10.0
	var foe := {"id": 77, "kind": 0, "hp": 100.0, "max_hp": 100.0}
	var other := {"id": 78, "kind": 0, "hp": 100.0, "max_hp": 100.0}
	var hits: Array = []
	for i in 7:
		var shot := {"launch_angle": 0.0}
		s.Synergy.focus_hit(s, shot, foe) # since 2026-10-20 the stack is counted per first hit of a main-gun shot
		hits.append(s.Synergy.target_bonus(s, foe, 10.0))
	check(is_equal_approx(float(hits[0]), 10.0) and is_equal_approx(float(hits[5]), 15.0) and is_equal_approx(float(hits[6]), 15.0), "focus fire stacks 10%% a hit up to five (%s)" % [hits])
	s.Synergy.focus_hit(s, {"launch_angle": 0.0}, other)
	check(is_equal_approx(s.Synergy.target_bonus(s, other, 10.0), 10.0) and int(s.focus_id) == 78, "another enemy starts the stacks over")
	for id: String in ["double_tap", "crit_dmg", "focus_fire"]:
		check(CardLines.line_by_id(id).get("attr", "") == "무속성", "%s is a 무속성 line" % id)

	print("USER_BATCH_1020 checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
