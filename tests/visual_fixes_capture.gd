extends SceneTree
## Stills for docs/ai/CLAUDE_VISUAL_FIXES_20261020.md (no GIFs). Start off screen and hidden:
##   godot --path . --no-window --resolution 1920x1080 --audio-driver Dummy --disable-vsync -s tests/visual_fixes_capture.gd -- <mode>
## mode "contours": every kind in KINDS aimed at (green contour) at two moments of its animation ->
## validation/20261021-vf-contour-<kind>-<n>.png. Other modes are added per batch below.

## Every kind the codex lists (the outline sheet the user asked for, 2026-10-21).
const KINDS := [0, 1, 2, 4, 5, 6, 7, 8, 9, 10, 12, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 13, 14]

func _initialize() -> void: call_deferred("capture")

func capture() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var arguments := OS.get_cmdline_user_args()
	var mode := String(arguments[0]) if arguments.size() > 0 else "contours"
	match mode:
		"contours": await contours()
		"field": await field()
		"codex": await codex()
		"measure": await measure()
		"batch3": await batch3()
		"batch4": await batch4()
		"fix1021": await fix1021()
		"b1021": await b1021()
		"b1022": await b1022()
		"ice": await ice()
		"aim": await aim_probe()
		"tail": await tail()
		"panel": await panel_shots()
		"a1022": await a1022()
		"freeze": await freeze_shots()
		"shieldstrip": await shield_strip()
		"lightpause": await light_pause_shot()
		"shipselect": await ship_select_shot()
		"rewind": await rewind_shots()
		"fortress": await fortress_shots()
		"perkgauge": await perk_gauge_shot()
		"ultfx": await ult_fx_shots()
		"shots": await ship_shots()
		"split": await split_shots()
		"stars": await star_shots()
		"cometdeath": await comet_death_shots()
		"deaths": await death_shots()
	print("VF_CAPTURE_DONE ", mode)
	quit()

## 2026-10-21 batch: the 성간 파쇄자's core in both phases, the shield bubble at full / half / low with shots striking it and
## its break, the engine flames and trail while moving, a dash under way and the stamina gauge just after it.
func b1022() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	var boss: Dictionary = s.BossFlow.begin(s, 13)
	s.boss_intro = 0.0
	if run.boss_banner != null: run.boss_banner.visible = false
	boss.pos = Vector2(640, 330); boss.age = 10.0; boss.screen_time = 5.0; boss.speed = 0.0; boss.attack = 99.0
	for frame in 30:
		s.invincible = 1.0; boss.pos = Vector2(640, 330); boss.attack = 99.0
		s.advance_frame(1.0 / 30.0, Vector2.ZERO, boss.pos, false)
		await process_frame
	await shoot("c-crusher-1")
	boss.phase = 2; boss.phase_flash = 0.0
	for frame in 20:
		s.invincible = 1.0; boss.pos = Vector2(640, 330); boss.attack = 99.0
		s.advance_frame(1.0 / 30.0, Vector2.ZERO, boss.pos, false)
		await process_frame
	await shoot("c-crusher-2")
	run.queue_free()
	await process_frame
	# The shield at three levels, shots striking it, the ship moving right (flames, trail).
	for level: float in [1.0, 0.5, 0.2]:
		run = await fresh_run()
		s = run.state
		s.player = Vector2(560, 420)
		for frame in 24:
			s.shield = s.stat("shield") * level
			s.invincible = 0.0 if frame > 12 else 1.0
			if frame == 16:
				var at: Vector2 = s.hit_center() + Vector2(110, -70)
				s.hostile.append({"pos": at, "velocity": at.direction_to(s.player) * 900.0, "radius": 5.0, "damage": 0.001, "age": 0.0})
			s.advance_frame(1.0 / 30.0, Vector2(1, 0) if frame < 12 else Vector2.ZERO, Vector2(900, 200), false)
			s.aim = Vector2(1, -1).normalized()
			run._update_hud()
			await process_frame
		await shoot("c-shield-%d" % roundi(level * 100))
		run.queue_free()
		await process_frame
	# The break.
	run = await fresh_run()
	s = run.state
	s.player = Vector2(560, 420)
	s.shield = 1.0; s.invincible = 0.0
	s.hurt(5.0)
	for frame in 5:
		s.advance_frame(1.0 / 30.0, Vector2.ZERO, Vector2(900, 200), false)
		await process_frame
	await shoot("c-shield-break")
	run.queue_free()
	await process_frame
	# Moving with the shield down: flames and trail; then a dash and the gauge right after it.
	run = await fresh_run()
	s = run.state
	s.player = Vector2(400, 420)
	s.shield = 0.0; s.shield_lock = 99.0
	for frame in 14:
		s.advance_frame(1.0 / 30.0, Vector2(1, -0.4).normalized(), Vector2(900, 200), false)
		run._update_hud()
		await process_frame
	await shoot("c-move")
	s.try_dash(Vector2(1, 0), Vector2(900, 420))
	for frame in 4:
		s.advance_frame(1.0 / 60.0, Vector2(1, 0), Vector2(900, 420), false)
		run._update_hud()
		await process_frame
	await shoot("c-dash")
	run.queue_free()
	await process_frame

