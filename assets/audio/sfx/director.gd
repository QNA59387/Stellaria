extends Node
## Isolated presentation adapter: never changes simulation or saved volume settings.
## Run delegates only SFX here; Music is left untouched.
const Library = preload("res://assets/audio/sfx/library.gd")
const MIX_BUS := "StellariaSFX"
const MAX_VOICES := 8
const AMBIENCE_ENABLED := false # Human feedback: persistent engine buzz is distracting.
const HEADROOM_DB := -3.0
const EVENT_MAP := {
	"shoot":"shoot", "enemy_shoot":"enemy_shoot", "sniper":"sniper", "laser":"laser",
	"shield_cast":"shield_cast", "shield_break":"shield_break", "hit":"hurt", "kill":"kill", "xp":"xp",
	"rush":"rush", "teleport":"teleport", "explosion":"explosion", "mine":"mine", "wave":"wave",
	"gravity_pull":"gravity_pull", "hatch":"hatch", "ultimate":"ultimate", "parry":"parry",
	"upgrade":"upgrade", "divine":"divine", "boss":"boss", "boss_skill":"boss_skill",
	"boss_laser":"boss_laser", "blast":"blast", "boss_phase":"boss_phase", "boss_roar":"boss_phase",
}
const EFFECT_MAP := {
	"chain":"chain", "freeze":"freeze", "blast":"blast", "meteor":"blast", "nova":"nova",
	"singularity":"singularity", "sun":"sun", "judgment":"judgment", "execute":"execute",
	"gravity":"gravity_pull", "buff":"buff", "shard_block":"shield_hit",
	"ultimate":"ultimate", "enemy_explosion":"explosion", "satellite_break":"shield_break",
	"temporal_warning":"boss_skill", "mine_armed":"boss_skill", "pulse_core":"wave",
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
var death_until := 0.0
var celebration_until := 0.0
var hit_pending := false
var crit_pending := false
var ambient_voice: AudioStreamPlayer
var last_preview := -100.0
var observed_dash := 0.0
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
	player.stream = Library.CUES.ui_click.streams[0]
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
		# Transparent card hit targets have their own flip/reveal sounds.
		if state != null and not state.cards.is_empty(): return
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
	if run_ref != null and run_ref.get_ref() == run: return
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
	observed_dash = float(state.dash_time)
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
	if not enabled or not Library.CUES.has(key): return false
	var cue: Dictionary = Library.CUES[key]
	var now := _now()
	if now - float(last_play.get(key, -100.0)) < float(cue.cooldown): return false
	if _category_db(str(cue.bus)) <= -70.0: return false
	if state != null and (bool(state.dying) or bool(state.over)) and int(cue.priority) < 5 and not key.begins_with("ui_"): return false
	_cleanup()
	var same := 0
	for voice: Dictionary in voices:
		if voice.key == key: same += 1
	if same >= int(cue.voices): return false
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
	player.bus = MIX_BUS
	player.volume_db = HEADROOM_DB + _category_db(str(cue.bus))
	player.name = "SFX_" + key
	add_child(player)
	voices.append({"player":player, "key":key, "category":str(cue.bus), "priority":int(cue.priority)})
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

func stop_all() -> void:
	for voice: Dictionary in voices:
		if is_instance_valid(voice.player):
			voice.player.stop()
			voice.player.queue_free()
	voices.clear()

func _on_event(kind: String) -> void:
	if kind == "dash":
		var player_dash := state != null and float(state.dash_time) > observed_dash
		if state != null: observed_dash = float(state.dash_time)
		play_cue("dash" if player_dash else "enemy_dash")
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
		voice.player.volume_db = HEADROOM_DB + (_category_db(voice.category) if voice.category != "Master" else 0.0)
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
	observed_dash = float(state.dash_time)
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
		last_card_key = ""
		return
	var card_key := str(run.get("card_key"))
	if card_key != last_card_key:
		flipped.clear()
		rare_revealed.clear()
		last_card_key = card_key
	var reveals: Variant = run.get("manual_reveals")
	if not reveals is Array: return
	var age := float(run.get("card_age"))
	var cards: Array = state.cards
	for i in mini(reveals.size(), cards.size()):
		var start := float(reveals[i])
		if start < 0: continue
		# Run already stores the suspense-adjusted future flip timestamp.
		if age >= start and not flipped.has(i):
			flipped[i] = true
			play_cue("card_flip")
		var tier := clampi(int(cards[i].get("tier", 0)), 0, 7)
		if tier >= 4 and age >= start + .16 and not rare_revealed.has(i):
			rare_revealed[i] = true
			play_cue("card_rare")

func _exit_tree() -> void:
	detach_run()
