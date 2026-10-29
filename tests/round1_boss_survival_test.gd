extends SceneTree

const State = preload("res://scripts/core/run_state.gd")
const Boss = preload("res://scripts/combat/boss_flow.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")
const Moves = preload("res://scripts/combat/boss_moves.gd")
const Patterns = preload("res://scripts/combat/boss_patterns.gd")
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("verify")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 27102026)
	s.apply_ship("orion")
	s.spawning = false
	s.treasure_next = INF
	s.player = Vector2(1100, 650)
	s.hp = 1e9
	s.max_hp = s.hp
	s.invincible = 1e6
	return s

func verify() -> void:
	# Spawn snapshots: ongoing difficulty never heals/scales existing bodies after victory.
	var s := fresh()
	s.elapsed = 300.0
	var old: Dictionary = s.spawn_enemy(Vector2(100, 100), 0)
	old.hp *= 0.5
	var old_hp: float = old.hp
	var old_max: float = old.max_hp
	s.final_boss_defeated_at = 300.0
	s.surge_time = 300.0
	var cutter: Dictionary = s.spawn_enemy(Vector2(300, 100), 26)
	s.elapsed = 360.0
	s._scale_enemy_health(old)
	s._scale_enemy_health(cutter)
	var later: Dictionary = s.spawn_enemy(Vector2(500, 100), 0)
	check(old.hp == old_hp and old.max_hp == old_max, "existing HP and max HP stay unchanged after final victory")
	check(later.max_hp > old_max, "new meteors capture the later difficulty")
	check(cutter.hp == 100000.0 and cutter.max_hp == 100000.0, "cutters never inherit time-based health growth")
	# 5-second boundary and real replacement rolls, without pity/cap masking the rate.
	s.elapsed = 304.99
	s.infected_misses = 999
	check(not s._roll_infected_spawn(), "infection cannot bypass the post-victory grace")
	s.elapsed = 305.0
	check(s._roll_infected_spawn(), "infection resumes at the five-second boundary")
	var infected := 0
	for i in 10000:
		s.infected_misses = 0
		if s._roll_infected_spawn(): infected += 1
	check(infected >= 240 and infected <= 360, "3 percent infection roll: %d/10000" % infected)
	s = fresh()
	s.mid_boss_spawned = true
	s.final_boss_spawned = true
	s.final_boss_defeated_at = 300.0
	s.surge_time = 300.0
	s.elapsed = 300.0
	s.spawning = true
	s.rush_next = 330.0
	for i in 299: s.tick(1.0 / 60.0, Vector2.ZERO, s.player, false)
	check(s.enemies.is_empty(), "actual tick does not spawn during five-second grace")
	for i in 3: s.tick(1.0 / 60.0, Vector2.ZERO, s.player, false)
	check(not s.enemies.is_empty(), "actual tick resumes ordinary spawns after grace")
	# Orion third-shot seal affects normal enemies only.
	s = fresh()
	s.start_upgrade = "su_orion_twin"
	var normal: Dictionary = s.spawn_enemy(Vector2(500, 300), 6)
	var mid: Dictionary = s.spawn_enemy(Vector2(510, 300), 13)
	var final: Dictionary = s.spawn_enemy(Vector2(520, 300), 14)
	cutter = s.spawn_enemy(Vector2(530, 300), 26)
	s.ShipKits.on_bullet_hit(s, {"disrupt": true}, normal)
	check(float(normal.get("seal_until", 0.0)) == 1.0, "Orion seals a normal target for one second")
	# Current rule (집중 교란): bosses are sealed too, but only for 0.5 s.
	for boss: Dictionary in [mid, final]:
		check(is_equal_approx(float(boss.get("seal_until", 0.0)), 0.5), "Orion seals boss kind %d for only 0.5 s" % boss.kind)
	# Swift freezes the actual body/plate collision clocks and boss-owned delayed actions.
	for kind in [13, 14]:
		s = fresh()
		var e: Dictionary = Boss.begin(s, kind)
		s.boss_intro = 0.0
		e.pos = Vector2(500, 300)
		e.age = 2.0
		e.attack = 100.0
		s.BossFx.play(e, "p1", 2.0)
		var shards_before := Special.boss_shards(e, s.elapsed)
		var plate_angle: float = Special.eye_plate_arc(e.age, 0)[0]
		var plate_at: Vector2 = e.pos + Vector2.from_angle(plate_angle) * Special.eye_plate_radii(e).x
		var contact_before := Special.eye_plate_contact(s, e, plate_at, plate_at, 2.0)
		s.boss_teleports.append({"owner": e.id, "pos": Vector2(100, 100), "life": 0.25})
		s.ult_freeze = 2.0
		for i in 60: s.advance_frame(1.0 / 60.0, Vector2.ZERO, s.player, false)
		check(e.pos == Vector2(500, 300) and e.age == 2.0, "Swift freezes boss %d body and orbit clock" % kind)
		check(Special.boss_shards(e, s.elapsed) == shards_before, "crusher collision shards do not orbit while frozen")
		check(Special.eye_plate_contact(s, e, plate_at, plate_at, 2.0) == contact_before, "observer plate contact is stable while global time advances")
		check(s.boss_teleports.size() == 1 and s.boss_teleports[0].life == 0.25, "boss teleport countdown freezes")
		check(float(e.anim.t) == 0.0, "boss pose animation freezes")
		s.ult_freeze = 0.0
		for i in 20: s.advance_frame(1.0 / 60.0, Vector2.ZERO, s.player, false)
		check(e.age > 2.0 and s.boss_teleports.is_empty(), "boss clocks and teleport resume after Swift")
	# An armed mine must finish, even if every tick includes lethal fire damage.
	s = fresh()
	var mine: Dictionary = s.spawn_enemy(Vector2(150, 150), 16)
	mine.hp = 0.0
	for i in 90:
		if not s.enemies.has(mine): break
		mine.burn = 1e6
		mine.burn_time = 5.0
		s.tick(1.0 / 60.0, Vector2.ZERO, s.player, false)
	check(not s.enemies.has(mine) and bool(mine.get("mine_detonated", false)), "repeated lethal burn cannot strand a detonating mine")
	check(s.mine_zones.is_empty(), "void-mine death leaves no explosion ground zone")
	s = fresh()
	var parent: Dictionary = s.spawn_enemy(Vector2(150, 150), 16)
	parent.infected = true
	Special.apply_infected(parent)
	Special.spawn_infected_mine(s, parent)
	check(s.enemies.size() == 2, "infected parent leaves a mine body")
	mine = s.enemies.back()
	var maximum: float = mine.max_hp
	Special.step_mine_layer(s, mine, 5.0)
	check(is_equal_approx(mine.hp, maximum * 0.5), "placed mine lifetime remains ten-percent-max-HP decay each second")
	Special.step_mine_layer(s, mine, 5.01)
	check(bool(mine.mine_pending), "HP exhaustion arms the placed mine")
	Special.step_mine_layer(s, mine, 1.01)
	check(bool(mine.mine_detonated), "exhausted mine completes its detonation")
	parent.warning = 0.01
	Special.step_mine_layer(s, parent, 0.02)
	check(s.mine_zones.is_empty(), "old mine-laying windup cannot create explosion ground zones")
	# Run every authored pattern through the actual frame gate (not just tick).
	# This catches a stuck phase/time-scale/intro gate and freeze/thaw progression.
	for fps in [15, 60, 120]:
		for kind: int in [13, 14]:
			for phase: int in Patterns.PHASE_PATTERNS[kind]:
				for id: int in Patterns.patterns_for(kind, phase):
					s = fresh()
					var e: Dictionary = Boss.begin(s, kind)
					s.boss_intro = 0.0
					e.pos = Vector2(500, 300)
					e.phase = phase
					e.screen_time = 5.0
					e.speed = 0.0
					Moves.begin(s, e, id)
					s.ult_freeze = 0.3
					var limit := int((float(e.warning) + Moves.action_time(e, id) + 3.0) * fps)
					for frame in limit:
						s.advance_frame(1.0 / fps, Vector2.ZERO, s.player, false)
						if int(e.get("move", 0)) == 0: break
					check(int(e.get("move", 0)) == 0 and s.elapsed > 0.3, "pattern finishes through frame gate: boss=%d phase=%d pattern=%d fps=%d" % [kind, phase, id, fps])
	print("ROUND1_BOSS_SURVIVAL checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
