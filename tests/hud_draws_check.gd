extends SceneTree
## Draw calls per HUD part in a quiet field (not in the suite): each child of the HUD root is hidden in turn.
func _initialize() -> void: call_deferred("go")
func wait(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until: await process_frame
func draws() -> float:
	var total := 0.0
	for i in 20:
		await process_frame
		total += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	return total / 20.0
func go() -> void:
	root.get_node("App").ask_start_upgrade = false
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await wait(1.0)
	run.state.spawning = false; run.state.enemies.clear()
	await wait(0.5)
	var base := await draws()
	var shot := root.get_texture().get_image()
	shot.get_region(Rect2i(500, 850, 1000, 230)).save_png("res://validation/hud_bars_after.png")
	print("HUDD all=%.0f" % base)
	var hud_root: Node = run.get_node("HUD").get_child(0)
	var rows: Array = []
	for child: Node in hud_root.get_children():
		if not (child is CanvasItem) or not (child as CanvasItem).visible: continue
		(child as CanvasItem).visible = false
		var d := await draws()
		(child as CanvasItem).visible = true
		rows.append([base - d, "%s(%s)" % [child.name, child.get_class()]])
	var world: CanvasItem = run.get_node("World")
	world.visible = false
	rows.append([base - await draws(), "World"])
	world.visible = true
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for r: Array in rows.slice(0, 12): print("HUDD %.0f %s" % [r[0], r[1]])
	quit()
