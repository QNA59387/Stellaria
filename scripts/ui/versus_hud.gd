extends Control
## The run screen's 대결 layer (MASTER_PLAN_V2 P11-02/03): the progress board (every player's score, level, health, boss stage and
## the time left, refreshed as the match relays it), the sabotage effects on the player's own ship, the sabotage card above the
## level-up cards, watching once the player is out (with fast-forward), and the result. The run screen (run.gd) creates it for a
## 대결 and calls step() once a frame. A plain first version: the UI redesign (P8-00/01) will restyle it.

const Rules = preload("res://scripts/mp/versus_rules.gd")
const Sabotage = preload("res://scripts/mp/sabotage.gd")
const Ships = preload("res://scripts/core/ships.gd")

const BOSS_STAGE_NAMES := ["", "중간 보스 격파", "최종 보스 전투", "최종 보스 격파"]
const TEAM_COLORS := [Color(0.45, 0.85, 1.0), Color(1.0, 0.55, 0.5), Color(0.6, 1.0, 0.6), Color(1.0, 0.85, 0.45)]

var run: Node
var versus: RefCounted
var board: PanelContainer
var board_rows: VBoxContainer
var clock_label: Label
var hit_label: Label
var sabotage_panel: PanelContainer
var sabotage_button: Button
var sabotage_id := ""
var watch_panel: PanelContainer
var watch_rows: VBoxContainer
var fast_button: Button
var result_panel: PanelContainer
var shown_result := false

func setup(run_screen: Node, match_ref: RefCounted) -> void:
	run = run_screen
	versus = match_ref

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Top left: the right side holds the score and the ship's plates.
	board = _panel(Color(0.02, 0.05, 0.1, 0.72))
	board.position = Vector2(12, 34)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(board)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	board.add_child(column)
	clock_label = _text(column, "", 15, Color(0.7, 0.9, 1.0))
	board_rows = VBoxContainer.new()
	board_rows.add_theme_constant_override("separation", 2)
	column.add_child(board_rows)
	hit_label = _text(self, "", 18, Color(1.0, 0.62, 0.45))
	hit_label.anchor_left = 0.5; hit_label.anchor_right = 0.5
	hit_label.offset_left = -300; hit_label.offset_right = 300; hit_label.offset_top = 96
	hit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# The sabotage card: a wide plate under the level-up cards (the heading and the hint sit above them), shown while an
	# ordinary level-up draw is open.
	sabotage_panel = _panel(Color(0.18, 0.03, 0.06, 0.92))
	sabotage_panel.anchor_left = 0.5; sabotage_panel.anchor_right = 0.5
	sabotage_panel.anchor_top = 1.0; sabotage_panel.anchor_bottom = 1.0
	sabotage_panel.offset_left = -330; sabotage_panel.offset_right = 330; sabotage_panel.offset_top = -104; sabotage_panel.offset_bottom = -26
	sabotage_panel.visible = false
	add_child(sabotage_panel)
	sabotage_button = Button.new()
	sabotage_button.custom_minimum_size = Vector2(640, 58)
	sabotage_button.add_theme_font_size_override("font_size", 19)
	sabotage_button.pressed.connect(_take_sabotage)
	sabotage_panel.add_child(sabotage_button)
	refresh_board()