## A cold zone opening and open, with enemies of several kinds inside it wearing ice that fits their bodies (2026-10-21).
func ice() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	var spots := [[0, Vector2(560, 300)], [2, Vector2(700, 330)], [6, Vector2(620, 420)], [16, Vector2(330, 330)], [9, Vector2(950, 330)], [21, Vector2(1000, 520)]]
	var made: Array = []
	for spot: Array in spots:
		var e: Dictionary = s.spawn_enemy(spot[1], int(spot[0]))
		e.speed = 0.0; e.velocity = Vector2.ZERO
		made.append(e)
	s.fields.append({"pos": Vector2(630, 360), "radius": 170.0, "power": 0.5, "life": 30.0, "age": 0.0})
	made[3].frozen = 30.0; made[4].frozen = 30.0; made[5].frozen = 30.0
	for frame in 40:
		s.invincible = 1.0
		for i in made.size(): made[i].pos = spots[i][1]; made[i].attack = 99.0
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(1200, 700), false)
		await process_frame
		if frame == 6: await shoot("ice-open")
	await shoot("ice")
	run.queue_free()
	await process_frame

## How many frames the aimed target takes to follow the mouse in the real run scene (mouse moved by input events, not the OS cursor).
func aim_probe() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	var a: Dictionary = s.spawn_enemy(Vector2(400, 300), 2)
	var b: Dictionary = s.spawn_enemy(Vector2(880, 300), 2)
	for e: Dictionary in [a, b]: e.speed = 0.0; e.velocity = Vector2.ZERO; e.hp = 1.0e6; e.max_hp = 1.0e6
	run.set_physics_process(true)
	for frame in 120: await physics_frame # the camera settles first
	var screen_k: float = float(DisplayServer.window_get_size().x) / 1280.0
	print("AIM_PROBE canvas=%s window=%s" % [str(root.canvas_transform), str(DisplayServer.window_get_size())])
	for target: Dictionary in [a, b, a]:
		var motion := InputEventMouseMotion.new()
		motion.position = Vector2(target.pos) * screen_k
		motion.global_position = motion.position
		root.push_input(motion)
		var frames := 0
		while s.target_id != int(target.id) and frames < 300:
			s.invincible = 1.0; a.pos = Vector2(400, 300); b.pos = Vector2(880, 300)
			await physics_frame
			frames += 1
			if frames <= 3 or frames % 10 == 0: print("AIM_PROBE   f=%d mouse=%s target=%d" % [frames, str(run.get_global_mouse_position()), s.target_id])
		print("AIM_PROBE target=%d frames=%d mouse=%s mode=%s" % [int(target.id), frames, str(run.get_global_mouse_position()), s.target_mode])
	run.queue_free()
	await process_frame

## A comet crossing the field (its trail's old end), and the ship moving and turning with its engine trail and a dash (2026-10-21).
func tail() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	var comet: Dictionary = s.spawn_enemy(Vector2(150, 160), 20)
	comet.pos = Vector2(150, 160); comet.velocity = Vector2(260, 70)
	comet.hp = 1.0e6; comet.max_hp = 1.0e6
	s.player = Vector2(300, 560)
	for frame in 150:
		s.invincible = 1.0
		var step := Vector2(1, 0) if frame < 60 else Vector2(0, -1)
		s.advance_frame(1.0 / 60.0, step if frame < 120 else Vector2.ZERO, Vector2(640, 100) + Vector2(sin(frame * 0.1) * 300.0, 0), false)
		if frame == 125: s.try_dash(Vector2(1, 0), Vector2(900, 500))
		await process_frame
		await process_frame
		if frame in [100, 132]: await shoot("tail-%d" % frame)
		if frame == 136: s.Effects.damage(s, comet, 2.0e6, false)
		if frame == 146: await shoot("tail-dead")
	run.queue_free()
	await process_frame

