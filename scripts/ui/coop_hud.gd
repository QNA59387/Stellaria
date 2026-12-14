extends Control
## The run screen's 협동 layer (MASTER_PLAN_V2 P12-01/02): team status board (each pilot's ship, health / downed
## revive status, personal score, and damage share), downed-revive notice, special vote readout, and the
## end-of-match contribution report (`state.coop_report()`). Co-op runs are never recorded to solo ranking.

const Ships = preload("res://scripts/core/ships.gd")

const PILOT_COLORS := [Color(0.65, 0.92, 1.0), Color(0.55, 1.0, 0.72), Color(1.0, 0.85, 0.48), Color(0.88, 0.68, 1.0)]

var run: Node
var coop: RefCounted
var board: PanelContainer
var header_label: Label
var board_rows: VBoxContainer
var downed_label: Label
var vote_panel: PanelContainer
var vote_label: Label
var result_panel: PanelContainer
var shown_result := false
var _refresh_clock := 0.0

func setup(run_screen: Node, match_ref: RefCounted) -> void:
	run = run_screen
	coop = match_ref

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Top-left below the buff plate (14, 12, 330x66), or below the advanced FPS profiler when active.
	board = _panel(Color(0.02, 0.05, 0.1, 0.72))
	board.position = Vector2(14, 212 if App.show_fps and App.fps_mode == "advanced" else 86)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(board)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	board.add_child(column)
	header_label = _text(column, "", 15, Color(0.65, 0.92, 1.0))
	board_rows = VBoxContainer.new()
	board_rows.add_theme_constant_override("separation", 2)
	column.add_child(board_rows)
	downed_label = _text(self, "", 19, Color(1.0, 0.68, 0.62))
	downed_label.anchor_left = 0.5; downed_label.anchor_right = 0.5
	downed_label.offset_left = -320; downed_label.offset_right = 320; downed_label.offset_top = 92
	downed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Bottom banner during a special vote showing what ally bots voted for.
	vote_panel = _panel(Color(0.04, 0.09, 0.18, 0.92))
	vote_panel.anchor_left = 0.5; vote_panel.anchor_right = 0.5
	vote_panel.anchor_top = 1.0; vote_panel.anchor_bottom = 1.0
	vote_panel.offset_left = -340; vote_panel.offset_right = 340; vote_panel.offset_top = -88; vote_panel.offset_bottom = -24
	vote_panel.visible = false
	vote_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vote_panel)
	vote_label = _text(vote_panel, "", 17, Color(0.82, 0.94, 1.0))
	vote_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	refresh_board()

