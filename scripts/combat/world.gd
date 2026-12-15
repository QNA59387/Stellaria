extends Node2D
## Phase-one render adapter; full Arcade meteor silhouettes arrive in phase three.
var state: RefCounted
var flashes: Array[Dictionary] = []
var chest_textures: Array[Texture2D] = []
var skill_flashes: Array[Dictionary] = []
var ice_flashes: Array[Dictionary] = [] # ICE_FX kinds, capped at ICE_FLASH_CAP apart from skill_flashes
var boss_fx: Array[Dictionary] = [] # the staged death of a boss
var _shake_power := 0.0
var _shake_left := 0.0
var _shake_total := 0.1
const Effects = preload("res://scripts/combat/card_effects.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
var UI_FONT: Font = Fonts.ui_bold()
const HitNumbers = preload("res://scripts/ui/hit_numbers.gd")
const Icons = preload("res://scripts/ui/icons.gd")
const Visuals = preload("res://scripts/ui/visuals.gd")
const MeteorShapes = preload("res://scripts/ui/meteor_shapes.gd")
const NeonGem = preload("res://scripts/ui/neon_gem.gd")
const NeonCut = preload("res://scripts/ui/neon_cut.gd")
const EnemyBars = preload("res://scripts/ui/enemy_bars.gd")
const NeonSpecials = preload("res://scripts/ui/neon_specials.gd")
const NeonKinds = preload("res://scripts/ui/neon_kinds.gd")
# Ordinary meteor kinds and their size class: 1 소형, 0 일반, 2 대형.
const ORDINARY_CLASS := {1: "small", 0: "medium", 2: "large"}
## Name colours of the ordinary meteors (their crystal colours, lightened in the label).
const ORDINARY_NAME_COLOUR := {1: Color(0.55, 0.95, 1.0), 0: Color(1.0, 0.62, 0.86), 2: Color(0.78, 0.62, 1.0)}
## An amplified meteor (증폭 aura) is violet all over: its crystal, rim, sparks and the flash when it is empowered.
## Red remains reserved for danger and damage telegraphs (2026-10-30 user request).
const BUFFED := Color("a855f7")
const BUFFED_PALETTE := [Color("1c0734"), Color("d8a4ff")]
## Infection is intentionally much darker than ordinary violet effects: a near-black
## plum body, blue-black shadow faces and a restrained purple rim.
const INFECTED := Color("430769")
const INFECTED_PALETTE := [Color("020107"), Color("190329")]
## Backdrop picture in assets/theme/ (without extension); see _build_backdrop.
const BACKGROUND_NAME := "background"
# Fast special meteors drawn as comets (pale body, magenta rim, long tail): 혜성, 절단자.
const COMET_KINDS := [20, 26]
const NeonBullet = preload("res://scripts/ui/neon_bullet.gd")
const BossPatternView = preload("res://scripts/ui/boss_pattern_view.gd")
const RiftView = preload("res://scripts/ui/rift_view.gd")
const CompanionArt = preload("res://scripts/ui/companion_art.gd")
const ShipArt = preload("res://scripts/ui/ship_art.gd")
const ShipShots = preload("res://scripts/ui/ship_shots.gd")
const MeteorDeaths = preload("res://scripts/ui/meteor_deaths.gd")
## Which of the five hostile-bullet looks of neon_bullet.gd the game uses (0 shard, 1 orb, 2 ring, 3 star, 4 dart).
const BULLET_STYLE := 2
## Drawn size of a hostile bullet relative to its hitbox radius (user asked for it a little smaller, 2026-10-15).
const BULLET_SCALE := 0.8
## Length of the flash where a shot lands, in seconds.
const IMPACT_TIME := 0.10
## How long a hit meteor stays white (it fades over the last part).
const FLASH_TIME := 0.24
## User decision 2026-10-14: meteors, ship, crystals and shots are drawn somewhat larger.
## Hitboxes are unchanged; the carved outline averages about 0.85 of the shape, so at this
## scale the drawn rock stays close to the collision circle.
const DRAW_SCALE := 1.18
# Bright spots of this frame for the additive pass: [position, radius, colour].
var glows: Array = []
## Front edges of the neon crystals, drawn again wide and soft in the additive glow pass.
var neon_lines := NeonGem.empty_glow()
var glow_layer: Node2D
var number_layer: Node2D
## Meteor names gathered while the world draws, then drawn together on their own layer (2026-10-29 optimisation: text drawn
## between the bodies broke the draw batches, one draw call per name piece). Each entry: [top-left, TextLine, colour].
var name_layer: Node2D
var _names: Array = []
var contour_layer: Node2D
## The contours to draw this frame: [edges, colour, pulse].
var contours: Array = []
## The drawn body of each chilled enemy this frame (id -> its crystal polygons), so its ice fits the body (2026-10-21).
var ice_shapes: Dictionary = {}
var hit_numbers := HitNumbers.new()
var full_hit_numbers := false # the game guide shows a shield hit's whole damage
var number_font: Font
var glow_back_layer: Node2D
# Behind this node's own drawing: all meteor bodies of the frame as one mesh (with the weak
# rock light shader) and their outline and highlight lines. The backdrop is a fixed picture on its own
# CanvasLayer below the world. Warnings, shots and the ship are drawn by this node above them.
var rock_layer: Node2D
var edge_layer: Node2D
var lite_layer: Node2D # quality 3: the plain bodies, behind the coats and the ice (review 2026-12-12)
var rock_mesh := MeteorShapes.empty_mesh()
var backdrop_layer: CanvasLayer
## Comparison switch for the debug scene: false shows the plain meteor design.
var star_light := true
## The codex shows a single meteor in a small viewport with this world: no names, no screen-wide tints.
var preview := false
# Recent hits: the flash itself and, per meteor id, the time its rim stays brighter.
var impacts: Array[Dictionary] = []
var hit_glow: Dictionary = {}
## Comets that have just died: id -> {pos, since}; their last head fades out (see _draw).
var comet_ghosts: Dictionary = {}
var _rewind_ghost_since := -1.0 # when Orion's rewind afterimage began to form (2026-10-28)
## The ship's recent engine positions for its short flame trail: {pos, aim, age} (user request 2026-10-21).
var engine_trail: Array[Dictionary] = []
const ENGINE_TRAIL_TIME := 0.5
## Dash starts still on screen: {pos, dir, life}; `_dash_seen` spots a new dash by its timer jumping up.
var dash_bursts: Array[Dictionary] = []
var _dash_seen := 0.0
var _last_comet_heads: Dictionary = {}
var _last_comet_motion: Dictionary = {}
const BUFF_COLORS := {"luck":Color("97ff8b"),"explosion":Color("ff7048"),"repair":Color("52f497"),"phase":Color("b385ff"),"rapid":Color("48e6e7"),"triple":Color("ffbd47"),"pierce":Color("68b5ff"),"overcharge":Color("ff5ca5"),"absorb":Color("be82ff")}
const COLORS := [Color("b4c3d5"), Color("5ae597"), Color("479fff"), Color("b373ff"), Color("ff8f37"), Color("ff5f46"), Color("a1fff9"), Color("b4c3d5"), Color("5ae597"), Color("ff64c0"), Color("b373ff"), Color("ffbd47"), Color("ff5d82")]

func bind(run_state: RefCounted) -> void:
	state = run_state
	# Performance O4 (2026-10-22): lines are drawn without their own antialiasing (it built extra geometry for every line on the
	# CPU); the viewport smooths all 2D edges with 4x MSAA on the GPU instead.
	if is_inside_tree(): get_viewport().msaa_2d = Viewport.MSAA_DISABLED # 2D MSAA does nothing in the Compatibility renderer (Godot warns); removed 2026-10-23
	for tier: String in ["common", "uncommon", "rare", "epic", "legendary", "mythic", "divine"]:
		chest_textures.append(load("res://assets/ui/chests/chest_%s.png" % tier))
	# Tier 7 uses the source chest_special.png once the editor has imported it;
	# until then the divine chest is drawn with the special rarity tint.
	var special_path := "res://assets/ui/chests/chest_special.png"
	chest_textures.append(load(special_path) if ResourceLoader.exists(special_path) else chest_textures[6])
	_build_backdrop()
	if is_inside_tree(): RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	rock_layer = _shader_layer("Rocks", "res://shaders/rocklight.gdshader", _draw_rocks)
	edge_layer = _shader_layer("Edges", "", _draw_edges)
	lite_layer = _shader_layer("LiteBodies", "", _draw_lite_layer)
	# Additive pass above the world for the few things that bloom (rims, flashes, comets).
	glow_layer = Node2D.new()
	glow_layer.name = "Glow"
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow_layer.material = additive
	glow_layer.draw.connect(_draw_glow)
	add_child(glow_layer)
	# Additive pass behind the world's own drawing: flames sit behind the crystals they leave.
	glow_back_layer = Node2D.new()
	glow_back_layer.name = "GlowBack"
	glow_back_layer.show_behind_parent = true
	glow_back_layer.material = additive
	glow_back_layer.draw.connect(func() -> void: NeonGem.draw_glow_back(glow_back_layer, neon_lines))
	add_child(glow_back_layer)
	# The aimed enemy's contour above the additive glow, so a bright body or aura cannot wash it out
	# (user report 2026-10-21: 증폭 and 절단자).
	contour_layer = Node2D.new()
	contour_layer.name = "Contours"
	contour_layer.z_index = 30
	contour_layer.draw.connect(_draw_contours)
	add_child(contour_layer)
	# Damage indicators sit on top of everything, above the additive glow.
	number_font = Visuals.number_font(UI_FONT)
	name_layer = Node2D.new()
	name_layer.name = "Names"
	name_layer.draw.connect(func() -> void:
		var item := name_layer.get_canvas_item()
		for entry: Array in _names: (entry[1] as TextLine).draw_outline(item, entry[0], 4, Color(0.02, 0.01, 0.06, 0.88))
		for entry: Array in _names: (entry[1] as TextLine).draw(item, entry[0], entry[2]))
	add_child(name_layer)
	number_layer = Node2D.new()
	number_layer.name = "HitNumbers"
	number_layer.z_index = 40
	number_layer.draw.connect(func() -> void:
		var perf_t := Time.get_ticks_usec() if perf_on else 0
		hit_numbers.draw(number_layer, number_font)
		if perf_on: _perf_add("numbers", perf_t))
	add_child(number_layer)
	_connect_state_signals()

## Test-zone resets retain the background, shaders, textures and drawing layers.
func reset_preview(run_state: RefCounted) -> void:
	if state != null:
		for signal_name: String in ["damaged", "feedback", "shake", "effect"]:
			for connection: Dictionary in state.get_signal_connection_list(signal_name):
				var callback: Callable = connection.callable
				if callback.get_object() == self: state.disconnect(signal_name, callback)
	for entry: Dictionary in _bodies.values():
		var node: Node = entry.get("node")
		if is_instance_valid(node):
			node.get_parent().remove_child(node)
			node.queue_free()
	for key: String in ["flashes", "skill_flashes", "boss_fx", "glows", "contours", "ice_shapes", "impacts", "hit_glow", "comet_ghosts", "engine_trail", "dash_bursts", "_last_comet_heads", "_last_comet_motion", "_fire_recs", "_bar_recs", "_bodies", "_bodies_seen", "_coat_cache", "_frozen_looks", "ice_flashes", "_bar_queue", "_status_marks"]:
		get(key).clear()
	_meteor_names.clear()
	hit_numbers = HitNumbers.new()
	rock_mesh = MeteorShapes.empty_mesh()
	neon_lines = NeonGem.empty_glow()
	_shake_power = 0.0
	_shake_left = 0.0
	_dash_seen = 0.0
	_shield_break = 0.0
	_shield_was_up = false
	_shield_shown = 1.0
	_flame_show = 0.0
	_rec = null
	_execute_at = 0.0
	_frozen_at = -1.0
	_xp_pops_seen = 0
	xp_pop_life = 0.0
	state = run_state
	_connect_state_signals()
	queue_redraw()

func _connect_state_signals() -> void:
	state.damaged.connect(func(at: Vector2, amount: float, tag: String, id: int, lethal: bool) -> void:
		var record := hit_numbers.add(at + Vector2(0, -float(state.enemy_radius(id)) - 6.0), amount, tag, id, lethal)
		if tag == "crit" and not record.is_empty(): _add_impact(at))
	# In play a shield hit shows what the shield lost (30 of a 999 hit on a shield of 30); the game guide shows the whole hit.
	state.player_hurt.connect(func(at: Vector2, amount: float, on_shield: bool, absorbed: float) -> void:
		hit_numbers.add(at + Vector2(0, -34.0), amount if full_hit_numbers and on_shield else absorbed, "player_shield" if on_shield else "player_hp", -2, false))
	state.feedback.connect(func(kind: String, at: Vector2) -> void:
		if kind == "hit_enemy":
			_add_impact(at)
			return
		for flash: Dictionary in flashes:
			if flash.kind == kind and flash.life > 0.30 and flash.pos.distance_squared_to(at) < 144: return
		flashes.append({"kind": kind, "pos": at, "life": 0.45})
		if flashes.size() > 80: flashes.pop_front())
	state.shake.connect(func(strength: float, duration: float) -> void:
		if strength >= _shake_power * (_shake_left / maxf(0.01, _shake_total)):
			_shake_power = strength
			_shake_left = duration
			_shake_total = duration)
	state.effect.connect(func(kind: String, at: Vector2, to: Vector2, radius: float) -> void:
		if kind == "boss_death":
			# Keep a copy of the falling body: it stays on screen, shaking and cracking with light, until
			# it bursts (user request 2026-10-21: a real kill animation).
			var body: Dictionary = state.last_dead_boss.duplicate(true) if not state.last_dead_boss.is_empty() and Vector2(state.last_dead_boss.pos).distance_to(at) < 2.0 else {}
			boss_fx.append({"pos": at, "radius": radius, "age": 0.0, "body": body})
			return
		if ICE_FX.has(kind):
			ice_flashes.append({"kind": kind, "pos": at, "to": to, "radius": radius, "life": float(ICE_FX[kind])})
			if ice_flashes.size() > ICE_FLASH_CAP: ice_flashes.pop_front()
			return
		for flash: Dictionary in skill_flashes:
			if kind != "meteor_death" and flash.kind == kind and flash.life > 0.32 and flash.pos.distance_squared_to(at) < 576 and flash.to.distance_squared_to(to) < 576 and absf(flash.radius-radius) < 8: return
		skill_flashes.append({"kind":kind,"pos":at,"to":to,"radius":radius,"life":0.9 if kind == "enemy_explosion" else 1.2 if kind == "ultimate" else 0.8 if kind == "rewind_arrive" else 0.9 if kind == "void_burst" else 0.55 if kind == "ult_bolt" else 0.6 if kind == "meteor_death" else 1.1 if kind == "buff_cast" else 1.0 if kind == "enemy_buff" else 0.9 if kind == "ult_refund" else 0.4 if kind == "refract_split" else 0.6 if kind == "star_impact" else 0.7 if kind in ["hack_on", "hack_off"] else 0.8 if kind == "hack_burst" else 1.2 if kind == "revive_burst" else 0.5})
		if skill_flashes.size() > 48: skill_flashes.pop_front())

## Automatic quality for weak computers (user request 2026-10-22: school PCs with integrated graphics must run smoothly).
## The frame time is averaged over two seconds; above 20 ms (under ~50 fps) the quality steps down, below 11 ms for eight seconds
## it steps back up. 0 full; 1 no MSAA, bodies and coats cached from 8 enemies; 2 also one glow pass and the plain coat look;
## 3 also the whole game drawn at 1280 x 720 and scaled up.
var quality := 0
## Parts left undrawn to measure what they cost (bench scripts only): "hazards", "overlay", "bars", "status".
var bench_skip: Array = []
var quality_auto := true # the perf probe turns it off to measure a fixed level
var _quality_time := 0.0
var _quality_frames := 0
var _quality_calm := 0.0
const QUALITY_SLOW := 0.0185 # just over a 60 Hz frame (16.7 ms)
const QUALITY_FAST := 0.011

func _watch_quality(dt: float) -> void:
	_quality_time += dt
	_quality_frames += 1
	# 2026-10-23 (20 fps on a school laptop in the late game): judged every second instead of every two, and a very slow second
	# (under ~33 fps) drops two levels at once, so a heavy boss fight reaches the light levels in 1-2 s instead of 8.
	if _quality_time < 1.0: return
	var average := _quality_time / float(_quality_frames)
	_quality_time = 0.0
	_quality_frames = 0
	if average > QUALITY_SLOW and quality < 3:
		_set_quality(quality + (2 if average > 0.030 else 1))
		_quality_calm = 0.0
	elif average < QUALITY_FAST and quality > 0:
		_quality_calm += 1.0
		if _quality_calm >= 10.0:
			_set_quality(quality - 1)
			_quality_calm = 0.0
	else:
		_quality_calm = 0.0

func _set_quality(level: int) -> void:
	quality = clampi(level, 0, 3)
	if is_inside_tree():
		get_viewport().msaa_2d = Viewport.MSAA_DISABLED # 2D MSAA does nothing in the Compatibility renderer (Godot warns); removed 2026-10-23
		# From level 2 (was 3): the whole game is drawn at its 1280 x 720 design size and scaled up -- the surest saving on integrated
		# graphics (a 1920 x 1080 window has 2.25x the pixels to fill).
		get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if quality >= 2 else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	NeonGem.low_glow = quality >= 2

## Leaving the run: menus are drawn sharp again.
func _exit_tree() -> void:
	if recorder != null:
		recorder.finish(state)
		var cloud_report: Dictionary = recorder.cloud_payload(state)
		var path: String = recorder.save()
		if path != "":
			App.last_perf_report = path
			print("PERF_REPORT ", path)
			# Runs under a minute (quick tests, a start and quit) are kept locally only (2026-10-29).
			if not cloud_report.is_empty() and float(cloud_report.duration) >= 60.0: App.queue_performance_report(cloud_report)
		recorder = null
	if quality >= 2: get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS

## The diagnosis under the FPS counter (2026-10-23): while it is on, the world times its drawing and publishes a summary twice a second.
var _diag_wait := 0.0
var _diag_frames := 0
var _diag_time := 0.0
const PerfRecorder = preload("res://scripts/meta/perf_recorder.gd")
var recorder: RefCounted # the play-through profiler while 성능 기록 is on (saved when the run ends)
var _diag_logic := 0.0 # ms of game logic summed over the frames of one report
func _publish_diagnosis(dt: float) -> void:
	perf_on = App.show_fps or App.fps_mode == "advanced" or App.perf_record
	if App.perf_record and recorder == null: recorder = PerfRecorder.new()
	if recorder != null and dt * 1000.0 > PerfRecorder.SPIKE_MS: recorder.spike(self, dt * 1000.0)
	_diag_time += dt
	if not perf_on:
		App.perf_text = ""
		App.perf_info = {}
		return
	_diag_frames += 1
	# The simulation's own time (TIME_PROCESS is the whole frame's, rendering included).
	_diag_logic += float(state.logic_usec) / 1000.0
	state.logic_usec = 0
	_diag_wait -= dt
	if _diag_wait > 0.0: return
	var run := get_parent()
	if run != null and run.has_method("drain_perf_sections"):
		var run_sections: Dictionary = run.drain_perf_sections()
		for key: String in run_sections:
			perf[key] = float(perf.get(key, 0.0)) + float(run_sections[key])
	var n := float(maxi(1, _diag_frames))
	var ms := func(key: String) -> float: return float(perf.get(key, 0.0)) / 1000.0 / n
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	var draws := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var engine_monitors := {
		"process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"physics_ms": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		"static_memory": Performance.get_monitor(Performance.MEMORY_STATIC),
		"static_memory_peak": Performance.get_monitor(Performance.MEMORY_STATIC_MAX),
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"resources": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"orphan_nodes": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"render_objects": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"render_primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"draw_calls": draws,
	}
	App.perf_text = "품질 %d (%s)  적 %d  탄 %d\n그리기 %.1fms  운석 %.1f  빛 %.1f  보스 %.1f\nGPU %.1fms  드로우콜 %d" % [quality, App.GRAPHICS_NAMES.get(App.graphics, "자동"), state.enemies.size(), state.hostile.size(), ms.call("world"), ms.call("body"), ms.call("glow"), ms.call("boss_hazards") + ms.call("boss_overlay"), gpu, int(draws)]
	# The frame budget (2026-10-24): 1 s / the frame cap (or the screen's rate), split into game logic, the drawing passes, the time the
	# GPU needs beyond the CPU's work, and what is left over. CPU and GPU work side by side, so the GPU counts only where it is longer.
	var rate: float = float(Engine.max_fps) if Engine.max_fps > 0 else maxf(30.0, DisplayServer.screen_get_refresh_rate())
	var budget := 1000.0 / rate
	var logic := _diag_logic / n
	_diag_logic = 0.0
	var body: float = ms.call("body")
	var glow: float = ms.call("glow")
	var boss: float = ms.call("boss_hazards") + ms.call("boss_overlay")
	var other_draw: float = maxf(0.0, ms.call("world") - body - glow - boss)
	var cpu: float = logic + body + glow + boss + other_draw
	var parts: Array = [
		["게임 계산", logic, Color(0.35, 0.65, 1.0)], ["운석 그리기", body, Color(0.75, 0.5, 1.0)], ["빛 효과", glow, Color(1.0, 0.85, 0.35)],
		["보스 그리기", boss, Color(1.0, 0.45, 0.5)], ["기타 그리기", other_draw, Color(0.45, 0.85, 0.8)], ["GPU 대기", maxf(0.0, gpu - cpu), Color(1.0, 0.55, 0.2)]]
	var used := 0.0
	for part: Array in parts:
		part[1] = 100.0 * float(part[1]) / budget
		used += float(part[1])
	# Over budget: the parts are shown as shares of the whole frame (they add up to 100) and nothing is left over.
	if used > 100.0:
		for part: Array in parts: part[1] = float(part[1]) * 100.0 / used
	parts = parts.filter(func(part: Array) -> bool: return float(part[1]) >= 0.5)
	parts.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) > float(b[1]))
	parts.append(["여유", maxf(0.0, 100.0 - used), Color(0.32, 0.36, 0.42)])
	App.perf_info = {"quality": quality, "enemies": state.enemies.size(), "shots": state.hostile.size(), "draws": int(draws), "gpu": gpu, "parts": parts}
	if recorder != null:
		var sections := {}
		for key: String in perf:
			if key in PerfRecorder.COUNTERS: continue
			sections[key] = snappedf(float(perf[key]) / 1000.0 / n, 0.01)
		recorder.window(self, sections, logic, gpu, int(draws), n / maxf(0.001, _diag_time), _diag_time * 1000.0 / n, engine_monitors)
	_diag_time = 0.0
	perf = {}
	_diag_frames = 0
	_diag_wait = 0.5

func _process(dt: float) -> void:
	if state == null: return
	var process_from := Time.get_ticks_usec() if perf_on or App.perf_record or App.show_fps or App.fps_mode == "advanced" else 0
	_publish_diagnosis(dt)
	if state.xp_pops > _xp_pops_seen:
		_xp_pops_seen = state.xp_pops
		xp_pop_life = 0.22
	xp_pop_life = maxf(0.0, xp_pop_life - dt)
	# The player's graphics setting: fixed high or low, or automatic.
	match App.graphics:
		"high": if quality_auto and quality != 0: _set_quality(0)
		"low": if quality_auto and quality != 3: _set_quality(3)
		_: if quality_auto: _watch_quality(dt)
	# Screen shake: the whole world jolts (the HUD does not).
	_shake_left = maxf(0.0, _shake_left - dt)
	if _shake_left > 0.0:
		var ease_out: float = _shake_left / _shake_total
		position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake_power * ease_out
	else:
		position = Vector2.ZERO
		_shake_power = 0.0
	for hazard: Dictionary in state.boss_hazards:
		if float(hazard.age) >= float(hazard.delay) and not bool(hazard.get("shaken", false)):
			hazard["shaken"] = true
			state.shake.emit(3.5, 0.25)
	for fx_index in range(boss_fx.size() - 1, -1, -1):
		var fx: Dictionary = boss_fx[fx_index]
		fx.age = float(fx.age) + dt
		if fx.age > state.BossFlow.DEATH_BODY + 1.8: boss_fx.remove_at(fx_index)
	state.ship_scale = App.ship_scale # the shield bubble the rules use is the one drawn
	# The shield's look follows what is left over about 0.3 s; the moment it breaks starts the falling-apart look.
	var shield_part: float = clampf(float(state.shield) / maxf(1.0, float(state.stat("shield"))), 0.0, 1.0)
	_shield_shown = move_toward(_shield_shown, shield_part, dt * 3.3)
	var up: bool = state.shield_up()
	if up:
		_shield_break_at = state.shield_draw_center(); _shield_break_r = state.shield_draw_radius() # breaks at the drawn size
	elif _shield_was_up:
		_shield_break = 0.6; _shield_shown = 0.0
	_shield_was_up = up
	_shield_break = maxf(0.0, _shield_break - dt)
	if not state.paused and state.cards.is_empty() and not state.over:
		for point: Dictionary in engine_trail: point.age = float(point.age) + dt
		while not engine_trail.is_empty() and float(engine_trail[0].age) > ENGINE_TRAIL_TIME: engine_trail.pop_front()
		if not engine_trail.is_empty() and Vector2(engine_trail[engine_trail.size() - 1].pos).distance_to(state.player) > 80.0: engine_trail.clear() # a jump
		# At most 60 points a second (2026-10-29 optimisation): at 140 FPS a point every frame made the trail 70 points long.
		# A newer frame inside the same 1/60 s moves the newest point instead.
		if not state.dying:
			if not engine_trail.is_empty() and float(engine_trail[engine_trail.size() - 1].age) < 1.0 / 60.0 and engine_trail.size() > 1:
				engine_trail[engine_trail.size() - 1].pos = Vector2(state.player); engine_trail[engine_trail.size() - 1].aim = Vector2(state.aim)
			else: engine_trail.append({"pos": Vector2(state.player), "aim": Vector2(state.aim), "age": 0.0})
		for burst_index in range(dash_bursts.size() - 1, -1, -1):
			var burst: Dictionary = dash_bursts[burst_index]
			burst.life = float(burst.life) - dt
			if float(burst.life) <= 0.0: dash_bursts.remove_at(burst_index)
	if float(state.dash_time) > _dash_seen + 0.001:
		dash_bursts.append({"pos": Vector2(state.player) - Vector2(state.dash_dir) * 6.0, "dir": Vector2(state.dash_dir), "life": 0.45})
	_dash_seen = float(state.dash_time)
	# Explosions, flashes and damage numbers finish playing while the game is paused or a card is picked (user request 2026-10-23:
	# a big number stood frozen over the cards).
	if true:
		for flash_index in range(flashes.size() - 1, -1, -1):
			var flash: Dictionary = flashes[flash_index]
			flash.life -= dt
			if flash.life <= 0: flashes.remove_at(flash_index)
		for flash_index in range(skill_flashes.size() - 1, -1, -1):
			var flash: Dictionary = skill_flashes[flash_index]
			flash.life -= dt
			if flash.life <= 0: skill_flashes.remove_at(flash_index)
		for flash_index in range(ice_flashes.size() - 1, -1, -1):
			var flash: Dictionary = ice_flashes[flash_index]
			flash.life -= dt
			if flash.life <= 0: ice_flashes.remove_at(flash_index)
		for hit_index in range(impacts.size() - 1, -1, -1):
			var hit: Dictionary = impacts[hit_index]
			hit.life -= dt
			if hit.life <= 0: impacts.remove_at(hit_index)
		for id: int in hit_glow.keys():
			hit_glow[id] -= dt
			if hit_glow[id] <= 0: hit_glow.erase(id)
	hit_numbers.step(dt)
	queue_redraw()
	if number_layer != null: number_layer.queue_redraw()
	if name_layer != null: name_layer.queue_redraw()
	if glow_layer != null: glow_layer.queue_redraw()
	if contour_layer != null: contour_layer.queue_redraw()
	if glow_back_layer != null: glow_back_layer.queue_redraw()
	if rock_layer != null:
		rock_layer.queue_redraw()
		edge_layer.queue_redraw()
		lite_layer.queue_redraw()
		if rock_layer.material != null: rock_layer.material.set_shader_parameter("light", 1.0 if star_light else 0.0)
	if perf_on and process_from > 0: _perf_add("world_process", process_from)

## The shield bubble. It wears gradually (user request 2026-10-22, before: three fixed looks): `_shield_shown` follows the shield
## left over about 0.3 s, and from it the colour slides cyan -> pale teal -> amber -> red, lattice cells drop out one by one,
## cracks appear one at a time (one per 12% lost, in a fixed order, each growing in from the rim), the flicker grows and below
## 25% the rim breaks into pieces. A blocked shot sends a ripple from where it struck (`shield_hit`, `shield_hit_pos`).
## When it breaks, `_draw_shield_break` lets the pieces fall away over half a second.
var _shield_shown := 1.0
var _shield_was_up := false
var _shield_break := 0.0
var _shield_break_at := Vector2.ZERO
var _shield_break_r := 0.0

static func _shield_tone(part: float) -> Color:
	if part > 0.6: return Color(0.55, 0.95, 0.95).lerp(Color(0.40, 0.86, 1.0), (part - 0.6) / 0.4)
	if part > 0.25: return Color(1.0, 0.66, 0.30).lerp(Color(0.55, 0.95, 0.95), (part - 0.25) / 0.35)
	return Color(1.0, 0.30, 0.22).lerp(Color(1.0, 0.66, 0.30), part / 0.25)

const _HEX := [Vector2(1, 0), Vector2(0.5, 0.8660254), Vector2(-0.5, 0.8660254), Vector2(-1, 0), Vector2(-0.5, -0.8660254), Vector2(0.5, -0.8660254), Vector2(1, 0)]
func _draw_shield(at: Vector2, r: float) -> void:
	var part: float = clampf(_shield_shown, 0.0, 1.0)
	var t: float = float(real_elapsed)
	var tone: Color = _shield_tone(part)
	var wear := 1.0 - part
	var flicker := 1.0 - wear * 0.35 * (0.5 + 0.5 * sin(t * (9.0 + 14.0 * wear))) * (1.0 + absf(sin(t * 23.0)) * wear)
	var stage := 0 if part > 0.66 else (1 if part > 0.33 else 2)
	var hit: float = float(state.shield_hit)
	# The body: rings that grow stronger toward the edge, like light grazing a sphere.
	draw_circle(at, r, Color(tone, 0.05 * flicker))
	for k in 6:
		var u := float(k) / 5.0
		draw_arc(at, r * (0.70 + 0.30 * u), 0.0, TAU, 64, Color(tone, (0.02 + 0.07 * u * u) * flicker), r * 0.07, false)
	# The lattice: hexagon cells, clearer near the rim; each cell has its own point of wear where it goes out.
	var cell := r * 0.22
	var hex_lines := PackedVector2Array()
	var hex_colours := PackedColorArray()
	for row in range(-5, 6):
		for col in range(-5, 6):
			var centre := Vector2(float(col) * cell * 1.5, float(row) * cell * 1.732 + (cell * 0.866 if col % 2 != 0 else 0.0))
			var d := centre.length() / r
			if d > 0.92: continue
			var noise := fposmod(sin(float(row * 37 + col * 101)) * 43758.5453, 1.0)
			var fade_out := clampf((noise - wear * 0.85) / 0.08, 0.0, 1.0)
			if fade_out <= 0.0: continue
			var sweep := clampf(1.0 - absf(fposmod(t * 0.45, 1.6) - 0.3 - (centre.x / r + 1.0) * 0.5) * 5.0, 0.0, 1.0)
			var near_hit := 0.0
			if hit > 0.0: near_hit = hit * clampf(1.0 - (at + centre).distance_to(state.shield_hit_pos) / (r * 0.8), 0.0, 1.0)
			var a := (0.04 + 0.22 * d * d + 0.35 * sweep + 0.8 * near_hit) * flicker * fade_out
			var squeeze := 1.0 - 0.35 * d * d
			var middle := at + centre * (1.0 - 0.12 * d * d)
			var cell_colour := Color(tone.lerp(Color.WHITE, 0.3 + 0.5 * near_hit), a)
			for i in 6:
				hex_lines.append(middle + _HEX[i] * cell * 0.92 * squeeze)
				hex_lines.append(middle + _HEX[i + 1] * cell * 0.92 * squeeze)
				hex_colours.append(cell_colour)
	# Every cell's edges in one batch (2026-10-29 optimisation: one polyline per cell was ~80 draw calls).
	if not hex_lines.is_empty(): draw_multiline_colors(hex_lines, hex_colours, 1.0)
	# Cracks, one per 12% lost, in a fixed order round the bubble; the newest grows in from the rim.
	var cracks := wear / 0.12
	for k in mini(8, ceili(cracks)):
		var grown := clampf(cracks - float(k), 0.0, 1.0)
		var angle := float(k) * 2.39996 + 0.7
		var depth := (0.28 + 0.06 * float(k % 3)) * grown
		var crack := PackedVector2Array([at + Vector2.from_angle(angle) * r])
		for j in 5:
			var u := float(j + 1) / 5.0
			var jag := 0.10 * sin(float(k * 11 + j * 5) * 2.3) * (1.0 + u)
			crack.append(at + Vector2.from_angle(angle + jag) * r * (1.0 - depth * u))
		draw_polyline(crack, Color(tone, 0.25 * flicker), 2.2, false)
		draw_polyline(crack, Color(1.0, 1.0, 1.0, 0.6 * flicker), 0.9, false)
		if grown > 0.6:
			var fork: Vector2 = crack[2]
			draw_line(fork, fork + (fork - at).normalized().rotated(1.2 * signf(sin(float(k) * 1.7) + 0.01)) * -r * 0.16 * (grown - 0.6) / 0.4, Color(1.0, 1.0, 1.0, 0.45 * flicker), 0.8, false)
	# The rim: thinning as it wears; under 25% it comes apart into pieces, more of them missing the lower it gets.
	var rim := Color(tone.lerp(Color.WHITE, 0.35), 0.9 * flicker)
	if part > 0.25:
		draw_arc(at, r, 0.0, TAU, 72, Color(tone, 0.35 * flicker), 3.0 + 2.0 * part, false)
		draw_arc(at, r, 0.0, TAU, 72, rim, 1.1 + 0.8 * part, false)
	else:
		var broken := 1.0 - part / 0.25
		for k in 12:
			var start := float(k) * TAU / 12.0 + 0.08 * sin(t * 4.0 + float(k))
			var noise := fposmod(sin(float(k) * 12.9898) * 43758.5453, 1.0)
			if noise < broken * 0.6: continue
			var on := 0.6 + 0.4 * absf(sin(t * 7.0 + float(k) * 2.7))
			var span := TAU / 12.0 * (0.85 - 0.35 * broken)
			draw_arc(at, r, start, start + span, 8, Color(tone, 0.4 * on), 4.0, false)
			draw_arc(at, r, start, start + span, 8, Color(rim, rim.a * on), 1.3, false)
	# Highlights circling it, like light on glass.
	if stage == 0:
		for k in 2:
			var start := t * 1.4 + float(k) * PI
			draw_arc(at, r * 0.97, start, start + 0.9, 16, Color(1.0, 1.0, 1.0, 0.75), 2.2, false)
		draw_arc(at, r * 0.78, -2.5, -1.7, 12, Color(1.0, 1.0, 1.0, 0.35), 2.0, false)
	glows.append([at, r * 1.25, Color(tone, (0.16 if stage == 0 else 0.10) * flicker + 0.25 * hit)])
	# A blocked shot: a bright flash on the rim where it struck and a ring spreading from there across the bubble.
	if hit > 0.0:
		var from: Vector2 = state.shield_hit_pos
		for wave in 2:
			var spread := maxf(2.0, (1.0 - hit) * r * (1.3 - 0.45 * float(wave)))
			var run := PackedVector2Array()
			for i in 41:
				var point: Vector2 = from + Vector2.from_angle(float(i) * TAU / 40.0) * spread
				if point.distance_to(at) <= r - 1.0: run.append(point)
				elif run.size() > 1:
					draw_polyline(run, Color(tone.lerp(Color.WHITE, 0.6), (0.7 - 0.3 * float(wave)) * hit), 2.0 - 0.8 * float(wave), false)
					run = PackedVector2Array()
				else: run = PackedVector2Array()
			if run.size() > 1: draw_polyline(run, Color(tone.lerp(Color.WHITE, 0.6), (0.7 - 0.3 * float(wave)) * hit), 2.0 - 0.8 * float(wave), false)
		var side: float = (from - at).angle()
		draw_arc(at, r, side - 0.6 * hit, side + 0.6 * hit, 16, Color(1.0, 1.0, 1.0, hit), 3.5, false)
		draw_circle(from, 6.0 * hit, Color(1.0, 1.0, 1.0, 0.9 * hit))
		glows.append([from, r * 0.6, Color(tone.lerp(Color.WHITE, 0.4), 0.55 * hit)])

## 철벽 요새 (user request 2026-10-22): the charge in percent over the ship (stored damage / max health, see Ultimates.fortress_charge)
## and a shell that grows grander with it: one hexagon at the start, a second at 25%, a third at 50%, orbiting sparks from 75%, and
## from 100% a gold, crackling shell with arcs jumping round it; blue turns gold toward 100% and white-gold past it; the number runs
## to 1000%, where it shakes, cycles colour and blazes.
func _draw_fortress(time: float) -> void:
	var charge: float = state.Ultimates.fortress_charge(state)
	var look := minf(charge, 1.5) # the shell and its light stop growing at 150%; past it only the number climbs to 1000%
	var at: Vector2 = state.player
	var tone := Color(0.4, 0.7, 1.0).lerp(Color(1.0, 0.82, 0.35), clampf(charge, 0.0, 1.0)).lerp(Color(1.0, 0.97, 0.85), clampf((charge - 1.0) * 2.0, 0.0, 1.0))
	var rings := 1 + int(charge >= 0.25) + int(charge >= 0.5)
	for k in rings:
		var hexagon := PackedVector2Array()
		var reach := 62.0 + 14.0 * float(k) + 6.0 * look
		for i in 7: hexagon.append(at + Vector2.from_angle(float(i) * TAU / 6.0 + time * (0.8 if k % 2 == 0 else -0.6) + float(k) * 0.3) * reach)
		if k == 0: draw_colored_polygon(hexagon.slice(0, 6), Color(tone, 0.14 + 0.10 * look))
		draw_polyline(hexagon, Color(tone, 0.95 - 0.2 * float(k)), 5.0 - float(k), false)
		draw_polyline(hexagon, Color(1, 1, 1, 0.7), 1.5, false)
	if charge >= 0.75:
		for i in 8:
			var p: Vector2 = at + Vector2.from_angle(time * 2.4 + float(i) * TAU / 8.0) * (96.0 + 6.0 * sin(time * 5.0 + float(i)))
			draw_circle(p, 3.0, Color(tone.lerp(Color.WHITE, 0.5), 0.95))
			glows.append([p, 14.0, Color(tone, 0.5)])
	if charge >= 1.0:
		var tick := int(time / 0.08)
		for k in 3:
			var a0 := float((tick * 5 + k * 11) % 24) / 24.0 * TAU
			var bolt := PackedVector2Array()
			for j in 6:
				var a := a0 + float(j) * 0.12
				bolt.append(at + Vector2.from_angle(a) * (84.0 + 10.0 * sin(float(tick + j * 3 + k) * 2.1)))
			draw_polyline(bolt, Color(1.0, 0.95, 0.7, 0.9), 2.0, false)
		draw_arc(at, 106.0, 0.0, TAU, 64, Color(tone, 0.5 + 0.3 * sin(time * 9.0)), 3.0, false)
	glows.append([at, 110.0 + 50.0 * look, Color(tone, 0.30 + 0.25 * look)])
	# The percentage over the ship, growing toward 1000%.
	var maxed: bool = charge >= float(state.Ultimates.FORTRESS_CAP) - 0.001
	var text := "%d%%" % roundi(charge * 100.0)
	var font: Font = number_font if number_font != null else UI_FONT
	var size_px := 20 + int(14.0 * minf(charge, 10.0) / 10.0 + 8.0 * minf(charge, 1.0)) + (8 if maxed else 0)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var spot := at + Vector2(-width * 0.5, -96.0 - 8.0 * minf(charge, 3.0))
	var colour := tone.lerp(Color.WHITE, 0.3)
	if maxed:
		# 1000% (user request 2026-10-23): the number shakes hard, cycles through hot colours and blazes with light.
		spot += Vector2(randf_range(-4.0, 4.0), randf_range(-4.0, 4.0))
		colour = Color.from_hsv(fposmod(time * 1.6, 1.0), 0.65, 1.0)
		glows.append([spot + Vector2(width * 0.5, -size_px * 0.35), width * 0.9, Color(colour, 0.40)])
		glows.append([at, 170.0, Color(colour, 0.30)])
		draw_string_outline(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 14, Color(colour, 0.35))
	draw_string_outline(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 6, Color(0.02, 0.04, 0.10, 0.9))
	draw_string(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, colour)

## 역행 under way (2026-10-22, Tracer's Recall): the field turns cold blue, the path still to fly back shows as a dotted line of light,
## blue afterimages of the ship are left along the way it has just flown, a clock ring spins backwards round the ship and streaks
## run backward along its motion.
func _draw_rewind() -> void:
	var u: float = 1.0 - float(state.ult_rewind) / state.Ultimates.REWIND_TIME
	var path: Array = state.rewind_path
	_draw_vignette(Color(0.35, 0.6, 1.0, 0.18 * sin(u * PI) + 0.05), 200.0)
	draw_rect(_view_rect(), Color(0.20, 0.35, 0.70, 0.05 * sin(u * PI)))
	if path.size() > 1:
		var eased := 1.0 - pow(1.0 - u, 2.0)
		var at_index := int(eased * float(path.size() - 1))
		# The way still to go.
		for i in range(at_index, path.size() - 1, 2):
			draw_line(path[i], path[i + 1], Color(0.6, 0.85, 1.0, 0.55), 2.0, false)
		draw_circle(path[path.size() - 1], 10.0, Color(0.6, 0.85, 1.0, 0.5))
		draw_arc(path[path.size() - 1], 16.0 + 4.0 * sin(real_elapsed * 10.0), 0.0, TAU, 32, Color(1, 1, 1, 0.8), 2.0, false)
		# Afterimages along the way already flown.
		var style: Dictionary = state.Ships.style_of(state.ship_id)
		for k in 5:
			var i := at_index - (k + 1) * 4
			if i < 0: break
			draw_set_transform(path[i], 0.0, Vector2.ONE * DRAW_SCALE * 1.3)
			Visuals.ship(self, Vector2.ZERO, state.aim.angle(), real_elapsed, false, false, style.merged({"scale": App.ship_scale, "ghost": Color(0.55, 0.8, 1.0, 0.45 * (1.0 - float(k) / 5.0))}))
			draw_set_transform(Vector2.ZERO)
	var face := 46.0
	var spin := -real_elapsed * 9.0
	draw_arc(state.player, face, 0.0, TAU, 48, Color(0.55, 0.85, 1.0, 0.85), 2.5, false)
	for i in 12:
		var d := Vector2.from_angle(float(i) * TAU / 12.0 + spin * 0.2)
		draw_line(state.player + d * face * 0.84, state.player + d * face, Color(0.9, 0.97, 1.0, 0.9), 1.5, false)
	draw_line(state.player, state.player + Vector2.from_angle(spin) * face * 0.8, Color(1, 1, 1, 0.9), 2.5, false)
	glows.append([state.player, 90.0, Color(0.45, 0.75, 1.0, 0.45)])

## While Orion is holding a ready ultimate, show exactly where the five-second rewind will end.
## Sparse dots keep the route readable during combat; dash samples are brighter and larger.
func _draw_rewind_preview() -> void:
	if preview or not state.kit_flag("rewind_preview") or not state.ult_ready() or state.ult_rewind > 0.0:
		_rewind_ghost_since = -1.0
		return
	var log: Array = state.rewind_log
	# Like Tracer's Recall (2026-10-28 user): the afterimage appears only once five whole seconds lie behind the ship, and it
	# materialises rather than popping in.
	if log.size() < int(state.Ultimates.REWIND_SPAN / state.Ultimates.REWIND_STEP):
		_rewind_ghost_since = -1.0
		return
	if _rewind_ghost_since < 0.0: _rewind_ghost_since = real_elapsed
	var appear: float = clampf((real_elapsed - _rewind_ghost_since) / 0.7, 0.0, 1.0)
	# 2026-10-28 user request: long dashes that stay where they were laid (each sample keeps its own number, so the pattern does
	# not crawl as the oldest samples drop off), not a row of dots.
	# 2026-10-28: each dash is one polyline (no brighter overlaps where pieces met) and half as long: 1.5 samples, then 3.5 open.
	# Gaps halved too (2026-10-28): 1.5 samples drawn, 1.5 open.
	for i in log.size() - 2:
		var a: Dictionary = log[i]
		if int(a.get("n", i)) % 3 != 0: continue
		var b: Vector2 = Vector2(log[i + 1].pos)
		var dash := PackedVector2Array([Vector2(a.pos), b, b.lerp(Vector2(log[i + 2].pos), 0.5)])
		# The route draws itself from the ghost toward the ship while the ghost forms.
		var drawn := clampf(appear * 1.6 - float(i) / float(log.size()) * 0.6, 0.0, 1.0)
		if drawn <= 0.0: continue
		var alpha := (0.30 + 0.40 * float(i) / float(log.size() - 1)) * drawn
		draw_polyline(dash, Color(0.55, 0.82, 1.0, alpha), 3.0 if bool(a.get("dashing", false)) else 2.0, false)
	var destination: Dictionary = log[0]
	# The log keeps a sample every 0.05 s; the afterimage glides between the two oldest every frame (2026-10-29 user: 60 fps, it
	# stepped at 20).
	var along: float = clampf(float(state.rewind_clock) / float(state.Ultimates.REWIND_STEP), 0.0, 1.0)
	var next: Dictionary = log[1] if log.size() > 1 else destination
	var ghost_at := Vector2(destination.pos).lerp(Vector2(next.pos), along)
	var ghost_aim := Vector2(destination.get("aim", state.aim))
	if ghost_aim.length_squared() < 0.001: ghost_aim = state.aim
	var next_aim := Vector2(next.get("aim", ghost_aim))
	if next_aim.length_squared() > 0.001: ghost_aim = Vector2.from_angle(lerp_angle(ghost_aim.angle(), next_aim.angle(), along))
	# Forming (0.7 s): light motes spiral in, a ring closes from wide to its place, the hull fades in from a bright outline and
	# settles from a slightly larger size; a short flash marks the moment it is whole.
	if appear < 1.0:
		for k in 16:
			var phase: float = clampf(appear * 1.3 - float(k % 4) * 0.08, 0.0, 1.0)
			var mote: Vector2 = ghost_at + Vector2.from_angle(float(k) * TAU / 16.0 + appear * 4.0) * (90.0 * (1.0 - phase) + 6.0)
			draw_circle(mote, 2.6 * (1.0 - phase) + 1.0, Color(0.75, 0.93, 1.0, 0.85 * sin(phase * PI) + 0.1))
		draw_arc(ghost_at, lerpf(95.0, 34.0, appear), 0.0, TAU, 48, Color(0.70, 0.90, 1.0, 0.25 + 0.4 * appear), 2.0 + 2.0 * (1.0 - appear), true)
	var size: float = 1.3 * (1.0 + 0.25 * (1.0 - appear) * (1.0 - appear))
	var ghost_style: Dictionary = state.Ships.style_of(state.ship_id).merged({"scale": App.ship_scale, "ghost": Color(0.50, 0.78, 1.0, 0.34 * appear)})
	draw_set_transform(ghost_at, 0.0, Vector2.ONE * DRAW_SCALE * size)
	Visuals.ship(self, Vector2.ZERO, ghost_aim.angle(), real_elapsed, false, bool(destination.get("dashing", false)) or Vector2(destination.get("velocity", Vector2.ZERO)).length_squared() > 400.0, ghost_style)
	draw_set_transform(Vector2.ZERO)
	var flash: float = clampf(1.0 - absf(appear - 0.9) / 0.1, 0.0, 1.0) if appear < 1.0 else 0.0
	if flash > 0.0: draw_circle(ghost_at, 30.0, Color(0.85, 0.96, 1.0, 0.35 * flash))
	if appear >= 1.0:
		var pulse := 2.5 * sin(real_elapsed * 6.0)
		draw_arc(ghost_at, 34.0 + pulse, 0.0, TAU, 40, Color(0.70, 0.90, 1.0, 0.65), 2.0, false)

## The shield breaking (2026-10-22: it vanished all at once): the rim splits into twelve pieces that drift out, turn and sink
## as they fade over 0.6 s, the body's last light dies away and a few glass splinters fall.
func _draw_shield_break() -> void:
	var u := 1.0 - _shield_break / 0.6
	var fade := 1.0 - u
	var at: Vector2 = _shield_break_at
	var r: float = _shield_break_r
	var tone := _shield_tone(0.0).lerp(Color(1.0, 0.75, 0.5), 0.3)
	draw_circle(at, r, Color(tone, 0.10 * fade * fade))
	for k in 12:
		var mid_angle := (float(k) + 0.5) * TAU / 12.0
		var out := Vector2.from_angle(mid_angle)
		var piece_at: Vector2 = at + out * r
		var drift := out * r * (0.15 + 0.6 * u) * (0.8 + 0.4 * fposmod(float(k) * 0.618, 1.0)) + Vector2(0, 60.0 * u * u)
		var turn := u * (1.5 + float(k % 3)) * (1.0 if k % 2 == 0 else -1.0)
		# Each piece turns about its own middle on the rim.
		draw_set_transform(piece_at + drift, turn, Vector2.ONE)
		var start := mid_angle - TAU / 12.0 * 0.42
		draw_arc(-out * r, r, start, start + TAU / 12.0 * 0.84, 8, Color(tone, 0.45 * fade), 4.0, false)
		draw_arc(-out * r, r, start, start + TAU / 12.0 * 0.84, 8, Color(1.0, 0.95, 0.85, 0.9 * fade), 1.3, false)
		draw_set_transform(Vector2.ZERO)
	for k in 10:
		var angle := float(k) * 2.4 + 0.4
		var p: Vector2 = at + Vector2.from_angle(angle) * r * (0.5 + 0.7 * u) + Vector2(0, 90.0 * u * u)
		var size := 2.5 + float(k % 3)
		var shard := PackedVector2Array([p + Vector2.from_angle(angle + u * 5.0) * size, p + Vector2.from_angle(angle + u * 5.0 + 2.4) * size * 0.5, p + Vector2.from_angle(angle + u * 5.0 + 3.8) * size * 0.7])
		draw_colored_polygon(shard, Color(1.0, 0.9, 0.75, 0.6 * fade))
	glows.append([at, r * 1.4, Color(tone, 0.35 * fade * fade)])

## The flame trail behind the engines (user request 2026-10-21): left in the world where the engines have been over the last 0.5 s
## (each point keeps the place and heading it had, so turning the ship never swings it), flame-coloured, narrowing and fading
## where it is oldest, with a white core near the ship and a few embers.
func _draw_engine_trail() -> void:
	if engine_trail.size() < 2: return
	var style: Dictionary = state.Ships.style_of(state.ship_id)
	var flame: Color = style.get("flame", Color(0.35, 0.85, 1.0))
	var k: float = DRAW_SCALE * 1.3
	# All trail triangles go out as one batch (CPU pass 2026-10-23: two draw commands per segment, layer and nozzle).
	var tri_points := PackedVector2Array()
	var tri_colours := PackedColorArray()
	for nozzle: Array in ShipArt.nozzles(String(style.get("design", "orion")), App.ship_scale):
		var size: float = float(nozzle[2])
		var points := PackedVector2Array()
		var fades: Array[float] = []
		for entry: Dictionary in engine_trail:
			var f: Vector2 = Vector2(entry.aim).normalized() if Vector2(entry.aim).length_squared() > 0.0 else Vector2.UP
			# The trail starts where the live flame ends, a little behind the nozzle.
			points.append(Vector2(entry.pos) + (f * (float(nozzle[0]) - 14.0 * size * App.ship_scale) + f.orthogonal() * float(nozzle[1])) * k)
			fades.append(1.0 - float(entry.age) / ENGINE_TRAIL_TIME)
		# Geometry is shared by all three layers. Keep the layers/triangle order,
		# but normalize each segment only once and avoid a temporary Array per quad.
		var sides := PackedVector2Array()
		sides.resize(points.size() - 1)
		for i in sides.size():
			if points[i].distance_squared_to(points[i + 1]) >= 0.25:
				sides[i] = (points[i + 1] - points[i]).orthogonal().normalized()
		for layer in 3:
			var width: float = [12.0, 6.5, 2.6][layer] * size * k * App.ship_scale
			var colour: Color = [Color(flame, 0.22), Color(flame.lerp(Color.WHITE, 0.3), 0.5), Color(flame.lerp(Color.WHITE, 0.8), 0.85)][layer]
			for i in points.size() - 1:
				var a := points[i]
				var b := points[i + 1]
				var side := sides[i]
				if side == Vector2.ZERO: continue
				var wa := width * 0.5 * fades[i]
				var wb := width * 0.5 * fades[i + 1]
				var ca := Color(colour, colour.a * fades[i] * fades[i])
				var cb := Color(colour, colour.a * fades[i + 1] * fades[i + 1])
				# Two plain triangles (a fast move, like the rewind, can make a quad too thin to triangulate).
				var a_left := a + side * wa
				var b_left := b + side * wb
				var b_right := b - side * wb
				tri_points.append(a_left); tri_points.append(b_left); tri_points.append(b_right)
				tri_points.append(a_left); tri_points.append(b_right); tri_points.append(a - side * wa)
				tri_colours.append(ca); tri_colours.append(cb); tri_colours.append(cb)
				tri_colours.append(ca); tri_colours.append(cb); tri_colours.append(ca)
		# Embers shed along it.
		for i in range(0, points.size(), 3):
			var fade: float = fades[i]
			var drift := Vector2(sin(float(i) * 12.9 + float(nozzle[1])), cos(float(i) * 7.3)) * (1.0 - fade) * 9.0
			draw_circle(points[i] + drift, 1.4 * fade + 0.4, Color(flame.lerp(Color.WHITE, 0.5), 0.8 * fade))
		glows.append([points[points.size() - 1], 16.0 * size * App.ship_scale, Color(flame, 0.35)])
	if not tri_points.is_empty(): RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), EnemyBars.order(tri_points.size()), tri_points, tri_colours)

## The dash (redesigned 2026-10-21, user request): a burst where it starts (a squashed shock ring and a chevron pointing the way),
## a bright streak along the path, speed lines alongside and afterimages of the ship fading behind it.
func _draw_dash() -> void:
	var style: Dictionary = state.Ships.style_of(state.ship_id)
	var neon: Color = style.get("neon", Color(0.45, 0.95, 1.0))
	for burst: Dictionary in dash_bursts:
		var u: float = 1.0 - float(burst.life) / 0.45
		var dir: Vector2 = burst.dir
		draw_set_transform(burst.pos, dir.angle(), Vector2(0.55, 1.0))
		draw_arc(Vector2.ZERO, 14.0 + 46.0 * u, 0.0, TAU, 40, Color(neon.lerp(Color.WHITE, 0.4), 0.85 * (1.0 - u)), 3.0 * (1.0 - u) + 0.8, false)
		draw_arc(Vector2.ZERO, 8.0 + 30.0 * u, 0.0, TAU, 32, Color(1, 1, 1, 0.6 * (1.0 - u)), 1.5, false)
		draw_set_transform(Vector2.ZERO)
		var side := dir.orthogonal()
		var tip: Vector2 = burst.pos + dir * (18.0 + 30.0 * u)
		draw_polyline(PackedVector2Array([tip - dir * 12.0 + side * 12.0, tip, tip - dir * 12.0 - side * 12.0]), Color(1, 1, 1, 0.8 * (1.0 - u)), 2.5, false)
		glows.append([burst.pos, 50.0, Color(neon, 0.4 * (1.0 - u))])
	var trail: Array = state.dash_trail
	if trail.is_empty(): return
	# The streak: a ribbon through the dash path, widest near the ship.
	for i in trail.size() - 1:
		var a: Vector2 = trail[i].pos
		var b: Vector2 = trail[i + 1].pos
		if a.distance_squared_to(b) < 0.25: continue
		var fa: float = clampf(float(trail[i].life) / state.DASH_TRAIL_LIFE, 0.0, 1.0)
		var fb: float = clampf(float(trail[i + 1].life) / state.DASH_TRAIL_LIFE, 0.0, 1.0)
		var side := (b - a).orthogonal().normalized()
		draw_polygon(PackedVector2Array([a + side * 14.0 * fa, b + side * 14.0 * fb, b - side * 14.0 * fb, a - side * 14.0 * fa]), PackedColorArray([Color(neon, 0.30 * fa), Color(neon, 0.30 * fb), Color(neon, 0.30 * fb), Color(neon, 0.30 * fa)]))
		draw_line(a, b, Color(1, 1, 1, 0.85 * fb), 2.5 * fb + 0.5, false)
	# Afterimages of the ship along the path.
	for i in range(0, trail.size(), 2):
		var fade: float = clampf(float(trail[i].life) / state.DASH_TRAIL_LIFE, 0.0, 1.0)
		draw_set_transform(trail[i].pos, 0.0, Vector2.ONE * DRAW_SCALE * 1.3)
		Visuals.ship(self, Vector2.ZERO, Vector2(trail[i].get("aim", state.aim)).angle(), real_elapsed, false, false, style.merged({"scale": App.ship_scale, "ghost": Color(neon.lerp(Color.WHITE, 0.3), 0.45 * fade * fade)}))
		draw_set_transform(Vector2.ZERO)
	# Speed lines alongside while the dash lasts.
	if float(state.dash_time) > 0.0:
		var dir: Vector2 = state.dash_dir
		var side := dir.orthogonal()
		for k in 6:
			var offset := (float(k) - 2.5) * 9.0
			var back := 30.0 + 22.0 * fposmod(float(k) * 0.37 + real_elapsed * 6.0, 1.0)
			var from: Vector2 = state.player + side * offset - dir * back
			draw_line(from, from - dir * (26.0 + 10.0 * float(k % 3)), Color(1, 1, 1, 0.55), 1.4, false)
		glows.append([state.player, 70.0, Color(neon, 0.45)])

## The weight of a boss on the whole screen (user request 2026-10-16): a tint over the background, light pressing in from the edges that
## grows with every phase and breathes, faster while it charges an attack, and a hard flash at the moment of a phase change.
func _draw_boss_menace() -> void:
	var boss: Dictionary = state.BossFlow.current(state)
	if boss.is_empty() or boss.hp <= 0: return
	var colour: Color = state.BossFlow.COLORS[int(boss.kind)]
	var phase: int = int(boss.phase)
	var time: float = state.elapsed
	var charging: bool = float(boss.get("warning", 0.0)) > 0.0 or float(boss.get("dash", 0.0)) > 0.0
	var pulse: float = 0.5 + 0.5 * sin(time * (1.4 + 0.45 * float(phase) + (4.0 if charging else 0.0)))
	var arrive: float = clampf(float(boss.get("age", 10.0)) / 2.5, 0.0, 1.0)
	draw_rect(_view_rect(), Color(colour.darkened(0.82), (0.10 + 0.04 * float(phase)) * arrive))
	_draw_vignette(Color(colour, (0.10 + 0.05 * float(phase - 1) + 0.07 * pulse + (0.10 if charging else 0.0)) * arrive), 110.0 + 35.0 * float(phase - 1))
	var flash: float = float(boss.get("phase_flash", 0.0))
	if flash > 0.0:
		var span: float = 2.0 if int(boss.kind) == 14 and phase == 3 else 1.5
		var strength: float = clampf(flash / span, 0.0, 1.0)
		draw_rect(_view_rect(), Color(1.0, 0.92, 0.88, 0.30 * pow(strength, 3.0)))
		_draw_vignette(Color(colour.lerp(Color(1.0, 0.1, 0.1), 0.5), 0.55 * strength), 300.0 * (0.6 + 0.4 * strength))
		for k in 14:
			var edge_x: float = float(k) * 1280.0 / 14.0 + 40.0 * sin(float(k) * 3.1)
			var length: float = 60.0 + 130.0 * strength * (0.5 + 0.5 * sin(float(k) * 1.7 + time * 9.0))
			draw_line(Vector2(edge_x, 0), Vector2(edge_x + 20.0, length), Color(colour, 0.5 * strength), 3.0, false)
			draw_line(Vector2(edge_x, 720), Vector2(edge_x - 20.0, 720.0 - length), Color(colour, 0.5 * strength), 3.0, false)

## The final boss's evolution (user request 2026-10-21), over the 4.2 s the camera closes in, holds and
## pulls out: light and debris drawn into the body, a blinding burst with racing shock rings and rays
## when it breaks open, then the new form's aura rolling out across the widened field.
func _draw_evolution() -> void:
	var boss: Dictionary = state.BossFlow.current(state)
	if boss.is_empty() or float(boss.get("evolve", 0.0)) <= 0.0: return
	var t: float = 1.0 - float(boss.evolve) / state.BossFlow.EVOLVE_TIME
	var at: Vector2 = boss.get("evolve_at", boss.pos)
	var r: float = float(boss.radius) * DRAW_SCALE
	var crimson := Color(1.0, 0.22, 0.38)
	var gold := Color(1.0, 0.82, 0.40)
	if t < 0.36:
		var u: float = t / 0.36
		draw_rect(Rect2(state.field.position - Vector2(400, 400), state.field.size + Vector2(800, 800)), Color(0.02, 0.0, 0.04, 0.22 * u))
		# It initially reads as the ordinary execution: whitening shell, contracting rings and violent tremor.
		for k in 3: draw_arc(at, r * (1.2 + float(k) * 0.34) * (1.0 - 0.25 * u), 0.0, TAU, 72, Color(1.0, 0.94, 0.88, (0.25 + 0.2 * float(k)) * u), 4.0, false)
		glows.append([at, r * (1.4 + 1.2 * u), Color(1.0, 0.88, 0.82, 0.45 * u)])
	elif t < 0.50:
		# The execution abruptly stops: no jitter or expanding particles for this held beat.
		draw_rect(Rect2(state.field.position - Vector2(400, 400), state.field.size + Vector2(800, 800)), Color(0.01, 0.0, 0.025, 0.28))
		draw_arc(at, r * 1.05, 0.0, TAU, 72, Color(crimson, 0.55), 2.0, false)
	elif t < 0.76:
		var u: float = (t - 0.50) / 0.26
		var fade: float = 1.0 - u
		draw_rect(Rect2(state.field.position - Vector2(400, 400), state.field.size + Vector2(800, 800)), Color(1.0, 0.96, 0.9, 0.30 * fade * fade)) # a short flash, not a white screen (user report 2026-10-22)
		for k in 3:
			var ring: float = clampf(u * 1.3 - float(k) * 0.15, 0.0, 1.0)
			draw_arc(at, r * (1.0 + 7.0 * ring), 0.0, TAU, 120, Color(gold.lerp(crimson, float(k) * 0.4), 0.9 * (1.0 - ring)), 18.0 * (1.0 - ring) + 3.0, false)
		for k in 24:
			var d := Vector2.from_angle(float(k) * TAU / 24.0 + 0.2 * sin(float(k)))
			var side := d.orthogonal() * r * 0.18 * fade
			draw_colored_polygon(PackedVector2Array([at + side, at + d * r * (2.0 + 4.0 * u), at - side]), Color(1.0, 0.9, 0.7, 0.35 * fade))
	else:
		var u: float = (t - 0.76) / 0.24
		for k in 2:
			var ring: float = clampf(u * 1.2 - float(k) * 0.3, 0.0, 1.0)
			if ring > 0.0 and ring < 1.0: draw_arc(at, r * (1.5 + 10.0 * ring), 0.0, TAU, 96, Color(crimson, 0.6 * (1.0 - ring)), 8.0 * (1.0 - ring) + 2.0, false)
		glows.append([at, r * 3.0, Color(gold, 0.35 * (1.0 - u))])
	# The title (2026-10-23): the name slams in large over the field, a subtitle under it, both holding and fading at the end.
	if t > 0.56:
		var show: float = clampf((t - 0.56) / 0.12, 0.0, 1.0)
		var fade_out: float = 1.0 - clampf((t - 0.9) / 0.1, 0.0, 1.0)
		var slam: float = 1.0 + 0.6 * pow(1.0 - show, 3.0)
		var title_font: Font = number_font if number_font != null else UI_FONT
		var centre: Vector2 = state.field.get_center() + Vector2(0, -state.field.size.y * 0.28)
		var big := int(96.0 * slam)
		var jolt := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 6.0 * (1.0 - show)
		var line_w: float = state.field.size.x
		draw_string_outline(UI_FONT, centre + Vector2(-line_w * 0.5, 0) + jolt, "우주의 지배자", HORIZONTAL_ALIGNMENT_CENTER, line_w, big, 14, Color(0.05, 0.0, 0.03, 0.9 * show * fade_out))
		draw_string(UI_FONT, centre + Vector2(-line_w * 0.5, 0) + jolt, "우주의 지배자", HORIZONTAL_ALIGNMENT_CENTER, line_w, big, Color(1.0, 0.86, 0.62, show * fade_out))
		draw_string_outline(title_font, centre + Vector2(-line_w * 0.5, 64), "FINAL FORM", HORIZONTAL_ALIGNMENT_CENTER, line_w, 40, 10, Color(0.05, 0.0, 0.03, 0.9 * show * fade_out))
		draw_string(title_font, centre + Vector2(-line_w * 0.5, 64), "FINAL FORM", HORIZONTAL_ALIGNMENT_CENTER, line_w, 40, Color(crimson.lerp(Color.WHITE, 0.2), show * fade_out))
		glows.append([centre + Vector2(0, -30), line_w * 0.25, Color(crimson, 0.25 * show * fade_out)])

## Light of the boss body animation: a swell of glow and cracks of light across the shell.
func _draw_boss_pose_light(e: Dictionary, at: Vector2, drawn: float) -> void:
	var pose: Dictionary = state.BossFx.pose(e)
	var colour: Color = state.BossFlow.COLORS[int(e.kind)]
	if float(pose.glow) > 0.01: glows.append([at, drawn * 2.4, Color(colour.lerp(Color.WHITE, 0.4), 0.45 * float(pose.glow))])
	var crack: float = float(pose.crack)
	if crack <= 0.01: return
	for k in 7:
		var direction := Vector2.from_angle(float(k) * TAU / 7.0 + float(int(e.id) % 5))
		var points := PackedVector2Array([at + direction * drawn * 0.15])
		for step in 3:
			var reach := drawn * (0.15 + 0.3 * float(step + 1)) * crack
			points.append(at + direction.rotated(0.35 * sin(float(k * 3 + step))) * reach)
		draw_polyline(points, Color(1.0, 0.95, 0.85, 0.9 * crack), 2.0, false)
		draw_polyline(points, Color(colour, 0.5 * crack), 5.0, false)

## Shared boss presentation on top of the world (BossFx): the charge darkening at the screen edges
## and the white flash of a phase change or a killing blow.
func _draw_boss_presentation() -> void:
	BossPatternView.safe_overlay(self, state)
	BossPatternView.arena_void(self, state)
	_draw_evolution()
	_draw_phase_three_clock()
	var edge: float = state.BossFx.edge_alpha(state)
	if edge > 0.005: _draw_vignette(Color(0.0, 0.0, 0.02, edge), 190.0)
	var flash: float = state.BossFx.flash_strength(state)
	if flash > 0.0: draw_rect(_view_rect(), Color(1.0, 0.97, 0.92, 0.38 * flash * flash))

## Phase 3's time limit (2026-10-22): the time left at the top of the view (red and pulsing in the last minute); once the boss
## awakens, a dark crimson aura round it and the closing field - the dark outside a circle edged with crackling violet light.
func _draw_phase_three_clock() -> void:
	_draw_rush_countdown()
	_draw_boss_waiting()
	RiftView.hud(self, state, _view_rect(), UI_FONT) # the running rift and its seconds left (P6-02)
	var boss: Dictionary = state.BossFlow.current(state)
	if boss.is_empty(): return
	var left: float = state.BossFlow.time_left(boss)
	if left < 0.0: return
	var view := _view_rect()
	var t: float = real_elapsed
	_draw_storm(t)
	if left > 0.0:
		_draw_time_limit(left, view, t)
		return
	var r := float(boss.radius) * DRAW_SCALE
	for k in 3: glows.append([boss.pos, r * (2.0 + float(k)), Color(0.6, 0.0, 0.15, 0.30 + 0.1 * sin(t * 3.0 + float(k)))])
	draw_arc(boss.pos, r * (1.3 + 0.08 * sin(t * 6.0)), 0.0, TAU, 64, Color(0.9, 0.1, 0.3, 0.8), 4.0, false)

## Phase 3's limit (2026-10-24, "not cheap"): a framed plate under the boss bar -- a caption, the time in large numbers and a bar
## that empties with the closing field; red and pulsing in the last minute.
func _draw_time_limit(left: float, view: Rect2, t: float) -> void:
	var k: float = view.size.x / 1280.0
	var urgent: float = clampf(1.0 - left / 60.0, 0.0, 1.0)
	var centre := Vector2(view.get_center().x, view.position.y + 128.0 * k)
	var plate := Rect2(centre - Vector2(120, 30) * k, Vector2(240, 64) * k)
	var cut := 12.0 * k
	var outline := PackedVector2Array([plate.position + Vector2(cut, 0), Vector2(plate.end.x - cut, plate.position.y), Vector2(plate.end.x, plate.position.y + cut),
		Vector2(plate.end.x, plate.end.y - cut), Vector2(plate.end.x - cut, plate.end.y), Vector2(plate.position.x + cut, plate.end.y), Vector2(plate.position.x, plate.end.y - cut), Vector2(plate.position.x, plate.position.y + cut)])
	draw_colored_polygon(outline, Color(0.06, 0.0, 0.05, 0.82))
	var edge := Color(0.85, 0.45, 1.0).lerp(Color(1.0, 0.25, 0.3), urgent)
	draw_polyline(outline + PackedVector2Array([outline[0]]), Color(edge, 0.9), 2.0 * k, true)
	draw_string(UI_FONT, plate.position + Vector2(0, 17) * k, "섬멸 제한 시간", HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, int(13 * k), Color(1, 0.85, 0.95, 0.85))
	var text := "%d:%02d" % [int(left) / 60, int(left) % 60]
	var font: Font = number_font if number_font != null else UI_FONT
	var size_px := int(26.0 * k)
	var colour := Color(1.0, 0.92, 0.95).lerp(Color(1.0, 0.3, 0.35), urgent)
	colour.a = 0.85 + 0.15 * sin(t * (2.0 + 8.0 * urgent))
	draw_string_outline(font, plate.position + Vector2(0, 44) * k, text, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, size_px, 6, Color(0.05, 0.0, 0.02, 0.85))
	draw_string(font, plate.position + Vector2(0, 44) * k, text, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, size_px, colour)
	var bar := Rect2(plate.position + Vector2(18, 52) * k, Vector2(plate.size.x - 36.0 * k, 4.0 * k))
	draw_rect(bar, Color(0, 0, 0, 0.6))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * left / state.BossFlow.AWAKEN_TIME, bar.size.y)), edge)

## The closing field: the dark outside a circle edged with crackling violet light.
func _draw_storm(t: float) -> void:
	if state.storm.is_empty(): return
	var centre: Vector2 = state.storm.pos
	var radius: float = maxf(1.0, float(state.storm.radius))
	var steps := 96
	# One triangle batch (2026-10-29 optimisation: 96 separate polygons were 96 draw calls).
	var shade := Color(0.12, 0.0, 0.14, 0.55)
	var points := PackedVector2Array()
	points.resize(steps * 6)
	for i in steps:
		var d0 := Vector2.from_angle(float(i) * TAU / float(steps))
		var d1 := Vector2.from_angle(float(i + 1) * TAU / float(steps))
		var a := centre + d0 * radius
		var b := centre + d0 * 4000.0
		var c := centre + d1 * 4000.0
		var d := centre + d1 * radius
		points[i * 6] = a; points[i * 6 + 1] = b; points[i * 6 + 2] = c
		points[i * 6 + 3] = a; points[i * 6 + 4] = c; points[i * 6 + 5] = d
	var shades := PackedColorArray()
	shades.resize(points.size())
	shades.fill(shade)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), EnemyBars.order(points.size()), points, shades)
	draw_arc(centre, radius, 0.0, TAU, 128, Color(0.7, 0.3, 1.0, 0.9), 5.0, false)
	draw_arc(centre, radius, 0.0, TAU, 128, Color(1, 0.9, 1, 0.8), 1.5, false)
	var tick := int(t / 0.07)
	for k in 6:
		var a := float((tick * 7 + k * 17) % 60) / 60.0 * TAU
		var bolt := PackedVector2Array()
		for j in 5: bolt.append(centre + Vector2.from_angle(a + float(j) * 0.02) * (radius + 14.0 * sin(float(tick + j * 3 + k))))
		draw_polyline(bolt, Color(0.95, 0.8, 1.0, 0.9), 2.0, false)

## A boss is due but meteors remain (2026-10-24): a quiet line at the top until they are destroyed.
func _draw_boss_waiting() -> void:
	if int(state.boss_waiting) == 0: return
	var view := _view_rect()
	var k: float = view.size.x / 1280.0
	var text := "보스 접근 중 · 남은 운석을 모두 부수면 등장 (%d)" % state.enemies.size()
	var at := Vector2(view.position.x, view.position.y + 96.0 * k)
	var pulse := 0.75 + 0.25 * sin(real_elapsed * 4.0)
	draw_string_outline(UI_FONT, at, text, HORIZONTAL_ALIGNMENT_CENTER, view.size.x, int(18 * k), 5, Color(0, 0, 0, 0.85))
	draw_string(UI_FONT, at, text, HORIZONTAL_ALIGNMENT_CENTER, view.size.x, int(18 * k), Color(1.0, 0.6, 0.75, pulse))

## The next 절단자's last five seconds (2026-10-24: counted down like a boss): the number large at the top, with a ring that closes.
func _draw_rush_countdown() -> void:
	if state.final_boss_defeated_at < 0 or not state.BossFlow.current(state).is_empty(): return
	if state.BossFlow.rusher_count(state) >= state.BossFlow.max_rushers(state) or not state.spawning: return
	var left: float = float(state.rush_next) - float(state.elapsed)
	if left <= 0.0 or left > 5.0: return
	var view := _view_rect()
	var k: float = view.size.x / 1280.0
	var centre := Vector2(view.get_center().x, view.position.y + 150.0 * k)
	var frac := left - floorf(left)
	draw_arc(centre, 34.0 * k, -PI * 0.5, -PI * 0.5 + TAU * frac, 48, Color(1.0, 0.3, 0.78, 0.9), 4.0 * k, true)
	var font: Font = number_font if number_font != null else UI_FONT
	draw_string_outline(font, centre + Vector2(-60, 12) * k, str(ceili(left)), HORIZONTAL_ALIGNMENT_CENTER, 120.0 * k, int(34 * k), 6, Color(0.1, 0.0, 0.06, 0.9))
	draw_string(font, centre + Vector2(-60, 12) * k, str(ceili(left)), HORIZONTAL_ALIGNMENT_CENTER, 120.0 * k, int(34 * k), Color(1.0, 0.75, 0.9))
	draw_string_outline(UI_FONT, centre + Vector2(-120, 58) * k, "차원 추격자 접근", HORIZONTAL_ALIGNMENT_CENTER, 240.0 * k, int(18 * k), 5, Color(0, 0, 0, 0.85))
	draw_string(UI_FONT, centre + Vector2(-120, 58) * k, "차원 추격자 접근", HORIZONTAL_ALIGNMENT_CENTER, 240.0 * k, int(18 * k), Color(1.0, 0.45, 0.8))

## What a running ultimate looks like (the cast itself is the "ultimate" flash).
func _draw_ultimate_fx() -> void:
	var time: float = real_elapsed # the ultimates' own looks keep moving, also during 절대영도
	if float(state.ult_rewind) > 0.0: _draw_rewind()
	if state.ult_guard > 0.0:
		var pulse: float = 0.5 + 0.5 * sin(time * 8.0)
		draw_arc(state.player, 40.0 + 3.0 * pulse, 0.0, TAU, 40, Color(0.5, 1.0, 0.8, 0.7), 4.0, false)
		draw_arc(state.player, 48.0, time * 2.0, time * 2.0 + 2.0, 20, Color(1, 1, 1, 0.8), 2.5, false)
		glows.append([state.player, 90.0, Color(0.4, 1.0, 0.8, 0.30)])
	if state.ult_fortress > 0.0: _draw_fortress(time)
	if state.ult_freeze > 0.0:
		var fade: float = clampf(state.ult_freeze / 0.6, 0.0, 1.0)
		draw_rect(_view_rect(), Color(0.55, 0.85, 1.0, 0.09 * fade))
		_draw_vignette(Color(0.7, 0.95, 1.0, 0.30 * fade), 170.0)
		for i in 26:
			var phase: float = fposmod(time * 0.15 + float(i) * 0.173, 1.0)
			var at := Vector2(fposmod(float(i) * 197.0 + 80.0 * sin(time * 0.4 + float(i)), 1280.0), 78.0 + phase * 642.0)
			for arm in 3:
				var d := Vector2.from_angle(float(arm) * PI / 3.0 + time * 0.3 + float(i))
				draw_line(at - d * 5.0, at + d * 5.0, Color(0.85, 0.97, 1.0, 0.7), 1.5, false)
	if state.ult_fire > 0.0:
		var heat: float = clampf(state.ult_fire / 2.0, 0.0, 1.0) * 0.5 + 0.5
		_draw_vignette(Color(1.0, 0.35, 0.05, 0.22 * heat), 150.0)
		for i in 18:
			var ember := Vector2(fposmod(float(i) * 211.0 + 30.0 * sin(time + float(i)), 1280.0), 720.0 - fposmod(time * (60.0 + float(i % 5) * 20.0) + float(i) * 83.0, 640.0))
			draw_circle(ember, 2.5, Color(1.0, 0.55, 0.2, 0.6 * heat))
	if state.ult_storm > 0.0:
		draw_rect(_view_rect(), Color(0.7, 0.8, 1.0, 0.03 + 0.03 * sin(time * 40.0)))
		_draw_vignette(Color(1.0, 0.9, 0.3, 0.14 + 0.08 * sin(time * 23.0)), 120.0)
	if not state.ult_zone.is_empty():
		var zone: Dictionary = state.ult_zone
		var reach: float = float(zone.radius)
		var life_part: float = clampf(float(zone.life) / 4.0, 0.0, 1.0)
		draw_circle(zone.pos, reach, Color(0.5, 0.15, 0.75, 0.10 + 0.05 * sin(time * 5.0)))
		draw_arc(zone.pos, reach, 0.0, TAU, 96, Color(0.85, 0.45, 1.0, 0.9), 5.0, false)
		draw_arc(zone.pos, reach * 0.72 * (0.9 + 0.1 * sin(time * 3.0)), time, time + 3.5, 40, Color(1.0, 0.75, 1.0, 0.7), 3.0, false)
		draw_arc(zone.pos, reach * 0.45, -time * 1.4, -time * 1.4 + 3.0, 32, Color(0.75, 0.5, 1.0, 0.6), 3.0, false)
		for i in 28:
			var cycle: float = fposmod(time * 0.6 + float(i) * 0.113, 1.0)
			var angle: float = float(i) * 2.399 + time * 0.4
			draw_circle(zone.pos + Vector2.from_angle(angle) * reach * (1.0 - cycle), 2.6 * (1.0 - cycle) + 0.8, Color(0.95, 0.7, 1.0, 0.8 * sin(cycle * PI)))
		glows.append([zone.pos, reach * 0.9, Color(0.6, 0.2, 0.9, 0.25 * life_part)])

## The cast of an ultimate, one look for each ship: `flash.life` runs 1.2 s down to 0.
func _draw_ult_cast(flash: Dictionary) -> void:
	var cast: float = clampf(1.0 - float(flash.life) / 1.2, 0.0, 1.0)
	var fade: float = 1.0 - cast
	var quick: float = clampf(cast * 2.2, 0.0, 1.0)
	var at: Vector2 = flash.pos
	var reach: float = float(flash.radius)
	var col: Color = Icons.ULT_COLORS.get(String(state.ship_id), Color(1.0, 0.95, 0.7))
	# Every cast: a flash over the screen that dies fast, a bright core and rings in the colour of the ship.
	draw_rect(_view_rect(), Color(col.lightened(0.6), 0.30 * pow(fade, 3.0)))
	draw_circle(at, reach * (0.12 + 0.5 * quick), Color(1, 1, 1, 0.45 * fade * fade))
	draw_arc(at, reach * (0.1 + 0.9 * quick), 0.0, TAU, 96, Color(col.lightened(0.5), 0.95 * fade), 12.0 * fade + 2.0, false)
	draw_arc(at, reach * (0.06 + 0.7 * quick), 0.0, TAU, 96, Color(col, 0.8 * fade), 5.0 * fade + 1.0, false)
	glows.append([at, reach * (0.7 + 0.5 * quick), Color(col, 0.42 * fade)])
	# The ship's own look (ShipModule.draw_ult_cast; the original six's looks moved there in P3-01).
	if state.ship_module != null: state.ship_module.draw_ult_cast(self, glows, cast, at, reach, col, _view_rect())

## Soft colour pressing in from the screen edges.
## The part of the world that is on screen (the camera may zoom out on the wide field, 2026-10-21).
func _view_rect() -> Rect2:
	if not is_inside_tree(): return Rect2(0, 0, 1280, 720)
	var inverse := get_viewport().canvas_transform.affine_inverse()
	var a: Vector2 = inverse * Vector2(0, 0) - position
	var b: Vector2 = inverse * Vector2(1280, 720) - position
	return Rect2(a, b - a).abs()

func _draw_vignette(col: Color, depth: float) -> void:
	var clear := Color(col, 0.0)
	var view := _view_rect()
	var x0 := view.position.x
	var y0 := view.position.y
	var x1 := view.end.x
	var y1 := view.end.y
	depth *= view.size.x / 1280.0
	# The four edge bands as one triangle batch (2026-10-29 optimisation, was four polygons).
	var quads := [[Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y0 + depth), Vector2(x0, y0 + depth)],
		[Vector2(x0, y1), Vector2(x1, y1), Vector2(x1, y1 - depth), Vector2(x0, y1 - depth)],
		[Vector2(x0, y0), Vector2(x0, y1), Vector2(x0 + depth, y1), Vector2(x0 + depth, y0)],
		[Vector2(x1, y0), Vector2(x1, y1), Vector2(x1 - depth, y1), Vector2(x1 - depth, y0)]]
	var points := PackedVector2Array()
	var shades := PackedColorArray()
	for q: Array in quads:
		points.append_array(PackedVector2Array([q[0], q[1], q[2], q[0], q[2], q[3]]))
		shades.append_array(PackedColorArray([col, col, clear, col, clear, clear]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), EnemyBars.order(points.size()), points, shades)

## The final boss's corner sweeps: a warning band across the corner, a rush body crossing it, then the wiped corner glowing as a danger zone.
func _draw_corner_sweeps() -> void:
	var time: float = state.elapsed
	for sweep: Dictionary in state.corner_sweeps:
		var points := PackedVector2Array(sweep.points)
		var shade := Color(1.0, 0.12, 0.30)
		var line_dir: Vector2 = Vector2(sweep.from).direction_to(sweep.to)
		if sweep.stage == "warn":
			var ready: float = clampf(float(sweep.age) / 1.4, 0.0, 1.0)
			if float(sweep.age) < 0.0: continue
			draw_colored_polygon(points, Color(shade, 0.10 + 0.14 * ready))
			draw_line(sweep.from, sweep.to, Color(shade, 0.18 + 0.20 * ready), 68.0, false)
			draw_line(sweep.from, sweep.to, Color(1.0, 0.85, 0.85, 0.45 + 0.4 * ready), 2.0, false)
			var closed := PackedVector2Array(points)
			closed.append(points[0])
			draw_polyline(closed, Color(shade, 0.5 + 0.5 * sin(time * 14.0) * ready), 3.0, false)
			var length: float = Vector2(sweep.from).distance_to(sweep.to)
			for k in 9:
				var along: float = fposmod(float(k) * 80.0 + time * (160.0 + 420.0 * ready), length)
				var tip: Vector2 = Vector2(sweep.from) + line_dir * along
				var side: Vector2 = line_dir.orthogonal()
				draw_polyline(PackedVector2Array([tip - line_dir * 12.0 + side * 12.0, tip, tip - line_dir * 12.0 - side * 12.0]), Color(1.0, 0.85, 0.8, 0.55 + 0.35 * ready), 3.0, false)
			var mark: Vector2 = Vector2(sweep.from).lerp(sweep.to, 0.5)
			draw_arc(mark, 30.0 - 10.0 * ready, 0.0, TAU, 28, Color(1.0, 0.9, 0.9, 0.9), 3.0, false)
			draw_string(UI_FONT, mark + Vector2(-8, 9), "!", HORIZONTAL_ALIGNMENT_CENTER, 16, 26, Color.WHITE)
		elif sweep.stage == "dash":
			var head: Vector2 = Vector2(sweep.from).lerp(sweep.to, float(sweep.t))
			var tail: Vector2 = Vector2(sweep.from).lerp(sweep.to, maxf(0.0, float(sweep.t) - 0.5))
			draw_line(tail, head, Color(shade, 0.30), 70.0, false)
			draw_line(tail, head, Color(1.0, 0.55, 0.65, 0.8), 22.0, false)
			draw_line(tail, head, Color(1, 1, 1, 0.95), 6.0, false)
			var side: Vector2 = line_dir.orthogonal()
			draw_colored_polygon(PackedVector2Array([head + line_dir * 46.0, head + side * 30.0 - line_dir * 24.0, head - line_dir * 8.0, head - side * 30.0 - line_dir * 24.0]), Color(1.0, 0.30, 0.55))
			glows.append([head, 120.0, Color(1.0, 0.3, 0.5, 0.6)])
		else:
			var life: float = clampf(float(sweep.void) / 3.2, 0.0, 1.0)
			var pulse: float = 0.5 + 0.5 * sin(time * 9.0)
			draw_colored_polygon(points, Color(0.55, 0.02, 0.10, 0.45 * minf(1.0, life * 3.0)))
			draw_colored_polygon(points, Color(shade, 0.10 + 0.10 * pulse))
			var closed := PackedVector2Array(points)
			closed.append(points[0])
			draw_polyline(closed, Color(shade, 0.9 * minf(1.0, life * 3.0)), 4.0, false)
			for k in 8:
				var from_edge: Vector2 = Vector2(points[1]).lerp(points[2], float(k + 1) / 9.0)
				var to_edge: Vector2 = Vector2(points[0]).lerp(from_edge, 0.55)
				draw_line(from_edge, to_edge, Color(1.0, 0.4, 0.45, 0.35 * life), 2.0, false)
			glows.append([Vector2(points[0]).lerp(Vector2(points[1]).lerp(points[2], 0.5), 0.5), 150.0, Color(shade, 0.22 * life)])

## Ice on a chilled enemy (user request 2026-10-21: it must fit the body, not a big circle over it): every crystal the body is drawn from
## gets a pale glassy coat, a lighter core and frost cracks from its middle; round the body's outline a bright icy rim with small
## frost needles pointing out, and a few glints that twinkle. Kinds that leave no drawn shape fall back to a lumpy outline at their drawn size.
# --- 스위프트's ice (Freeze, Parry, SwiftKit; 2026-12-11) -------------------------------------------------------------
## How long each ice flash plays (the effect signal's `kind`).
const ICE_FX := {"ice_lock": 0.4, "ice_crack": 0.3, "ice_shatter": 0.7, "parry_flash": 0.45, "parry_return": 0.3, "ice_stasis": 0.6, "ice_nova": 0.9}
const ICE_FLASH_CAP := 40

## A shot 빙결 반사탄 sent back: a pale ice shard with a frost trail (a returned laser: a long lance with fins).
func _draw_ice_return(bullet: Dictionary) -> void:
	var at := Vector2(bullet.pos)
	var heading: Vector2 = Vector2(bullet.velocity).normalized() if Vector2(bullet.velocity).length_squared() > 1.0 else Vector2.RIGHT
	var side := heading.orthogonal()
	var lance := bool(bullet.get("lance", false))
	var r: float = float(bullet.get("radius", 6.0))
	var front: float = r * (4.2 if lance else 2.6)
	var back: float = r * (2.4 if lance else 1.6)
	var wide: float = r * (0.85 if lance else 0.95)
	var tail := PackedVector2Array([at - heading * back, at - heading * (back + r * (10.0 if lance else 7.0))])
	draw_polyline_colors(tail, PackedColorArray([Color(0.85, 0.97, 1.0, 0.8), Color(0.45, 0.80, 1.0, 0.0)]), wide * 1.6, true)
	var body := PackedVector2Array([at + heading * front, at + side * wide, at - heading * back, at - side * wide])
	draw_colored_polygon(body, Color(0.70, 0.93, 1.0, 0.95))
	var closed := PackedVector2Array(body)
	closed.append(body[0])
	draw_polyline(closed, Color(1, 1, 1, 0.95), 1.4, true)
	draw_line(at - heading * back * 0.6, at + heading * front * 0.8, Color(1, 1, 1, 0.9), 1.2, true) # the bright spine
	if lance:
		for sign: float in [1.0, -1.0]:
			draw_colored_polygon(PackedVector2Array([at - heading * back * 0.2 + side * wide * sign, at - heading * back * 1.1 + side * wide * 2.4 * sign, at - heading * back * 0.9 + side * wide * 0.6 * sign]), Color(0.78, 0.95, 1.0, 0.85))
	var spin := real_elapsed * 9.0 + float(bullet.get("age", 0.0)) * 4.0
	for k in 3:
		var flake: Vector2 = at - heading * (back + r * (2.0 + 2.2 * float(k))) + side * sin(spin + float(k) * 2.0) * r * 0.9
		draw_circle(flake, 1.4, Color(1, 1, 1, 0.7 - 0.2 * float(k)))
	glows.append([at, r * (5.0 if lance else 3.6), Color(0.55, 0.88, 1.0, 0.65)])

## 얼음 광선: a white-blue beam edged with frost spikes and flakes; its afterglow is a thin rime that fades.
func _draw_ice_beam(beam: Dictionary) -> void:
	var from := Vector2(beam.from)
	var to := Vector2(beam.to)
	var along: Vector2 = from.direction_to(to)
	var side := along.orthogonal()
	var length: float = from.distance_to(to)
	if float(beam.life) <= 0.0:
		var rime: float = clampf(float(beam.get("linger", 0.0)) / 0.5, 0.0, 1.0)
		draw_line(from, to, Color(0.70, 0.92, 1.0, 0.22 * rime), 6.0, false)
		draw_line(from, to, Color(1, 1, 1, 0.30 * rime), 1.5, false)
		return
	var fade: float = clampf(float(beam.life) / float(beam.max), 0.0, 1.0)
	draw_line(from, to, Color(0.55, 0.85, 1.0, 0.25 * fade), 18.0 * fade + 4.0, false)
	draw_line(from, to, Color(0.85, 0.97, 1.0, 0.75 * fade), 7.0 * fade + 2.0, false)
	draw_line(from, to, Color(1, 1, 1, 0.98 * fade), 2.6, false)
	# Frost spikes along both edges, every 46 px, leaning back from the beam's way.
	var spikes := PackedVector2Array()
	var step := 46.0
	var count := mini(60, int(length / step))
	for k in count:
		var base: Vector2 = from + along * (float(k) + 0.5) * step
		var sign := 1.0 if k % 2 == 0 else -1.0
		var reach: float = (7.0 + 4.0 * float((k * 7) % 3)) * fade
		spikes.append(base + side * sign * 3.0)
		spikes.append(base + side * sign * (3.0 + reach) - along * reach * 0.6)
	if not spikes.is_empty(): draw_multiline(spikes, Color(0.92, 0.99, 1.0, 0.85 * fade), 1.4)
	glows.append([from.lerp(to, 0.5), minf(160.0, length * 0.25), Color(0.6, 0.9, 1.0, 0.18 * fade)])

## 냉기 궤적: a band of rime along the ship's way that fades from its tail, with frost flakes on it.
func _draw_cold_trail() -> void:
	var trail: Array = state.cold_trail
	var life_max: float = state.SwiftKit.TRAIL_LIFE
	var width: float = state.SwiftKit.TRAIL_RADIUS
	for k in trail.size():
		var point: Dictionary = trail[k]
		var left: float = clampf(float(point.life) / life_max, 0.0, 1.0)
		if k > 0:
			var before: Dictionary = trail[k - 1]
			draw_line(before.pos, point.pos, Color(0.55, 0.85, 1.0, 0.10 * left), width * 1.5, false)
			draw_line(before.pos, point.pos, Color(0.85, 0.97, 1.0, 0.22 * left), 3.0, false)
		draw_circle(point.pos, width * 0.75, Color(0.60, 0.88, 1.0, 0.07 * left))
		if k % 3 == 0:
			# A six-armed flake on every third point.
			var c: Vector2 = Vector2(point.pos) + Vector2(sin(float(k) * 2.3), cos(float(k) * 1.7)) * width * 0.4
			for arm in 3:
				var d := Vector2.from_angle(float(arm) * PI / 3.0 + float(k))
				draw_line(c - d * 4.5, c + d * 4.5, Color(1, 1, 1, 0.55 * left), 1.1, true)

## 순간 동결: the ship inside a block of ice; cracks spread through it in its last half second.
func _draw_ice_stasis() -> void:
	var c: Vector2 = state.player
	var left: float = float(state.ice_stasis)
	var block := PackedVector2Array()
	for i in 6: block.append(c + Vector2.from_angle(float(i) * TAU / 6.0 + PI / 6.0) * 40.0)
	draw_colored_polygon(block, Color(0.62, 0.90, 1.0, 0.42))
	var inner := PackedVector2Array()
	for point: Vector2 in block: inner.append(c.lerp(point, 0.6))
	draw_colored_polygon(inner, Color(0.92, 0.99, 1.0, 0.25))
	var closed := PackedVector2Array(block)
	closed.append(block[0])
	draw_polyline(closed, Color(1, 1, 1, 0.95), 2.6, true)
	for point: Vector2 in block: draw_line(c.lerp(point, 0.6), point, Color(0.85, 0.97, 1.0, 0.6), 1.2, true)
	if left < 0.5: _ice_cracks(c, block, 6, 3.0, Color(1, 1, 1, 0.95))
	var twinkle: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.006)
	draw_line(c + Vector2(-26, -14), c + Vector2(-16, -14), Color(1, 1, 1, twinkle), 1.4, true)
	draw_line(c + Vector2(-21, -19), c + Vector2(-21, -9), Color(1, 1, 1, twinkle), 1.4, true)
	glows.append([c, 70.0, Color(0.55, 0.88, 1.0, 0.45)])

## The ice flashes (ICE_FX): the freeze closing in, a crack, the shatter, the parry opening and returning, 순간 동결 and its nova.
func _draw_ice_fx(flash: Dictionary) -> void:
	var total: float = float(ICE_FX[flash.kind])
	var go: float = clampf(1.0 - float(flash.life) / total, 0.0, 1.0)
	var fade: float = 1.0 - go
	var at := Vector2(flash.pos)
	var r: float = float(flash.radius)
	match String(flash.kind):
		"ice_lock":
			# Frost needles close in on the body, a ring tightens round it.
			for k in 8:
				var d := Vector2.from_angle(float(k) * TAU / 8.0 + 0.3)
				var outer: Vector2 = at + d * r * (2.2 - 1.1 * go)
				draw_line(outer, outer - d * r * 0.5, Color(0.85, 0.97, 1.0, 0.9 * fade), 2.0, true)
			draw_arc(at, r * (1.8 - 0.7 * go), 0.0, TAU, 32, Color(0.75, 0.95, 1.0, 0.8 * fade), 2.0, true)
		"ice_crack":
			for k in 3:
				var d := Vector2.from_angle(float(k) * TAU / 3.0 + r)
				draw_polyline(PackedVector2Array([at, at + d * r * 0.5 + d.orthogonal() * 3.0, at + d * r * (0.8 + 0.3 * go)]), Color(1, 1, 1, 0.95 * fade), 1.6, true)
			draw_arc(at, r * (0.5 + 0.5 * go), 0.0, TAU, 20, Color(0.85, 0.97, 1.0, 0.6 * fade), 1.4, true)
		"ice_shatter":
			# The ice bursts: a white flash, a ring and shards spinning out.
			draw_circle(at, r * (0.6 + 0.6 * go), Color(0.92, 0.99, 1.0, 0.55 * fade * fade))
			draw_arc(at, r * (0.8 + 1.4 * go), 0.0, TAU, 40, Color(0.80, 0.96, 1.0, 0.9 * fade), 3.0 * fade + 1.0, true)
			for k in 12:
				var d := Vector2.from_angle(float(k) * TAU / 12.0 + r * 0.37)
				var spin: float = go * 6.0 + float(k)
				var c: Vector2 = at + d * r * (0.5 + 2.2 * go)
				var size: float = (3.5 + float(k % 3) * 2.0) * fade + 1.0
				var shard := PackedVector2Array([c + Vector2.from_angle(spin) * size * 1.6, c + Vector2.from_angle(spin + 2.3) * size, c + Vector2.from_angle(spin + 4.0) * size * 0.8])
				draw_colored_polygon(shard, Color(0.80, 0.96, 1.0, 0.95 * fade))
			glows.append([at, r * 2.2, Color(0.6, 0.9, 1.0, 0.5 * fade)])
		"parry_flash":
			draw_arc(at, r * (0.25 + 0.75 * go), 0.0, TAU, 48, Color(0.80, 0.97, 1.0, 0.9 * fade), 3.0, true)
			for k in 6:
				var d := Vector2.from_angle(float(k) * TAU / 6.0)
				var tip: Vector2 = at + d * r * (0.3 + 0.7 * go)
				draw_line(tip - d * 12.0, tip + d * 6.0, Color(1, 1, 1, 0.9 * fade), 2.0, true)
			glows.append([at, r * 0.8, Color(0.6, 0.9, 1.0, 0.4 * fade)])
		"parry_return":
			for arm in 3:
				var d := Vector2.from_angle(float(arm) * PI / 3.0)
				draw_line(at - d * (6.0 + 8.0 * go), at + d * (6.0 + 8.0 * go), Color(1, 1, 1, 0.9 * fade), 1.6, true)
			draw_circle(at, 5.0 * fade + 1.0, Color(0.8, 0.96, 1.0, 0.8 * fade))
		"ice_stasis":
			draw_arc(at, r * (1.0 + 1.6 * go), 0.0, TAU, 40, Color(0.80, 0.96, 1.0, 0.85 * fade), 4.0 * fade + 1.0, true)
			glows.append([at, r * 2.0, Color(0.6, 0.9, 1.0, 0.55 * fade)])
		"ice_nova":
			# The ice wave of 순간 동결 running out over the field.
			var reach: float = r * (0.1 + 0.9 * go)
			draw_arc(at, reach, 0.0, TAU, 96, Color(0.80, 0.96, 1.0, 0.85 * fade), 10.0 * fade + 2.0, true)
			draw_arc(at, reach * 0.94, 0.0, TAU, 96, Color(1, 1, 1, 0.6 * fade), 2.0, true)
			for k in 24:
				var d := Vector2.from_angle(float(k) * TAU / 24.0)
				draw_line(at + d * reach * 0.9, at + d * (reach + 14.0 * fade), Color(0.9, 0.98, 1.0, 0.8 * fade), 2.0, true)

## The ice coat over a body (any cold: a cold zone, 냉기 궤적, 얼음 광선, a thaw, and under the crystal block of a freeze).
func _draw_ice_coat(enemy: Dictionary, radius: float, time: float) -> void:
	var polys: Array = _coat_polys(enemy)
	if polys.is_empty():
		var blob := PackedVector2Array()
		for i in 12: blob.append(Vector2(enemy.pos) + Vector2.from_angle(float(i) * TAU / 12.0) * radius * 0.82 * (1.0 + 0.08 * sin(float(int(enemy.id)) + float(i) * 2.3)))
		polys = [blob]
	var seed_value: float = float(int(enemy.id))
	# A body of many small pieces (the 공허 지뢰's spikes, user report 2026-10-21: a white mess) is iced as one: its outline
	# gets a light coat, no cracks per piece and no frost needles on spikes that are sharp already.
	var many := polys.size() > 6 or _coat_crowd
	var tris := _coat_tris(enemy, polys)
	if many:
		var whole: Array = _coat_outline(enemy, polys)
		var whole_tris := _coat_tris(enemy, whole) if not _coat_crowd else tris
		for w in whole.size():
			var shape: PackedVector2Array = whole[w]
			if w >= whole_tris.size() or (whole_tris[w] as PackedInt32Array).is_empty(): continue
			_batch_fill(shape, whole_tris[w], Color(0.60, 0.88, 1.0, 0.26))
			var closed := PackedVector2Array(shape)
			closed.append(shape[0])
			draw_polyline(closed, Color(0.88, 0.98, 1.0, 0.85), 1.4, false)
		_batch_flush()
		glows.append([enemy.pos, radius * 1.0, Color(0.5, 0.85, 1.0, 0.12)])
		return
	var lines_after: Array = []
	for p in polys.size():
		var poly: PackedVector2Array = polys[p]
		var tri: PackedInt32Array = tris[p] if p < tris.size() else PackedInt32Array()
		if tri.is_empty(): continue
		var middle := Vector2.ZERO
		for point: Vector2 in poly: middle += point
		middle /= float(poly.size())
		_batch_fill(poly, tri, Color(0.60, 0.88, 1.0, 0.40))
		var inner := PackedVector2Array()
		for point: Vector2 in poly: inner.append(middle.lerp(point, 0.62))
		_batch_fill(inner, tri, Color(0.90, 0.98, 1.0, 0.20))
		# Frost cracks from the middle to two corners, bent once (drawn after the fills, below).
		for k in 2:
			var corner: Vector2 = poly[(k * poly.size() / 2 + int(seed_value)) % poly.size()]
			var bend: Vector2 = middle.lerp(corner, 0.5) + (corner - middle).orthogonal() * 0.12 * sin(seed_value + float(k) * 2.0)
			lines_after.append([PackedVector2Array([middle, bend, middle.lerp(corner, 0.92)]), Color(0.95, 1.0, 1.0, 0.75), 1.0])
		var ring := PackedVector2Array(poly)
		ring.append(poly[0])
		lines_after.append([ring, Color(0.80, 0.96, 1.0, 0.75), 1.2])
	_batch_flush()
	for line: Array in lines_after: draw_polyline(line[0], line[1], float(line[2]), false)
	# The body's outline: a bright icy rim with frost needles pointing out.
	var outline: Array = _coat_outline(enemy, polys)
	for edge_poly: PackedVector2Array in outline:
		var closed := PackedVector2Array(edge_poly)
		closed.append(edge_poly[0])
		draw_polyline(closed, Color(0.55, 0.85, 1.0, 0.35), 4.0, false)
		draw_polyline(closed, Color(0.88, 0.98, 1.0, 0.95), 1.6, false)
		var centre := Vector2.ZERO
		for point: Vector2 in edge_poly: centre += point
		centre /= float(edge_poly.size())
		var step := maxi(1, edge_poly.size() / 9)
		for i in range(0, edge_poly.size(), step):
			var at: Vector2 = edge_poly[i]
			var out := (at - centre).normalized()
			var length := 3.0 + 3.0 * absf(sin(seed_value * 1.3 + float(i) * 1.9))
			var side := out.orthogonal() * 1.6
			_batch_tri(at + side, at + out * length, at - side, Color(0.92, 0.99, 1.0, 0.9))
		# Glints at three corners.
		for k in 3:
			var glint: Vector2 = edge_poly[(k * edge_poly.size() / 3 + int(seed_value) * 3) % edge_poly.size()].lerp(centre, 0.25)
			var tw: float = maxf(0.0, sin(time * 3.0 + float(k) * 2.1 + seed_value))
			if tw <= 0.05: continue
			draw_line(glint - Vector2(4, 0) * tw, glint + Vector2(4, 0) * tw, Color(1, 1, 1, 0.9 * tw), 1.4, false)
			draw_line(glint - Vector2(0, 4) * tw, glint + Vector2(0, 4) * tw, Color(1, 1, 1, 0.9 * tw), 1.4, false)
	_batch_flush()
	glows.append([enemy.pos, radius * 1.2, Color(0.5, 0.85, 1.0, 0.16)])

## 빙결 (Freeze, 2026-12-11 user: "1발도 안맞았을 때 1발 맞았을 때 2발 맞을 때" each look different): the enemy sits inside a crystal
## of ice. 0 hits: a whole clear crystal with a bright rim, facets and a shine. 1 hit: three big cracks run from where it was struck.
## 2 hits: it is splitting apart -- cracks everywhere, two chunks of the rim gone, the rim flickering and splinters falling off.
## Real time drives the flicker and the splinters (the world clock stands still under 절대영도).
func _draw_ice_block(enemy: Dictionary, radius: float, stage: int) -> void:
	var c := Vector2(enemy.pos)
	var hits := clampi(stage, 0, 2)
	var seed_value: float = float(int(enemy.id))
	var now: float = float(Time.get_ticks_msec()) * 0.001
	var crystal := PackedVector2Array()
	for i in 7:
		var reach: float = radius * (1.28 + 0.16 * absf(sin(seed_value * 1.7 + float(i) * 2.3)))
		crystal.append(c + Vector2.from_angle(float(i) * TAU / 7.0 + seed_value * 0.37) * reach)
	var flicker: float = 0.5 + 0.5 * sin(now * 22.0 + seed_value) if hits == 2 else 0.0
	var fill := Color(0.52, 0.84, 1.0, [0.40, 0.34, 0.28][hits])
	var halo := Color(0.40, 0.75, 1.0, 0.30)
	for i in crystal.size():
		var a: Vector2 = crystal[i]
		var b: Vector2 = crystal[(i + 1) % crystal.size()]
		# A halo just outside the rim (in place of a wide line under it), then the crystal itself as a fan.
		var a_out: Vector2 = c.lerp(a, 1.08)
		var b_out: Vector2 = c.lerp(b, 1.08)
		_ice_tri(a, b, b_out, halo)
		_ice_tri(a, b_out, a_out, halo)
		_ice_tri(c, a, b, fill)
	# Facets: from each corner to a point a little up and left of the middle, where the light catches.
	var heart: Vector2 = c + Vector2(-0.18, -0.22) * radius
	for i in crystal.size(): _ice_line(false, crystal[i], heart, Color(0.88, 0.98, 1.0, 0.30))
	_ice_tri(crystal[0].lerp(heart, 0.15), crystal[1].lerp(heart, 0.15), heart.lerp(crystal[1], 0.25), Color(1, 1, 1, 0.22 if hits < 2 else 0.12))
	# The rim: whole at 0 and 1 hits; at 2 hits two edges are gone (chipped off).
	var rim_tone: Color = Color(0.90, 0.99, 1.0, 0.95).lerp(Color.WHITE, flicker)
	var gone := {}
	if hits == 2:
		gone[int(seed_value) % 7] = true
		gone[(int(seed_value) + 3) % 7] = true
	for i in crystal.size():
		if not gone.has(i): _ice_line(true, crystal[i], crystal[(i + 1) % crystal.size()], rim_tone)
	# Cracks from the struck spot: 3 big ones at 1 hit, 7 with forks at 2 hits; a dark line under each so they read on light ice.
	if hits >= 1:
		var struck: Vector2 = c + Vector2.from_angle(seed_value * 2.1) * radius * 0.35
		var count := 3 if hits == 1 else 7
		for k in count:
			var tip: Vector2 = crystal[(k * 2 + int(seed_value)) % crystal.size()]
			var bend: Vector2 = struck.lerp(tip, 0.5) + (tip - struck).orthogonal() * 0.12 * sin(seed_value + float(k) * 1.9)
			var end: Vector2 = struck.lerp(tip, 0.97)
			_ice_line(true, struck, bend, Color(0.10, 0.30, 0.55, 0.55))
			_ice_line(true, bend, end, Color(0.10, 0.30, 0.55, 0.55))
			_ice_line(false, struck, bend, Color(1, 1, 1, 0.98))
			_ice_line(false, bend, end, Color(1, 1, 1, 0.98))
			if hits == 2:
				var fork: Vector2 = bend + (tip - struck).rotated(0.8 * (1.0 if k % 2 == 0 else -1.0)) * 0.28
				_ice_line(false, bend, fork, Color(1, 1, 1, 0.85))
		var dot: float = 3.0 + 1.5 * float(hits)
		for k in 6: _ice_tri(struck, struck + Vector2.from_angle(float(k) * TAU / 6.0) * dot, struck + Vector2.from_angle(float(k + 1) * TAU / 6.0) * dot, Color(1, 1, 1, 0.9))
	if hits == 2:
		# Splinters falling from the gaps.
		for k in 3:
			var fall: float = fposmod(now * 0.9 + float(k) * 0.33 + seed_value * 0.1, 1.0)
			var from_gap: Vector2 = crystal[(int(seed_value) + 3 * (k % 2)) % crystal.size()]
			var at: Vector2 = from_gap + Vector2(4.0 * sin(float(k) * 3.0), 26.0 * fall)
			var size: float = 3.5 * (1.0 - fall) + 1.0
			var tone := Color(0.85, 0.97, 1.0, 0.9 * (1.0 - fall))
			_ice_tri(at + Vector2(0, -size), at + Vector2(size * 0.6, 0), at + Vector2(0, size), tone)
			_ice_tri(at + Vector2(0, -size), at + Vector2(0, size), at + Vector2(-size * 0.6, 0), tone)
	glows.append([c, radius * 1.7, Color(0.55, 0.88, 1.0, 0.20 + 0.25 * flicker)])

## The frozen enemies' ice is gathered over the frame and drawn in three calls (ICE batches below), not ~30 per enemy: 절대영도
## freezes every enemy at once (review 2026-12-12: 100 frozen meteors were thousands of draw calls).
var _ice_points := PackedVector2Array()
var _ice_colours := PackedColorArray()
var _ice_thick := PackedVector2Array()
var _ice_thick_colours := PackedColorArray()
var _ice_thin := PackedVector2Array()
var _ice_thin_colours := PackedColorArray()

func _ice_tri(a: Vector2, b: Vector2, c: Vector2, colour: Color) -> void:
	_ice_points.append_array(PackedVector2Array([a, b, c]))
	_ice_colours.append_array(PackedColorArray([colour, colour, colour]))

func _ice_line(thick: bool, a: Vector2, b: Vector2, colour: Color) -> void:
	if thick:
		_ice_thick.append_array(PackedVector2Array([a, b]))
		_ice_thick_colours.append(colour)
	else:
		_ice_thin.append_array(PackedVector2Array([a, b]))
		_ice_thin_colours.append(colour)

func _flush_ice() -> void:
	if not _ice_points.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), EnemyBars.order(_ice_points.size()), _ice_points, _ice_colours)
	if _ice_thick.size() >= 2: draw_multiline_colors(_ice_thick, _ice_thick_colours, 2.6)
	if _ice_thin.size() >= 2: draw_multiline_colors(_ice_thin, _ice_thin_colours, 1.4)
	_ice_points = PackedVector2Array(); _ice_colours = PackedColorArray()
	_ice_thick = PackedVector2Array(); _ice_thick_colours = PackedColorArray()
	_ice_thin = PackedVector2Array(); _ice_thin_colours = PackedColorArray()

## `count` cracks running from `middle` toward the corners of `poly`, each bent twice; from three on, every second one forks.
func _ice_cracks(middle: Vector2, poly: PackedVector2Array, count: int, seed_value: float, tone: Color) -> void:
	if count <= 0 or poly.size() < 3: return
	for k in count:
		var corner: Vector2 = poly[(k * poly.size() / count + int(seed_value) * 7) % poly.size()]
		var side: Vector2 = (corner - middle).orthogonal() * 0.14
		var one: Vector2 = middle.lerp(corner, 0.35) + side * sin(seed_value + float(k) * 1.7)
		var two: Vector2 = middle.lerp(corner, 0.68) - side * cos(seed_value * 0.7 + float(k))
		var tip: Vector2 = middle.lerp(corner, 0.95)
		draw_polyline(PackedVector2Array([middle, one, two, tip]), tone, 1.5 if count > 3 else 1.3, true)
		if count >= 3 and k % 2 == 0:
			var fork: Vector2 = two + (tip - one).rotated(0.7) * 0.35
			draw_line(two, fork, Color(tone, tone.a * 0.8), 1.0, true)

## A frozen boss keeps its own picture (bodies are drawn by their kinds): a ring of ice round it that cracks the same way.
func _draw_boss_ice(enemy: Dictionary, radius: float, stage: int) -> void:
	var centre := Vector2(enemy.pos)
	var hits := clampi(stage, 0, 2)
	var seed_value: float = float(int(enemy.id))
	var ring := PackedVector2Array()
	for i in 14: ring.append(centre + Vector2.from_angle(float(i) * TAU / 14.0 + 0.1) * radius * (1.08 + 0.05 * sin(seed_value + float(i) * 2.7)))
	var flicker: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.02) if hits == 2 else 0.0
	var closed := PackedVector2Array(ring)
	closed.append(ring[0])
	draw_polyline(closed, Color(0.62, 0.92, 1.0, 0.30), 9.0, true)
	draw_polyline(closed, Color(0.92, 0.99, 1.0, 0.95).lerp(Color.WHITE, flicker), 2.6, true)
	for i in ring.size():
		if i % 2 == 0: draw_line(ring[i], centre.lerp(ring[i], 0.86), Color(0.85, 0.97, 1.0, 0.55), 1.4, true) # facets toward the body
	_ice_cracks(centre, ring, [0, 4, 8][hits], seed_value, Color(1, 1, 1, 0.85))
	glows.append([centre, radius * 1.4, Color(0.55, 0.88, 1.0, 0.25 + 0.25 * flicker)])

## Fire on a burning enemy (user request 2026-10-22: the old big red disc looked wrong): like the ice, it follows the drawn body.
## Every piece glows from inside, deep red to orange, with molten cracks from its middle; the outline burns orange; flame tongues
## lick up from the upper edge of the outline and embers rise off it.
## Replay caches for the fire coat and the enemy bars (performance, 2026-10-22: with every enemy burning these were the largest
## costs, all GDScript per piece). In a crowd (`_body_every` > 1) what was drawn is recorded relative to the enemy and replayed,
## moved, until the body cache's next redraw; a bar is replayed while its look (filled pixels, ghost, maximum) is unchanged.
class Recording:
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var lines: Array = [] # [points, colour, width]
	var spots: Array = []
	var at := Vector2.ZERO
	var frame := 0
var _rec: Recording = null
var _fire_recs: Dictionary = {}
var _bar_recs: Dictionary = {}

func _rec_polyline(points: PackedVector2Array, colour: Color, width: float) -> void:
	draw_polyline(points, colour, width, false)
	if _rec != null: _rec.lines.append([points, colour, width])

func _draw_line_groups(lines: Array) -> void:
	var groups: Array[Dictionary] = []
	for line: Array in lines:
		var colour: Color = line[1]
		var width: float = float(line[2])
		if _rec != null: _rec.lines.append(line)
		var group: Dictionary = {}
		for candidate: Dictionary in groups:
			if candidate.colour == colour and is_equal_approx(float(candidate.width), width):
				group = candidate
				break
		if group.is_empty():
			group = {"colour": colour, "width": width, "points": PackedVector2Array()}
			groups.append(group)
		var source: PackedVector2Array = line[0]
		var pairs: PackedVector2Array = group.points
		for index in source.size() - 1:
			pairs.append(source[index])
			pairs.append(source[index + 1])
		group.points = pairs
	for group: Dictionary in groups:
		if (group.points as PackedVector2Array).size() >= 2:
			draw_multiline(group.points, group.colour, float(group.width), false)

func _replay(rec: Recording, at: Vector2) -> void:
	var by := at - rec.at
	var move := Transform2D(0.0, by)
	if not rec.points.is_empty(): RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), EnemyBars.order(rec.points.size()), move * rec.points, rec.colours)
	# A cached fire coat contains many cracks and rims. Replaying each polyline separately recreated most of its draw-call cost.
	# Join disconnected segments that share colour and width into one multiline submission; geometry and appearance stay identical.
	var line_groups: Array[Dictionary] = []
	for line: Array in rec.lines:
		var colour: Color = line[1]
		var width: float = float(line[2])
		var group: Dictionary = {}
		for candidate: Dictionary in line_groups:
			if candidate.colour == colour and is_equal_approx(float(candidate.width), width):
				group = candidate
				break
		if group.is_empty():
			group = {"colour": colour, "width": width, "points": PackedVector2Array()}
			line_groups.append(group)
		var moved: PackedVector2Array = move * PackedVector2Array(line[0])
		var pairs: PackedVector2Array = group.points
		for index in moved.size() - 1:
			pairs.append(moved[index])
			pairs.append(moved[index + 1])
		group.points = pairs
	for group: Dictionary in line_groups:
		if (group.points as PackedVector2Array).size() >= 2:
			draw_multiline(group.points, group.colour, float(group.width), false)
	for spot: Array in rec.spots: glows.append([Vector2(spot[0]) + by, spot[1], spot[2]])

func _draw_fire_coat(enemy: Dictionary, radius: float, time: float) -> void:
	if _body_every <= 1:
		_draw_fire_coat_now(enemy, radius, time)
		return
	var id := int(enemy.id)
	var frame := Engine.get_frames_drawn()
	var old: Recording = _fire_recs.get(id)
	if old != null and frame >= old.frame and frame - old.frame < _body_every:
		if perf_on: perf.fire_hit = float(perf.get("fire_hit", 0.0)) + 1.0
		_replay(old, Vector2(enemy.pos))
		return
	_rec = Recording.new()
	_rec.at = Vector2(enemy.pos)
	_rec.frame = frame
	var glow_count := glows.size()
	_draw_fire_coat_now(enemy, radius, time)
	_rec.spots = glows.slice(glow_count)
	_fire_recs[id] = _rec
	_rec = null

func _draw_fire_coat_now(enemy: Dictionary, radius: float, time: float) -> void:
	var polys: Array = _coat_polys(enemy)
	if polys.is_empty():
		var blob := PackedVector2Array()
		for i in 12: blob.append(Vector2(enemy.pos) + Vector2.from_angle(float(i) * TAU / 12.0) * radius * 0.82)
		polys = [blob]
	var seed_value: float = float(int(enemy.id))
	var flicker: float = 0.5 + 0.5 * sin(time * 9.0 + seed_value)
	var many := polys.size() > 6 or _coat_crowd
	var tris := _coat_tris(enemy, polys)
	var fire_lines: Array = []
	for p in polys.size():
		var poly: PackedVector2Array = polys[p]
		var tri: PackedInt32Array = tris[p] if p < tris.size() else PackedInt32Array()
		if tri.is_empty(): continue
		var middle := Vector2.ZERO
		for point: Vector2 in poly: middle += point
		middle /= float(poly.size())
		_batch_fill(poly, tri, Color(1.0, 0.22, 0.04, 0.22 + 0.08 * flicker))
		if many: continue
		var inner := PackedVector2Array()
		for point: Vector2 in poly: inner.append(middle.lerp(point, 0.5))
		_batch_fill(inner, tri, Color(1.0, 0.6, 0.15, 0.20 + 0.10 * flicker))
		for k in 2:
			var corner: Vector2 = poly[(k * poly.size() / 2 + int(seed_value)) % poly.size()]
			var bend: Vector2 = middle.lerp(corner, 0.5) + (corner - middle).orthogonal() * 0.15 * sin(seed_value + float(k))
			var crack := PackedVector2Array([middle, bend, middle.lerp(corner, 0.9)])
			fire_lines.append([crack, Color(1.0, 0.45, 0.08, 0.9), 2.2])
			fire_lines.append([crack, Color(1.0, 0.92, 0.6, 0.85 * (0.6 + 0.4 * flicker)), 0.9])
	_batch_flush()
	var outline: Array = _coat_outline(enemy, polys)
	for edge_poly: PackedVector2Array in outline:
		var closed := PackedVector2Array(edge_poly)
		closed.append(edge_poly[0])
		fire_lines.append([closed, Color(1.0, 0.30, 0.06, 0.45), 4.0])
		fire_lines.append([closed, Color(1.0, 0.70, 0.30, 0.9), 1.4])
		# Flame tongues from the upper part of the outline, swaying.
		var step := maxi(1, edge_poly.size() / 10)
		for i in range(0, edge_poly.size(), step):
			var at: Vector2 = edge_poly[i]
			if at.y > Vector2(enemy.pos).y + radius * 0.2: continue
			var phase := fposmod(time * 2.2 + float(i) * 0.37 + seed_value * 0.1, 1.0)
			var tall := radius * (0.25 + 0.35 * sin(phase * PI))
			var sway := sin(time * 6.0 + float(i)) * radius * 0.08
			var top := at + Vector2(sway, -tall)
			var side := Vector2(radius * 0.08, 0)
			_batch_tri(at - side, top, at + side, Color(1.0, 0.42, 0.08, 0.55 * sin(phase * PI)))
			_batch_tri(at - side * 0.45, at.lerp(top, 0.6), at + side * 0.45, Color(1.0, 0.88, 0.5, 0.7 * sin(phase * PI)))
	_draw_line_groups(fire_lines)
	for k in (0 if _coat_crowd else 5):
		var cycle: float = fposmod(time * 0.9 + float(k) * 0.2 + seed_value * 0.1, 1.0)
		var ember: Vector2 = Vector2(enemy.pos) + Vector2(sin(float(k) * 2.3 + seed_value) * radius * 0.7 + sin(time * 3.0 + float(k)) * 4.0, -radius * (0.5 + 1.3 * cycle))
		draw_circle(ember, 1.8 * (1.0 - cycle) + 0.6, Color(1.0, 0.75, 0.3, 0.85 * (1.0 - cycle)))
	# 태양 폭발's own fire is a deeper, darker red (user request 2026-10-22).
	if float(enemy.get("ult_burn_until", 0.0)) > float(state.elapsed):
		for p in polys.size():
			if p < tris.size() and not (tris[p] as PackedInt32Array).is_empty(): _batch_fill(polys[p], tris[p], Color(0.55, 0.0, 0.04, 0.35 + 0.1 * flicker))
		glows.append([enemy.pos, radius * 1.8, Color(0.85, 0.02, 0.06, 0.35)])
	_batch_flush()
	glows.append([enemy.pos, radius * 1.6, Color(1.0, 0.3, 0.06, 0.22 + 0.08 * flicker)])

## The flamethrower's area, drawn exactly where it burns (user request 2026-10-23: the fire did not show its range): the 60-degree
## cone (or the full circle with 전방위 화염) out to state.flame_reach() -- the same function the hit test uses, so range cards widen
## the picture too. A hot-to-red fill, flame bands rolling outward and a bright rim at the reach; it eases in and out with the trigger.
var _flame_show := 0.0
func _draw_flame_area() -> void:
	if state == null or not state.kit_flag("flame_gun"): return
	_flame_show = move_toward(_flame_show, 1.0 if state.flame_on else 0.0, get_process_delta_time() * (8.0 if state.flame_on else 4.0))
	if _flame_show <= 0.01: return
	var at: Vector2 = state.player
	var reach: float = state.flame_reach()
	var ring: bool = state.StartUpgrades.active(state, "su_flare_ring")
	var facing: float = Vector2(state.aim).angle() if Vector2(state.aim).length_squared() > 0.0 else -PI * 0.5
	var half: float = PI if ring else float(state.flame_half_angle())
	var red: float = 0.75 if state.ult_fire > 0.0 else 0.0
	var deep := Color(1.0, 0.12, 0.04)
	var steps := 72 if ring else maxi(1, ceili(half * 2.0 / deg_to_rad(5.0)))
	var a0 := facing - half
	var a1 := facing + half
	var t: float = float(state.elapsed)
	var show := _flame_show
	if state.ship_module != null and state.ship_module.breath_on():
		# 용의 숨결: the jets themselves (the same shape the hit test uses), hot at the nozzle, red at the far end.
		for shape: PackedVector2Array in state.ship_module.jet_shapes():
			var hot := Color(Color(1.0, 0.9, 0.55).lerp(deep, red * 0.6), 0.45 * show)
			var cold := Color(Color(1.0, 0.3, 0.08).lerp(deep, red), 0.22 * show)
			draw_polygon(shape, PackedColorArray([hot, cold, cold, hot]))
			var rim := PackedVector2Array(shape)
			rim.append(shape[0])
			draw_polyline(rim, Color(1.0, 0.72, 0.32, 0.55 * show), 1.5, true)
		return
	var laser_flame: bool = state.stat("perk_laser") > 0.0
	var bounce: bool = state.stat("perk_bounce") > 0.0
	var flame_rays: Array = state.flame_fan_segments() if bounce or laser_flame else []

	# 레이저 특전은 화염 위에 선을 덧씌우는 것이 아니라 화염 자체를
	# 정확히 5도 간격의 광선 부채꼴로 교체한다. 각 광선은 자기 충돌점에서
	# 반사되므로 중앙 한 점에서 거대한 두 번째 부채꼴이 생기지 않는다.
	if laser_flame:
		for segments: Array in flame_rays:
			for segment: Dictionary in segments:
				var reflected: bool = bool(segment.reflected)
				var outer := Color(1.0, 0.22 if reflected else 0.38, 0.04, (0.38 if reflected else 0.48) * show)
				var core := Color(1.0, 0.92, 0.58, (0.82 if reflected else 0.95) * show)
				draw_line(segment.from, segment.to, outer, 4.5, true)
				draw_line(segment.from, segment.to, core, 1.35, true)
		return

	# Primary flame fill. With reflection, every sampled boundary ray is clipped
	# independently at its first wall, so the fire never draws through the arena.
	var fill := PackedVector2Array([at])
	var fill_colours := PackedColorArray([Color(Color(1.0, 0.9, 0.55).lerp(deep, red * 0.6), (0.30 if ring else 0.45) * show)])
	for k in (steps if ring else steps + 1):
		var direction := Vector2.from_angle(lerpf(a0, a1, float(k) / float(steps)))
		var endpoint := at + direction * reach
		if bounce:
			var ray_segments: Array = flame_rays[k]
			endpoint = Vector2((ray_segments[0] as Dictionary).to)
		fill.append(endpoint)
		fill_colours.append(Color(Color(1.0, 0.3, 0.08).lerp(deep, red), (0.16 if ring else 0.22) * show)) # 2026-10-28: the ring showed only its flames
	if ring:
		var indices := PackedInt32Array()
		for k in steps: indices.append_array(PackedInt32Array([0, k + 1, (k + 1) % steps + 1]))
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, fill, fill_colours)
	else:
		draw_polygon(fill, fill_colours)

	if bounce:
		# 2026-10-28 (user: the reflection still looked odd -- a comb of thick stripes): the reflected flame is one filled sheet like
		# the primary, quad by quad between neighbouring reflected rays that left the same wall, hot at the wall and fading to the
		# end; only a faint rim marks its far edge. Every quad now shares one triangle batch instead of issuing its own draw calls.
		var hot := Color(Color(1.0, 0.55, 0.15).lerp(deep, red * 0.6), 0.30 * show)
		var cold := Color(Color(1.0, 0.25, 0.06).lerp(deep, red), 0.0)
		var reflected_points := PackedVector2Array()
		var reflected_colours := PackedColorArray()
		var reflected_rim := PackedVector2Array()
		var reflected_rim_colours := PackedColorArray()
		for k in flame_rays.size() - 1:
			var ra: Array = flame_rays[k]
			var rb: Array = flame_rays[k + 1]
			if ra.size() < 2 or rb.size() < 2: continue
			var sa: Dictionary = ra[1]
			var sb: Dictionary = rb[1]
			# Same wall only: a pair split by a corner would draw a sheet across the corner.
			var same_wall: bool = absf(Vector2(sa.from).x - Vector2(sb.from).x) < 1.0 or absf(Vector2(sa.from).y - Vector2(sb.from).y) < 1.0
			if not same_wall: continue
			reflected_points.append_array(PackedVector2Array([sa.from, sa.to, sb.to, sa.from, sb.to, sb.from]))
			reflected_colours.append_array(PackedColorArray([hot, cold, cold, hot, cold, hot]))
			reflected_rim.append_array(PackedVector2Array([sa.to, sb.to]))
			var rim_colour := Color(1.0, 0.7, 0.3, 0.22 * show)
			reflected_rim_colours.append(rim_colour)
		if not reflected_points.is_empty():
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), EnemyBars.order(reflected_points.size()), reflected_points, reflected_colours)
		if not reflected_rim.is_empty(): draw_multiline_colors(reflected_rim, reflected_rim_colours, 1.5, true)
	else:
		# The unreflected flame keeps its broad rolling bands and hot rim.
		for k in (3 if ring else 4): # the ring rolls too (2026-10-28 user: its area had vanished), a little softer
			var phase := fposmod(t * 2.6 + float(k) * 0.25, 2.0 if state.stat("perk_boomerang") > 0.0 else 1.0)
			var u := 1.0 - absf(phase - 1.0) if state.stat("perk_boomerang") > 0.0 else phase
			var r := reach * (0.15 + 0.85 * u)
			var tone := Color(1.0, 0.85, 0.4).lerp(Color(1.0, 0.25, 0.05), u).lerp(deep, red)
			draw_arc(at, r, a0, a1, steps, Color(tone, (0.38 if ring else 0.55) * (1.0 - u) * show), 6.0 + 10.0 * u, false)
		draw_arc(at, reach, a0, a1, steps, Color(Color(1.0, 0.75, 0.35).lerp(deep, red * 0.7), (0.75 if ring else 0.9) * show), 2.5, false)
	glows.append([at + Vector2.from_angle(facing) * reach * (0.0 if ring else 0.45), reach * 0.7, Color(Color(1.0, 0.45, 0.12).lerp(deep, red), (0.18 if ring else 0.30) * show)])

## Light meteors for integrated graphics (2026-10-23: the school laptop is GPU-bound, and the GPU cost is the many small faceted shapes
## and ~1,200 draw calls, not the pixel count -- 720p saved only ~30%). On the lowest quality level every meteor but the bosses is a
## two-tone faceted gem (a lit and a shaded half) with a rim, and all of them go out as one triangle batch and one line batch.
var _lite_points := PackedVector2Array()
var _lite_colours := PackedColorArray()
var _lite_lines := PackedVector2Array()
var _lite_line_colours := PackedColorArray()

func lite_bodies() -> bool:
	return quality >= 3

## Whether this enemy is drawn as a plain lite body (quality 3): not bosses, heal crystals or what a boss calls up.
func _lite_drawn(enemy: Dictionary, kind: int) -> bool:
	return lite_bodies() and kind not in state.BossFlow.KINDS and not enemy.get("heal_crystal", false) and not enemy.get("boss_summoned", false)

## The lite body's rim: a seven-cornered stone round `at`. The status coats, the hit flash and the aim outline follow this same
## rim at quality 3, since there is no crystal drawing to read the shape from (P2-03: the ice coat fits the body there).
func _lite_rim(enemy: Dictionary, at: Vector2) -> PackedVector2Array:
	var r: float = float(enemy.radius) * DRAW_SCALE
	var turn: float = float(enemy.get("rotation", 0.0)) + float(int(enemy.id) % 16) * 0.39
	var rim := PackedVector2Array()
	for k in LITE_SIDES: rim.append(at + Vector2.from_angle(turn + float(k) * TAU / float(LITE_SIDES)) * r * (0.86 + 0.14 * absf(sin(float(int(enemy.id) * 7 + k * 13)))))
	return rim

const LITE_SIDES := 7

func _lite_body(enemy: Dictionary, kind: int, at: Vector2, hit: float) -> void:
	var colour: Color = NeonKinds.colour_of(kind) if kind in NeonKinds.KINDS else (NeonSpecials.colour_of(kind == 5) if kind in Special.DASH_KINDS else ORDINARY_NAME_COLOUR.get(kind, Special.COLORS.get(kind, Color(0.7, 0.6, 1.0))))
	if bool(enemy.get("infected",false)): colour = INFECTED
	var sides := LITE_SIDES
	var lit := colour.lerp(Color.WHITE, 0.35 + 0.5 * hit)
	var shade := colour.darkened(0.45).lerp(Color.WHITE, 0.4 * hit)
	var rim := _lite_rim(enemy, at)
	for k in sides:
		var j := (k + 1) % sides
		var face_lit: bool = (rim[k] - at).dot(Vector2(-0.55, -0.85)) > 0.0
		_lite_points.append_array(PackedVector2Array([at, rim[k], rim[j]]))
		var c := lit if face_lit else shade
		_lite_colours.append_array(PackedColorArray([c, c, c]))
		_lite_lines.append_array(PackedVector2Array([rim[k], rim[j]]))
		_lite_line_colours.append(colour.lerp(Color.WHITE, 0.6))

var _lite_frame: Array = []
func _flush_lite_bodies() -> void:
	_lite_frame = [_lite_points, _lite_colours, _lite_lines, _lite_line_colours]
	_lite_points = PackedVector2Array(); _lite_colours = PackedColorArray()
	_lite_lines = PackedVector2Array(); _lite_line_colours = PackedColorArray()

func _draw_lite_layer() -> void:
	if _lite_frame.is_empty(): return
	var points: PackedVector2Array = _lite_frame[0]
	if not points.is_empty():
		RenderingServer.canvas_item_add_triangle_array(lite_layer.get_canvas_item(), EnemyBars.order(points.size()), points, _lite_frame[1])
	var lines: PackedVector2Array = _lite_frame[2]
	if not lines.is_empty(): lite_layer.draw_multiline_colors(lines, _lite_frame[3], 1.5)

func _flame_tri(points: PackedVector2Array, colours: PackedColorArray, a: Vector2, b: Vector2, c: Vector2, colour: Color) -> void:
	points.append_array(PackedVector2Array([a, b, c]))
	colours.append_array(PackedColorArray([colour, colour, colour]))

func _flame_quad(points: PackedVector2Array, colours: PackedColorArray, a: Vector2, b: Vector2, width: float, colour: Color) -> void:
	var delta := b - a
	if delta.length_squared() <= 0.0001: return
	var side := delta.normalized().orthogonal() * width * 0.5
	_flame_tri(points, colours, a - side, b - side, b + side, colour)
	_flame_tri(points, colours, a - side, b + side, a + side, colour)

func _flame_disc(points: PackedVector2Array, colours: PackedColorArray, at: Vector2, radius: float, colour: Color) -> void:
	const SIDES := 8
	for side in SIDES:
		_flame_tri(points, colours, at, at + Vector2.from_angle(TAU * float(side) / SIDES) * radius,
			at + Vector2.from_angle(TAU * float(side + 1) / SIDES) * radius, colour)

## All flame tongues share one triangle batch. Returning and reflected puffs still use their simulated positions and folded tails;
## only the former per-puff line/circle draw calls are consolidated.
func _draw_flame_puffs(glows: Array) -> void:
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var step_puffs := 1 if quality < 2 else 2
	for k in range(0, state.flame_puffs.size(), step_puffs):
		var puff: Dictionary = state.flame_puffs[k]
		var returning: bool = bool(puff.get("returning", false))
		var u: float = clampf(float(puff.age) / float(state.FLAME_PUFF_LIFE), 0.0, 1.0)
		if returning and bool(puff.get("turned", false)):
			u = minf(0.86, 0.52 + 0.34 * float(puff.get("return_age", 0.0)) / float(state.FLAME_PUFF_LIFE * 2.0))
		var size: float = 7.0 + 26.0 * u
		var core := Color(1.0, 0.95, 0.75).lerp(Color(1.0, 0.55, 0.12), clampf(u * 2.5, 0.0, 1.0)).lerp(Color(0.75, 0.12, 0.05), clampf(u * 2.0 - 1.0, 0.0, 1.0))
		if state.ult_fire > 0.0: core = core.lerp(Color(1.0, 0.1, 0.04), 0.6)
		var wobble := Vector2(sin(float(state.elapsed) * 30.0 + float(puff.seed) * 20.0), cos(float(state.elapsed) * 27.0 + float(puff.seed) * 13.0)) * 3.0 * u
		var head: Vector2 = Vector2(puff.pos) + wobble
		var tail: Vector2 = head - Vector2(puff.vel) * 0.05 * (1.0 + u)
		if bool(puff.get("bounced", false)):
			var wall_box: Rect2 = (state.bounce_box if state.bounce_box.has_area() else Rect2(state.field)).grow(-4.0)
			if tail.x < wall_box.position.x: tail.x = 2.0 * wall_box.position.x - tail.x
			elif tail.x > wall_box.end.x: tail.x = 2.0 * wall_box.end.x - tail.x
			if tail.y < wall_box.position.y: tail.y = 2.0 * wall_box.position.y - tail.y
			elif tail.y > wall_box.end.y: tail.y = 2.0 * wall_box.end.y - tail.y
		var fade := 1.0 - u * u
		_flame_quad(points, colours, tail, head, size * 1.1, Color(core, 0.5 * fade))
		_flame_disc(points, colours, head, size * 0.55, Color(core, 0.55 * fade))
		if u < 0.55:
			_flame_quad(points, colours, tail.lerp(head, 0.4), head, size * 0.4, Color(1.0, 0.95, 0.75, 0.7 * (1.0 - u / 0.55)))
		if k % 3 == 0 and u < 0.7: glows.append([head, size * 2.2, Color(1.0, 0.5, 0.12, 0.35 * (1.0 - u))])
	if not points.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), EnemyBars.order(points.size()), points, colours)

## The starting upgrades' own marks (2026-10-23): 시간 붕괴's seal (a broken teal clock ring, ticking down, never an ice look),
## 전방위 화염's ring of flame (drawn where it hits), 완벽주의자's focus halo and 가속 항행's speed streaks.
func _draw_start_upgrade_marks() -> void:
	for enemy: Dictionary in state.enemies:
		var seal_left: float = float(enemy.get("seal_until", -1.0)) - float(state.elapsed)
		if seal_left <= 0.0 or enemy.hp <= 0: continue
		var share: float = clampf(seal_left / maxf(0.1, float(enemy.get("seal_length", 5.0))), 0.0, 1.0)
		var fade: float = clampf(seal_left / 0.4, 0.0, 1.0)
		var r: float = float(enemy.radius) * DRAW_SCALE + 10.0
		var teal := Color(0.35, 1.0, 0.9, 0.85 * fade)
		for k in 6: # a clock face cut in pieces
			var a0: float = float(k) * TAU / 6.0 + 0.12
			draw_arc(enemy.pos, r, a0, a0 + TAU / 6.0 - 0.3, 6, teal, 2.0, false)
		draw_arc(enemy.pos, r + 5.0, -PI * 0.5, -PI * 0.5 + TAU * share, 32, Color(teal, 0.6 * fade), 2.0, false)
		var hand: float = float(state.elapsed) * -3.0
		draw_line(enemy.pos, Vector2(enemy.pos) + Vector2.from_angle(hand) * r * 0.6, Color(teal, 0.7 * fade), 2.0, false)
	_draw_flame_area()
	# 플레어's flamethrower (2026-10-23): each puff swells as it flies, white-hot at the nozzle, then orange, red, and a smoky edge.
	# The capped pool is rendered in one triangle batch; low graphics still samples every other puff.
	_draw_flame_puffs(glows)
	if state.flame_on:
		glows.append([Vector2(state.player) + Vector2(state.aim) * 60.0, 90.0, Color(1.0, 0.5, 0.15, 0.35)])
	# Collision rings stay in RunState; the calm range rim above replaces their
	# stacked bright expanding strokes (visual-only, no damage/timing changes).
	if state.ShipKits.focused(state) and state.StartUpgrades.active(state, "su_orion_perfect"):
		var pulse: float = 0.5 + 0.5 * sin(float(state.elapsed) * 5.0)
		# Round the shield bubble, where it is drawn (2026-10-29 user: the ring sat off the bubble).
		var ring_at: Vector2 = state.shield_draw_center()
		var ring_r: float = float(state.shield_draw_radius()) + 6.0 + 3.0 * pulse
		for k in 4:
			var a: float = float(state.elapsed) * 1.5 + float(k) * TAU / 4.0
			draw_arc(ring_at, ring_r, a, a + 0.9, 14, Color(1.0, 0.85, 0.35, 0.8), 3.0, false)
		glows.append([ring_at, ring_r + 30.0, Color(1.0, 0.8, 0.3, 0.25 + 0.15 * pulse)])

## Body cache (performance O12, 2026-10-22): a meteor's body is drawn into its own child canvas and redrawn only every
## `_body_every` frames (1 with few enemies, up to 4 in a thick crowd); between redraws the child just moves with the meteor and its
## glow is replayed, moved by the same amount. The aimed meteor, a meteor flashing from a hit and one whose coat is refreshed are
## drawn directly (their shapes are read off the drawing), as are bosses, charging and dashing bodies.
class BodyNode extends Node2D:
	var painter: Callable
	var glow: Dictionary = {}
	func _draw() -> void:
		var world := get_parent()
		var since := Time.get_ticks_usec() if world.perf_on else 0
		if painter.is_valid(): painter.call(self, glow)
		if world.perf_on: world._perf_add("cached_bodies", since)

var _execute_at := 0.0
var _execute_boss_at := 0.0
var _bodies: Dictionary = {} # id -> {node, at, frame, next_frame, every}
var _body_every := 1
var _body_cache_on := false
var _bodies_seen: Dictionary = {}

func _body_frame_start() -> void:
	var count := 0
	if state != null: count = state.enemies.size()
	_body_every = 1 if count < 15 else (2 if count < 30 else (3 if count < 45 else 4)) # O6: thicker crowds redraw less often
	if quality >= 1: _body_every = 1 if count < 8 else (2 if count < 20 else (3 if count < 35 else 4))
	# 2026-10-29 optimisation: from five meteors the bodies are cached too, redrawn every other frame (motion stays smooth: the
	# cached body moves and turns with its meteor every frame). Real play mostly has 5-15 meteors, where every body was redrawn.
	_body_cache_on = _body_every > 1 or count >= 5
	# Gone meteors lose their canvases.
	for id: int in _bodies.keys():
		if not _bodies_seen.has(id):
			(_bodies[id].node as Node).queue_free()
			_bodies.erase(id)
	# Recordings live while their enemy does (also ones whose body is drawn directly, e.g. a charging dash).
	var alive := {}
	if state != null:
		for enemy: Dictionary in state.enemies: alive[int(enemy.id)] = true
	for table: Dictionary in [_fire_recs, _bar_recs]:
		for id: int in table.keys():
			if not alive.has(id): table.erase(id)
	_bodies_seen = {}

## Draws `enemy`'s body through its cached canvas; false when it must be drawn directly this frame (`direct`).
## Between redraws the cached picture is moved and turned with the meteor (2026-10-23 CPU pass: the painters were the largest CPU cost,
## 2.6 ms in a crowd), so it is redrawn only every `_body_every * 2` frames (meteors entering at different times keep their redraws apart).
## `turn` is the body's turn now; the picture turns by the difference since its redraw (its facet light lags a few frames).
func _cache_body(enemy: Dictionary, direct: bool, painter: Callable, turn: float = 0.0) -> bool:
	var id := int(enemy.id)
	_bodies_seen[id] = true
	var entry: Dictionary = _bodies.get(id, {})
	# 2026-10-29 (user): every infected meteor wears the infected comet's colours -- its whole body is drawn on its own canvas,
	# every frame, through a recolouring shader (black -> deep violet -> violet -> pale lilac by brightness), so no kind keeps
	# its own colours with only a purple part.
	if bool(enemy.get("infected", false)):
		if entry.is_empty():
			var infected_node := BodyNode.new()
			infected_node.show_behind_parent = true
			add_child(infected_node)
			entry = {"node": infected_node, "at": Vector2(enemy.pos), "frame": -999, "next_frame": -999, "every": 2, "turn": turn}
			_bodies[id] = entry
		var body_node: BodyNode = entry.node
		if body_node.material == null: body_node.material = _infected_material()
		body_node.visible = true
		var now := Engine.get_frames_drawn()
		# Redrawn every other frame like the cached bodies (2026-10-29 optimisation), every frame while traced (aimed, hit).
		# Meteors created in one wave used to remain synchronised forever. Stagger only their due frame; redraw rate stays two frames.
		if direct or now >= int(entry.get("next_frame", -999)) or now < int(entry.frame):
			var first_draw := int(entry.frame) < 0 or now < int(entry.frame)
			entry.frame = now; entry.at = Vector2(enemy.pos); entry.turn = turn
			entry.next_frame = now + 2 + (posmod(id, 2) if first_draw and not direct else 0)
			body_node.transform = Transform2D.IDENTITY
			body_node.glow = NeonGem.empty_glow()
			body_node.painter = painter
			body_node.queue_redraw()
		else:
			body_node.transform = Transform2D(turn - float(entry.turn), Vector2(enemy.pos)) * Transform2D(0.0, -Vector2(entry.at)) # (its glow was never shown)
		return true
	if direct or not _body_cache_on:
		if not entry.is_empty():
			(entry.node as Node2D).visible = false
			entry.frame = -999
			entry.next_frame = -999
		return false
	if entry.is_empty():
		var node := BodyNode.new()
		node.show_behind_parent = true
		add_child(node)
		entry = {"node": node, "at": Vector2(enemy.pos), "frame": -999, "next_frame": -999, "every": 0, "turn": turn}
		_bodies[id] = entry
	var node: BodyNode = entry.node
	node.visible = true
	var frame := Engine.get_frames_drawn()
	var every := maxi(2, _body_every * 2)
	if int(entry.get("every", 0)) != every:
		entry.every = every
		entry.next_frame = frame if int(entry.frame) < 0 else frame + 1 + posmod(id, every)
	if frame >= int(entry.get("next_frame", -999)) or frame < int(entry.frame):
		var first_draw := int(entry.frame) < 0 or frame < int(entry.frame)
		entry.frame = frame
		entry.next_frame = frame + every + (posmod(id, every) if first_draw else 0)
		entry.at = Vector2(enemy.pos)
		entry.turn = turn
		node.transform = Transform2D.IDENTITY
		node.glow = NeonGem.empty_glow()
		node.painter = painter
		node.queue_redraw()
	else:
		node.transform = Transform2D(turn - float(entry.turn), Vector2(enemy.pos)) * Transform2D(0.0, -Vector2(entry.at))
		_replay_glow(node.glow, node.transform)
	return true

var _infected_shader: ShaderMaterial
func _infected_material() -> ShaderMaterial:
	if _infected_shader != null: return _infected_shader
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
void fragment() {
	float l = clamp(dot(COLOR.rgb, vec3(0.30, 0.59, 0.11)) * 0.85, 0.0, 1.0);
	vec3 c0 = vec3(0.008, 0.004, 0.027);
	vec3 c1 = vec3(0.098, 0.012, 0.161);
	vec3 c2 = vec3(0.475, 0.141, 0.910);
	vec3 c3 = vec3(0.66, 0.40, 1.0);
	vec3 col = l < 0.5 ? mix(c0, c1, l / 0.5) : (l < 0.85 ? mix(c1, c2, (l - 0.5) / 0.35) : mix(c2, c3, (l - 0.85) / 0.15));
	COLOR = vec4(col, COLOR.a);
}"""
	_infected_shader = ShaderMaterial.new()
	_infected_shader.shader = shader
	return _infected_shader

## Adds a cached body's glow to this frame's, moved by `by`.
func _replay_glow(glow: Dictionary, move: Transform2D) -> void:
	if glow.is_empty(): return
	for entry: Array in glow.loops: (neon_lines.loops as Array).append([move * PackedVector2Array(entry[0]), entry[1], entry[2]])
	for spot: Array in glow.spots: (neon_lines.spots as Array).append([move * Vector2(spot[0]), spot[1], spot[2]])
	if not (glow.tris as PackedVector2Array).is_empty():
		_grow(neon_lines, "tris", move * PackedVector2Array(glow.tris))
		_grow_colours(neon_lines, "tri_colors", glow.tri_colors)
	if not (glow.back_tris as PackedVector2Array).is_empty():
		_grow(neon_lines, "back_tris", move * PackedVector2Array(glow.back_tris))
		_grow_colours(neon_lines, "back_colors", glow.back_colors)

## Appends to a packed array held in a dictionary without copying the whole array each time (the dictionary's reference is dropped
## first, so the append does not trigger copy-on-write; `a + b` built a new array per meteor, quadratic in a crowd).
static func _grow(table: Dictionary, key: String, more: PackedVector2Array) -> void:
	var held: PackedVector2Array = table[key]
	table[key] = PackedVector2Array()
	held.append_array(more)
	table[key] = held

static func _grow_colours(table: Dictionary, key: String, more: PackedColorArray) -> void:
	var held: PackedColorArray = table[key]
	table[key] = PackedColorArray()
	held.append_array(more)
	table[key] = held

## The status coats' cache (O1/O2, 2026-10-22): per enemy, its drawn pieces and their merged outline relative to its centre, refreshed
## every COAT_REFRESH frames (the body barely turns in that time). With more than COAT_CROWD coated enemies the coats skip their
## per-piece detail (see `_coat_crowd`).
const COAT_REFRESH := 6
const COAT_CROWD := 8
var _coat_cache: Dictionary = {}
var _coated_now := 0
var _coat_crowd := false

func _coat_stale(enemy: Dictionary) -> bool:
	var entry: Dictionary = _coat_cache.get(int(enemy.id), {})
	return entry.is_empty() or Engine.get_frames_drawn() - int(entry.frame) >= COAT_REFRESH

func _store_coat(enemy: Dictionary, polys: Array) -> void:
	var at := Vector2(enemy.pos)
	var local: Array = []
	var to_local := Transform2D(0.0, -at)
	for poly: PackedVector2Array in polys:
		local.append(to_local * poly)
	var outline: Array = _silhouette(polys, 2.0) if polys.size() <= 14 else polys
	var local_outline: Array = []
	for poly: PackedVector2Array in outline:
		local_outline.append(to_local * poly)
	var tris: Array = []
	for poly: PackedVector2Array in local: tris.append(Geometry2D.triangulate_polygon(poly) if poly.size() >= 3 else PackedInt32Array())
	var outline_tris: Array = []
	for poly: PackedVector2Array in local_outline: outline_tris.append(Geometry2D.triangulate_polygon(poly) if poly.size() >= 3 else PackedInt32Array())
	_coat_cache[int(enemy.id)] = {"frame": Engine.get_frames_drawn(), "polys": local, "outline": local_outline, "tris": tris, "outline_tris": outline_tris}

func _shifted(shapes: Array, by: Vector2) -> Array:
	var out: Array = []
	var move := Transform2D(0.0, by)
	for poly: PackedVector2Array in shapes:
		out.append(move * poly)
	return out

## The triangulations matching `_coat_polys` (computed once per cache refresh; a translation keeps them valid).
func _coat_tris(enemy: Dictionary, polys: Array) -> Array:
	var entry: Dictionary = _coat_cache.get(int(enemy.id), {})
	if not entry.is_empty() and Array(entry.outline_tris if _coat_crowd else entry.tris).size() == polys.size(): return entry.outline_tris if _coat_crowd else entry.tris
	var out: Array = []
	for poly: PackedVector2Array in polys: out.append(Geometry2D.triangulate_polygon(poly) if poly.size() >= 3 else PackedInt32Array())
	return out

## A triangle batch for one coat: filled shapes and small triangles go out in a single command (performance O11, 2026-10-22).
var _batch_points := PackedVector2Array()
var _batch_colours := PackedColorArray()

func _batch_fill(poly: PackedVector2Array, tri: PackedInt32Array, colour: Color) -> void:
	for index in tri:
		_batch_points.append(poly[index])
		_batch_colours.append(colour)

func _batch_tri(a: Vector2, b: Vector2, c: Vector2, colour: Color) -> void:
	_batch_points.append_array(PackedVector2Array([a, b, c]))
	for k in 3: _batch_colours.append(colour)

func _batch_flush() -> void:
	if _batch_points.is_empty(): return
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), EnemyBars.order(_batch_points.size()), _batch_points, _batch_colours)
	if _rec != null:
		_rec.points.append_array(_batch_points); _rec.colours.append_array(_batch_colours)
	_batch_points = PackedVector2Array()
	_batch_colours = PackedColorArray()

## The coat's pieces now (empty: crowd mode draws the outline only).
func _coat_polys(enemy: Dictionary) -> Array:
	var entry: Dictionary = _coat_cache.get(int(enemy.id), {})
	if entry.is_empty(): return []
	if _coat_crowd: return _shifted(entry.outline, Vector2(enemy.pos))
	return _shifted(entry.polys, Vector2(enemy.pos))

func _coat_outline(enemy: Dictionary, polys: Array) -> Array:
	var entry: Dictionary = _coat_cache.get(int(enemy.id), {})
	if entry.is_empty(): return _silhouette(polys, 2.0) if polys.size() <= 14 else polys
	return _shifted(entry.outline, Vector2(enemy.pos))

## A cold zone (빙결 field, user request 2026-10-21 for a better look): it spreads open from its middle in a quarter second, a frosted
## floor that is paler toward its edge, ice cracks running out from the middle and a ring of crystal shards standing round its rim,
## mist curling round inside, snow motes drifting up and glints; it thins away in its last half second.
func _draw_frost_field(field: Dictionary) -> void:
	var at: Vector2 = field.pos
	var age: float = float(field.get("age", 1.0))
	var open: float = 1.0 - pow(1.0 - clampf(age / 0.25, 0.0, 1.0), 3.0)
	var fade: float = clampf(float(field.life) / 0.5, 0.0, 1.0)
	var r: float = float(field.radius) * open
	if r < 2.0: return
	var time: float = state.elapsed
	var seed_value: float = fposmod(at.x * 0.37 + at.y * 0.73, 100.0)
	var ice := Color(0.55, 0.86, 1.0)
	# The floor: rings growing paler toward the edge.
	for k in 5:
		var u := float(k) / 4.0
		draw_circle(at, r * (1.0 - 0.18 * u), Color(ice, (0.035 + 0.02 * u) * fade))
	# Cracks out from the middle, each forking once.
	for k in 9:
		var angle := seed_value + float(k) * TAU / 9.0 + 0.25 * sin(seed_value + float(k) * 3.1)
		var p1: Vector2 = at + Vector2.from_angle(angle) * r * 0.35
		var p2: Vector2 = at + Vector2.from_angle(angle + 0.18 * sin(float(k) * 1.7 + seed_value)) * r * 0.7
		var p3: Vector2 = at + Vector2.from_angle(angle - 0.1) * r * 0.93
		draw_polyline(PackedVector2Array([at, p1, p2, p3]), Color(0.85, 0.97, 1.0, 0.45 * fade), 1.3, false)
		draw_line(p2, p2 + Vector2.from_angle(angle + 0.7) * r * 0.18, Color(0.85, 0.97, 1.0, 0.3 * fade), 1.0, false)
	# A broken ring of ice joining the cracks a little way out.
	for k in 9:
		var start := seed_value + float(k) * TAU / 9.0 + 0.1
		draw_arc(at, r * 0.55, start, start + TAU / 9.0 * 0.7, 6, Color(0.85, 0.97, 1.0, 0.22 * fade), 1.0, false)
	# Mist curling round inside.
	for k in 3:
		var turn := time * (0.5 + 0.15 * float(k)) * (1.0 if k % 2 == 0 else -1.0) + float(k) * 2.1
		draw_arc(at, r * (0.45 + 0.17 * float(k)), turn, turn + 1.6, 24, Color(0.85, 0.96, 1.0, 0.16 * fade), r * 0.10, false)
	# The rim: crystal shards standing round the edge, leaning out, between a soft band and a bright line.
	draw_arc(at, r, 0.0, TAU, 72, Color(ice, 0.30 * fade), 6.0, false)
	draw_arc(at, r, 0.0, TAU, 72, Color(0.85, 0.97, 1.0, 0.85 * fade), 1.5, false)
	var shards := 22
	for k in shards:
		var angle := float(k) * TAU / float(shards) + seed_value
		var out := Vector2.from_angle(angle)
		var tall := (6.0 + 6.0 * absf(sin(seed_value * 2.0 + float(k) * 1.7))) * open
		var base: Vector2 = at + out * (r - 2.0)
		var side := out.orthogonal() * 3.2
		var lean := out.rotated(0.25 * sin(float(k) * 2.9 + seed_value))
		var shard := PackedVector2Array([base + side, base + lean * tall, base - side])
		draw_colored_polygon(shard, Color(0.70, 0.92, 1.0, 0.75 * fade))
		draw_line(base, base + lean * tall, Color(1, 1, 1, 0.8 * fade), 1.0, false)
	# Snow motes drifting up and glints twinkling.
	for k in 10:
		var cycle := fposmod(time * 0.5 + float(k) * 0.1 + seed_value * 0.01, 1.0)
		var mote: Vector2 = at + Vector2(sin(float(k) * 2.4 + seed_value) * r * 0.75 + sin(time * 1.5 + float(k)) * 4.0, r * 0.5 - cycle * r)
		if mote.distance_to(at) < r: draw_circle(mote, 1.6, Color(1, 1, 1, 0.7 * sin(cycle * PI) * fade))
	for k in 4:
		var tw := maxf(0.0, sin(time * 2.5 + float(k) * 1.7 + seed_value))
		if tw < 0.05: continue
		var glint: Vector2 = at + Vector2.from_angle(seed_value * 3.0 + float(k) * 1.9) * r * (0.3 + 0.15 * float(k))
		draw_line(glint - Vector2(5, 0) * tw, glint + Vector2(5, 0) * tw, Color(1, 1, 1, 0.85 * tw * fade), 1.4, false)
		draw_line(glint - Vector2(0, 5) * tw, glint + Vector2(0, 5) * tw, Color(1, 1, 1, 0.85 * tw * fade), 1.4, false)
	glows.append([at, r * 0.9, Color(ice, 0.12 * fade)])

## Burning, slowed, stunned and exposed enemies show it at a glance: an effect on the body and a small icon over the health bar.
func _draw_status(enemy: Dictionary) -> void:
	if enemy.hp <= 0: return
	var found: Array[String] = []
	var radius: float = float(enemy.radius) * DRAW_SCALE
	var time: float = state.elapsed
	var big_boss: bool = int(enemy.kind) in [13, 14] # a boss keeps its own picture: only the small icons below, no wash over the body
	if big_boss and float(enemy.get("burn_time", 0.0)) > 0.0: found.append("burn")
	if not big_boss and float(enemy.get("burn_time", 0.0)) > 0.0:
		found.append("burn")
		_draw_fire_coat(enemy, radius, time)
	var ice_stage: int = state.Freeze.stage(enemy)
	if ice_stage >= 0:
		# Frozen (Freeze): the icon carries the hits taken, the ice shows them too.
		found.append("frozen_%d" % ice_stage)
		if big_boss: _draw_boss_ice(enemy, radius, ice_stage)
		else:
			_draw_ice_coat(enemy, radius, time)
			_draw_ice_block(enemy, radius, ice_stage)
	else:
		var thawing: bool = state.Freeze.thawing(state, enemy)
		var chilled: bool = bool(enemy.get("on_trail", false)) or state.Synergy.in_frost(state, enemy.pos) or float(enemy.get("chill_until", -1.0)) > float(state.elapsed)
		if thawing: found.append("thaw")
		elif chilled: found.append("slow")
		if (thawing or chilled) and not big_boss: _draw_ice_coat(enemy, radius, time)
	if float(enemy.get("stun_time", 0.0)) > 0.0:
		found.append("stun")
		for k in 3:
			var a0: float = time * 7.0 + float(k) * TAU / 3.0 + float(int(enemy.id))
			var prev: Vector2 = enemy.pos + Vector2.from_angle(a0) * (radius + 2.0)
			for j in 4:
				var next: Vector2 = enemy.pos + Vector2.from_angle(a0 + float(j + 1) * 0.22) * (radius + 2.0 + (7.0 if j % 2 == 0 else -2.0))
				draw_line(prev, next, Color(1.0, 0.95, 0.4, 0.95), 2.2, false)
				prev = next
		glows.append([enemy.pos, radius * 1.8, Color(1.0, 0.9, 0.3, 0.22)])
	if float(enemy.get("poison_time", 0.0)) > 0.0:
		var p_col := Color(0.42, 1.0, 0.30, 0.78)
		draw_arc(enemy.pos, radius + 4.0, time * 3.0, time * 3.0 + TAU * 0.65, 20, p_col, 2.4, true)
		if not big_boss:
			glows.append([enemy.pos, radius * 1.45, Color(0.38, 0.95, 0.28, 0.16)])
	if float(enemy.get("exposed_until", 0.0)) > time or float(enemy.get("vuln_until", -1.0)) > time:
		found.append("exposed")
		draw_arc(enemy.pos, radius + 6.0, time * 2.0, time * 2.0 + 1.2, 12, Color(1.0, 0.3, 0.3, 0.9), 2.5, false)
		draw_arc(enemy.pos, radius + 6.0, time * 2.0 + PI, time * 2.0 + PI + 1.2, 12, Color(1.0, 0.3, 0.3, 0.9), 2.5, false)
	var r := 9.0
	var start: Vector2 = enemy.pos + Vector2(-float(found.size() - 1) * (r + 3.0), -radius - 38.0)
	if not found.is_empty(): _status_marks.append([found, start, r, time]) # drawn after the bodies and the ice (_draw_marks)

## The shape of a body that is not built of crystals the capture can read: the prism (its hexagonal
## frame), the cutter's arrowhead and the black hole's shadow. Empty for every other kind (the dash
## crystals are read off their drawn hull since 2026-10-20).
func _drawn_shape(enemy: Dictionary, kind: int) -> PackedVector2Array:
	var centre := Vector2(enemy.pos)
	var radius: float = float(enemy.radius) * DRAW_SCALE
	if kind == 26:
		# The cutter's arrowhead with its V cut, as neon_kinds `_rush` draws it (size = body x 1.02).
		var heading_26: float = enemy.pos.angle_to_point(enemy.aim) if float(enemy.get("warning", 0.0)) > 0.0 or Vector2(enemy.get("velocity", Vector2.ZERO)).length() <= 40.0 else Vector2(enemy.velocity).angle()
		var unit := radius * 1.02
		var shape_26 := PackedVector2Array()
		for corner: Vector2 in [Vector2(1.0, 0.0), Vector2(-0.88, 1.0), Vector2(-0.30, 0.0), Vector2(-0.88, -1.0)]: shape_26.append(centre + corner.rotated(heading_26) * unit)
		return shape_26
	if kind == 15:
		# The black hole: its shadow with the photon ring, and the lit disc round it (an ellipse banked
		# like the drawing), as two solid parts.
		var hole := PackedVector2Array()
		for i in 24: hole.append(centre + Vector2.from_angle(float(i) * TAU / 24.0) * radius * 0.80)
		# Same bank and squash as NeonKinds._lens draws the disc (inner bright half of it).
		var velocity := Vector2(enemy.get("velocity", Vector2.ZERO))
		var moving := clampf(velocity.length() / 70.0, 0.0, 1.0)
		var time: float = state.elapsed
		var tilt := lerp_angle(-0.30, velocity.angle() * 0.55 - 0.30 * 0.45, moving * 0.8) + 0.10 * sin(time * 0.5)
		var flatten := 0.26 + 0.12 * sin(time * 0.65) + 0.10 * moving
		var disc := PackedVector2Array()
		for i in 32:
			var a := float(i) * TAU / 32.0
			disc.append(centre + Vector2(cos(a), sin(a) * flatten).rotated(tilt) * radius * 1.75)
		var joined := Geometry2D.merge_polygons(hole, disc)
		# The merged outer shape is the one that reaches the disc's far edge.
		for part: PackedVector2Array in joined:
			if Geometry2D.is_point_in_polygon(centre + Vector2(radius * 1.7, 0).rotated(tilt), part): return part
		return hole
	return PackedVector2Array()

## Every crystal rim drawn within `reach` of `centre` while capturing, each as an open polygon (no repeated last point), for the shape of a body.
func _drawn_polys(centre: Vector2, reach: float) -> Array:
	var result: Array = []
	for source: Array in [NeonGem.captured, NeonCut.captured]:
		for rim: PackedVector2Array in source:
			var poly := PackedVector2Array(rim)
			if poly.size() >= 2 and poly[0] == poly[poly.size() - 1]: poly.remove_at(poly.size() - 1)
			if poly.size() < 3: continue
			var middle := Vector2.ZERO
			for point: Vector2 in poly: middle += point
			middle /= float(poly.size())
			if middle.distance_to(centre) <= reach: result.append(poly)
	# The cannon barrels of the shooters belong to the body, wherever they point.
	for hull: PackedVector2Array in NeonGem.captured_barrels:
		var middle := Vector2.ZERO
		for point: Vector2 in hull: middle += point
		middle /= float(hull.size())
		if middle.distance_to(centre) <= reach * 3.2: result.append(PackedVector2Array(hull))
	return result

## The aimed enemy's contour colour (one green for every ship).
const TARGET_GREEN := Color(0.35, 1.0, 0.45)
## How far from the centre (in drawn radii) a drawn piece still belongs to the aimed body: the bosses
## carry orbiting shards, shield plates and crystals; the rest only their own crystals and spikes.
const TARGET_REACH := {13: 2.15, 14: 1.9, 16: 1.6, 15: 2.6, 21: 1.6, 17: 2.4, 19: 2.4, 23: 3.2, 24: 2.0, 10: 1.4}

## The enemy under the aim: the outline lies exactly on the meteor's own rim (the outer edges of every crystal it is made of, the edges that sit
## inside another crystal left out), in the colour of the ship, over a faint tint and a glow (user request 2026-10-16/17).
func _draw_target_outline(enemy: Dictionary, polys: Array) -> PackedVector2Array:
	if polys.is_empty():
		# Nothing was drawn to follow (a kind with its own routine): an irregular outline hugging its size.
		var blob := PackedVector2Array()
		for i in 14:
			var angle: float = float(i) * TAU / 14.0
			blob.append(enemy.pos + Vector2.from_angle(angle) * float(enemy.radius) * DRAW_SCALE * (1.0 + 0.07 * sin(float(int(enemy.id)) + float(i) * 2.3)))
		polys = [blob]
	# One coherent green contour for every ship (user request 2026-10-20), no fill over the body.
	# Only the outer silhouette (user request 2026-10-20, with a sketch): the pieces are merged into
	# one shape and its holes dropped, so no line runs inside the body where pieces meet or leave gaps.
	var outer := _silhouette(polys, clampf(float(enemy.radius) * 0.18, 3.0, 16.0))
	if int(enemy.kind) == 15:
		# The black hole: the shadow's own ring as well as the outline round shadow and disc.
		var hole := PackedVector2Array()
		for i in 32: hole.append(Vector2(enemy.pos) + Vector2.from_angle(float(i) * TAU / 32.0) * float(enemy.radius) * DRAW_SCALE * 0.78)
		outer.append(hole)
	var edges := PackedVector2Array()
	for poly: PackedVector2Array in outer:
		for k in poly.size():
			edges.append(poly[k])
			edges.append(poly[(k + 1) % poly.size()])
	_target_edges(enemy, edges)
	return edges

func _target_edges(enemy: Dictionary, edges: PackedVector2Array) -> void:
	var pulse: float = 0.5 + 0.5 * sin(state.elapsed * 6.0)
	contours.append([edges, TARGET_GREEN, pulse])
	for k in range(0, edges.size(), 10): glows.append([edges[k], minf(18.0, float(enemy.radius) * 0.35), Color(TARGET_GREEN, 0.14)])

## Traced shapes kept between traces: id -> {polys, edges (both relative to the meteor), turn, frame}.
const SHAPE_EVERY := 3
var _shapes: Dictionary = {}
const BOSS_SHAPE_EVERY := 8 # a boss is aimed at almost all fight long and its trace is the costliest (2026-10-29)
func _shape_stale(enemy: Dictionary) -> bool:
	var kept: Dictionary = _shapes.get(int(enemy.id), {})
	var every := BOSS_SHAPE_EVERY if int(enemy.kind) in state.BossFlow.KINDS else SHAPE_EVERY
	return kept.is_empty() or Engine.get_frames_drawn() - int(kept.frame) >= every

## Boss body cache (2026-10-29 optimisation, boss fights on the target laptop): the body is redrawn every other frame into its own
## canvas; in between that canvas follows the boss's pose -- moved, turned and scaled by how far the boss has moved, turned and
## swollen since -- so pattern motions stay smooth and only the body's own inner animation runs at half rate.
func _cache_boss(enemy: Dictionary, painter: Callable, at: Vector2, drawn: float, spin: float) -> void:
	var id := int(enemy.id)
	_bodies_seen[id] = true
	var entry: Dictionary = _bodies.get(id, {})
	if entry.is_empty():
		var made := BodyNode.new()
		made.show_behind_parent = true
		add_child(made)
		entry = {"node": made, "at": at, "frame": -999, "turn": spin, "drawn": drawn}
		_bodies[id] = entry
	var node: BodyNode = entry.node
	node.visible = true
	var frame := Engine.get_frames_drawn()
	if frame - int(entry.frame) >= 2 or frame < int(entry.frame):
		# The new glow is collected while the canvas redraws, after this frame's glow is out: the last one stands in, moved.
		_replay_glow(node.glow, Transform2D(spin - float(entry.turn), Vector2.ONE * drawn / maxf(0.001, float(entry.drawn)), 0.0, at) * Transform2D(0.0, -Vector2(entry.at)))
		entry.frame = frame; entry.at = at; entry.turn = spin; entry.drawn = drawn
		node.transform = Transform2D.IDENTITY
		node.glow = NeonGem.empty_glow()
		node.painter = painter
		node.queue_redraw()
	else:
		var grow := drawn / maxf(0.001, float(entry.drawn))
		node.transform = Transform2D(spin - float(entry.turn), Vector2(grow, grow), 0.0, at) * Transform2D(0.0, -Vector2(entry.at))
		_replay_glow(node.glow, node.transform)

## Where a meteor's drawing stands now: [centre, turn, scale]. A boss adds its pose (pattern motions move, turn and swell it), so a
## kept outline follows those too between traces.
func _shape_frame(enemy: Dictionary) -> Array:
	if int(enemy.kind) in state.BossFlow.KINDS:
		var pose: Dictionary = state.BossFx.pose(enemy)
		return [Vector2(enemy.pos) + Vector2(pose.offset), float(enemy.get("rotation", 0.0)) + float(pose.spin), float(pose.scale)]
	return [Vector2(enemy.pos), float(enemy.get("rotation", 0.0)), 1.0]

func _keep_shape(enemy: Dictionary, polys: Array, edges: PackedVector2Array) -> void:
	if _shapes.size() > 64: _shapes.clear()
	var now := _shape_frame(enemy)
	var back := Transform2D(0.0, -Vector2(now[0]))
	var rel: Array = []
	for poly: PackedVector2Array in polys: rel.append(back * poly)
	_shapes[int(enemy.id)] = {"polys": rel, "edges": back * edges, "turn": float(now[1]), "scale": float(now[2]), "frame": Engine.get_frames_drawn()}

func _kept_shape(enemy: Dictionary) -> Dictionary:
	var kept: Dictionary = _shapes[int(enemy.id)]
	var now := _shape_frame(enemy)
	var grow := float(now[2]) / maxf(0.001, float(kept.get("scale", 1.0)))
	var move := Transform2D(float(now[1]) - float(kept.turn), Vector2(grow, grow), 0.0, Vector2(now[0]))
	var polys: Array = []
	for poly: PackedVector2Array in kept.polys: polys.append(move * poly)
	return {"polys": polys, "edges": move * PackedVector2Array(kept.edges)}

## The contours of this frame, on the layer above the glow.
func _draw_contours() -> void:
	var perf_t := Time.get_ticks_usec() if perf_on else 0
	_draw_contours_now()
	if perf_on: _perf_add("contours", perf_t)

func _draw_contours_now() -> void:
	for entry: Array in contours:
		var edges: PackedVector2Array = entry[0]
		if edges.size() < 2: continue
		contour_layer.draw_multiline(edges, Color(entry[1], 0.22 + 0.08 * float(entry[2])), 6.0, false)
		contour_layer.draw_multiline(edges, entry[1], 2.2, false)

## The union of `polys` without holes: the outer outline(s) of a body made of pieces. Every piece is
## grown by `close` first so gaps between pieces close up, and the result shrunk back after.
static func _silhouette(polys: Array, close: float = 3.0) -> Array:
	var outs: Array = []
	for source: PackedVector2Array in polys:
		# Grown a little first so pieces that only touch (or leave hairline gaps) join into one.
		var grown := Geometry2D.offset_polygon(source, close, Geometry2D.JOIN_ROUND)
		var current: PackedVector2Array = grown[0] if not grown.is_empty() else source
		var merged_any := true
		while merged_any:
			merged_any = false
			for i in outs.size():
				var joined := Geometry2D.merge_polygons(current, outs[i])
				# A hole is a result lying inside another result (orientation is not relied on).
				var solid: Array = []
				for a: PackedVector2Array in joined:
					var hole := false
					for b: PackedVector2Array in joined:
						if a != b and Geometry2D.is_point_in_polygon(a[0], b): hole = true
					if not hole: solid.append(a)
				if solid.size() == 1:
					current = solid[0]
					outs.remove_at(i)
					merged_any = true
					break
		outs.append(current)
	# Whatever ended up inside another outline (a gap closed in by the pieces round it) is not outer.
	var outer: Array = []
	for a: PackedVector2Array in outs:
		var inside := false
		for b: PackedVector2Array in outs:
			if a != b and Geometry2D.is_point_in_polygon(a[0], b): inside = true
		if not inside:
			var shrunk := Geometry2D.offset_polygon(a, -maxf(0.0, close - 3.0), Geometry2D.JOIN_ROUND)
			outer.append(shrunk[0] if not shrunk.is_empty() else a)
	return outer

## The health bar over an enemy: a framed gauge as wide as the enemy, green turning amber and red, a white part for what was just lost,
## quarter ticks, the execution notch, and the numbers when it is the aimed target. Bosses use their own bar.
## Health bars and status icons, after every body and the ice, so neither covers them.
var _bar_queue: Array = []
var _status_marks: Array = []
func _draw_marks() -> void:
	for entry: Array in _bar_queue: _draw_enemy_bar(entry[0], int(entry[1]))
	for mark: Array in _status_marks:
		var found: Array = mark[0]
		for i in found.size(): Icons.draw_status(self, String(found[i]), Vector2(mark[1]) + Vector2(float(i) * (float(mark[2]) * 2.0 + 6.0), 0.0), float(mark[2]), float(mark[3]))
	_bar_queue.clear()
	_status_marks.clear()

func _draw_enemy_bar(enemy: Dictionary, kind: int) -> void:
	if bool(enemy.get("mine_dead", false)): return # a killed void mine waiting to blow
	var max_hp: float = float(enemy.max_hp)
	var hp: float = clampf(float(enemy.hp), 0.0, max_hp)
	var ghost: float = clampf(float(enemy.get("ghost", hp)), 0.0, max_hp)
	var hit: bool = hp < max_hp or ghost > hp or float(enemy.get("ult_cut", 0.0)) > 0.0 # 절대 균열 shows too (2026-10-24)
	var targeted: bool = int(enemy.id) == state.target_id
	if kind in state.BossFlow.KINDS or (not hit and not targeted) or enemy.hp <= 0: return
	# One fixed width for every enemy (user request 2026-10-21: big enemies had huge bars).
	var width: float = EnemyBars.BAR_WIDTH
	var height := 11.0
	var left: Vector2 = enemy.pos + Vector2(-width * 0.5, -float(enemy.radius) * DRAW_SCALE - 24.0)
	var fraction: float = hp / max_hp
	var ghost_fraction: float = ghost / max_hp
	# The look is the player's choice (settings, five styles); the divisions are per 10 / 100 / 1000 health.
	# The player's segmented bar language, scaled down (user request 2026-10-20).
	var cut := float(enemy.get("ult_cut", 0.0))
	if _body_every > 1 and not targeted and cut <= 0.0:
		var look := Vector3i(roundi(hp / max_hp * width), roundi(ghost / max_hp * width), roundi(max_hp))
		var old: Array = _bar_recs.get(int(enemy.id), [])
		if not old.is_empty() and old[0] == look:
			if perf_on: perf.bar_hit = float(perf.get("bar_hit", 0.0)) + 1.0
			_replay(old[1], left)
		else:
			if perf_on: perf.bar_miss = float(perf.get("bar_miss", 0.0)) + 1.0
			var record := {"want": true}
			EnemyBars.draw_segmented(self, left, width, height, hp, max_hp, ghost, targeted, cut, state.elapsed, record)
			var rec := Recording.new()
			rec.at = left
			if record.has("points"):
				rec.points = record.points
				rec.colours = record.colours
				rec.lines = [[record.rim, record.edge, 1.0]]
			_bar_recs[int(enemy.id)] = [look, rec]
	else:
		EnemyBars.draw_segmented(self, left, width, height, hp, max_hp, ghost, targeted, cut, state.elapsed)
	var execute_at: float = _execute_at
	if state.ship_module != null and bool(state.ship_module.bosslike(enemy)): execute_at = _execute_boss_at
	if execute_at > 0.0:
		EnemyBars.execute_zone(self, left, width, height, execute_at, hp / max_hp) # red, leaned like the bar (2026-10-28)
		var notch: Vector2 = left + Vector2(width * execute_at + 3.0, 0)
		var skull := PackedVector2Array([notch + Vector2(-3, -7), notch + Vector2(3, -7), notch + Vector2(0, -3)])
		draw_colored_polygon(skull, Color("ff4466"))
	if targeted and not enemy.get("test_dummy", false):
		var label := "%d / %d" % [ceili(hp), ceili(max_hp)] if max_hp < 1.0e8 else "∞" # the guide's endless targets (2026-10-29)
		draw_string_outline(UI_FONT, left + Vector2(0, -6), label, HORIZONTAL_ALIGNMENT_CENTER, width, 12, 5, Color(0, 0, 0, 0.9))
		draw_string(UI_FONT, left + Vector2(0, -6), label, HORIZONTAL_ALIGNMENT_CENTER, width, 12, Color(1, 0.97, 0.85))

## The test zone's dummy (user request 2026-10-23): an angular steel target, not a meteor -- an octagonal armour block cut
## into lit facets around a raised centre plate, bright bevel edges, bolts on the rim and a red target mark.
func _draw_dummy(at: Vector2, size: float, turn: float, hit: float) -> void:
	var light := Vector2(-0.55, -0.85).normalized()
	var rim := PackedVector2Array()
	var plate := PackedVector2Array()
	for k in 8:
		var a := float(k) * TAU / 8.0 + PI / 8.0 + turn * 0.15
		rim.append(at + Vector2.from_angle(a) * size)
		plate.append(at + Vector2.from_angle(a) * size * 0.55)
	draw_colored_polygon(rim, Color(0.10, 0.11, 0.14))
	for k in 8:
		var j := (k + 1) % 8
		var mid := ((rim[k] + rim[j]) * 0.5 - at).normalized()
		var lit := clampf(0.5 + 0.5 * mid.dot(-light), 0.0, 1.0)
		var steel := Color(0.22, 0.24, 0.29).lerp(Color(0.80, 0.84, 0.90), lit * lit).lerp(Color.WHITE, 0.25 * hit)
		draw_colored_polygon(PackedVector2Array([rim[k], rim[j], plate[j], plate[k]]), steel)
	var face := Color(0.42, 0.45, 0.52).lerp(Color.WHITE, 0.25 * hit)
	draw_colored_polygon(plate, face)
	var closed_rim := PackedVector2Array(rim)
	closed_rim.append(rim[0])
	draw_polyline(closed_rim, Color(0.86, 0.90, 0.96), 1.6, false)
	var closed_plate := PackedVector2Array(plate)
	closed_plate.append(plate[0])
	draw_polyline(closed_plate, Color(0.95, 0.97, 1.0, 0.8), 1.2, false)
	for k in 8: draw_line(rim[k], plate[k], Color(0.06, 0.07, 0.09, 0.8), 1.0, false)
	for k in 8:
		var bolt := at + (rim[k] - at) * 0.80
		draw_circle(bolt, maxf(1.5, size * 0.05), Color(0.12, 0.13, 0.16))
		draw_circle(bolt - light * 0.6, maxf(0.8, size * 0.025), Color(0.85, 0.88, 0.94))
	draw_arc(at, size * 0.30, 0.0, TAU, 32, Color(1.0, 0.32, 0.30), maxf(1.5, size * 0.06), false)
	draw_circle(at, size * 0.09, Color(1.0, 0.32, 0.30))
	draw_line(at - Vector2(size * 0.42, 0), at + Vector2(size * 0.42, 0), Color(1.0, 0.32, 0.30, 0.7), 1.2, false)
	draw_line(at - Vector2(0, size * 0.42), at + Vector2(0, size * 0.42), Color(1.0, 0.32, 0.30, 0.7), 1.2, false)

## A rock the boss summoned and tied to itself (pattern #8, 1,000 health since 2026-10-21): it must look
## tougher than a stray meteor -- a dark steel crystal inside a heavy hexagonal armour frame with bolts,
## and a hot core that glows in the boss's colour.
func _draw_summon_rock(enemy: Dictionary, at: Vector2, size: float, turn: float, hit: float) -> void:
	var boss: Dictionary = state.BossFlow.current(state)
	var core_colour: Color = state.BossMoves.colour(boss) if not boss.is_empty() else Color(1.0, 0.5, 0.3)
	glows.append([at, size * 2.0, Color(core_colour, 0.25)])
	NeonGem.draw(self, neon_lines, at, size * 0.82, turn, "large", int(enemy.id), hit, Color(0.70, 0.74, 0.86), [Color(0.08, 0.09, 0.14), Color(0.55, 0.60, 0.72)])
	var frame := PackedVector2Array()
	var inner := PackedVector2Array()
	for k in 6:
		var a := float(k) * TAU / 6.0 + turn * 0.3
		frame.append(at + Vector2.from_angle(a) * size * 1.12)
		inner.append(at + Vector2.from_angle(a) * size * 0.90)
	for k in 6:
		var j := (k + 1) % 6
		var plate := PackedVector2Array([frame[k], frame[j], inner[j], inner[k]])
		draw_colored_polygon(plate, Color(0.16, 0.18, 0.26).lerp(Color(0.42, 0.46, 0.58), 0.5 + 0.5 * cos(float(k) + 0.8)))
		draw_polyline(plate + PackedVector2Array([plate[0]]), Color(0.75, 0.82, 0.95, 0.9), 1.2, false)
		draw_circle(frame[k].lerp(inner[k], 0.5), maxf(1.5, size * 0.07), Color(0.92, 0.95, 1.0), true, -1.0, false)
	draw_circle(at, size * 0.22, Color(core_colour, 0.9), true, -1.0, false)
	draw_circle(at, size * 0.11, Color(1, 1, 1, 0.95), true, -1.0, false)

## The same-target mark (user request 2026-10-20, read like a target mark in Brawl Stars): four
## corner brackets turning slowly round the marked enemy and a row of pips per active effect that
## light up with the stacks -- gold for 집중 사격 (damage), cyan for 연속 타격 가속 (fire rate).
func _draw_focus_mark(enemy: Dictionary) -> void:
	var at: Vector2 = enemy.pos
	var r: float = float(enemy.radius) * DRAW_SCALE + 10.0
	var stacks: int = int(state.focus_stacks)
	var full: bool = stacks >= state.Synergy.FOCUS_MAX
	var spin: float = state.elapsed * (0.8 + 0.25 * float(stacks))
	var tone := Color(1.0, 0.82, 0.30) if state.stat("focus_fire") > 0 else Color(0.40, 0.90, 1.0)
	var beat: float = 0.5 + 0.5 * sin(state.elapsed * 10.0) if full else 0.0
	for k in 4:
		var corner := Vector2.from_angle(spin + float(k) * PI * 0.5 + PI * 0.25)
		var tip := at + corner * (r + 4.0 * beat)
		draw_line(tip, tip - corner.rotated(0.6) * r * 0.42, Color(0, 0, 0, 0.6), 4.5, false)
		draw_line(tip, tip - corner.rotated(-0.6) * r * 0.42, Color(0, 0, 0, 0.6), 4.5, false)
		draw_line(tip, tip - corner.rotated(0.6) * r * 0.42, tone.lerp(Color.WHITE, 0.3 * beat), 2.2, false)
		draw_line(tip, tip - corner.rotated(-0.6) * r * 0.42, tone.lerp(Color.WHITE, 0.3 * beat), 2.2, false)
	var rows: Array = []
	if state.stat("focus_fire") > 0: rows.append(Color(1.0, 0.82, 0.30))
	if state.stat("focus_rate") > 0: rows.append(Color(0.40, 0.90, 1.0))
	for row in rows.size():
		var y: float = at.y + r + 26.0 + float(row) * 8.0 # under the name label
		for k in state.Synergy.FOCUS_MAX:
			var pip := Vector2(at.x + (float(k) - 2.0) * 9.0, y)
			var lit: bool = k < stacks
			var diamond := PackedVector2Array([pip + Vector2(0, -3.5), pip + Vector2(3.5, 0), pip + Vector2(0, 3.5), pip + Vector2(-3.5, 0)])
			draw_colored_polygon(diamond, rows[row] if lit else Color(0.08, 0.1, 0.16, 0.85))
			draw_polyline(diamond + PackedVector2Array([diamond[0]]), Color(rows[row], 0.9), 1.0, false)
	if full: glows.append([at, r * 1.4, Color(tone, 0.25 * beat)])

## A chain-lightning jump between the two enemies the real chain hit (user request 2026-10-20): a
## jagged bolt that re-forms a few times while it lives (0.5 s), a thin white-hot core in a restrained
## blue glow, two short forks, and sparks where it strikes. Nothing persists after it fades.
## 번개 폭풍's strike (user request 2026-10-22: richer than one plain line): a jagged main bolt from the sky with branches forking off,
## a white core in a violet-blue sheath, a flash where it lands with sparks and a scorch ring. The shape changes every 0.05 s.
func _draw_ult_bolt(flash: Dictionary) -> void:
	var a: Vector2 = flash.pos
	var b: Vector2 = flash.to
	var left: float = clampf(float(flash.life) / 0.55, 0.0, 1.0)
	var flicker := 0.6 + 0.4 * absf(sin(real_elapsed * 60.0 + a.x))
	var strength := left * flicker
	var seed_value := int(real_elapsed / 0.05) + int(a.x)
	var main := _jagged(a, b, 14, 26.0, seed_value)
	_bolt_line(main, strength, 1.0)
	# Branches off the main bolt.
	for k in 4:
		var at_index := 3 + (seed_value + k * 5) % (main.size() - 5)
		var from: Vector2 = main[at_index]
		var dir := (b - a).normalized().rotated((0.7 + 0.3 * float(k % 2)) * (1.0 if k % 2 == 0 else -1.0))
		var branch := _jagged(from, from + dir * (60.0 + 30.0 * float(k)), 6, 12.0, seed_value + k * 13)
		_bolt_line(branch, strength * 0.8, 0.55)
	# The landing.
	draw_circle(b, 34.0 * left, Color(1, 1, 1, 0.55 * strength))
	draw_arc(b, 20.0 + 40.0 * (1.0 - left), 0.0, TAU, 32, Color(0.75, 0.7, 1.0, 0.8 * left), 3.0, false)
	for k in 8:
		var d := Vector2.from_angle(float(k) * TAU / 8.0 + float(seed_value % 7))
		draw_line(b + d * 10.0, b + d * (24.0 + 26.0 * (1.0 - left)), Color(1.0, 0.95, 0.7, left), 2.0, false)
	glows.append([b, 90.0, Color(0.6, 0.55, 1.0, 0.6 * strength)])
	glows.append([a.lerp(b, 0.5), 140.0, Color(0.5, 0.5, 1.0, 0.25 * strength)])

static func _jagged(a: Vector2, b: Vector2, steps: int, sway: float, seed_value: int) -> PackedVector2Array:
	var points := PackedVector2Array([a])
	var side := (b - a).orthogonal().normalized()
	for i in range(1, steps):
		var u := float(i) / float(steps)
		var noise := sin(float(seed_value * 31 + i * 17) * 1.37) * 0.6 + sin(float(seed_value * 7 + i * 5) * 2.91) * 0.4
		points.append(a.lerp(b, u) + side * noise * sway * (1.0 - absf(u - 0.5)))
	points.append(b)
	return points

func _bolt_line(points: PackedVector2Array, strength: float, width: float) -> void:
	draw_polyline(points, Color(0.45, 0.4, 1.0, 0.35 * strength), 12.0 * width, false)
	draw_polyline(points, Color(0.7, 0.75, 1.0, 0.8 * strength), 5.0 * width, false)
	draw_polyline(points, Color(1, 1, 1, strength), 2.0 * width, false)

## 절대 균열 bursting a meteor it cut to nothing (2026-10-22): a purple whirl folding in, then a burst of violet shards and a dark core.
func _draw_void_burst(flash: Dictionary) -> void:
	var u: float = 1.0 - clampf(float(flash.life) / 0.9, 0.0, 1.0)
	var at: Vector2 = flash.pos
	var reach: float = float(flash.radius)
	var violet := Color(0.72, 0.30, 1.0)
	for k in 3:
		var turn := u * 7.0 + float(k) * TAU / 3.0
		var arm := PackedVector2Array()
		for j in 12:
			var w := float(j) / 11.0
			arm.append(at + Vector2.from_angle(turn + w * 2.4) * reach * (1.0 - w) * (1.0 - 0.6 * u))
		draw_polyline(arm, Color(violet.lerp(Color.WHITE, 0.3), 0.9 * (1.0 - u)), 3.0, false)
	if u > 0.35:
		var burst := (u - 0.35) / 0.65
		for k in 12:
			var d := Vector2.from_angle(float(k) * TAU / 12.0 + 0.3)
			var p := at + d * reach * (0.3 + 1.2 * burst)
			draw_colored_polygon(PackedVector2Array([p + d * 8.0, p + d.orthogonal() * 3.0, p - d * 4.0, p - d.orthogonal() * 3.0]), Color(0.85, 0.55, 1.0, 1.0 - burst))
		draw_arc(at, reach * (0.4 + 1.1 * burst), 0.0, TAU, 48, Color(violet, 0.8 * (1.0 - burst)), 4.0 * (1.0 - burst) + 1.0, false)
	draw_circle(at, reach * 0.25 * (1.0 - u), Color(0.08, 0.0, 0.14, 0.9))
	glows.append([at, reach * 1.3, Color(violet, 0.5 * (1.0 - u))])

## A 절대 균열 afterimage: the dead meteor's ghost as a slowly turning violet rift its own size, fading over its last seconds.
func _draw_void_echo(echo: Dictionary) -> void:
	var life: float = float(echo.life)
	var fade: float = clampf(life / 2.0, 0.0, 1.0) * clampf((state.Ultimates.ECHO_TIME - life) / 0.4, 0.0, 1.0)
	var at: Vector2 = echo.pos
	var r: float = float(echo.radius)
	var t: float = state.elapsed
	draw_circle(at, r, Color(0.20, 0.0, 0.30, 0.30 * fade))
	for k in 3:
		var start := t * (0.8 + 0.3 * float(k)) * (1.0 if k % 2 == 0 else -1.0) + float(k)
		draw_arc(at, r * (0.55 + 0.2 * float(k)), start, start + 3.6, 24, Color(0.75, 0.40, 1.0, 0.55 * fade), 2.0, false)
	draw_arc(at, r, 0.0, TAU, 40, Color(0.85, 0.55, 1.0, 0.7 * fade), 1.5, false)
	glows.append([at, r * 1.2, Color(0.6, 0.2, 1.0, 0.22 * fade)])

func _draw_chain_arc(flash: Dictionary) -> void:
	var a: Vector2 = flash.pos
	var b: Vector2 = flash.to
	if a.distance_to(b) < 2.0: return
	var left: float = clampf(float(flash.life) / 0.5, 0.0, 1.0)
	var strength: float = pow(left, 0.7)
	var seed_value: int = int(a.x * 3.1 + a.y * 7.7 + b.x) + int((1.0 - left) * 14.0) # re-jagged ~every 35 ms
	var bolt: PackedVector2Array = NeonKinds._lightning(a, b, minf(22.0, a.distance_to(b) * 0.12), 9, seed_value)
	draw_polyline(bolt, Color(0.35, 0.75, 1.0, 0.35 * strength), 6.0, false)
	draw_polyline(bolt, Color(0.70, 0.92, 1.0, 0.9 * strength), 2.0, false)
	draw_polyline(bolt, Color(1, 1, 1, strength), 1.0, false)
	for fork in 2:
		var from: Vector2 = bolt[3 + fork * 3]
		var away: Vector2 = a.direction_to(b).rotated((0.9 if fork == 0 else -0.8) + 0.3 * sin(float(seed_value + fork)))
		var branch: PackedVector2Array = NeonKinds._lightning(from, from + away * a.distance_to(b) * 0.18, 5.0, 4, seed_value + 11 + fork)
		draw_polyline(branch, Color(0.75, 0.93, 1.0, 0.7 * strength), 1.2, false)
	for k in 6:
		var d := Vector2.from_angle(float(k) * TAU / 6.0 + float(seed_value % 5))
		var spark := 4.0 + 10.0 * (1.0 - left)
		draw_line(b + d * spark * 0.4, b + d * spark, Color(0.85, 0.96, 1.0, strength), 1.4, false)
	glows.append([b, 16.0, Color(0.45, 0.8, 1.0, 0.45 * strength)])
	glows.append([a.lerp(b, 0.5), a.distance_to(b) * 0.25, Color(0.4, 0.75, 1.0, 0.12 * strength)])

## The ship's death (user request 2026-10-18, showier): a white core flash, shock rings, a chain of small blasts, hull shards that spin away,
## sparks and embers that drift up. Everything is a function of the time since the hit, so it plays the same at any frame rate.
func _draw_ship_death() -> void:
	var t: float = state.DEATH_DURATION - state.death_timer
	var at: Vector2 = state.death_pos
	var neon: Color = state.Ships.style_of(state.ship_id).get("neon", Color(0.3, 0.9, 1.0))
	# The core.
	if t < 0.5:
		var f: float = t / 0.5
		draw_circle(at, 26.0 + 150.0 * f, Color(1, 0.97, 0.92, 0.95 * (1.0 - f) * (1.0 - f)))
		draw_circle(at, 14.0 + 60.0 * f, Color(1, 0.85, 0.5, 0.9 * (1.0 - f)))
		glows.append([at, 340.0 * (0.4 + f), Color(1, 0.8, 0.55, 0.55 * (1.0 - f))])
	# Shock rings, staggered, the first white and the others in the ship's colour and fire.
	for ring in 4:
		var local: float = t - 0.11 * float(ring)
		if local < 0.0 or local > 1.4: continue
		var p: float = local / 1.4
		var out: float = 1.0 - pow(1.0 - p, 3.0)
		var colour: Color = Color(1, 0.96, 0.9) if ring == 0 else (neon.lightened(0.3) if ring % 2 == 1 else Color(1.0, 0.6, 0.25))
		draw_arc(at, 18.0 + (300.0 + 70.0 * float(ring)) * out, 0.0, TAU, 80, Color(colour, (1.0 - p) * 0.9), 9.0 * (1.0 - p) + 1.5, false)
		draw_arc(at, 12.0 + (280.0 + 70.0 * float(ring)) * out, 0.0, TAU, 80, Color(colour, (1.0 - p) * 0.25), 26.0 * (1.0 - p) + 3.0, false)
		glows.append([at + Vector2.from_angle(float(ring)) * (300.0 * out), 30.0, Color(colour, 0.3 * (1.0 - p))])
	# A chain of small blasts over the wreck.
	for k in 14:
		var local: float = t - 0.07 * float(k)
		if local < 0.0 or local > 0.8: continue
		var p: float = local / 0.8
		var where: Vector2 = at + Vector2.from_angle(float(k) * 2.399) * (8.0 + 62.0 * fposmod(float(k) * 0.618, 1.0))
		var r: float = 26.0 + 14.0 * float(k % 3)
		draw_circle(where, r * (0.4 + p), Color(1.0, 0.5, 0.2, 0.6 * (1.0 - p)))
		draw_circle(where, r * 0.5 * (0.4 + p), Color(1.0, 0.95, 0.75, 0.9 * (1.0 - p)))
		draw_arc(where, r * (0.3 + 1.1 * p), 0.0, TAU, 28, Color(1.0, 0.75, 0.45, 1.0 - p), 3.0 * (1.0 - p) + 1.0, false)
		glows.append([where, r * 2.4, Color(1.0, 0.45, 0.2, 0.4 * (1.0 - p))])
	# Hull shards: triangles that fly out, tumble and fade, half hull-grey and half the ship's colour.
	var shard_fade: float = clampf(1.0 - (t - 0.9) / 1.5, 0.0, 1.0)
	if shard_fade > 0.0:
		for k in 18:
			var angle: float = float(k) * TAU / 18.0 + Visuals.noise(k, 5) * 0.7
			var speed: float = 150.0 + 330.0 * Visuals.noise(k, 6)
			var travel: float = speed * (1.0 - exp(-2.6 * t)) / 2.6
			var centre: Vector2 = at + Vector2.from_angle(angle) * travel + Vector2(0, 40.0 * t * t * (0.4 + Visuals.noise(k, 8)))
			var spin: float = (Visuals.noise(k, 7) - 0.5) * 14.0 * t
			var scale_px: float = 8.0 + 12.0 * Visuals.noise(k, 9)
			var shape := PackedVector2Array()
			for corner in 3: shape.append(centre + Vector2.from_angle(spin + float(corner) * TAU / 3.0 + Visuals.noise(k, 10 + corner)) * scale_px * (0.6 + 0.8 * Visuals.noise(k, 13 + corner)))
			var tint: Color = Color(0.82, 0.88, 0.95) if k % 2 == 0 else neon.lightened(0.15)
			var hot: float = clampf(1.0 - t / 0.5, 0.0, 1.0)
			if Geometry2D.triangulate_polygon(shape).size() >= 3: draw_colored_polygon(shape, Color(tint.lerp(Color(1.0, 0.85, 0.5), hot), shard_fade))
			var loop := PackedVector2Array(shape)
			loop.append(shape[0])
			draw_polyline(loop, Color(1, 1, 1, 0.8 * shard_fade), 1.4, false)
			glows.append([centre, scale_px * 1.8, Color(tint, 0.22 * shard_fade)])
	# Sparks: short lines thrown out fast, slowing, then gone.
	for k in 56:
		var life: float = 0.5 + 0.9 * Visuals.noise(k, 21)
		if t > life: continue
		var p: float = t / life
		var angle: float = Visuals.noise(k, 22) * TAU
		var reach: float = (90.0 + 380.0 * Visuals.noise(k, 23)) * (1.0 - pow(1.0 - p, 2.0))
		var head: Vector2 = at + Vector2.from_angle(angle) * reach
		var tail: Vector2 = at + Vector2.from_angle(angle) * maxf(0.0, reach - (10.0 + 34.0 * (1.0 - p)))
		draw_line(tail, head, Color(1.0, 0.8 - 0.4 * p, 0.35, 1.0 - p), 2.5 * (1.0 - p) + 0.8, false)
	# Embers drifting up from the wreck.
	if t > 0.35:
		for k in 36:
			var born: float = 0.35 + 0.5 * Visuals.noise(k, 31)
			var local: float = t - born
			if local < 0.0 or local > 1.6: continue
			var p: float = local / 1.6
			var drift: Vector2 = at + Vector2((Visuals.noise(k, 32) - 0.5) * 140.0 + sin(local * 4.0 + float(k)) * 8.0, 20.0 - local * (40.0 + 60.0 * Visuals.noise(k, 33)))
			draw_circle(drift, 2.4 * (1.0 - p) + 0.6, Color(1.0, 0.65 - 0.3 * p, 0.25, 0.9 * (1.0 - p)))
	# A dark red haze left behind.
	var haze: float = clampf(t / 1.2, 0.0, 1.0)
	draw_circle(at, 70.0 + 120.0 * haze, Color(0.55, 0.08, 0.12, 0.16 * (1.0 - clampf((t - 1.2) / 1.4, 0.0, 1.0))))

## The staged death of a boss: blasts popping across the body one after another, then one huge white flash with rings and debris.
func _draw_boss_death(fx: Dictionary) -> void:
	var t: float = fx.age
	var r: float = fx.radius
	var pos: Vector2 = fx.pos
	var body: Dictionary = fx.get("body", {})
	var body_time: float = state.BossFlow.DEATH_BODY
	if not body.is_empty() and t < body_time:
		# The body's last moments (2026-10-24, slower): trembling harder and harder, light breaking out through cracks that
		# spread, turning white all over, swelling just before it bursts.
		var u: float = t / body_time
		var tremble := Vector2(sin(t * 97.0), cos(t * 83.0)) * r * 0.08 * u
		var swell: float = 1.0 + 0.12 * pow(u, 4.0)
		var drawn: float = r * DRAW_SCALE * swell
		body.phase_flash = 0.0
		NeonKinds.draw(self, neon_lines, body, pos + tremble, drawn, float(body.get("rotation", 0.0)), state.elapsed, pos + Vector2(0, 100), 0.4 * u + 0.4 * absf(sin(t * 20.0)) * u)
		for k in 9:
			var d := Vector2.from_angle(float(k) * TAU / 9.0 + 0.4)
			var reach: float = drawn * (0.2 + 1.1 * u)
			var crack := PackedVector2Array([pos + tremble])
			for step in 4: crack.append(pos + tremble + d.rotated(0.4 * sin(float(k * 3 + step))) * reach * float(step + 1) / 4.0)
			draw_polyline(crack, Color(1.0, 0.9, 0.75, 0.9 * u), 2.0 + 3.0 * u, false)
		draw_circle(pos + tremble, drawn * 1.05, Color(1, 1, 1, pow(u, 1.6))) # whitening
		glows.append([pos, drawn * (1.5 + 2.0 * u), Color(1.0, 0.95, 0.9, 0.6 * u)])
	for k in 15:
		var local: float = t - (body_time - 1.5) - 0.10 * float(k)
		if local < 0.0 or local > 0.7 or 0.10 * float(k) > 1.45: continue
		var angle: float = float(k) * 2.399
		var at: Vector2 = pos + Vector2.from_angle(angle) * r * (0.15 + 0.85 * fposmod(float(k) * 0.618, 1.0))
		var progress: float = local / 0.7
		var fade: float = 1.0 - progress
		draw_circle(at, r * 0.28 * (0.3 + progress), Color(1.0, 0.5, 0.2, 0.55 * fade))
		draw_circle(at, r * 0.13 * (0.4 + progress), Color(1.0, 0.95, 0.7, 0.85 * fade))
		draw_arc(at, r * (0.1 + 0.38 * progress), 0.0, TAU, 32, Color(1.0, 0.7, 0.4, fade), 3.0 * fade + 1.0, false)
		glows.append([at, r * 1.0, Color(1.0, 0.45, 0.2, 0.38 * fade)])
	var finale: float = t - body_time
	if finale > 0.0:
		var f: float = clampf(finale / 1.6, 0.0, 1.0)
		var fade: float = (1.0 - f) * (1.0 - f)
		draw_circle(pos, r * (0.6 + 4.2 * f), Color(1, 0.97, 0.9, 0.85 * fade))
		for ring in 3:
			draw_arc(pos, r * (0.5 + (3.4 + float(ring)) * f * (1.0 - 0.15 * float(ring))), 0.0, TAU, 80, Color(1.0, 0.75 - 0.15 * float(ring), 0.4, 0.9 * fade), 10.0 * fade + 2.0, false)
		for debris in 36:
			var dir := Vector2.from_angle(float(debris) * TAU / 36.0 + 0.3 * float(debris % 3))
			var start: Vector2 = pos + dir * r * (0.4 + 3.0 * f)
			draw_line(start, start + dir * (16.0 + 40.0 * (1.0 - f)), Color(1.0, 0.85, 0.6, fade), 3.0, false)
		glows.append([pos, r * (2.0 + 5.0 * f), Color(1, 0.8, 0.5, 0.55 * fade)])

## A shield plate of an orbit meteor broke (it takes one shot, user rule 2026-10-15): a white flash,
## a ring that spreads and cyan shards flying out of the plate.
func _draw_plate_break(flash: Dictionary) -> void:
	var cyan := NeonKinds.colour_of(23)
	var progress: float = clampf(1.0-float(flash.life)/0.5,0.0,1.0)
	var fade := 1.0-progress
	var at: Vector2 = flash.pos
	var scale := maxf(14.0,float(flash.radius))
	draw_circle(at,scale*0.5*(1.0-progress*0.5),Color(1,1,1,0.55*fade*fade))
	draw_arc(at,scale*(0.3+1.4*progress),0,TAU,40,Color(cyan.lerp(Color.WHITE,0.5),0.9*fade),3.0*fade+1.0,false)
	for i in 14:
		var angle := float(i)*TAU/14.0+float(i%3)*0.21
		var direction := Vector2.from_angle(angle)
		var start := at+direction*scale*(0.2+1.1*progress*(0.7+0.3*float(i%4)/3.0))
		var length := scale*0.45*fade+3.0
		draw_line(start,start+direction.rotated(0.5)*length,Color(cyan.lerp(Color.WHITE,0.35),0.95*fade),2.5,false)
	glows.append([at,scale*(1.2+progress),Color(cyan,0.55*fade)])

## Coming back to life (2026-12-11 user): a column of light drops onto the ship, a white core flares, two shock rings throw the
## meteors back to the push reach and golden sparks rise. 1.2 s.
func _draw_revive_burst(flash: Dictionary) -> void:
	var u: float = clampf(1.0 - float(flash.life) / 1.2, 0.0, 1.0)
	var fade: float = 1.0 - u
	var at: Vector2 = flash.pos
	var reach: float = float(flash.radius)
	var gold := Color(1.0, 0.86, 0.45)
	# The column: wide and soft, then a bright thin heart, both narrowing as it fades.
	var half: float = 46.0 * (1.0 - 0.6 * u)
	draw_rect(Rect2(at.x - half, at.y - 760.0, half * 2.0, 760.0), Color(gold, 0.20 * fade * fade))
	draw_rect(Rect2(at.x - half * 0.3, at.y - 760.0, half * 0.6, 760.0), Color(1.0, 0.98, 0.9, 0.55 * fade * fade))
	# The flare on the ship.
	draw_circle(at, 30.0 + 50.0 * u, Color(1.0, 0.95, 0.8, 0.6 * fade * fade))
	draw_circle(at, 16.0 * fade + 4.0, Color(1, 1, 1, 0.9 * fade))
	# Two rings racing out to where the meteors are thrown.
	for ring in 2:
		var go: float = clampf(u * 1.6 - float(ring) * 0.25, 0.0, 1.0)
		if go <= 0.0: continue
		var r: float = reach * (1.0 - pow(1.0 - go, 2.0))
		draw_arc(at, r, 0.0, TAU, 72, Color(gold.lerp(Color.WHITE, 0.4), 0.9 * (1.0 - go)), 8.0 * (1.0 - go) + 1.5, true)
	# Rising sparks.
	for k in 18:
		var lane: float = (float(k) / 17.0 - 0.5) * 120.0
		var rise: float = fposmod(u * 1.4 + float(k) * 0.137, 1.0)
		var p := at + Vector2(lane + sin(float(k) * 2.3 + u * 6.0) * 10.0, -rise * 220.0)
		draw_circle(p, 2.5 * (1.0 - rise) + 0.8, Color(gold, fade * (1.0 - rise)))

## A shot landed on the meteor at `at`: flash on the side that faces the player.
func _add_impact(at: Vector2) -> void:
	for enemy: Dictionary in state.enemies:
		if enemy.pos != at: continue
		var toward: Vector2 = Vector2(enemy.pos).direction_to(state.player)
		if impacts.size() < 24: impacts.append({"pos": Vector2(enemy.pos) + toward * float(enemy.radius) * 0.85, "away": toward, "life": IMPACT_TIME, "seed": int(enemy.id) + impacts.size()})
		hit_glow[int(enemy.id)] = FLASH_TIME
		return

static var _baked_backdrop: Texture2D
func _bake_backdrop(picture: Texture2D, target: TextureRect) -> void:
	if _baked_backdrop != null:
		target.texture = _baked_backdrop
		return
	var grade := ShaderMaterial.new()
	grade.shader = preload("res://shaders/background_grade.gdshader")
	if DisplayServer.get_name() == "headless":
		target.material = grade # nothing is drawn headless; keep the old path
		return
	var port := SubViewport.new()
	port.size = Vector2i(picture.get_size())
	port.transparent_bg = false
	port.render_target_update_mode = SubViewport.UPDATE_ONCE
	var rect := TextureRect.new()
	rect.texture = picture
	rect.material = grade
	rect.size = picture.get_size()
	port.add_child(rect)
	add_child(port)
	target.material = grade # graded live until the baked copy is ready (one or two frames)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(port) or not is_instance_valid(target): return
	var baked := ImageTexture.create_from_image(port.get_texture().get_image())
	_baked_backdrop = baked
	target.texture = baked
	target.material = null
	port.queue_free()

## Comet trails (2026-10-29 optimisation, crowds): the ribbons stay where they were laid and fade over eight seconds, so they are
## drawn into their own canvas every other frame (1-1.5 ms with a few comets); their glow is carried over between redraws.
var _trail_node: BodyNode
var _trail_frame := -999
func _draw_comet_trails(heads: Dictionary, fades: Dictionary) -> void:
	if preview:
		NeonKinds.draw_trails(self, neon_lines, state.trails, state.elapsed, heads, fades)
		return
	if _trail_node == null:
		_trail_node = BodyNode.new()
		_trail_node.show_behind_parent = true
		add_child(_trail_node)
	var frame := Engine.get_frames_drawn()
	_replay_glow(_trail_node.glow, Transform2D.IDENTITY) # the last drawing's glow (the new one is collected after this frame's)
	if frame - _trail_frame >= 2 or frame < _trail_frame:
		_trail_frame = frame
		var trails: Array = state.trails.duplicate()
		var elapsed: float = state.elapsed
		_trail_node.glow = NeonGem.empty_glow()
		_trail_node.painter = func(canvas: CanvasItem, glow: Dictionary) -> void: NeonKinds.draw_trails(canvas, glow, trails, elapsed, heads, fades)
		_trail_node.queue_redraw()

## A child drawn behind this node with its own shader.
func _shader_layer(layer_name: String, shader_path: String, painter: Callable) -> Node2D:
	var layer := Node2D.new()
	layer.name = layer_name
	layer.show_behind_parent = true
	if ResourceLoader.exists(shader_path):
		var material := ShaderMaterial.new()
		material.shader = load(shader_path)
		layer.material = material
	layer.draw.connect(painter)
	add_child(layer)
	return layer

## Fixed backdrop (user brief 2026-10-14): a picture on its own layer below the world, filling
## the screen without distortion. Until the picture exists the layer is plain dark navy.
func _build_backdrop() -> void:
	backdrop_layer = CanvasLayer.new()
	backdrop_layer.name = "Backdrop"
	backdrop_layer.layer = -10
	add_child(backdrop_layer)
	var base := ColorRect.new()
	base.name = "Base"
	base.color = Color("05061a")
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop_layer.add_child(base)
	var picture := Visuals.texture(BACKGROUND_NAME)
	if picture == null: return
	var image := TextureRect.new()
	image.name = "Picture"
	image.texture = picture
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# 2026-10-23: the colour grade used to run on every pixel of the full-screen picture every frame (five texture reads each); the
	# picture never changes, so it is graded once into a texture of its own and that is shown instead.
	_bake_backdrop(picture, image)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop_layer.add_child(image)

func _draw_rocks() -> void:
	var perf_t := Time.get_ticks_usec() if perf_on else 0
	_draw_rocks_now()
	if perf_on: _perf_add("rocks", perf_t)

func _draw_rocks_now() -> void:
	var points: PackedVector2Array = rock_mesh.points
	if points.is_empty(): return
	RenderingServer.canvas_item_add_triangle_array(rock_layer.get_canvas_item(), EnemyBars.order(points.size()), points, rock_mesh.colors, rock_mesh.uvs)

## Outlines and edge highlights of every meteor, two batches above the bodies.
func _draw_edges() -> void:
	for spot: Array in rock_mesh.glows: glows.append(spot)
	if rock_mesh.edge.size() >= 2: edge_layer.draw_multiline_colors(rock_mesh.edge, rock_mesh.edge_colors, 1.5, false)
	if rock_mesh.rim.size() >= 2: edge_layer.draw_multiline_colors(rock_mesh.rim, rock_mesh.rim_colors, 1.4, false)

func _draw_glow() -> void:
	var perf_t := Time.get_ticks_usec() if perf_on else 0
	NeonGem.draw_glow(glow_layer, neon_lines)
	# Additive glow sprites overlap a lot (heavy for integrated graphics): level 2 draws them smaller, level 3 only the strong ones.
	var glow_size := 1.0 if quality < 2 else 0.7
	for spot: Array in glows:
		if quality >= 3 and Color(spot[2]).a < 0.5: continue
		Visuals.glow(glow_layer, spot[0], float(spot[1]) * glow_size, spot[2])
	if perf_on:
		_perf_add("glow", perf_t)
		perf["glow_spots"] = float(perf.get("glow_spots", 0.0)) + float(glows.size())

const XpArt = preload("res://scripts/ui/xp_art.gd")
var xp_textures: Array[Texture2D] = [preload("res://assets/xp/xp_0.png"), preload("res://assets/xp/xp_1.png"), preload("res://assets/xp/xp_2.png"), preload("res://assets/xp/xp_3.png"), preload("res://assets/xp/xp_4.png"), preload("res://assets/xp/xp_5.png"), preload("res://assets/xp/xp_6.png")] # 신화, 신성 (P5-04)
var _xp_pops_seen := 0
var xp_pop_life := 0.0

## Profiling (tests/perf_probe.gd): microseconds spent per section, summed while `perf_on`.
var perf_on := false
var perf: Dictionary = {}
func _perf_add(key: String, since: int) -> void:
	perf[key] = float(perf.get(key, 0.0)) + float(Time.get_ticks_usec() - since)

## The meteor's name under it, as in the source (kinds 4 and up there; the split meteor too,
## user direction 2026-10-14), in its neon colour with a dark outline so it reads on any backdrop.
var _name_lines: Dictionary = {}
var _meteor_names: Dictionary = {}
## A hatchling drawn as the small arrow (a mini mine is drawn as a small mine instead, 2026-10-30 user).
static func _arrow(enemy: Dictionary) -> bool:
	return bool(enemy.get("hatchling", false)) and not bool(enemy.get("infected_spawned_mine", false))

func _draw_name(enemy: Dictionary, kind: int) -> void:
	if bool(enemy.get("mine_dead", false)): return
	var label := _meteor_name(kind)
	if label == "": return
	var colour: Color = NeonKinds.colour_of(kind) if kind in NeonKinds.KINDS else (NeonSpecials.colour_of(kind == 5) if kind in Special.DASH_KINDS else (ORDINARY_NAME_COLOUR.get(kind, Special.COLORS.get(kind, Color.WHITE))))
	var at: Vector2 = Vector2(enemy.pos) + Vector2(-60, float(enemy.radius) * DRAW_SCALE + 21)
	# The shared field font (Fonts.ui_bold, IBM Plex Sans KR) at a size that keeps Korean legible.
	# Shaped once per name and kept (2026-10-29 optimisation: draw_string shaped the text again every frame for every meteor).
	var line: TextLine = _name_lines.get(label)
	if line == null:
		line = TextLine.new()
		line.add_string(label, UI_FONT, 13)
		line.width = 120.0
		line.alignment = HORIZONTAL_ALIGNMENT_CENTER
		_name_lines[label] = line
	_names.append([at - Vector2(0.0, line.get_line_ascent()), line, colour.lerp(Color.WHITE, 0.25)])

## A meteor kind's name from the data, found by the entry's own id (not its place in the list).
func _meteor_name(kind: int) -> String:
	if _meteor_names.has(kind): return String(_meteor_names[kind])
	for entry: Dictionary in state.meteors:
		if int(entry.get("id", -1)) == kind:
			var label := str(entry.get("name", ""))
			_meteor_names[kind] = label
			return label
	_meteor_names[kind] = ""
	return ""

func _draw_boss_detail(e: Dictionary, color: Color) -> void:
	if int(e.kind) in NeonKinds.KINDS:
		# The neon bodies draw their own phase details; only the phase-change ring is shared.
		return
	var phase := int(e.phase)
	var r := float(e.radius)
	if int(e.kind) == 13:
		var blades := 6 if phase >= 2 else 3
		for i in blades:
			var direction := Vector2.from_angle(float(e.rotation)*(1.45 if phase >= 2 else 1.0)+i*TAU/blades)
			draw_line(e.pos+direction*r*0.18,e.pos+direction*r*(1.02 if phase >= 2 else 0.82),Color("ffc469"),6 if phase >= 2 else 5,false)
		draw_arc(e.pos,r*0.34,0,TAU,32,Color("ffe1aa"),3,false)
		if phase >= 2:
			for i in 8:
				var direction := Vector2.from_angle(i*TAU/8-float(e.rotation)*0.45)
				draw_line(e.pos+direction*r*0.78,e.pos+direction*r*1.42,Color("ff4c27"),7,false)
			draw_arc(e.pos,r*1.28,0,TAU,56,Color("ff6331"),5,false)
	else:
		draw_arc(e.pos,r*0.72,0,TAU,48,Color("ff5ab4"),4,false)
		for layer in phase:
			draw_arc(e.pos,r+12+layer*13+5*sin(state.elapsed*(2.4+layer*0.3)),0,TAU,64,Color("db65ff"),2+layer*0.7,false)
		draw_circle(e.pos,r*0.28,Color("12051c"))
		draw_circle(e.pos,r*0.13,Color("ffe0f5"))
		var eyes := 6+2*(phase-1)
		for i in eyes:
			var angle := -float(e.rotation)*(1.8+phase*0.22)+i*TAU/eyes
			draw_circle(e.pos+Vector2.from_angle(angle)*r*(0.58+0.08*(phase-1)),4+phase,Color("ff509b"))
	if float(e.phase_flash) > 0:
		draw_arc(e.pos,r+20+(2-float(e.phase_flash))*25,0,TAU,64,Color(color,minf(1,float(e.phase_flash))),3,false)

func _draw_boss_special() -> void:
	BossPatternView.arena_wall(self, state, glows)
	# Hazards include the marks of #5 (drawn by BossPatternView since the 2026-10-20 quality pass).
	BossPatternView.hazards(self, state, glows)
	BossPatternView.dash_gimmicks(self, state, glows)

	# #23: the cutter riding every slash is a real 차원 추격자 since P2-02 (drawn with the meteors); its lane and scar are BossPatternView.slashes.
	for marker: Dictionary in state.boss_summons:
		if marker.delay > 0.7: continue
		draw_arc(marker.pos,36,0,TAU,32,Color("ffb466"),3,false)
		draw_line(marker.pos-Vector2(48,0),marker.pos+Vector2(48,0),Color("ffb466"),2)
		draw_line(marker.pos-Vector2(0,48),marker.pos+Vector2(0,48),Color("ffb466"),2)
	for warp: Dictionary in state.boss_teleports:
		draw_circle(warp.pos,89,Color(1,0.3,0.1,0.12))
		draw_arc(warp.pos,89,0,TAU,56,Color("ff8f5f"),3,false)
		draw_string(UI_FONT,warp.pos+Vector2(-60,-97),"도약 경고 %.1f" % warp.life,HORIZONTAL_ALIGNMENT_CENTER,120,18,Color("ffbc7f"))
	for core: Dictionary in state.boss_cores: _draw_absorb_core(core)
	for boss_e: Dictionary in state.enemies:
		if float(boss_e.get("imp_invuln", 0.0)) > 0.0:
			var bp: Vector2 = boss_e.pos
			var br: float = float(boss_e.radius) * 1.38
			var hex := PackedVector2Array()
			for hi in 6: hex.append(bp + Vector2.from_angle(real_elapsed * 0.8 + float(hi) * TAU / 6.0) * br)
			draw_colored_polygon(hex, Color(1.0, 0.25, 0.78, 0.16))
			hex.append(hex[0])
			draw_polyline(hex, Color(1.0, 0.48, 0.88, 0.92), 3.0, true)
			draw_string(Fonts.ui_bold(), bp + Vector2(-95, -br - 12), "무적 · 대시로 분홍 구체 반사!", HORIZONTAL_ALIGNMENT_CENTER, 190, 14, Color(1.0, 0.78, 0.96))

## The clock laser does not fire along every radial line. It starts at one edge and rotates through the configured arc.
## Show that swept area as one restrained sector so the warning cannot be mistaken for a simultaneous straight-line volley.
func _draw_clock_laser_warning(hazard: Dictionary, color: Color) -> void:
	var origin: Vector2 = hazard.from
	var ready := clampf(float(hazard.age) / maxf(0.01, float(hazard.delay)), 0.0, 1.0)
	var start_angle := float(hazard.start)
	var direction := 1.0 if float(hazard.speed) >= 0.0 else -1.0
	var sweep_angle := direction * absf(float(hazard.get("arc", PI)))
	var reach := 1600.0
	var steps := 36
	var sector := PackedVector2Array([origin])
	var outer_arc := PackedVector2Array()
	for index in steps + 1:
		var angle := start_angle + sweep_angle * float(index) / float(steps)
		sector.append(origin + Vector2.from_angle(angle) * reach)
		outer_arc.append(origin + Vector2.from_angle(angle) * 300.0)
	# Keep the interior dark enough that bullets remain readable; the boundaries and arrows carry the warning.
	draw_colored_polygon(sector, Color(color, 0.035 + 0.055 * ready))
	draw_polyline(outer_arc, Color(color.lerp(Color.WHITE, 0.22), 0.50 + 0.25 * ready), 3.0, false)
	var start_dir := Vector2.from_angle(start_angle)
	var end_dir := Vector2.from_angle(start_angle + sweep_angle)
	draw_line(origin, origin + start_dir * reach, Color(0.03, 0.01, 0.04, 0.62), 8.0, false)
	draw_line(origin, origin + start_dir * reach, Color(color.lerp(Color.WHITE, 0.45), 0.72 + 0.20 * ready), 3.0 + 1.5 * ready, false)
	draw_dashed_line(origin, origin + end_dir * reach, Color(color.lerp(Color.WHITE, 0.20), 0.38 + 0.28 * ready), 2.0, 18.0, false)
	# A short charge arc fills from the real start toward the real end while the firing timer counts down.
	var charge_arc := PackedVector2Array()
	var charge_steps := maxi(2, int(32.0 * ready))
	for index in charge_steps + 1:
		var fraction := ready * float(index) / float(charge_steps)
		charge_arc.append(origin + Vector2.from_angle(start_angle + sweep_angle * fraction) * 222.0)
	if charge_arc.size() > 1:
		draw_polyline(charge_arc, Color(1.0, 0.88, 0.72, 0.55 + 0.35 * ready), 4.0, false)
	# Chevrons point along the tangent, making clockwise/counter-clockwise motion readable without text.
	for arrow_index in 5:
		var fraction := 0.14 + float(arrow_index) * 0.18
		var angle := start_angle + sweep_angle * fraction
		var radial := Vector2.from_angle(angle)
		var tangent := Vector2.from_angle(angle + direction * PI * 0.5)
		var tip := origin + radial * 270.0
		draw_polyline(PackedVector2Array([tip - tangent * 15.0 + radial * 8.0, tip, tip - tangent * 15.0 - radial * 8.0]), Color(1.0, 0.88, 0.72, 0.55 + 0.35 * ready), 3.0, false)
	draw_circle(origin, 9.0 + 4.0 * ready, Color(color, 0.70 + 0.20 * ready))

## 흡수 코어 (a boss pattern): a faceted crystal lit from inside, ringed by turning arcs, pulling streams of light in from all round; a beam with
## flowing sparks ties it to the boss, whose body wears a hexagon shield while the core lives. Its life shows as a ring, its health as a bar.
func _draw_absorb_core(core: Dictionary) -> void:
	var color: Color = state.BossFlow.COLORS[int(core.kind)]
	var boss: Dictionary = state.BossSpecial.owner(state,int(core.owner))
	var time: float = state.elapsed
	var at: Vector2 = core.pos
	if not boss.is_empty():
		var shield_r: float = float(boss.radius) + 10.0
		var hexagon := PackedVector2Array()
		for i in 7: hexagon.append(boss.pos + Vector2.from_angle(float(i) * TAU / 6.0 + time * 0.3) * shield_r * 1.12)
		draw_colored_polygon(hexagon.slice(0, 6), Color(0.45, 0.85, 1.0, 0.10))
		draw_polyline(hexagon, Color(0.55, 0.9, 1.0, 0.9), 3.0, false)
		draw_arc(boss.pos, shield_r, 0, TAU, 64, Color(0.7, 0.95, 1.0, 0.45), 2.0, false)
		draw_string(UI_FONT, boss.pos + Vector2(-40, -boss.radius - 18), "피해 무효", HORIZONTAL_ALIGNMENT_CENTER, 80, 17, Color("8adfff"))
		draw_line(at, boss.pos, Color(color, 0.35), 5.0, false)
		draw_line(at, boss.pos, Color(1, 1, 1, 0.55), 1.5, false)
		for k in 7:
			var along: float = fposmod(time * 0.9 + float(k) / 7.0, 1.0)
			var bead: Vector2 = at.lerp(boss.pos, along)
			draw_circle(bead, 4.0, Color(color.lightened(0.5), 0.9))
			glows.append([bead, 14.0, Color(color, 0.5)])
	# Light drawn in from all round: spiralling motes that shrink as they arrive.
	for k in 14:
		var phase: float = fposmod(time * 0.8 + float(k) * 0.0714, 1.0)
		var angle: float = float(k) * TAU / 14.0 + time * 0.5 + (1.0 - phase) * 1.6
		var reach: float = 28.0 + 150.0 * (1.0 - phase)
		var mote: Vector2 = at + Vector2.from_angle(angle) * reach
		var behind: Vector2 = at + Vector2.from_angle(angle - 0.18) * (reach + 16.0)
		draw_line(behind, mote, Color(color.lightened(0.4), 0.55 * phase), 2.0, false)
		draw_circle(mote, 2.8 * phase + 0.8, Color(1, 0.95, 1.0, 0.85 * phase))
	var beat: float = 0.5 + 0.5 * sin(time * 5.0)
	glows.append([at, 120.0 + 18.0 * beat, Color(color, 0.40)])
	glows.append([at, 46.0, Color(1.0, 0.9, 0.95, 0.35 + 0.2 * beat)])
	draw_circle(at, 38.0, Color(0.05, 0.03, 0.10, 0.9))
	NeonGem.draw(self, neon_lines, at, 30.0 + 2.0 * beat, time * 0.8, "large", absi(int(core.id)), 0.0, color, [color.darkened(0.65), color.lerp(Color.WHITE, 0.75)], {"halo": false})
	for k in 2:
		var spin: float = time * (1.6 if k == 0 else -1.1) + float(k) * 1.7
		draw_arc(at, 44.0 + 6.0 * float(k), spin, spin + 2.2, 24, Color(color.lightened(0.3), 0.9), 3.0, false)
		draw_arc(at, 44.0 + 6.0 * float(k), spin + PI, spin + PI + 1.4, 18, Color(1, 1, 1, 0.75), 2.0, false)
	draw_arc(at, 56.0, -PI / 2, -PI / 2 + TAU * clampf(core.life / 8, 0, 1), 48, color, 4, false)
	draw_rect(Rect2(at + Vector2(-36, 64), Vector2(72, 6)), Color("29334a"))
	draw_rect(Rect2(at + Vector2(-36, 64), Vector2(72 * maxf(0, core.hp / core.max_hp), 6)), color)
	draw_string(UI_FONT, at + Vector2(-65, -70), "흡수 코어 %.1f초" % core.life, HORIZONTAL_ALIGNMENT_CENTER, 130, 18, color)

## 절대영도 (user request 2026-10-22): while it holds, every enemy, shot, trail and pattern stands completely still, their
## animations too. The world is drawn with the clock stopped at the moment the freeze began (`state.elapsed` is swapped
## for the drawing only and put back at once); the ship and the player's own things use `real_elapsed`.
var real_elapsed := 0.0
var _frozen_at := -1.0
var _frozen_looks: Dictionary = {}

## Vulkan warm-up (2026-10-29): on a machine's first run Vulkan builds each kind of drawing (line, polygon, arc, text, texture...)
## the first time it is used, a 30-40 ms frame mid-run. The first world frame draws one of each far off screen; later runs read
## the built pipelines from the disk cache anyway.
var _warmed := false
func _warm_pipelines() -> void:
	_warmed = true
	var o := Vector2(-3000.0, -3000.0) # off screen, near enough that float precision keeps the triangle whole
	var c := Color(1, 1, 1, 0.02)
	var tri := PackedVector2Array([o, o + Vector2(24, 0), o + Vector2(12, 20)])
	draw_rect(Rect2(o, Vector2(4, 4)), c)
	draw_rect(Rect2(o, Vector2(4, 4)), c, false, 2.0)
	draw_line(o, o + Vector2(5, 5), c, 2.0, false)
	draw_line(o, o + Vector2(5, 5), c, 2.0, true)
	draw_line(o, o + Vector2(5, 5), c, -1.0)
	draw_polyline(tri, c, 2.0, false)
	draw_polyline(tri, c, 2.0, true)
	draw_polyline_colors(tri, PackedColorArray([c, c, c]), 1.0, false)
	draw_multiline(PackedVector2Array([o, o + Vector2(4, 0)]), c, 2.0)
	draw_circle(o, 3.0, c)
	draw_circle(o, 3.0, c, false, 1.0, true)
	draw_arc(o, 5.0, 0.0, TAU, 12, c, 2.0, false)
	draw_arc(o, 5.0, 0.0, TAU, 12, c, 2.0, true)
	draw_colored_polygon(tri, c)
	draw_polygon(tri, PackedColorArray([c, c, c]))
	draw_string(UI_FONT, o, "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c)
	draw_string_outline(UI_FONT, o, "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, c)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array([0, 1, 2]), tri, PackedColorArray([c, c, c]))

func _draw() -> void:
	if not _warmed and not preview: _warm_pipelines()
	real_elapsed = float(state.elapsed) if state != null else 0.0
	if state != null and float(state.ult_freeze) > 0.0:
		if _frozen_at < 0.0: _frozen_at = real_elapsed
		state.elapsed = _frozen_at
	else:
		_frozen_at = -1.0
	var perf_t := Time.get_ticks_usec() if perf_on else 0
	_draw_world()
	if perf_on: _perf_add("world", perf_t)
	if state != null: state.elapsed = real_elapsed

func _draw_world() -> void:
	_body_frame_start()
	_execute_at = state.Synergy.execute_threshold(state, state.stat("execute")) # once a frame, not per bar
	_execute_boss_at = state.Synergy.execute_threshold(state, state.stat("execute"), true)
	# Coats: last frame's count decides crowd mode; stale cache entries of gone enemies are dropped now and then.
	_coat_crowd = _coated_now > COAT_CROWD or quality >= 2
	_coated_now = 0
	if state != null and Engine.get_frames_drawn() % 120 == 0:
		var alive := {}
		for enemy: Dictionary in state.enemies: alive[int(enemy.id)] = true
		for id: int in _coat_cache.keys():
			if not alive.has(id): _coat_cache.erase(id)
		for id: int in _frozen_looks.keys():
			if not alive.has(id): _frozen_looks.erase(id)
	glows.clear()
	_names.clear()
	contours.clear()
	ice_shapes.clear()
	neon_lines = NeonGem.empty_glow()
	rock_mesh = MeteorShapes.empty_mesh()
	if state == null: return
	if not preview: RiftView.tint(self, state, _view_rect()) # the zone's wash (P6-05)
	var boss_t := Time.get_ticks_usec() if perf_on else 0
	if not preview and not bench_skip.has("hazards"): _draw_boss_special()
	if perf_on: _perf_add("boss_hazards", boss_t)
	var sec_t := Time.get_ticks_usec() if perf_on else 0 # section timers (CPU pass 2026-10-23)
	for field: Dictionary in state.fields: _draw_frost_field(field)
	if not state.cold_trail.is_empty(): _draw_cold_trail()
	if state.ship_module != null: state.ship_module.draw_ground(self) # 플레어's 불길 지대
	for echo: Dictionary in state.void_echoes: _draw_void_echo(echo)
	if not preview and not state.over: _draw_dash()
	# The comet's trail is its damage zone itself, drawn as one ribbon exactly as wide as the zone.
	var comet_heads := {}
	var comet_motion := {}
	for comet: Dictionary in state.enemies:
		if int(comet.kind) in COMET_KINDS and comet.hp > 0:
			comet_heads[int(comet.id)] = Vector2(comet.pos)
			comet_motion[int(comet.id)] = Vector2(comet.velocity)
	# (A comet that dies leaves its trail tapering on in the trail itself, see SpecialEnemies.comet_death.)
	var comet_fades := {}
	var trails_t := Time.get_ticks_usec() if perf_on else 0
	_draw_comet_trails(comet_heads, comet_fades)
	if perf_on: _perf_add("comet_trails", trails_t)
	for echo: Dictionary in state.infected_dash_echoes:
		if float(echo.delay) > 0.0: continue
		var echo_alpha := clampf(float(echo.life) * 3.0, 0.15, 0.75)
		var echo_dir := Vector2(echo.velocity).normalized()
		draw_circle(echo.pos, float(echo.radius) * 0.72, Color(0.48, 0.08, 0.86, 0.35 * echo_alpha))
		draw_arc(echo.pos, float(echo.radius), 0.0, TAU, 24, Color(0.82, 0.48, 1.0, echo_alpha), 2.5, false)
		draw_line(echo.pos, Vector2(echo.pos) - echo_dir * float(echo.radius) * 2.4, Color(0.65, 0.2, 1.0, 0.55 * echo_alpha), float(echo.radius) * 0.55, false)
	for zone: Dictionary in state.mine_zones:
		var mine_charge: float = clampf(1.0-fmod(float(zone.age),0.16)/0.16,0,1)
		draw_circle(zone.pos,Special.MINE_RADIUS,Color(0.27,0.07,0.41,0.42))
		draw_circle(zone.pos,Special.MINE_RADIUS*0.71,Color(1,0.28,0.25,0.22))
		draw_arc(zone.pos,Special.MINE_RADIUS,0,TAU,56,Color("c540ff"),4,false)
		draw_arc(zone.pos,Special.MINE_RADIUS-7,0,TAU,52,Color("ff3d5b"),2,false)
		draw_arc(zone.pos,maxf(12,Special.MINE_RADIUS*(0.28+0.62*mine_charge)),0,TAU,40,Color("ffb746"),3,false)
		for spoke in 10:
			var spoke_angle: float = spoke*TAU/10.0-float(zone.age)*1.35
			draw_line(zone.pos+Vector2.from_angle(spoke_angle)*22,zone.pos+Vector2.from_angle(spoke_angle)*(Special.MINE_RADIUS-11),Color(0.84,0.36,1,0.57),2)
	for wave: Dictionary in state.waves:
		# A shockwave you can read at a glance: a wide pale band trailing the front, a thick bright ring,
		# a white-hot edge and a bloom, all moving with the front.
		var front: float = float(wave.radius)
		var wave_alpha: float = Special.wave_alpha(wave) if not wave.has("fade") else clampf(float(wave.fade) / 0.55, 0.0, 1.0)
		# A hacked 충격파's ring (P1-10) is the hack violet, so it reads as the ship's side.
		var ally_wave: bool = bool(wave.get("ally", false))
		var band := Color(0.62,0.36,1.0) if ally_wave else Color(0.40,0.70,1.0)
		var ring := Color(0.66,0.40,1.0) if ally_wave else Color(0.40,0.78,1.0)
		var edge_hot := Color(0.96,0.90,1.0) if ally_wave else Color(0.92,0.98,1.0)
		var inner := Color(0.76,0.55,1.0) if ally_wave else Color(0.55,0.82,1.0)
		var bloom := Color(0.66,0.40,1.0) if ally_wave else Color(0.4,0.8,1.0)
		draw_arc(wave.pos,maxf(1,front-14),0,TAU,72,Color(band,0.22 * wave_alpha),26,false)
		draw_arc(wave.pos,front,0,TAU,72,Color(ring,0.95 * wave_alpha),9,false)
		draw_arc(wave.pos,front,0,TAU,72,Color(edge_hot,wave_alpha),3,false)
		draw_arc(wave.pos,maxf(1,front-10),0,TAU,72,Color(inner,0.65 * wave_alpha),2,false)
		glows.append([Vector2(wave.pos)+Vector2(front,0),18.0,Color(bloom,0.45 * wave_alpha)])
		glows.append([Vector2(wave.pos)-Vector2(front,0),18.0,Color(bloom,0.45 * wave_alpha)])
	for pickup: Dictionary in state.buff_pickups:
		# An effect orb in the buff's colour with its symbol; the name and effect are on the HUD icon after pickup.
		# The last 3 s (2026-10-24): a slow blink -- long on, long off (0.8 s a beat, 0.5 s at the very end) -- "pick me up now".
		var left: float = 12.0 - float(pickup.age)
		if left < 3.0 and fposmod(float(pickup.age) / lerpf(0.5, 0.8, left / 3.0), 1.0) < 0.4: continue
		Icons.draw_pickup(self, UI_FONT, String(pickup.kind), pickup.pos, state.elapsed)
	if not preview: RiftView.ground(self, state, _view_rect(), real_elapsed) # 차원 붕괴 zone, 유성우 warnings (P6-03)
	if perf_on: _perf_add("sec_fields_trails_zones", sec_t); sec_t = Time.get_ticks_usec()
	# Experience crystals (2026-10-24): the baked images by grade, bobbing a little.
	for gem: Dictionary in state.gems:
		var grade: int = XpArt.grade_of(float(gem.get("units", 1.0)))
		var px: float = 30.0 + 6.0 * float(grade) # bigger, as in the original (2026-10-24)
		var bob: float = sin(state.elapsed * 3.0 + float(gem.pos.x) * 0.05) * 1.5
		draw_texture_rect(xp_textures[grade], Rect2(Vector2(gem.pos) - Vector2(px, px) * 0.5 + Vector2(0, bob), Vector2(px, px)), false)
		if grade >= 2: glows.append([gem.pos, px * 0.6, Color(XpArt.COLOURS[grade], 0.3)])
	for merge: Dictionary in state.gem_merges:
		var mgrade: int = XpArt.grade_of(float(merge.get("units", 1.0)))
		for orb: Dictionary in merge.orbs:
			draw_texture_rect(xp_textures[XpArt.grade_of(float(orb.get("units", 1.0)))], Rect2(Vector2(orb.pos) - Vector2(10, 10), Vector2(20, 20)), false)
		draw_circle(merge.pos, 10.0 + 4.0 * float(mgrade), Color(XpArt.COLOURS[mgrade], 0.18))
	for chest: Dictionary in state.chests:
		var chest_index := clampi(int(chest.tier), 0, 7)
		var texture := chest_textures[chest_index]
		var size := texture.get_size()
		var fitted := size * (48.0 / maxf(size.x, size.y))
		var tint := Color(1.0, 0.2, 0.62) if chest_index == 7 and texture == chest_textures[6] else Color.WHITE
		draw_texture_rect(texture, Rect2(chest.pos - fitted / 2, fitted), false, tint)
	if perf_on: _perf_add("sec_gems_chests", sec_t); sec_t = Time.get_ticks_usec()
	var prism_centers := {}
	for prism_owner: Dictionary in state.enemies:
		if int(prism_owner.kind) == 17: prism_centers[int(prism_owner.id)] = Vector2(prism_owner.pos)
	# Two passes: every depth wall first, then every face, so no wall is drawn over a neighbouring face.
	for prism_layer in 2:
		for edge: Dictionary in state.prism_waves:
			NeonKinds.prism_edge(self,neon_lines,edge,prism_centers.get(int(edge.owner),(Vector2(edge.a)+Vector2(edge.b))*0.5),state.elapsed,prism_layer)
	for enemy: Dictionary in state.enemies:
		var perf_t := Time.get_ticks_usec() if perf_on else 0
		var kind := int(enemy.kind)
		var enemy_color: Color = state.BossFlow.COLORS[kind] if kind in state.BossFlow.KINDS else (Color("ffd764") if kind == 24 else Special.COLORS.get(kind,COLORS[mini(kind, COLORS.size() - 1)]))
		var infected: bool = bool(enemy.get("infected",false))
		if infected: enemy_color = INFECTED
		var buffed: bool = int(enemy.get("buff_stacks", 0)) > 0 and kind != 10
		if buffed: enemy_color = BUFFED
		if kind == 24:
			# Treasure meteor: a golden trail that thins out behind it.
			var trail: Array = enemy.get("trail", [])
			for t in range(trail.size() - 1):
				var fade := float(t + 1) / float(trail.size())
				draw_line(trail[t], trail[t + 1], Color(1.0, 0.78, 0.22, 0.20 * fade), enemy.radius * 2.6 * fade, false)
				draw_line(trail[t], trail[t + 1], Color(1.0, 0.92, 0.55, 0.75 * fade), enemy.radius * 1.1 * fade, false)
			if not trail.is_empty(): draw_line(trail[trail.size() - 1], enemy.pos, Color(1.0, 0.95, 0.7, 0.9), enemy.radius * 1.1, false)
		var targeted: bool = int(enemy.id) == state.target_id and enemy.hp > 0 and not state.over
		# The shape of the body is read off what is drawn (the aimed meteor gets its outline, a meteor that was just hit flashes white).
		var flashing: bool = float(hit_glow.get(int(enemy.id), 0.0)) > 0.0
		# Bosses have no white body fill. Keep their small hit glow without
		# capturing and filtering every body polygon on every incoming hit.
		if flashing and kind in state.BossFlow.KINDS:
			var boss_flash: float = clampf(float(hit_glow.get(int(enemy.id), 0.0)) / FLASH_TIME, 0.0, 1.0)
			glows.append([enemy.pos, float(enemy.radius) * 1.2, Color(1, 1, 1, 0.12 * boss_flash)])
			flashing = false
		var chilled: bool = kind not in [13, 14] and enemy.hp > 0 and (state.Freeze.frozen(enemy) or state.Freeze.thawing(state, enemy) or float(enemy.get("chill_until", -1.0)) > float(state.elapsed) or state.Synergy.in_frost(state, enemy.pos) or bool(enemy.get("on_trail", false)) or float(enemy.get("burn_time", 0.0)) > 0.0) # ice and fire both follow the body
		# Performance (O1, 2026-10-22): a coat reads the body from a cache refreshed every COAT_REFRESH frames; only then is it captured.
		var coat_fresh: bool = chilled and _coat_stale(enemy)
		if chilled: _coated_now += 1
		# 2026-10-29 optimisation: the traced shape of an aimed or flashing meteor is kept for SHAPE_EVERY frames and moved with it in
		# between -- tracing (a direct redraw, capture, silhouette merge) every frame cost the final boss 3.4 ms a frame.
		var shape_due: bool = (targeted or flashing) and _shape_stale(enemy)
		if shape_due or coat_fresh:
			NeonGem.capture = true
			NeonGem.best_area = 0.0
			NeonGem.best_rim = PackedVector2Array()
			NeonGem.captured = []
			NeonGem.captured_barrels = []
			NeonCut.capturing = true
			NeonCut.captured = []
		var body_t := Time.get_ticks_usec() if perf_on else 0
		var points := PackedVector2Array()
		if kind == 17:
			for i in 6: points.append(enemy.pos+Vector2.from_angle(-(Special.prism_angle(float(enemy.get("prism_age",enemy.age)))+i*TAU/6.0))*enemy.radius)
		elif _arrow(enemy):
			var facing: float = enemy.velocity.angle()
			for point: Vector2 in [Vector2(1.05,0),Vector2(0.28,0.62),Vector2(-0.72,0.78),Vector2(-0.48,0),Vector2(-0.72,-0.78),Vector2(0.28,-0.62)]:
				points.append(enemy.pos+point.rotated(facing)*enemy.radius)
			enemy_color = Special.COLORS[21]
		elif kind in Special.OUTLINES:
			var angle: float = enemy.pos.angle_to_point(enemy.aim) if enemy.warning > 0 or float(enemy.get("laser",0)) > 0 else enemy.velocity.angle()
			for point: Vector2 in Special.OUTLINES[kind]:
				points.append(enemy.pos+point.rotated(angle)*enemy.radius)
			if kind in Special.DASH_KINDS and enemy.warning > 0:
				# The source game's danger lane (width r+16 each side), drawn in neon.
				var endpoint: Vector2 = enemy.pos+enemy.pos.direction_to(enemy.aim)*Special.dash_length(enemy)
				NeonSpecials.charge_lane(self, neon_lines, Vector2(enemy.pos) - Vector2(enemy.pos).direction_to(enemy.aim) * NeonSpecials.tail_reach(float(enemy.radius) * DRAW_SCALE, kind == 5), endpoint, (float(enemy.radius) + Special.DASH_MARGIN) * 2.0, NeonSpecials.colour_of(kind == 5), state.elapsed)
		elif shape_due or coat_fresh:
			# Cached/neon/mesh bodies do not use this fallback polygon during ordinary frames. Building eleven rotated points for every
			# enemy every frame was pure allocation and trigonometry; retain it only when a fresh hit outline or status coat may need it.
			for i in 11:
				var radius: float = enemy.radius * (0.76 + 0.24 * absf(sin(float(enemy.id * 7 + i * 13))))
				points.append(enemy.pos + Vector2.RIGHT.rotated(i * TAU / 11 + enemy.rotation) * radius)
		var hit_part: float = clampf(float(hit_glow.get(int(enemy.id), 0.0)) / IMPACT_TIME, 0, 1)
		# A hit meteor trembles for the length of the flash; its hitbox does not move.
		var shake := Vector2.ZERO
		if hit_part > 0: shake = Vector2(Visuals.noise(int(enemy.id), int(state.elapsed * 90.0)) - 0.5, Visuals.noise(int(enemy.id) + 7, int(state.elapsed * 90.0)) - 0.5) * 2.0 * hit_part
		var lite_drawn := _lite_drawn(enemy, kind)
		if lite_drawn:
			_lite_body(enemy, kind, Vector2(enemy.pos) + shake, hit_part)
		elif enemy.get("heal_crystal",false):
			BossPatternView.crystal(self, state, enemy, glows, hit_part)
		elif kind in NeonKinds.KINDS and not _arrow(enemy):
			# Nine more special kinds as neon crystals (sample sheet 2026-10-14).
			var looks_at: Vector2 = enemy.aim if (float(enemy.get("warning",0)) > 0 or float(enemy.get("laser",0)) > 0) and enemy.has("aim") else state.player
			# A hacked meteor faces what it fights, not the ship (2026-10-30 user).
			if int(enemy.get("hacked_left", 0)) > 0: looks_at = Vector2(enemy.get("hack_look", Vector2(enemy.pos) + Vector2(0, 60)))
			# Frozen: the cannons stay where they pointed when the ice came (user report 2026-10-22: they kept turning to the ship).
			if state.Freeze.frozen(enemy):
				if not _frozen_looks.has(int(enemy.id)): _frozen_looks[int(enemy.id)] = looks_at
				looks_at = _frozen_looks[int(enemy.id)]
			else: _frozen_looks.erase(int(enemy.id))
			var at: Vector2 = Vector2(enemy.pos) + shake
			var drawn: float = float(enemy.radius) * DRAW_SCALE
			var spin: float = float(enemy.get("rotation",0.0)) + float(int(enemy.id) % 16) * 0.39
			if kind in state.BossFlow.KINDS:
				# Boss body animation slot (BossFx.pose): each pattern moves the body its own way.
				var pose: Dictionary = state.BossFx.pose(enemy)
				at += pose.offset; drawn *= float(pose.scale); spin += float(pose.spin)
			var body_painter := func(canvas: CanvasItem, glow: Dictionary) -> void: NeonKinds.draw(canvas, glow, enemy, at, drawn, spin, state.elapsed, looks_at, hit_part)
			if kind in state.BossFlow.KINDS:
				# A boss is always shown from its cache, so no frame draws it in a different layer order (a direct frame among cached
				# ones flickered). When its shape is traced, it is drawn once more far off screen just to be traced; its glow is
				# thrown away. The traced points are the body's true ones (the transform only moves where the drawing lands).
				_cache_boss(enemy, body_painter, at, drawn, spin)
				if shape_due or coat_fresh:
					draw_set_transform(Vector2(-100000.0, 0.0))
					NeonKinds.draw(self, NeonGem.empty_glow(), enemy, at, drawn, spin, state.elapsed, looks_at, hit_part)
					draw_set_transform(Vector2.ZERO)
			elif not _cache_body(enemy, shape_due or coat_fresh, body_painter, spin):
				NeonKinds.draw(self, neon_lines, enemy, at, drawn, spin, state.elapsed, looks_at, hit_part)
			if kind in state.BossFlow.KINDS: _draw_boss_pose_light(enemy, at, drawn)
		elif kind in Special.DASH_KINDS and not _arrow(enemy):
			# 돌진 and 연쇄 돌진: neon crystals pointing where they fly (sample sheet 2026-10-14).
			var heading: float = enemy.pos.angle_to_point(enemy.aim) if enemy.warning > 0 or float(enemy.get("laser",0)) > 0 else enemy.velocity.angle()
			var dash_at := Vector2(enemy.pos) + shake
			var charging := float(enemy.warning) > 0
			var dashing := float(enemy.get("dash", 0.0)) > 0
			# Dashing and charging bodies change every frame (afterimages, trembling): those are drawn directly.
			var dash_colour := enemy_color if infected else Color(0, 0, 0, 0)
			if charging or dashing or not _cache_body(enemy, shape_due or coat_fresh, func(canvas: CanvasItem, glow: Dictionary) -> void: NeonSpecials.dash(canvas, glow, dash_at, float(enemy.radius) * DRAW_SCALE, heading, kind == 5, state.elapsed, int(enemy.id), hit_part, false, false, dash_colour), heading):
				NeonSpecials.dash(self, neon_lines, dash_at, float(enemy.radius) * DRAW_SCALE, heading, kind == 5, state.elapsed, int(enemy.id), hit_part, charging, dashing, dash_colour)
		elif _arrow(enemy) or kind == 17 or kind in Special.OUTLINES:
			# Shaped kinds keep the game's own outline, filled flat in their colour.
			for i in points.size(): points[i] += shake
			draw_colored_polygon(points, enemy_color.darkened(0.12).lerp(Color.WHITE, 0.3 * hit_part))
			var closed := PackedVector2Array(points)
			closed.append(points[0])
			draw_polyline(closed, enemy_color.darkened(0.65), 1.6, false)
		else:
			var turn := float(enemy.get("rotation",0.0)) + float(int(enemy.id) % 16) * 0.39
			if kind in COMET_KINDS:
				Visuals.comet_tail(self, enemy.pos, float(enemy.radius), enemy.velocity, glows)
				MeteorShapes.append(rock_mesh, Vector2(enemy.pos) + shake, float(enemy.radius) * DRAW_SCALE, MeteorShapes.size_class(float(enemy.radius)), int(enemy.id), turn, Color(1.0, 0.80, 0.90), hit_part, star_light)
			elif enemy.get("test_dummy", false):
				_draw_dummy(Vector2(enemy.pos) + shake, float(enemy.radius) * DRAW_SCALE, turn, hit_part)
			elif enemy.get("boss_summoned", false):
				if enemy.has("throw_warn") and not enemy.get("thrown", false):
					# About to be thrown (2026-10-23): a red line to where it will fly, pulsing faster as it comes.
					var throw_pulse: float = 0.5 + 0.5 * sin(state.elapsed * 30.0)
					var throw_end: Vector2 = Vector2(enemy.pos) + Vector2(enemy.pos).direction_to(enemy.get("throw_at", state.player)) * 1600.0
					draw_line(enemy.pos, throw_end, Color(1.0, 0.2, 0.2, 0.25 + 0.4 * throw_pulse), 10.0, false)
					draw_line(enemy.pos, throw_end, Color(1.0, 0.85, 0.8, 0.8), 2.0, false)
				_draw_summon_rock(enemy, Vector2(enemy.pos) + shake, float(enemy.radius) * DRAW_SCALE, turn, hit_part)
			elif ORDINARY_CLASS.has(kind):
				# Small, medium and large ordinary meteors: one neon crystal in three sizes and colours.
				var gem_at := Vector2(enemy.pos) + shake
				var body_colour := BUFFED if buffed else (INFECTED if infected else Color(0, 0, 0, 0))
				var body_palette: Array = BUFFED_PALETTE if buffed else (INFECTED_PALETTE if infected else [])
				if not _cache_body(enemy, shape_due or coat_fresh, func(canvas: CanvasItem, glow: Dictionary) -> void: NeonGem.draw(canvas, glow, gem_at, float(enemy.radius) * DRAW_SCALE, turn, ORDINARY_CLASS[kind], int(enemy.id), hit_part, body_colour, body_palette), turn):
					NeonGem.draw(self, neon_lines, gem_at, float(enemy.radius) * DRAW_SCALE, turn, ORDINARY_CLASS[kind], int(enemy.id), hit_part, body_colour, body_palette)
			else:
				# Round special kinds keep their own colour on the shape set of their size.
				MeteorShapes.append(rock_mesh, Vector2(enemy.pos) + shake, float(enemy.radius) * DRAW_SCALE, MeteorShapes.size_class(float(enemy.radius)), int(enemy.id), turn, enemy_color, hit_part, star_light)
		if perf_on: _perf_add("body", body_t)
		var after_t := Time.get_ticks_usec() if perf_on else 0
		if not shape_due and not coat_fresh and (targeted or flashing):
			var kept := _kept_shape(enemy)
			if flashing and kind not in state.BossFlow.KINDS:
				var flash_now: float = clampf(float(hit_glow.get(int(enemy.id), 0.0)) / FLASH_TIME, 0, 1)
				for poly: PackedVector2Array in kept.polys: draw_colored_polygon(poly, Color(1, 1, 1, (0.25 if enemy.get("test_dummy", false) else 0.80) * sqrt(flash_now)))
				glows.append([enemy.pos, float(enemy.radius) * 2.2, Color(1, 1, 1, 0.35 * flash_now)])
			if targeted and not enemy.get("test_dummy", false): _target_edges(enemy, kept.edges)
		if shape_due or coat_fresh:
			NeonGem.capture = false
			NeonCut.capturing = false
			# The shape is read off what was actually drawn: every crystal rim of the body (the orbiting parts left out), so the outline and
			# the flash lie exactly on the meteor's own rim. Kinds drawn as flat polygons give their polygon.
			var is_neon: bool = (kind in NeonKinds.KINDS or kind in Special.DASH_KINDS) and not _arrow(enemy) or kind in ORDINARY_CLASS
			var explicit: PackedVector2Array = _drawn_shape(enemy, kind)
			var polys: Array = []
			# (A neon-drawn kind follows what was drawn even when the old flat outline table also has an entry for it: that table does not match the crystals.)
			if lite_drawn: polys = [_lite_rim(enemy, Vector2(enemy.pos))] # quality 3: nothing was drawn to read; the coat fits the lite body
			elif not explicit.is_empty(): polys = [explicit]
			elif is_neon: polys = _drawn_polys(Vector2(enemy.pos), float(enemy.radius) * DRAW_SCALE * float(TARGET_REACH.get(kind, 1.25)))
			if kind == 13:
				# The crusher: its shards sit near the edge of the reach and its body swells, so the reach is wide; the drifting
				# pebbles are kept out by size instead (user report 2026-10-22: a shard lost its outline, a pebble got one).
				var least: float = float(enemy.radius) * DRAW_SCALE * 0.25
				polys = polys.filter(func(p: PackedVector2Array) -> bool:
					var box := Rect2(p[0], Vector2.ZERO)
					for q: Vector2 in p: box = box.expand(q)
					return maxf(box.size.x, box.size.y) >= least)
			if polys.is_empty() and points.size() >= 3: polys = [PackedVector2Array(points)]
			if coat_fresh: _store_coat(enemy, polys)
			var flash_part: float = clampf(float(hit_glow.get(int(enemy.id), 0.0)) / FLASH_TIME, 0, 1)
			if flashing:
				# Hit flash: the whole body goes white for a moment so every hit reads.
				# Not on bosses: they are hit all the time and would stay washed out pale (user request 2026-10-20).
				if kind not in state.BossFlow.KINDS:
					for poly: PackedVector2Array in polys:
						if not Geometry2D.triangulate_polygon(poly).is_empty(): draw_colored_polygon(poly, Color(1, 1, 1, (0.25 if enemy.get("test_dummy", false) else 0.80) * sqrt(flash_part))) # the dummy is hit nonstop: a light flash keeps its steel readable
				glows.append([enemy.pos, float(enemy.radius) * (2.2 if kind not in state.BossFlow.KINDS else 1.2), Color(1, 1, 1, (0.35 if kind not in state.BossFlow.KINDS else 0.12) * flash_part)])
			var edges := PackedVector2Array()
			if targeted and not enemy.get("test_dummy", false): edges = _draw_target_outline(enemy, polys)
			if shape_due: _keep_shape(enemy, polys, edges)
		if perf_on: _perf_add("outline_flash", after_t)
		if int(enemy.id) == int(state.focus_id) and enemy.hp > 0 and state.Synergy.focus_active(state): _draw_focus_mark(enemy)
		if kind in state.BossFlow.KINDS: _draw_boss_detail(enemy,enemy_color)
		# Every kind but the bosses (their bar names them) and hatchlings gets its name, the ordinary ones too.
		if kind not in state.BossFlow.KINDS and not _arrow(enemy) and not enemy.get("heal_crystal",false) and not enemy.get("boss_summoned",false) and not enemy.get("test_dummy",false) and not preview:
			var name_t := Time.get_ticks_usec() if perf_on else 0
			_draw_name(enemy, kind)
			if perf_on: _perf_add("names", name_t)
		# Each boss pattern's own telegraph (BossPatternView).
		if kind in state.BossFlow.KINDS: BossPatternView.telegraph(self, state, enemy, glows)
		if kind == 12 and float(enemy.get("warning",0)) > 0:
			# A readable danger zone: a red fill that deepens with the charge, a thick pulsing edge, hazard
			# ticks round it, a ring that closes in from the edge and a count.
			var charge: float = clampf(1.0-float(enemy.warning),0,1)
			var pulse := 0.5 + 0.5 * sin(state.elapsed * (8.0 + 16.0 * charge))
			draw_circle(enemy.pos,Special.EXPLOSION_RADIUS,Color(1,0.12,0.18,0.10+0.20*charge))
			draw_arc(enemy.pos,Special.EXPLOSION_RADIUS,0,TAU,72,Color(1,0.30,0.38,0.55+0.40*pulse),5,false)
			draw_arc(enemy.pos,Special.EXPLOSION_RADIUS-9,0,TAU,72,Color(1,0.85,0.7,0.35+0.3*charge),2,false)
			for tick_index in 24:
				var tick_angle: float = float(tick_index)*TAU/24.0+state.elapsed*0.6
				var tick_dir := Vector2.from_angle(tick_angle)
				draw_line(enemy.pos+tick_dir*(Special.EXPLOSION_RADIUS-14),enemy.pos+tick_dir*(Special.EXPLOSION_RADIUS+(8 if tick_index%2==0 else 2)),Color(1,0.5,0.4,0.9),3,false)
			draw_arc(enemy.pos,lerpf(Special.EXPLOSION_RADIUS,float(enemy.radius)+8.0,charge),0,TAU,64,Color(1,1,1,0.9),3,false)
			draw_arc(enemy.pos,enemy.radius+8,0,TAU*charge,32,Color.WHITE,4,false)
			glows.append([enemy.pos,Special.EXPLOSION_RADIUS*0.9,Color(1,0.2,0.25,0.12+0.22*charge)])
			draw_string_outline(UI_FONT,enemy.pos+Vector2(-60,enemy.radius+36),"폭발!",HORIZONTAL_ALIGNMENT_CENTER,120,20,5,Color(0,0,0,0.8))
			draw_string(UI_FONT,enemy.pos+Vector2(-60,enemy.radius+36),"폭발!",HORIZONTAL_ALIGNMENT_CENTER,120,20,Color(1,0.85,0.8))
		if kind == 18 and kind not in NeonKinds.KINDS:
			var pulse: float = 0.5+0.5*sin(state.elapsed*7)
			draw_circle(enemy.pos,enemy.radius*(0.30+0.08*pulse),Color("fff2a6"))
			draw_arc(enemy.pos,enemy.radius*(0.58+0.10*pulse),0,TAU,28,Color("ffbd47"),2,false)
			if float(enemy.get("warning",0)) > 0:
				var pulse_progress: float = clampf(1.0-float(enemy.warning)/0.9,0,1)
				draw_circle(enemy.pos,Special.PULSE_RADIUS,Color(1,0.40,0.20,0.035+0.04*pulse_progress))
				draw_arc(enemy.pos,Special.PULSE_RADIUS,0,TAU,72,Color("ffbd47"),3,false)
				draw_arc(enemy.pos,enemy.radius+(Special.PULSE_RADIUS-enemy.radius)*pulse_progress,0,TAU,60,Color("fff2a6"),3,false)
		if kind == 25 and float(enemy.get("warning",0)) > 0:
			# The reach of the wave drawn as a clear zone, with the front already racing out inside it.
			var wave_progress: float = clampf(1.0-float(enemy.warning),0,1)
			var wave_colour: Color = NeonKinds.colour_of(25)
			var wave_pulse := 0.5 + 0.5 * sin(state.elapsed * 14.0)
			draw_circle(enemy.pos,Special.WAVE_RADIUS,Color(wave_colour,0.07+0.10*wave_progress))
			draw_arc(enemy.pos,Special.WAVE_RADIUS,0,TAU,96,Color(wave_colour,0.60+0.35*wave_pulse),5,false)
			draw_arc(enemy.pos,Special.WAVE_RADIUS-8,0,TAU,96,Color(wave_colour.lerp(Color.WHITE,0.5),0.35),2,false)
			var front_radius: float = enemy.radius+(Special.WAVE_RADIUS-enemy.radius)*wave_progress
			draw_arc(enemy.pos,front_radius,0,TAU,72,Color(wave_colour,0.35),20,false)
			draw_arc(enemy.pos,front_radius,0,TAU,72,wave_colour.lerp(Color.WHITE,0.7),4,false)
			glows.append([enemy.pos,Special.WAVE_RADIUS*0.8,Color(wave_colour,0.10+0.14*wave_progress)])
		if kind == 22 and float(enemy.get("warning",0)) > 0:
			# 저격 경고: a wide red lane to the target with chevrons running down it, a closing ring and a "!" over the sniper, and
			# a marker where the shot will land that fills as the shot nears.
			var aim_dir: Vector2 = enemy.pos.direction_to(enemy.aim)
			var beam_end: Vector2 = enemy.pos+aim_dir*1600.0
			var progress: float = clampf(1.0-float(enemy.warning)/0.9,0.0,1.0)
			var lane := Color(1.0, 0.22, 0.35)
			draw_line(enemy.pos,beam_end,Color(lane,0.10+0.14*progress),18.0,false)
			draw_line(enemy.pos,beam_end,Color(lane,0.45+0.4*progress),2.5,false)
			var side_dir := aim_dir.orthogonal()
			for chevron in 18:
				var distance: float = fposmod(float(chevron) * 80.0 + state.elapsed * (200.0 + 500.0 * progress), 1500.0)
				var tip: Vector2 = enemy.pos + aim_dir * (enemy.radius + distance)
				draw_polyline(PackedVector2Array([tip - aim_dir * 12.0 + side_dir * 8.0, tip, tip - aim_dir * 12.0 - side_dir * 8.0]), Color(1.0, 0.85, 0.9, 0.55 + 0.4 * progress), 2.5, false)
			draw_arc(enemy.pos, enemy.radius + 20.0 - 12.0 * progress, 0.0, TAU, 32, Color(lane, 0.9), 3.0, false)
			draw_arc(enemy.pos, enemy.radius + 10.0, -PI * 0.5, -PI * 0.5 + TAU * progress, 32, Color.WHITE, 4.0, false)
			var mark := Vector2(enemy.pos) + Vector2(0, -enemy.radius - 26.0)
			draw_colored_polygon(PackedVector2Array([mark + Vector2(0, -16), mark + Vector2(15, 11), mark + Vector2(-15, 11)]), Color(lane, 0.95))
			draw_string(UI_FONT, mark + Vector2(-8, 8), "!", HORIZONTAL_ALIGNMENT_CENTER, 16, 20, Color.WHITE)
			var target_ring: float = 26.0 - 14.0 * progress
			draw_arc(enemy.aim, target_ring, 0.0, TAU, 28, Color(lane, 0.95), 3.0, false)
			draw_line(enemy.aim + Vector2(-target_ring - 8.0, 0), enemy.aim + Vector2(target_ring + 8.0, 0), Color(lane, 0.8), 2.0)
			draw_line(enemy.aim + Vector2(0, -target_ring - 8.0), enemy.aim + Vector2(0, target_ring + 8.0), Color(lane, 0.8), 2.0)
			glows.append([enemy.pos, 60.0 + 30.0 * progress, Color(lane, 0.25)])
		if kind == 10:
			var buff_progress: float = clampf(1.0-float(enemy.get("buff_timer",Special.buff_period(enemy)))/Special.buff_period(enemy),0,1)
			# The infected one reaches every meteor on screen (2026-10-29 user): its field covers the whole screen, steady, no growing ring.
			var field_r: float = 1500.0 if bool(enemy.get("infected", false)) else Special.BUFF_RADIUS
			if bool(enemy.get("infected", false)): buff_progress = 0.6
			draw_arc(enemy.pos,field_r,0,TAU,72,Color(enemy_color,0.26),1,false)
			# 2026-10-28 (user drawing): a ring grows from the crystal out to the field's edge over the charge, and the cast (buff_cast)
			# bursts when it gets there -- instead of a small ring turning round the crystal.
			if not bool(enemy.get("infected", false)): # the infected one is a steady field only
				var grow: float = float(enemy.radius) + (field_r - float(enemy.radius)) * buff_progress * buff_progress
				draw_circle(enemy.pos, grow, Color(enemy_color, 0.05 + 0.07 * buff_progress))
				draw_arc(enemy.pos, grow, 0.0, TAU, 72, Color(enemy_color.lightened(0.3), 0.45 + 0.5 * buff_progress), 2.0 + 3.0 * buff_progress, true)
				draw_arc(enemy.pos, grow * 0.86, 0.0, TAU, 64, Color(enemy_color, 0.25 * buff_progress), 1.5, true)
			# The field: a faint tint and motes drifting up through it.
			draw_circle(enemy.pos, field_r, Color(enemy_color, 0.03 + 0.05 * buff_progress))
			for mote_index in 10:
				var mote_cycle: float = fposmod(state.elapsed * 0.4 + float(mote_index) * 0.1, 1.0)
				var mote_angle: float = float(mote_index) * 2.4 + state.elapsed * 0.2
				var mote_at: Vector2 = Vector2(enemy.pos) + Vector2.from_angle(mote_angle) * field_r * (0.3 + 0.7 * fposmod(float(mote_index) * 0.37, 1.0)) + Vector2(0.0, -mote_cycle * 40.0)
				draw_circle(mote_at, 2.4 * sin(mote_cycle * PI) + 0.6, Color(enemy_color.lightened(0.4), 0.7 * sin(mote_cycle * PI)))
		if kind == 26:
			var rush_direction: Vector2 = enemy.velocity.normalized() if enemy.velocity.length_squared() > 0 else enemy.pos.direction_to(enemy.get("aim",state.player))
			if float(enemy.get("warning",0)) > 0:
				# The same danger lane as the dash meteors: as wide as the meteor, starting at its tail.
				var rush_tail: Vector2 = Vector2(enemy.pos) - rush_direction * float(enemy.radius) * DRAW_SCALE * 0.9
				NeonSpecials.charge_lane(self, neon_lines, rush_tail, Vector2(enemy.pos) + rush_direction * 1800.0, float(enemy.radius) * 2.0, NeonKinds.colour_of(26), state.elapsed)
			if float(enemy.get("dash",0)) > 0:
				for offset in [-0.6,0.0,0.6]:
					var origin: Vector2 = Vector2(enemy.pos)+rush_direction.orthogonal()*float(enemy.radius)*float(offset)
					draw_line(origin-rush_direction*380,origin,Color(1,0.37,0.22,0.62),12,false)
		if kind == 19 and float(enemy.get("warning",0)) > 0 and kind not in NeonKinds.KINDS:
			var warp_progress: float = clampf(1.0-float(enemy.warning)/1.0,0,1)
			draw_line(enemy.pos,enemy.aim,Color(enemy_color,0.35),2,false)
			draw_arc(enemy.aim,34,0,TAU,40,Color(enemy_color,0.8),2,false)
			draw_arc(enemy.aim,26,0,TAU*warp_progress,36,Color("65e7ff"),3,false)
		if _arrow(enemy):
			var facing: float = enemy.velocity.angle()
			var core := PackedVector2Array()
			for point: Vector2 in [Vector2(0.42,0),Vector2(0,0.36),Vector2(-0.38,0),Vector2(0,-0.36)]:
				core.append(enemy.pos+point.rotated(facing)*enemy.radius)
			draw_colored_polygon(core,Color("cdffaa"))
			draw_polyline(PackedVector2Array(Array(core)+[core[0]]),Color("f5ffe1"),1.5,false)
		elif kind == 21:
			if int(enemy.hatch_count) < Special.hatch_total(enemy):
				if enemy.attack < 1:
					draw_arc(enemy.pos,enemy.radius+15+4*sin(state.elapsed*14),0,TAU,32,enemy_color,2,false)
					draw_string(UI_FONT,enemy.pos+Vector2(-34,enemy.radius+29),"소환 준비",HORIZONTAL_ALIGNMENT_CENTER,68,12,enemy_color)
		if float(enemy.get("burn_time",0)) > 0:
			draw_arc(enemy.pos,enemy.radius+3,0,TAU,24,Color("ff752c"),2,false)
		if float(enemy.get("stun_time",0)) > 0:
			draw_arc(enemy.pos,enemy.radius+7,state.elapsed*8,state.elapsed*8+4.4,18,Color("ffe45c"),3,false)
			draw_arc(enemy.pos,enemy.radius+12,-state.elapsed*6,-state.elapsed*6+3.2,18,Color("fff6b0"),2,false)
		if buffed:
			# Empowered: a violet wash over the whole body, sparks rising off it and a glow behind (no ring).
			var reach: float = float(enemy.radius) * DRAW_SCALE
			draw_circle(enemy.pos, reach * 0.98, Color(BUFFED, (0.30 if kind in NeonKinds.KINDS else 0.16) + 0.06 * sin(state.elapsed * 5.0 + float(enemy.id))))
			for k in 6:
				var cycle: float = fposmod(state.elapsed * 0.9 + float(k) * 0.167 + float(enemy.id) * 0.07, 1.0)
				var spark_at: Vector2 = Vector2(enemy.pos) + Vector2(sin(float(k) * 2.4 + float(enemy.id)) * reach * 0.8, reach * 0.3 - cycle * reach * 1.5)
				draw_circle(spark_at, 2.6 * (1.0 - cycle) + 0.8, Color(0.72 + 0.22 * cycle, 0.42 + 0.28 * cycle, 1.0, 0.85 * (1.0 - cycle)))
			glows.append([enemy.pos, reach * 2.0, Color(BUFFED, 0.30)])
		var ally_shields: Array = enemy.get("ally_shields",[])
		for shield_index in ally_shields.size():
			var shield_pos: Vector2 = Vector2(enemy.pos)+Vector2.from_angle(state.elapsed*2.1+shield_index*TAU/maxi(1,ally_shields.size()))*(float(enemy.radius)+20)
			draw_circle(shield_pos,10,Color("38495f"))
			draw_arc(shield_pos,10,0,TAU,20,Color("9bdbff"),2,false)
		var status_t := Time.get_ticks_usec() if perf_on else 0
		if not bench_skip.has("status"): _draw_status(enemy)
		if not bench_skip.has("bars"): _bar_queue.append([enemy, kind]) # after the ice (_draw_marks)
		if perf_on:
			_perf_add("status", status_t)
			_perf_add("kind_%d" % kind, perf_t)
	_flush_lite_bodies()
	_flush_ice()
	var bar_t := Time.get_ticks_usec() if perf_on else 0
	_draw_marks()
	if not preview: RiftView.marks(self, state, UI_FONT, real_elapsed) # elites and the bounty (P6-04)
	if perf_on: _perf_add("bars", bar_t)
	if perf_on: _perf_add("sec_prisms_enemy_loop", sec_t); sec_t = Time.get_ticks_usec()
	_draw_start_upgrade_marks()
	for bullet: Dictionary in state.bullets:
		if bullet.get("drone", false):
			CompanionArt.drone_shot(self, bullet.pos, bullet.velocity, glows)
			continue
		if bullet.get("split", false):
			# 굴절 분열's pieces (2026-10-24): not the lance at all -- a small spark of light, a white-hot core in a thin violet rim,
			# a four-point glint that turns, and a short white streak behind it.
			var spark_t: float = real_elapsed + float(bullet.get("age", 0.0))
			var r: float = float(bullet.get("radius", 4))
			var back: Vector2 = -Vector2(bullet.velocity).normalized()
			var streak := PackedVector2Array([bullet.pos, Vector2(bullet.pos) + back * r * 7.0])
			draw_polyline_colors(streak, PackedColorArray([Color(1, 1, 1, 0.9), Color(0.85, 0.7, 1.0, 0.0)]), r * 1.1, true)
			draw_circle(bullet.pos, r * 1.9, Color(0.62, 0.35, 1.0, 0.45))
			draw_arc(bullet.pos, r * 1.9, 0.0, TAU, 20, Color(0.78, 0.55, 1.0, 0.95), 1.4, true)
			draw_circle(bullet.pos, r * 1.15, Color(0.72, 0.45, 1.0, 0.95))
			draw_circle(bullet.pos, r * 0.75, Color(1, 1, 1, 1))
			for k in 4:
				var arm := Vector2.from_angle(spark_t * 6.0 + float(k) * PI * 0.5) * r * 3.4
				draw_line(Vector2(bullet.pos) - arm * 0.2, Vector2(bullet.pos) + arm, Color(1, 1, 1, 0.9), 1.4, true)
			glows.append([bullet.pos, r * 4.0, Color(0.95, 0.85, 1.0, 0.8 * (0.8 + 0.2 * sin(spark_t * 20.0)))])
			continue
		if bool(bullet.get("disrupt", false)):
			# Orion's third shot: a cyan-white pulse core inside a rotating
			# triangular containment mark, visually distinct from an ordinary round.
			var pulse_t := real_elapsed + float(bullet.get("age", 0.0))
			var rr := maxf(6.0, float(bullet.get("radius", 4.0)) * 1.5)
			var facing := Vector2(bullet.velocity).angle()
			var tri := PackedVector2Array()
			for k in 3: tri.append(Vector2(bullet.pos) + Vector2.from_angle(facing + pulse_t * 3.0 + float(k) * TAU / 3.0) * rr * 2.2)
			tri.append(tri[0])
			draw_circle(bullet.pos, rr * 1.7, Color(0.18, 0.90, 1.0, 0.28))
			draw_polyline(tri, Color(0.45, 0.95, 1.0, 0.95), 2.0, true)
			draw_circle(bullet.pos, rr, Color(0.25, 0.85, 1.0, 0.95))
			draw_circle(bullet.pos, rr * 0.45, Color.WHITE)
			glows.append([bullet.pos, rr * 4.5, Color(0.25, 0.9, 1.0, 0.72)])
			continue
		if String(bullet.get("style", "")) in ["ice_return", "mirror_return", "oracle_return"]:
			_draw_ice_return(bullet)
			continue
		ShipShots.draw(self, String(bullet.get("style", "")), bullet.pos, bullet.velocity, float(bullet.get("radius", 4)), real_elapsed + float(bullet.get("age", 0.0)), glows, bullet)
		glows.append([bullet.pos, 15.0, Color(0.25, 0.7, 1.0, 0.55)])
	# Falling stars (2026-10-24): a white-hot head with a long burning tail, sparks shed behind it, growing as it nears the ground,
	# and a shadow mark where it will land.
	for star: Dictionary in state.falling_stars:
		var u: float = clampf(float(star.age) / float(star.time), 0.0, 1.0)
		if float(star.age) < 0.0: continue
		var fall: float = pow(u, 1.5)
		var head: Vector2 = Vector2(star.from).lerp(star.to, fall)
		var dir: Vector2 = Vector2(star.from).direction_to(star.to)
		# The marked circle where it lands, as large as its blast, closing in as it nears.
		var mark: float = state.Effects.STAR_RADIUS
		draw_circle(star.to, mark, Color(1.0, 0.35, 0.1, 0.10 + 0.12 * u))
		draw_arc(star.to, mark, 0.0, TAU, 48, Color(1.0, 0.6, 0.3, 0.75), 2.0, true)
		draw_arc(star.to, mark * (1.0 - 0.85 * u), 0.0, TAU, 40, Color(1.0, 0.8, 0.45, 0.8), 2.5, true)
		var tail := PackedVector2Array([head, head - dir * (90.0 + 140.0 * u)])
		draw_polyline_colors(tail, PackedColorArray([Color(1.0, 0.85, 0.5, 0.95), Color(1.0, 0.3, 0.05, 0.0)]), 14.0 * (0.6 + 0.6 * u), true)
		draw_polyline_colors(tail, PackedColorArray([Color(1, 1, 1, 1), Color(1.0, 0.7, 0.3, 0.0)]), 4.0 * (0.6 + 0.6 * u), true)
		for k in 5:
			var back: float = fposmod(real_elapsed * 3.0 + float(k) * 0.2, 1.0)
			var spark: Vector2 = head - dir * (40.0 + 160.0 * back) + dir.orthogonal() * sin(float(k) * 2.3 + real_elapsed * 9.0) * 12.0 * back
			draw_circle(spark, 2.2 * (1.0 - back), Color(1.0, 0.75, 0.35, 0.9 * (1.0 - back)))
		draw_circle(head, 7.0 + 6.0 * u, Color(1.0, 0.9, 0.6))
		draw_circle(head, 4.0 + 3.0 * u, Color(1, 1, 1))
		glows.append([head, 40.0 + 30.0 * u, Color(1.0, 0.55, 0.15, 0.6)])
	# 녹뢰 광선's echo: a thin green line that flickers and fades over its second.
	for echo: Dictionary in state.beam_echoes:
		var left: float = clampf(float(echo.life), 0.0, 1.0)
		var flicker: float = 0.75 + 0.25 * sin(real_elapsed * 40.0 + float(echo.from.x))
		draw_line(echo.from, echo.to, Color(0.3, 1.0, 0.45, 0.16 * left * flicker), 10.0, false)
		draw_line(echo.from, echo.to, Color(0.7, 1.0, 0.75, 0.55 * left * flicker), 2.0, false)
	for beam: Dictionary in state.beams:
		if bool(beam.get("rift", false)): continue # 차원 창: the piercer module draws its spears and rifts in one batch
		if bool(beam.get("ice", false)):
			_draw_ice_beam(beam)
			continue
		if float(beam.life) <= 0.0:
			# The afterglow (Synergy.LASER_LINGER): a faint trace where the beam still hurts.
			var glow_left: float = clampf(float(beam.get("linger", 0.0)) / 0.5, 0.0, 1.0)
			draw_line(beam.from, beam.to, Color(beam.get("colour", Color(0.3, 0.85, 1.0)), 0.18 * glow_left), 5.0, false)
			continue
		var fade: float = clampf(float(beam.life) / float(beam.max), 0.0, 1.0)
		var beam_tone: Color = beam.get("colour", Color(0.3, 0.85, 1.0)) # 녹뢰 광선 is green, with a jagged edge so it differs by shape too
		draw_line(beam.from, beam.to, Color(beam_tone, 0.22 * fade), 16.0 * fade + 4.0, false)
		draw_line(beam.from, beam.to, Color(beam_tone.lerp(Color.WHITE, 0.4), 0.7 * fade), 6.0 * fade + 2.0, false)
		if beam.has("colour") and not bool(beam.get("plain", false)):
			var along_beam: Vector2 = Vector2(beam.from).direction_to(beam.to)
			var zig := PackedVector2Array()
			for k in 40: zig.append(Vector2(beam.from) + along_beam * float(k) * 55.0 + along_beam.orthogonal() * (7.0 if k % 2 == 0 else -7.0) * fade)
			draw_polyline(zig, Color(0.7, 1.0, 0.75, 0.8 * fade), 1.6, false)
		draw_line(beam.from, beam.to, Color(1, 1, 1, 0.95 * fade), 2.5, false)
	for seeker: Dictionary in state.seekers:
		var heading: Vector2 = seeker.velocity.normalized() if seeker.velocity.length_squared() > 1.0 else Vector2.RIGHT
		var tail: Vector2 = seeker.pos - heading * 20.0
		draw_line(tail, seeker.pos, Color(0.72, 0.52, 1.0, 0.55), 6.0, false)
		draw_line(tail.lerp(seeker.pos, 0.4), seeker.pos, Color(0.95, 0.85, 1.0, 0.9), 2.5, false)
		var side := heading.orthogonal()
		draw_colored_polygon(PackedVector2Array([seeker.pos + heading * 9.0, seeker.pos + side * 5.0, seeker.pos - heading * 6.0, seeker.pos - side * 5.0]), Color(0.78, 0.6, 1.0))
		glows.append([seeker.pos, 16.0, Color(0.6, 0.4, 1.0, 0.5)])
	for hit: Dictionary in impacts: Visuals.impact(self, hit.pos, hit.away, clampf(float(hit.life) / IMPACT_TIME, 0, 1), int(hit.seed), glows)
	if perf_on: _perf_add("sec_my_shots_impacts", sec_t); sec_t = Time.get_ticks_usec()
	_draw_hack(glows)
	for bullet: Dictionary in state.hostile:
		if bool(bullet.get("parryable", false)):
			var pp: Vector2 = bullet.pos
			var pr: float = float(bullet.get("radius", 16.0))
			var pulse_p: float = 0.88 + 0.12 * sin(real_elapsed * 12.0)
			draw_circle(pp, pr * 1.45 * pulse_p, Color(1.0, 0.28, 0.78, 0.28))
			draw_circle(pp, pr, Color(1.0, 0.42, 0.86, 0.95))
			draw_circle(pp, pr * 0.52, Color(1.0, 0.94, 0.98, 1.0))
			draw_arc(pp, pr * 1.25, 0.0, TAU, 24, Color(1.0, 0.75, 0.95, 0.95), 2.4, true)
			glows.append([pp, pr * 2.8, Color(1.0, 0.30, 0.82, 0.7)])
			continue
		if bool(bullet.get("void_rift", false)):
			# 2026-10-29: the infected 시공 도약's shot -- a torn violet rift: a black eye inside a turning four-pointed violet star,
			# a ring of space-time dashes and a ribbon trailing behind; a hit opens a mini 시공 도약.
			var rp: Vector2 = bullet.pos
			var rv: Vector2 = Vector2(bullet.velocity).normalized() if Vector2(bullet.velocity).length_squared() > 1.0 else Vector2.RIGHT
			var spin_r: float = real_elapsed * 5.0 + float(bullet.get("age", 0.0)) * 3.0
			var ribbon := PackedVector2Array([rp, rp - rv * 18.0 + rv.orthogonal() * sin(real_elapsed * 14.0) * 5.0, rp - rv * 34.0])
			draw_polyline_colors(ribbon, PackedColorArray([Color(0.75, 0.35, 1.0, 0.9), Color(0.45, 0.12, 0.85, 0.5), Color(0.2, 0.04, 0.4, 0.0)]), 5.0, false)
			var star := PackedVector2Array()
			for k in 8:
				star.append(rp + Vector2.from_angle(spin_r + float(k) * TAU / 8.0) * (13.0 if k % 2 == 0 else 5.0))
			draw_colored_polygon(star, Color(0.47, 0.14, 0.91))
			star.append(star[0])
			draw_polyline(star, Color(0.85, 0.7, 1.0), 1.5, false) # plain lines, 3 dashes (2026-10-30 perf: was antialiased, 6)
			for k in 3:
				var a0: float = -spin_r * 0.7 + float(k) * TAU / 3.0
				draw_arc(rp, 17.0, a0, a0 + 0.8, 4, Color(0.75, 0.45, 1.0, 0.8), 1.5, false)
			draw_circle(rp, 4.0, Color(0.02, 0.0, 0.05))
			glows.append([rp, 30.0, Color(0.55, 0.2, 1.0, 0.6)])
			continue
		var boss_source := int(bullet.get("source", 0))
		if boss_source == 22:
			# 저격 탄: a long tapered streak of light behind the bolt, a bright core inside it, fading afterimages and a hot glow.
			var travel: Vector2 = bullet.velocity.normalized() if bullet.velocity.length_squared() > 1.0 else Vector2.RIGHT
			var side: Vector2 = travel.orthogonal()
			var tip: Vector2 = bullet.pos
			var tail: Vector2 = tip - travel * 300.0
			draw_polygon(PackedVector2Array([tip + side * 7.0, tip - side * 7.0, tail]), PackedColorArray([Color(1.0, 0.45, 0.70, 0.75), Color(1.0, 0.45, 0.70, 0.75), Color(1.0, 0.30, 0.60, 0.0)]))
			draw_polygon(PackedVector2Array([tip + side * 2.5, tip - side * 2.5, tip - travel * 190.0]), PackedColorArray([Color(1.0, 0.95, 0.97, 0.95), Color(1.0, 0.95, 0.97, 0.95), Color(1.0, 0.8, 0.9, 0.0)]))
			for ghost in 7:
				var back: float = 22.0 * float(ghost + 1)
				draw_circle(tip - travel * back, 6.0 * (1.0 - float(ghost) / 8.0) + 1.0, Color(1.0, 0.45, 0.75, 0.5 * (1.0 - float(ghost) / 7.0)))
			glows.append([tip, 30.0, Color(1.0, 0.4, 0.7, 0.65)])
			glows.append([tip - travel * 40.0, 22.0, Color(1.0, 0.4, 0.7, 0.35)])
		# One look for every hostile shot (user request 2026-10-15), see NeonBullet.
		NeonBullet.draw(self,neon_lines,BULLET_STYLE,bullet.pos,bullet.velocity,maxf(float(bullet.get("radius",5)),5.0)*BULLET_SCALE,state.elapsed+float(bullet.get("age",0.0)),bullet.get("colour",NeonBullet.PINK))
	if perf_on: _perf_add("sec_hostile_shots", sec_t); sec_t = Time.get_ticks_usec()
	# The order lasers fire in (2026-10-24): the next one bright and numbered 1, the rest dimmer with their numbers.
	var waiting: Array = []
	for hazard: Dictionary in state.boss_hazards:
		if not hazard.get("clock", false) and float(hazard.age) < float(hazard.delay): waiting.append(hazard)
	waiting.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.delay) - float(a.age) < float(b.delay) - float(b.age))
	var order := {}
	for k in waiting.size(): order[waiting[k]] = k
	for hazard: Dictionary in state.boss_hazards:
		var active: bool = float(hazard.age) >= float(hazard.delay)
		var color: Color = hazard.get("colour", state.BossFlow.COLORS[int(hazard.source)])
		if hazard.get("clock", false) and not active:
			_draw_clock_laser_warning(hazard, color)
			continue
		if hazard.get("clock", false):
			# The clock laser: two stretches of beam with the gap between them.
			var along: Vector2 = Vector2(hazard.from).direction_to(hazard.to)
			# The beam stops where it meets a cover (#13's shelter, 2026-10-21).
			var blocked := 2600.0
			for cover: Dictionary in state.boss_cover:
				var offset: Vector2 = Vector2(cover.pos) - Vector2(hazard.from)
				var ahead: float = offset.dot(along)
				var aside: float = absf(offset.dot(along.orthogonal()))
				if ahead > 0.0 and aside < float(cover.radius): blocked = minf(blocked, ahead - sqrt(maxf(0.0, float(cover.radius) * float(cover.radius) - aside * aside)))
			for piece: Array in [[0.0, minf(float(hazard.gap_from), blocked)], [float(hazard.gap_to), minf(2600.0, blocked)]]:
				if float(piece[1]) <= float(piece[0]): continue
				var a: Vector2 = Vector2(hazard.from) + along * float(piece[0])
				var b: Vector2 = Vector2(hazard.from) + along * float(piece[1])
				draw_line(a, b, Color(color, 0.25), float(hazard.width) * 2.4, false)
				draw_line(a, b, Color(color, 0.95), float(hazard.width), false)
				draw_line(a, b, Color(1, 1, 1, 0.9), float(hazard.width) * 0.3, false)
			continue
		if active and float(hazard.get("pause", 0.0)) > 0.0:
			# Switched off while the boss charges: only a faint dashed line shows where it will come back.
			draw_dashed_line(hazard.from, hazard.to, Color(color, 0.25), 2.0, 14.0, false)
			continue
		var beam_flicker: float = 0.85 + 0.15 * sin(state.elapsed * 55.0 + float(hazard.width))
		if active:
			var width: float = float(hazard.width) * beam_flicker
			draw_line(hazard.from,hazard.to,Color(color,0.16),width*2.6,false)
			draw_line(hazard.from,hazard.to,Color(color,0.34),width*1.65,false)
			draw_line(hazard.from,hazard.to,Color(color,0.95),width,false)
			draw_line(hazard.from,hazard.to,Color(1,1,1,0.95),0.28*width,false)
			var beam_length: float = Vector2(hazard.from).distance_to(hazard.to)
			for spot in 8:
				var along: float = fposmod(state.elapsed * 0.9 + float(spot) / 8.0, 1.0)
				glows.append([Vector2(hazard.from).lerp(hazard.to, along), width * 1.4, Color(color, 0.30)])
			glows.append([hazard.from, width * 2.4, Color(1, 0.85, 0.7, 0.45)])
			for spark in 6:
				var spark_at: Vector2 = Vector2(hazard.from).lerp(hazard.to, fposmod(state.elapsed * 1.7 + float(spark) * 0.17, 1.0))
				var spark_dir := Vector2.from_angle(state.elapsed * 6.0 + float(spark) * 1.9)
				draw_line(spark_at, spark_at + spark_dir * 12.0, Color(1, 0.9, 0.7, 0.8), 2.0, false)
		else:
			var ready: float = clampf(float(hazard.age) / maxf(0.01, float(hazard.delay)), 0.0, 1.0)
			var rank: int = int(order.get(hazard, 0))
			if waiting.size() > 1:
				var next_up := rank == 0
				var badge_at: Vector2 = Vector2(hazard.from).lerp(hazard.to, 0.08) + Vector2(hazard.from).direction_to(hazard.to) * 40.0
				draw_circle(badge_at, 13.0, Color(0.05, 0.02, 0.06, 0.9))
				draw_arc(badge_at, 13.0, 0.0, TAU, 24, Color(1, 1, 1, 0.95) if next_up else Color(color, 0.6), 2.5 if next_up else 1.5, true)
				draw_string(UI_FONT, badge_at + Vector2(-13, 6), str(rank + 1), HORIZONTAL_ALIGNMENT_CENTER, 26, 17, Color(1, 1, 1) if next_up else Color(1, 1, 1, 0.55))
				if not next_up: ready *= 0.45 # the later ones stay faint
			# Preview the actual hit corridor, not a hairline.  The final-boss lasers use
			# this same width for collision, so the player sees the whole unsafe strip.
			var warn_dir: Vector2 = Vector2(hazard.from).direction_to(hazard.to)
			var warn_side: Vector2 = warn_dir.orthogonal() * float(hazard.width) * 0.5
			var corridor := PackedVector2Array([Vector2(hazard.from) + warn_side, Vector2(hazard.to) + warn_side, Vector2(hazard.to) - warn_side, Vector2(hazard.from) - warn_side])
			draw_colored_polygon(corridor, Color(color, 0.07 + 0.13 * ready))
			draw_line(Vector2(hazard.from) + warn_side, Vector2(hazard.to) + warn_side, Color(color.lerp(Color.WHITE, 0.35), 0.45 + 0.35 * ready), 2.0 + 2.0 * ready, false)
			draw_line(Vector2(hazard.from) - warn_side, Vector2(hazard.to) - warn_side, Color(color.lerp(Color.WHITE, 0.35), 0.45 + 0.35 * ready), 2.0 + 2.0 * ready, false)
			# Chevrons march down the warning line and speed up as it nears firing.
			var chevron_dir: Vector2 = Vector2(hazard.from).direction_to(hazard.to)
			var chevron_side: Vector2 = chevron_dir.orthogonal()
			for chevron in 14:
				var distance: float = fposmod(float(chevron) * 70.0 + state.elapsed * (140.0 + 360.0 * ready), 980.0)
				var tip: Vector2 = Vector2(hazard.from) + chevron_dir * distance
				draw_polyline(PackedVector2Array([tip - chevron_dir * 10.0 + chevron_side * 8.0, tip, tip - chevron_dir * 10.0 - chevron_side * 8.0]), Color(1, 0.86, 0.72, 0.5 + 0.4 * ready), 2.5, false)
			draw_arc(hazard.from, 14.0 + 22.0 * (1.0 - ready), 0.0, TAU, 28, Color(color, 0.9), 3.0, false)
	if perf_on: _perf_add("sec_boss_hazards", sec_t); sec_t = Time.get_ticks_usec()
	_draw_corner_sweeps()
	for warning: Dictionary in state.temporal_summons:
		var progress: float = 1.0-float(warning.life)/float(warning.duration)
		draw_circle(warning.pos,42,Color(0.7,0.3,1,0.08))
		draw_arc(warning.pos,42,0,TAU,40,Color("c38cff"),2,false)
		draw_arc(warning.pos,32,0,TAU*progress,36,Color("6de8ff"),4,false)
		draw_line(warning.pos-Vector2(12,0),warning.pos+Vector2(12,0),Color("e8d2ff"),2)
		draw_line(warning.pos-Vector2(0,12),warning.pos+Vector2(0,12),Color("e8d2ff"),2)
	# Companions (user request 2026-10-20): models in the ships' language, see CompanionArt.
	# Picking up experience: a small quick pop round the ship (2026-10-24).
	if xp_pop_life > 0.0:
		var xp_u: float = 1.0 - xp_pop_life / 0.22
		draw_arc(state.player, 16.0 + 14.0 * xp_u, 0.0, TAU, 32, Color(0.6, 1.0, 0.85, 0.75 * (1.0 - xp_u)), 2.0, true)
	# 근접 사격's reach (2026-10-24): a faint blue ring at the distance that counts as close.
	if state.stat("closeshot") > 0: draw_arc(state.player, state.Effects.CLOSE_RANGE, 0.0, TAU, 96, Color(0.35, 0.65, 1.0, 0.22), 2.0, true)
	if state.stat("orbit") > 0: draw_arc(state.player, state.Effects.ORBIT_RADIUS, 0.0, TAU, 64, Color(0.7, 0.9, 1.0, 0.28), 1.5, true) # the satellites' path
	for i in int(state.stat("orbit")):
		var at: Vector2 = state.player+Vector2.from_angle(state.elapsed*state.Effects.ORBIT_SPEED+i*TAU/maxf(1,state.stat("orbit")))*state.Effects.ORBIT_RADIUS
		CompanionArt.satellite(self, at, state.elapsed + float(i), glows)
	var gravity := mini(4,int(state.stat("gravity")))
	for i in gravity:
		var at: Vector2 = state.player+Vector2.from_angle(state.elapsed*1.8+i*TAU/gravity)*84
		CompanionArt.gravity_orb(self, at, state.elapsed + float(i), glows)
	var drones: int = state.drone_count()
	for i in drones:
		var at := Effects.drone_position(state,i,drones)
		var drone_target: Dictionary = {}
		for enemy: Dictionary in state.enemies:
			if int(enemy.id) == state.target_id: drone_target = enemy
		var facing: Vector2 = at.direction_to(drone_target.pos) if not drone_target.is_empty() else state.aim
		CompanionArt.drone(self, at, facing, state.elapsed + float(i) * 0.37, glows)
	if state.ship_module != null: state.ship_module.draw(self, glows) # the new ships' own things (scripts/ships/<id>.gd)
	if not preview:
		_draw_ultimate_fx()
		var menace_t := Time.get_ticks_usec() if perf_on else 0
		if not bench_skip.has("overlay"):
			_draw_boss_menace()
			_draw_boss_presentation()
		if perf_on: _perf_add("boss_overlay", menace_t)
	if state.parry_time > 0.0:
		var spread: float = 1.0 - state.parry_time / 0.55
		draw_arc(state.player, 40.0 + 110.0 * spread, 0, TAU, 48, Color(0.7, 1.0, 0.95, 0.9 * (1.0 - spread)), 4, false)
		draw_arc(state.player, 30.0 + 80.0 * spread, 0, TAU, 48, Color(1, 1, 1, 0.7 * (1.0 - spread)), 2, false)
	if perf_on: _perf_add("sec_sweeps_summons_drones", sec_t); sec_t = Time.get_ticks_usec()
	var pos: Vector2 = state.player
	if not state.over and not state.dying: _draw_rewind_preview()
	if state.destination != Vector2.INF and not state.over:
		draw_arc(state.destination, 9, 0, TAU, 24, Color(0.2, 0.9, 1, 0.4), 1.5)
	# The ship is whole for the first 0.1 s of the death sequence, then it breaks up (_draw_ship_death).
	if state.dying: _draw_ship_death()
	var trail_t := Time.get_ticks_usec() if perf_on else 0
	if not preview and not state.over and not state.dying and not state.pilot0_downed: _draw_engine_trail()
	if perf_on: _perf_add("ship_trail", trail_t)
	if not preview and not state.over and (not state.dying or state.death_timer > state.DEATH_DURATION-0.10):
		if state.pilot0_downed:
			_draw_downed_pilot(pos, state.aim.angle(), state.ship_id, state.pilots[0] if not state.pilots.is_empty() else null)
		else:
			var size_mul := float(state.ship_module.ship_size_scale()) if state.ship_module != null else 1.0
			draw_set_transform(pos, 0.0, Vector2.ONE * DRAW_SCALE * 1.3 * size_mul) # the redesigned hulls are a little bigger
			Visuals.ship(self, Vector2.ZERO, state.aim.angle(), real_elapsed, state.invincible > 0, state.velocity.length_squared() > 400.0, state.Ships.style_of(state.ship_id).merged({"scale": App.ship_scale}))
			draw_set_transform(Vector2.ZERO)
			if float(state.ice_stasis) > 0.0: _draw_ice_stasis() # 순간 동결
			if state.stat("perk_mirror") > 0:
				var ghost: Vector2 = state.mirror_position()
				draw_set_transform(ghost, 0.0, Vector2.ONE * DRAW_SCALE * 0.9)
				Visuals.ship(self, Vector2.ZERO, (-state.aim).angle(), state.elapsed, false, false, state.Ships.style_of(state.ship_id).merged({"scale": App.ship_scale}))
				draw_set_transform(Vector2.ZERO)
				draw_arc(ghost, 30, 0, TAU, 40, Color(0.6, 0.95, 1.0, 0.6), 2, false)
			# The bubble is exactly what the rules test hostile shots against (RunState.hit_center / hit_radius).
			var shield_t := Time.get_ticks_usec() if perf_on else 0
			if state.shield_up(): _draw_shield(state.shield_draw_center(), state.shield_draw_radius()) # picture only; the hitbox stays the hull's
			if perf_on: _perf_add("ship_shield", shield_t)
			if _shield_break > 0.0: _draw_shield_break()
			if state.player_burn_ticks > 0:
				draw_arc(pos,29+3*sin(state.elapsed*11),0,TAU,36,Color("ff5b1c"),3,false)
	if not preview and not state.over and not state.dying and state.is_multi_pilot():
		_draw_coop_wingmen()
	if perf_on: _perf_add("sec_ship", sec_t); sec_t = Time.get_ticks_usec()
	for flash: Dictionary in flashes:
		var color := Color("70f5c2")
		if flash.kind == "hurt" or flash.kind == "death": color = Color("ff6b80")
		elif flash.kind == "burn": color = Color("ff6e1c")
		elif flash.kind in ["shield", "shield_break"]: color = Color.WHITE
		color.a = flash.life / 0.45
		draw_arc(flash.pos, 8 + (1 - color.a) * (60 if flash.kind == "shield_break" else (85 if flash.kind == "death" else 25)), 0, TAU, 32, color, 2, false)
	for fx: Dictionary in boss_fx: _draw_boss_death(fx)
	for flash: Dictionary in ice_flashes: _draw_ice_fx(flash)
	for flash: Dictionary in skill_flashes:
		var alpha: float = minf(0.55,flash.life*1.1)
		var color := Color(0.65,0.55,1,alpha)
		if flash.kind == "enemy_explosion": color = Color(1,0.28,0.42,alpha)
		elif flash.kind in ["temporal_depart","temporal_arrive","temporal_summon","temporal_warning"]: color = Color(0.70,0.38,1,alpha)
		elif flash.kind in ["mine_armed","mine_burst"]: color = Color(0.75,0.25,1,alpha)
		elif flash.kind == "pulse_core": color = Color(1,0.70,0.25,alpha)
		elif flash.kind in ["enemy_buff","buff_cast"]: color = Color(BUFFED.r,BUFFED.g,BUFFED.b,alpha)
		if flash.kind == "revive_burst":
			_draw_revive_burst(flash)
			continue
		if flash.kind == "swarm_charge":
			# 스웜's last charge: a drone streaking from its place to the enemy it hits.
			var go: float = clampf(1.0 - float(flash.life) / 0.5, 0.0, 1.0)
			var head: Vector2 = Vector2(flash.pos).lerp(flash.to, minf(1.0, go * 1.6))
			draw_line(Vector2(flash.pos).lerp(flash.to, maxf(0.0, go * 1.6 - 0.35)), head, Color(0.75, 1.0, 0.4, 0.9 * (1.0 - go)), 3.0, false)
			draw_circle(head, 4.0, Color(1, 1, 1, 0.9 * (1.0 - go)))
			continue

		if flash.kind == "shove":
			# Meteors thrown aside (2026-10-29): a pale shock ring racing out with dust streaks.
			var go: float = clampf(1.0 - float(flash.life) / 0.5, 0.0, 1.0)
			var r: float = float(flash.radius) * (0.4 + 0.9 * go)
			draw_arc(flash.pos, r, 0, TAU, 48, Color(0.85, 0.92, 1.0, 0.85 * (1.0 - go)), 6.0 * (1.0 - go) + 1.5, true)
			draw_arc(flash.pos, r * 0.8, 0, TAU, 40, Color(0.6, 0.75, 1.0, 0.45 * (1.0 - go)), 2.0, true)
			for k in 10:
				var d := Vector2.from_angle(float(k) * TAU / 10.0 + float(flash.radius))
				draw_line(flash.pos + d * r * 0.7, flash.pos + d * r * 1.05, Color(1, 1, 1, 0.6 * (1.0 - go)), 2.0, true)
			continue
		if flash.kind == "wall_hit":
			var go2: float = clampf(1.0 - float(flash.life) / 0.5, 0.0, 1.0)
			draw_circle(flash.pos, float(flash.radius) * (0.8 + 0.8 * go2), Color(0.85, 0.85, 0.9, 0.35 * (1.0 - go2)))
			draw_arc(flash.pos, float(flash.radius) * (1.0 + 1.2 * go2), 0, TAU, 32, Color(1, 1, 1, 0.9 * (1.0 - go2)), 4.0, true)
			continue
		if flash.kind == "enemy_explosion":
			# A blast you cannot miss: a white-hot flash, a fireball filling the blast radius, a thick shock
			# ring leaving it and sparks thrown out.
			var burst: float = clampf(1.0-float(flash.life)/0.9,0.0,1.0)
			var fade: float = 1.0-burst
			var reach: float = float(flash.radius)
			draw_circle(flash.pos,reach*(0.35+0.65*burst),Color(1,0.40,0.18,0.55*fade*fade))
			draw_circle(flash.pos,reach*(0.18+0.35*burst),Color(1,0.85,0.55,0.75*fade*fade))
			draw_arc(flash.pos,reach*(0.2+0.8*burst),0,TAU,72,Color(1,0.55,0.35,0.95*fade),12.0*fade+2.0,false)
			draw_arc(flash.pos,reach*(0.2+0.8*burst),0,TAU,72,Color(1,0.97,0.9,fade),3.0,false)
			for spark in 16:
				var spark_dir := Vector2.from_angle(float(spark)*TAU/16.0+float(flash.pos.x)*0.01)
				var spark_from: Vector2 = flash.pos+spark_dir*reach*(0.15+0.85*burst)
				draw_line(spark_from,spark_from+spark_dir*(10.0+30.0*fade),Color(1,0.8,0.5,fade),3.0,false)
			glows.append([flash.pos,reach*(0.9+0.6*burst),Color(1,0.45,0.2,0.40*fade)])
		elif flash.kind == "satellite_break":
			_draw_plate_break(flash)
		elif flash.kind == "ultimate":
			_draw_ult_cast(flash)
		elif flash.kind == "rewind_arrive":
			# 역행 arrives: a bright flash and a shock ring pushing out to the push range, clock ticks flying off it.
			var arrive: float = clampf(1.0 - float(flash.life) / 0.8, 0.0, 1.0)
			var gone: float = 1.0 - arrive
			var reach: float = float(flash.radius)
			draw_circle(flash.pos, 40.0 * gone, Color(1, 1, 1, 0.8 * gone * gone))
			draw_arc(flash.pos, reach * (0.15 + 0.85 * arrive), 0.0, TAU, 72, Color(0.55, 0.85, 1.0, 0.9 * gone), 8.0 * gone + 1.5, false)
			draw_arc(flash.pos, reach * (0.10 + 0.70 * arrive), 0.0, TAU, 72, Color(1, 1, 1, 0.7 * gone), 2.0, false)
			for i in 12:
				var d := Vector2.from_angle(float(i) * TAU / 12.0 + arrive)
				var p: Vector2 = flash.pos + d * reach * (0.2 + 0.9 * arrive)
				draw_line(p, p + d * 14.0 * gone, Color(0.85, 0.95, 1.0, gone), 2.5, false)
			glows.append([flash.pos, reach * (0.6 + 0.6 * arrive), Color(0.45, 0.75, 1.0, 0.45 * gone)])
		elif flash.kind == "shard_block":
			# A shot stopped dead by the shard: a bright ring, sparks flying back along the shot and a short flash.
			var block: float = clampf(1.0 - float(flash.life) / 0.5, 0.0, 1.0)
			var back: float = 1.0 - block
			draw_arc(flash.pos, 8.0 + 30.0 * block, 0.0, TAU, 24, Color(1.0, 0.7, 0.9, back), 3.0 * back + 1.0, false)
			for spark in 7:
				var dir := Vector2.from_angle(float(spark) * TAU / 7.0 + float(flash.pos.x) * 0.02)
				draw_line(flash.pos + dir * (6.0 + 22.0 * block), flash.pos + dir * (12.0 + 30.0 * block), Color(1, 0.9, 0.95, back), 2.5, false)
			glows.append([flash.pos, 34.0, Color(1.0, 0.5, 0.8, 0.5 * back)])
		elif flash.kind == "buff_cast":
			# 증폭 casts (2026-10-28): the charge ring has just reached the field's edge -- it bursts there: a white-hot flash of the whole
			# field, the edge ring kicking outward, rays, and a second wave behind it.
			var wave: float = clampf(1.0 - float(flash.life) / 1.1, 0.0, 1.0)
			var gone: float = 1.0 - wave
			var reach: float = float(flash.radius) * (1.0 + 0.18 * wave)
			if wave < 0.25: draw_circle(flash.pos, float(flash.radius), Color(1.0, 0.9, 0.85, 0.30 * (1.0 - wave / 0.25)))
			draw_circle(flash.pos, reach, Color(BUFFED, 0.10 * gone))
			draw_arc(flash.pos, reach, 0.0, TAU, 72, Color(0.78, 0.45, 1.0, 0.9 * gone), 6.0 * gone + 1.5, false)
			draw_arc(flash.pos, reach * 0.78, 0.0, TAU, 72, Color(0.92, 0.80, 1.0, 0.6 * gone), 2.5, false)
			for ray in 20:
				var direction := Vector2.from_angle(float(ray) * TAU / 20.0 + wave)
				draw_line(flash.pos + direction * reach * 0.82, flash.pos + direction * reach * (1.0 + 0.08 * gone), Color(0.86, 0.68, 1.0, 0.8 * gone), 2.5, false)
			glows.append([flash.pos, float(flash.radius) * (0.6 + 0.4 * wave), Color(BUFFED, 0.35 * gone)])
			glows.append([flash.pos, 60.0, Color(1.0, 0.9, 0.8, 0.55 * gone * gone)])
		elif flash.kind == "enemy_buff":
			# A meteor is empowered: a beam from the amplifier, a ring closing on the meteor, embers and rising chevrons.
			var power: float = clampf(1.0 - float(flash.life) / 1.0, 0.0, 1.0)
			var fading: float = 1.0 - power
			var source: Vector2 = flash.to
			if source != Vector2.ZERO:
				draw_line(source, flash.pos, Color(BUFFED, 0.30 * fading), 12.0 * fading + 2.0, false)
				draw_line(source, flash.pos, Color(0.90, 0.76, 1.0, 0.85 * fading), 3.0, false)
				for bead in 4:
					var along: float = clampf(power * 1.6 - float(bead) * 0.12, 0.0, 1.0)
					draw_circle(source.lerp(flash.pos, along), 4.0 * fading + 1.0, Color(1.0, 0.9, 0.8, 0.9 * fading))
			draw_arc(flash.pos, float(flash.radius) * (2.0 - 1.0 * power), 0.0, TAU, 40, Color(1.0, 0.5, 0.35, 0.9 * fading), 4.0 * fading + 1.0, false)
			for k in 9:
				var drift: float = fposmod(power + float(k) * 0.11, 1.0)
				var ember: Vector2 = Vector2(flash.pos) + Vector2(sin(float(k) * 2.1) * float(flash.radius) * 0.9, float(flash.radius) * 0.4 - drift * float(flash.radius) * 2.4)
				draw_circle(ember, 3.0 * (1.0 - drift) + 0.8, Color(1.0, 0.6 + 0.3 * drift, 0.3, 0.9 * (1.0 - drift)))
			for k in 3:
				var rise: float = fposmod(power * 1.5 + float(k) * 0.33, 1.0)
				var tip: Vector2 = Vector2(flash.pos) + Vector2(0.0, float(flash.radius) * 0.5 - rise * float(flash.radius) * 1.6)
				draw_polyline(PackedVector2Array([tip + Vector2(-9, 8), tip, tip + Vector2(9, 8)]), Color(0.88, 0.72, 1.0, 0.9 * (1.0 - rise)), 3.0, false)
			glows.append([flash.pos, float(flash.radius) * 2.4, Color(BUFFED, 0.5 * fading)])
		elif flash.kind == "chain": _draw_chain_arc(flash)
		elif flash.kind == "chain_blast":
			# 연쇄 발화: the burst exactly as wide as its hit range, a ring of flame and a hot core.
			var burst_u: float = 1.0 - clampf(float(flash.life) / 0.5, 0.0, 1.0)
			draw_circle(flash.pos, float(flash.radius) * (0.4 + 0.6 * burst_u), Color(1.0, 0.45, 0.1, 0.30 * (1.0 - burst_u)))
			draw_arc(flash.pos, float(flash.radius), 0.0, TAU, 40, Color(1.0, 0.7, 0.3, 0.9 * (1.0 - burst_u)), 3.0, false)
			glows.append([flash.pos, float(flash.radius) * 1.3, Color(1.0, 0.45, 0.1, 0.4 * (1.0 - burst_u))])
		elif flash.kind == "rewind_wave":
			var wave_u: float = 1.0 - clampf(float(flash.life) / 0.5, 0.0, 1.0)
			draw_arc(flash.pos, float(flash.radius) * (0.3 + 0.7 * wave_u), 0.0, TAU, 56, Color(0.4, 1.0, 0.95, 0.85 * (1.0 - wave_u)), 4.0, false)
		elif flash.kind == "ult_refund":
			# 폭풍 회수: the gauge given back, rising over the ship.
			var refund_u: float = 1.0 - clampf(float(flash.life) / 0.5, 0.0, 1.0)
			var refund_at: Vector2 = Vector2(flash.pos) + Vector2(-60, -60 - 40.0 * refund_u)
			draw_string_outline(UI_FONT, refund_at, "궁극기 +%d%%" % int(Vector2(flash.to).x), HORIZONTAL_ALIGNMENT_CENTER, 120, 22, 6, Color(0, 0, 0, 0.8 * (1.0 - refund_u)))
			draw_string(UI_FONT, refund_at, "궁극기 +%d%%" % int(Vector2(flash.to).x), HORIZONTAL_ALIGNMENT_CENTER, 120, 22, Color(0.6, 1.0, 0.7, 1.0 - refund_u))
		elif flash.kind in ["hack_on", "hack_off", "hack_blast", "hack_fizzle", "hack_burst"]:
			_draw_hack_flash(flash)
		elif flash.kind == "star_impact":
			# A star lands: a white flash, a fire ball, two rings and flying rock.
			var hit_u: float = 1.0 - clampf(float(flash.life) / 0.6, 0.0, 1.0)
			var r: float = float(flash.radius)
			if hit_u < 0.3: draw_circle(flash.pos, r * (0.6 + hit_u * 2.0), Color(1, 1, 1, 0.8 * (1.0 - hit_u / 0.3)))
			draw_circle(flash.pos, r * (0.4 + 0.8 * hit_u), Color(1.0, 0.45, 0.1, 0.55 * (1.0 - hit_u)))
			for ring in 2:
				var ring_u: float = clampf(hit_u * 1.4 - float(ring) * 0.2, 0.0, 1.0)
				draw_arc(flash.pos, r * (0.5 + 1.6 * ring_u), 0.0, TAU, 40, Color(1.0, 0.75 - 0.2 * float(ring), 0.35, 0.9 * (1.0 - ring_u)), 4.0 * (1.0 - ring_u) + 1.0, true)
			for k in 10:
				var debris_dir := Vector2.from_angle(float(k) * TAU / 10.0 + 0.4 * float(k % 3))
				var start: Vector2 = Vector2(flash.pos) + debris_dir * r * (0.3 + 1.4 * hit_u)
				draw_line(start, start + debris_dir * 10.0 * (1.0 - hit_u), Color(1.0, 0.8, 0.5, 1.0 - hit_u), 2.5, true)
			glows.append([flash.pos, r * 2.2, Color(1.0, 0.5, 0.15, 0.6 * (1.0 - hit_u))])
		elif flash.kind == "pickup_pop" or flash.kind == "gem_merge":
			# A buff left too long goes with a small pop; merging gems flash where they meet (2026-10-24).
			var pop_u: float = 1.0 - clampf(float(flash.life) / 0.5, 0.0, 1.0)
			var pop_colour := Color(1, 1, 1) if flash.kind == "pickup_pop" else Color(0.6, 1.0, 0.85)
			draw_circle(flash.pos, float(flash.radius) * (0.3 + 0.5 * pop_u), Color(pop_colour, 0.55 * (1.0 - pop_u)))
			draw_arc(flash.pos, float(flash.radius) * (0.5 + 1.2 * pop_u), 0.0, TAU, 32, Color(pop_colour, 0.9 * (1.0 - pop_u)), 2.0, true)
			for k in 6:
				var spark_dir := Vector2.from_angle(float(k) * TAU / 6.0 + 0.3)
				draw_line(Vector2(flash.pos) + spark_dir * float(flash.radius) * (0.6 + pop_u), Vector2(flash.pos) + spark_dir * float(flash.radius) * (0.9 + 1.3 * pop_u), Color(pop_colour, 0.8 * (1.0 - pop_u)), 1.5, true)
		elif flash.kind == "refract_split":
			# 굴절 분열: a white-violet burst where the lance splits, with two short rays along the pieces.
			var split_u: float = 1.0 - clampf(float(flash.life) / 0.4, 0.0, 1.0)
			var fade := 1.0 - split_u
			var r: float = float(flash.radius)
			# A small white flare (2026-10-23: the violet ring did not read): a bright core, a soft halo, a four-point glint.
			draw_circle(flash.pos, r * 1.1, Color(0.9, 0.85, 1.0, 0.25 * fade))
			draw_circle(flash.pos, r * 0.6, Color(1.0, 1.0, 1.0, 0.6 * fade))
			draw_circle(flash.pos, r * 0.3, Color(1.0, 1.0, 1.0, fade))
			for k in 4:
				var arm := Vector2.from_angle(PI * 0.25 + float(k) * PI * 0.5) * r * (1.2 + 0.8 * split_u)
				draw_line(Vector2(flash.pos) - arm * 0.15, Vector2(flash.pos) + arm, Color(1.0, 1.0, 1.0, 0.9 * fade), 2.0)
			glows.append([flash.pos, r * 2.2, Color(1.0, 0.95, 1.0, 0.8 * fade)])
		elif flash.kind == "ult_bolt": _draw_ult_bolt(flash)
		elif flash.kind == "void_burst": _draw_void_burst(flash)
		elif flash.kind == "meteor_death": MeteorDeaths.draw(self, int(Vector2(flash.to).x), flash.pos, float(flash.radius) * DRAW_SCALE, 1.0 - clampf(float(flash.life) / 0.6, 0.0, 1.0), int(Vector2(flash.to).y), glows)
		elif flash.kind == "sun":
			# 2026-10-29 (user): 50% wider and showier -- a hot white core inside a golden column, side rays, rising sparks.
			var hw: float = state.Effects.SUN_HALF_WIDTH
			var sx: float = float(flash.pos.x)
			draw_rect(Rect2(sx - hw * 1.3, 0, hw * 2.6, 720), Color(1.0, 0.55, 0.15, alpha * 0.12))
			draw_rect(Rect2(sx - hw, 0, hw * 2.0, 720), Color(1.0, 0.82, 0.35, alpha * 0.32))
			draw_rect(Rect2(sx - hw * 0.35, 0, hw * 0.7, 720), Color(1.0, 0.97, 0.85, alpha * 0.75))
			for side in [-1.0, 1.0]:
				draw_line(Vector2(sx + side * hw, 0), Vector2(sx + side * hw, 720), Color(1.0, 0.9, 0.5, alpha * 0.9), 2.5)
			for k in 18:
				var sy: float = fposmod(float(k) * 61.0 - real_elapsed * 520.0, 760.0) - 20.0
				var sxk: float = sx + sin(float(k) * 2.7) * hw * 0.9
				draw_line(Vector2(sxk, sy), Vector2(sxk, sy + 22.0), Color(1.0, 0.95, 0.7, alpha * 0.8), 2.0)
			glows.append([Vector2(sx, flash.pos.y), hw * 3.0, Color(1.0, 0.75, 0.3, alpha * 0.5)])
		else: draw_arc(flash.pos,flash.radius*(1-flash.life*0.6),0,TAU,48,color,2,false)
	if not preview and state.ship_module != null:
		state.ship_module.draw_overlay(self, _view_rect(), get_global_mouse_position())

# --- 해킹 (2026-10-28) ---------------------------------------------------------------------------------------
const HACK_DEEP := Color(0.32, 0.08, 0.62)
const HACK_GLOW := Color(0.62, 0.30, 1.0)

## Hacked meteors (dark violet with navy and black, a broken hex ring and circuit ticks -- no range circles), the hack shots and the
## purple shots of hacked meteors.
func _draw_hack(glows: Array) -> void:
	# 2026-12-13 (user: hacking easier to understand): the ring round a hacked meteor is its countdown -- one segment for each of the
	# ship's attacks the hack lasts, lit for the ones left (all lit while 시스템 장악 holds it); held damage shows as a violet bar.
	var full: int = clampi(int(state.Hack.length(state)), 1, 12)
	var hacked_now := 0
	for enemy: Dictionary in state.enemies:
		if int(enemy.get("hacked_left", 0)) <= 0 or enemy.hp <= 0: continue
		hacked_now += 1
		var r: float = float(enemy.radius)
		var spin: float = real_elapsed * 0.6 + float(enemy.id)
		draw_circle(enemy.pos, r * 0.95, Color(0.04, 0.02, 0.12, 0.55))
		draw_circle(enemy.pos, r * 0.75, Color(HACK_DEEP, 0.45))
		var left: int = int(enemy.hacked_left)
		var lit: int = full if left > full else left
		for k in full:
			var a0: float = spin + float(k) * TAU / float(full)
			var on: bool = k < lit
			draw_arc(enemy.pos, r + 7.0, a0, a0 + TAU / float(full) * 0.7, 6, Color(HACK_GLOW, 0.95) if on else Color(0.3, 0.22, 0.45, 0.55), 3.0 if on else 2.0, true)
			if on:
				var tick: Vector2 = Vector2(enemy.pos) + Vector2.from_angle(a0) * (r + 7.0)
				draw_line(tick, tick + Vector2.from_angle(a0) * 5.0, Color(0.35, 0.45, 1.0, 0.9), 1.5, true)
		# The hits held on it (they land at the end with the 150% burst): a violet bar under it, the share of its health they will take.
		var owed: float = state.Hack.outstanding_debt(enemy)
		if owed > 0.0:
			var share: float = clampf(owed * state.Hack.BURST_SHARE / maxf(1.0, float(enemy.hp)), 0.0, 1.0)
			var bar_at: Vector2 = Vector2(enemy.pos) + Vector2(-r, -r - 16.0) # above it, inside the countdown ring's reach
			draw_rect(Rect2(bar_at, Vector2(r * 2.0, 4.0)), Color(0.08, 0.04, 0.16, 0.8))
			draw_rect(Rect2(bar_at, Vector2(r * 2.0 * share, 4.0)), Color(HACK_GLOW, 0.95))
		var scan: float = fposmod(real_elapsed * 1.3 + float(enemy.id) * 0.21, 1.0)
		var y: float = float(enemy.pos.y) - r + scan * r * 2.0
		var half: float = sqrt(maxf(0.0, r * r - pow(y - float(enemy.pos.y), 2.0)))
		draw_line(Vector2(enemy.pos.x - half, y), Vector2(enemy.pos.x + half, y), Color(HACK_GLOW, 0.6), 1.5)
		# A hacked 레이저 charging (Hack._ally_laser): a thin violet line along the coming beam, brightening.
		if enemy.has("hack_laser_aim"):
			var charge: float = 1.0 - clampf(float(enemy.get("hack_laser_t", 0.0)) / 0.5, 0.0, 1.0)
			var dir_l: Vector2 = Vector2(enemy.pos).direction_to(enemy.hack_laser_aim)
			draw_line(enemy.pos, Vector2(enemy.pos) + dir_l * 1600.0, Color(HACK_GLOW, 0.25 + 0.5 * charge), 1.5 + 2.5 * charge)
		# A hacked dasher aiming (Hack._ally_dash): the lane it will charge down.
		if String(enemy.get("hack_dash", "")) == "aim":
			draw_line(enemy.pos, enemy.hack_dash_at, Color(HACK_GLOW, 0.55), 3.0)
	# How many are hacked of how many may be (a ship or card that hacks): a small line under the ship.
	if (state.stat("hack") > 0.0 or state.stat("hack_ship") > 0.0) and not state.dying:
		var cap: int = int(state.Hack.limit(state))
		var line := "해킹 %d/%d" % [hacked_now, cap]
		var colour: Color = Color(0.85, 0.6, 1.0) if hacked_now >= cap else Color(0.85, 0.8, 1.0, 0.9)
		var spot: Vector2 = Vector2(state.player) + Vector2(0.0, 66.0)
		draw_rect(Rect2(spot + Vector2(-34.0, -13.0), Vector2(68.0, 18.0)), Color(0.04, 0.02, 0.1, 0.6))
		draw_string(UI_FONT, spot + Vector2(-60.0, 0.0), line, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 13, colour)
	for shot: Dictionary in state.hack_shots:
		# 2026-10-28 (user: as distinct as Orion's disruption shot): a dark core inside a turning, broken hexagon of circuit light,
		# a cyan/magenta split, and a trail of square glitch pixels -- nothing else in the game looks like it.
		var dir: Vector2 = Vector2(shot.velocity).normalized()
		var p: Vector2 = shot.pos
		var turn: float = real_elapsed * 6.0 + float(shot.get("target", 0))
		for k in 6:
			var back: float = 10.0 + 9.0 * float(k)
			var jitter: Vector2 = dir.orthogonal() * sin(real_elapsed * 40.0 + float(k) * 2.1) * 3.0
			var size: float = 5.0 - 0.6 * float(k)
			draw_rect(Rect2(p - dir * back + jitter - Vector2(size, size) * 0.5, Vector2(size, size)), Color(HACK_GLOW if k % 2 == 0 else Color(0.3, 0.9, 1.0), 0.75 - 0.11 * float(k)))
		draw_circle(p, 11.0, Color(0.03, 0.01, 0.08, 0.92))
		for k in 6:
			var a0: float = turn + float(k) * TAU / 6.0
			draw_line(p + Vector2.from_angle(a0) * 12.0, p + Vector2.from_angle(a0 + TAU / 6.0 * 0.62) * 12.0, HACK_GLOW, 2.5, true)
		draw_arc(p + Vector2(1.5, 0), 7.0, 0.0, TAU, 16, Color(0.3, 0.9, 1.0, 0.7), 1.5, true)
		draw_arc(p - Vector2(1.5, 0), 7.0, 0.0, TAU, 16, Color(1.0, 0.3, 0.85, 0.7), 1.5, true)
		draw_circle(p, 3.0, Color(0.9, 0.75, 1.0))
		glows.append([p, 34.0, Color(HACK_GLOW, 0.7)])
	for bullet: Dictionary in state.ally_shots:
		# 2026-10-30 (user: they looked cheap next to the meteors' own shots): a violet plasma bolt -- a tapering trail, a pointed
		# glowing body along its flight, a white-hot heart and a soft halo.
		var v: Vector2 = Vector2(bullet.velocity).normalized() if Vector2(bullet.velocity).length_squared() > 1.0 else Vector2.RIGHT
		var side: Vector2 = v.orthogonal()
		var p2: Vector2 = bullet.pos
		var r2: float = clampf(float(bullet.get("radius", 5.0)), 4.0, 12.0)
		draw_colored_polygon(PackedVector2Array([p2 + side * r2 * 0.9, p2 - v * r2 * 5.5, p2 - side * r2 * 0.9]), Color(HACK_GLOW, 0.28))
		draw_colored_polygon(PackedVector2Array([p2 + side * r2 * 0.55, p2 - v * r2 * 3.2, p2 - side * r2 * 0.55]), Color(0.75, 0.5, 1.0, 0.55))
		var body := PackedVector2Array([p2 + v * r2 * 1.9, p2 + side * r2 * 1.05, p2 - v * r2 * 1.1, p2 - side * r2 * 1.05])
		draw_colored_polygon(body, Color(0.55, 0.22, 0.95))
		body.append(body[0])
		draw_polyline(body, Color(0.9, 0.78, 1.0, 0.9), 1.5, false)
		draw_circle(p2 + v * r2 * 0.25, r2 * 0.5, Color(0.97, 0.92, 1.0))
		glows.append([p2, r2 * 4.5, Color(HACK_GLOW, 0.6)])

## The hack moment (scan lines, a broken hex pulse and flying glitch bits), its end (bits shrinking inward), a 논리 폭탄 burst and a
## shot stopped by a boss.
func _draw_hack_flash(flash: Dictionary) -> void:
	var r: float = float(flash.radius)
	var at: Vector2 = flash.pos
	match String(flash.kind):
		"hack_on":
			var u: float = 1.0 - clampf(float(flash.life) / 0.7, 0.0, 1.0)
			var ring: float = r + 10.0 + 40.0 * u
			for k in 6:
				var a0: float = float(k) * TAU / 6.0 + u
				draw_line(at + Vector2.from_angle(a0) * ring, at + Vector2.from_angle(a0 + TAU / 6.0 * 0.7) * ring, Color(HACK_GLOW, 1.0 - u), 3.0, true)
			for k in 5:
				var y: float = at.y - r + float(k) * r * 0.5 + sin(u * 20.0 + float(k)) * 2.0
				draw_line(Vector2(at.x - r * 1.3, y), Vector2(at.x + r * 1.3, y), Color(0.45, 0.3, 1.0, 0.6 * (1.0 - u)), 1.5)
			for k in 10:
				var d: Vector2 = Vector2.from_angle(float(k) * 2.4)
				var bit: Vector2 = at + d * (r * 0.6 + 50.0 * u)
				draw_rect(Rect2(bit, Vector2(5, 3)), Color(HACK_GLOW if k % 2 else Color(0.3, 0.9, 1.0), 1.0 - u))
		"hack_off":
			var u: float = 1.0 - clampf(float(flash.life) / 0.7, 0.0, 1.0)
			for k in 12:
				var d: Vector2 = Vector2.from_angle(float(k) * TAU / 12.0 + 0.3)
				var bit: Vector2 = at + d * (r + 24.0) * (1.0 - u)
				draw_rect(Rect2(bit - Vector2(2, 2), Vector2(4, 4)), Color(HACK_GLOW, 1.0 - u))
		"hack_burst":
			# The held damage lands (2026-10-29): a white core, a hexagon shock in the hack colour, code blocks flying out, a ring.
			var u: float = 1.0 - clampf(float(flash.life) / 0.8, 0.0, 1.0)
			if u < 0.25: draw_circle(at, r * (0.8 + 2.0 * u), Color(1, 1, 1, 0.85 * (1.0 - u / 0.25)))
			draw_arc(at, r * (0.6 + 2.4 * u), 0.0, TAU, 6, Color(HACK_GLOW, 0.95 * (1.0 - u)), 5.0 * (1.0 - u) + 1.0, true)
			draw_arc(at, r * (0.4 + 1.8 * u), 0.5, TAU + 0.5, 6, Color(0.35, 0.9, 1.0, 0.8 * (1.0 - u)), 3.0, true)
			draw_arc(at, r * (1.0 + 3.2 * u), 0.0, TAU, 48, Color(HACK_GLOW, 0.45 * (1.0 - u)), 2.0, true)
			for k in 18:
				var d: Vector2 = Vector2.from_angle(float(k) * TAU / 18.0 + 0.2)
				var bit: Vector2 = at + d * (r * 0.5 + 120.0 * u)
				draw_rect(Rect2(bit - Vector2(3, 3), Vector2(6 + 4 * (k % 3), 4)), Color(HACK_GLOW if k % 2 else Color(0.35, 0.9, 1.0), 1.0 - u))
			glows.append([at, r * (2.0 + 2.0 * u), Color(HACK_GLOW, 0.45 * (1.0 - u))])
		"hack_blast":
			var u: float = 1.0 - clampf(float(flash.life) / 0.5, 0.0, 1.0)
			draw_arc(at, r * (0.3 + 0.7 * u), 0.0, TAU, 6, Color(HACK_GLOW, 0.9 * (1.0 - u)), 3.0, true)
			draw_arc(at, r * (0.2 + 0.6 * u), 0.5, TAU + 0.5, 6, Color(0.35, 0.45, 1.0, 0.7 * (1.0 - u)), 2.0, true)
		"hack_fizzle":
			var u: float = 1.0 - clampf(float(flash.life) / 0.5, 0.0, 1.0)
			for k in 6:
				var d: Vector2 = Vector2.from_angle(float(k) * TAU / 6.0)
				draw_line(at + d * 6.0, at + d * (6.0 + 18.0 * u), Color(HACK_GLOW, 1.0 - u), 2.0, true)

const COOP_ALLY_COLORS := [Color(0.45, 0.9, 1.0), Color(0.48, 1.0, 0.68), Color(1.0, 0.82, 0.42), Color(0.86, 0.62, 1.0)]

## Co-op wingmen (P12-01/02): dash ribbon, hull, ally aura/shield, compact health bar, or downed revive ring.
func _draw_coop_wingmen() -> void:
	for i in range(1, state.pilots.size()):
		var p: RefCounted = state.pilots[i]
		var pos := Vector2(p.pos)
		var sid := String(p.ship_id)
		var style: Dictionary = state.Ships.style_of(sid)
		var tint: Color = COOP_ALLY_COLORS[i % COOP_ALLY_COLORS.size()]
		var trail: Array = p.dash_trail
		if trail.size() > 1:
			for k in trail.size() - 1:
				var a: Vector2 = trail[k].pos
				var b: Vector2 = trail[k + 1].pos
				var fa: float = clampf(float(trail[k].life) / float(state.DASH_TRAIL_LIFE), 0.0, 1.0)
				draw_line(a, b, Color(tint, 0.65 * fa), 3.0 * fa + 1.0, false)
		if bool(p.downed):
			_draw_downed_pilot(pos, Vector2(p.aim).angle(), sid, p)
			continue
		# Subtle ally ring under the wingman hull so teammates read clearly in dense fights.
		draw_arc(pos, 26.0, 0.0, TAU, 36, Color(tint, 0.35), 2.0, false)
		draw_set_transform(pos, 0.0, Vector2.ONE * DRAW_SCALE * 1.3)
		Visuals.ship(self, Vector2.ZERO, Vector2(p.aim).angle(), real_elapsed, float(p.invincible) > 0.0, Vector2(p.velocity).length_squared() > 400.0, style.merged({"scale": App.ship_scale}))
		draw_set_transform(Vector2.ZERO)
		if bool(p.shield_up()):
			var look: Array = state.SHIELD_LOOK.get(sid, [6.0, 24.0])
			var sr: float = float(look[1]) * float(state.HULL_DRAW) * float(App.ship_scale) * float(state.SHIELD_MARGIN)
			var part: float = clampf(float(p.shield) / maxf(1.0, float(p.stat("shield"))), 0.0, 1.0)
			var tone := _shield_tone(part)
			draw_circle(pos, sr, Color(tone, 0.07))
			draw_arc(pos, sr, 0.0, TAU, 40, Color(tone, 0.72), 2.0, false)
		if float(p.ult_guard) > 0.0:
			draw_arc(pos, 38.0 + 2.5 * sin(real_elapsed * 8.0), 0.0, TAU, 36, Color(0.5, 1.0, 0.8, 0.7), 3.0, false)
		# Compact name tag + HP/shield bar above the wingman.
		var bar_w := 44.0
		var top_y := pos.y - 34.0
		var tag := String(p.name)
		draw_string_outline(UI_FONT, Vector2(pos.x - 50.0, top_y - 6.0), tag, HORIZONTAL_ALIGNMENT_CENTER, 100.0, 12, 3, Color(0.0, 0.0, 0.0, 0.85))
		draw_string(UI_FONT, Vector2(pos.x - 50.0, top_y - 6.0), tag, HORIZONTAL_ALIGNMENT_CENTER, 100.0, 12, tint.lightened(0.2))
		var hp_part := clampf(float(p.hp) / maxf(1.0, float(p.max_hp)), 0.0, 1.0)
		draw_rect(Rect2(pos.x - bar_w * 0.5, top_y, bar_w, 4.0), Color(0.05, 0.08, 0.14, 0.85))
		draw_rect(Rect2(pos.x - bar_w * 0.5, top_y, bar_w * hp_part, 4.0), Color(0.32, 0.95, 0.62))
		var max_sh := float(p.stat("shield"))
		if max_sh > 0.0:
			var sh_part := clampf(float(p.shield) / max_sh, 0.0, 1.0) if float(p.shield_lock) <= 0.0 else 0.0
			draw_rect(Rect2(pos.x - bar_w * 0.5, top_y + 5.0, bar_w, 2.5), Color(0.05, 0.08, 0.14, 0.75))
			if sh_part > 0.0:
				draw_rect(Rect2(pos.x - bar_w * 0.5, top_y + 5.0, bar_w * sh_part, 2.5), Color(0.35, 0.82, 1.0))

## A downed co-op pilot: dimmed ghost hull, proximity revive zone, and live revive progress arc.
func _draw_downed_pilot(at: Vector2, angle: float, sid: String, pilot: RefCounted) -> void:
	var pulse := 0.5 + 0.5 * sin(real_elapsed * 5.0)
	var r := float(state.COOP_REVIVE_RADIUS)
	var progress := clampf(float(pilot.revive_progress) / float(state.COOP_REVIVE_TIME), 0.0, 1.0) if pilot != null else 0.0
	var style: Dictionary = state.Ships.style_of(sid)
	draw_set_transform(at, 0.0, Vector2.ONE * DRAW_SCALE * 1.25)
	Visuals.ship(self, Vector2.ZERO, angle, real_elapsed, false, false, style.merged({"scale": App.ship_scale, "ghost": Color(1.0, 0.42, 0.46, 0.45 + 0.15 * pulse)}))
	draw_set_transform(Vector2.ZERO)
	draw_circle(at, r, Color(0.35, 0.95, 0.65, 0.08) if progress > 0.0 else Color(1.0, 0.35, 0.4, 0.06 + 0.04 * pulse))
	draw_arc(at, r, 0.0, TAU, 56, Color(1.0, 0.45, 0.5, 0.5 + 0.3 * pulse), 2.0, false)
	if progress > 0.0:
		draw_arc(at, r, -PI * 0.5, -PI * 0.5 + TAU * progress, 56, Color(0.45, 1.0, 0.72, 0.95), 4.5, false)
		glows.append([at, r * 1.15, Color(0.45, 1.0, 0.72, 0.25)])
	var who := String(pilot.name) if pilot != null else "나"
	var label := ("%s 부활 중 %d%%" % [who, roundi(progress * 100.0)]) if progress > 0.0 else ("%s 다운 · 접근해 부활" % who)
	draw_string_outline(UI_FONT, Vector2(at.x - 95.0, at.y - 42.0), label, HORIZONTAL_ALIGNMENT_CENTER, 190.0, 13, 3, Color(0, 0, 0, 0.9))
	draw_string(UI_FONT, Vector2(at.x - 95.0, at.y - 42.0), label, HORIZONTAL_ALIGNMENT_CENTER, 190.0, 13, Color(0.55, 1.0, 0.75) if progress > 0.0 else Color(1.0, 0.65, 0.65))