## The pause tab with the damage record (소환 opened), a card page with its attribute badge, the meteor tab filtered (2026-10-21).
func panel_shots() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	var rock: Dictionary = s.spawn_enemy(Vector2(500, 300), 2)
	rock.hp = 1.0e9; rock.max_hp = 1.0e9
	for pair: Array in [["main", 48210.0], ["orbit", 9120.0], ["drone", 15400.0], ["seeker", 3300.0], ["incendiary", 22100.0], ["missile", 8800.0], ["fire_blast", 4100.0], ["chain", 12700.0], ["ult", 30500.0], ["buff_explosion", 1800.0]]:
		s.Effects.hit(s, String(pair[0]), rock, float(pair[1]))
	run._show_panel(1 - 1)
	await process_frame
	var report: Control = run.modal_column.find_child("DamageReport", true, false)
	report.toggle("소환")
	report.toggle("화염")
	for i in 4: await process_frame
	await shoot("panel-pause")
	run._show_panel(3)
	for i in 3: await process_frame
	var book: Control = run.panel.book
	book.search.text = "자가"; book._apply_filter()
	for i in 4: await process_frame
	await shoot("panel-card")
	book.search.text = "화염"; book._apply_filter()
	for i in 4: await process_frame
	await shoot("panel-search")
	# 2026-10-24: the odds tab, the stats tab and the 고급 frame counter.
	root.get_node("App").fps_mode = "advanced"
	run._show_panel(6)
	for i in 40: await process_frame
	await shoot("panel-odds")
	run._show_panel(1)
	for i in 4: await process_frame
	await shoot("panel-stats")
	run._show_panel(4)
	for i in 3: await process_frame
	run.panel.book.filter.select(2); run.panel.book._apply_filter()
	for i in 6: await process_frame
	await shoot("panel-meteors")
	run.queue_free()
	await process_frame

## Bundle A (2026-10-22): the new void mine, the sharper chain dash, fire on bodies, the calmer feeding black hole.
func a1022() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	var spots := [[16, Vector2(250, 260)], [16, Vector2(420, 260)], [5, Vector2(640, 250)], [4, Vector2(860, 250)], [15, Vector2(1060, 300)], [0, Vector2(300, 500)], [2, Vector2(520, 500)], [8, Vector2(760, 500)], [16, Vector2(980, 520)]]
	var made: Array = []
	for spot: Array in spots:
		var e: Dictionary = s.spawn_enemy(spot[1], int(spot[0]))
		e.speed = 0.0; e.velocity = Vector2(1, 0.2); e.hp = 1.0e6; e.max_hp = 1.0e6
		made.append(e)
	for frame in 50:
		s.invincible = 1.0
		for i in made.size():
			made[i].pos = spots[i][1]; made[i].attack = 99.0
			if i >= 5: made[i].burn_time = 3.0; made[i].burn = 1.0
		if frame % 3 == 0: s.fire_bullet(Vector2(1060, 300) + Vector2(150, 60), Vector2.LEFT, 1.0)
		s.advance_frame(1.0 / 30.0, Vector2.ZERO, Vector2(640, 250), false)
		await process_frame
	await shoot("a1022")
	run.queue_free()
	await process_frame

## 절대영도: two stills 0.5 s apart while it holds; everything but the ship must match (2026-10-22).
func freeze_shots() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	for spot: Array in [[15, Vector2(400, 300)], [16, Vector2(640, 250)], [20, Vector2(860, 300)], [4, Vector2(1000, 450)]]:
		var e: Dictionary = s.spawn_enemy(spot[1], int(spot[0]))
		e.hp = 1.0e6; e.max_hp = 1.0e6
	for frame in 40:
		s.invincible = 1.0
		s.advance_frame(1.0 / 30.0, Vector2.ZERO, Vector2(640, 250), false)
		await process_frame
	s.ult_freeze = 5.0
	for n in 2:
		for frame in 15:
			s.invincible = 1.0
			s.advance_frame(1.0 / 30.0, Vector2.ZERO, Vector2(640, 250), false)
			await process_frame
		await shoot("freeze-%d" % n)
	run.queue_free()
	await process_frame

## The ship shield at 100/80/60/40/20/5% and its break at two moments (2026-10-22).
func shield_strip() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	s.player = Vector2(640, 420); s.aim = Vector2.UP
	for level: float in [1.0, 0.8, 0.6, 0.4, 0.2, 0.05]:
		for frame in 40:
			s.shield = s.stat("shield") * level; s.shield_lock = 0.0
			s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 100), false)
			s.aim = Vector2.UP
			await process_frame
		await shoot("shield-%d" % roundi(level * 100))
	s.invincible = 0.0
	s.hurt(9999.0)
	for frame in 30:
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 100), false)
		await process_frame
		if frame in [6, 20]: await shoot("shield-break-%d" % frame)
	run.queue_free()
	await process_frame

