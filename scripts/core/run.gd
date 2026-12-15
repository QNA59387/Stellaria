extends Node2D

const State = preload("res://scripts/core/run_state.gd")
const World = preload("res://scripts/combat/world.gd")
const MusicDirector = preload("res://scripts/core/music_director.gd")
const ResultFlow = preload("res://scripts/meta/result_flow.gd")
const Report = preload("res://scripts/meta/report.gd")
const Badges = preload("res://scripts/meta/badges.gd")
const ScoreStore = preload("res://scripts/meta/score_store.gd")
const MetaProfile = preload("res://scripts/meta/meta_profile.gd")
const Info = preload("res://scripts/ui/info_panel.gd")
const PanelView = preload("res://scripts/ui/panel_view.gd")
const Tutorial = preload("res://scripts/ui/tutorial.gd")
const Spotlight = preload("res://scripts/ui/spotlight.gd")
const Visuals = preload("res://scripts/ui/visuals.gd")
const TimerIcon = preload("res://scripts/ui/timer_icon.gd")
const CardText = preload("res://scripts/ui/card_text.gd")
const CardView = preload("res://scripts/ui/card_view.gd")
const AimPoint = preload("res://scripts/ui/aim_point.gd")
const LevelUpFx = preload("res://scripts/ui/levelup_fx.gd")
const TargetModeIcon = preload("res://scripts/ui/target_mode_icon.gd")
const StaminaBar = preload("res://scripts/ui/stamina_bar.gd")
const HudPlate = preload("res://scripts/ui/hud_plate.gd")
const AttributePanel = preload("res://scripts/ui/attribute_panel.gd")
const PerkPanel = preload("res://scripts/ui/perk_panel.gd")
const StartUpgrades = preload("res://scripts/core/start_upgrades.gd")
const PerkPicker = preload("res://scripts/ui/perk_picker.gd")
const CardValue = preload("res://scripts/core/card_value.gd")
const CardRules = preload("res://scripts/core/card_rules.gd")
const BossBar = preload("res://scripts/ui/boss_bar.gd")
const UltimateGauge = preload("res://scripts/ui/ultimate_gauge.gd")
const ChatBox = preload("res://scripts/ui/chat_box.gd")
const BossBanner = preload("res://scripts/ui/boss_banner.gd")
const EdgeAlert = preload("res://scripts/ui/edge_alert.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const Icons = preload("res://scripts/ui/icons.gd")
const ReportStyle = preload("res://scripts/ui/report_style.gd")
const DeathOverlay = preload("res://scripts/ui/death_overlay.gd")
const SegBar = preload("res://scripts/ui/seg_bar.gd")
const XpBar = preload("res://scripts/ui/xp_bar.gd")
const ParryChip = preload("res://scripts/ui/parry_chip.gd")
const VersusMatch = preload("res://scripts/mp/versus_match.gd")
const VersusHud = preload("res://scripts/ui/versus_hud.gd")
const CoopMatch = preload("res://scripts/mp/coop_match.gd")
const CoopHud = preload("res://scripts/ui/coop_hud.gd")
const Economy = preload("res://scripts/meta/economy.gd")
const Workshop = preload("res://scripts/meta/workshop.gd")
var state := State.new()
## 대결 against bots (P11-02): the match and its board; null in an ordinary run. A 대결 is never recorded or ranked.
var versus_match: RefCounted = null
var versus_hud: Control = null
## 협동 with ally bots (P12-01/02): shared multi-pilot match and HUD; null in an ordinary run. Never recorded or ranked.
var coop_match: RefCounted = null
var coop_hud: Control = null
var overlay_style: StyleBoxFlat
var hud: Label
var health: Control
var shield_bar: Control
var experience: Control
var parry_chip: Control
var combo_guard_chip: Label
var pause_button: Button
var light_pause: Control
var fire_button: Button
var assist_button: Button
var target_button: Button
var target_icon: Control
var _xp_fraction := 0.0 # the experience bar as drawn: it climbs, it does not jump
var _xp_level_seen := 1
var boss_status: VBoxContainer
## The bars of the second and third 절단자, made when they are first needed.
var rush_bars: Array[BossBar] = []
var boss_label: Label
var boss_health: ProgressBar
var boss_banner: Control
var ult_gauge: Control
const BOSS_EPITHETS := {13: "거대한 파쇄의 별", 14: "모든 것을 지켜보는 눈", 26: "멈추지 않는 질주"}
var effects_status: Label
var number_font: Font
var health_text: Label
var shield_text: Label
var experience_text: Label
var level_text: Label
var clock_text: Label
var score_text: Label
var combo_text: Label
var combo_bar: ProgressBar
var buff_row: HBoxContainer
var skill_row: HBoxContainer
var buff_icons: Dictionary = {}
var skill_icons: Dictionary = {}
var buff_peaks: Dictionary = {}
var overlay: PanelContainer
var modal_column: VBoxContainer
var modal_kind := ""
const CARD_AUTO_PICK_ENABLED := false # 2026-12-15 user: no auto-pick timeout on card selection
const CARD_AUTO_PICK_TIME := 60.0
const CARD_AUTO_WARNING_TIME := 10.0
var panel := PanelView.new()
var give_up_confirm := false
var sim_speed := 1
var speed_button: Button
var destroy_shield_button: Button
var _chat_box: PanelContainer
var workshop_rules: Dictionary = {}
var _ws_btn_cds: Dictionary = {}
var _ws_btn_nodes: Dictionary = {}
var _ws_periodic_acc: Dictionary = {}
var _ws_banner_lbl: Label
var _ws_banner_t := 0.0
var _build_banner: PanelContainer
var _build_banner_lbl: Label
var _ship_mode_lbl: Label
var stamina_bar: Control
var buff_plate: Control
var health_note: Label
var shield_note: Label
var attribute_panel: Control
var perk_panel: Control
var perk_picker: Control
var last_rusher_id := 0
var _perk_paused := false # the pause the open perk picker holds
## The card advice of the open draw (CardValue.recommend): {best, results}; the card faces read it (2026-10-23).
var card_advice: Dictionary = {}
var skill_plate: Control
var edge_alert: Control
var paused_before_panel := false
# Tutorial run (App.tutorial_mode): no result, no record, no stored discoveries.
var tutorial: RefCounted = null
var spotlight: Control
var tutorial_box: PanelContainer
var tutorial_step: Label
var tutorial_goal: Label
var tutorial_skip_button: Button
var chest_reveal_label: Label
var chest_confirm_button: Button
var audio: Dictionary = {}
var result := ResultFlow.new()
var result_prepared := false
var run_meta_summary: Dictionary = {}
var result_input: LineEdit
var result_message: Label
var music := MusicDirector.new()
var music_player: AudioStreamPlayer
var music_next_player: AudioStreamPlayer
var music_path := ""
var music_pending_path := ""
var music_fading_path := ""
var music_switch_delay := 0.0
var music_fade_age := -1.0
const MUSIC_BPM := 132.0
const MUSIC_BAR_SECONDS := 4.0 * 60.0 / MUSIC_BPM
const MUSIC_CROSSFADE_SECONDS := 1.6
var boss_markers: Array[ColorRect] = []
var death_fade: ColorRect
var death_fx: Control
const TIER_NAMES := ["일반", "희귀", "레어", "에픽", "전설", "신화", "신성", "스페셜"]
# Source main.py card_reveal_age/cards_ready for a special draw: card i starts
# at 0.35 + 0.22 * i and is ready 1.0 s later; picks are refused until then.
const SPECIAL_REVEAL_START := 0.2
const SPECIAL_REVEAL_STEP := 0.12
const SPECIAL_REVEAL_TIME := 0.6
# Source main.py boss bar: phase markers are drawn in a tint lighter than the fill.
const BOSS_MARKER_COLORS := {13:Color8(255,218,150),14:Color8(255,190,220)}
var special_card_age := 0.0
var special_card_key := ""
var special_preview_index := -1
var special_preview_stage := 0
var special_preview_revision := 0
## A special card refused a turn (nothing after its face, 2026-10-30 user): {index, at card_age}; CardView shakes it and flashes red.
var card_denied := {}
var special_hint: Label
var special_buttons: Array[Button] = []
# Source main.py card_reveal_age/cards_ready for a level-up draw: card i starts at
# 0.3 + 0.55 * i and is ready 1.35 s later. On a luck roulette each card is first
# revealed by a click and is ready 1.35 s after its own reveal. Chest draws use the
# select/confirm flow instead.
const CARD_REVEAL_START := 0.25
const CARD_REVEAL_STEP := 0.35
const CARD_REVEAL_TIME := 0.9
var card_age := 0.0
## Card input gate (user request 2026-10-20): a card is chosen only by a fresh press made after the
## draw has been up CARD_GATE_DELAY seconds AND every mouse button and choice key held when it opened
## has been let go. The mouse merely resting on a card, a held fire button, a key repeat or a click
## that opened with the draw never chooses.
const CARD_GATE_DELAY := 0.3
const CARD_GATE_KEYS := ["select_card_1", "select_card_2", "select_card_3", "confirm_action", "ui_accept"]
## True while a mouse button or choice key that was already down when the draw opened is still held.
var card_hold_from_open := false
## The level-up moment before a level draw (LevelUpFx); when the last one ended (real seconds).
var levelup_fx: Node2D
var levelup_last_end := -100.0
var card_key := ""
var manual_reveals: Array[float] = []
var card_replaced_at := {}
var card_hint: Label
var card_buttons: Array[Button] = []

func _ready() -> void:
	var versus_on: bool = not App.versus.is_empty() and not App.tutorial_mode
	var coop_on: bool = not App.coop.is_empty() and not versus_on and not App.tutorial_mode
	var match_seed := randi_range(1, 999999)
	state.setup(App.source_catalog, match_seed if (versus_on or coop_on) else -1) # a 대결 / 협동 uses an explicit seed
	state.upgrade_sound_deferred = true # the lift's result sound plays at the flash (_sound_lift, P5-03)
	state.difficulty_id = App.difficulty
	state.apply_ship(App.selected_ship)
	if not versus_on and not coop_on and not App.tutorial_mode:
		state.apply_meta_mods(App.meta_run_mods(App.selected_ship))
	if not App.custom_rules.is_empty() and not App.tutorial_mode:
		workshop_rules = Workshop.sanitize(App.custom_rules)
		Workshop.apply_to_state(state, workshop_rules)
	# The starting upgrade picked before this sortie (this run only; App.start_upgrade is cleared on the ship screen).
	if StartUpgrades.find(App.start_upgrade).is_empty() == false and StartUpgrades.of(App.selected_ship).any(func(u: Dictionary) -> bool: return String(u.id) == App.start_upgrade): state.start_upgrade = App.start_upgrade
	if versus_on or coop_on: state.start_upgrade = "" # every pilot starts alike in 대결 / 협동 (bots have no start upgrade)
	state.stamina = state.max_stamina() # a start upgrade may add a dash cell
	if App.tutorial_mode:
		tutorial = Tutorial.new()
		tutorial.start(state)
	# Pause codex shows ALL-TIME discovered meteors (merged with this run's discoveries).
	panel.setup(state, App.source_catalog, App.discovered, true)
	panel.tab_selected.connect(_show_panel)
	panel.resume_requested.connect(_resume)
	panel.give_up_requested.connect(_ask_give_up)
	panel.pause_requested.connect(_pause_from_panel)
	var world := World.new()
	world.name = "World"
	add_child(world)
	world.bind(state)
	# The pointer on its own top layer, above the HUD and every panel (source: drawn last in every state).
	var pointer_layer := CanvasLayer.new()
	pointer_layer.name = "PointerLayer"
	pointer_layer.layer = 120
	add_child(pointer_layer)
	var aim_point := AimPoint.new()
	aim_point.name = "AimPoint"
	aim_point.run = self
	pointer_layer.add_child(aim_point)
	# The level-up moment plays over the HUD, before the cards are dealt.
	var celebration_layer := CanvasLayer.new()
	celebration_layer.name = "LevelUpLayer"
	celebration_layer.layer = 2
	add_child(celebration_layer)
	levelup_fx = LevelUpFx.new()
	levelup_fx.name = "LevelUpFx"
	levelup_fx.visible = false
	celebration_layer.add_child(levelup_fx)
	_build_ui()
	state.cards_requested.connect(_on_cards_requested)
	state.event.connect(func(kind: String) -> void:
		if kind == "shield_break" and edge_alert != null: edge_alert.notify_break()
		_boss_cards(kind)
		if not workshop_rules.is_empty(): _on_workshop_event(kind))
	state.finished.connect(_show_result)
	state.revive_offered.connect(_show_revive_prompt)
	if versus_on: _start_versus(match_seed)
	elif coop_on: _start_coop(match_seed)
	state.allow_continue_prompt = (tutorial == null and versus_match == null and coop_match == null and DisplayServer.get_name() != "headless")
	_build_audio()
	_update_hud()
	if versus_on or coop_on: App.ask_start_upgrade = false
	if tutorial == null and App.ask_start_upgrade:
		App.ask_start_upgrade = false
		_open_start_upgrades()

## The starting upgrade, chosen on the run screen before the first moment of play (user request 2026-10-23): the run waits paused.
var start_picker: Control
func _open_start_upgrades() -> void:
	if StartUpgrades.of(state.ship_id).is_empty(): return
	state.paused = true
	start_picker = load("res://scripts/ui/start_upgrade_picker.gd").new()
	start_picker.name = "StartUpgradePicker"
	start_picker.allow_back = false
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	layer.add_child(start_picker)
	start_picker.chosen.connect(func(id: String) -> void:
		state.start_upgrade = id
		App.start_upgrade = id
		state.stamina = state.max_stamina() # a start upgrade may add a dash cell
		state.paused = false
		layer.queue_free()
		start_picker = null)
	var ship: Dictionary = State.Ships.by_id(state.ship_id)
	var lv := 99 if App.unlock_all_ships else App.ship_level(state.ship_id)
	start_picker.open(state.ship_id, String(ship.get("name", state.ship_id)), lv)

## Title cards for the boss fights: arrival, phase change, defeat.
func _extra_rush_bar(index: int) -> BossBar:
	while rush_bars.size() <= index:
		var bar := BossBar.new()
		bar.name = "RushBar%d" % (rush_bars.size() + 2)
		bar.custom_minimum_size.y = 64
		boss_status.add_child(bar)
		rush_bars.append(bar)
	return rush_bars[index]

func _boss_cards(kind: String) -> void:
	if boss_banner == null: return
	if kind == "boss":
		var boss: Dictionary = State.BossFlow.current(state)
		if boss.is_empty(): return
		var id := int(boss.kind)
		boss_banner.play_intro(String(App.source_catalog.meteors[id].name), String(BOSS_EPITHETS.get(id, "")), State.BossFlow.COLORS[id])
	elif kind == "boss_phase":
		var boss: Dictionary = State.BossFlow.current(state)
		if boss.is_empty(): return
		boss_banner.play_phase(String(App.source_catalog.meteors[int(boss.kind)].name), "PHASE %s" % ["I", "II", "III", "IV"][clampi(int(boss.phase) - 1, 0, 3)], State.BossFlow.COLORS[int(boss.kind)])
	elif kind == "rush_arrive":
		boss_banner.play_intro("차원 추격자", "", Color(1.0, 0.30, 0.78)) # arrives like a boss (2026-10-24)
	elif kind == "rift_start" and not state.rift.is_empty():
		var rift: Dictionary = State.Rifts.TABLE[String(state.rift.id)]
		boss_banner.play_rift("균열 · " + String(rift.name), String(rift.line), rift.colour)
	elif kind == "zone_change":
		var zone: Dictionary = State.Rifts.zone(state)
		boss_banner.play_rift("구역 · " + String(zone.name), "", zone.colour)
	elif kind == "boss_defeated" and state.last_boss_kind >= 0:
		boss_banner.play_felled(String(App.source_catalog.meteors[state.last_boss_kind].name), State.BossFlow.COLORS[state.last_boss_kind])

func _build_audio() -> void:
	if DisplayServer.get_name() == "headless":
		return
	# SFX owns its bounded pool and state hooks; do not create duplicate legacy players.
	get_node("/root/StellariaAudio").attach_run(self)
	# Two synchronized players allow a phase track to enter on the next bar
	# while the old movement leaves through an equal-power crossfade.
	music_player = AudioStreamPlayer.new()
	music_player.name = "Music"
	music_player.volume_db = linear_to_db(MusicDirector.VOLUME)
	music_player.bus = "Music"
	add_child(music_player)
	music_next_player = AudioStreamPlayer.new()
	music_next_player.name = "MusicNext"
	music_next_player.volume_db = -80.0
	music_next_player.bus = "Music"
	add_child(music_next_player)
	if not music.key.is_empty(): _play_music()
	# 플레어's flame (2026-10-28 user: the per-tick cue broke up and was loud): one quiet seamless loop while the flame burns.
	if ResourceLoader.exists(FLAME_LOOP_PATH):
		var source: AudioStream = load(FLAME_LOOP_PATH)
		if source is AudioStreamWAV:
			var wav := source.duplicate() as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
			source = wav
		flame_loop = AudioStreamPlayer.new()
		flame_loop.name = "FlameLoop"
		flame_loop.stream = source
		flame_loop.bus = "Shot" if AudioServer.get_bus_index("Shot") >= 0 else "Master"
		flame_loop.volume_db = -80.0
		add_child(flame_loop)

const FLAME_LOOP_PATH := "res://assets/audio/sfx/09_generated_light/flame_loop_01.wav"
const FLAME_LOOP_DB := -17.0
var flame_loop: AudioStreamPlayer

## Fades the flame loop in while the flame burns (and the game runs), out otherwise.
func _step_flame_loop(dt: float) -> void:
	if flame_loop == null or not is_instance_valid(flame_loop): return
	var on: bool = state.flame_on and not get_tree().paused and modal_kind == ""
	var level := db_to_linear(flame_loop.volume_db)
	level = move_toward(level, db_to_linear(FLAME_LOOP_DB) if on else 0.0, dt * (4.0 if on else 3.0) * db_to_linear(FLAME_LOOP_DB))
	flame_loop.volume_db = linear_to_db(maxf(level, 0.00001))
	if level > 0.0005 and not flame_loop.playing: flame_loop.play()
	elif level <= 0.0005 and flame_loop.playing: flame_loop.stop()

func _update_music(dt := 0.0) -> void:
	_step_flame_loop(dt)
	# Polled every frame like source on_update; request() is true only on a real change.
	if music.request(MusicDirector.key_for_state(state)): _play_music()
	_step_music_transition(dt)

func _play_music() -> void:
	if not is_instance_valid(music_player): return # Headless tests: selection only, no audio.
	var path := MusicDirector.stream_path(music.key)
	# Sector keys may change while resolving to the same authored normal track.
	# Keep its playhead instead of restarting it every minute.
	if path == music_path:
		# Resuming during the pause crossfade returns to the still-playing source
		# instead of allowing the stale pause destination to finish afterwards.
		if not music_pending_path.is_empty() or music_fade_age >= 0.0:
			music_pending_path = ""
			music_fading_path = ""
			music_switch_delay = 0.0
			music_fade_age = -1.0
			if is_instance_valid(music_next_player):
				music_next_player.stop()
				music_next_player.stream = null
			music_player.volume_db = _music_volume(1.0, music_path)
		return
	if path == music_pending_path or path == music_fading_path: return
	if music_path.is_empty() or not music_player.playing:
		music_player.stream = _looping_music_stream(path)
		music_path = path
		if music_player.stream != null: music_player.play()
		return
	music_pending_path = path
	var within_bar := fposmod(music_player.get_playback_position(), MUSIC_BAR_SECONDS)
	music_switch_delay = MUSIC_BAR_SECONDS - within_bar
	# ESC feedback must be immediate; boss phase changes retain bar alignment.
	if music.key == "pause": music_switch_delay = 0.0
	if music_switch_delay < 0.06 or music_switch_delay > MUSIC_BAR_SECONDS - 0.06:
		music_switch_delay = 0.0

func _looping_music_stream(path: String) -> AudioStream:
	if not ResourceLoader.exists(path): return null
	var stream: AudioStream = load(path)
	if stream is AudioStreamWAV:
		var wav := stream.duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
		stream = wav
	return stream

func _music_volume(factor: float, path: String = music_path) -> float:
	if factor <= 0.0001: return -80.0
	return linear_to_db(MusicDirector.VOLUME * MusicDirector.path_gain(path) * factor) + State.BossFx.music_duck_db(state)

func _step_music_transition(dt: float) -> void:
	if not is_instance_valid(music_player): return
	if not music_pending_path.is_empty() and music_fade_age < 0.0:
		music_switch_delay -= dt
		if music_switch_delay <= 0.0:
			music_next_player.stream = _looping_music_stream(music_pending_path)
			if music_next_player.stream != null:
				music_fading_path = music_pending_path
				music_pending_path = ""
				music_next_player.volume_db = -80.0
				music_next_player.play()
				music_fade_age = 0.0
			else:
				music_pending_path = ""
	if music_fade_age >= 0.0:
		music_fade_age += dt
		var u := clampf(music_fade_age / MUSIC_CROSSFADE_SECONDS, 0.0, 1.0)
		# Equal-power curves avoid the audible dip of two linear fades.
		music_player.volume_db = _music_volume(cos(u * PI * 0.5), music_path)
		music_next_player.volume_db = _music_volume(sin(u * PI * 0.5), music_fading_path)
		if u >= 1.0:
			music_player.stop()
			music_player.stream = null
			var old_player := music_player
			music_player = music_next_player
			music_next_player = old_player
			music_path = music_fading_path
			music_fading_path = ""
			music_fade_age = -1.0
	else:
		music_player.volume_db = _music_volume(1.0)

func _release_audio() -> void:
	var sound := get_node_or_null("/root/StellariaAudio")
	if sound != null: sound.release_run(self)
	if is_instance_valid(music_player):
		music_player.stop()
		music_player.stream = null
	if is_instance_valid(music_next_player):
		music_next_player.stop()
		music_next_player.stream = null
	for player: AudioStreamPlayer in audio.values():
		player.stop()
		player.stream = null
	audio.clear()

func _exit_tree() -> void:
	_release_audio()
	if is_inside_tree(): get_viewport().canvas_transform = Transform2D.IDENTITY # the camera belongs to the run

var _perf_sections: Dictionary = {}

func _perf_accumulate(key: String, since: int) -> void:
	if since <= 0: return
	_perf_sections[key] = float(_perf_sections.get(key, 0.0)) + float(Time.get_ticks_usec() - since)

func drain_perf_sections() -> Dictionary:
	var result := _perf_sections
	_perf_sections = {}
	return result

## The final boss fell on this run: the next difficulty opens once (Difficulty.unlocks_after; tutorials and trials do not count).
var _difficulty_opened := false
var _score_opened := false

func _physics_process(dt: float) -> void:
	if not _difficulty_opened and state != null and state.final_boss_defeated_at >= 0.0 and tutorial == null and versus_match == null and coop_match == null:
		_difficulty_opened = true
		App.unlock_difficulty(State.Difficulty.unlocks_after(String(state.difficulty_id)))
	# 불가능 opens the moment the score passes 1,000,000 on 어려움 (kept even if the run is lost afterwards).
	if not _score_opened and state != null and tutorial == null and versus_match == null and coop_match == null:
		var by_score: String = State.Difficulty.unlocks_by_score(String(state.difficulty_id), int(state.score))
		if by_score != "":
			_score_opened = true
			App.unlock_difficulty(by_score)
	var perf_active: bool = App.perf_record or App.show_fps or App.fps_mode == "advanced"
	var run_from := Time.get_ticks_usec() if perf_active else 0
	_step_xp(dt)
	_update_camera(dt)
	if modal_kind == "levelup" and levelup_fx.step(dt):
		levelup_last_end = Time.get_ticks_msec() * 0.001
		modal_kind = ""
		if not state.cards.is_empty() and not state.over: _show_cards()
	# Reveal clocks stand still while the pause panel covers the cards.
	if modal_kind != "cards" or state.cards.is_empty(): _card_warn_edge(false, 0.0)
	if modal_kind != "cards": pass
	elif not state.cards.is_empty() and modal_kind == "cards":
		card_age += dt # the special draw plays like the ordinary one
		_sound_lift(false)
		if card_hold_from_open and not _choice_input_held(): card_hold_from_open = false
		if CARD_AUTO_PICK_ENABLED:
			var left := maxf(0.0, CARD_AUTO_PICK_TIME - card_age)
			var warn_now: bool = left <= CARD_AUTO_WARNING_TIME and not state.special_draw and not state.chest_choices
			if warn_now and not card_warned:
				card_warned = true
				var sound := get_node_or_null("/root/StellariaAudio")
				if sound != null: sound.play_cue("warning_general")
			_card_warn_edge(warn_now, left)
			if card_hint != null and left <= CARD_AUTO_WARNING_TIME and not state.special_draw:
				card_hint.text = "⚠  자동 선택까지 %.0f초  ·  카드를 선택하세요" % ceil(left)
				card_hint.add_theme_color_override("font_color", Color(1.0, 0.72, 0.24) if left > 3.0 else Color(1.0, 0.28, 0.24))
				card_hint.add_theme_color_override("font_outline_color", Color(0.05, 0.01, 0.01, 0.95))
				card_hint.add_theme_constant_override("outline_size", 6)
			if card_age >= CARD_AUTO_PICK_TIME and not state.chest_choices and not state.special_draw:
				reveal_all_cards()
				for i in state.cards.size():
					if _card_pickable(i):
						_select_card(i)
						break
		else:
			_card_warn_edge(false, 0.0)
	_update_music(dt)
	_perf_accumulate("run_pre", run_from)
	if coop_hud != null: coop_hud.step(dt)
	var logic_from := Time.get_ticks_usec()
	var steps := _active_sim_speed()
	var typing := _chat_box != null and bool(_chat_box.call("is_typing"))
	var build_active: bool = state.ship_module != null and state.ship_module.is_build_mode()
	var is_mp: bool = coop_match != null or versus_match != null
	var sim_dt: float = dt * (state.ship_module.build_time_scale(is_mp) if state.ship_module != null else 1.0)
	var move_vec := Vector2.ZERO if typing else Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var aim_pos := get_global_mouse_position()
	var is_firing := false if (typing or (build_active and state.fire_mode == "manual")) else _firing()
	if not typing and not state.over and not state.paused and modal_kind in ["", "levelup"] and Input.is_action_pressed("parry") and state.ship_module != null:
		state.ship_module.ship_action_held(aim_pos)
	for _s in steps:
		state.advance_frame(sim_dt, move_vec, aim_pos, is_firing)
		if state.paused or state.over or state.dying or not state.cards.is_empty(): break
	state.logic_usec += Time.get_ticks_usec() - logic_from # the game logic's own time, for the frame counter and 성능 기록
	var tutorial_from := Time.get_ticks_usec() if perf_active else 0
	if tutorial != null:
		tutorial.update(dt)
		_update_tutorial()
	_perf_accumulate("tutorial_update", tutorial_from)
	if versus_hud != null: versus_hud.step(dt)
	if not workshop_rules.is_empty(): _step_workshop(dt)
	var hud_from := Time.get_ticks_usec() if perf_active else 0
	_update_hud()
	_perf_accumulate("hud_update", hud_from)
	_perf_accumulate("run_physics", run_from)

func _input(event: InputEvent) -> void:
	# The report's and the panel's buttons hold keyboard focus, so TAB and the arrows would move
	# that focus (and a following ENTER would press another button) instead of switching the tab.
	if event.is_echo(): return
	if get_viewport().gui_get_focus_owner() is LineEdit: return # typing in the codex search: the arrows move the cursor there
	var step := 0
	if event.is_action_pressed("ui_left"): step = -1
	elif event.is_action_pressed("switch_report") or event.is_action_pressed("ui_right"): step = 1
	if step == 0: return
	if modal_kind == "result" and result.page == "stats": _result_switch_tab()
	elif not state.over and state.paused and not give_up_confirm and PanelView.is_panel(modal_kind): _show_panel(panel.next_tab(step))
	else: return
	get_viewport().set_input_as_handled()

## The camera (the viewport's canvas transform; the HUD, pointer and backdrop layers are not moved):
## the whole field in view (zoomed out 1.5x on the evolved final boss's wide field), and during the
## evolution a push in on the boss, a hold while it bursts, then the pull back out (user request 2026-10-21).
var cam_zoom := 1.0
var cam_centre := Vector2(640, 360)
var boss_camera_was_dying := false
var boss_camera_return := 0.0

func _update_camera(dt: float) -> void:
	var field: Rect2 = state.field
	var zoom := State.SCREEN.size.x / field.size.x
	var centre := field.get_center()
	var boss: Dictionary = State.BossFlow.current(state)
	var dying_now := not state.boss_dying.is_empty()
	if boss_camera_was_dying and not dying_now: boss_camera_return = 1.2
	boss_camera_was_dying = dying_now
	if dying_now:
		# The death (2026-10-24): the view closes in on the body as it whitens, and lets go when it bursts.
		var u_die: float = clampf(float(state.boss_dying.t) / State.BossFlow.DEATH_BODY, 0.0, 1.0)
		var follow_die := 1.0 - exp(-3.0 * dt)
		cam_zoom = lerpf(cam_zoom, zoom * (1.0 + 0.35 * smoothstep(0.0, 1.0, u_die)), follow_die)
		cam_centre = cam_centre.lerp(centre.lerp(Vector2(state.boss_dying.pos), 0.6 * u_die), follow_die)
	elif not boss.is_empty() and float(boss.get("evolve", 0.0)) > 0.0:
		# 2026-10-23 (user request: the boss grew huge and covered the screen): the view pulls out to the wide field first, before
		# the body grows, and stays out.
		var t := 1.0 - float(boss.evolve) / State.BossFlow.EVOLVE_TIME
		var u := smoothstep(0.0, 1.0, t / 0.28)
		cam_zoom = lerpf(1.0, zoom, u); cam_centre = Vector2(640, 360).lerp(centre, u)
	elif boss_camera_return > 0.0:
		# Once the centred death burst is over, settle on the ship before releasing the cinematic camera.
		boss_camera_return = maxf(0.0, boss_camera_return-dt)
		var follow_ship := 1.0-exp(-5.5*dt)
		cam_zoom = lerpf(cam_zoom, zoom, follow_ship)
		cam_centre = cam_centre.lerp(Vector2(state.player), follow_ship)
	else:
		var follow := 1.0 - exp(-4.0 * dt)
		cam_zoom = lerpf(cam_zoom, zoom, follow); cam_centre = cam_centre.lerp(centre, follow)
		if absf(cam_zoom - zoom) < 0.001: cam_zoom = zoom
	get_viewport().canvas_transform = Transform2D(0.0, Vector2(cam_zoom, cam_zoom), 0.0, Vector2(640, 360) - cam_centre * cam_zoom)

## A draw was requested. A level draw (not a chest or a boss's special draw) first plays the level-up
## moment when the frame loop is running (play); the cards are dealt when it ends. Draws queued
## right behind each other get the short version. Without the loop (tests) the cards come at once.
func _on_cards_requested() -> void:
	var level_draw: bool = not state.chest_choices and not state.wish_reward_active
	# Another level-up right behind a pick (the cards panel is still up): the next cards come at once, no celebration and no
	# moment of live game in between (user request 2026-10-23: the gap drew the eye to the field).
	if level_draw and modal_kind == "cards":
		_show_cards()
		return
	if level_draw and is_physics_processing() and not state.over and modal_kind == "":
		overlay.hide()
		modal_kind = "levelup"
		var quick: bool = Time.get_ticks_msec() * 0.001 - levelup_last_end < LevelUpFx.CHAIN
		var world_node: Node2D = get_node_or_null("World")
		levelup_fx.play(get_viewport().canvas_transform * ((world_node.position if world_node != null else Vector2.ZERO) + state.player), state.level, quick)
		state.draw_hold = levelup_fx.total # the fight goes on while it plays
		return
	_show_cards()

func _unhandled_input(event: InputEvent) -> void:
	if _chat_box != null and bool(_chat_box.call("is_typing")): return
	# 교체 by key (user 2026-10-29): R rerolls the level-up card under the mouse while rerolls are left.
	if event.is_action_pressed("card_reroll") and not event.is_echo() and modal_kind == "cards" and _is_basic_draw() and not _real_chest() and not state.perk_draw and state.stat("special_reroll") > 0.0 and state.level_rerolls_left > 0:
		var under := _card_under_mouse()
		if under >= 0:
			get_viewport().set_input_as_handled()
			if _needs_reveal(under): manual_reveals[under] = _turned_time()
			_reroll_level_card(under)
			return
	if tutorial != null and tutorial.done and event.is_action_pressed("confirm_action") and not event.is_echo():
		# Marked first: the scene is replaced at once.
		get_viewport().set_input_as_handled()
		_leave_tutorial(true)
		return
	if state.dying: return # Input is locked until the result screen.
	if state.over:
		# Result screen keys (source main.py state 'result'). A focused text field takes ENTER itself.
		if modal_kind != "result" or event.is_echo(): return
		if event.is_action_pressed("confirm_action"):
			# Marked first: returning to the menu takes this scene out of the tree at once.
			get_viewport().set_input_as_handled()
			_result_action()
		elif result.page == "stats" and (event.is_action_pressed("switch_report") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
			_result_switch_tab()
			get_viewport().set_input_as_handled()
		return
	if give_up_confirm:
		if event.is_echo(): return
		var confirm: bool = event.is_action_pressed("give_up") or event.is_action_pressed("confirm_action")
		if not confirm and not event.is_action_pressed("pause_codex"): return
		# Marked first: giving up a tutorial replaces the scene at once.
		get_viewport().set_input_as_handled()
		if confirm: _confirm_give_up()
		else: _show_panel(Info.PAUSE)
		return
	if modal_kind == "light_pause":
		# The light pause: its key or ENTER goes on, ESC opens the full panel, nothing else reaches the game.
		if event.is_echo(): return
		if event.is_action_pressed("light_pause") or event.is_action_pressed("confirm_action"): _end_light_pause()
		elif event.is_action_pressed("pause_codex"):
			_end_light_pause()
			_show_pause()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("light_pause") and not event.is_echo() and modal_kind == "" and not state.over:
		_show_light_pause()
		get_viewport().set_input_as_handled()
		return
	if PanelView.is_panel(modal_kind) and modal_kind == "pause" and not event.is_echo() and event.is_action_pressed("light_pause"):
		_pause_from_panel() # P on the ESC panel: its 일시 정지 button
		get_viewport().set_input_as_handled()
		return
	if modal_kind == "light_pause" and not event.is_echo() and event.is_action_pressed("give_up"):
		_end_light_pause()
		_show_pause()
		_ask_give_up()
		get_viewport().set_input_as_handled()
		return
	if state.paused and PanelView.is_panel(modal_kind) and not event.is_echo() and (event.is_action_pressed("give_up") or event.is_action_pressed("confirm_action")):
		# Source pause keys: Q asks to give up, ENTER closes like ESC.
		if event.is_action_pressed("give_up"): _ask_give_up()
		else: _resume()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause_codex") and not event.is_echo() and not state.over:
		if modal_kind == "" and not state.paused and state.ship_module != null and state.ship_module.cancel_build_mode():
			get_viewport().set_input_as_handled()
			return
		# Source: ESC opens the panel during play, also over a card or chest choice.
		if PanelView.is_panel(modal_kind): _resume()
		else: _show_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("probability") and not event.is_echo():
		_show_probability()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("help") and not event.is_echo():
		_show_codex()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("attribute") and not event.is_echo() and modal_kind == "" and not state.over and tutorial == null:
		attribute_panel.toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("perk_panel") and not event.is_echo() and modal_kind == "" and not state.over and tutorial == null:
		perk_panel.toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("perk_select") and not event.is_echo() and modal_kind == "" and not state.over and tutorial == null:
		perk_picker.toggle()
		get_viewport().set_input_as_handled()
	elif perk_picker != null and perk_picker.open and modal_kind == "" and (event.is_action_pressed("select_card_1") or event.is_action_pressed("select_card_2")) and not event.is_echo():
		perk_picker.take_key(0 if event.is_action_pressed("select_card_1") else 1)
		get_viewport().set_input_as_handled()
	elif PanelView.is_panel(modal_kind):
		return
	elif not state.cards.is_empty() and modal_kind == "cards":
		for i in mini(4, state.cards.size()):
			var act := "select_card_%d" % (i + 1)
			var pressed_4: bool = (i == 3 and event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_4 or event.keycode == KEY_KP_4))
			if ((InputMap.has_action(act) and event.is_action_pressed(act)) or pressed_4) and not event.is_echo():
				_select_card(i)
				get_viewport().set_input_as_handled()
				break
	elif not state.over and not state.paused and modal_kind == "" and event.is_action_pressed("give_up") and not event.is_echo() and _give_up_key_distinct_from_dash():
		_show_pause()
		_ask_give_up()
		get_viewport().set_input_as_handled()
	elif not state.over and not state.paused and modal_kind in ["", "levelup"] and event.is_action_pressed("dash") and not event.is_echo():
		state.try_dash(Input.get_vector("move_left", "move_right", "move_up", "move_down"), get_global_mouse_position())
		get_viewport().set_input_as_handled()
	elif not state.over and not state.paused and modal_kind in ["", "levelup"] and event.is_action_pressed("ultimate") and not event.is_echo():
		state.try_ultimate()
		get_viewport().set_input_as_handled()
	elif not state.over and not state.paused and modal_kind in ["", "levelup"] and state.ship_module != null and event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var dir := 1 if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_UP else -1
		if state.ship_module.on_mouse_wheel(dir):
			get_viewport().set_input_as_handled()
	elif not state.over and not state.paused and modal_kind in ["", "levelup"] and state.ship_module != null and event is InputEventKey and (event as InputEventKey).pressed and not event.is_echo() and (event as InputEventKey).keycode == KEY_V:
		if state.ship_module.on_mouse_wheel(1):
			get_viewport().set_input_as_handled()
	elif not state.over and not state.paused and modal_kind in ["", "levelup"] and event.is_action_pressed("parry") and not event.is_echo() and state.ship_module != null and state.ship_module.ship_action(get_global_mouse_position()):
		get_viewport().set_input_as_handled() # the ship's own button (리퍼: the scythes come back)
	elif not state.over and not state.paused and modal_kind in ["", "levelup"] and event.is_action_pressed("move_to_pointer") and not event.is_echo() and state.ship_module != null and state.ship_module.field_click(get_global_mouse_position()):
		get_viewport().set_input_as_handled() # a left click the ship takes (리퍼's ultimate throws an execution scythe there)
	elif not state.over and not state.paused and modal_kind in ["", "levelup"] and event.is_action_pressed("parry") and not event.is_echo() and State.Parry.available(state):
		state.try_parry() # 스위프트 빙결 반사탄 (right click)
		get_viewport().set_input_as_handled()
	elif not state.over and not state.paused and state.fire_mode != "manual" and event.is_action_pressed("move_to_pointer"):
		var bounds: Rect2 = state.player_bounds()
		state.destination = get_global_mouse_position().clamp(bounds.position, bounds.end)
		get_viewport().set_input_as_handled()

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ui_theme := Theme.new()
	ui_theme.default_font = Fonts.ui()
	ui_theme.default_font_size = 19
	ui_theme.set_font("font", "Button", Fonts.button())
	root.theme = ui_theme
	layer.add_child(root)
	edge_alert = EdgeAlert.new()
	edge_alert.name = "EdgeAlert"
	edge_alert.run = self
	root.add_child(edge_alert)
	number_font = Visuals.number_font(ui_theme.default_font)
	# Kept for scripts that read the plain status line; the visible HUD is built below.
	hud = Label.new()
	hud.hide()
	root.add_child(hud)
	# Top left: health and shield bars with their values inside.
	_plate(root, Vector2(380, 596), Vector2(520, 90), 18.0)
	var vitals := VBoxContainer.new()
	vitals.name = "Vitals"
	vitals.position = Vector2(398, 608)
	vitals.add_theme_constant_override("separation", 6)
	vitals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vitals)
	health = _vital(vitals, "plus", Color("ff4d6d"), Vector2(458, 22))
	health_text = health.get_child(0)
	shield_bar = _vital(vitals, "shield", Color("35c9f5"), Vector2(458, 18))
	shield_text = shield_bar.get_child(0)
	health_note = _bar_note(health)
	shield_note = _bar_note(shield_bar)
	stamina_bar = StaminaBar.new()
	stamina_bar.name = "Stamina"
	stamina_bar.custom_minimum_size = Vector2(458, 12)
	stamina_bar.size_flags_horizontal = Control.SIZE_SHRINK_END
	vitals.add_child(stamina_bar)
	# Active buffs under the bars: icons with a clock sweep, details on hover.
	buff_plate = _plate(root, Vector2(14, 12), Vector2(330, 66), 12.0)
	buff_plate.hide()
	buff_row = HBoxContainer.new()
	buff_row.name = "BuffIcons"
	buff_row.position = Vector2(26, 22)
	buff_row.add_theme_constant_override("separation", 6)
	buff_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(buff_row)
	# Top centre: level, clock and the experience bar.
	var middle := VBoxContainer.new()
	middle.name = "Progress"
	middle.z_index = 5 # the clock stays above the final boss bar's spikes and wings (2026-10-30 user: they hid it)
	middle.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	middle.grow_horizontal = Control.GROW_DIRECTION_BOTH
	middle.offset_top = 16
	middle.custom_minimum_size.x = 160
	middle.add_theme_constant_override("separation", 0)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(middle)
	level_text = _hud_text(middle, 19, Color("7fe9ff"), HORIZONTAL_ALIGNMENT_CENTER)
	clock_text = _hud_text(middle, 24, Color("f2f7ff"), HORIZONTAL_ALIGNMENT_CENTER)
	level_text.hide() # the level is written on the experience bar now
	experience = XpBar.new()
	experience.name = "ExperienceBar"
	experience.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	experience.offset_top = -35
	experience.offset_bottom = 0
	root.add_child(experience)
	experience_text = experience.get_child(0)
	# Top right: score, kills and the combo with its timer.
	_plate(root, Vector2(1000, 8), Vector2(266, 74), 14.0)
	var tally := VBoxContainer.new()
	tally.name = "Tally"
	tally.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tally.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tally.offset_top = 14
	tally.offset_right = -30
	tally.custom_minimum_size.x = 230
	tally.add_theme_constant_override("separation", 0)
	tally.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tally)
	score_text = _hud_text(tally, 21, Color("f2f7ff"), HORIZONTAL_ALIGNMENT_RIGHT)
	combo_text = _hud_text(tally, 18, Color("7fe9ff"), HORIZONTAL_ALIGNMENT_RIGHT)
	combo_bar = ProgressBar.new()
	combo_bar.name = "ComboTimer"
	combo_bar.show_percentage = false
	combo_bar.max_value = 2.5
	combo_bar.custom_minimum_size = Vector2(150, 5)
	combo_bar.size_flags_horizontal = Control.SIZE_SHRINK_END
	combo_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combo_bar.add_theme_stylebox_override("background", _bar_style(Color(0.05, 0.09, 0.18, 0.8), Color(0, 0, 0, 0), 3))
	combo_bar.add_theme_stylebox_override("fill", _bar_style(Color("7fe9ff"), Color(0, 0, 0, 0), 3))
	tally.add_child(combo_bar)
	# The parry timer sits right of the vitals plate; it appears once the perk is taken.
	parry_chip = ParryChip.new()
	parry_chip.position = Vector2(912, 634)
	parry_chip.hide()
	root.add_child(parry_chip)
	combo_guard_chip = Label.new()
	combo_guard_chip.position = Vector2(958, 642)
	combo_guard_chip.add_theme_font_size_override("font_size", 24)
	combo_guard_chip.add_theme_color_override("font_color", Color("77e8ff"))
	combo_guard_chip.tooltip_text = "콤보 보호\n보호막 재충전이 시작될 때 1회 충전됩니다. 피해로 콤보가 끊길 상황을 한 번 막습니다."
	combo_guard_chip.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(combo_guard_chip)
	# One small pause cap in the bottom right corner for the mouse (the key row is gone, user request 2026-10-18).
	pause_button = Button.new()
	pause_button.name = "PauseButton"
	pause_button.flat = true
	pause_button.tooltip_text = "일시정지"
	pause_button.focus_mode = Control.FOCUS_NONE # mouse only: with keyboard focus it could be reached from a modal that covers it
	pause_button.custom_minimum_size = Vector2(40, 40)
	pause_button.position = Vector2(1226, 640)
	pause_button.size = Vector2(40, 40)
	pause_button.pressed.connect(_on_pause_button)
	root.add_child(pause_button)
	light_pause = load("res://scripts/ui/light_pause.gd").new()
	root.add_child(light_pause)
	root.move_child(light_pause, 0) # under every HUD element: it darkens the field, not the HUD
	var pause_icon := TimerIcon.new()
	pause_icon.glyph = "pause"
	pause_icon.color = Color("7fd6ff")
	pause_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_button.add_child(pause_icon)
	# Beside it the target mode: aim at the enemy nearest the mouse or nearest the ship (user request 2026-10-21).
	target_button = Button.new()
	target_button.name = "TargetModeButton"
	target_button.flat = true
	target_button.focus_mode = Control.FOCUS_NONE
	target_button.custom_minimum_size = Vector2(40, 40)
	target_button.position = Vector2(1180, 640)
	target_button.size = Vector2(40, 40)
	target_button.pressed.connect(_toggle_target_mode)
	root.add_child(target_button)
	target_icon = TargetModeIcon.new()
	target_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	target_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target_button.add_child(target_icon)
	state.target_mode = App.target_mode
	_show_target_mode()
	if not workshop_rules.is_empty():
		_build_workshop_hud(root)
	# Manual fire and, beside it, aim assist (user request 2026-10-22); assist is locked while firing is automatic.
	fire_button = _mode_button("FireModeButton", Vector2(1134, 640), _toggle_fire_mode)
	root.add_child(fire_button)
	assist_button = _mode_button("AssistButton", Vector2(1088, 640), _toggle_assist)
	root.add_child(assist_button)
	# 2026-10-29 (user): automatic fire, aim assist and its reach are chosen in the ESC panel's 조작 tab; the HUD buttons stay hidden.
	state.fire_mode = App.fire_mode
	state.aim_assist = App.aim_assist
	state.assist_reach = App.assist_reach
	_show_fire_mode()
	fire_button.hide()
	assist_button.hide()
	speed_button = _mode_button("SpeedButton", Vector2(1134, 640), _cycle_sim_speed)
	speed_button.text = "×1"
	speed_button.tooltip_text = "전투 배속 전환 (스킬 트리/상점에서 2배속·3배속 해금)"
	root.add_child(speed_button)
	_refresh_speed_button()
	if coop_match != null or versus_match != null:
		_chat_box = ChatBox.new()
		_chat_box.name = "MatchChatBox"
		_chat_box.setup("협동 팀 채팅" if coop_match != null else "대전 채팅", false)
		_chat_box.position = Vector2(14, 472)
		root.add_child(_chat_box)
	# The ultimate gauge sits left of the vitals plate.
	ult_gauge = UltimateGauge.new()
	ult_gauge.position = Vector2(300, 590)
	ult_gauge.add_to_group("tooltip_spots") # its tooltip shows even under the vitals plate
	root.add_child(ult_gauge)
	# Ship-specific mode badge (e.g. Castler wheel-toggle + tower stock) above vitals plate.
	_ship_mode_lbl = Label.new()
	_ship_mode_lbl.name = "ShipModeBadge"
	_ship_mode_lbl.position = Vector2(300, 566)
	_ship_mode_lbl.size = Vector2(660, 24)
	_ship_mode_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_ship_mode_lbl.add_theme_font_size_override("font_size", 13)
	_ship_mode_lbl.add_theme_color_override("font_color", Color("7ef2ff"))
	_ship_mode_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.92))
	_ship_mode_lbl.add_theme_constant_override("outline_size", 4)
	_ship_mode_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ship_mode_lbl.hide()
	root.add_child(_ship_mode_lbl)
	# Top Build Mode Banner with clickable [취소 (ESC)] button.
	_build_banner = PanelContainer.new()
	_build_banner.name = "BuildModeBanner"
	_build_banner.position = Vector2(180, 58)
	_build_banner.size = Vector2(920, 44)
	var bstyle := StyleBoxFlat.new()
	bstyle.bg_color = Color(0.04, 0.08, 0.16, 0.94)
	bstyle.border_color = Color("40dfe8")
	bstyle.set_border_width_all(2)
	bstyle.set_corner_radius_all(10)
	bstyle.content_margin_left = 14
	bstyle.content_margin_right = 12
	bstyle.content_margin_top = 6
	bstyle.content_margin_bottom = 6
	_build_banner.add_theme_stylebox_override("panel", bstyle)
	var bhb := HBoxContainer.new()
	bhb.add_theme_constant_override("separation", 12)
	_build_banner.add_child(bhb)
	_build_banner_lbl = Label.new()
	_build_banner_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build_banner_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_build_banner_lbl.add_theme_font_size_override("font_size", 14)
	_build_banner_lbl.add_theme_color_override("font_color", Color("fff2c6"))
	bhb.add_child(_build_banner_lbl)
	var bcancel := Button.new()
	bcancel.name = "BuildCancelBtn"
	bcancel.text = "✕ 취소 (ESC)"
	bcancel.custom_minimum_size = Vector2(124, 30)
	bcancel.pressed.connect(func() -> void:
		if state != null and state.ship_module != null:
			state.ship_module.cancel_build_mode())
	bhb.add_child(bcancel)
	_build_banner.hide()
	root.add_child(_build_banner)
	# Right side: the attribute window (open at the start of a run, E toggles it).
	attribute_panel = AttributePanel.new()
	attribute_panel.visible = tutorial == null
	attribute_panel.set_expanded(false)
	attribute_panel.chosen.connect(_choose_attribute)
	root.add_child(attribute_panel)
	perk_panel = PerkPanel.new(state.ship_id)
	perk_panel.visible = tutorial == null
	# 2026-10-28 (user): under the attribute window on the right, opening downward; _update_hud keeps it below the window.
	perk_panel.position = Vector2(1280.0 - PerkPanel.WIDTH - 14.0, 128.0)
	perk_panel.open_down = true
	state.perks_enabled = tutorial == null # no perk draws in the tutorial
	root.add_child(perk_panel)
	# The Overwatch-style perk picker (ALT), above the HUD in the lower middle (2026-10-23).
	perk_picker = PerkPicker.new()
	perk_picker.visible = tutorial == null
	perk_picker.picked.connect(func(index: int) -> void: state.take_perk(index))
	root.add_child(perk_picker)
	# Bottom left: timed skills with their cooldown.
	skill_plate = _plate(root, Vector2(14, 524), Vector2(330, 58), 12.0)
	skill_plate.hide()
	skill_row = HBoxContainer.new()
	skill_row.name = "SkillIcons"
	skill_row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	skill_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	skill_row.offset_left = 26
	skill_row.offset_bottom = -142
	skill_row.add_theme_constant_override("separation", 8)
	skill_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(skill_row)
	effects_status = Label.new()
	effects_status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	effects_status.grow_horizontal = Control.GROW_DIRECTION_BOTH
	effects_status.grow_vertical = Control.GROW_DIRECTION_BEGIN
	effects_status.offset_bottom = -134
	effects_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	effects_status.add_theme_font_size_override("font_size", 15)
	effects_status.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	effects_status.add_theme_constant_override("outline_size", 4)
	effects_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(effects_status)
	boss_status = VBoxContainer.new()
	boss_status.name = "BossStatus"
	boss_status.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	boss_status.offset_left = 270; boss_status.offset_right = -270 # centred under the clock (2026-10-28: it sat 30 px left)
	boss_status.offset_top = 125; boss_status.offset_bottom = 245 # 55 px lower (GPT fix tool value) so the awakened bar's spikes clear the clock (2026-10-30)
	boss_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(boss_status)
	boss_label = Label.new()
	boss_label.name = "BossLabel"
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_label.add_theme_font_size_override("font_size",18)
	boss_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_label.visible = false # the bar already shows name, phase and health (user request 2026-10-20)
	# The countdown sits on its own small plate (2026-10-28, 13절: it floated as bare text): dark glass, a cyan rim, cut corners.
	boss_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.02, 0.06, 0.14, 0.82)
	plate.border_color = Color(0.35, 0.85, 1.0, 0.75)
	plate.set_border_width_all(1)
	plate.border_width_bottom = 2
	plate.set_corner_radius_all(3)
	plate.corner_detail = 1
	plate.content_margin_left = 22; plate.content_margin_right = 22
	plate.content_margin_top = 4; plate.content_margin_bottom = 5
	plate.shadow_color = Color(0.2, 0.7, 1.0, 0.18); plate.shadow_size = 6
	boss_label.add_theme_stylebox_override("normal", plate)
	boss_label.add_theme_color_override("font_color", Color(0.86, 0.95, 1.0))
	boss_status.add_child(boss_label)
	boss_health = BossBar.new()
	boss_health.name = "BossHealth"
	boss_health.custom_minimum_size.y = 64
	boss_status.add_child(boss_health)
	for i in 2:
		var marker := ColorRect.new()
		marker.name = "PhaseMarker%d" % i
		marker.color = Color(1,1,1,0.0) # the bar draws its own phase diamonds; these stay as invisible, working markers
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.hide()
		boss_health.add_child(marker)
		boss_markers.append(marker)
	boss_banner = BossBanner.new()
	boss_banner.name = "BossBanner"
	root.add_child(boss_banner)
	# Death sequence presentation (source main.py: dark fade, SIGNAL LOST).
	death_fade = ColorRect.new()
	death_fade.name = "DeathFade"
	death_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	death_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	death_fade.color = Color(8/255.0,4/255.0,12/255.0,0)
	death_fade.hide()
	root.add_child(death_fade)
	if tutorial != null: _build_tutorial_ui(root)
	death_fx = DeathOverlay.new()
	death_fade.add_child(death_fx)
	overlay = PanelContainer.new()
	overlay.name = "ModalUI"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_style = StyleBoxFlat.new()
	overlay_style.bg_color = Color(0.015, 0.035, 0.065, 1.0)
	overlay.add_theme_stylebox_override("panel", overlay_style)
	root.add_child(overlay)
	var center := CenterContainer.new()
	overlay.add_child(center)
	modal_column = VBoxContainer.new()
	modal_column.custom_minimum_size.x = 840
	modal_column.add_theme_constant_override("separation", 20)
	center.add_child(modal_column)
	overlay.hide()
	hud_root = root

