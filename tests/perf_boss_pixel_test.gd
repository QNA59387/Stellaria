extends SceneTree
## Render old/new complete boss bodies against the local pre-optimization commit.
## Does not check gameplay, and never substitutes for a human visual review.
const Kinds = preload("res://scripts/ui/neon_kinds.gd")
const Gem = preload("res://scripts/ui/neon_gem.gd")
const State = preload("res://scripts/core/run_state.gd")
var failures := 0

class BodySample extends Node2D:
	var renderer: Script
	var enemy: Dictionary
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 640, 640), Color(0.01, 0.02, 0.04))
		if enemy.is_empty(): return
		renderer.call("draw", self, Gem.empty_glow(), enemy, Vector2(320, 320), 60.0, 0.4, float(enemy.age), Vector2(400, 400), 0.0)

func _initialize() -> void: call_deferred("go")

func go() -> void:
	if DisplayServer.get_name() == "headless":
		print("SKIP: boss pixel parity requires rendered viewport")
		quit(1)
		return
	var output: Array = []
	var code := OS.execute("git", ["show", "2963621:scripts/ui/neon_kinds.gd"], output)
	if code != 0 or output.is_empty():
		push_error("Missing local pre-optimization baseline 2963621")
		quit(1)
		return
	var old := GDScript.new()
	old.source_code = output[0]
	if old.reload() != OK:
		quit(1)
		return
	var s := State.new()
	s.setup(root.get_node("App").source_catalog)
	var views: Array[SubViewport] = []
	var bodies: Array[BodySample] = []
	for renderer: Script in [old, Kinds]:
		var viewport := SubViewport.new()
		viewport.size = Vector2i(640, 640)
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(viewport)
		var body := BodySample.new()
		body.renderer = renderer
		viewport.add_child(body)
		views.append(viewport)
		bodies.append(body)
	var samples := 0
	for spec: Vector2i in [Vector2i(13, 1), Vector2i(13, 2), Vector2i(14, 1), Vector2i(14, 2), Vector2i(14, 3)]:
		var enemy: Dictionary = s.spawn_enemy(Vector2(320, 320), spec.x)
		enemy.phase = spec.y
		enemy.evolved = spec.y == 3
		for time: float in [1.4, 10.5]:
			enemy.age = time
			for body in bodies:
				body.enemy = enemy
				body.queue_redraw()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var a := views[0].get_texture().get_image()
			var b := views[1].get_texture().get_image()
			a.convert(Image.FORMAT_RGBA8)
			b.convert(Image.FORMAT_RGBA8)
			var before := a.get_data()
			var after := b.get_data()
			var changed := 0
			var peak := 0
			for i in before.size():
				var diff := absi(int(before[i]) - int(after[i]))
				peak = maxi(peak, diff)
				if diff > 3: changed += 1
			print("BOSS_PIXELS kind=%d phase=%d time=%.1f channels_above_3=%d/%d peak=%d" % [spec.x, spec.y, time, changed, before.size(), peak])
			if changed > before.size() * 0.001: failures += 1
			samples += 1
			if spec == Vector2i(14, 3) and time == 10.5:
				var prefix := "res://validation/perf-boss-%d" % Time.get_ticks_usec()
				a.save_png(prefix + "-before.png")
				b.save_png(prefix + "-after.png")
				print("BOSS_IMAGES ", prefix)
	for viewport in views: viewport.queue_free()
	await process_frame
	await process_frame
	print("BOSS_PIXEL_PARITY samples=%d failures=%d" % [samples, failures])
	quit(1 if failures else 0)
