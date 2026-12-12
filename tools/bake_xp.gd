extends SceneTree
## Bakes the experience crystals drawn by scripts/ui/xp_art.gd into assets/xp/xp_<grade>.png (2026-10-24).
##   godot --path . --no-window --resolution 1280x720 -s tools/bake_xp.gd
const XpArt = preload("res://scripts/ui/xp_art.gd")

func _initialize() -> void: call_deferred("bake")

func bake() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/xp"))
	# Grades named after "--" are baked alone (P5-04 baked only 신화 and 신성 so the first five images stay as they were).
	var only: Array[int] = []
	for arg: String in OS.get_cmdline_user_args(): only.append(int(arg))
	for grade in XpArt.GRADES:
		if not only.is_empty() and grade not in only: continue
		var view := SubViewport.new()
		view.size = Vector2i(int(XpArt.SIZE), int(XpArt.SIZE))
		view.transparent_bg = true
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		var painter := Node2D.new()
		painter.draw.connect(func() -> void: XpArt.draw(painter, grade))
		view.add_child(painter)
		root.add_child(view)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		image.save_png(ProjectSettings.globalize_path("res://assets/xp/xp_%d.png" % grade))
		print("BAKED xp_%d" % grade)
		view.queue_free()
	quit()