## HUD panels see-through over the action (user report 2026-10-23: the bars hid enemies, and the ship under a panel was lost):
## a panel with the ship or an enemy under it fades to 30%.
var hud_root: Control
func _fade_hud(dt: float) -> void:
	if hud_root == null or state == null: return
	var world_node: Node2D = get_node_or_null("World")
	if world_node == null: return
	var to_screen := world_node.get_global_transform_with_canvas()
	var spots: Array[Vector2] = [to_screen * Vector2(state.player)]
	for enemy: Dictionary in state.enemies:
		if enemy.hp > 0: spots.append(to_screen * Vector2(enemy.pos))
	for child in hud_root.get_children():
		if not (child is Control) or child in [edge_alert, overlay, perk_picker, hud, boss_banner] or not (child as Control).visible: continue
		# The boss bar never fades, whatever is under it (user rule 2026-10-23).
		if boss_health != null and (child == boss_health or child.is_ancestor_of(boss_health)):
			(child as Control).modulate.a = 1.0
			continue
		var panel := child as Control
		var area := panel.get_global_rect()
		if area.size.x <= 1.0 or area.size.x > 900.0: continue
		area = area.grow(14.0)
		var covered := false
		for spot in spots:
			if area.has_point(spot): covered = true; break
		panel.modulate.a = move_toward(panel.modulate.a, 0.3 if covered and modal_kind == "" else 1.0, dt * 4.0)