func light_pause_shot() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	for spot in [Vector2(400, 300), Vector2(700, 260), Vector2(900, 420)]: s.spawn_enemy(spot, 2)
	for frame in 20:
		s.advance_frame(1.0 / 30.0, Vector2.ZERO, Vector2(700, 260), false)
		await process_frame
	run._on_pause_button()
	await create_timer(0.5).timeout
	await shoot("light-pause")
	run.queue_free()
	await process_frame

## The ship selection with the DPS row and the comparison card of a hovered stat (2026-10-22).
func ship_select_shot() -> void:
	var picker: Control = load("res://scripts/ui/ship_select.gd").new()
	root.add_child(picker)
	picker.setup(root.get_node("App").source_catalog, OS.get_environment("VF_SHIP") if OS.get_environment("VF_SHIP") != "" else "titan")
	for i in 90: await physics_frame # the test zone fires at its dummy
	picker.stat_rows.hovered = 2
	picker.stat_rows.queue_redraw()
	for i in 3: await process_frame
	await shoot("ship-select")
	picker.queue_free()
	await process_frame

## 오리온 역행: flying a curve for 5 s, then the rewind half way and the arrival among enemies (2026-10-22).
func rewind_shots() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	use_ship(s, "orion")
	s.player = Vector2(300, 560)
	for frame in 300:
		s.invincible = 1.0
		var heading := Vector2.from_angle(-0.4 + float(frame) * 0.012)
		s.tick(1.0 / 60.0, heading, Vector2(900, 200), false)
		if frame % 10 == 0: await process_frame
	for spot in [Vector2(320, 520), Vector2(250, 600), Vector2(380, 610)]:
		var e: Dictionary = s.spawn_enemy(spot, 2); e.speed = 0.0; e.velocity = Vector2.ZERO
	s.Ultimates.activate(s, "orion")
	for frame in 18:
		s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(900, 200), false)
		await process_frame
	await shoot("rewind-mid")
	for frame in 22:
		s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(900, 200), false)
		await process_frame
	await shoot("rewind-arrive")
	run.queue_free()
	await process_frame

## 철벽 요새 at 0 / 30 / 60 / 100 / 150% (2026-10-22).
func fortress_shots() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	use_ship(s, "titan")
	s.player = Vector2(640, 400)
	s.Ultimates.activate(s, "titan")
	await create_timer(1.4).timeout # the cast flash fades
	for level: float in [0.0, 0.3, 0.6, 1.0, 1.5]:
		s.ult_absorbed = s.max_hp * level; s.ult_fortress = 5.0
		for frame in 8:
			if run.modal_kind != "": run._resume()
			s.paused = false
			s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 100), false)
			await process_frame
		await shoot("fortress-%d" % roundi(level * 100))
	run.queue_free()
	await process_frame

func perk_gauge_shot() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	s.perk_tier = 1; s.perks["perk_dash"] = true; s.owned["perk_dash"] = 1
	s.perk_gauge = 150.0 * 0.62
	run.perk_panel.set_expanded(true)
	for i in 4:
		run._update_hud()
		await process_frame
	await shoot("perk-gauge")
	run.queue_free()
	await process_frame

## 2026-10-22 batch 3: the void mine, the storm bolt, the void burst and echo, the freeze icing everything, the flare's deep red fire.
func ult_fx_shots() -> void:
	for id: String in ["splitter", "piercer", "swift", "flare"]:
		var run := await fresh_run()
		var s: RefCounted = run.state
		use_ship(s, id)
		var spots := [[16, Vector2(330, 280)], [0, Vector2(560, 300)], [2, Vector2(780, 260)], [6, Vector2(980, 330)], [16, Vector2(700, 470)]]
		for spot: Array in spots:
			var e: Dictionary = s.spawn_enemy(spot[1], int(spot[0])); e.speed = 0.0; e.velocity = Vector2.ZERO; e.attack = 99.0
			if id != "piercer": e.hp = 1.0e6; e.max_hp = 1.0e6
		s.player = Vector2(640, 380)
		s.Ultimates.activate(s, id)
		var frames: int = int({"splitter": 8, "piercer": 200, "swift": 20, "flare": 40}[id])
		for frame in frames:
			s.invincible = 1.0
			if run.modal_kind != "": run._resume()
			s.paused = false
			s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 100), false)
			await process_frame
		await shoot("ultfx-" + id)
		run.queue_free()
		await process_frame

