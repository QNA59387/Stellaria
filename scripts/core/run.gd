extends Node2D

const State = preload("res://scripts/core/run_state.gd")
const World = preload("res://scripts/combat/world.gd")
const MusicDirector = preload("res://scripts/core/music_director.gd")
const ResultFlow = preload("res://scripts/meta/result_flow.gd")
const Report = preload("res://scripts/meta/report.gd")
const Badges = preload("res://scripts/meta/badges.gd")
const ScoreStore = preload("res://scripts/meta/score_store.gd")
const Info = preload("res://scripts/ui/info_panel.gd")
const PanelView = preload("res://scripts/ui/panel_view.gd")
const Tutorial = preload("res://scripts/ui/tutorial.gd")
const Spotlight = preload("res://scripts/ui/spotlight.gd")
var state := State.new()
var hud: Label
var health: ProgressBar
var shield_bar: ProgressBar
var experience: ProgressBar
var boss_status: VBoxContainer
var boss_label: Label
var boss_health: ProgressBar
var effects_status: Label
var overlay: PanelContainer
var modal_column: VBoxContainer
var modal_kind := ""
var panel := PanelView.new()
var give_up_confirm := false
var paused_before_panel := false
# Tutorial run (App.tutorial_mode): no result, no record, no stored discoveries.
var tutorial: RefCounted = null
var spotlight: Control
var tutorial_box: PanelContainer
var tutorial_step: Label
var tutorial_goal: Label
var chest_reveal_label: Label
var chest_confirm_button: Button
var audio: Dictionary = {}
var result := ResultFlow.new()
var result_prepared := false
var result_input: LineEdit
var result_message: Label
var music := MusicDirector.new()
var music_player: AudioStreamPlayer
var boss_markers: Array[ColorRect] = []
var death_fade: ColorRect
var death_title: Label
var death_caption: Label
const TIER_NAMES := ["일반", "희귀", "레어", "에픽", "전설", "신화", "신성", "스페셜"]
# Source main.py card_reveal_age/cards_ready for a special draw: card i starts
# at 0.35 + 0.22 * i and is ready 1.0 s later; picks are refused until then.
const SPECIAL_REVEAL_START := 0.35
const SPECIAL_REVEAL_STEP := 0.22
const SPECIAL_REVEAL_TIME := 1.0
# Source main.py boss bar: phase markers are drawn in a tint lighter than the fill.
const BOSS_MARKER_COLORS := {13:Color8(255,218,150),14:Color8(255,190,220)}
var special_card_age := 0.0
var special_card_key := ""
var special_hint: Label
var special_buttons: Array[Button] = []
# Source main.py card_reveal_age/cards_ready for a level-up draw: card i starts at
# 0.3 + 0.55 * i and is ready 1.35 s later. On a luck roulette each card is first
# revealed by a click and is ready 1.35 s after its own reveal. Chest draws use the
# select/confirm flow instead.
const CARD_REVEAL_START := 0.3
const CARD_REVEAL_STEP := 0.55
const CARD_REVEAL_TIME := 1.35
var card_age := 0.0
var card_key := ""
var manual_reveals: Array[float] = []
var card_hint: Label
var card_buttons: Array[Button] = []

func _ready() -> void:
	state.setup(App.source_catalog)
	if App.tutorial_mode:
		tutorial = Tutorial.new()
		tutorial.start(state)
	# Source main.py: meteors discovered in earlier runs stay unlocked in the codex.
	for kind: int in App.discovered: state.discovered[kind] = true
	panel.setup(state, App.source_catalog, state.discovered, true)
	panel.tab_selected.connect(_show_panel)
	panel.resume_requested.connect(_resume)
	panel.give_up_requested.connect(_ask_give_up)
	var world := World.new()
	world.name = "World"
	add_child(world)
	world.bind(state)
	_build_ui()
	state.cards_requested.connect(_show_cards)
	state.finished.connect(_show_result)
	_build_audio()
	_update_hud()