## A chamfered backing plate at a fixed place (the HUD layout of 2026-10-15).
func _plate(parent: Node, at: Vector2, plate_size: Vector2, cut: float) -> Control:
	var plate := HudPlate.new()
	plate.position = at
	plate.size = plate_size
	plate.cut = cut
	parent.add_child(plate)
	return plate

## A small right-aligned note inside a bar (the regeneration per second).
func _bar_note(bar: Control) -> Label:
	var note := Label.new()
	note.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	note.offset_right = -10.0
	note.offset_top = 2.0
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.add_theme_font_override("font", number_font)
	note.add_theme_font_size_override("font_size", int(bar.custom_minimum_size.y) - 8)
	note.add_theme_color_override("font_color", Color(1, 1, 1, 0.72))
	note.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	note.add_theme_constant_override("outline_size", 3)
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(note)
	return note

func _bar_style(fill: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	if border.a > 0:
		style.border_color = border
		style.set_border_width_all(2)
	return style

## A health or shield bar: slanted segments of 20 points with a heavier divider every 100 (scripts/ui/seg_bar.gd), its numbers inside (child 0).
func _vital(parent: Node, glyph: String, color: Color, bar_size: Vector2) -> Control:
	var bar: Control = SegBar.new()
	bar.custom_minimum_size = bar_size
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.set("colour", color)
	bar.set("glyph", glyph)
	parent.add_child(bar)
	var value := Label.new()
	value.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	value.offset_left = 24.0
	value.offset_top = 2.0
	value.offset_bottom = 2.0
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.add_theme_font_override("font", number_font)
	value.add_theme_font_size_override("font_size", int(bar_size.y) - 7)
	value.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	value.add_theme_constant_override("outline_size", 4)
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(value)
	return bar

## A bar with an optional glyph in front and its value written inside (child 0 of the bar).
func _bar(parent: Node, glyph: String, color: Color, bar_size: Vector2 = Vector2(180, 20)) -> ProgressBar:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	if glyph != "":
		var icon := TimerIcon.new()
		icon.plain = true
		icon.glyph = glyph
		icon.color = color
		icon.custom_minimum_size = Vector2(bar_size.y + 4, bar_size.y + 4)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = bar_size
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", _bar_style(Color(0.03, 0.06, 0.14, 0.86), Color(0.72, 0.84, 1.0, 0.85), 6))
	bar.add_theme_stylebox_override("fill", _bar_style(color, Color(0.72, 0.84, 1.0, 0.85), 6))
	row.add_child(bar)
	var value := Label.new()
	value.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The number font sits its digits high in the line box; nudge them down so they are centred in the bar.
	value.offset_top = 2.0
	value.offset_bottom = 2.0
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.add_theme_font_override("font", number_font)
	value.add_theme_font_size_override("font_size", int(bar_size.y) - 5)
	value.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	value.add_theme_constant_override("outline_size", 3)
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(value)
	return bar

func _choose_attribute(group: String) -> void:
	if state.set_attribute(group): attribute_panel.set_expanded(false)
	attribute_panel.update_odds(state.attribute)

func _hud_text(parent: Node, font_size: int, color: Color, alignment: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.horizontal_alignment = alignment
	label.add_theme_font_override("font", number_font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	label.add_theme_constant_override("outline_size", 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

## Icons in `row` follow `wanted`: {key: {glyph, color, part, caption, tooltip}}.
func _sync_icons(row: HBoxContainer, icons: Dictionary, wanted: Dictionary) -> void:
	for key: String in icons.keys():
		if not wanted.has(key):
			icons[key].queue_free()
			icons.erase(key)
	for key: String in wanted:
		var entry: Dictionary = wanted[key]
		if not icons.has(key):
			var icon := TimerIcon.new()
			icon.name = "Icon_" + key
			icon.glyph = String(entry.glyph)
			icon.color = entry.color
			icon.font = number_font
			row.add_child(icon)
			icons[key] = icon
		icons[key].tooltip_text = String(entry.tooltip)
		icons[key].urgent = bool(entry.get("urgent", false))
		icons[key].update(float(entry.part), String(entry.caption))

## Active buffs as icons (user direction 2026-10-13): a clock sweep for the time left and the
## name with its effect on hover, instead of a line of text.
func buff_icon_entries() -> Dictionary:
	var wanted := {}
	if state.phase_charges > 0:
		wanted["phase"] = {"glyph": "phase", "color": Visuals.BUFF_COLORS.phase, "part": 1.0, "caption": "×%d" % state.phase_charges,
			"tooltip": "%s: %s" % [State.Effects.BUFF_NAMES.phase, Info.BUFF_DETAILS.phase]}
	# What the ultimate is doing right now, and burning, as icons too: hover for the effect.
	var ship_key: String = state.ship_id if state.ship_id != "" else State.Ships.DEFAULT
	var ult_info: Dictionary = State.Ships.by_id(ship_key).ultimate
	var ult_rows: Array = [["ult_guard", state.ult_guard, State.Ultimates.GUARD_TIME, "받는 피해 절반"], ["ult_fire", state.ult_fire, State.Ultimates.FIRE_TIME, "불탄 적이 죽으면 불이 번집니다"],
		["ult_storm", state.ult_storm, State.Ultimates.STORM_TIME, "무작위 적에게 번개가 내리칩니다"], ["ult_fortress", state.ult_fortress, State.Ultimates.FORTRESS_TIME, "모든 피해 무효 · 막은 피해를 모아 충격파로 돌려줍니다"],
		["ult_freeze", state.ult_freeze, State.Ultimates.FREEZE_TIME, "적 탄이 멈추고 적이 얼어붙습니다 · 언 적 피해 2배, 3번 맞으면 깨지며 150% 피해"]]
	if not state.ult_zone.is_empty(): ult_rows.append(["ult_zone", float(state.ult_zone.life), State.Ultimates.ZONE_TIME, "영역 안 적의 최대 체력을 깎고 체력을 회복합니다"])
	if state.ship_module != null and state.ship_module.ult_left() > 0.0:
		ult_rows.append(["ult_module", state.ship_module.ult_left(), state.ship_module.ult_total(), String(ult_info.get("desc", ""))])
	for row: Array in ult_rows:
		var ult_left := float(row[1])
		if ult_left <= 0.0: continue
		wanted[String(row[0])] = {"glyph": "ult:" + ship_key, "color": Icons.ULT_COLORS.get(ship_key, Color.WHITE), "part": clampf(ult_left / float(row[2]), 0.0, 1.0), "caption": "%.1f" % ult_left, "urgent": ult_left <= 3.0,
			"tooltip": "%s: %s  ·  남은 시간 %.1f초" % [ult_info.name, row[3], ult_left]}
	if state.player_burn_ticks > 0:
		wanted["player_burn"] = {"glyph": "status:burn", "color": Icons.STATUS_COLORS.burn, "part": clampf(float(state.player_burn_ticks) / 5.0, 0.0, 1.0), "caption": "%d" % state.player_burn_ticks, "urgent": false,
			"tooltip": "화상: 1초마다 피해를 입습니다  ·  %d번 남음" % state.player_burn_ticks}
	if State.Hack.amp_on(state):
		# A hacked 증폭 amplified the ship (2026-10-30 user).
		var amp_left: float = float(state.hack_amp_until) - float(state.elapsed)
		wanted["hack_amp"] = {"glyph": "overcharge", "color": Color(1.0, 0.32, 0.4), "part": clampf(amp_left / State.Hack.AMP_TIME, 0.0, 1.0), "caption": "%.1f" % amp_left,
			"urgent": amp_left <= 3.0, "tooltip": "증폭: 공격력 +30% · 최대 체력 +30% · 이동 속도 +15%  ·  남은 시간 %.1f초" % amp_left}
	for kind: String in state.active_buffs:
		var left := float(state.active_buffs[kind])
		# A refreshed buff can exceed its base time; the sweep is measured against the longest seen.
		buff_peaks[kind] = maxf(maxf(float(buff_peaks.get(kind, 0.0)), left), float(State.Effects.BUFFS.get(kind, 0.0)))
		wanted[kind] = {"glyph": kind, "color": Visuals.BUFF_COLORS.get(kind, Color.WHITE), "part": left / maxf(0.001, float(buff_peaks[kind])), "caption": "%.1f" % left, "urgent": left <= 3.0,
			"tooltip": "%s: %s  ·  남은 시간 %.1f초" % [State.Effects.BUFF_NAMES[kind], Info.BUFF_DETAILS[kind], left]}
	for kind: String in buff_peaks.keys():
		if not state.active_buffs.has(kind): buff_peaks.erase(kind)
	return wanted

## Timed skills from cards: the sweep clears as the next activation comes closer.
func skill_icon_entries() -> Dictionary:
	var wanted := {}
	for card: Dictionary in state.pool:
		var effect := String(card.effect)
		if effect in Info.TIMED_EFFECTS and state.owned.has(card.id) and not wanted.has(effect):
			var timer := Info.cooldown(state, effect)
			if timer[1] <= 0: continue
			wanted[effect] = {"glyph": effect, "color": World.COLORS[clampi(int(card.tier), 0, World.COLORS.size() - 1)], "part": 1.0 - timer[0] / timer[1], "caption": "%.1f" % timer[0],
				"tooltip": "%s: %s  ·  %.0f초마다 발동" % [card.name, CardText.live(state, card), timer[1]]} # {slow} filled in (2026-10-29)
	return wanted

## The experience shown: it eases up toward the real amount (and fills to the end and wraps at a level-up) instead of jumping.
## Headless runs (the tests) show the real value at once.
func _xp_display_value() -> float:
	var real_fraction: float = clampf(float(state.xp) / maxf(1.0, float(state.next_xp)), 0.0, 1.0)
	if DisplayServer.get_name() == "headless":
		_xp_fraction = real_fraction
		_xp_level_seen = state.level
		return float(state.xp)
	return _xp_fraction * float(state.next_xp)

func _step_xp(dt: float) -> void:
	var target: float = clampf(float(state.xp) / maxf(1.0, float(state.next_xp)), 0.0, 1.0)
	if state.level > _xp_level_seen: target = 1.0 # fill up first, then start the next level from empty
	_xp_fraction += (target - _xp_fraction) * minf(1.0, dt * 6.0) + signf(target - _xp_fraction) * minf(absf(target - _xp_fraction), dt * 0.08)
	if state.level > _xp_level_seen and _xp_fraction > 0.985:
		_xp_fraction = 0.0
		_xp_level_seen = state.level
	elif state.level < _xp_level_seen: _xp_level_seen = state.level

func _update_hud() -> void:
	_fade_hud(get_process_delta_time())
	hud.text = "%02d:%02d   점수 %d   Lv.%d   처치 %d   콤보 %d   체력 %d/%d   보호막 %s" % [int(state.elapsed / 60), int(state.elapsed) % 60, state.score, state.level, state.kills, state.combo, ceili(state.hp), int(state.max_hp), ("%.1f초" % state.shield_lock) if state.shield_lock > 0 else ("%d" % ceili(state.shield))]
	health.max_value = state.max_hp
	health.value = state.hp
	shield_bar.max_value = state.stat("shield")
	shield_bar.value = state.shield
	if state.shield_lock > 0:
		# Broken: the bar refills slowly over the recharge time in a dull blue that warms as it nears the end.
		var recharge: float = 1.0 - state.shield_lock / State.Synergy.shield_lock_time(state)
		shield_bar.value = state.stat("shield") * recharge
		shield_bar.modulate = Color(0.45, 0.55, 0.70).lerp(Color(0.75, 1.0, 1.0), recharge) * Color(1, 1, 1, 0.65 + 0.2 * sin(Time.get_ticks_msec() * 0.004))
	else:
		shield_bar.modulate = Color.WHITE
	if stamina_bar != null:
		stamina_bar.max_value = state.max_stamina()
		stamina_bar.value = state.stamina
	experience.max_value = state.next_xp
	experience.value = _xp_display_value()
	health_text.text = "%d / %d (+%d)" % [ceili(state.hp), int(state.max_hp), ceili(state.overhealth)] if state.overhealth > 0.5 else "%d / %d" % [ceili(state.hp), int(state.max_hp)]
	health_note.text = "+%s/s" % Badges.number_text(snappedf(state.hp_regen_rate(), 0.01))
	shield_note.text = "" if state.shield_lock > 0 else "+%s/s" % Badges.number_text(snappedf(state.shield_regen_rate(), 0.01))
	shield_text.text = ("재충전 %.1f초" % state.shield_lock) if state.shield_lock > 0 else "%d / %d" % [ceili(state.shield), int(state.stat("shield"))]
	# The recharge notice is Korean, which the number font lacks: it gets the display font and sits on the middle of the bar.
	var shield_font: Font = Fonts.ui_bold() if state.shield_lock > 0 else number_font
	if shield_text.get_theme_font("font") != shield_font:
		shield_text.add_theme_font_override("font", shield_font)
	shield_text.offset_top = -1.0 if state.shield_lock > 0 else 2.0
	shield_text.offset_bottom = -1.0 if state.shield_lock > 0 else 2.0
	experience_text.text = "LV %d" % state.level
	level_text.text = "Lv %d" % state.level
	clock_text.text = "%02d:%02d" % [int(state.elapsed / 60), int(state.elapsed) % 60]
	if perk_panel != null and attribute_panel != null: perk_panel.position.y = attribute_panel.position.y + attribute_panel.size.y + 8.0
	score_text.text = "SCORE  %s" % Badges.with_commas(state.score)
	combo_text.text = "COMBO  %d   ×%s" % [state.combo, Badges.number_text(state.combo_multiplier(state.combo))] if state.combo > 0 else "KILLS  %d" % state.kills
	combo_bar.value = state.combo_timer
	combo_bar.modulate.a = 1.0 if state.combo > 0 else 0.0
	_sync_icons(buff_row, buff_icons, buff_icon_entries())
	_sync_icons(skill_row, skill_icons, skill_icon_entries())
	buff_plate.visible = not buff_icons.is_empty()
	attribute_panel.update_odds(state.attribute)
	perk_panel.update_gauge(state.perk_part(), state.perk_tier)
	perk_panel.update_perks(state.perks, state.perk_tier)
	if perk_picker != null:
		var offer: Array = state.perk_choices() if tutorial == null and modal_kind == "" and state.cards.is_empty() and (not state.paused or _perk_paused) else []
		perk_picker.refresh(offer, state.perk_tier, get_process_delta_time())
		if state.is_multi_pilot():
			# Co-op rule (CoopRules.perk_pause): the shared field pauses only while every pilot has the perk picker open.
			var should_pause: bool = state.set_pilot_perk_open(0, perk_picker.open)
			if should_pause and not _perk_paused and not state.paused:
				state.paused = true
				_perk_paused = true
			elif not should_pause and _perk_paused:
				_perk_paused = false
				if modal_kind == "": state.paused = false
		else:
			# The game stands still while the perk picker is open (user request 2026-10-23).
			if perk_picker.open and not _perk_paused and not state.paused:
				state.paused = true
				_perk_paused = true
			elif not perk_picker.open and _perk_paused:
				_perk_paused = false
				if modal_kind == "": state.paused = false
	# The parry timer shows once 빙결 반사탄 is taken (궁극 가속 is passive and has none).
	parry_chip.visible = State.Parry.available(state) and tutorial == null
	pause_button.visible = tutorial == null
	_refresh_speed_button()
	parry_chip.set("remaining", state.parry_cd)
	parry_chip.set("period", State.Parry.COOLDOWN)
	combo_guard_chip.visible = state.stat("special_combo") > 0.0 and tutorial == null
	combo_guard_chip.text = "◆" if state.combo_guards > 0 else "◇"
	ult_gauge.value = state.ult_charge / State.Ultimates.MAX
	ult_gauge.ship_id = state.ship_id if state.ship_id != "" else State.Ships.DEFAULT
	ult_gauge.locked = state.Ultimates.locked(state)
	ult_gauge.ready_to_fire = state.ult_ready() and not ult_gauge.locked
	var ship_ult: Dictionary = State.Ships.by_id(state.ship_id if state.ship_id != "" else State.Ships.DEFAULT).ultimate
	ult_gauge.tooltip_text = "궁극기 %s\n%s\n충전 %d%%" % [ship_ult.name, String(load("res://scripts/ui/ship_select.gd").SHORT.get(state.ship_id, {}).get("ult", ship_ult.desc)), int(state.ult_charge / State.Ultimates.MAX * 100.0)] # short (2026-10-24)
	ult_gauge.title = String(State.Ships.by_id(state.ship_id if state.ship_id != "" else State.Ships.DEFAULT).ultimate.name)
	if _build_banner != null and state.ship_module != null:
		var btxt: String = state.ship_module.build_status_text()
		_build_banner.visible = btxt != "" and not state.over and not state.paused
		if _build_banner.visible: _build_banner_lbl.text = btxt
	if _ship_mode_lbl != null and state.ship_module != null:
		var mtxt: String = state.ship_module.hud_mode_badge()
		_ship_mode_lbl.visible = mtxt != "" and not state.over and tutorial == null
		if _ship_mode_lbl.visible: _ship_mode_lbl.text = mtxt
	skill_plate.visible = not skill_icons.is_empty()
	var boss: Dictionary = State.BossFlow.current(state)
	var rusher: Dictionary = {}
	var infected_lenses: Array[Dictionary] = []
	for candidate: Dictionary in state.enemies:
		if int(candidate.kind) == 15 and bool(candidate.get("infected", false)) and float(candidate.hp) > 0.0:
			infected_lenses.append(candidate)
	if boss.is_empty() and state.target_id != 0:
		for candidate: Dictionary in state.enemies:
			if int(candidate.id) == state.target_id and int(candidate.kind) == 26 and candidate.hp > 0.0:
				rusher = candidate
				last_rusher_id = int(candidate.id)
				break
	# 조준이 일반 적으로 옮겨져도 마지막으로 조준했던 절단자의 막대는 유지한다.
	if boss.is_empty() and rusher.is_empty() and last_rusher_id != 0:
		for candidate: Dictionary in state.enemies:
			if int(candidate.id) == last_rusher_id and int(candidate.kind) == 26 and candidate.hp > 0.0:
				rusher = candidate
				break
		if rusher.is_empty(): last_rusher_id = 0
	boss_status.visible = not state.over
	death_fade.visible = state.dying
	if state.dying:
		var progress: float = clampf(1.0-state.death_timer/State.DEATH_DURATION,0,1)
		death_fade.color.a = minf(210,pow(progress,1.4)*240)/255.0
		death_fx.set("progress", progress)
		death_fx.set("age", State.DEATH_DURATION-state.death_timer)
	boss_label.text = State.BossFlow.status_text(state)
	# Outside a boss fight this is the missing arrival countdown. During a fight
	# the boss bar itself already contains name, phase and HP.
	boss_label.visible = boss.is_empty() and not state.over
	if not boss.is_empty() and state.boss_intro > 0: boss_label.text = "BOSS 출현 · "+boss_label.text
	boss_health.visible = not boss.is_empty() or not rusher.is_empty()
	# 절단자는 현재 조준 중인 한 마리만 주 막대에 표시하고, 감염 블랙홀은 별도 보라색 막대를 갖는다.
	# Do not hide/show active bars every physics tick: visibility_changed resets
	# their intro, damage history and cached layout even though the same lens remains.
	for i in range(infected_lenses.size(), rush_bars.size()): rush_bars[i].visible = false
	for i in infected_lenses.size():
		var lens: Dictionary = infected_lenses[i]
		var lens_bar := _extra_rush_bar(i)
		lens_bar.visible = true
		lens_bar.max_value = float(lens.max_hp)
		lens_bar.value = maxf(0.0, float(lens.hp))
		lens_bar.ghost_value = float(lens.get("ghost", lens.hp))
		lens_bar.self_modulate = Color.WHITE
		lens_bar.boss_name = "감염된 블랙홀"
		lens_bar.epithet = "흡수 %d · 크기 +%d%%" % [int(lens.get("lens_absorbed", 0)), roundi((float(lens.radius) / maxf(1.0, float(lens.get("lens_base_radius", lens.radius))) - 1.0) * 100.0)]
		lens_bar.style = "eye"
		lens_bar.phase = 1
		lens_bar.phases = 1
		lens_bar.accent = Color("c65cff")
		lens_bar.marks = []
		lens_bar.bar_index = 1
		lens_bar.bars = 1
		lens_bar.cut = float(lens.get("ult_cut", 0.0))
		lens_bar.origin = float(lens.get("ult_origin", 0.0))
		lens_bar.transform = 0.0
		lens_bar.crystals = -1
		lens_bar.heal_flash = 0.0
	if boss.is_empty() and not rusher.is_empty():
		var rush_bar: BossBar = boss_health
		var one: Dictionary = rusher
		rush_bar.visible = true
		rush_bar.max_value = one.max_hp
		rush_bar.value = maxf(0, one.hp)
		rush_bar.self_modulate = Color.WHITE # the bar colours itself by `accent`; a tint turned its white loss pink (2026-10-24)
		rush_bar.boss_name = "차원 추격자"
		rush_bar.cut = float(one.get("ult_cut", 0.0)) # it shared the boss's bar and kept the boss's cut (2026-10-24)
		rush_bar.origin = float(one.get("ult_origin", 0.0))
		rush_bar.epithet = ""
		rush_bar.style = "rush"
		rush_bar.phase = 1
		rush_bar.phases = 1
		rush_bar.accent = Color(1.0, 0.30, 0.78)
		rush_bar.marks = []
		rush_bar.ghost_value = float(one.get("ghost", one.hp))
	if not boss.is_empty():
		boss_health.max_value = boss.max_hp
		boss_health.value = maxf(0,boss.hp)
		var bar: BossBar = boss_health
		bar.boss_name = String(App.source_catalog.meteors[int(boss.kind)].name)
		bar.epithet = "" # the epithet belongs to the arrival card; it no longer stays on the bar through the fight
		bar.style = "eye" if int(boss.kind) == 14 else "crusher"
		bar.phase = int(boss.phase)
		bar.phases = int(State.BossFlow.PHASES[int(boss.kind)])
		bar.accent = State.BossFlow.COLORS[int(boss.kind)]
		if bar.marks != State.BossFlow.PHASE_THRESHOLDS[int(boss.kind)]:
			bar.marks = State.BossFlow.PHASE_THRESHOLDS[int(boss.kind)].duplicate()
		bar.ghost_value = float(boss.get("ghost", boss.hp))
		bar.bar_index = int(boss.get("bar", 1))
		bar.cut = float(boss.get("ult_cut", 0.0))
		bar.origin = float(boss.get("ult_origin", 0.0))
		bar.bars = State.BossFlow.FINAL_BOSS_BARS if int(boss.kind) == 14 else 1
		bar.transform = 1.0 - float(boss.get("transform", 0.0)) / maxf(0.01, float(boss.get("transform_length", State.BossFlow.TRANSFORM_TIME))) if float(boss.get("transform", 0.0)) > 0.0 else 0.0
		bar.crystals = State.BossFinale.crystals(state, boss).size() if State.BossFinale.active(boss) and bool(boss.get("crystals_out", false)) else -1
		bar.heal_flash = clampf(float(boss.get("heal_flash", 0.0)) / 0.4, 0.0, 1.0)
		# self_modulate tints the bar only. `modulate` would also tint the child phase
		# markers with the fill colour and hide them on the filled part of the bar.
		boss_health.self_modulate = Color.WHITE # the bar colours itself by `accent`; the tint turned its white loss pink (2026-10-24)
	if boss_health.visible:
		var player_screen := get_viewport().canvas_transform * state.player
		boss_health.self_modulate.a = 0.22 if boss_health.get_global_rect().grow(10.0).has_point(player_screen) else 1.0
	var thresholds: Array = [] if boss.is_empty() else State.BossFlow.PHASE_THRESHOLDS[int(boss.kind)]
	for i in boss_markers.size():
		boss_markers[i].visible = i < thresholds.size()
		if i < thresholds.size():
			boss_markers[i].color = Color(BOSS_MARKER_COLORS[int(boss.kind)], 0.0) # invisible: the bar draws the diamonds
			boss_markers[i].size = Vector2(3,boss_health.size.y)
			boss_markers[i].position = Vector2(boss_health.size.x*float(thresholds[i])-1.5,0)
	# Buffs are shown as icons (buff_row); this line keeps the remaining notices.
	var active: Array[String] = []
	if state.card_rerolls > 0: active.append("재추첨 %d회" % state.card_rerolls)
	if state.wish_tokens > 0: active.append("소원 %d회" % state.wish_tokens)
	if state.combo_guards > 0: active.append("콤보 보호 %d회" % state.combo_guards)
	effects_status.text = " · ".join(active)
	if is_instance_valid(chest_reveal_label) and state.chest_choices and state.chest_selected >= 0:
		var remaining: float = maxf(0, State.Progression.CHEST_CONFIRM_TIME-state.chest_reveal_timer)
		chest_reveal_label.text = "카드 공개 완료" if remaining <= 0 else "카드 공개 중… %.1f초" % remaining
		chest_confirm_button.disabled = remaining > 0
	if not state.cards.is_empty() and not _real_chest() and is_instance_valid(card_hint):
		var pickable := _cards_ready()
		var auto_left := CARD_AUTO_PICK_TIME - card_age
		if not CARD_AUTO_PICK_ENABLED or auto_left > CARD_AUTO_WARNING_TIME:
			card_hint.text = _card_help_text(pickable)
			if card_hint.has_theme_color_override("font_color"): card_hint.remove_theme_color_override("font_color")
			if card_hint.has_theme_color_override("font_outline_color"): card_hint.remove_theme_color_override("font_outline_color")
			if card_hint.has_theme_constant_override("outline_size"): card_hint.remove_theme_constant_override("outline_size")
		for i in card_buttons.size():
			if is_instance_valid(card_buttons[i]): card_buttons[i].disabled = not _card_pickable(i) and not _needs_reveal(i)
	if is_instance_valid(special_hint) and state.special_draw:
		var revealed := _special_ready()
		special_hint.text = "스페셜 카드 선택 · %d / %d" % [state.special_picks, State.SPECIAL_PICKS] if revealed else "스페셜 카드 공개 중…"
		for button: Button in special_buttons:
			if is_instance_valid(button): button.disabled = not revealed

func _clear_modal(kind: String) -> void:
	modal_kind = kind
	# The card screens leave the field faintly visible; every other screen is opaque, so the HUD does not shine through it.
	overlay_style.bg_color.a = 0.9 if kind == "cards" else 1.0
	modal_column.add_theme_constant_override("separation", 20)
	for child: Node in modal_column.get_children():
		modal_column.remove_child(child)
		child.queue_free()
	PanelView.set_backdrop(modal_column, PanelView.is_panel(kind) or kind == "give_up" or kind == "result" or kind == "revive")
	overlay.show()

func _label(text: String, size: int = 24) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	modal_column.add_child(label)

func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 42
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _show_cards() -> void:
	state.draw_hold = 0.0
	if levelup_fx != null and levelup_fx.playing():
		# Dealt early (a panel was closed over the celebration): the celebration ends here.
		levelup_fx.left = 0.0
		levelup_fx.visible = false
		levelup_last_end = Time.get_ticks_msec() * 0.001
	_clear_modal("cards")
	special_card_key = ""
	special_preview_index = -1
	special_preview_stage = 0
	var key := "%d:%s:%s:%s:" % [state.level,state.chest_choices,state.special_draw,state.perk_draw]
	for shown_card: Dictionary in state.cards:
		# One special chest is one three-pick sequence. Stage increases update the
		# face without replaying the full card-deal animation after every pick.
		key += "%s%s," % [String(shown_card.id), "" if state.special_draw else "@%d" % int(state.owned.get(shown_card.id, 0))]
	var continuing_special: bool = state.special_draw and state.special_picks > 0 and not card_key.is_empty()
	if key != card_key and not continuing_special:
		# A new draw or a reroll restarts the reveal clock (source card_key / reroll_card).
		_sound_lift(true)
		upgrade_fx.clear() # never carry a completed lift animation into a new offer
		card_key = key
		card_age = 0.0
		card_warned = false
		card_hold_from_open = _choice_input_held()
		manual_reveals.clear()
		card_replaced_at.clear()
		for i in state.cards.size(): manual_reveals.append(-1.0)
		card_advice = CardValue.recommend(state, state.cards) if not state.chest_choices else {}
	elif continuing_special:
		card_key = key
		manual_reveals.clear()
		for i in state.cards.size(): manual_reveals.append(_turned_time(CardView.BURST_TIME))
	var title := "소원 성취 보상" if state.wish_reward_active else ("특전 선택" if state.perk_draw else "스페셜 카드" if state.special_draw else "보물 상자" if state.chest_choices else ("행운 추첨 ×10" if state.luck_roulette else "레벨 업"))
	var tag := "WISH" if state.wish_reward_active else ("PERK" if state.perk_draw else "SPECIAL" if state.special_draw else "CHEST" if state.chest_choices else ("LUCK ROULETTE" if state.luck_roulette else "LEVEL UP"))
	ReportStyle.heading(modal_column, title, "%s  ·  LV.%d" % [tag, state.level])
	card_hint = Label.new()
	card_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_hint.add_theme_font_size_override("font_size", 20)
	card_hint.text = _card_help_text(_cards_ready())
	modal_column.add_child(card_hint)
	card_buttons.clear()
	var tier_names := TIER_NAMES
	var basic := _is_basic_draw()
	var card_row: HBoxContainer = null
	if basic:
		card_row = HBoxContainer.new()
		card_row.alignment = BoxContainer.ALIGNMENT_CENTER
		card_row.add_theme_constant_override("separation", 64 if (state.special_draw or state.perk_draw) else 22)
		modal_column.add_child(card_row)
	var shown: Array = range(state.cards.size()) if state.chest_selected < 0 else [state.chest_selected]
	for i: int in shown:
		var card: Dictionary = state.cards[i]
		var description: String = load("res://scripts/ui/card_text.gd").live(state, card).replace("+", "+ ")
		var tier := clampi(int(card.tier), 0, tier_names.size() - 1)
		var face := "%d   [%s] %s   [%d/%d]\n%s" % [i + 1, tier_names[tier], card.name, int(state.owned.get(card.id, 0)), int(card.cap), description]
		if _needs_reveal(i) and not basic: face = "%d   ???\n클릭 또는 %d 키로 공개" % [i + 1, i + 1]
		var button: Button
		var view: CardView = null
		if basic:
			# User request 2026-10-15: the basic draw shows three face-down cards that turn over under the
			# mouse. CardView draws them; this transparent button over each one keeps click, key, focus,
			# right-click reroll and the locked/unlocked state exactly where the rules had them.
			view = CardView.new()
			view.run = self
			view.index = i
			if state.stat("special_reroll") > 0.0 or (not state.special_draw and state.stat("special_upgrade") > 0.0):
				view.custom_minimum_size.y = 394.0
			card_row.add_child(view)
			button = _button(view, face, _select_card.bind(i))
			button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			button.clip_text = true # the long accessible text must not stretch the click area past the card (it overlapped its neighbours)
			button.modulate.a = 0.0
			button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS # the press itself must come after the gate opens
		else:
			button = _button(modal_column, face, _select_card.bind(i))
			button.custom_minimum_size.y = 84
			button.disabled = state.chest_selected >= 0 or (not _real_chest() and not _card_pickable(i) and not _needs_reveal(i))
		button.tooltip_text = ""
		card_buttons.append(button)
		button.gui_input.connect(_card_gui_input.bind(i))
		if basic and not _real_chest() and not state.perk_draw and state.stat("special_reroll") > 0.0:
			# 2026-10-30 (user): a square box with a grey symbol only, side by side when both exist. Special draws have it too
			# (2026-12-11 user), without 강화 beside it.
			var both := state.stat("special_upgrade") > 0.0 and not state.special_draw
			var reroll := _button(view, "↻", _reroll_level_card.bind(i))
			_icon_cell(reroll, CARD_CELL_LEFT if both else CARD_CELL_MID)
			reroll.add_theme_font_size_override("font_size", 30) # ↻ sits small in the font: drawn larger to match ▲
			# Not tied to the card being face up (2026-10-30: it looked darker than 강화 for a card dealt face down); it turns it over.
			reroll.disabled = state.level_rerolls_left <= 0
			reroll.tooltip_text = "이 스페셜 카드를 다른 스페셜 카드로 새로고침 · 카드에 마우스를 두고 R" if state.special_draw else "이 카드만 같은 등급의 다른 카드로 새로고침 · 카드에 마우스를 두고 R"
		if basic and not state.special_draw and not state.chest_choices and not state.perk_draw and state.stat("special_upgrade") > 0.0:
			# 등급 상승 (2026-10-28): try to raise this card one rarity (60% up, 25% nothing, 15% it breaks).
			var lift := _button(view, "▲", _upgrade_level_card.bind(i))
			_icon_cell(lift, CARD_CELL_MID if state.stat("special_reroll") <= 0.0 else CARD_CELL_LEFT + CARD_CELL.x + CARD_CELL_GAP)
			var cur_tier := int(state.cards[i].tier)
			var odds: Array = State.upgrade_odds(cur_tier)
			var dbl_pct := roundi(State.upgrade_double(cur_tier) * 100.0)
			lift.tooltip_text = "이 카드 강화 시도 (성공 %d%% · 유지 %d%% · 파괴 %d%%%s) · 카드에 마우스를 두고 우클릭으로도 가능" % [roundi(float(odds[0]) * 100.0), roundi(float(odds[1]) * 100.0), roundi(float(odds[2]) * 100.0), " · 대성공 %d%%" % dbl_pct if dbl_pct > 0 else ""]
			var target_card: Dictionary = state.cards[i]
			# Not tied to the card being face up (2026-10-29: the button stayed off for a card dealt face down); pressing it turns the card over.
			lift.disabled = state.wish_reward_active or state.level_upgrades_left <= 0 or bool(target_card.get("destroyed", false)) or int(target_card.tier) >= 6
		if i == 0: button.grab_focus()
	if not state.wish_reward_active and not _real_chest() and not state.perk_draw and state.stat("special_reroll") > 0.0:
		var reroll_row := HBoxContainer.new()
		reroll_row.alignment = BoxContainer.ALIGNMENT_CENTER
		modal_column.add_child(reroll_row)
		var remaining := Label.new()
		remaining.text = "새로고침 %d회 남음" % state.level_rerolls_left
		remaining.add_theme_font_size_override("font_size", 18)
		reroll_row.add_child(remaining)
	if not state.wish_reward_active and not state.special_draw and not state.chest_choices and not state.perk_draw and state.stat("special_upgrade") > 0.0:
		var lift_row := HBoxContainer.new()
		lift_row.alignment = BoxContainer.ALIGNMENT_CENTER
		lift_row.add_theme_constant_override("separation", 14)
		modal_column.add_child(lift_row)
		var lift_left := Label.new()
		lift_left.text = "강화 %d회 남음" % state.level_upgrades_left
		lift_left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lift_left.add_theme_font_size_override("font_size", 18)
		lift_row.add_child(lift_left)
		destroy_shield_button = null
		if state.destroy_shield_left > 0:
			destroy_shield_button = _button(lift_row, _destroy_shield_label(), _toggle_destroy_shield)
			destroy_shield_button.add_theme_font_size_override("font_size", 15)
			destroy_shield_button.custom_minimum_size = Vector2(260, 34)
			destroy_shield_button.tooltip_text = "강화 시 카드 파괴를 1회 막습니다. 활성화한 상태로 강화에 성공해도 보호막은 소모됩니다."
			_style_destroy_shield_button()
	if state.chest_choices and state.chest_selected >= 0:
		chest_reveal_label = Label.new()
		chest_reveal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		modal_column.add_child(chest_reveal_label)
		chest_confirm_button = _button(modal_column,"선택 확정",_confirm_chest_card)
		chest_confirm_button.disabled = true

## The cells under a level-up card (교체 ↻ / 등급 상승 ▲): two 44 px squares with an 8 px gap centred on the 244 px card box.
const CARD_CELL := Vector2(44, 40)
const CARD_CELL_GAP := 8.0
const CARD_CELL_LEFT := 74.0
const CARD_CELL_MID := 100.0

## One square cell under a card: the symbol alone in grey on a dark box with a thin rim (2026-10-30 user).
func _icon_cell(cell: Button, x: float) -> void:
	cell.position = Vector2(x, 350)
	cell.size = CARD_CELL
	cell.custom_minimum_size = CARD_CELL
	cell.add_theme_font_size_override("font_size", 22)
	cell.add_theme_color_override("font_color", Color(0.72, 0.75, 0.8))
	cell.add_theme_color_override("font_hover_color", Color(0.92, 0.94, 0.98))
	cell.add_theme_color_override("font_disabled_color", Color(0.24, 0.25, 0.28)) # used up: dark grey (2026-10-30 user)
	for state_name: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.05, 0.07, 0.11, 0.92) if state_name != "hover" else Color(0.09, 0.12, 0.18, 0.95)
		box.border_color = Color(0.55, 0.58, 0.64, 0.75) if state_name != "disabled" else Color(0.22, 0.23, 0.26, 0.8)
		if state_name == "disabled": box.bg_color = Color(0.04, 0.045, 0.055, 0.9)
		box.set_border_width_all(1)
		box.set_corner_radius_all(4)
		cell.add_theme_stylebox_override(state_name, box)

var card_warned := false
var card_warn_layer: Control

## The red edge of the last ten seconds of a card choice: pulses faster as the time runs out.
func _card_warn_edge(on: bool, left: float) -> void:
	if card_warn_layer == null or not is_instance_valid(card_warn_layer):
		if not on: return
		card_warn_layer = Control.new()
		card_warn_layer.name = "CardWarnEdge"
		card_warn_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card_warn_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_warn_layer.draw.connect(func() -> void:
			var r := card_warn_layer.get_rect()
			var a: float = float(card_warn_layer.get_meta("alpha", 0.0))
			for k in 6:
				var w := 6.0 + 10.0 * float(k)
				var c := Color(1.0, 0.1, 0.1, a * (0.32 - 0.05 * float(k)))
				card_warn_layer.draw_rect(Rect2(0, 0, r.size.x, w), c)
				card_warn_layer.draw_rect(Rect2(0, r.size.y - w, r.size.x, w), c)
				card_warn_layer.draw_rect(Rect2(0, 0, w, r.size.y), c)
				card_warn_layer.draw_rect(Rect2(r.size.x - w, 0, w, r.size.y), c))
		overlay.get_parent().add_child(card_warn_layer) # beside the modal, not inside its container layout
	card_warn_layer.visible = on
	if not on: return
	var speed := 2.0 + (CARD_AUTO_WARNING_TIME - left) * 0.5
	card_warn_layer.set_meta("alpha", 0.55 + 0.45 * sin(card_age * TAU * speed * 0.5))
	card_warn_layer.queue_redraw()

func _special_ready() -> bool:
	return special_card_age >= SPECIAL_REVEAL_START + SPECIAL_REVEAL_STEP * maxi(0, state.cards.size() - 1) + SPECIAL_REVEAL_TIME

var _swallow_release := false # the left click that ended a preview must not also pick the card on its release
func _card_gui_input(event: InputEvent, index: int) -> void:
	# 2026-10-29 (user): while a special card shows a later stage, a left click turns it back to the stage owned now (the card
	# flips back, CardView's reverse animation) instead of picking it; the click's release is swallowed too.
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and state.special_draw and special_preview_index == index and index >= 0:
			special_preview_index = -1
			special_preview_revision += 1
			special_card_key = ""
			card_hint.text = "우클릭으로 다음 단계 효과 보기"
			for button: Button in card_buttons:
				var view := button.get_parent()
				if view is CardView: view.queue_redraw()
			_swallow_release = true
			get_viewport().set_input_as_handled()
			return
		if not event.pressed and _swallow_release:
			_swallow_release = false
			get_viewport().set_input_as_handled()
			return
	# P2-03: a right click in the first moment the cards show (CARD_GATE_DELAY), or with a button held since they appeared, is
	# swallowed like an early left click: 스위프트's parry press meant for the fight must not lift, break, swap or turn a card.
	if event.is_action_pressed("reroll_card") and not card_gate_open():
		get_viewport().set_input_as_handled()
		return
	# Right-click reroll (source main.py on_mouse_press / engine.py reroll_card).
	# A special card with one level only has no further level to show: it does not turn over (user 2026-10-29).
	# 2026-10-29 (user): the face is the next stage (stage 1 when none is owned); right click shows only the stages after it, then the
	# face again. A card with nothing after its face does not turn over.
	if event.is_action_pressed("reroll_card") and state.special_draw and index >= 0 and index < state.cards.size() and special_preview_index != index and int(state.owned.get(state.cards[index].id, 0)) + 2 > int(state.cards[index].cap):
		card_denied = {"index": index, "at": card_age}
		get_viewport().set_input_as_handled()
		return
	# 등급 상승 by right click on the card under the mouse (user 2026-10-29), in the ordinary draw while tries are left.
	if event.is_action_pressed("reroll_card") and not event.is_echo() and _is_basic_draw() and not state.wish_reward_active and not state.special_draw and not state.chest_choices and not state.perk_draw and state.stat("special_upgrade") > 0.0 and state.level_upgrades_left > 0 and index >= 0 and index < state.cards.size():
		if _needs_reveal(index): manual_reveals[index] = _turned_time()
		_upgrade_level_card(index)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("reroll_card") and not event.is_echo() and state.special_draw and index >= 0 and index < state.cards.size():
		var card: Dictionary = state.cards[index]
		var cap := int(card.cap)
		var owned_stage := int(state.owned.get(card.id, 0))
		if special_preview_index != index:
			special_preview_index = index
			special_preview_stage = owned_stage + 2
		elif special_preview_stage + 1 <= cap:
			special_preview_stage += 1
		else:
			special_preview_index = -1 # past the last stage: back to the face
		special_preview_revision += 1
		special_card_key = "%d단계 미리보기 · 우클릭 다음 단계 · 좌클릭 원래대로" % special_preview_stage if special_preview_index == index else ""
		card_hint.text = special_card_key if special_card_key != "" else "우클릭으로 다음 단계 효과 보기"
		for button: Button in card_buttons:
			var view := button.get_parent()
			if view is CardView: view.queue_redraw()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("reroll_card") and not event.is_echo() and state.reroll_card(index):
		get_viewport().set_input_as_handled()
		_show_cards()

## A card still sliding in after a reroll, or any 등급 상승 still playing: rerolls and lifts wait, so no animation is cut.
func _cards_busy(index: int) -> bool:
	if not upgrade_fx.is_empty():
		var fx_elapsed: float = card_age - float(upgrade_fx.start)
		if fx_elapsed >= 0.0 and fx_elapsed < CardView.fx_charge(self, upgrade_fx) + UPGRADE_FLASH + UPGRADE_CLEAR: return true
	if card_replaced_at.has(index) and card_age - float(card_replaced_at[index]) < CardView.DEAL_TIME + CardView.FLIP_TIME + 0.2: return true
	return false

func _reroll_level_card(index: int) -> void:
	if _cards_busy(index): return
	if index >= 0 and index < manual_reveals.size() and _needs_reveal(index): manual_reveals[index] = _turned_time()
	var previous_age := card_age
	var previous_reveals := manual_reveals.duplicate()
	if not state.reroll_level_card(index): return
	_show_cards()
	card_age = previous_age
	manual_reveals = previous_reveals
	# A replacement still slides in and flips, but does so automatically.  Previously it
	# stayed face-down until the pointer left the button and re-entered the card, then also
	# replayed the high-rarity suspense (legendary felt broken rather than dramatic).
	if index < manual_reveals.size(): manual_reveals[index] = previous_age + CardView.DEAL_TIME
	card_replaced_at[index] = previous_age

## 등급 상승 on one card: success turns it over again as its new self; a fail or a break keeps it face up (a break greys it).
## The running 등급 상승 effect on one card: {index, start (card_age), result}; CardView draws it.
var upgrade_fx: Dictionary = {}
const UPGRADE_CHARGE := 0.8 # a 일반 card's charge; each lift carries its own by rarity (CardView.lift_charge, P5-03)
const UPGRADE_FLASH := 0.35
const UPGRADE_CLEAR := 0.35

func _upgrade_level_card(index: int) -> void:
	if _cards_busy(index): return # one at a time, never on a card still being dealt
	if index >= 0 and index < manual_reveals.size() and _needs_reveal(index): manual_reveals[index] = _turned_time()
	var previous_age := card_age
	var previous_reveals := manual_reveals.duplicate()
	var previous_ids := state.cards.map(func(c: Dictionary) -> String: return String(c.id))
	var before: Dictionary = state.cards[index] if index >= 0 and index < state.cards.size() else {}
	var result := state.upgrade_level_card(index)
	if result == "": return
	var redrawn: bool = state.cards.map(func(c: Dictionary) -> String: return String(c.id)) != previous_ids and result == "break"
	_show_cards()
	if redrawn:
		state.event.emit("card_upgrade_" + result) # every card broke: a fresh offer with its own reveal, the sound at once
		return
	card_age = previous_age
	manual_reveals = previous_reveals
	# 2026-10-29 (user): no re-deal -- the card stays face up, whitens over its charge, flashes the result colour
	# (green success, red fail, black break) and clears onto what it became. P5-03: the charge is longer for a rarer card,
	# and the result's sound waits for the flash (_sound_lift) so it does not give the result away while the gauge climbs.
	upgrade_fx = {"index": index, "start": card_age, "result": result, "before": before, "charge": CardView.lift_charge(int(before.get("tier", 0)))}
	if index < manual_reveals.size():
		# Failure and destruction must remain readable.  Older input could activate the
		# control while its card was still face-down, leaving an unknown but clickable card.
		manual_reveals[index] = minf(manual_reveals[index], _turned_time()) if manual_reveals[index] >= 0.0 else _turned_time()
		card_replaced_at.erase(index)
	if card_hint != null and is_instance_valid(card_hint):
		card_hint.text = {"success": "강화 성공!", "jackpot": "대성공! 두 등급 상승", "fail": "강화 실패 · 그대로 유지", "break": "카드가 파괴되었습니다"}[result]

## The running lift's result sound, once, when its charge ends and the colour flashes (or at once when `now`, e.g. a new offer
## replaces the cards mid-charge). The state holds the sound back on this screen (RunState.upgrade_sound_deferred).
func _sound_lift(now: bool) -> void:
	if upgrade_fx.is_empty() or bool(upgrade_fx.get("sounded", false)) or not upgrade_fx.has("result"): return
	if not now and card_age - float(upgrade_fx.start) < CardView.fx_charge(self, upgrade_fx): return
	upgrade_fx.sounded = true
	state.event.emit("card_upgrade_" + String(upgrade_fx.result))

## The reveal time of a card shown as already turned over. A negative reveal time means face down, so this never goes below 0: early
## in a draw (card_age under the flip time) a lift or reroll used to store a negative time, leaving the card covered in white and every
## other lift waiting on it (2026-10-30 user bug).
func _turned_time(extra: float = 0.01) -> float:
	return maxf(0.0, card_age - CardView.FLIP_TIME - extra)

## The level-up card under the mouse, or -1.
func _card_under_mouse() -> int:
	for i in card_buttons.size():
		var button: Button = card_buttons[i]
		if is_instance_valid(button) and button.get_global_rect().has_point(button.get_global_mouse_position()): return i
	return -1

## A card 새로고침 can change now (the yellow frame on it, CardView).
func card_can_reroll(index: int) -> bool:
	if state.wish_reward_active or _real_chest() or state.perk_draw or not _is_basic_draw() or state.level_rerolls_left <= 0: return false
	if index < 0 or index >= state.cards.size() or bool(state.cards[index].get("destroyed", false)): return false
	return not _cards_busy(index)

## A card 등급 상승 can try now (the green frame on it, CardView).
func card_can_lift(index: int) -> bool:
	if state.wish_reward_active or state.special_draw or state.chest_choices or state.perk_draw or not _is_basic_draw() or state.level_upgrades_left <= 0: return false
	if index < 0 or index >= state.cards.size(): return false
	var card: Dictionary = state.cards[index]
	return not bool(card.get("destroyed", false)) and int(card.tier) < 6 and not _cards_busy(index)

func _needs_reveal(index: int) -> bool:
	# Luck-roulette cards stay face down until clicked.
	return (state.luck_roulette or _is_basic_draw()) and not _real_chest() and index >= 0 and index < manual_reveals.size() and manual_reveals[index] < 0

## The ordinary level-up draw (not a chest, a special chest or the luck roulette): three face-down cards that turn over under the mouse.
func _is_basic_draw() -> bool:
	return not state.cards.is_empty() and not _real_chest() and not state.luck_roulette

## A treasure-chest draw (confirm button); the special draw only borrows the chest flag and plays like an ordinary draw.
func _real_chest() -> bool:
	return state.chest_choices and not state.special_draw

## Turns card index over (hover, click or its number key); the flip takes CardView.FLIP_TIME.
func reveal_card(index: int) -> void:
	if _needs_reveal(index):
		# A high rarity is held back for a drum roll (CardView.SUSPENSE) before it turns over.
		var tier := int(state.cards[index].tier) if index < state.cards.size() else 0
		manual_reveals[index] = card_age + CardView.suspense_time(tier)

## Turns every face-down card of a basic draw over as if each had been flipped a moment ago (tests and
## accessibility; the player normally does it with the mouse, a click or a number key).
func reveal_all_cards() -> void:
	for i in manual_reveals.size():
		if manual_reveals[i] < 0.0: manual_reveals[i] = _turned_time()

## Whether the card can be chosen now: a basic draw lets each card be chosen once its own flip is done.
func _card_pickable(index: int) -> bool:
	if state.cards.is_empty(): return false
	if index >= 0 and index < state.cards.size() and bool(state.cards[index].get("destroyed", false)): return false # broken by 등급 상승
	if _real_chest(): return true
	if _is_basic_draw():
		return index >= 0 and index < manual_reveals.size() and manual_reveals[index] >= 0 and card_age - manual_reveals[index] >= CardView.FLIP_TIME
	return _cards_ready()

func _cards_ready() -> bool:
	if state.cards.is_empty(): return false
	if _real_chest(): return true
	if _is_basic_draw():
		for i in state.cards.size():
			if _card_pickable(i): return true
		return false
	if state.luck_roulette:
		for started: float in manual_reveals:
			if started < 0 or card_age - started < CARD_REVEAL_TIME: return false
		return manual_reveals.size() == state.cards.size()
	return card_age >= CARD_REVEAL_START + CARD_REVEAL_STEP * maxi(0, state.cards.size() - 1) + CARD_REVEAL_TIME

## The number keys of the cards on offer: "1 / 2" or "1 / 2 / 3".
func _card_keys() -> String:
	var keys: Array[String] = []
	for i in state.cards.size(): keys.append(str(i + 1))
	return " / ".join(keys)

func _card_help_text(_pickable: bool) -> String:
	if state.wish_reward_active: return "소원 성취 보상 카드 1장 · 클릭하여 획득"
	if state.special_draw: return special_card_key if not special_card_key.is_empty() else "우클릭으로 다음 단계 효과 보기"
	return "우클릭 재추첨 %d회" % state.card_rerolls if state.card_rerolls > 0 else ""

## Whether a choice may be made now (see CARD_GATE_DELAY).
func card_gate_open() -> bool:
	return card_age >= CARD_GATE_DELAY and not card_hold_from_open

## Whether any mouse button or choice key is down (the gate waits until all are released).
func _choice_input_held() -> bool:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE): return true
	for action: String in CARD_GATE_KEYS:
		if InputMap.has_action(action) and Input.is_action_pressed(action): return true
	return false

func _select_card(index: int) -> void:
	if modal_kind != "cards": return # nothing is chosen while the level-up moment plays or a panel covers the cards
	if _real_chest():
		# Marking a chest card is not the choice (the confirm button is); only the confirm is gated.
		if state.select_chest_card(index): _show_cards()
		return
	if _needs_reveal(index):
		manual_reveals[index] = card_age
		# Turning a basic card over is only an animation; the roulette rebuilds its face-down text.
		if not _is_basic_draw(): _show_cards()
		return
	if not card_gate_open(): return
	if not _card_pickable(index): return
	var previous_ids: Array[String] = []
	for offered: Dictionary in state.cards: previous_ids.append(String(offered.id))
	var offered_snapshot: Array = state.cards.duplicate(true)
	var special_pick: Dictionary = state.cards[index] if state.special_draw and index >= 0 and index < state.cards.size() else {}
	var picked_at := Vector2.ZERO
	if not special_pick.is_empty() and index < card_buttons.size() and is_instance_valid(card_buttons[index]): picked_at = card_buttons[index].get_global_rect().get_center()
	var chosen_ok := false
	if state.special_draw and state.is_multi_pilot() and coop_match != null:
		var winner_idx: int = coop_match.human_vote_special(index)
		chosen_ok = winner_idx >= 0
		if chosen_ok and winner_idx < offered_snapshot.size():
			special_pick = offered_snapshot[winner_idx]
			if winner_idx < card_buttons.size() and is_instance_valid(card_buttons[winner_idx]):
				picked_at = card_buttons[winner_idx].get_global_rect().get_center()
	else:
		chosen_ok = state.choose_card(index)
	if chosen_ok:
		if not special_pick.is_empty(): _special_gain_fx(special_pick, picked_at)
		if state.cards.is_empty():
			card_key = ""
			overlay.hide()
			modal_kind = ""
		elif state.special_draw:
			_show_cards()
			for changed in mini(previous_ids.size(), state.cards.size()):
				if previous_ids[changed] == String(state.cards[changed].id): continue
				# The new card is dealt, held back with its drum roll and turned over like any reveal (2026-10-28: it stayed face down,
				# with only its sound). Its clock runs from card_replaced_at, so the reveal time is relative to that moment.
				if changed < manual_reveals.size(): manual_reveals[changed] = CardView.DEAL_TIME + CardView.suspense_time(int(state.cards[changed].tier))
				card_replaced_at[changed] = card_age
	elif state.special_draw:
		var sound := get_node_or_null("/root/StellariaAudio")
		if sound != null: sound.play_cue("card_failure")

## The special card just taken flies off with a flash, rays, sparks and a ring (SpecialGainFx), with the divine chime.
func _special_gain_fx(card: Dictionary, at: Vector2) -> void:
	var fx: Control = preload("res://scripts/ui/special_gain_fx.gd").new()
	fx.from = at if at != Vector2.ZERO else get_viewport().get_visible_rect().size * 0.5
	fx.title = String(card.get("name", "스페셜 카드"))
	var stage := int(state.owned.get(card.id, 0))
	fx.stage_text = "%d단계" % stage if int(card.get("cap", 1)) > 1 else ""
	overlay.get_parent().add_child(fx)
	var sound := get_node_or_null("/root/StellariaAudio")
	if sound != null: sound.play_cue("divine")

func _confirm_chest_card() -> void:
	if card_hold_from_open: return # a press held since the chest opened never confirms
	# A level-up queued behind the chest is drawn inside confirm_chest_card() and
	# has already rebuilt the modal; hide it only when no draw is waiting.
	if state.confirm_chest_card() and state.cards.is_empty():
		overlay.hide()
		modal_kind = ""

func _mode_button(button_name: String, at: Vector2, action: Callable) -> Button:
	var button := Button.new()
	button.name = button_name
	button.focus_mode = Control.FOCUS_NONE
	button.position = at
	button.size = Vector2(40, 40)
	button.custom_minimum_size = Vector2(40, 40)
	button.add_theme_font_override("font", Fonts.button())
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(action)
	return button

func _toggle_fire_mode() -> void:
	App.fire_mode = "auto" if state.fire_mode == "manual" else "manual"
	App.remember_setting("fire_mode", App.fire_mode)
	state.fire_mode = App.fire_mode
	_show_fire_mode()

func _toggle_assist() -> void:
	if state.fire_mode != "manual": return
	App.aim_assist = not state.aim_assist
	App.remember_setting("aim_assist", App.aim_assist)
	state.aim_assist = App.aim_assist
	_show_fire_mode()

func _show_fire_mode() -> void:
	var manual: bool = state.fire_mode == "manual"
	fire_button.text = "수동" if manual else "자동"
	fire_button.tooltip_text = "사격: 수동 (좌클릭으로 발사, 꾹 누르면 연사)" if manual else "사격: 자동 (누르면 수동 사격)"
	assist_button.text = "보정" if state.aim_assist else "보정끔"
	assist_button.disabled = not manual
	assist_button.modulate = Color.WHITE if manual else Color(1, 1, 1, 0.35)
	assist_button.tooltip_text = ("에임 보정: %s" % ("켜짐 (커서 근처의 적을 노림)" if state.aim_assist else "꺼짐 (커서 아래의 적만, 없으면 커서 방향)")) if manual else "에임 보정: 수동 사격일 때 켤 수 있습니다"

## Whether the gun fires this frame: always in automatic mode; in manual mode while the left button is held on the field.
func _firing() -> bool:
	if state.fire_mode != "manual": return true
	return modal_kind == "" and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and get_viewport().gui_get_hovered_control() == null

func _toggle_target_mode() -> void:
	App.remember_target_mode("ship" if state.target_mode == "mouse" else "mouse")
	state.target_mode = App.target_mode
	_show_target_mode()

func _show_target_mode() -> void:
	target_icon.set("mode", state.target_mode)
	target_button.tooltip_text = "조준: 마우스에서 가까운 적" if state.target_mode == "mouse" else "조준: 기체에서 가까운 적"

func _show_pause() -> void:
	_show_panel(Info.PAUSE)

## The pause button (user request 2026-10-22): a light pause over the dimmed field instead of the ESC panel; pressed again it goes on.
func _on_pause_button() -> void:
	if modal_kind == "light_pause": _end_light_pause()
	elif modal_kind == "": _show_light_pause()
	else: _show_pause()

## The ESC panel's 일시 정지 (2026-10-29): close the panel and hold the field in the light pause instead.
func _pause_from_panel() -> void:
	_resume()
	_show_light_pause()

func _show_light_pause() -> void:
	if state.over or state.dying or modal_kind != "": return
	state.paused = true
	modal_kind = "light_pause"
	light_pause.open()

func _end_light_pause() -> void:
	if modal_kind != "light_pause": return
	light_pause.close()
	modal_kind = ""
	state.paused = false

func _show_probability() -> void:
	_show_panel(Info.ODDS)

func _show_codex() -> void:
	_show_panel(Info.METEORS)

func _show_card_catalog(owned_only: bool = false) -> void:
	_show_panel(Info.OWNED if owned_only else Info.CARDS)

## Source open_settings: the pause panel with its tabs. Refused while another modal
## (cards, chest, result) owns the screen, so that exactly one modal receives input.
func _show_panel(tab: int) -> void:
	if state.over or state.dying: return
	if not PanelView.is_panel(modal_kind) and modal_kind != "give_up":
		# Opened from play or over a card or chest choice (source pause_return).
		if modal_kind not in ["", "cards"]: return
		paused_before_panel = state.paused
	state.paused = true
	give_up_confirm = false
	if tutorial == null:
		App.remember_discovered(state.discovered)
		panel.setup(state, App.source_catalog, App.discovered, true)
	_clear_modal(PanelView.kind(tab))
	panel.fill(modal_column, tab)

## Source give_up_confirm: Q on the pause panel asks first; Q or ENTER confirms, ESC cancels.
func _ask_give_up() -> void:
	if state.over or state.dying or not state.paused or not PanelView.is_panel(modal_kind): return
	give_up_confirm = true
	_clear_modal("give_up")
	var question := ReportStyle.heading(modal_column, "출격을 포기할까요?", "ABORT")
	question.add_theme_color_override("font_color", Color(1.0, 0.88, 0.88))
	question.add_theme_color_override("font_outline_color", Color(0.3, 0.02, 0.06, 0.9))
	_label("지금까지의 기록으로 결과 화면으로 이동합니다.", 20)
	var confirm := _button(modal_column, "포기하고 결과 보기 / Q · ENTER", _confirm_give_up)
	PanelView.style_action(confirm, Color(1.0, 0.4, 0.45))
	confirm.grab_focus()
	# ENTER always confirms here (source), so focus must not be able to rest on cancel.
	var cancel := _button(modal_column, "취소 / ESC", _show_panel.bind(Info.PAUSE))
	PanelView.style_action(cancel, PanelView.ACCENT)
	cancel.focus_mode = Control.FOCUS_NONE

func _confirm_give_up() -> void:
	if not give_up_confirm: return
	give_up_confirm = false
	if tutorial != null:
		_leave_tutorial(false)
		return
	state.finish()

func _destroy_shield_label() -> String:
	if state.destroy_shield_armed:
		return "🛡 파괴 방지 ON (잔여 %d · 성공 시에도 소모)" % state.destroy_shield_left
	return "🛡 파괴 방지 OFF (잔여 %d · 클릭해 사용)" % state.destroy_shield_left

func _toggle_destroy_shield() -> void:
	if state.destroy_shield_left <= 0: return
	state.destroy_shield_armed = not state.destroy_shield_armed
	_style_destroy_shield_button()

func _style_destroy_shield_button() -> void:
	if destroy_shield_button == null or not is_instance_valid(destroy_shield_button): return
	destroy_shield_button.text = _destroy_shield_label()
	var on := state.destroy_shield_armed
	var c := Color(0.32, 0.92, 0.68) if on else Color(0.62, 0.72, 0.86)
	PanelView.style_action(destroy_shield_button, c)

func _max_allowed_speed() -> int:
	if tutorial != null or versus_match != null: return 1
	var max_tier: int = MetaProfile.max_speed_tier(App.profile)
	var early_min: float = float(state.meta_trait("early_speed_2x_min")) if state != null else 0.0
	if max_tier < 2 and early_min > 0.0 and state != null and state.elapsed <= early_min * 60.0:
		max_tier = 2
	return maxi(1, max_tier)

func _active_sim_speed() -> int:
	if state == null or state.paused or state.over or state.dying or not state.cards.is_empty(): return 1
	var cap := _max_allowed_speed()
	if sim_speed > cap: sim_speed = cap
	return maxi(1, sim_speed)

func _cycle_sim_speed() -> void:
	var cap := _max_allowed_speed()
	if cap <= 1:
		sim_speed = 1
	else:
		sim_speed = (sim_speed % cap) + 1
	_refresh_speed_button()

func _refresh_speed_button() -> void:
	if speed_button == null or not is_instance_valid(speed_button): return
	var cap := _max_allowed_speed()
	if sim_speed > cap: sim_speed = cap
	speed_button.visible = tutorial == null and versus_match == null and cap > 1
	speed_button.text = "×%d" % sim_speed
	var accent := Color(0.45, 0.88, 1.0) if sim_speed == 1 else (Color(0.95, 0.82, 0.32) if sim_speed == 2 else Color(1.0, 0.48, 0.72))
	speed_button.add_theme_color_override("font_color", accent)

func _give_up_key_distinct_from_dash() -> bool:
	var give_codes: Array = App.keys_of("give_up")
	var dash_codes: Array = App.keys_of("dash")
	for c in give_codes:
		if c in dash_codes: return false
	return not give_codes.is_empty()

func _resume() -> void:
	# The 조작 tab may have changed the aim or fire mode.
	if target_icon != null: _show_target_mode()
	if modal_kind == "light_pause":
		_end_light_pause()
		return
	give_up_confirm = false
	if not state.cards.is_empty() and not state.over:
		# Back to the choice that the panel covered; its reveal clocks continue.
		state.paused = paused_before_panel
		_show_cards()
		return
	state.paused = false
	overlay.hide()
	modal_kind = ""

func _notification(what: int) -> void:
	# Source on_deactivate: a run that is being played pauses when the window loses focus.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and overlay != null and modal_kind in ["", "cards"]: _show_pause()

func _build_tutorial_ui(root: Control) -> void:
	# Below the modal layer: card choices and the pause panel stay fully visible.
	spotlight = Spotlight.new()
	spotlight.name = "Spotlight"
	spotlight.hide()
	root.add_child(spotlight)
	tutorial_box = PanelContainer.new()
	tutorial_box.name = "TutorialGoal"
	tutorial_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	tutorial_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tutorial_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tutorial_box.offset_bottom = -14
	tutorial_box.custom_minimum_size = Vector2(900, 0)
	tutorial_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tutorial_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	tutorial_box.add_child(row)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	tutorial_step = Label.new()
	tutorial_step.add_theme_font_size_override("font_size", 15)
	texts.add_child(tutorial_step)
	tutorial_goal = Label.new()
	tutorial_goal.add_theme_font_size_override("font_size", 21)
	tutorial_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(tutorial_goal)
	# Repeat players can leave from a fixed top-right button; it is no longer
	# buried in the bottom instruction strip.
	tutorial_skip_button = Button.new()
	tutorial_skip_button.name = "SkipTutorial"
	tutorial_skip_button.text = "건너뛰고 출격"
	tutorial_skip_button.focus_mode = Control.FOCUS_NONE
	# Below the score plate so the two controls never overlap at 1280x720.
	tutorial_skip_button.position = Vector2(1082, 92)
	tutorial_skip_button.size = Vector2(176, 44)
	tutorial_skip_button.pressed.connect(_leave_tutorial.bind(true))
	root.add_child(tutorial_skip_button)

func _update_tutorial() -> void:
	if not is_instance_valid(tutorial_box): return
	# The pause panel fills the screen; the goal line returns when it closes.
	tutorial_box.visible = not PanelView.is_panel(modal_kind) and modal_kind != "give_up"
	if tutorial_skip_button != null: tutorial_skip_button.visible = tutorial_box.visible
	tutorial_step.text = tutorial.progress()
	tutorial_goal.text = tutorial.goal() if tutorial.note == "" else tutorial.note
	spotlight.show_holes(tutorial_holes())

## Screen rectangles the spotlight leaves bright for the current step.
func tutorial_holes() -> Array[Rect2]:
	var holes: Array[Rect2] = []
	if tutorial == null: return holes
	for target: String in tutorial.highlights():
		match target:
			"player": holes.append(Rect2(state.player - Vector2(80, 80), Vector2(160, 160)))
			"experience": holes.append(experience.get_global_rect().grow(8))
			"vitals": holes.append(health.get_global_rect().merge(shield_bar.get_global_rect()).grow(8))
			"boss_bar": holes.append(boss_status.get_global_rect().grow(8))
			"enemy":
				var enemy: Dictionary = tutorial.focus_enemy()
				if not enemy.is_empty():
					var reach: float = float(enemy.radius) + 60.0
					holes.append(Rect2(enemy.pos - Vector2(reach, reach), Vector2(reach, reach) * 2))
	return holes

## Ends a tutorial run. Nothing of it is kept; `to_run` starts a real run, otherwise the menu.
func _leave_tutorial(to_run: bool) -> void:
	App.tutorial_mode = false
	if to_run: get_tree().reload_current_scene()
	else: get_tree().change_scene_to_file("res://scenes/main.tscn")

func _show_revive_prompt() -> void:
	if tutorial != null or versus_hud != null or coop_hud != null or state.over:
		state.decline_revive()
		return
	_clear_modal("revive")
	var heading := ReportStyle.heading(modal_column, "기체가 파괴되었습니다", "CONTINUE")
	heading.add_theme_color_override("font_color", Color("ffd2d8"))
	_label("솔로 출격에서 보석 또는 광고로 총 1회 부활할 수 있습니다. (체력·보호막·스테미나 100% + 3.5초 무적)", 18)
	var gems := int(App.profile.get("gems", 0))
	var gem_btn := _button(modal_column, "보석 %d★로 부활  (보유: %d★)" % [Economy.REVIVE_GEM_COST, gems], _use_gem_revive)
	gem_btn.disabled = gems < Economy.REVIVE_GEM_COST
	PanelView.style_action(gem_btn, Color("66cfff"))
	var ad_left := state.can_ad_revive()
	var ad_btn := _button(modal_column, "광고 보고 무료 부활 (이번 출격 1회)" if ad_left else "광고 무료 부활 사용 완료", _use_ad_revive)
	ad_btn.disabled = not ad_left
	PanelView.style_action(ad_btn, Color("52f497"))
	var give_up_btn := _button(modal_column, "결과 화면으로 이동", _decline_revive)
	PanelView.style_action(give_up_btn, Color(1.0, 0.45, 0.5))
	if not gem_btn.disabled: gem_btn.grab_focus()
	elif not ad_btn.disabled: ad_btn.grab_focus()
	else: give_up_btn.grab_focus()

func _use_gem_revive() -> void:
	if modal_kind != "revive": return
	var res := Economy.buy_revive(App.profile)
	if not bool(res.ok):
		_show_revive_prompt()
		return
	App.save_meta()
	if state.revive_from_death("gem"):
		overlay.hide()
		modal_kind = ""

func _use_ad_revive() -> void:
	if modal_kind != "revive" or not state.can_ad_revive(): return
	if state.revive_from_death("ad"):
		overlay.hide()
		modal_kind = ""

func _decline_revive() -> void:
	if modal_kind != "revive": return
	overlay.hide()
	modal_kind = ""
	state.decline_revive()

func _show_result() -> void:
	give_up_confirm = false
	if tutorial != null:
		# A tutorial has no report and no record.
		_leave_tutorial(false)
		return
	if versus_hud != null:
		# Out of a 대결: no report and no record; the match goes on and the board takes over (watching, then the result).
		App.remember_discovered(state.discovered)
		modal_kind = "versus_out"
		overlay.hide()
		versus_hud.on_human_out()
		return
	if coop_hud != null:
		# End of a 협동 match: no solo record; show the team contribution report.
		App.remember_discovered(state.discovered)
		modal_kind = "coop_result"
		overlay.hide()
		coop_hud.show_result()
		return
	App.remember_discovered(state.discovered)
	if not result_prepared:
		result_prepared = true
		result.prepare(state)
		run_meta_summary = App.settle_solo_run(state)
	_render_result()

## Starts the 대결 chosen on the menu: the bots' fields share this run's seed and difficulty (MASTER_PLAN_V2 A4 parallel fields).
func _start_versus(seed_value: int) -> void:
	state.match_mode = "versus"
	versus_match = VersusMatch.create(App.source_catalog, String(App.versus.get("mode", "1v1")), App.selected_ship, App.difficulty,
		seed_value, String(App.versus.get("bot_level", "normal")), state)
	var layer := CanvasLayer.new()
	layer.name = "VersusLayer"
	layer.layer = 30
	add_child(layer)
	versus_hud = VersusHud.new()
	versus_hud.name = "VersusHud"
	versus_hud.theme = Theme.new()
	versus_hud.theme.default_font = Fonts.ui()
	versus_hud.theme.set_font("font", "Button", Fonts.button())
	versus_hud.setup(self, versus_match)
	layer.add_child(versus_hud)

## The sabotage card taken in place of this level-up's cards (the board's button). False when the draw cannot take it now.
func take_sabotage_card(id: String) -> bool:
	if versus_match == null or modal_kind != "cards" or not card_gate_open() or not state.can_sabotage(): return false
	if not state.take_sabotage(id): return false
	if state.cards.is_empty():
		card_key = ""
		overlay.hide()
		modal_kind = ""
	else:
		_show_cards() # another level-up was waiting behind this one
	return true

## The 대결 is over: whatever the run screen had open closes under the result.
func versus_finished() -> void:
	card_key = ""
	_card_warn_edge(false, 0.0)
	if is_instance_valid(perk_picker): perk_picker.hide()
	overlay.hide()
	modal_kind = "versus_result"

## Starts the 협동 match chosen on the menu: ally bots join this RunState on one shared field (P12-01/02).
func _start_coop(seed_value: int) -> void:
	var count := int(App.coop.get("pilots", 2))
	var level := String(App.coop.get("bot_level", "normal"))
	coop_match = CoopMatch.create(state, count, App.selected_ship, seed_value, level, true)
	var layer := CanvasLayer.new()
	layer.name = "CoopLayer"
	layer.layer = 30
	add_child(layer)
	coop_hud = CoopHud.new()
	coop_hud.name = "CoopHud"
	coop_hud.theme = Theme.new()
	coop_hud.theme.default_font = Fonts.ui()
	coop_hud.theme.set_font("font", "Button", Fonts.button())
	coop_hud.setup(self, coop_match)
	layer.add_child(coop_hud)

## The 협동 match is over: close open modals under the contribution report.
func coop_finished() -> void:
	card_key = ""
	_card_warn_edge(false, 0.0)
	if is_instance_valid(perk_picker): perk_picker.hide()
	overlay.hide()
	modal_kind = "coop_result"

func _result_store() -> RefCounted:
	return ScoreStore.new(App.score_store_path)

func _result_action() -> void:
	# ENTER and the main button share this (source result_action).
	if is_instance_valid(result_input) and result.page == "identity" and not result.saved:
		result.set_player_name(result_input.text)
	var outcome: String = result.action(Time.get_ticks_msec() / 1000.0, state, _result_store(), App.source_catalog)
	if outcome == "menu":
		get_tree().change_scene_to_file("res://scenes/main.tscn")
		return
	_render_result()

func _result_switch_tab() -> void:
	result.switch_tab()
	_render_result()

func result_badge_lines() -> Array[String]:
	var lines: Array[String] = []
	var metrics: Dictionary = Badges.event_run_metrics(state)
	for badge: Dictionary in Badges.EVENT_BADGES:
		var tier := int(result.run_badges.get(badge.id, 0))
		var order: Variant = result.badge_orders.get(badge.id)
		lines.append("[%s] %s   %s   →   %s%s" % [Badges.EVENT_TIER_NAMES[tier], String(badge.name),
			Badges.event_value(badge, metrics), Badges.event_next(badge, tier), "   #%d" % int(order) if tier >= Badges.GOLD and order != null else ""])
	return lines

func _render_result() -> void:
	_clear_modal("result")
	modal_column.add_theme_constant_override("separation", 10)
	result_input = null
	if result.page == "identity":
		_render_identity()
		return
	ReportStyle.heading(modal_column, "임무 결과", "MISSION REPORT")
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 8)
	modal_column.add_child(tiles)
	var figures: Array[Label] = [
		ReportStyle.tile(tiles, "점수", Badges.with_commas(state.score), Color(0.6, 1.0, 0.7)),
		ReportStyle.tile(tiles, "생존 시간", "%.1f초" % state.elapsed, Color(0.28, 0.85, 1.0)),
		ReportStyle.tile(tiles, "레벨", "LV.%d" % state.level, Color(1.0, 0.78, 0.3)),
		ReportStyle.tile(tiles, "처치", Badges.with_commas(state.kills), Color(1.0, 0.5, 0.5)),
		ReportStyle.tile(tiles, "피해", Badges.with_commas(int(state.total_damage)), Color(0.8, 0.6, 1.0))]
	if not result.counted:
		result.counted = true
		ReportStyle.count_up(figures[0], float(state.score), func(v: float) -> String: return Badges.with_commas(int(v)))
		ReportStyle.count_up(figures[1], state.elapsed, func(v: float) -> String: return "%.1f초" % v)
		ReportStyle.count_up(figures[2], float(state.level), func(v: float) -> String: return "LV.%d" % int(v))
		ReportStyle.count_up(figures[3], float(state.kills), func(v: float) -> String: return Badges.with_commas(int(v)))
		ReportStyle.count_up(figures[4], float(state.total_damage), func(v: float) -> String: return Badges.with_commas(int(v)))
	if result.saved and result.rank > 0: ReportStyle.rank_banner(modal_column, result.rank)
	if not run_meta_summary.is_empty():
		var meta_parts: Array[String] = []
		var c_gain := int(run_meta_summary.get("coins", 0))
		var topup := int(run_meta_summary.get("first_run_topup", 0))
		if topup > 0: meta_parts.append("코인 +%d (첫 출격 보장 +%d)" % [c_gain, topup])
		else: meta_parts.append("코인 +%d" % c_gain)
		var sp_dict: Variant = run_meta_summary.get("ship_prog", {})
		if sp_dict is Dictionary:
			var sp_d: Dictionary = sp_dict
			var s_txt := "기체 XP +%d (Lv.%d)" % [int(sp_d.get("xp_gained", 0)), int(sp_d.get("level_after", 0))]
			if int(sp_d.get("reward_tickets", 0)) > 0: s_txt += " · 뽑기권 +%d" % int(sp_d.get("reward_tickets", 0))
			if bool(sp_d.get("su4_unlocked", false)): s_txt += " · 시작 강화 4 해금!"
			if bool(sp_d.get("su5_unlocked", false)): s_txt += " · 시작 강화 5 해금!"
			meta_parts.append(s_txt)
		var ch_list: Variant = run_meta_summary.get("chests", [])
		if ch_list is Array and not (ch_list as Array).is_empty():
			meta_parts.append("상자 +%d (로비 상자함)" % (ch_list as Array).size())
		var na_list: Variant = run_meta_summary.get("new_achievements", [])
		if na_list is Array and not (na_list as Array).is_empty():
			meta_parts.append("새 업적 %d개 달성!" % (na_list as Array).size())
		var meta_lbl := Label.new()
		meta_lbl.text = "   |   ".join(meta_parts)
		meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		meta_lbl.add_theme_font_size_override("font_size", 15)
		meta_lbl.add_theme_color_override("font_color", Color("ffdf7a"))
		modal_column.add_child(meta_lbl)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 10)
	modal_column.add_child(tabs)
	ReportStyle.chip(tabs, "배지", result.tab == 0, _result_set_tab.bind(0))
	ReportStyle.chip(tabs, "상세 통계", result.tab == 1, _result_set_tab.bind(1))
	var scroll := ScrollContainer.new()
	scroll.name = "ResultScroll"
	scroll.custom_minimum_size = Vector2(840, 184 if result.saved else 258) # room for rank + meta reward strip
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ReportStyle.frame(scroll)
	modal_column.add_child(scroll)
	if result.tab == 0:
		var listing := VBoxContainer.new()
		listing.name = "BadgeList"
		listing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		listing.add_theme_constant_override("separation", 5)
		scroll.add_child(listing)
		var metrics: Dictionary = Badges.event_run_metrics(state)
		var colours: Array = App.source_catalog.get("badge_tier_colors_rgb", [])
		for badge: Dictionary in Badges.EVENT_BADGES:
			var tier := int(result.run_badges.get(badge.id, 0))
			var order: Variant = result.badge_orders.get(badge.id)
			var rgb: Array = colours[tier] if tier < colours.size() else [90, 100, 110]
			ReportStyle.badge_row(listing, tier, String(Badges.EVENT_TIER_NAMES[tier]), Color8(int(rgb[0]), int(rgb[1]), int(rgb[2])), String(badge.name),
				Badges.event_value(badge, metrics), String(Badges.event_next(badge, tier)), int(order) if tier >= Badges.GOLD and order != null else -1)
	else:
		var groups := HBoxContainer.new()
		groups.name = "StatGroups"
		groups.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		groups.add_theme_constant_override("separation", 12)
		scroll.add_child(groups)
		for group: Array in Report.result_stat_groups(state, App.source_catalog, result.run_badges, true):
			ReportStyle.stat_group(groups, String(group[0]), group[1])
	result_message = Label.new()
	result_message.text = result.message
	result_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_message.add_theme_font_size_override("font_size", 17)
	result_message.add_theme_color_override("font_color", Color(1.0, 0.7, 0.55))
	result_message.custom_minimum_size = Vector2(0, 22)
	modal_column.add_child(result_message)
	ReportStyle.plate(modal_column, "메인 메뉴 / ENTER" if result.saved else "기록 입력 / ENTER", _result_action, 420.0, true).grab_focus()
	# An unsaved report can be left without a record (2026-10-30 user: 기록 남기지 않기); 기록 없이 다시 출격 stays for tests and
	# local trials (App.allow_skip_record).
	var extra := HBoxContainer.new()
	extra.alignment = BoxContainer.ALIGNMENT_CENTER
	extra.add_theme_constant_override("separation", 12)
	modal_column.add_child(extra)
	if result.saved: ReportStyle.plate(extra, "다시 출격", func() -> void: get_tree().reload_current_scene(), 300.0)
	else:
		if App.allow_skip_record: ReportStyle.plate(extra, "기록 없이 다시 출격", func() -> void: get_tree().reload_current_scene(), 300.0)
		ReportStyle.plate(extra, "기록 남기지 않기", func() -> void: get_tree().change_scene_to_file("res://scenes/main.tscn"), 300.0)