## Each ship's gun firing at a dummy (2026-10-22).
func ship_shots() -> void:
	for id: String in ["orion", "flare", "splitter", "titan", "swift", "piercer"]:
		var run := await fresh_run()
		var s: RefCounted = run.state
		use_ship(s, id)
		s.player = Vector2(640, 600)
		var dummy: Dictionary = s.spawn_enemy(Vector2(640, 180), 2)
		dummy.speed = 0.0; dummy.velocity = Vector2.ZERO; dummy.hp = 1.0e7; dummy.max_hp = 1.0e7
		for frame in 40:
			s.invincible = 1.0; dummy.pos = Vector2(640, 180)
			if run.modal_kind != "": run._resume()
			s.paused = false
			s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 180), true)
			await process_frame
		await shoot("shots-" + id)
		run.queue_free()
		await process_frame

func comet_death_shots() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	s.player = Vector2(640, 650)
	var comet: Dictionary = s.spawn_enemy(Vector2(200, 200), 20)
	comet.pos = Vector2(200, 200); comet.velocity = Vector2(300, 80); comet.hp = 1.0e6; comet.max_hp = 1.0e6
	for frame in 90:
		s.invincible = 1.0
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 100), false)
		await process_frame
	var at: Vector2 = comet.pos
	print("COMET_AT ", at)
	s.Effects.damage(s, comet, 2.0e6, false)
	for frame in 40:
		s.invincible = 1.0
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 100), false)
		await process_frame
		if frame in [1, 5, 12, 25]: await shoot("comet-death-%d" % frame)
	run.queue_free()
	await process_frame

## Every meteor's death burst at one moment (2026-10-22).
func death_shots() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	var kinds := [0, 1, 2, 4, 5, 6, 8, 9, 15, 16, 17, 18, 20, 21, 22, 23, 24, 10]
	var made: Array = []
	for i in kinds.size():
		var e: Dictionary = s.spawn_enemy(Vector2(140 + (i % 6) * 200, 190 + (i / 6) * 180), int(kinds[i]))
		e.speed = 0.0; e.velocity = Vector2.ZERO; e.attack = 99.0
		e.pos = Vector2(140 + (i % 6) * 200, 190 + (i / 6) * 180)
		made.append(e)
	for frame in 3:
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 100), false)
		await process_frame
	for e: Dictionary in made: e.hp = 0.0
	s.invincible = 99.0
	for frame in 14:
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 100), false)
		await process_frame
	await shoot("deaths")
	run.queue_free()
	await process_frame

## Switches the ship of a run already made: its id and its rules (P3-01 moved each ship's rules into its module, so the id alone
## no longer changes the gun, the trait or the ultimate).
func use_ship(s: RefCounted, id: String) -> void:
	s.ship_id = id
	s.ship_module = s.ShipModules.make(s, id)

func fresh_run() -> Node:
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	run.set_physics_process(false)
	var s: RefCounted = run.state
	s.spawning = false; s.treasure_next = INF
	s.player = Vector2(640, 640)
	s.max_hp = 1.0e6; s.hp = 1.0e6
	for i in 3: await process_frame
	if run.modal_kind != "": run._resume()
	return run

func shoot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://validation/20261021-vf-%s.png" % name))

func contours() -> void:
	for kind: int in KINDS:
		var run := await fresh_run()
		var s: RefCounted = run.state
		var e: Dictionary
		if kind in [13, 14]:
			if kind == 14: s.mid_boss_spawned = true
			e = s.BossFlow.begin(s, kind)
			s.boss_intro = 0.0
			if run.boss_banner != null: run.boss_banner.visible = false
			e.age = 10.0; e.screen_time = 5.0; e.attack = 99.0
			e.hp = e.max_hp * 0.4 # shows the shield's crack stage too
		else:
			e = s.spawn_enemy(Vector2(640, 360), kind)
		e.pos = Vector2(640, 340); e.speed = 0.0
		e.velocity = Vector2(30, 10) if kind in [4, 5, 15] else Vector2.ZERO
		for n in 2:
			for frame in 18 + 25 * n:
				s.invincible = 1.0
				e.pos = Vector2(640, 340); e.attack = 99.0
				if kind == 15 and n == 1 and frame % 3 == 0: s.fire_bullet(e.pos + Vector2(160, -40), Vector2.UP, 1.0) # shots for it to feed on
				s.advance_frame(1.0 / 30.0, Vector2.ZERO, e.pos, false)
				run._update_hud()
				await process_frame
			await shoot("contour-%d-%d" % [kind, n])
		run.queue_free()
		await process_frame

