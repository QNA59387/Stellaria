extends SceneTree
const Radial = preload("res://scripts/ui/radial_gradient.gd")
var checks := 0
var failures := 0
var font_events := 0

class Sample extends Node2D:
	var batched := false
	func disc(at: Vector2, r: float, center: Color, edge: Color, steps: int) -> void:
		if batched:
			Radial.disc(self, at, r, center, edge, steps)
			return
		for k in steps:
			var d0 := Vector2.from_angle(float(k) * TAU / steps)
			var d1 := Vector2.from_angle(float(k + 1) * TAU / steps)
			draw_polygon(PackedVector2Array([at, at + d0 * r, at + d1 * r]), PackedColorArray([center, edge, edge]))
	func band(at: Vector2, inner: float, outer: float, start: float, end: float) -> void:
		var inside := Color(0.9, 0.1, 0.8, 0.8)
		var outside := Color(0.9, 0.1, 0.8, 0.16)
		if batched:
			Radial.band(self, at, inner, outer, inside, outside, 48, start, end)
			return
		for k in 48:
			var d0 := Vector2.from_angle(lerpf(start, end, float(k) / 48.0))
			var d1 := Vector2.from_angle(lerpf(start, end, float(k + 1) / 48.0))
			draw_polygon(PackedVector2Array([at + d0 * inner, at + d0 * outer, at + d1 * outer, at + d1 * inner]), PackedColorArray([inside, outside, outside, inside]))
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 384, 320), Color(0.01, 0.02, 0.04))
		disc(Vector2(90, 80), 65, Color(0.8, 0.1, 0.3, 0.2), Color(0.8, 0.1, 0.3, 0.8), 40)
		band(Vector2(280, 80), 30, 65, 0, TAU)
		band(Vector2(90, 240), 32, 70, -1.7, 2.2)
		# Actual Observer eye colours/layer order, including transparent edge layers.
		disc(Vector2(280, 240), 64, Color(0.8, 0.05, 0.52), Color(0.36, 0, 0.28), 56)
		disc(Vector2(287, 243), 64 * 0.84, Color(1, 0.32, 0.74, 0.95), Color(0.8, 0.05, 0.52, 0), 56)
		disc(Vector2(287, 243), 64 * 0.54, Color(1, 0.8, 0.94, 1), Color(1, 0.38, 0.78, 0), 56)

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void: call_deferred("go")

func go() -> void:
	for steps in [40, 48, 56]:
		var at := Vector2(31.2, -17.3)
		var mesh := Radial.disc_mesh(at, 72.5, Color.RED, Color.BLUE, steps)
		check(mesh.indices.size() == steps * 3, "disc triangle count")
		for i in steps:
			check(mesh.points[mesh.indices[i * 3]] == at, "disc keeps centre")
			check(mesh.points[mesh.indices[i * 3 + 1]].is_equal_approx(at + Vector2.from_angle(float(i) * TAU / steps) * 72.5), "disc keeps every old edge vertex")
			check(mesh.colours[mesh.indices[i * 3]] == Color.RED and mesh.colours[mesh.indices[i * 3 + 1]] == Color.BLUE, "disc keeps vertex colours")
	for arc: Vector2 in [Vector2(0, TAU), Vector2(-1.7, 2.2)]:
		var mesh := Radial.band_mesh(Vector2.ZERO, 32, 70, Color.RED, Color.BLUE, 48, arc.x, arc.y)
		check(mesh.indices.size() == 48 * 6, "two triangles per old band quad")
		for i in 49:
			var d := Vector2.from_angle(lerpf(arc.x, arc.y, float(i) / 48.0))
			check(mesh.points[i * 2].is_equal_approx(d * 32) and mesh.points[i * 2 + 1].is_equal_approx(d * 70), "band keeps both boundaries")
	await hud_check()
	if DisplayServer.get_name() != "headless": await pixel_check()
	print("PERF_RENDER_BATCH checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)

func hud_check() -> void:
	var app = root.get_node("App")
	app.perf_record = false
	app.ask_start_upgrade = false
	app.tutorial_mode = false
	app.start_upgrade = ""
	var run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	run.set_physics_process(false)
	run.state.spawning = false
	run.shield_text.theme_changed.connect(func() -> void: font_events += 1)
	await process_frame
	font_events = 0
	for i in 120: run._update_hud()
	await process_frame
	check(font_events == 0, "stable shield HUD must not invalidate its theme")
	run.state.shield_lock = 1.0
	run._update_hud()
	check(run.shield_text.get_theme_font("font") == run.Fonts.ui_bold(), "broken shield uses Korean font")
	run.state.shield_lock = 0.0
	run._update_hud()
	check(run.shield_text.get_theme_font("font") == run.number_font, "recharged shield restores number font")
	var lens: Dictionary = run.state.spawn_enemy(Vector2(300, 100), 15)
	lens.infected = true
	run._update_hud()
	check(run.rush_bars.size() == 1 and run.rush_bars[0].visible, "infected lens bar visible")
	run.rush_bars[0]._intro = 0.7
	run.rush_bars[0]._recent_damage = 42.0
	run._update_hud()
	check(is_equal_approx(run.rush_bars[0]._intro, 0.7) and run.rush_bars[0]._recent_damage == 42.0, "HUD retains existing bar intro and damage history")
	run.state.enemies.clear()
	run._update_hud()
	check(not run.rush_bars[0].visible, "removed lens bar hidden")
	run.queue_free()
	await process_frame

func pixel_check() -> void:
	var views: Array[SubViewport] = []
	for batched in [false, true]:
		var viewport := SubViewport.new()
		viewport.size = Vector2i(384, 320)
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(viewport)
		var sample := Sample.new()
		sample.batched = batched
		viewport.add_child(sample)
		views.append(viewport)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var before := views[0].get_texture().get_image()
	var after := views[1].get_texture().get_image()
	before.convert(Image.FORMAT_RGBA8)
	after.convert(Image.FORMAT_RGBA8)
	var a := before.get_data()
	var b := after.get_data()
	var changed := 0
	var peak := 0
	for i in a.size():
		var difference := absi(int(a[i]) - int(b[i]))
		peak = maxi(peak, difference)
		if difference > 3: changed += 1
	print("PIXEL_PARITY channels_above_3=%d/%d peak=%d" % [changed, a.size(), peak])
	check(changed < a.size() * 0.001, "batched gradients preserve rendered appearance")
	var prefix := "res://validation/perf-gradient-%d" % Time.get_ticks_usec()
	before.save_png(prefix + "-before.png")
	after.save_png(prefix + "-after.png")
	print("PIXEL_IMAGES ", prefix)
	for viewport in views: viewport.queue_free()
	await process_frame