func _result_set_tab(index: int) -> void:
	result.tab = index
	_render_result()

func _render_identity() -> void:
	# One card with the nickname field (P0-03: the school event's student ID step is gone; the nickname is required).
	ReportStyle.heading(modal_column, "기록 입력", "RECORD")
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 8)
	tiles.custom_minimum_size = Vector2(620, 0)
	tiles.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	modal_column.add_child(tiles)
	ReportStyle.tile(tiles, "점수", Badges.with_commas(state.score), Color(0.6, 1.0, 0.7))
	ReportStyle.tile(tiles, "생존 시간", "%.1f초" % state.elapsed, Color(0.28, 0.85, 1.0))
	ReportStyle.tile(tiles, "레벨", "LV.%d" % state.level, Color(1.0, 0.78, 0.3))
	var card := ReportStyle.entry_card(modal_column)
	var name_field := ReportStyle.entry_line(card, "닉네임", "필수", false, true, "한글·영어·숫자 2~12자")
	name_field.text = result.player_name
	name_field.max_length = ResultFlow.NAME_LIMIT
	result_input = name_field
	result_input.name = "ResultInput"
	result_input.text_submitted.connect(func(_text: String) -> void: _result_action())
	# A focused field would spend ESC on leaving its edit mode; typing would then do nothing
	# until ENTER or a click. ESC has no meaning on this page (source result state).
	result_input.gui_input.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed("ui_cancel"): get_viewport().set_input_as_handled())
	var hint := ReportStyle.label(modal_column, "랭킹에 보일 닉네임 · 한글·영어·숫자 2~12자 · ENTER로 저장", 18, ReportStyle.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_message = Label.new()
	result_message.text = result.message
	result_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_message.add_theme_font_size_override("font_size", 18)
	result_message.add_theme_color_override("font_color", Color(1.0, 0.7, 0.55))
	result_message.custom_minimum_size = Vector2(0, 26)
	modal_column.add_child(result_message)
	ReportStyle.plate(modal_column, "저장 / ENTER", _result_action, 360.0, true)
	result_input.grab_focus()
	result_input.caret_column = result_input.text.length()

func _build_workshop_hud(root: Control) -> void:
	var bar := HBoxContainer.new()
	bar.name = "WorkshopHudBar"
	bar.position = Vector2(14, 636)
	bar.add_theme_constant_override("separation", 6)
	root.add_child(bar)

	var tag := Label.new()
	tag.text = "🛠 %s" % String(workshop_rules.get("name", "커스텀"))
	tag.add_theme_font_override("font", Fonts.ui_bold())
	tag.add_theme_font_size_override("font_size", 13)
	tag.add_theme_color_override("font_color", Color("c9a2ff"))
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(tag)

	_ws_btn_nodes.clear()
	_ws_btn_cds.clear()
	for b_v: Variant in workshop_rules.get("buttons", []):
		var bd: Dictionary = b_v
		var bid := String(bd.get("id", ""))
		var lbl := String(bd.get("label", "버튼"))
		var col := Color(String(bd.get("color", "7ce8ff")))
		var btn := Button.new()
		btn.name = "WorkshopBtn_" + bid
		btn.text = lbl
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(104, 34)
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.06, 0.08, 0.16, 0.90)
		st.border_color = col
		st.set_border_width_all(2)
		st.set_corner_radius_all(8)
		st.set_content_margin_all(6)
		btn.add_theme_stylebox_override("normal", st)
		var hv := st.duplicate()
		hv.bg_color = Color(col.r * 0.25, col.g * 0.25, col.b * 0.25, 0.95)
		btn.add_theme_stylebox_override("hover", hv)
		btn.add_theme_font_size_override("font_size", 13)
		btn.add_theme_color_override("font_color", Color.WHITE)
		btn.pressed.connect(func() -> void: _trigger_workshop_button(bid))
		bar.add_child(btn)
		_ws_btn_nodes[bid] = {"btn": btn, "label": lbl, "cooldown": float(bd.get("cooldown", 8.0))}
		_ws_btn_cds[bid] = 0.0

	_ws_banner_lbl = Label.new()
	_ws_banner_lbl.name = "WorkshopBanner"
	_ws_banner_lbl.position = Vector2(390, 96)
	_ws_banner_lbl.custom_minimum_size = Vector2(500, 28)
	_ws_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ws_banner_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_ws_banner_lbl.add_theme_font_size_override("font_size", 16)
	_ws_banner_lbl.add_theme_color_override("font_color", Color("ffdf6b"))
	_ws_banner_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ws_banner_lbl.visible = false
	root.add_child(_ws_banner_lbl)