## The field: ordinary and special meteors with their names and health bars, the HUD (XP track).
func field() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	var spots := [[0, Vector2(250, 250)], [1, Vector2(450, 250)], [2, Vector2(680, 250)], [12, Vector2(920, 250)], [16, Vector2(250, 470)], [25, Vector2(470, 470)], [8, Vector2(700, 470)], [23, Vector2(930, 470)]]
	var made: Array = []
	for spot: Array in spots:
		var e: Dictionary = s.spawn_enemy(spot[1], int(spot[0]))
		e.speed = 0.0; e.velocity = Vector2.ZERO
		made.append(e)
	for i in made.size():
		var e: Dictionary = made[i]
		if i % 2 == 0: e.hp = e.max_hp * 0.55 # half of them hit
	s.xp = s.next_xp * 0.45
	for frame in 20:
		s.invincible = 1.0
		for i in made.size(): made[i].pos = spots[i][1]
		s.advance_frame(1.0 / 30.0, Vector2.ZERO, Vector2(700, 470), false)
		run._update_hud()
		await process_frame
	await shoot("field")
	run.queue_free()
	await process_frame

## Every meteor's codex picture, laid out in a grid, at three moments of its animation.
func codex() -> void:
	var Preview: GDScript = load("res://scripts/ui/meteor_preview.gd")
	var catalog: Dictionary = root.get_node("App").source_catalog
	var holder := Control.new()
	holder.size = Vector2(1280, 720)
	var back := ColorRect.new(); back.color = Color(0.1, 0.1, 0.12); back.size = Vector2(1280, 720)
	holder.add_child(back)
	root.add_child(holder)
	var kinds: Array = load("res://scripts/ui/codex_data.gd").order(catalog.meteors) # what the codex really lists
	for i in kinds.size():
		var preview: Control = Preview.new()
		holder.add_child(preview)
		preview.position = Vector2(8 + (i % 9) * 140, 8 + (i / 9) * 140) - Vector2(35, 35)
		preview.scale = Vector2(0.62, 0.62)
		preview.show_kind(int(kinds[i]), catalog)
	for moment in 3:
		for frame in 40 + 25 * moment: await process_frame
		await shoot("codex-%d" % moment)

## Each codex picture over 4 s of its animation, 16 frames, saved at full viewport resolution to
## validation/vf_measure/<kind>-<n>.png for tests/vf_preview_bounds.py (the widest drawn extent).
func measure() -> void:
	var Preview: GDScript = load("res://scripts/ui/meteor_preview.gd")
	var catalog: Dictionary = root.get_node("App").source_catalog
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://validation/vf_measure"))
	for meteor: Dictionary in catalog.meteors:
		var kind := int(meteor.id)
		var preview: Control = Preview.new()
		root.add_child(preview)
		preview.show_kind(kind, catalog)
		preview.stage.scale *= 0.5 # measured at half size, so nothing is cut off; the analyser doubles it
		for n in 16:
			for frame in 15: await process_frame
			await RenderingServer.frame_post_draw
			preview.viewport.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://validation/vf_measure/%d-%d.png" % [kind, n]))
		preview.queue_free()
		await process_frame

## Companions and drone shots, chain lightning, a comet that has just died, the cutter's trail and
## the buff pictures of the codex.
func batch3() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	s.stats.drone = 3.0; s.stats.orbit = 2.0; s.stats.gravity = 1.0; s.stats.chain = 3.0; s.stats.shots = 1.0
	s.player = Vector2(640, 560)
	var pack: Array = []
	for at: Vector2 in [Vector2(560, 260), Vector2(640, 230), Vector2(720, 270), Vector2(610, 330), Vector2(700, 340)]:
		var e: Dictionary = s.spawn_enemy(at, 2)
		e.speed = 0.0; e.velocity = Vector2.ZERO; e.max_hp = 1.0e5; e.hp = 1.0e5
		pack.append(e)
	var comet: Dictionary = s.spawn_enemy(Vector2(120, 140), 20)
	comet.velocity = Vector2(260, 40); comet.speed = 260.0
	for frame in 50:
		s.invincible = 1.0
		for i in pack.size(): pack[i].pos = [Vector2(560, 260), Vector2(640, 230), Vector2(720, 270), Vector2(610, 330), Vector2(700, 340)][i]
		s.advance_frame(1.0 / 30.0, Vector2.ZERO, Vector2(640, 230), true)
		run._update_hud()
		await process_frame
	s.Effects.damage(s, comet, float(comet.hp) + 1.0, false)
	for frame in 8:
		s.invincible = 1.0
		s.advance_frame(1.0 / 30.0, Vector2.ZERO, Vector2(640, 230), true)
		run._update_hud()
		await process_frame
	await shoot("batch3-field")
	run.queue_free()
	await process_frame
	run = await fresh_run()
	s = run.state
	var cutter: Dictionary = s.spawn_enemy(Vector2(200, 300), 26)
	for frame in 75:
		s.invincible = 1.0
		s.advance_frame(1.0 / 30.0, Vector2.ZERO, Vector2(900, 600), false)
		await process_frame
		if frame % 25 == 24: await shoot("batch3-cutter-%d" % (frame / 25))
	run.queue_free()
	await process_frame
	var BuffPreview: GDScript = load("res://scripts/ui/buff_preview.gd")
	var Icons: GDScript = load("res://scripts/ui/icons.gd")
	var holder := Control.new()
	holder.size = Vector2(1280, 720)
	var back := ColorRect.new(); back.color = Color(0.1, 0.1, 0.12); back.size = Vector2(1280, 720)
	holder.add_child(back)
	root.add_child(holder)
	var kinds: Array = Icons.BUFF_NAMES.keys()
	for i in kinds.size():
		var preview: Control = BuffPreview.new()
		preview.kind = kinds[i]
		preview.position = Vector2(10 + (i % 6) * 212, 10 + (i / 6) * 212)
		holder.add_child(preview)
	for frame in 20: await process_frame
	await shoot("batch3-buffs")
	holder.queue_free()

