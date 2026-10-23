extends SceneTree
## docs/ai/CLAUDE_VISUAL_FIXES_20261020.md: behaviour checks behind the visual fixes.
## Batch 1: shots meet the target, a full health bar fills every segment, the card input gate.
const State = preload("res://scripts/core/run_state.gd")
const SegBar = preload("res://scripts/ui/seg_bar.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 2010)
	s.spawning = false
	return s

## Closest distance from `point` to the path of a shot (from its position along its velocity).
func miss(bullet: Dictionary, point: Vector2) -> float:
	var at: Vector2 = bullet.pos
	var dir: Vector2 = Vector2(bullet.velocity).normalized()
	var along := maxf(0.0, (point - at).dot(dir))
	return (at + dir * along).distance_to(point)

## The player's volley at a small target `distance` away along `heading`, with `shots` extra shots.
func volley(shots: int, heading: float, distance: float) -> Array:
	var s := fresh()
	s.stats.shots = float(shots)
	s.player = Vector2(640, 400)
	var target := {"id": 5, "pos": s.player + Vector2.from_angle(heading) * distance, "hp": 10.0, "radius": 10.0}
	s.aim = s.player.direction_to(target.pos)
	s.bullets.clear()
	s._volley(target, 1.0)
	return [s, target]

func verify() -> void:
	# --- 1. Shots meet a small target ---
	for heading: float in [0.0, 0.7, PI * 0.5, 2.4, PI, -1.2]:
		for distance: float in [90.0, 260.0, 520.0]:
			var pair := volley(1, heading, distance)
			var s: RefCounted = pair[0]
			var target: Dictionary = pair[1]
			check(s.bullets.size() == 2, "twin barrels fire two shots")
			var hits: int = s.bullets.filter(func(b: Dictionary) -> bool: return miss(b, target.pos) < 10.0).size()
			check(hits == 2, "both twin shots pass through a small target (heading %.1f, distance %.0f): %d" % [heading, distance, hits])
			check(Vector2(s.bullets[0].pos).distance_to(s.bullets[1].pos) > 15.0, "the twin shots leave from two muzzles")
	var odd := volley(2, 0.3, 300.0)
	var odd_hits: int = odd[0].bullets.filter(func(b: Dictionary) -> bool: return miss(b, odd[1].pos) < 10.0).size()
	check(odd[0].bullets.size() == 3 and odd_hits == 1, "three shots: the middle one on the target, the others fan out (%d)" % odd_hits)
	var four := volley(3, 0.3, 300.0)
	var four_hits: int = four[0].bullets.filter(func(b: Dictionary) -> bool: return miss(b, four[1].pos) < 10.0).size()
	check(four[0].bullets.size() == 4 and four_hits == 2, "four shots: the middle pair meets on the target, the outer pair fans out (%d)" % four_hits)
	var close := volley(1, 0.0, 30.0)
	var parallel: bool = absf(Vector2(close[0].bullets[0].velocity).angle_to(close[0].bullets[1].velocity)) < 0.001
	check(parallel, "a target almost on the ship: the shots fly straight along the aim")
	var damage_one: float = float(volley(1, 0.0, 300.0)[0].bullets[0].damage)
	check(is_equal_approx(damage_one, float(fresh().attack_damage()) * float(fresh().ShipKits.weapon("orion").damage) * fresh().ShipKits.attack_factor(fresh()) * (1.0 + 0.35 * fresh().stat("plasma"))) or volley(1, 0.0, 300.0)[0].bullets[0].crit, "converging adds no damage")

	# --- 1b. A full health bar fills every segment ---
	for case: Array in [[70.0, 70.0, 20.0], [4.0, 4.0, 1.0], [100.0, 100.0, 20.0], [133.0, 133.0, 20.0], [150.0, 133.0, 20.0], [250.0, 260.0, 20.0]]:
		var value: float = case[0]
		var max_value: float = case[1]
		var unit: float = case[2]
		var count := int(ceil(max_value / unit - 0.0001))
		var all_full := true
		for i in count: all_full = all_full and is_equal_approx(SegBar.segment_fill(value, max_value, unit, i), 1.0)
		if value >= max_value: check(all_full, "%s/%s with units of %s fills every segment" % [value, max_value, unit])
		else: check(not all_full and SegBar.segment_fill(value, max_value, unit, count - 1) < 1.0, "%s/%s leaves the last segment part-filled" % [value, max_value])
	check(is_equal_approx(SegBar.segment_fill(70.0, 70.0, 20.0, 3), 1.0) and is_equal_approx(SegBar.segment_fill(60.0, 70.0, 20.0, 3), 0.0), "the 10-point last segment of 70 counts as full only at 70")

	# --- 1c. Card input gate ---
	var run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run); await process_frame
	run.set_physics_process(false); run.state.spawning = false; run.state.treasure_next = INF
	run.state.level = 3; run.state.xp = run.state.next_xp; run.state._check_level(); run._update_hud()
	check(run.modal_kind == "cards" and not run.card_gate_open(), "the draw opens with the choice gate shut")
	run.reveal_all_cards()
	run._select_card(1)
	check(run.state.cards.size() == 3, "a click at the moment the draw opens does not choose (card flipped already)")
	var owned_total: Callable = func() -> int:
		var total := 0
		for id: String in run.state.owned: total += int(run.state.owned[id])
		return total
	# Queue more level-ups, then choose normally: a fresh press after the delay chooses exactly one.
	run.state.xp = run.state.next_xp * 40.0
	run.card_age = 2.0
	var before: int = owned_total.call()
	var key_before: String = run.card_key
	run._select_card(1)
	run._update_hud()
	check(owned_total.call() == before + 1, "a fresh press after the delay chooses exactly one card (%d -> %d)" % [before, owned_total.call()])
	check(not run.state.cards.is_empty() and run.card_key != key_before and run.card_age == 0.0 and not run.card_gate_open(), "the next queued draw opens with the gate shut")
	run._select_card(1)
	check(owned_total.call() == before + 1, "the same press cannot choose again on the next queued draw")
	# A fire button held while the next draw opens keeps the gate shut even after the delay.
	var held := InputEventMouseButton.new()
	held.button_index = MOUSE_BUTTON_LEFT; held.pressed = true; held.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(held); Input.flush_buffered_events()
	run.card_age = 2.0; run.reveal_all_cards()
	run._select_card(0)
	run._update_hud()
	var after_first: int = owned_total.call()
	check(after_first == before + 2 and run.card_hold_from_open, "a press made while the draw is up chooses; the draw it opens starts held (%s)" % run.card_hold_from_open)
	run.card_age = 2.0; run.reveal_all_cards()
	run._select_card(1)
	check(owned_total.call() == after_first, "a mouse button held since the draw opened never chooses")
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT; release.pressed = false
	Input.parse_input_event(release); Input.flush_buffered_events()
	run.set_physics_process(true)
	await physics_frame; await physics_frame
	run.set_physics_process(false)
	check(not run.card_hold_from_open and run.card_gate_open(), "after the release the gate opens")
	run._select_card(1)
	check(owned_total.call() == after_first + 1, "then a fresh press chooses")
	run.queue_free()
	await process_frame

	# --- Batch 2: enemy bars, shield cracks ---
	var EnemyBars: GDScript = load("res://scripts/ui/enemy_bars.gd")
	var NeonKinds: GDScript = load("res://scripts/ui/neon_kinds.gd")
	check(EnemyBars.seg_unit(4.0, 76.0) == 5.0 and EnemyBars.seg_unit(70.0, 76.0) == 5.0 and EnemyBars.seg_unit(200.0, 76.0) == 50.0 and 125000.0 / EnemyBars.seg_unit(125000.0, 76.0) <= 76.0 / 3.0, "enemy bars count in 5 (50 big), tenfold when segments would be under 3 px")
	var stages: Array = []
	for part: float in [1.0, 0.8, 0.74, 0.5, 0.49, 0.26, 0.24, 0.0]: stages.append(NeonKinds.shield_crack_stage(part))
	check(stages == [0, 0, 1, 1, 2, 2, 3, 3], "plate crack stages at 75 / 50 / 25%% of the plate's own health (%s)" % [stages])

	# --- Batch 3: a comet's trail stops where it dies ---
	var cs := fresh()
	var comet: Dictionary = cs.spawn_enemy(Vector2(200, 200), 20)
	comet.velocity = Vector2(300, 0); comet.speed = 300.0
	for i in 30: cs.tick(1.0 / 30.0, Vector2.ZERO, Vector2(900, 600), false)
	var died_at: Vector2 = comet.pos
	var before_death: int = cs.trails.size()
	cs.Effects.damage(cs, comet, float(comet.hp) + 1.0, false)
	cs.tick(1.0 / 30.0, Vector2.ZERO, Vector2(900, 600), false)
	var ahead: int = cs.trails.filter(func(p: Dictionary) -> bool: return Vector2(p.pos).x > died_at.x + 1.0).size()
	check(cs.trails.size() <= before_death + 1 and ahead == 0, "a dying comet adds nothing ahead of where it died (%d -> %d, %d ahead)" % [before_death, cs.trails.size(), ahead])
	for i in 10: cs.tick(1.0 / 30.0, Vector2.ZERO, Vector2(900, 600), false)
	check(cs.trails.filter(func(p: Dictionary) -> bool: return int(p.owner) == int(comet.id) and Vector2(p.pos).x > died_at.x + 1.0).is_empty(), "nothing extends it afterwards")

	# --- Batch 4: same-target stacks and their mark ---
	var fs := fresh()
	fs.stats.focus_fire = 10.0; fs.stats.focus_rate = 5.0
	var a := {"id": 501, "kind": 0, "hp": 50.0, "max_hp": 50.0, "pos": Vector2(500, 300), "radius": 12.0}
	var b := {"id": 502, "kind": 0, "hp": 50.0, "max_hp": 50.0, "pos": Vector2(560, 300), "radius": 12.0}
	fs.enemies.append(a); fs.enemies.append(b)
	for i in 7: fs.Synergy.focus_hit(fs, {"launch_angle": 0.0}, a)
	check(int(fs.focus_id) == 501 and int(fs.focus_stacks) == 5, "consecutive main-gun hits stack up to 5 on one enemy")
	check(is_equal_approx(fs.Synergy.focus_rate_factor(fs), 1.25), "연속 타격 가속: +5%% fire rate per stack (%.2f)" % fs.Synergy.focus_rate_factor(fs))
	fs.Synergy.focus_hit(fs, {"launch_angle": 0.0, "drone": true}, b)
	fs.Synergy.focus_hit(fs, {"pierce": 0}, b) # a fragment (no launch_angle)
	check(int(fs.focus_id) == 501 and int(fs.focus_stacks) == 5, "drone shots and fragments never move the mark")
	var piercing := {"launch_angle": 0.0}
	fs.Synergy.focus_hit(fs, piercing, a)
	fs.Synergy.focus_hit(fs, piercing, b)
	check(int(fs.focus_id) == 501, "the later victims of a piercing shot do not move the mark")
	fs.Synergy.focus_hit(fs, {"launch_angle": 0.0}, b)
	check(int(fs.focus_id) == 502 and int(fs.focus_stacks) == 0, "a counting hit on another enemy moves the mark at zero stacks")
	b.hp = 0.0
	fs.Synergy.focus_cleanup(fs)
	check(int(fs.focus_id) == 0 and int(fs.focus_stacks) == 0 and is_equal_approx(fs.Synergy.focus_rate_factor(fs), 1.0), "the mark leaves a dead enemy")
	var CardLinesScript: GDScript = load("res://scripts/core/card_lines.gd")
	check(CardLinesScript.line_by_id("focus_rate").get("attr", "") == "무속성", "연속 타격 가속 is a 무속성 line")

	# --- Batch 4: the level-up moment comes before the cards and never chooses ---
	var lr = load("res://scenes/run.tscn").instantiate()
	root.add_child(lr); await process_frame
	lr.state.spawning = false; lr.state.treasure_next = INF
	lr.state.level = 3; lr.state.xp = lr.state.next_xp * 1.5
	lr.state._check_level()
	check(lr.modal_kind == "levelup" and not lr.overlay.visible and lr.levelup_fx.playing(), "a level-up first plays its moment, no cards yet")
	lr._select_card(1)
	check(lr.state.cards.size() == 3, "nothing is chosen during the moment")
	var clock_before: float = lr.state.elapsed
	for i in 10: await physics_frame
	check(lr.state.elapsed > clock_before + 0.1 and lr.modal_kind == "levelup", "the game keeps running while the moment plays (2026-10-21)")
	var frames := 0
	while lr.modal_kind == "levelup" and frames < 120:
		await physics_frame
		frames += 1
	check(lr.modal_kind == "cards" and lr.overlay.visible and frames >= 35 and frames <= 65, "then the cards are dealt after about 0.9 s at 60 Hz (%d frames, 10 already waited)" % frames)
	lr.queue_free()
	await process_frame

	# --- 2026-10-21: the shield bubble is the hitbox while it holds; after it breaks the hull's small circle is ---
	var sb := fresh()
	sb.player = Vector2(640, 400); sb.aim = Vector2.UP; sb.invincible = 0.0
	sb.shield = 20.0; sb.shield_lock = 0.0
	check(is_equal_approx(sb.hit_radius(), sb.BUBBLE_RADIUS * sb.HULL_DRAW) and sb.hit_center().distance_to(sb.player) > 1.0, "with the shield up the hit circle is the drawn bubble")
	var grazing: Vector2 = sb.hit_center() + Vector2(sb.hit_radius() - 6.0, 0.0) # inside the bubble, far outside the hull
	sb.hostile.append({"pos": grazing + Vector2(0, -60), "velocity": Vector2(0, 1200), "radius": 2.0, "damage": 4.0, "age": 0.0})
	sb.Effects.hostile_step(sb, 0.06)
	check(sb.hostile.is_empty() and sb.shield < 20.0 and sb.shield_hit > 0.0, "a shot through the bubble's edge is stopped by the shield (%.1f left)" % sb.shield)
	sb.shield = 0.0; sb.shield_lock = 5.0; sb.invincible = 0.0
	check(is_equal_approx(sb.hit_radius(), sb.HULL_HIT) and sb.hit_center() == sb.player, "once it breaks the hull's circle takes over")
	var hp_before: float = sb.hp
	sb.hostile.append({"pos": grazing + Vector2(0, -60), "velocity": Vector2(0, 1200), "radius": 2.0, "damage": 4.0, "age": 0.0})
	sb.Effects.hostile_step(sb, 0.06)
	check(sb.hostile.size() == 1 and sb.hp == hp_before, "the same shot now flies past the hull")

	# --- 2026-10-21: the aim follows the mouse at once; guided shots keep the enemy they were fired at ---
	var gs := fresh()
	gs.stats.homing = 1.0
	gs.player = Vector2(640, 600)
	var left: Dictionary = gs.spawn_enemy(Vector2(400, 250), 0)
	var right: Dictionary = gs.spawn_enemy(Vector2(880, 250), 0)
	for e: Dictionary in [left, right]: e.speed = 0.0; e.velocity = Vector2.ZERO; e.hp = 1.0e6; e.max_hp = 1.0e6
	gs.tick(1.0 / 60.0, Vector2.ZERO, left.pos, true)
	var guided: Array = gs.bullets.filter(func(b: Dictionary) -> bool: return int(b.get("target_id", 0)) == int(left.id))
	check(not guided.is_empty(), "shots go out guided to the enemy under the mouse")
	gs.tick(1.0 / 60.0, Vector2.ZERO, right.pos, false)
	check(gs.target_id == int(right.id) and guided.all(func(b: Dictionary) -> bool: return int(b.target_id) == int(left.id)), "the aim moves to the other enemy at once, the guided shots in the air stay on theirs")
	var high: Dictionary = gs.spawn_enemy(Vector2(640, 40), 0)
	high.speed = 0.0; high.velocity = Vector2.ZERO
	gs.tick(1.0 / 60.0, Vector2.ZERO, high.pos, false)
	check(gs.target_id == int(high.id), "an enemy in the top band, under the score, can be aimed at as soon as it shows")

	# --- 2026-10-22: manual fire with aim assist ---
	var mf := fresh()
	mf.player = Vector2(640, 600); mf.fire_mode = "manual"; mf.aim_assist = true
	var rock: Dictionary = mf.spawn_enemy(Vector2(640, 300), 0)
	rock.speed = 0.0; rock.velocity = Vector2.ZERO; rock.hp = 1.0e6; rock.max_hp = 1.0e6
	var near_cursor: Vector2 = Vector2(rock.pos) + Vector2(float(rock.radius) * 1.18 + 50.0, 0)
	mf.tick(1.0 / 60.0, Vector2.ZERO, near_cursor, false)
	check(mf.target_id == int(rock.id) and mf.bullets.is_empty(), "manual: the enemy near the cursor is aimed at (assist), nothing fires without the button")
	mf.tick(1.0 / 60.0, Vector2.ZERO, near_cursor, true)
	check(not mf.bullets.is_empty(), "holding the button fires")
	mf.aim_assist = false
	mf.tick(1.0 / 60.0, Vector2.ZERO, near_cursor, false)
	check(mf.target_id == 0, "without assist the cursor must be on the enemy")
	mf.tick(1.0 / 60.0, Vector2.ZERO, Vector2(rock.pos), false)
	check(mf.target_id == int(rock.id), "on the enemy it is aimed at and outlined")
	mf.bullets.clear(); mf.fire_timer = 0.0
	mf.tick(1.0 / 60.0, Vector2.ZERO, Vector2(900, 600), true)
	check(not mf.bullets.is_empty() and Vector2(mf.bullets[0].velocity).x > 0.0, "with nothing pointed at, the shots fly at the cursor")

	# --- 2026-10-22: each ship's gun and trait (ShipKits) ---
	var ti := fresh()
	ti.apply_ship("titan"); ti.player = Vector2(640, 600)
	var dummy: Dictionary = ti.spawn_enemy(Vector2(640, 300), 0)
	dummy.speed = 0.0; dummy.velocity = Vector2.ZERO; dummy.hp = 1.0e6; dummy.max_hp = 1.0e6
	ti.bullets.clear(); ti.fire_timer = 0.0
	ti.tick(1.0 / 60.0, Vector2.ZERO, dummy.pos, true)
	check(ti.bullets.size() >= 5 and is_equal_approx(float(ti.bullets[0].radius), 7.5) and not (ti.bullets[0].get("falloff", []) as Array).is_empty(), "타이탄: a shotgun of 5+ big pellets whose damage falls with distance (no range limit since 2026-10-23) (%d)" % ti.bullets.size())
	check(is_equal_approx(ti.ShipKits.contact_taken_factor(ti), 0.4) and ti.ShipKits.ram_damage(ti) > 25.0, "타이탄: rams for 6x attack and takes 40% contact damage")
	var pi := fresh()
	pi.apply_ship("piercer"); pi.player = Vector2(640, 600)
	var dummy2: Dictionary = pi.spawn_enemy(Vector2(640, 100), 0)
	dummy2.speed = 0.0; dummy2.velocity = Vector2.ZERO; dummy2.hp = 1.0e6; dummy2.max_hp = 1.0e6
	pi.bullets.clear(); pi.fire_timer = 0.0
	pi.tick(1.0 / 60.0, Vector2.ZERO, dummy2.pos, true)
	var lance: Dictionary = pi.bullets[0]
	var slow: float = Vector2(lance.velocity).length()
	for i in 20: pi.tick(1.0 / 60.0, Vector2.ZERO, dummy2.pos, false)
	check(Vector2(lance.velocity).length() > slow * 2.0, "피어서: the lance starts slow and speeds up (%.0f -> %.0f)" % [slow, Vector2(lance.velocity).length()])
	var sw := fresh()
	sw.apply_ship("swift"); sw.stamina = 10.0
	sw.ShipKits.on_kill(sw, {"kind": 0})
	check(is_equal_approx(sw.stamina, 14.0), "스위프트: a kill gives 4 stamina")

	# --- 2026-10-22: the dash gimmicks hurt a ship that does not dash through them ---
	for dash_through: bool in [false, true]:
		var g := fresh()
		var boss: Dictionary = g.BossFlow.begin(g, 13)
		g.boss_intro = 0.0
		g.player = Vector2(640, 400); g.invincible = 0.0; g.shield = 0.0; g.shield_lock = 99.0
		g.BossMoves._closing_ring(g, boss, 1)
		var start_hp: float = g.hp
		for i in 90:
			if dash_through: g.dash_time = 0.2
			g.BossMoves._advance_dash_gimmicks(g, 1.0 / 60.0)
		check((g.hp < start_hp) != dash_through, "수렴 고리: %s" % ("dashing the whole time: untouched" if dash_through else "staying put: hit"))

	print("VISUAL_FIXES_1020 checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