func _build_audio() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for kind: String in ["ambient", "shoot", "enemy_shoot", "sniper", "laser", "shield_cast", "hit", "kill", "xp"]:
		var player := AudioStreamPlayer.new()
		var file: String = {"shoot": "shot", "enemy_shoot": "enemy-shot", "shield_cast":"shield-cast"}.get(kind, kind)
		player.stream = load("res://assets/audio/%s.wav" % file)
		player.volume_db = -22 if kind == "ambient" else (-13 if kind == "shoot" else -8)
		add_child(player)
		audio[kind] = player
	state.event.connect(func(kind: String) -> void:
		if audio.has(kind): audio[kind].play())
	var ambient: AudioStreamPlayer = audio.ambient
	ambient.finished.connect(ambient.play)
	ambient.play()
	# One music player for the whole run; MusicDirector decides the track.
	music_player = AudioStreamPlayer.new()
	music_player.name = "Music"
	music_player.volume_db = linear_to_db(MusicDirector.VOLUME)
	music_player.finished.connect(music_player.play)
	add_child(music_player)
	if not music.key.is_empty(): _play_music()

func _update_music() -> void:
	# Polled every frame like source on_update; request() is true only on a real change.
	if music.request(MusicDirector.key_for_state(state)): _play_music()

func _play_music() -> void:
	if not is_instance_valid(music_player): return # Headless tests: selection only, no audio.
	var path := MusicDirector.stream_path(music.key)
	music_player.stop()
	music_player.stream = load(path) if ResourceLoader.exists(path) else null
	if music_player.stream != null: music_player.play()

func _release_audio() -> void:
	if is_instance_valid(music_player):
		music_player.stop()
		music_player.stream = null
	for player: AudioStreamPlayer in audio.values():
		player.stop()
		player.stream = null
	audio.clear()

func _exit_tree() -> void:
	_release_audio()

func _physics_process(dt: float) -> void:
	# Reveal clocks stand still while the pause panel covers the cards.
	if modal_kind != "cards": pass
	elif state.special_draw: special_card_age += dt
	elif not state.cards.is_empty(): card_age += dt
	_update_music()
	state.advance_frame(dt, Input.get_vector("move_left", "move_right", "move_up", "move_down"), get_global_mouse_position())
	if tutorial != null:
		tutorial.update(dt)
		_update_tutorial()
	_update_hud()