## The level-up moment, the same-target mark at full stacks, experience gems of every grade, the
## pointer over the dealt cards, and the codex with its new perk entries.
func batch4() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	s.stats.focus_fire = 10.0; s.stats.focus_rate = 5.0
	s.player = Vector2(640, 520)
	var foe: Dictionary = s.spawn_enemy(Vector2(640, 260), 2)
	foe.speed = 0.0; foe.velocity = Vector2.ZERO; foe.max_hp = 1.0e6; foe.hp = 1.0e6
	for i in 6: s.Synergy.focus_hit(s, {"launch_angle": 0.0}, foe)
	var values := [5, 12, 25, 50, 100, 200, 400]
	for i in values.size():
		s.gems.append({"pos": Vector2(330 + i * 100, 400), "value": values[i], "velocity": Vector2.ZERO, "attract": 0.0})
	run.set_physics_process(true)
	for frame in 12:
		s.invincible = 1.0
		foe.pos = Vector2(640, 260)
		for i in values.size(): s.gems[i].pos = Vector2(330 + i * 100, 400)
		await process_frame
	await shoot("batch4-mark-gems")
	s.xp = s.next_xp * 1.2
	s._check_level()
	for frame in 18: await physics_frame
	await shoot("batch4-levelup")
	for frame in 60: await physics_frame
	await shoot("batch4-cards")
	var Info: GDScript = load("res://scripts/ui/info_panel.gd")
	run._show_panel(Info.CARDS)
	await process_frame
	var book = run.panel.book
	var perk_at := -1
	var line_at := -1
	for i in book.entries.size():
		if book.entries[i].has("perk") and perk_at < 0: perk_at = i
		if book.entries[i].has("line") and String(book.entries[i].line.id) == "focus_rate": line_at = i
	print("VF codex entries=", book.entries.size(), " perk_at=", perk_at, " line_at=", line_at)
	book.select(perk_at)
	await process_frame
	await process_frame
	await shoot("batch4-codex-perk")
	book.select(line_at)
	await process_frame
	await process_frame
	await shoot("batch4-codex-line")
	run.queue_free()
	await process_frame

## 2026-10-21 fixes: a comet flying with its trail, the ultimate gauge the moment it fills and a while
## after, the health bar with its black gaps.
func fix1021() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	s.max_hp = 260.0; s.hp = 215.0
	var comet: Dictionary = s.spawn_enemy(Vector2(150, 200), 20)
	comet.velocity = Vector2(240, 60); comet.speed = 240.0
	for frame in 45:
		s.invincible = 1.0
		s.advance_frame(1.0 / 30.0, Vector2.ZERO, Vector2(900, 600), false)
		run._update_hud()
		await process_frame
	await shoot("fix-comet")
	s.ult_charge = s.Ultimates.MAX
	run._update_hud()
	for frame in 8: await process_frame
	await shoot("fix-ult-burst")
	for frame in 50:
		run._update_hud()
		await process_frame
	await shoot("fix-ult-ready")
	run.queue_free()
	await process_frame

