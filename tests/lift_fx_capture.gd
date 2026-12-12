extends SceneTree
## P5-03 hidden capture (not in the suite): consecutive frames of one 등급 상승 on a 에픽 card, success and fail, in one contact sheet
## (validation/lift_fx_frames.png). Needs a renderer: xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tests/lift_fx_capture.gd
const CardView = preload("res://scripts/ui/card_view.gd")
const SHARES := [0.2, 0.5, 0.75, 0.9, 0.99, 1.1]
func _initialize() -> void: call_deferred("go")
func go() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var app := root.get_node("App"); app.ask_start_upgrade = false
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	for i in 10: await process_frame
	run.state.spawning = false
	run.state.stats.special_upgrade = 3.0
	run.state.xp = run.state.next_xp
	for i in 150: await process_frame
	for i in run.manual_reveals.size(): run.manual_reveals[i] = 0.0
	for i in 60: await process_frame
	var button: Control = run.card_buttons[0].get_parent()
	var box := Rect2i(button.get_global_rect().grow(6.0))
	var scale := float(root.get_texture().get_size().x) / 1280.0
	box = Rect2i(Vector2i(Vector2(box.position) * scale), Vector2i(Vector2(box.size) * scale))
	var sheet := Image.create(box.size.x * SHARES.size(), box.size.y * 2, false, Image.FORMAT_RGBA8)
	var before: Dictionary = run.state.cards[0].duplicate(true)
	before.tier = 3
	var row := 0
	for result: String in ["success", "fail"]:
		var charge := CardView.lift_charge(3)
		for k in SHARES.size():
			var start: float = run.card_age
			run.upgrade_fx = {"index": 0, "start": start - float(SHARES[k]) * charge, "result": result, "before": before, "charge": charge, "sounded": true}
			button.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var shot := root.get_texture().get_image().get_region(box)
			sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, box.size), Vector2i(box.size.x * k, box.size.y * row))
		row += 1
	run.upgrade_fx = {}
	sheet.save_png("res://validation/lift_fx_frames.png")
	print("LIFT_FX_CAPTURE saved %s" % str(sheet.get_size()))
	quit()