func _input(event: InputEvent) -> void:
	# The report's and the panel's buttons hold keyboard focus, so TAB and the arrows would move
	# that focus (and a following ENTER would press another button) instead of switching the tab.
	if event.is_echo(): return
	var step := 0
	if event.is_action_pressed("ui_left"): step = -1
	elif event.is_action_pressed("switch_report") or event.is_action_pressed("ui_right"): step = 1
	if step == 0: return
	if modal_kind == "result" and result.page == "stats": _result_switch_tab()
	elif not state.over and state.paused and not give_up_confirm and PanelView.is_panel(modal_kind): _show_panel(panel.next_tab(step))
	else: return
	get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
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
	if state.paused and PanelView.is_panel(modal_kind) and not event.is_echo() and (event.is_action_pressed("give_up") or event.is_action_pressed("confirm_action")):
		# Source pause keys: Q asks to give up, ENTER closes like ESC.
		if event.is_action_pressed("give_up"): _ask_give_up()
		else: _resume()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause_codex") and not event.is_echo() and not state.over:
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
	elif PanelView.is_panel(modal_kind):
		return
	elif not state.cards.is_empty():
		for i in 3:
			if event.is_action_pressed("select_card_%d" % (i + 1)) and not event.is_echo():
				_select_card(i)
				get_viewport().set_input_as_handled()
				break
	elif not state.over and not state.paused and event.is_action_pressed("move_to_pointer"):
		state.destination = get_global_mouse_position().clamp(State.BOUNDS.position, State.BOUNDS.end)
		get_viewport().set_input_as_handled()

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ui_theme := Theme.new()
	ui_theme.default_font = load("res://assets/fonts/BMHANNAPro.ttf")
	ui_theme.default_font_size = 20
	root.theme = ui_theme
	layer.add_child(root)
	var top := PanelContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 88
	root.add_child(top)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]: margin.add_theme_constant_override("margin_" + side, 10)
	top.add_child(margin)
	var column := VBoxContainer.new()
	margin.add_child(column)
	var row := HBoxContainer.new()
	column.add_child(row)
	hud = Label.new()
	hud.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(hud)
	# Mouse only: with keyboard focus it could be reached from a modal that covers it.
	_button(row, "일시정지 / ESC", _show_pause).focus_mode = Control.FOCUS_NONE
	var bars := HBoxContainer.new()
	bars.add_theme_constant_override("separation", 14)
	column.add_child(bars)
	health = _bar(bars, "체력", Color("ff6981"))
	shield_bar = _bar(bars, "보호막", Color("edf5ff"))
	experience = _bar(bars, "경험치", Color("66e8bb"))
	var hint := Label.new()
	hint.text = "WASD / 방향키 · 좌클릭 이동  |  자동 사격  |  H 도감  |  P 확률  |  ESC 일시정지"
	hint.add_theme_font_size_override("font_size", 15)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -22
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hint)
	effects_status = Label.new()
	effects_status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	effects_status.offset_top = -44
	effects_status.offset_bottom = -22
	effects_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	effects_status.add_theme_font_size_override("font_size", 15)
	effects_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(effects_status)
	boss_status = VBoxContainer.new()
	boss_status.name = "BossStatus"
	boss_status.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	boss_status.offset_left = 240; boss_status.offset_right = -240
	boss_status.offset_top = 94; boss_status.offset_bottom = 150
	boss_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(boss_status)
	boss_label = Label.new()
	boss_label.name = "BossLabel"
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_label.add_theme_font_size_override("font_size",18)
	boss_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_status.add_child(boss_label)
	boss_health = ProgressBar.new()
	boss_health.name = "BossHealth"
	boss_health.show_percentage = false
	boss_health.custom_minimum_size.y = 14
	boss_health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var boss_fill := StyleBoxFlat.new()
	boss_fill.bg_color = Color.WHITE
	boss_health.add_theme_stylebox_override("fill",boss_fill)
	boss_status.add_child(boss_health)
	for i in 2:
		var marker := ColorRect.new()
		marker.name = "PhaseMarker%d" % i
		marker.color = Color(1,1,1,0.9)
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.hide()
		boss_health.add_child(marker)
		boss_markers.append(marker)
	# Death sequence presentation (source main.py: dark fade, SIGNAL LOST).
	death_fade = ColorRect.new()
	death_fade.name = "DeathFade"
	death_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	death_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	death_fade.color = Color(8/255.0,4/255.0,12/255.0,0)
	death_fade.hide()
	root.add_child(death_fade)
	if tutorial != null: _build_tutorial_ui(root)
	death_title = Label.new()
	death_title.text = "SIGNAL LOST"
	death_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	death_title.offset_bottom = -64
	death_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	death_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	death_fade.add_child(death_title)
	death_caption = Label.new()
	death_caption.text = "전투기 격추"
	death_caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	death_caption.offset_top = 32
	death_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	death_caption.add_theme_font_size_override("font_size",16)
	death_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	death_fade.add_child(death_caption)
	overlay = PanelContainer.new()
	overlay.name = "ModalUI"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.035, 0.065, 0.96)
	overlay.add_theme_stylebox_override("panel", style)
	root.add_child(overlay)
	var center := CenterContainer.new()
	overlay.add_child(center)
	modal_column = VBoxContainer.new()
	modal_column.custom_minimum_size.x = 840
	modal_column.add_theme_constant_override("separation", 20)
	center.add_child(modal_column)
	overlay.hide()

func _bar(parent: Node, title: String, color: Color) -> ProgressBar:
	var label := Label.new()
	label.text = title
	parent.add_child(label)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(180, 20)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.show_percentage = false
	var style := StyleBoxFlat.new()
	style.bg_color = color
	bar.add_theme_stylebox_override("fill", style)
	parent.add_child(bar)
	return bar

