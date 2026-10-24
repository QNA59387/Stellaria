extends SceneTree
## Stills of the level-up effect (2026-10-24) at three moments. godot --path . --no-window --resolution 1280x720 -s tests/levelup_capture.gd
func _initialize() -> void: call_deferred("go")
func go() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var back := ColorRect.new(); back.color = Color("070b18"); back.size = Vector2(1280, 720); root.add_child(back)
	var fx: Node2D = load("res://scripts/ui/levelup_fx.gd").new()
	root.add_child(fx)
	for moment: float in [0.1, 0.35, 0.7]:
		fx.play(Vector2(640, 420), 7, false)
		fx.step(fx.total * moment)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://validation/20261024-levelup-%d.png" % roundi(moment * 100)))
	quit()
