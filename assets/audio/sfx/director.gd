extends Node
## Isolated presentation adapter: never changes simulation or saved volume settings.
## Run delegates only SFX here; Music is left untouched.
const Library = preload("res://assets/audio/sfx/library.gd")
const Overrides = preload("res://assets/audio/sfx/library_overrides.gd")
const MIX_BUS := "StellariaSFX"
const MAX_VOICES := 4
const AMBIENCE_ENABLED := false # Human feedback: persistent engine buzz is distracting.
const HEADROOM_DB := -6.0
# Late-game skills used to pile several already-dense renders on top of the
# boss mix.  Keep warning cues readable, but give heavy rewards/skills/boss
# layers their own headroom so the second half does not grow louder by design.
const CUE_GAIN_DB := {
	# Frequently repeated generated cues need extra space below music and major feedback.
	"shoot": -0.5, "flame_shoot": -1.0, "drone": -4.0, "hit_enemy": -4.0, "hurt": -3.0,
	"enemy_single_shot": -5.0, "enemy_rapid_shot": -6.0, "enemy_scatter_shot": -5.5, "pulse_core_shot": -5.0,
	"dash": -3.0, "enemy_dash": -3.0, "rush": -3.0, "teleport": -4.0,
	"mine": -4.0, "wave": -4.0, "gravity_pull": -5.0,
	"shield_hit": -3.5, "shield_break": -3.0, "sniper": -3.0, "laser": -4.0,
	"projectile_curve": -4.0, "crystal_break": -3.5, "card_failure": -3.0,
	"warning_general": -3.0, "warning_lethal": -2.0, "warning_sniper": -7.0,
	"infected_rift_form": -4.0, "infected_emerge": -4.0,
	"chain": -3.0, "freeze": -3.5, "blast": -4.0, "nova": -4.5,
	"singularity": -5.0, "sun": -4.0, "judgment": -4.5, "execute": -3.5,
	"ultimate_orion": -4.0, "ultimate_flare": -4.0, "ultimate_splitter": -4.0,
	"ultimate_titan": -5.0, "ultimate_swift": -4.0, "ultimate_piercer": -4.0,
	"boss": -4.5, "boss_skill": -5.0, "boss_laser": -4.5,
	"boss_phase": -4.0, "boss_defeated": -3.0,
	"levelup": -2.5, "card_rare": -2.5, "upgrade": -2.5, "divine": -3.0,
	"explosion": -3.5, "blackhole_loop": -7.0, "blackhole_collapse": -4.0, "infected_death": -3.0,
	"ship_special": -4.0,
}
const EVENT_MAP := {
	"shoot":"shoot", "flame_shoot":"flame_shoot", "enemy_shoot":"enemy_shoot", "sniper":"sniper", "laser":"laser", "rift_lance":"laser", "life_siphon":"execute",
	"enemy_single_shot":"enemy_single_shot", "enemy_rapid_shot":"enemy_rapid_shot", "enemy_scatter_shot":"enemy_scatter_shot", "pulse_core_shot":"pulse_core_shot",
	"shield_cast":"shield_cast", "shield_break":"shield_break", "hit":"hurt", "kill":"kill", "xp":"xp",
	"rush":"rush", "teleport":"teleport", "explosion":"explosion", "mine":"mine", "wave":"wave",
	"gravity_pull":"blackhole_loop", "blackhole_collapse":"blackhole_collapse", "hatch":"hatch", "parry":"parry",
	"ice_shatter":"crystal_break", "ice_stasis":"freeze", # 스위프트's ice (2026-12-11)
	"warning_general":"warning_general", "warning_lethal":"warning_lethal", "warning_sniper":"warning_sniper", "projectile_curve":"projectile_curve",
	"infected_rift_form":"infected_rift_form", "infected_emerge":"infected_emerge", "infected_death":"infected_death",
	"enemy_dash":"enemy_dash", "disrupt_shot":"orion_disrupt",
	"swift_accel":"ship_special", "splitter_burst":"ship_special",
	"ultimate_orion":"ultimate_orion", "ultimate_flare":"ultimate_flare",
	"ultimate_splitter":"ultimate_splitter", "ultimate_titan":"ultimate_titan",
	"ultimate_swift":"ultimate_swift", "ultimate_piercer":"ultimate_piercer",
	"ultimate_swarm":"ultimate_splitter", "ultimate_lumen":"ultimate_flare", "ultimate_mirror":"ultimate_titan", "ultimate_reaper":"ultimate_piercer", "ultimate_oracle":"ultimate_swift", "ultimate_phantom":"ultimate_splitter", "ultimate_graviton":"ultimate_piercer", "ultimate_spectre":"ultimate_splitter", "ultimate_nova_core":"ultimate_flare", "ultimate_valkyrie":"ultimate_titan", "ultimate_eclipse":"ultimate_piercer", "ultimate_bastion":"ultimate_titan", "ultimate_virus":"ultimate_splitter", "ultimate_chronos":"ultimate_swift", "ultimate_colossus":"ultimate_titan", "ultimate_seraphim":"ultimate_orion", "ultimate_venom":"ultimate_piercer", "ultimate_flasker":"ultimate_flare", # the new ships borrow a cue until they have their own
	"upgrade":"upgrade", "divine":"divine",
	"card_upgrade_success":"divine", "card_upgrade_fail":"shield_hit", "card_upgrade_break":"crystal_break", "card_upgrade_jackpot":"divine", # 등급 상승 (2026-10-28; 대성공 had no sound until P5-03)
	"boss":"boss", "boss_skill":"boss_skill", # (these two had slipped into the comment above and stayed silent)
	"reaper_recall":"ship_special",
	"boss_laser":"boss_laser", "blast":"blast", "boss_phase":"boss_phase", "boss_roar":"boss_phase",
}
const EFFECT_MAP := {
	"chain":"chain", "freeze":"freeze", "blast":"blast", "meteor":"blast", "nova":"nova",
	"singularity":"singularity", "sun":"sun", "judgment":"judgment", "execute":"execute",
	"gravity":"gravity_pull", "buff":"buff", "shard_block":"shield_hit",
	"enemy_explosion":"explosion", "satellite_break":"crystal_break",
	"temporal_warning":"boss_skill", "mine_armed":"boss_skill", "pulse_core":"wave", "ice_nova":"nova",
}
const FEEDBACK_MAP := {
	"hit_enemy":"hit_enemy", "burn":"burn", "shield":"shield_hit", "revive":"revive",
	"combo_safe":"parry", "phase":"phase",
}
var enabled := false
var run_ref: WeakRef
var state: RefCounted
var voices: Array[Dictionary] = []
var last_play := {}
var variants := {}
var played_counts := {} # Bounded by the fixed cue IDs; useful to automated diagnostics.
var links: Array[Dictionary] = []
var last_level := 1
var last_ult_ready := false
var last_drone_timer := 0.0
var last_shots := 0
var last_modal := ""
var last_paused := false
var last_card_key := ""
var flipped := {}
var rare_revealed := {}
var rolling := {}
var death_until := 0.0
var celebration_until := 0.0
var hit_pending := false
var crit_pending := false
var ambient_voice: AudioStreamPlayer
var last_preview := -100.0
var audio_rng := RandomNumberGenerator.new() # Never consume gameplay or global RNG.
var hover_ref: WeakRef
var last_panel_tab := -1
const PANEL_KINDS := ["pause", "codex", "probability", "card_catalog", "panel"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	enabled = DisplayServer.get_name() != "headless" or "--sfx-test" in OS.get_cmdline_user_args()
	if not enabled:
		set_process(false)
		return
	_ensure_buses()
	audio_rng.randomize()
	get_tree().node_added.connect(_node_added)
	_scan(get_tree().root)

func _ensure_buses() -> void:
	for bus_name: String in [MIX_BUS]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var mix_index := AudioServer.get_bus_index(MIX_BUS)
	if AudioServer.get_bus_effect_count(mix_index) == 0:
		var limiter := AudioEffectLimiter.new()
		limiter.threshold_db = -4.0
		limiter.ceiling_db = -2.0
		AudioServer.add_bus_effect(mix_index, limiter)

func _scan(node: Node) -> void:
	_node_added(node)
	for child: Node in node.get_children(): _scan(child)

func _node_added(node: Node) -> void:
	# Children are often configured just after add_child; inspect after their ready.
	_inspect.call_deferred(weakref(node))

func _inspect(ref: WeakRef) -> void:
	var node: Node = ref.get_ref()
	if not is_instance_valid(node): return
	var script: Script = node.get_script()
	if script != null and script.resource_path == "res://scripts/core/run.gd":
		attach_run(node)
	if node is BaseButton and not node.has_meta("stellaria_audio_bound"):
		node.set_meta("stellaria_audio_bound", true)
		node.mouse_entered.connect(_button_hover.bind(weakref(node)))
		node.mouse_exited.connect(_button_exit.bind(weakref(node)))
		node.pressed.connect(_button_press.bind(weakref(node)))

func preview(category: String) -> void:
	# Respect the category being edited; don't play a second default-Hit click.
	if not enabled: return
	if _now() - last_preview < .09: return
	last_preview = _now()
	last_play["ui_click"] = _now()
	var player := AudioStreamPlayer.new()
	var preview_streams: Array = Overrides.CUES.get("ui_click", Library.CUES.ui_click.streams)
	player.stream = preview_streams[0]
	player.bus = MIX_BUS
	player.volume_db = HEADROOM_DB + (_category_db(category) if category != "Master" else 0.0)
	add_child(player)
	# Use the same pool and cleanup path, including mute changes while playing.
	_cleanup()
	if voices.size() >= MAX_VOICES:
		player.queue_free()
		return
	voices.append({"player":player,"key":"ui_click","category":category,"priority":2})
	player.play()

func _button_hover(ref: WeakRef) -> void:
	var button: BaseButton = ref.get_ref()
	if is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled:
		if hover_ref != null and hover_ref.get_ref() == button: return
		hover_ref = ref
		_retrigger_ui("ui_hover")

func _button_exit(ref: WeakRef) -> void:
	if hover_ref != null and hover_ref.get_ref() == ref.get_ref(): hover_ref = null

func _retrigger_ui(key: String) -> void:
	# Each entry crossing responds immediately, but never stacks a hover chorus.
	_cleanup()
	for i in range(voices.size()-1, -1, -1):
		if voices[i].key == key:
			voices[i].player.stop()
			voices[i].player.queue_free()
			voices.remove_at(i)
	if voices.size() >= MAX_VOICES:
		var victim := 0
		for i in voices.size():
			if int(voices[i].priority) < int(voices[victim].priority): victim = i
		voices[victim].player.stop()
		voices[victim].player.queue_free()
		voices.remove_at(victim)
	last_play.erase(key)
	play_cue(key)

func _panel_tab(run: Node) -> int:
	var panel: Variant = run.get("panel")
	return int(panel.tab) if panel != null else -1

func _button_press(ref: WeakRef) -> void:
	var button: BaseButton = ref.get_ref()
	if not is_instance_valid(button) or button.disabled: return
	# Signal callbacks run after the gameplay action. Avoid duplicating its confirmation.
	if _now() - float(last_play.get("upgrade", -100.0)) < .08: return
	if _now() - float(last_play.get("divine", -100.0)) < .08: return
	if state != null and not state.cards.is_empty(): return
	# In-run tabs are observed below, including keyboard changes and same-modal tabs.
	if run_ref != null and run_ref.get_ref() != null and button.get_parent() != null and button.get_parent().name == "PanelTabs": return
	play_cue("ui_click")

func attach_run(run: Node) -> void:
	# TestZone keeps the same node while replacing its RunState whenever a ship
	# or starting upgrade changes. Reconnect when that state object changed.
	if run_ref != null and run_ref.get_ref() == run and state == run.get("state"): return
	detach_run()
	run_ref = weakref(run)
	state = run.get("state")
	if state == null: return
	_connect(state, "event", _on_event)
	_connect(state, "effect", _on_effect)
	_connect(state, "feedback", _on_feedback)
	_connect(state, "damaged", _on_damaged)
	last_level = int(state.level)
	last_ult_ready = bool(state.ult_ready())
	last_drone_timer = float(state.drone_timer)
	last_shots = int(state.shots_fired)
	last_modal = str(run.get("modal_kind"))
	last_panel_tab = _panel_tab(run)
	last_paused = bool(state.paused)
	ambient_voice = AudioStreamPlayer.new()
	ambient_voice.name = "SFXAmbient"
	ambient_voice.stream = Library.CUES.ambient.streams[0]
	ambient_voice.bus = MIX_BUS
	add_child(ambient_voice)
	ambient_voice.finished.connect(ambient_voice.play)
	_update_ambient()
	if AMBIENCE_ENABLED: ambient_voice.play()

func _connect(object: Object, signal_name: String, callback: Callable) -> void:
	if not object.has_signal(signal_name): return
	object.connect(signal_name, callback)
	links.append({"object":object, "signal":signal_name, "callback":callback})

func detach_run() -> void:
	for link: Dictionary in links:
		if is_instance_valid(link.object) and link.object.is_connected(link.signal, link.callback):
			link.object.disconnect(link.signal, link.callback)
	links.clear()
	state = null
	hover_ref = null
	last_panel_tab = -1
	run_ref = null
	stop_all()
	last_play.clear()
	flipped.clear()
	rare_revealed.clear()
	last_card_key = ""
	death_until = 0
	celebration_until = 0
	hit_pending = false
	crit_pending = false
	if is_instance_valid(ambient_voice):
		ambient_voice.stop()
		ambient_voice.queue_free()
	ambient_voice = null

func release_run(run: Node) -> void:
	if run_ref != null and run_ref.get_ref() == run: detach_run()

func _now() -> float:
	return Time.get_ticks_usec() / 1000000.0

func _category_db(bus_name: String) -> float:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0: return 0.0
	if AudioServer.is_bus_mute(index): return -80.0
	return AudioServer.get_bus_volume_db(index)

func play_cue(key: String) -> bool:
	if not enabled: return false
	var cue: Dictionary = {}
	if Library.CUES.has(key):
		cue = Library.CUES[key].duplicate()
		if Overrides.CUES.has(key): cue.streams = Overrides.CUES[key]
	elif Overrides.NEW_CUES.has(key):
		cue = Overrides.NEW_CUES[key].duplicate()
	else:
		return false
	var now := _now()
	if now - float(last_play.get(key, -100.0)) < float(cue.cooldown): return false
	if _category_db(str(cue.bus)) <= -70.0: return false
	if state != null and (bool(state.dying) or bool(state.over)) and int(cue.priority) < 5 and not key.begins_with("ui_"): return false
	_cleanup()
	var same := 0
	var group_count := 0
	var group := str(cue.get("voice_group", ""))
	for voice: Dictionary in voices:
		if voice.key == key: same += 1
		var voice_cue: Dictionary = Library.CUES.get(voice.key, Overrides.NEW_CUES.get(voice.key, {}))
		if not group.is_empty() and str(voice_cue.get("voice_group", "")) == group: group_count += 1
	if same >= int(cue.voices): return false
	if not group.is_empty() and group_count >= int(cue.group_voices): return false
	if voices.size() >= MAX_VOICES:
		var victim := -1
		var priority := int(cue.priority)
		for i in voices.size():
			if int(voices[i].priority) < priority:
				victim = i
				priority = int(voices[i].priority)
		if victim < 0: return false
		voices[victim].player.stop()
		voices[victim].player.queue_free()
		voices.remove_at(victim)
	var player := AudioStreamPlayer.new()
	var variant: int = int(variants.get(key, 0)) % cue.streams.size()
	variants[key] = variant + 1
	player.stream = cue.streams[variant]
	if cue.has("pitch"):
		player.pitch_scale = float(cue.pitch)
	if cue.has("pitch_random"):
		player.pitch_scale *= audio_rng.randf_range(1.0-float(cue.pitch_random), 1.0+float(cue.pitch_random))
	player.bus = MIX_BUS
	var cue_gain := float(CUE_GAIN_DB.get(key, 0.0))
	player.volume_db = HEADROOM_DB + cue_gain + _category_db(str(cue.bus))
	player.name = "SFX_" + key
	add_child(player)
	voices.append({"player":player, "key":key, "category":str(cue.bus), "priority":int(cue.priority), "gain":cue_gain})
	last_play[key] = now
	played_counts[key] = int(played_counts.get(key, 0)) + 1
	player.play()
	return true

func _cleanup() -> void:
	for i in range(voices.size()-1, -1, -1):
		var player: AudioStreamPlayer = voices[i].player
		if not is_instance_valid(player) or not player.playing:
			if is_instance_valid(player): player.queue_free()
			voices.remove_at(i)

func _stop_cue(key: String) -> void:
	for i in range(voices.size() - 1, -1, -1):
		if String(voices[i].key) != key: continue
		voices[i].player.stop()
		voices[i].player.queue_free()
		voices.remove_at(i)

func stop_all() -> void:
	for voice: Dictionary in voices:
		if is_instance_valid(voice.player):
			voice.player.stop()
			voice.player.queue_free()
	voices.clear()

func _on_event(kind: String) -> void:
	if kind == "dash":
		play_cue("dash") # Enemy launches now have their own explicit enemy_dash event.
	elif kind == "ultimate":
		return # Shared event immediately precedes ultimate_<ship>; no duplicate attack.
	elif kind == "boss_defeated":
		celebration_until = _now() + 1.5
		play_cue("boss_defeated")
	elif kind == "kill" and (_now() < death_until or _now() < celebration_until):
		return
	elif EVENT_MAP.has(kind): play_cue(EVENT_MAP[kind])

func _on_feedback(kind: String, _at: Vector2) -> void:
	if kind == "death":
		stop_all()
		death_until = _now() + 3.0
		play_cue("death")
	elif kind == "hit_enemy":
		hit_pending = true # Resolve after damaged signals to avoid a double hit/crit layer.
	elif kind == "phase" and _now() - float(last_play.get("parry", -100.0)) < .05:
		return # Parry emits phase feedback too; one action must not make two sounds.
	elif FEEDBACK_MAP.has(kind): play_cue(FEEDBACK_MAP[kind])

func _on_damaged(_at: Vector2, _amount: float, tag: String, _id: int, _lethal: bool) -> void:
	if tag == "crit": crit_pending = true

func _on_effect(kind: String, _at: Vector2, _to: Vector2, _radius: float) -> void:
	if EFFECT_MAP.has(kind): play_cue(EFFECT_MAP[kind])

func _update_ambient() -> void:
	if not is_instance_valid(ambient_voice): return
	ambient_voice.volume_db = HEADROOM_DB + _category_db("Ambient")
	ambient_voice.stream_paused = not AMBIENCE_ENABLED or state == null or bool(state.paused) or bool(state.over) or bool(state.dying)

func _process(_dt: float) -> void:
	_cleanup()
	for voice: Dictionary in voices:
		voice.player.volume_db = HEADROOM_DB + float(voice.get("gain", 0.0)) + (_category_db(voice.category) if voice.category != "Master" else 0.0)
	if run_ref == null: return
	var run: Node = run_ref.get_ref()
	if not is_instance_valid(run):
		detach_run()
		return
	_update_ambient()
	if state == null: return
	if crit_pending: play_cue("crit")
	elif hit_pending: play_cue("hit_enemy")
	hit_pending = false
	crit_pending = false
	if int(state.level) > last_level: play_cue("levelup")
	last_level = int(state.level)
	var ready_now := bool(state.ult_ready())
	if ready_now and not last_ult_ready: play_cue("ultimate_ready")
	last_ult_ready = ready_now
	# Drone timer resets only on a real volley with a target. No state mutation.
	if float(state.drone_timer) > last_drone_timer and int(state.shots_fired) > last_shots:
		play_cue("drone")
	last_drone_timer = float(state.drone_timer)
	last_shots = int(state.shots_fired)
	var modal := str(run.get("modal_kind"))
	if bool(state.paused) and not last_paused:
		# Do not let sustained shots/lasers hang across a pause or a card draw.
		for voice: Dictionary in voices:
			if voice.category in ["Shot", "Enemy"]: voice.player.stop()
	last_paused = bool(state.paused)
	var panel_tab := _panel_tab(run)
	var tab_changed := modal in PANEL_KINDS and last_modal in PANEL_KINDS and (panel_tab != last_panel_tab or modal != last_modal)
	if tab_changed: _retrigger_ui("ui_click")
	last_panel_tab = panel_tab
	if modal != last_modal:
		if modal == "cards": play_cue("card_deal")
		elif modal == "":
			if last_modal not in ["cards", "levelup"]: play_cue("ui_close")
		elif modal not in ["levelup", "result"] and not tab_changed: play_cue("ui_open")
		last_modal = modal
	_track_cards(run, modal)

func _track_cards(run: Node, modal: String) -> void:
	if modal != "cards":
		flipped.clear()
		rare_revealed.clear()
		rolling.clear()
		last_card_key = ""
		return
	var card_key := str(run.get("card_key"))
	if card_key != last_card_key:
		flipped.clear()
		rare_revealed.clear()
		rolling.clear()
		last_card_key = card_key
	var reveals: Variant = run.get("manual_reveals")
	if not reveals is Array: return
	var age := float(run.get("card_age"))
	var cards: Array = state.cards
	for i in mini(reveals.size(), cards.size()):
		var start := float(reveals[i])
		if start < 0: continue
		var tier := clampi(int(cards[i].get("tier", 0)), 0, 7)
		if tier >= 4 and age < start and not rolling.has(i):
			rolling[i] = true
			play_cue("card_roll")
		# Run already stores the suspense-adjusted future flip timestamp.  This must be a
		# sibling of the roll-start branch: while nested under `age < start` it could never
		# become true, so neither the roll stop nor the actual reveal cues were reached.
		if age >= start and not flipped.has(i):
			flipped[i] = true
			if tier >= 4: _stop_cue("card_roll")
			play_cue("card_reveal_%d" % tier)
		if tier >= 4 and age >= start + .16 and not rare_revealed.has(i):
			rare_revealed[i] = true
			play_cue("card_rare")

func _exit_tree() -> void:
	detach_run()