func _panel(color: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	style.border_color = Color(0.35, 0.78, 1.0, 0.45)
	style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", style)
	return panel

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

static func _grouped(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out

static func _clock_text(seconds: float) -> String:
	var s := maxi(0, floori(seconds))
	return "%d:%02d" % [s / 60, s % 60]

## Steps ally bots BEFORE `state.advance_frame` so wingman inputs apply on the same frame.
func step(dt: float) -> void:
	if coop == null or coop.state == null: return
	coop.step(dt)
	_refresh_clock -= dt
	if _refresh_clock <= 0.0:
		_refresh_clock = 0.2
		refresh_board()
	_refresh_notices()

func refresh_board() -> void:
	if coop == null or coop.state == null or board_rows == null: return
	var s: RefCounted = coop.state
	var alive_count: int = s.alive_pilots().size()
	header_label.text = "협동  %d인  ·  생존 %d/%d  ·  팀 LV %d" % [s.pilots.size(), alive_count, s.pilots.size(), int(s.level)]
	for child: Node in board_rows.get_children():
		board_rows.remove_child(child)
		child.queue_free()
	var shares: Dictionary = {}
	for row: Dictionary in s.coop_report():
		shares[int(row.pilot)] = float(row.share)
	for i in s.pilots.size():
		var p: RefCounted = s.pilots[i]
		var status := ""
		if bool(p.downed):
			var pct := roundi(clampf(float(p.revive_progress) / float(s.COOP_REVIVE_TIME), 0.0, 1.0) * 100.0)
			status = "부활 중 %d%%" % pct if pct > 0 else "다운"
		else:
			var hp_now := float(s.hp if i == 0 else p.hp)
			var hp_max := maxf(1.0, float(s.max_hp if i == 0 else p.max_hp))
			status = "HP %d%%" % roundi(clampf(hp_now / hp_max, 0.0, 1.0) * 100.0)
		var p_score := int(s.score if i == 0 else p.score)
		var share_pct := roundi(float(shares.get(i, 0.0)) * 100.0)
		var line := "%s (%s)  %s  ·  %s점  (%d%%)" % [String(p.name), ship_name(String(p.ship_id)), status, _grouped(p_score), share_pct]
		var col: Color = PILOT_COLORS[i % PILOT_COLORS.size()]
		if bool(p.downed): col = Color(1.0, 0.52, 0.52)
		_text(board_rows, line, 14, col)

func _refresh_notices() -> void:
	var s: RefCounted = coop.state
	var modal := String(run.get("modal_kind")) if run != null else ""
	if bool(s.pilot0_downed) and not bool(s.over) and not bool(s.dying) and modal == "":
		var pct := roundi(clampf(float(s.pilots[0].revive_progress) / float(s.COOP_REVIVE_TIME), 0.0, 1.0) * 100.0) if not s.pilots.is_empty() else 0
		downed_label.text = ("아군이 부활시키는 중... %d%%" % pct) if pct > 0 else "다운 상태 · 살아 있는 아군이 가까이 오면 부활합니다"
	else:
		downed_label.text = ""
	var voting: bool = bool(s.special_draw) and not s.cards.is_empty() and modal == "cards" and not bool(s.over)
	vote_panel.visible = voting
	if voting:
		var parts: Array[String] = []
		for i in range(1, s.pilots.size()):
			var b := int(s.coop_special_ballots[i]) if i < s.coop_special_ballots.size() else -1
			if b >= 0 and b < s.cards.size():
				parts.append("%s → %d번(%s)" % [String(s.pilots[i].name), b + 1, String(s.cards[b].get("name", ""))])
		vote_label.text = "스페셜 팀 투표 (다수결 · 동률 무작위)  ·  " + ("  |  ".join(parts) if not parts.is_empty() else "카드를 고르면 투표가 확정됩니다")

func show_result() -> void:
	if shown_result or coop == null or coop.state == null: return
	shown_result = true
	board.visible = false
	vote_panel.visible = false
	downed_label.text = ""
	var s: RefCounted = coop.state
	if run != null and run.has_method("coop_finished"): run.coop_finished()
	result_panel = _panel(Color(0.02, 0.04, 0.09, 0.95))
	result_panel.custom_minimum_size = Vector2(780, 0)
	result_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_centred(result_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	result_panel.add_child(column)
	var boss_clear := float(s.final_boss_defeated_at) >= 0.0
	var title := _text(column, "협동 보스 격파!" if boss_clear else "협동 임무 종료", 40, Color(0.55, 1.0, 0.72) if boss_clear else Color(0.72, 0.9, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := _text(column, "%d인 협동  ·  생존 %s  ·  팀 LV %d  ·  총 처치 %s" % [s.pilots.size(), _clock_text(float(s.elapsed)), int(s.level), _grouped(int(s.kills))], 18, Color(0.78, 0.86, 0.95))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var heading := _text(column, "기여도 리포트 (피해량 순)", 18, Color(0.55, 0.85, 1.0))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 5)
	column.add_child(rows)
	var report: Array = s.coop_report()
	for r_idx in report.size():
		var row: Dictionary = report[r_idx]
		var pid := int(row.pilot)
		var share_pct := roundi(float(row.share) * 100.0)
		var line := "%d위  %s (%s)  |  피해 %s (%d%%)  ·  보스 %s  ·  처치 %d  ·  부활 %d  ·  피격 %d  ·  점수 %s" % [
			r_idx + 1,
			String(row.get("name", "파일럿 %d" % pid)),
			ship_name(String(row.get("ship_id", ""))),
			_grouped(roundi(float(row.damage))),
			share_pct,
			_grouped(roundi(float(row.boss_damage))),
			int(row.kills),
			int(row.revives),
			int(row.hits_taken),
			_grouped(int(row.get("score", 0)))]
		_text(rows, line, 16, PILOT_COLORS[pid % PILOT_COLORS.size()])
	var note := _text(column, "협동 모드는 개인 랭킹에 기록되지 않습니다.", 15, Color(0.62, 0.7, 0.82))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var again := Button.new()
	again.text = "다시 협동  /  ENTER"
	again.custom_minimum_size = Vector2(0, 48)
	again.pressed.connect(_again)
	column.add_child(again)
	var menu := Button.new()
	menu.text = "메뉴로  /  ESC"
	menu.custom_minimum_size = Vector2(0, 42)
	menu.pressed.connect(_to_menu)
	column.add_child(menu)
	again.grab_focus()

func _again() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/run.tscn")

func _to_menu() -> void:
	App.coop = {}
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not shown_result: return
	if event.is_action_pressed("pause_codex") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_to_menu()
	elif event.is_action_pressed("confirm_action") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_again()
	elif event is InputEventKey:
		get_viewport().set_input_as_handled()