func _panel(color: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	style.border_color = Color(0.35, 0.75, 1.0, 0.45)
	style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", style)
	return panel

## A panel in the middle of the screen, as tall as its contents.
func _centred(panel: PanelContainer) -> void:
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	holder.add_child(panel)

func _text(parent: Node, text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

static func ship_name(id: String) -> String:
	return String(Ships.by_id(id).get("name", id))

static func clock_text(seconds: float) -> String:
	var s := maxi(0, ceili(seconds))
	return "%d:%02d" % [s / 60, s % 60]

## One frame: the match moves on, and the board, the sabotage card and the overlays follow it.
func step(dt: float) -> void:
	if versus == null or bool(versus.continued_solo): return
	versus.advance(dt)
	refresh_board()
	_refresh_hits()
	_refresh_sabotage_card()
	if watch_panel != null: _refresh_watch()
	if versus.over and not shown_result: show_result()

func refresh_board() -> void:
	if versus == null or board_rows == null: return
	var tlim := float(versus.rules.time_limit)
	if tlim > 0.0:
		var left := tlim - float(versus.clock)
		clock_label.text = "대결  %s  ·  남은 시간 %s" % [Rules.MODE_NAMES.get(versus.mode, versus.mode), clock_text(left)]
	else:
		var esc := Rules.escalation_hp_scale(float(versus.clock))
		clock_label.text = "대결  %s  ·  %s  ·  적 증폭 ×%.1f" % [Rules.MODE_NAMES.get(versus.mode, versus.mode), clock_text(float(versus.clock)), esc]
	_fill_rows(board_rows, 14)

func _fill_rows(rows: VBoxContainer, size: int) -> void:
	for child: Node in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	var ordered: Array = versus.progress.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.score) > int(b.score))
	var team_mode: bool = versus.mode == "2v2"
	if team_mode:
		for row: Dictionary in versus.standings():
			_text(rows, "팀 %d  %s점" % [int(row.team) + 1, _grouped(int(row.score))], size, TEAM_COLORS[int(row.team) % TEAM_COLORS.size()])
	for entry: Dictionary in ordered:
		var state := "탈락" if bool(entry.out) else "HP %d%%" % roundi(float(entry.hp) * 100.0)
		var stage := String(BOSS_STAGE_NAMES[int(entry.boss_stage)])
		var line := "%s (%s)  %s점  Lv %d  %s" % [entry.name, ship_name(String(entry.ship)), _grouped(int(entry.score)), int(entry.level), state]
		if stage != "": line += "  ·  " + stage
		var colour: Color = TEAM_COLORS[int(entry.team) % TEAM_COLORS.size()] if team_mode else (Color(1, 1, 1) if bool(entry.human) else Color(0.8, 0.86, 0.95))
		if bool(entry.out): colour = colour.darkened(0.45)
		_text(rows, line, size, colour)

