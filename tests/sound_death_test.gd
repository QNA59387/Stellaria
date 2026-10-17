extends SceneTree
## 2026-10-18: the sound tab and the volume buses, the 960 x 540 window size, the card keys of a two-card draw, the death overlay.
const State = preload("res://scripts/core/run_state.gd")
const Info = preload("res://scripts/ui/info_panel.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func verify() -> void:
	var app: Node = root.get_node("App")
	app.settings_path = ""
	# --- Window sizes: 960 x 540 is offered, smallest first; the saved index of the older sizes did not move.
	var sizes: Array[int] = app.available_resolutions()
	check(app.RESOLUTIONS[0] == Vector2i(1280, 720) and app.RESOLUTIONS[1] == Vector2i(1600, 900) and app.RESOLUTIONS[4] == Vector2i(960, 540) and sizes[0] == 4 and sizes.size() == 5, "960 x 540 is the smallest size offered and the old indexes are unchanged")
	# --- Buses and volumes.
	check(AudioServer.get_bus_index("Music") != -1 and AudioServer.get_bus_index("SFX") != -1, "the music and SFX buses exist")
	app.set_music_volume(0.5)
	check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))), 0.5) and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "the music volume reaches its bus")
	app.set_sfx_volume(0.0)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "zero mutes the effects")
	app.set_sfx_volume(1.0); app.set_music_volume(1.0)
	var saved := "user://sound_test_settings.json"
	app.settings_path = saved
	app.set_music_volume(0.3); app.set_sfx_volume(0.65)
	app.music_volume = 1.0; app.sfx_volume = 1.0
	app.load_settings()
	check(is_equal_approx(app.music_volume, 0.3) and is_equal_approx(app.sfx_volume, 0.65), "the volumes are stored in settings.json and read back")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(saved))
	app.settings_path = ""
	app.music_volume = 1.0; app.sfx_volume = 1.0; app.apply_volumes()
	# --- The sound tab.
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	run.state.spawning = false
	run.state.paused = true
	run._show_panel(Info.SOUND)
	await process_frame
	var plus: Button = run.modal_column.find_child("More_sfx", true, false)
	var minus: Button = run.modal_column.find_child("Less_music", true, false)
	minus.pressed.emit()
	check(is_equal_approx(app.music_volume, 0.9) and is_equal_approx(app.sfx_volume, 1.0), "the minus button lowers the music by a tenth")
	app.set_sfx_volume(0.5)
	run._show_panel(Info.SOUND); await process_frame
	run.modal_column.find_child("More_sfx", true, false).pressed.emit()
	check(is_equal_approx(app.sfx_volume, 0.6), "the plus button raises the effects by a tenth")
	var bar: Control = run.modal_column.find_child("Volume_music", true, false)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	bar.size = Vector2(400, 44)
	click.position = Vector2(100, 20)
	bar._gui_input(click)
	check(is_equal_approx(bar.value, 0.25), "a click on the bar sets the value to the nearest segment")
	app.music_volume = 1.0; app.sfx_volume = 1.0; app.apply_volumes()
	# --- Card keys of a two-card draw.
	run.state.paused = false
	var offered: Array[Dictionary] = [{"id": "a", "name": "a", "tier": 0, "cap": 1, "description": "x"}, {"id": "b", "name": "b", "tier": 0, "cap": 1, "description": "x"}]
	run.state.cards.assign(offered)
	check(run._card_keys() == "1 / 2", "two cards offer the keys 1 / 2")
	run.state.cards.clear()
	# --- The death overlay follows the sequence.
	run.state.hp = 1.0; run.state.shield = 0.0
	run.state.hurt(500.0, true)
	run._update_hud()
	await process_frame
	check(run.state.dying and run.death_fx != null and run.death_fx.visible and run.death_fx.get("progress") >= 0.0 and float(run.death_fx.get("age")) >= 0.0, "the death overlay is shown while the ship is dying")
	run.state.death_timer = State.DEATH_DURATION * 0.5
	run._update_hud()
	await process_frame
	check(is_equal_approx(float(run.death_fx.get("age")), State.DEATH_DURATION * 0.5) and run.death_fade.color.a > 0.0, "the overlay's clock is the time since the hit")
	run.queue_free(); await process_frame
	print("SOUND_DEATH checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
