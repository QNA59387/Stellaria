extends SceneTree
## The six ultimate gauges side by side, ready and not ready. Run with a timeout.
const Gauge = preload("res://scripts/ui/ultimate_gauge.gd")
func _initialize() -> void: call_deferred("capture")
func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "ulticons"
	var back := ColorRect.new(); back.color = Color(0.05, 0.06, 0.12); back.size = Vector2(1280, 720); root.add_child(back)
	var ids := ["orion", "flare", "splitter", "titan", "swift", "piercer"]
	for i in ids.size():
		for row in 2:
			var g: Control = Gauge.new()
			g.ship_id = ids[i]; g.value = 1.0 if row == 0 else 0.43; g.ready_to_fire = row == 0
			g.scale = Vector2(3, 3)
			g.position = Vector2(60 + i * 200, 100 + row * 260)
			back.add_child(g)
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://validation/%s.png" % prefix)
	quit()