func _update_hud() -> void:
	hud.text = "%02d:%02d   점수 %d   Lv.%d   처치 %d   콤보 %d   체력 %d/%d   보호막 %s" % [int(state.elapsed / 60), int(state.elapsed) % 60, state.score, state.level, state.kills, state.combo, ceili(state.hp), int(state.max_hp), ("%.1f초" % state.shield_lock) if state.shield_lock > 0 else ("%d" % ceili(state.shield))]
	health.max_value = state.max_hp
	health.value = state.hp
	shield_bar.max_value = state.stat("shield")
	shield_bar.value = state.shield
	shield_bar.modulate = Color("343b49") if state.shield_lock > 0 else Color.WHITE
	experience.max_value = state.next_xp
	experience.value = state.xp
	var boss: Dictionary = State.BossFlow.current(state)
	boss_status.visible = not state.over
	death_fade.visible = state.dying
	if state.dying:
		var progress: float = clampf(1.0-state.death_timer/State.DEATH_DURATION,0,1)
		var pulse := 0.5+0.5*sin(Time.get_ticks_msec()/1000.0*9)
		death_fade.color.a = minf(210,progress*240)/255.0
		death_title.add_theme_font_size_override("font_size",int(44+progress*18))
		death_title.modulate = Color(1,48/255.0,58/255.0,minf(1,progress*1.35)*pulse)
		death_caption.modulate = Color(180/255.0,190/255.0,210/255.0,180/255.0*progress)
	boss_label.text = State.BossFlow.status_text(state)
	if not boss.is_empty() and state.boss_intro > 0: boss_label.text = "BOSS 출현 · "+boss_label.text
	boss_health.visible = not boss.is_empty()
	if not boss.is_empty():
		boss_health.max_value = boss.max_hp
		boss_health.value = maxf(0,boss.hp)
		# self_modulate tints the bar only. `modulate` would also tint the child phase
		# markers with the fill colour and hide them on the filled part of the bar.
		boss_health.self_modulate = State.BossFlow.COLORS[int(boss.kind)]
	var thresholds: Array = [] if boss.is_empty() else State.BossFlow.PHASE_THRESHOLDS[int(boss.kind)]
	for i in boss_markers.size():
		boss_markers[i].visible = i < thresholds.size()
		if i < thresholds.size():
			boss_markers[i].color = BOSS_MARKER_COLORS[int(boss.kind)]
			boss_markers[i].size = Vector2(3,boss_health.size.y)
			boss_markers[i].position = Vector2(boss_health.size.x*float(thresholds[i])-1.5,0)
	var active: Array[String] = []
	for kind: String in state.active_buffs:
		active.append("%s %.1f초" % [State.Effects.BUFF_NAMES[kind], float(state.active_buffs[kind])])
	if state.phase_charges > 0: active.append("위상 방어 %d회" % state.phase_charges)
	var unclaimed := 0
	for reward: Dictionary in state.pending_special_rewards:
		if not bool(reward.get("claimed", false)): unclaimed += 1
	if unclaimed > 0: active.append("스페셜 상자 %d개 · 상자에 닿아 획득" % unclaimed)
	if state.card_rerolls > 0: active.append("재추첨 %d회" % state.card_rerolls)
	if state.wish_tokens > 0: active.append("소원 %d회" % state.wish_tokens)
	if state.combo_guards > 0: active.append("콤보 보호 %d회" % state.combo_guards)
	effects_status.text = " · ".join(active)
	if is_instance_valid(chest_reveal_label) and state.chest_choices and state.chest_selected >= 0:
		var remaining: float = maxf(0, State.Progression.CHEST_CONFIRM_TIME-state.chest_reveal_timer)
		chest_reveal_label.text = "카드 공개 완료" if remaining <= 0 else "카드 공개 중… %.1f초" % remaining
		chest_confirm_button.disabled = remaining > 0
	if not state.cards.is_empty() and not state.special_draw and not state.chest_choices and is_instance_valid(card_hint):
		var pickable := _cards_ready()
		card_hint.text = _card_help_text(pickable)
		for i in card_buttons.size():
			if is_instance_valid(card_buttons[i]): card_buttons[i].disabled = not pickable and not _needs_reveal(i)
	if state.special_draw and is_instance_valid(special_hint):
		var revealed := _special_ready()
		special_hint.text = "스페셜 효과를 3번 선택하세요 · %d/%d" % [state.special_picks, State.SPECIAL_PICKS] if revealed else "스페셜 카드 공개 중…"
		for button: Button in special_buttons:
			if is_instance_valid(button): button.disabled = not revealed

