extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Library = preload("res://assets/audio/sfx/library.gd")
var checks := 0
var failures := 0
var audio: Node

class FakeRun extends Node:
	var panel := {"tab":0}
	var state: RefCounted
	var audio := {}
	var modal_kind := ""
	var card_key := "test"
	var card_age := 0.0
	var manual_reveals: Array[float] = []

func _initialize() -> void:
	call_deferred("_test")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)

func count(key: String) -> int:
	return int(audio.played_counts.get(key, 0))

func reset() -> void:
	audio.stop_all()
	audio.last_play.clear()

func _test() -> void:
	audio = root.get_node("StellariaAudio")
	check(audio.enabled, "enabled explicitly with Dummy driver")
	audio.set_process(false)
	var app: Node = root.get_node("App")
	# Isolate this test process from the user's saved category mutes. No settings save.
	app.settings_path = ""
	var bus_snapshot := {}
	for category: String in ["Shot", "Hit", "Enemy", "Shield", "Ambient"]:
		var index := AudioServer.get_bus_index(category)
		bus_snapshot[index] = [AudioServer.get_bus_volume_db(index), AudioServer.is_bus_mute(index)]
		AudioServer.set_bus_volume_db(index, 0)
		AudioServer.set_bus_mute(index, false)
	var music_bus := AudioServer.get_bus_index("Music")
	var music_gain := AudioServer.get_bus_volume_db(music_bus)
	var master_gain := AudioServer.get_bus_volume_db(0)
	check(Library.CUES.size() == 60, "60 logical cues including six ship ultimates")
	for key: String in Library.CUES:
		var cue: Dictionary = Library.CUES[key]
		for stream: AudioStream in cue.streams:
			check(stream != null and stream.get_length() > .01, "loaded " + key)
		reset()
		check(audio.play_cue(key), "plays " + key)
		check(not audio.play_cue(key), "cooldown " + key)
		check(audio.voices.size() == 1, "one voice " + key)
		check(audio.voices[0].player.bus == audio.MIX_BUS, "mix route " + key)
	reset()
	var hit_bus := AudioServer.get_bus_index("Hit")
	AudioServer.set_bus_mute(hit_bus, true)
	check(not audio.play_cue("kill"), "category mute prevents new voice")
	AudioServer.set_bus_mute(hit_bus, false)
	audio.play_cue("kill")
	AudioServer.set_bus_volume_db(hit_bus, -12)
	audio._process(0)
	check(is_equal_approx(audio.voices[0].player.volume_db, -18), "live category adjustment plus current headroom")
	AudioServer.set_bus_mute(hit_bus, true)
	audio._process(0)
	check(audio.voices[0].player.volume_db <= -80, "mute affects existing voice")
	AudioServer.set_bus_mute(hit_bus, false)
	AudioServer.set_bus_volume_db(hit_bus, 0)
	reset()
	audio.last_preview = -100
	audio.preview("Master")
	check(audio.voices.size() == 1 and audio.voices[0].category == "Master", "preview category preserved")
	audio._process(0)
	check(is_equal_approx(audio.voices[0].player.volume_db, -6.0), "master preview receives headroom exactly once")
	audio.preview("Master")
	check(audio.voices.size() == 1, "preview rate limited")
	reset()
	for key: String in Library.CUES:
		if int(Library.CUES[key].priority) < 5: audio.play_cue(key)
	check(audio.voices.size() <= audio.MAX_VOICES, "global polyphony bounded")
	check(audio.play_cue("death"), "high-priority sound can preempt crowd")
	check(audio.voices.size() <= audio.MAX_VOICES, "preemption keeps cap")
	var fake := FakeRun.new()
	fake.state = State.new()
	fake.state.setup(app.source_catalog)
	root.add_child(fake)
	audio.attach_run(fake)
	check(audio.links.size() == 4, "four state signal connections")
	check(not audio.ambient_voice.playing, "soft revision has no persistent ambience playback")
	audio.attach_run(fake)
	check(audio.links.size() == 4, "no duplicate attachment")
	var rng_before: int = fake.state.rng.state
	for event_name: String in audio.EVENT_MAP:
		reset()
		var key: String = audio.EVENT_MAP[event_name]
		var before := count(key)
		fake.state.event.emit(event_name)
		check(count(key) == before + 1, "event route " + event_name)
	for effect_name: String in audio.EFFECT_MAP:
		reset()
		var key: String = audio.EFFECT_MAP[effect_name]
		var before := count(key)
		fake.state.effect.emit(effect_name, Vector2.ZERO, Vector2.ONE, 30)
		check(count(key) == before + 1, "effect route " + effect_name)
	check(fake.state.rng.state == rng_before, "sound never consumes gameplay RNG")
	reset()
	var phases := count("phase")
	fake.state.event.emit("parry")
	fake.state.feedback.emit("phase", Vector2.ZERO)
	check(count("phase") == phases, "parry phase feedback is not doubled")
	var player_dashes := count("dash")
	var enemy_dashes := count("enemy_dash")
	fake.state.dash_time = .15
	fake.state.event.emit("dash")
	fake.state.event.emit("enemy_dash")
	check(count("dash") == player_dashes+1 and count("enemy_dash") == enemy_dashes+1, "player and overlapping enemy dash distinguished")
	reset()
	check(audio.play_cue("enemy_dash") and audio.play_cue("rush"), "two whooshes may overlap")
	audio.last_play.erase("enemy_dash")
	check(not audio.play_cue("enemy_dash") and audio.voices.size()==2, "combined whoosh family capped at two")
	var pitch_values := {}
	var streams_seen := {}
	var whoosh_rng_before: int = fake.state.rng.state
	for i in 20:
		reset()
		audio.play_cue("enemy_dash")
		var voice: AudioStreamPlayer = audio.voices[0].player
		check(voice.pitch_scale >= .96 and voice.pitch_scale <= 1.04, "whoosh pitch within four percent")
		pitch_values[voice.pitch_scale] = true
		streams_seen[voice.stream.resource_path] = true
	check(pitch_values.size()>1 and streams_seen.size()==4, "independent pitch randomness and four variations")
	check(fake.state.rng.state==whoosh_rng_before, "pitch randomizer does not change gameplay RNG")
	for ship: String in ["orion", "flare", "splitter", "titan", "swift", "piercer"]:
		reset()
		fake.state.ship_id=ship
		fake.state.ult_charge=100
		var personal := count("ultimate_"+ship)
		var common := count("ultimate")
		check(fake.state.try_ultimate(), "actual ultimate activates " + ship)
		check(count("ultimate_"+ship)==personal+1, "actual state routes unique ultimate " + ship)
		check(count("ultimate")==common, "no shared ultimate double sound " + ship)
	# Real resources resolve to the new files, with native seamless looping.
	var music_director = load("res://scripts/core/music_director.gd")
	for music_key: String in ["boss1_p2", "boss2_p2", "boss2_p3", "boss2_awake"]:
		var path: String = music_director.stream_path(music_key)
		var expected_path := "res://assets/audio/music-boss2_p3.wav" if music_key == "boss2_awake" else "res://assets/audio/music-%s.wav" % music_key
		check(path == expected_path, "phase resolves to its authored movement " + music_key)
		var stream: AudioStreamWAV = load(path)
		check(stream != null and stream.get_length()>=60 and stream.get_length()<=120, "phase WAV duration " + music_key)
		check(stream.loop_mode==AudioStreamWAV.LOOP_FORWARD, "native music loop " + music_key)
	reset()
	var normal_hits := count("hit_enemy")
	var crits := count("crit")
	fake.state.feedback.emit("hit_enemy", Vector2.ZERO)
	fake.state.damaged.emit(Vector2.ZERO, 10.0, "crit", 1, false)
	audio._process(0)
	check(count("crit") == crits + 1 and count("hit_enemy") == normal_hits, "crit replaces plain hit")
	reset()
	var levels := count("levelup")
	fake.state.level += 1
	audio._process(0)
	audio._process(0)
	check(count("levelup") == levels + 1, "one cue per level transition")
	var ultimates := count("ultimate_ready")
	fake.state.ult_charge = 100
	audio._process(0)
	audio._process(0)
	check(count("ultimate_ready") == ultimates + 1, "ultimate edge once")
	reset()
	var drones := count("drone")
	fake.state.drone_timer = 1
	fake.state.shots_fired += 2
	audio._process(0)
	check(count("drone") == drones + 1, "drone volley detected")
	reset()
	audio.play_cue("laser")
	fake.state.paused = true
	fake.modal_kind = "pause"
	audio._process(0)
	var combat_playing := false
	for voice: Dictionary in audio.voices:
		if voice.category == "Enemy" and voice.player.playing: combat_playing = true
	check(not combat_playing, "pause stops combat tail")
	check(not audio.ambient_voice.playing or audio.ambient_voice.stream_paused, "pause silences ambient")
	reset()
	var tab_clicks := count("ui_click")
	var opens := count("ui_open")
	fake.panel.tab = 1
	fake.modal_kind = "codex"
	audio._process(0)
	fake.panel.tab = 2
	fake.modal_kind = "panel"
	audio._process(0)
	fake.panel.tab = 3
	audio._process(0)
	audio._process(0)
	check(count("ui_click") == tab_clicks+3, "each tab change including same modal sounds exactly once")
	check(count("ui_open") == opens, "tab change does not double menu opening sound")
	fake.state.paused = false
	fake.modal_kind = "cards"
	fake.state.cards.clear()
	fake.state.cards.append({"tier":4})
	fake.manual_reveals = [1.0]
	fake.card_age = .5
	var flips := count("card_flip")
	var rares := count("card_rare")
	audio._process(0)
	check(count("card_flip") == flips, "future suspense timestamp is respected")
	fake.card_age = 1.01
	audio._process(0)
	check(count("card_flip") == flips + 1, "flip at actual flip start")
	fake.card_age = 1.17
	audio._process(0)
	check(count("card_rare") == rares + 1, "rarity at face reveal without double suspense")
	reset()
	var deaths := count("death")
	var kills := count("kill")
	fake.state.feedback.emit("death", Vector2.ZERO)
	fake.state.event.emit("kill")
	check(count("death") == deaths + 1 and count("kill") == kills, "death not generic kill duplicate")
	audio.detach_run()
	check(audio.links.is_empty() and audio.voices.is_empty() and audio.state == null, "detach cleans state/voices/connections")
	fake.queue_free()
	await process_frame
	check(is_equal_approx(AudioServer.get_bus_volume_db(music_bus), music_gain), "music gain untouched")
	check(is_equal_approx(AudioServer.get_bus_volume_db(0), master_gain), "master gain untouched")
	# Real scene attachment and re-entry, with physics stopped before the first tick.
	for pass_index in 2:
		var game: Node = load("res://scenes/run.tscn").instantiate()
		root.add_child(game)
		game.set_physics_process(false)
		await process_frame
		await process_frame
		check(audio.run_ref != null and audio.run_ref.get_ref() == game, "real Run auto-attach " + str(pass_index))
		check(audio.links.size() == 4, "real Run single hooks")
		check(game.audio.is_empty(), "no legacy audio players")
		if DisplayServer.get_name() != "headless":
			check(game.music_player != null and game.music_player.bus == "Music", "real BGM preserved")
		reset()
		var shots := count("shoot")
		game.state.event.emit("shoot")
		check(count("shoot") == shots + 1, "real Run signal playback")
		game.queue_free()
		await process_frame
		audio._process(0)
		check(audio.state == null, "real Run exit cleanup")
	var button := Button.new()
	root.add_child(button)
	await process_frame
	await process_frame
	reset()
	var clicks := count("ui_click")
	button.pressed.emit()
	check(count("ui_click") == clicks+1, "new button auto-wired")
	reset()
	var hover_count := count("ui_hover")
	button.mouse_entered.emit()
	button.mouse_entered.emit()
	check(count("ui_hover") == hover_count+1, "same hovered button does not repeat")
	var second := Button.new()
	root.add_child(second)
	await process_frame
	audio._inspect(weakref(second))
	second.mouse_entered.emit()
	button.mouse_exited.emit()
	check(count("ui_hover") == hover_count+2, "rapid crossing sounds on next item without cooldown")
	check(audio.hover_ref.get_ref() == second, "late exit from previous item preserves current hover")
	second.mouse_exited.emit()
	button.mouse_entered.emit()
	check(count("ui_hover") == hover_count+3, "returning to previous item sounds immediately")
	check(audio.voices.size() == 1, "hover sweep keeps only one voice")
	second.disabled = true
	second.mouse_entered.emit()
	check(count("ui_hover") == hover_count+3, "disabled item is silent")
	reset()
	for key: String in ["death", "revive", "boss", "boss_phase", "boss_laser", "ultimate", "hurt", "shield_break"]:
		audio.play_cue(key)
	check(audio.voices.size() == audio.MAX_VOICES, "crowded UI fixture fills pool")
	button.mouse_exited.emit()
	button.mouse_entered.emit()
	check(count("ui_hover") == hover_count+4, "hover remains responsive with full voice pool")
	check(audio.voices.size() <= audio.MAX_VOICES, "UI reservation preserves global cap")
	second.queue_free()
	button.queue_free()
	audio.detach_run()
	await process_frame
	# Let the Dummy mix thread retire stopped playbacks before engine shutdown.
	for index: int in bus_snapshot:
		AudioServer.set_bus_volume_db(index, bus_snapshot[index][0])
		AudioServer.set_bus_mute(index, bus_snapshot[index][1])
	await create_timer(.15).timeout
	print("SFX_TEST checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