func _trigger_workshop_button(btn_id: String) -> void:
	if state.paused or state.over or state.dying: return
	if float(_ws_btn_cds.get(btn_id, 0.0)) > 0.0: return
	var info: Dictionary = _ws_btn_nodes.get(btn_id, {})
	_ws_btn_cds[btn_id] = float(info.get("cooldown", 8.0))
	_run_workshop_rules("on_button", btn_id)

func _on_workshop_event(kind: String) -> void:
	var mapped := ""
	if kind == "enemy_kill" or kind == "kill": mapped = "on_kill"
	elif kind == "player_hit" or kind == "damage" or kind == "shield_break": mapped = "on_hit"
	elif kind == "dash": mapped = "on_dash"
	elif kind == "ultimate": mapped = "on_ult"
	if mapped != "": _run_workshop_rules(mapped, "")

func _run_workshop_rules(ev_id: String, ev_param: String) -> void:
	for r_v: Variant in workshop_rules.get("rules", []):
		var rule: Dictionary = r_v
		if String(rule.get("event", "")) != ev_id: continue
		if ev_id == "on_button" and String(rule.get("event_param", "")) != "" and String(rule.get("event_param", "")) != ev_param:
			continue
		if not Workshop.check_condition(state, rule): continue
		var msg := Workshop.execute_action(state, rule)
		if msg != "": _show_workshop_banner(msg)