func _clear_modal(kind: String) -> void:
	modal_kind = kind
	for child: Node in modal_column.get_children():
		modal_column.remove_child(child)
		child.queue_free()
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
	_clear_modal("cards")
	if state.special_draw:
		_show_special_cards()
		return
	special_card_key = ""
	var key := "%d:%s:" % [state.level,state.chest_choices]
	for shown_card: Dictionary in state.cards: key += String(shown_card.id) + ","
	if key != card_key:
		# A new draw or a reroll restarts the reveal clock (source card_key / reroll_card).
		card_key = key
		card_age = 0.0
		manual_reveals.clear()
		for i in state.cards.size(): manual_reveals.append(-1.0)
	var title := "TREASURE CHEST" if state.chest_choices else ("행운 추첨 ×10" if state.luck_roulette else "LEVEL UP")
	_label(title + "  /  레벨 %d" % state.level, 36)
	card_hint = Label.new()
	card_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_hint.add_theme_font_size_override("font_size", 20)
	card_hint.text = _card_help_text(_cards_ready())
	modal_column.add_child(card_hint)
	card_buttons.clear()
	var tier_names := TIER_NAMES
	var shown: Array = range(state.cards.size()) if state.chest_selected < 0 else [state.chest_selected]
	for i: int in shown:
		var card: Dictionary = state.cards[i]
		var description := String(card.description).replace("+", "+ ")
		var tier := clampi(int(card.tier), 0, tier_names.size() - 1)
		var face := "%d   [%s] %s   [%d/%d]\n%s" % [i + 1, tier_names[tier], card.name, int(state.owned.get(card.id, 0)), int(card.cap), description]
		if _needs_reveal(i): face = "%d   ???\n클릭 또는 %d 키로 공개" % [i + 1, i + 1]
		var button := _button(modal_column, face, _select_card.bind(i))
		button.custom_minimum_size.y = 84
		button.disabled = state.chest_selected >= 0 or (not state.chest_choices and not _cards_ready() and not _needs_reveal(i))
		card_buttons.append(button)
		button.gui_input.connect(_card_gui_input.bind(i))
		if i == 0: button.grab_focus()
	if state.chest_choices and state.chest_selected >= 0:
		chest_reveal_label = Label.new()
		chest_reveal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		modal_column.add_child(chest_reveal_label)
		chest_confirm_button = _button(modal_column,"선택 확정",_confirm_chest_card)
		chest_confirm_button.disabled = true
	_label("카드 수치·중첩 제한은 원본 카탈로그 기준", 17)

func _show_special_cards() -> void:
	# Tier-7 chest: three immediate picks, no confirm button (source apply_special).
	var key := ""
	for card: Dictionary in state.cards: key += String(card.id) + ","
	if key != special_card_key:
		special_card_key = key
		special_card_age = 0.0
	_label("SPECIAL CHEST  /  레벨 %d" % state.level, 36)
	special_hint = Label.new()
	special_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	special_hint.add_theme_font_size_override("font_size", 20)
	modal_column.add_child(special_hint)
	special_buttons.clear()
	for i in state.cards.size():
		var card: Dictionary = state.cards[i]
		var stage := int(state.owned.get(card.id, 0))
		var button := _button(modal_column, "%d   [%s] %s   %d단계 / 최대 %d단계\n%s\n%s" % [i + 1, TIER_NAMES[7], card.name, stage, int(card.cap), card.description, State.CardRules.special_stage_text(card, stage)], _select_card.bind(i))
		button.custom_minimum_size.y = 108
		button.disabled = true
		special_buttons.append(button)
	_label("선택 즉시 적용 · 한 상자에서 3번 강화", 17)

func _special_ready() -> bool:
	return special_card_age >= SPECIAL_REVEAL_START + SPECIAL_REVEAL_STEP * maxi(0, state.cards.size() - 1) + SPECIAL_REVEAL_TIME

func _card_gui_input(event: InputEvent, index: int) -> void:
	# Right-click reroll (source main.py on_mouse_press / engine.py reroll_card).
	if event.is_action_pressed("reroll_card") and not event.is_echo() and state.reroll_card(index):
		get_viewport().set_input_as_handled()
		_show_cards()

func _needs_reveal(index: int) -> bool:
	# Luck-roulette cards stay face down until clicked.
	return state.luck_roulette and not state.chest_choices and not state.special_draw and index >= 0 and index < manual_reveals.size() and manual_reveals[index] < 0

func _cards_ready() -> bool:
	if state.cards.is_empty() or state.special_draw: return false
	if state.chest_choices: return true
	if state.luck_roulette:
		for started: float in manual_reveals:
			if started < 0 or card_age - started < CARD_REVEAL_TIME: return false
		return manual_reveals.size() == state.cards.size()
	return card_age >= CARD_REVEAL_START + CARD_REVEAL_STEP * maxi(0, state.cards.size() - 1) + CARD_REVEAL_TIME

