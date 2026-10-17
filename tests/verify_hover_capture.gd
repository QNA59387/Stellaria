extends SceneTree
## Hover text on a perk icon, an ultimate buff icon and a buff on the field. Run in an off-screen window (the mouse motion is synthetic).
func _initialize() -> void: call_deferred("capture")
func move_to(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	Input.parse_input_event(event)
func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "h"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false; s.hp = 1e6; s.max_hp = 1e6
	s.level = 25
	s.perks["perk_dash"] = true
	s.ult_guard = 3.5
	s.buff_pickups.append({"pos": Vector2(500, 420), "kind": "overcharge", "age": 2.0})
	run.attribute_panel.set_expanded(false)
	run.perk_panel.set_expanded(true)
	for i in 8:
		if run.modal_kind == "pause": run._resume()
		await create_timer(0.05).timeout
	var slot: Control = run.perk_panel.slots["perk_laser"].button
	move_to(slot.get_global_rect().get_center())
	for i in 4:
		await create_timer(0.05).timeout
	var tip: Control = root.get_node("App").get_child(root.get_node("App").get_child_count() - 1).get_child(0)
	print("TIP2 label=", tip._label.size, " min=", tip._label.get_combined_minimum_size(), " panel=", tip._panel.size, " minp=", tip._panel.get_combined_minimum_size(), " text_len=", tip._label.text.length(), " lines=", tip._label.get_line_count(), " color=", tip._label.get_theme_color("font_color"), " vis=", tip._label.visible)
	print("TIP text=[", tip.text_at(root.get_viewport().get_mouse_position()).replace("
", "|"), "] mouse=", root.get_viewport().get_mouse_position(), " panel=", tip._panel.visible, " ", tip._panel.position, " ", tip._panel.size, " hovered=", root.gui_get_hovered_control())
	await RenderingServer.frame_post_draw
	var image := root.get_viewport().get_texture().get_image()
	if image != null: image.save_png("res://validation/%s-perk.png" % prefix)
	var icon: Control = run.buff_icons["ult_guard"]
	move_to(icon.get_global_rect().get_center())
	for i in 4:
		await create_timer(0.05).timeout
	print("ULT mouse=", root.get_viewport().get_mouse_position(), " rect=", icon.get_global_rect(), " hovered=", root.gui_get_hovered_control(), " tip=[", icon.tooltip_text.replace("
", "|"), "] filter=", icon.mouse_filter)
	await RenderingServer.frame_post_draw
	image = root.get_viewport().get_texture().get_image()
	if image != null: image.save_png("res://validation/%s-ult.png" % prefix)
	s.buff_pickups.clear()
	s.buff_pickups.append({"pos": Vector2(500, 420), "kind": "overcharge", "age": 2.0})
	move_to(Vector2(505, 425))
	for i in 4:
		await create_timer(0.05).timeout
	await RenderingServer.frame_post_draw
	image = root.get_viewport().get_texture().get_image()
	if image != null: image.save_png("res://validation/%s-drop.png" % prefix)
	print("CAPTURED")
	quit()