func _step_workshop(dt: float) -> void:
	if _ws_banner_t > 0.0:
		_ws_banner_t = maxf(0.0, _ws_banner_t - dt)
		if _ws_banner_lbl != null: _ws_banner_lbl.visible = _ws_banner_t > 0.0
	if state.paused or state.over or state.dying: return
	for bid: String in _ws_btn_cds.keys():
		var left := maxf(0.0, float(_ws_btn_cds[bid]) - dt)
		_ws_btn_cds[bid] = left
		var info: Dictionary = _ws_btn_nodes.get(bid, {})
		var btn: Button = info.get("btn")
		if btn != null:
			btn.disabled = left > 0.0
			btn.text = "%s (%.0fs)" % [String(info.get("label", "")), ceil(left)] if left > 0.0 else String(info.get("label", ""))
	var rules: Array = workshop_rules.get("rules", [])
	for i in rules.size():
		var rule: Dictionary = rules[i]
		if String(rule.get("event", "")) != "periodic": continue
		var interval := maxf(1.0, float(String(rule.get("event_param", "5"))))
		var acc := float(_ws_periodic_acc.get(i, 0.0)) + dt
		if acc >= interval:
			acc -= interval
			if Workshop.check_condition(state, rule):
				var msg := Workshop.execute_action(state, rule)
				if msg != "": _show_workshop_banner(msg)
		_ws_periodic_acc[i] = acc

func _show_workshop_banner(msg: String) -> void:
	if _ws_banner_lbl == null: return
	_ws_banner_lbl.text = "🛠  " + msg
	_ws_banner_lbl.visible = true
	_ws_banner_t = 2.0