func _card_help_text(pickable: bool) -> String:
	var text := "카드 한 장을 선택하세요 · 선택 중에는 전투가 멈춥니다"
	if not state.chest_choices and not pickable:
		text = "3장을 모두 공개하세요 · 클릭 또는 1 / 2 / 3" if state.luck_roulette and manual_reveals.has(-1.0) else "카드 공개 중…"
	if state.card_rerolls > 0: text += " · 우클릭 재추첨 %d회" % state.card_rerolls
	return text

func _select_card(index: int) -> void:
	if state.special_draw:
		if not _special_ready(): return
		if state.apply_special(index):
			if state.special_draw: _show_cards()
			elif state.cards.is_empty():
				special_card_key = ""
				overlay.hide()
				modal_kind = ""
		return
	if state.chest_choices:
		if state.select_chest_card(index): _show_cards()
		return
	if _needs_reveal(index):
		manual_reveals[index] = card_age
		_show_cards()
		return
	if not _cards_ready(): return
	if state.choose_card(index) and state.cards.is_empty():
		card_key = ""
		overlay.hide()
		modal_kind = ""

func _confirm_chest_card() -> void:
	# A level-up queued behind the chest is drawn inside confirm_chest_card() and
	# has already rebuilt the modal; hide it only when no draw is waiting.
	if state.confirm_chest_card() and state.cards.is_empty():
		overlay.hide()
		modal_kind = ""

func _show_pause() -> void:
	_show_panel(Info.PAUSE)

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
	if tutorial == null: App.remember_discovered(state.discovered)
	_clear_modal(PanelView.kind(tab))
	panel.fill(modal_column, tab)

## Source give_up_confirm: Q on the pause panel asks first; Q or ENTER confirms, ESC cancels.
func _ask_give_up() -> void:
	if state.over or state.dying or not state.paused or not PanelView.is_panel(modal_kind): return
	give_up_confirm = true
	_clear_modal("give_up")
	_label("출격을 포기할까요?", 34)
	_label("지금까지의 기록으로 결과 화면으로 이동합니다.", 20)
	_button(modal_column, "포기하고 결과 보기 / Q · ENTER", _confirm_give_up).grab_focus()
	# ENTER always confirms here (source), so focus must not be able to rest on cancel.
	_button(modal_column, "취소 / ESC", _show_panel.bind(Info.PAUSE)).focus_mode = Control.FOCUS_NONE

func _confirm_give_up() -> void:
	if not give_up_confirm: return
	give_up_confirm = false
	if tutorial != null:
		_leave_tutorial(false)
		return
	state.finish()

func _resume() -> void:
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
	var skip := Button.new()
	skip.name = "SkipTutorial"
	skip.text = "건너뛰고 출격"
	skip.focus_mode = Control.FOCUS_NONE
	skip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	skip.pressed.connect(_leave_tutorial.bind(true))
	row.add_child(skip)

func _update_tutorial() -> void:
	if not is_instance_valid(tutorial_box): return
	# The pause panel fills the screen; the goal line returns when it closes.
	tutorial_box.visible = not PanelView.is_panel(modal_kind) and modal_kind != "give_up"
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

func _show_result() -> void:
	give_up_confirm = false
	if tutorial != null:
		# A tutorial has no report and no record.
		_leave_tutorial(false)
		return
	App.remember_discovered(state.discovered)
	if not result_prepared:
		result_prepared = true
		result.prepare(state)
	_render_result()

func _result_store() -> RefCounted:
	return ScoreStore.new(App.score_store_path)

func _result_action() -> void:
	# ENTER and the main button share this (source result_action).
	if is_instance_valid(result_input) and result.page == "identity" and not result.saved:
		if result.input_stage == "id": result.set_student_id(result_input.text)
		else: result.set_player_name(result_input.text)
	var outcome: String = result.action(Time.get_ticks_msec() / 1000.0, state, _result_store(), App.source_catalog)
	if outcome == "menu":
		get_tree().change_scene_to_file("res://scenes/main.tscn")
		return
	_render_result()

func _result_switch_tab() -> void:
	result.switch_tab()
	_render_result()

