extends SceneTree
## P4-03: boss codex text from shared phase data and the single music-selection path.
## Selection only: these checks never create an AudioStreamPlayer or load a stream.
const State = preload("res://scripts/core/run_state.gd")
const Boss = preload("res://scripts/combat/boss_flow.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
const Music = preload("res://scripts/core/music_director.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func fresh(time: float = 0) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,12102026)
	s.elapsed = time; s.spawning = false; s.treasure_next = INF; s.player = Vector2(1000,600)
	s.hp = 1000000; s.max_hp = s.hp
	return s

func audio_players(node: Node) -> int:
	var count := 0
	for child: Node in node.get_children():
		if child is AudioStreamPlayer: count += 1
		count += audio_players(child)
	return count

func drawn_colour(item: CanvasItem, base: Color) -> Color:
	# Colour as drawn: own self_modulate, then modulate of the item and every CanvasItem above it.
	var result := base*item.self_modulate
	var node: Node = item
	while node is CanvasItem:
		result *= (node as CanvasItem).modulate
		node = node.get_parent()
	return result

func marker_contrast(run: Node, marker: ColorRect) -> float:
	# Largest RGB channel difference between a phase marker and the health-bar fill.
	var bar: Color = run.boss_health.accent # the bar draws itself in its accent colour now
	var mark := drawn_colour(marker,marker.color)
	return maxf(absf(bar.r-mark.r),maxf(absf(bar.g-mark.g),absf(bar.b-mark.b)))

func verify() -> void:
	# --- Codex text is built from the same table the phase logic uses.
	for kind: int in Boss.KINDS:
		var thresholds: Array = Boss.PHASE_THRESHOLDS[kind]
		var lines: Array[String] = Boss.codex_lines(kind)
		# Boss redesign v2: one threshold per bar (halfway), one text block per phase; the final boss
		# has two bars, so its lines name the bar.
		var bar_prefix := "막대 1 · " if kind == 14 else ""
		check(thresholds.size() == 1 and Boss.CODEX_PHASES[kind].size() == int(Boss.PHASES[kind]),"kind %d: one threshold per bar and one text block per phase" % kind)
		check(lines[0].begins_with("1단계 (%s100~%d%%)" % [bar_prefix,roundi(float(thresholds[0])*100)]),"kind %d: first phase span ends at the threshold" % kind)
		var label := "2단계 (%s%d%% 이하)" % [bar_prefix,roundi(float(thresholds[0])*100)]
		check(lines.any(func(line: String) -> bool: return line.begins_with(label)),"kind %d: phase 2 text names its threshold" % kind)
		# Since 2026-10-21 the second bar is the evolved form's single phase.
		if kind == 14: check(lines.any(func(line: String) -> bool: return line.begins_with("3단계 (막대 2 · 진화형)")) and not lines.any(func(line: String) -> bool: return line.begins_with("4단계")),"final boss: one evolved phase on bar 2")
		check(not lines.any(func(line: String) -> bool: return line.begins_with("흡수 코어")),"kind %d: the retired absorb core is not described" % kind)
		check(Boss.codex_text(kind,"NAME").split("\n")[0] == "NAME" and Boss.codex_text(kind,"NAME").split("\n").size() == lines.size()+1,"kind %d: full text is the name plus the lines" % kind)
	check(not Boss.codex_text(14,"x").contains("70%") and not Boss.codex_text(14,"x").contains("35%"),"outdated 70%/35% thresholds are not shown")
	# --- The phase really changes at the documented ratios.
	for kind: int in Boss.KINDS:
		var thresholds: Array = Boss.PHASE_THRESHOLDS[kind]
		var s := fresh(320)
		var e: Dictionary = Boss.begin(s,kind)
		e.pos = Vector2(300,320); e.speed = 0; e.velocity = Vector2.ZERO; s.boss_intro = 0
		for i in thresholds.size():
			e.attack = 100
			e.hp = float(e.max_hp)*(float(thresholds[i])+0.001)
			s.tick(0,Vector2.ZERO,s.player,false)
			check(int(e.phase) == i+1,"kind %d stays in phase %d just above %.2f" % [kind,i+1,float(thresholds[i])])
			e.hp = float(e.max_hp)*float(thresholds[i])
			s.tick(0,Vector2.ZERO,s.player,false)
			check(int(e.phase) == i+2,"kind %d enters phase %d at %.2f" % [kind,i+2,float(thresholds[i])])

	# --- Music key table (source main.py on_update).
	check(Music.key_for(0,false,false) == "early1" and Music.key_for(59.9,false,false) == "early1","first minute plays early1")
	check(Music.key_for(60,false,false) == "early2" and Music.key_for(89.9,false,false) == "early2","second variant from 60 s")
	check(Music.key_for(90,false,false) == "mid2" and Music.key_for(120,false,false) == "mid1" and Music.key_for(180,false,false) == "mid2","mid sector from 90 s, variant by minute")
	check(Music.key_for(240,false,false) == "late1" and Music.key_for(300,false,false) == "late2" and Music.key_for(3600,false,false) == "late1","late sector from 240 s")
	check(Music.key_for(10,true,false) == "boss1" and Music.key_for(500,true,false) == "boss1","mid boss overrides the sector")
	check(Music.key_for(10,false,true) == "boss2" and Music.key_for(10,true,true) == "boss2","final boss has priority")
	var every_key := true
	for time in range(0,900,7):
		for flags: Array in [[false,false],[true,false],[false,true]]:
			every_key = every_key and Music.key_for(time,flags[0],flags[1]) in Music.KEYS
	check(every_key and Music.KEYS.size() == 13 and Music.IDLE_KEY in Music.KEYS and "pause" in Music.KEYS,"every selected key plus the calm pause movement is known")
	for key: String in Music.KEYS:
		check(FileAccess.file_exists(Music.stream_path(key)),"music file present for %s" % key)
	check(Music.stream_path("early1") == "res://assets/audio/music-gameplay.wav" and Music.stream_path("late2") == Music.stream_path("early1"),"ordinary sectors share the authored gameplay loop")
	check(Music.stream_path("boss2_awake") == Music.stream_path("boss2_p3"),"the awakening keeps the third and final boss movement")

	# --- Director: one path, no restart while the key is unchanged.
	var director := Music.new()
	check(director.key == "" and director.switches == 0,"director starts silent")
	check(director.request("early1") and director.key == "early1" and director.switches == 1,"first request switches")
	var repeated := false
	for frame in 600: repeated = director.request("early1") or repeated
	check(not repeated and director.switches == 1,"polling the same key never restarts the track")
	check(not director.request("boss3") and not director.request("") and director.key == "early1" and director.switches == 1,"unknown key is refused")
	check(director.request("boss1") and director.request("early1") and director.switches == 3,"switching away and back counts twice")

	# --- State-driven selection through a run.
	var s := fresh(100)
	check(Music.key_for_state(s) == "mid2","sector key from run time")
	var e: Dictionary = Boss.begin(s,13)
	check(Music.key_for_state(s) == "boss1","mid boss entrance selects boss1")
	s.boss_intro = 2.0
	check(Music.key_for_state(s) == "boss1","boss track already plays during the intro")
	s.paused = true
	check(Music.key_for_state(s) == "pause","pause replaces the boss track with the calm pause movement")
	s.paused = false; s.boss_intro = 0
	Effects.damage(s,e,e.hp+1); s.tick(0,Vector2.ZERO,s.player,false)
	check(Boss.current(s).is_empty() and Music.key_for_state(s) == "mid2","boss defeat returns to the sector track")
	s.elapsed = 250
	e = Boss.begin(s,14)
	check(not e.is_empty() and Music.key_for_state(s) == "boss2","final boss selects boss2")
	e.phase = 2
	check(Music.key_for_state(s) == "boss2_p2","its second phase has its own track key (2026-10-22)")
	e.evolved = true
	check(Music.key_for_state(s) == "boss2_p3" and FileAccess.file_exists(Music.stream_path("boss2_p3")),"the evolved form too, falling back to boss2 until its file exists")
	e.awakened = true
	check(Music.key_for_state(s) == "boss2_awake","and the awakening")
	e.evolved = false; e.awakened = false; e.phase = 1
	s.finish()
	check(s.over and Music.key_for_state(s) == Music.IDLE_KEY,"result screen returns to early1 even with a boss alive")
	s = fresh(400); s.spawn_enemy(Vector2(100,100),0); s.spawn_enemy(Vector2(200,100),26)
	check(Music.key_for_state(s) == "late1","ordinary and rush enemies do not select a boss track")

	# --- Run scene: headless has no music player; the director still follows the state.
	var run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run); await process_frame
	run.set_physics_process(false); run.state.spawning = false; run.state.treasure_next = INF
	check(audio_players(run) == 0 and run.music_player == null and run.audio.is_empty(),"quiet test run opens no audio player")
	run._update_music()
	check(run.music.key == "early1" and run.music.switches == 1,"run starts on early1")
	for frame in 120: run._update_music()
	check(run.music.switches == 1,"per-frame polling does not restart the track")
	run.state.elapsed = 180; e = Boss.begin(run.state,13); run._update_music(); run._update_music()
	check(run.music.key == "boss1" and run.music.switches == 2,"run switches once on boss entrance")
	run._update_hud()
	var visible_markers: Array = run.boss_markers.filter(func(marker: ColorRect) -> bool: return marker.visible)
	check(visible_markers.size() == 1 and is_equal_approx(visible_markers[0].position.x+1.5,run.boss_health.size.x*0.5),"mid boss bar shows one marker at 50%")
	check(marker_contrast(run,visible_markers[0]) > 0.25,"mid boss marker is not drawn in the bar fill colour")
	run.state.paused = true; run._update_music()
	check(run.music.key == "pause" and run.music.switches == 3,"pause changes once to the calm pause track")
	run.state.paused = false; run.state.boss_intro = 0
	Effects.damage(run.state,e,e.hp+1); run.state.tick(0,Vector2.ZERO,run.state.player,false)
	run._update_music(); run._update_hud()
	check(run.music.key == "mid2" and run.music.switches == 4,"resume then boss defeat returns to the sector track")
	check(run.boss_markers.all(func(marker: ColorRect) -> bool: return not marker.visible),"markers hide without a boss")
	run.state.discovered[13] = true; run._show_codex()
	run.panel.book.select_id(13)
	var listing: String = run.panel.book.page_text()
	check(listing.contains("1단계 (100~50%)") and listing.contains("2단계 (50% 이하)"),"codex shows the discovered boss description")
	check(not listing.contains("회전 레이저"),"the other boss description is not on this page")
	run.panel.book.select_id(14)
	check(run.panel.book.page_text().contains("???") and not run.panel.book.page_text().contains("회전 레이저"),"an undiscovered boss stays hidden")
	run._resume()
	run.state.elapsed = run.state.final_due; e = Boss.begin(run.state,14); run._update_music(); run._update_hud()
	visible_markers = run.boss_markers.filter(func(marker: ColorRect) -> bool: return marker.visible)
	check(run.music.key == "boss2" and visible_markers.size() == 1,"final boss: boss2 and one marker per bar")
	check(is_equal_approx(visible_markers[0].position.x+1.5,run.boss_health.size.x*0.5),"final boss marker sits at 50% of the bar")
	check(marker_contrast(run,visible_markers[0]) > 0.25,"final boss marker is not drawn in the bar fill colour")
	run.state.finish(); run._update_music(); run._update_music()
	check(run.music.key == "early1" and run.music.switches == 6,"death returns to early1 once")
	check(audio_players(run) == 0,"still no audio player after the whole sequence")
	run.queue_free(); await process_frame
	print("BOSS_CODEX_MUSIC checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