static func _grouped(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out

func _refresh_hits() -> void:
	var h: Dictionary = versus.human()
	if h.is_empty() or bool(h.state.over) or (run != null and String(run.get("modal_kind")) != ""):
		hit_label.text = "" # hidden under the cards and panels (it would sit on their heading)
		return
	var parts: Array[String] = []
	for effect: Dictionary in h.state.sabotage:
		parts.append("%s %d초" % [Sabotage.card_name(String(effect.id)), ceili(maxf(0.0, float(effect.until) - float(h.state.elapsed)))])
	hit_label.text = "" if parts.is_empty() else "방해 받는 중:  " + "  ·  ".join(parts)

func _refresh_sabotage_card() -> void:
	var h: Dictionary = versus.human()
	var open: bool = not h.is_empty() and run != null and String(run.get("modal_kind")) == "cards" and bool(h.state.can_sabotage()) and not versus.over
	sabotage_panel.visible = open
	if not open:
		sabotage_id = ""
		return
	var id := Sabotage.offer(h.state)
	if id != sabotage_id:
		sabotage_id = id
		sabotage_button.text = "방해 카드  ·  %s\n%s  (이번 레벨 업 카드 대신)" % [Sabotage.card_name(id), Sabotage.card_line(id)]

func _take_sabotage() -> void:
	if sabotage_id == "" or run == null: return
	if run.take_sabotage_card(sabotage_id): sabotage_panel.visible = false

## The player is out: the match goes on; the board moves to the middle with a fast-forward switch.
func on_human_out() -> void:
	if watch_panel != null or shown_result: return
	if versus.over:
		show_result()
		return
	versus._refresh_progress() # the board shows the player out at once
	watch_panel = _panel(Color(0.02, 0.04, 0.09, 0.9))
	watch_panel.custom_minimum_size = Vector2(600, 0)
	_centred(watch_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	watch_panel.add_child(column)
	var title := _text(column, "탈락했어요. 대결은 계속돼요", 28, Color(1.0, 0.9, 0.9))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	watch_rows = VBoxContainer.new()
	column.add_child(watch_rows)
	fast_button = Button.new()
	fast_button.custom_minimum_size = Vector2(0, 46)
	fast_button.pressed.connect(func() -> void:
		versus.speed = 1.0 if versus.speed > 1.0 else float(versus.rules.fast_forward)
		_refresh_watch())
	column.add_child(fast_button)
	var leave := Button.new()
	leave.text = "메뉴로 (대결 나가기)"
	leave.custom_minimum_size = Vector2(0, 42)
	leave.pressed.connect(_to_menu)
	column.add_child(leave)
	board.visible = false
	versus.speed = float(versus.rules.fast_forward) # watching starts fast; the button slows it down
	fast_button.grab_focus()
	_refresh_watch()

func _refresh_watch() -> void:
	var tlim := float(versus.rules.time_limit)
	var time_str := ("남은 시간 " + clock_text(tlim - float(versus.clock))) if tlim > 0.0 else ("경과 " + clock_text(float(versus.clock)))
	fast_button.text = ("빨리 감기 끄기" if versus.speed > 1.0 else "빨리 감기 (×%d)" % int(versus.rules.fast_forward)) + "  ·  " + time_str
	_fill_rows(watch_rows, 19)

func show_result() -> void:
	shown_result = true
	sabotage_panel.visible = false
	board.visible = false
	hit_label.text = ""
	if watch_panel != null:
		watch_panel.get_parent().queue_free()
		watch_panel = null
	var h: Dictionary = versus.human()
	var can_continue := not h.is_empty() and not bool(h.state.over)
	if can_continue:
		# Keep state alive (paused only!) so the winner can choose '계속 이어하기' into solo survival!
		h.state.paused = true
	if run != null and run.has_method("versus_finished"): run.versus_finished()
	result_panel = _panel(Color(0.02, 0.04, 0.09, 0.95))
	result_panel.custom_minimum_size = Vector2(600, 0)
	result_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_centred(result_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	result_panel.add_child(column)
	var outcome: String = versus.human_outcome()
	var headline: String = {"win": "승리", "lose": "패배", "draw": "무승부"}.get(outcome, "대결 종료")
	var colour: Color = {"win": Color(0.6, 1.0, 0.7), "lose": Color(1.0, 0.6, 0.6), "draw": Color(1.0, 0.92, 0.6)}.get(outcome, Color.WHITE)
	var title := _text(column, headline, 44, colour)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var reason_kr := String({"time": "시간이 다 돼서", "elimination": "상대가 모두 탈락해서", "all_out": "모두 탈락해서"}.get(String(versus.end_reason), "대결이"))
	var why := "%s 끝났어요" % reason_kr
	var sub := _text(column, why, 19, Color(0.78, 0.86, 0.95))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rows := VBoxContainer.new()
	column.add_child(rows)
	for row: Dictionary in versus.standings():
		var names: Array[String] = []
		for i: int in row.players:
			var p: Dictionary = versus.players[i]
			names.append("%s (%s) %s점" % [p.name, ship_name(String(p.ship)), _grouped(int(p.state.score))])
		var label := "%d위  %s" % [int(row.rank), "  ·  ".join(names)]
		if versus.mode == "2v2": label = "%d위  팀 %d  %s점  —  %s" % [int(row.rank), int(row.team) + 1, _grouped(int(row.score)), "  ·  ".join(names)]
		_text(rows, label, 19, TEAM_COLORS[int(row.team) % TEAM_COLORS.size()])
	if not versus.sabotage_log.is_empty():
		_text(column, "방해 카드 %d장이 쓰였어요" % versus.sabotage_log.size(), 17, Color(0.7, 0.75, 0.85))
	if can_continue:
		var cont := Button.new()
		cont.text = "▶  계속 이어하기 (솔로 생존)"
		cont.custom_minimum_size = Vector2(0, 48)
		cont.pressed.connect(_continue_solo)
		column.add_child(cont)
	var again := Button.new()
	again.text = "다시 대결  /  ENTER"
	again.custom_minimum_size = Vector2(0, 48)
	again.pressed.connect(_again)
	column.add_child(again)
	var menu := Button.new()
	menu.text = "메뉴로  /  ESC"
	menu.custom_minimum_size = Vector2(0, 42)
	menu.pressed.connect(_to_menu)
	column.add_child(menu)
	again.grab_focus()

func _continue_solo() -> void:
	if versus == null or not versus.continue_after_win(): return
	if result_panel != null:
		result_panel.get_parent().queue_free()
		result_panel = null
	shown_result = false
	visible = false
	if run != null:
		run.set("versus_match", null)

func _again() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/run.tscn")

func _to_menu() -> void:
	App.versus = {}
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not (shown_result or watch_panel != null): return
	if event.is_action_pressed("pause_codex") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_to_menu()
	elif shown_result and (event.is_action_pressed("confirm_action") or event.is_action_pressed("ui_accept")):
		get_viewport().set_input_as_handled()
		_again()
	else:
		# The run screen's own keys (pause panel, cards) stay closed while the board or the result is up.
		if event is InputEventKey: get_viewport().set_input_as_handled()
