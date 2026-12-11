extends SceneTree
## 차원 이동 first vs later leaps (2026-10-29): pictures mid-warning and just after arrival for the first leap and the second, with a
## lone meteor and with a crowd of eight others (window-only check). validation/warp_<crowd>_<leap>_<moment>.png
var run: Node
var frame := 0
var e: Dictionary
var leap := 0
var saved := {}
var crowd := false
func _initialize() -> void:
	crowd = "crowd" in OS.get_cmdline_user_args()
	root.get_node("App").selected_ship = "orion"
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
func save(name: String) -> void:
	if saved.has(name): return
	saved[name] = true
	root.get_texture().get_image().save_png("res://validation/warp_%s_%s.png" % ["crowd" if crowd else "lone", name])
func _process(_dt: float) -> bool:
	frame += 1
	var s: RefCounted = run.state
	if frame == 5:
		var app := root.get_node("App"); app.show_fps = false; app.fps_mode = "off"
		s.spawning = false; s.hp = 1e6; s.max_hp = 1e6; s.tutorial_safe = true; s.invincible = 1e9
		e = s.spawn_enemy(Vector2(640, 250), 19); e.hp = 1e7; e.max_hp = 1e7
		if crowd:
			for i in 8:
				var o: Dictionary = s.spawn_enemy(Vector2(200 + i * 120, 120), 0); o.hp = 1e7; o.max_hp = 1e7
	if frame < 6: return false
	var w := float(e.get("warning", 0.0))
	if w > 0.0 and w < 0.5: save("%d_warning" % leap)
	if w <= 0.0 and saved.has("%d_warning" % leap):
		var since := 3.0 - float(e.get("attack", 3.0))
		if since > 0.15 and since < 0.4:
			save("%d_arrival" % leap)
			leap += 1
	if leap >= 2 or frame > 4000:
		print("WARP_COMPARE leaps=%d" % leap)
		return true
	return false