## 2026-10-21 batch B: the ship screen, the field (shield, bars, a cut maximum, mine, cutter, armoured
## rock), the final boss's evolution and evolved form with #23 and #13's cover, and a boss's death.
func b1021() -> void:
	var ShipSelect: GDScript = load("res://scripts/ui/ship_select.gd")
	var picker: Control = ShipSelect.new()
	root.add_child(picker)
	picker.setup(root.get_node("App").source_catalog, "splitter")
	for i in 6: await process_frame
	await shoot("b-ships")
	picker.queue_free()
	await process_frame
	var run := await fresh_run()
	var s: RefCounted = run.state
	s.player = Vector2(640, 560); s.shield = 20.0
	var spots := [[16, Vector2(260, 260)], [26, Vector2(980, 300)], [2, Vector2(640, 250)], [0, Vector2(420, 400)]]
	var made: Array = []
	for spot: Array in spots:
		var e: Dictionary = s.spawn_enemy(spot[1], int(spot[0]))
		e.speed = 0.0; e.velocity = Vector2.ZERO
		made.append(e)
	made[2].max_hp = 600.0; made[2].hp = 380.0; made[2].ult_origin = 857.0; made[2].ult_cut = 0.3
	made[3].boss_summoned = true; made[3].max_hp = 1000.0; made[3].hp = 700.0
	for frame in 30:
		s.invincible = 1.0
		for i in made.size(): made[i].pos = spots[i][1]
		s.advance_frame(1.0 / 30.0, Vector2.ZERO, Vector2(640, 250), false)
		run._update_hud()
		await process_frame
	await shoot("b-field")
	run.queue_free()
	await process_frame
	# The evolution, on the run's own clock (camera included).
	run = await fresh_run()
	s = run.state
	s.mid_boss_spawned = true
	var boss: Dictionary = s.BossFlow.begin(s, 14)
	s.boss_intro = 0.0
	if run.boss_banner != null: run.boss_banner.visible = false
	boss.pos = Vector2(640, 300); boss.age = 10.0; boss.screen_time = 5.0; boss.speed = 0.0
	run.set_physics_process(true)
	for frame in 20:
		s.invincible = 1.0; s.hp = s.max_hp
		await physics_frame
	boss.hp = 0.0
	var marks := {12: "b-evolve-1", 70: "b-evolve-2", 130: "b-evolve-3", 200: "b-evolve-4", 300: "b-evolved"}
	for frame in 301:
		s.invincible = 1.0; s.hp = s.max_hp
		if run.modal_kind != "": run._resume()
		await physics_frame
		if marks.has(frame): await shoot(marks[frame])
	boss.speed = 0.0
	s.BossMoves.begin(s, boss, 23)
	for frame in 75:
		s.invincible = 1.0; s.hp = s.max_hp
		await physics_frame
		if frame == 74: await shoot("b-slash")
	s.BossMoves.finish(s, boss)
	s.boss_slashes.clear()
	s.BossMoves.begin(s, boss, 13)
	for frame in 110:
		s.invincible = 1.0; s.hp = s.max_hp
		await physics_frame
	await shoot("b-cover")
	run.queue_free()
	await process_frame
	# A boss's death.
	run = await fresh_run()
	s = run.state
	var mid: Dictionary = s.BossFlow.begin(s, 13)
	s.boss_intro = 0.0
	if run.boss_banner != null: run.boss_banner.visible = false
	mid.pos = Vector2(640, 320); mid.age = 10.0; mid.screen_time = 5.0; mid.speed = 0.0
	run.set_physics_process(true)
	for frame in 10: await physics_frame
	s.Effects.damage(s, mid, float(mid.hp) + 1.0, false)
	for frame in 150:
		s.invincible = 1.0; s.hp = s.max_hp
		if run.modal_kind != "": run._resume()
		await physics_frame
		if frame in [20, 60, 110]: await shoot("b-death-%d" % frame)
	run.queue_free()
	await process_frame


## 굴절 분열's pieces beside the lance (2026-10-24), frozen mid-flight.
func split_shots() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	s.apply_ship("piercer")
	s.start_upgrade = "su_piercer_refract"
	s.fire_bullet(Vector2(560, 420), Vector2.RIGHT, 10.0)
	var lance: Dictionary = s.bullets[s.bullets.size() - 1]
	lance.velocity = Vector2(600, 0)
	for k in 2:
		var piece: Dictionary = lance.duplicate(true)
		piece.split = true
		piece.radius = float(lance.radius) * 0.55
		piece.pos = Vector2(700, 380 + 80 * k)
		piece.velocity = Vector2(500, -120 + 240 * k)
		s.bullets.append(piece)
	run.state.paused = true
	for i in 4: await process_frame
	await shoot("split")

## 유성우 falling on a crowd (2026-10-24), mid-fall and at the strike.
func star_shots() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	for i in 10:
		var e: Dictionary = s.spawn_enemy(Vector2(700 + (i % 4) * 45, 260 + (i / 4) * 50), 0)
		e.speed = 0.0; e.hp = 1.0e9; e.max_hp = 1.0e9
	s.Effects.meteor(s, 6)
	for i in 22:
		s.Effects.step_falling_stars(s, 1.0 / 60.0); s.elapsed += 1.0 / 60.0
		await process_frame
	await shoot("stars-fall")
	for i in 22:
		s.Effects.step_falling_stars(s, 1.0 / 60.0); s.elapsed += 1.0 / 60.0
		await process_frame
	await shoot("stars-hit")