func _result_text_changed(text: String) -> void:
	# The ID field accepts digits only; the name field is limited by max_length.
	if result.input_stage != "id" or not is_instance_valid(result_input): return
	var accepted: String = result.set_student_id(text)
	if accepted != text:
		result_input.text = accepted
		result_input.caret_column = accepted.length()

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
	result_input = null
	if result.page == "identity":
		_render_identity()
		return
	_label("MISSION REPORT", 34)
	_label("%s점  ·  %.1f초  ·  LEVEL %d  ·  처치 %s  ·  피해 %s" % [Badges.with_commas(state.score), state.elapsed, state.level, Badges.with_commas(state.kills), Badges.with_commas(int(state.total_damage))], 17)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	modal_column.add_child(tabs)
	_button(tabs, "배지%s" % ("  ◀" if result.tab == 0 else ""), _result_set_tab.bind(0))
	_button(tabs, "상세 통계%s" % ("  ◀" if result.tab == 1 else ""), _result_set_tab.bind(1))
	var scroll := ScrollContainer.new()
	scroll.name = "ResultScroll"
	scroll.custom_minimum_size = Vector2(840, 300)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	modal_column.add_child(scroll)
	if result.tab == 0:
		var listing := Label.new()
		listing.name = "BadgeList"
		listing.text = "\n".join(result_badge_lines())
		listing.add_theme_font_size_override("font_size", 17)
		scroll.add_child(listing)
	else:
		var groups := HBoxContainer.new()
		groups.name = "StatGroups"
		groups.add_theme_constant_override("separation", 18)
		scroll.add_child(groups)
		for group: Array in Report.result_stat_groups(state, App.source_catalog, result.run_badges, true):
			var block := Label.new()
			var text := "■ %s" % String(group[0])
			for pair: Array in group[1]: text += "\n%s  %s" % [pair[0], pair[1]]
			block.text = text
			block.add_theme_font_size_override("font_size", 15)
			groups.add_child(block)
	result_message = Label.new()
	result_message.text = result.message
	result_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_message.add_theme_font_size_override("font_size", 17)
	modal_column.add_child(result_message)
	_label("TAB / ← → 로 배지와 상세 통계 전환", 14)
	_button(modal_column, "메인 메뉴 / ENTER" if result.saved else "기록 입력 / ENTER", _result_action).grab_focus()
	# Source: an unsaved report can only be left through the record entry. The two extra
	# buttons exist for tests and local trials only (App.allow_skip_record).
	if result.saved or App.allow_skip_record:
		_button(modal_column, "다시 출격" if result.saved else "기록 없이 다시 출격", func() -> void: get_tree().reload_current_scene())
	if not result.saved and App.allow_skip_record: _button(modal_column, "기록 없이 메인 메뉴", func() -> void: get_tree().change_scene_to_file("res://scenes/main.tscn"))

func _result_set_tab(index: int) -> void:
	result.tab = index
	_render_result()

func _render_identity() -> void:
	var id_stage: bool = result.input_stage == "id"
	_label("기록 입력", 34)
	_label("학번 숫자 5자리를 입력하고 ENTER" if id_stage else "이름을 입력하고 ENTER (최대 12자) · 학번 %s" % result.student_id, 18)
	result_input = LineEdit.new()
	result_input.name = "ResultInput"
	result_input.text = result.student_id if id_stage else result.player_name
	result_input.max_length = ResultFlow.ID_LENGTH if id_stage else ResultFlow.NAME_LIMIT
	result_input.placeholder_text = "00000" if id_stage else "이름"
	result_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_input.custom_minimum_size = Vector2(360, 48)
	result_input.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	result_input.text_changed.connect(_result_text_changed)
	result_input.text_submitted.connect(func(_text: String) -> void: _result_action())
	# A focused field would spend ESC on leaving its edit mode; typing would then do nothing
	# until ENTER or a click. ESC has no meaning on this page (source result state).
	result_input.gui_input.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed("ui_cancel"): get_viewport().set_input_as_handled())
	modal_column.add_child(result_input)
	result_message = Label.new()
	result_message.text = result.message
	result_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_message.add_theme_font_size_override("font_size", 17)
	modal_column.add_child(result_message)
	_button(modal_column, "다음 / ENTER" if id_stage else "저장 / ENTER", _result_action)
	result_input.grab_focus()
	result_input.caret_column = result_input.text.length()
