extends Control
## Tab 1: Interactive Constellation Graph Skill Tree (76 nodes across 4 radiating branches).
## Features custom _draw() glowing neon parent->child edges, drag-to-pan, mouse-wheel zoom,
## quick-focus branch buttons, 4 distinct node shapes (circle / hex / star keystone / gold gem capstone),
## 5 presets, 10-gem reset, and right-side detail/invest inspector panel.

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const SkillTree = preload("res://scripts/meta/skill_tree.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")

signal meta_changed

var _sp_lbl: Label
var _status_lbl: Label
var _preset_row: HBoxContainer
var _branch_row: HBoxContainer
var _reset_btn: Button
var _canvas: Control
var _detail_title: Label
var _detail_badge: Label
var _detail_desc: Label
var _detail_req: Label
var _invest_btn: Button
var _selected_id := "atk_1"

var _pan := Vector2.ZERO
var _zoom := 0.74
var _dragging := false
var _drag_last := Vector2.ZERO
var _hovered_id := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	refresh()

func _build() -> void:
	var pal := LobbyTheme.palette(App.profile)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 20
	col.offset_right = -20
	col.offset_top = 8
	col.offset_bottom = -8
	col.add_theme_constant_override("separation", 8)
	add_child(col)

	# Top bar: SP pool + Presets + Reset
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	col.add_child(top)

	_sp_lbl = Label.new()
	_sp_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_sp_lbl.add_theme_font_size_override("font_size", 17)
	_sp_lbl.add_theme_color_override("font_color", pal.accent2)
	top.add_child(_sp_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)

	_preset_row = HBoxContainer.new()
	_preset_row.add_theme_constant_override("separation", 5)
	top.add_child(_preset_row)

	_reset_btn = Button.new()
	_reset_btn.custom_minimum_size = Vector2(138, 34)
	LobbyTheme.style_button(_reset_btn, Color("38182d"), Color("ff5c77"), Color("ffd8e0"), 8, 13)
	_reset_btn.pressed.connect(_on_reset)
	top.add_child(_reset_btn)

	# Branch Quick-Focus Row + Zoom controls
	_branch_row = HBoxContainer.new()
	_branch_row.add_theme_constant_override("separation", 6)
	col.add_child(_branch_row)

	# Main split: Left interactive constellation graph + Right inspector panel
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	col.add_child(body)

	var canvas_frame := PanelContainer.new()
	canvas_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas_frame.clip_contents = true
	canvas_frame.add_theme_stylebox_override("panel", LobbyTheme.box(Color(0.03, 0.04, 0.09, 0.92), Color(pal.accent, 0.45), 2, 12, 2, 2))
	body.add_child(canvas_frame)

	_canvas = Control.new()
	_canvas.name = "SkillTreeCanvas"
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.clip_contents = true
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_draw_graph)
	_canvas.gui_input.connect(_on_canvas_input)
	canvas_frame.add_child(_canvas)

	var hint := Label.new()
	hint.text = "드래그: 이동  ·  휠: 확대/축소  ·  클릭: 노드 선택  ·  더블클릭: 즉시 투자"
	hint.position = Vector2(12, 8)
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color(0.68, 0.76, 0.90, 0.8))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(hint)

	# Right Inspector Panel
	var side := PanelContainer.new()
	side.custom_minimum_size = Vector2(296, 0)
	side.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.95), Color(pal.accent2, 0.55), 2, 12, 14, 14))
	body.add_child(side)

	var scol := VBoxContainer.new()
	scol.add_theme_constant_override("separation", 8)
	side.add_child(scol)

	_detail_badge = Label.new()
	_detail_badge.add_theme_font_override("font", Fonts.ui_bold())
	_detail_badge.add_theme_font_size_override("font_size", 12)
	scol.add_child(_detail_badge)

	_detail_title = Label.new()
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_title.add_theme_font_override("font", Fonts.ui_bold())
	_detail_title.add_theme_font_size_override("font_size", 20)
	_detail_title.add_theme_color_override("font_color", Color.WHITE)
	scol.add_child(_detail_title)

	_detail_desc = Label.new()
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_desc.add_theme_font_size_override("font_size", 14)
	_detail_desc.add_theme_color_override("font_color", Color(0.86, 0.90, 0.98))
	scol.add_child(_detail_desc)

	_detail_req = Label.new()
	_detail_req.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_req.add_theme_font_size_override("font_size", 13)
	_detail_req.add_theme_color_override("font_color", Color("ff929e"))
	scol.add_child(_detail_req)

	_invest_btn = Button.new()
	_invest_btn.custom_minimum_size = Vector2(0, 46)
	_invest_btn.pressed.connect(_on_invest_selected)
	scol.add_child(_invest_btn)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.add_theme_font_size_override("font_size", 13)
	_status_lbl.add_theme_color_override("font_color", Color("ffdf7a"))
	scol.add_child(_status_lbl)

func _branch_color(bid: String) -> Color:
	for b: Dictionary in SkillTree.BRANCHES:
		if String(b.id) == bid: return b.color
	return Color("7fd6ff")

func _world_to_screen(p: Vector2) -> Vector2:
	return _canvas.size * 0.5 + (p + _pan) * _zoom

func _screen_to_world(s: Vector2) -> Vector2:
	return (s - _canvas.size * 0.5) / maxf(0.1, _zoom) - _pan

func _node_radius(nd: Dictionary) -> float:
	var k := String(nd.get("kind", "small"))
	if k == "gem_cap": return 26.0
	if k == "keystone": return 24.0
	if k == "medium": return 19.0
	return 15.0

func _pick_node_at(screen_pos: Vector2) -> String:
	var best := ""
	var best_d := 999999.0
	for nd: Dictionary in SkillTree.NODES:
		var sp := _world_to_screen(nd.pos)
		var r := _node_radius(nd) * _zoom + 6.0
		var d := screen_pos.distance_to(sp)
		if d <= r and d < best_d:
			best_d = d
			best = String(nd.id)
	return best

func _on_canvas_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom = clampf(_zoom * 1.12, 0.42, 1.45)
			_canvas.queue_redraw()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom = clampf(_zoom / 1.12, 0.42, 1.45)
			_canvas.queue_redraw()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var hit := _pick_node_at(mb.position)
				if hit != "":
					_selected_id = hit
					_refresh_inspector()
					_canvas.queue_redraw()
					if mb.double_click:
						_on_invest_selected()
				else:
					_dragging = true
					_drag_last = mb.position
			else:
				_dragging = false
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = mb.pressed
			_drag_last = mb.position
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _dragging:
			_pan += (mm.position - _drag_last) / maxf(0.1, _zoom)
			_pan = _pan.clamp(Vector2(-700, -450), Vector2(700, 450))
			_drag_last = mm.position
			_canvas.queue_redraw()
		else:
			var hit := _pick_node_at(mm.position)
			if hit != _hovered_id:
				_hovered_id = hit
				if hit != "":
					var nd := SkillTree.node_by_id(hit)
					var lv := SkillTree.node_level(App.profile, hit)
					_canvas.tooltip_text = "%s (Lv.%d/%d)\n%s" % [String(nd.name), lv, int(nd.cap), String(nd.desc)]
				else:
					_canvas.tooltip_text = ""
				_canvas.queue_redraw()

func _draw_graph() -> void:
	var c := _canvas
	var sz := c.size
	# Subtle starfield / concentric constellation rings
	var origin := _world_to_screen(Vector2.ZERO)
	for ring_r in [140.0, 290.0, 460.0, 650.0]:
		c.draw_arc(origin, ring_r * _zoom, 0.0, TAU, 64, Color(0.32, 0.45, 0.72, 0.10), 1.0, true)

	# 1. Draw glowing parent -> child edges
	for nd: Dictionary in SkillTree.NODES:
		var nid := String(nd.id)
		var bcol := _branch_color(String(nd.branch))
		var p_to := _world_to_screen(nd.pos)
		var req := String(nd.get("req", ""))
		var p_from := origin if req == "" else _world_to_screen(SkillTree.node_by_id(req).pos)
		var lv := SkillTree.node_level(App.profile, nid)
		var req_lv := 1 if req == "" else SkillTree.node_level(App.profile, req)
		var is_gem := SkillTree.is_gem_node(nd)
		var line_col := Color("ffdf6b") if (is_gem and lv > 0) else (bcol if lv > 0 else (Color(bcol, 0.48) if req_lv > 0 else Color(0.35, 0.40, 0.52, 0.28)))
		var width := (3.2 if lv > 0 else 1.8) * _zoom
		if lv > 0:
			c.draw_line(p_from, p_to, Color(line_col, 0.28), width * 2.4, true)
		c.draw_line(p_from, p_to, line_col, width, true)

	# 2. Central Stellaria Core
	c.draw_circle(origin, 30.0 * _zoom, Color(0.28, 0.65, 1.0, 0.16))
	c.draw_circle(origin, 20.0 * _zoom, Color(0.10, 0.16, 0.30, 0.96))
	c.draw_arc(origin, 20.0 * _zoom, 0.0, TAU, 32, Color("7ce8ff"), 2.2 * _zoom, true)
	var font := Fonts.ui_bold()
	var core_fs := maxi(9, int(round(11.0 * _zoom)))
	c.draw_string(font, origin + Vector2(-18.0 * _zoom, 4.0 * _zoom), "CORE", HORIZONTAL_ALIGNMENT_CENTER, 36.0 * _zoom, core_fs, Color("c8f4ff"))

	# 3. Draw every skill node
	for nd: Dictionary in SkillTree.NODES:
		var nid := String(nd.id)
		var sp := _world_to_screen(nd.pos)
		var r := _node_radius(nd) * _zoom
		var bcol := _branch_color(String(nd.branch))
		var lv := SkillTree.node_level(App.profile, nid)
		var cap := int(nd.cap)
		var maxed := lv >= cap
		var can := bool(SkillTree.can_invest(App.profile, nid).ok)
		var is_gem := SkillTree.is_gem_node(nd)
		var is_key := String(nd.kind) == "keystone"
		var is_sel := (nid == _selected_id)
		var is_hov := (nid == _hovered_id)

		var fill := Color(0.08, 0.10, 0.17, 0.95)
		var rim := Color(0.42, 0.46, 0.56, 0.65)
		if is_gem:
			fill = Color(0.32, 0.22, 0.06, 0.96) if lv > 0 else Color(0.18, 0.13, 0.06, 0.92)
			rim = Color("ffe675") if lv > 0 else (Color("ffba52") if can else Color(0.60, 0.48, 0.25, 0.65))
		elif lv > 0:
			fill = bcol.darkened(0.55)
			rim = Color("7dffb0") if maxed else bcol.lightened(0.2)
		elif can:
			fill = bcol.darkened(0.75)
			rim = bcol

		if lv > 0 or is_sel:
			c.draw_circle(sp, r * 1.38, Color(rim, 0.22 if is_sel else 0.14))

		if is_gem or is_key:
			# Diamond / Star polygon
			var pts := PackedVector2Array()
			var sides := 8 if is_key else 4
			for i in sides:
				var a := -PI * 0.5 + TAU * float(i) / float(sides)
				var rad := r * (1.12 if (is_key and i % 2 == 0) else (0.78 if is_key else 1.15))
				pts.append(sp + Vector2(cos(a), sin(a)) * rad)
			c.draw_colored_polygon(pts, fill)
			pts.append(pts[0])
			c.draw_polyline(pts, Color.WHITE if (is_sel or is_hov) else rim, (2.6 if is_sel else 1.8) * _zoom, true)
		elif String(nd.kind) == "medium":
			var pts := PackedVector2Array()
			for i in 6:
				var a := -PI * 0.5 + TAU * float(i) / 6.0
				pts.append(sp + Vector2(cos(a), sin(a)) * r)
			c.draw_colored_polygon(pts, fill)
			pts.append(pts[0])
			c.draw_polyline(pts, Color.WHITE if (is_sel or is_hov) else rim, (2.4 if is_sel else 1.7) * _zoom, true)
		else:
			c.draw_circle(sp, r, fill)
			c.draw_arc(sp, r, 0.0, TAU, 24, Color.WHITE if (is_sel or is_hov) else rim, (2.4 if is_sel else 1.6) * _zoom, true)

		# Level readout inside node
		var fs := maxi(8, int(round(10.0 * _zoom)))
		var lv_str := "★" if (is_gem and lv > 0) else ("%d★" % int(nd.get("gem_cost", 60)) if is_gem else "%d/%d" % [lv, cap])
		c.draw_string(font, sp + Vector2(-r, fs * 0.35), lv_str, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Color.WHITE if (lv > 0 or can) else Color(0.62, 0.66, 0.76))

		# Short label below node when zoomed in enough
		if _zoom >= 0.58:
			var n_fs := maxi(8, int(round(10.5 * _zoom)))
			var short_name := String(nd.name).replace("★ ", "").replace("✦ ", "").replace(" (보석)", "")
			c.draw_string(Fonts.ui(), sp + Vector2(-58.0 * _zoom, r + n_fs + 3.0), short_name, HORIZONTAL_ALIGNMENT_CENTER, 116.0 * _zoom, n_fs, Color("ffe885") if is_gem else (Color.WHITE if (lv > 0 or is_sel) else Color(0.75, 0.80, 0.90, 0.85)))

func refresh() -> void:
	var pal := LobbyTheme.palette(App.profile)
	var tree := SkillTree.ensure(App.profile)
	var avail := SkillTree.available_points(App.profile)
	var total := MetaProgression.total_skill_points(App.profile)
	_sp_lbl.text = "스킬 포인트 %d / %d  ·  전체 %d노드" % [avail, total, SkillTree.NODES.size()]
	_reset_btn.text = "SP 초기화 (%d★)" % SkillTree.RESET_GEM_COST
	_reset_btn.disabled = SkillTree.spent_points(App.profile) <= 0 or int(App.profile.get("gems", 0)) < SkillTree.RESET_GEM_COST

	# Presets
	for c: Node in _preset_row.get_children(): c.queue_free()
	var unlocked := int(tree.unlocked_presets)
	var active := int(tree.active_preset)
	for i in SkillTree.MAX_PRESETS:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(88, 34)
		if i < unlocked:
			btn.text = "프리셋 %d" % (i + 1)
			var sel := i == active
			LobbyTheme.style_button(btn, Color(pal.accent, 0.55) if sel else Color(pal.panel, 0.9), pal.accent2 if sel else Color(pal.accent, 0.4), Color.WHITE, 8, 12)
			btn.pressed.connect(func() -> void:
				SkillTree.select_preset(App.profile, i)
				App.save_meta()
				_status_lbl.text = "프리셋 %d 활성화" % (i + 1)
				refresh()
				meta_changed.emit())
		elif i == unlocked:
			var cost := SkillTree.next_preset_cost(App.profile)
			btn.text = "+슬롯 (%d★)" % cost
			LobbyTheme.style_button(btn, Color("20183a"), Color("8fd8ff"), Color("c8f0ff"), 8, 11)
			btn.disabled = int(App.profile.get("gems", 0)) < cost
			btn.pressed.connect(func() -> void:
				var res := SkillTree.unlock_preset(App.profile)
				if bool(res.ok):
					App.save_meta()
					_status_lbl.text = "프리셋 %d 해금!" % int(res.unlocked_presets)
					refresh()
					meta_changed.emit()
				else:
					_status_lbl.text = String(res.reason))
		else:
			btn.text = "잠김"
			btn.disabled = true
			LobbyTheme.style_button(btn, Color(pal.bg, 0.6), Color(0.4, 0.4, 0.5, 0.3), Color(0.5, 0.5, 0.6), 8, 11)
		_preset_row.add_child(btn)

	# Quick-focus branch buttons + Center/Zoom
	for c: Node in _branch_row.get_children(): c.queue_free()
	var all_btn := Button.new()
	all_btn.text = "전체 보기"
	all_btn.custom_minimum_size = Vector2(92, 32)
	LobbyTheme.style_button(all_btn, Color(pal.panel, 0.9), pal.accent2, Color.WHITE, 8, 12)
	all_btn.pressed.connect(func() -> void:
		_pan = Vector2.ZERO
		_zoom = 0.58
		_canvas.queue_redraw())
	_branch_row.add_child(all_btn)

	for b: Dictionary in SkillTree.BRANCHES:
		var bid := String(b.id)
		var bcol: Color = b.color
		var focus: Vector2 = b.focus
		var spent_b := 0
		for nd: Dictionary in SkillTree.nodes_in_branch(bid):
			if not SkillTree.is_gem_node(nd):
				spent_b += SkillTree.node_level(App.profile, String(nd.id))
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 32)
		btn.text = "%s (%d SP)" % [String(b.name), spent_b]
		LobbyTheme.style_button(btn, Color(bcol, 0.22), Color(bcol, 0.72), Color.WHITE, 8, 13)
		btn.pressed.connect(func() -> void:
			_pan = -focus * 0.72
			_zoom = 0.88
			_canvas.queue_redraw())
		_branch_row.add_child(btn)

	_refresh_inspector()
	if _canvas != null: _canvas.queue_redraw()

func _refresh_inspector() -> void:
	var nd := SkillTree.node_by_id(_selected_id)
	if nd.is_empty():
		nd = SkillTree.NODES[0]
		_selected_id = String(nd.id)
	var nid := String(nd.id)
	var lv := SkillTree.node_level(App.profile, nid)
	var cap := int(nd.cap)
	var can := SkillTree.can_invest(App.profile, nid)
	var bcol := _branch_color(String(nd.branch))
	var is_gem := SkillTree.is_gem_node(nd)
	var synced := SkillTree.is_synced_by_pass(App.profile, nd)

	var kind_kr := "✦ 갈래 끝 보석 강화" if is_gem else ("★ 핵심 키스톤" if String(nd.kind) == "keystone" else "TIER %d 스킬" % int(nd.tier))
	_detail_badge.text = "%s  ·  Lv.%d / %d" % [kind_kr, lv, cap]
	_detail_badge.add_theme_color_override("font_color", Color("ffe475") if is_gem else bcol)
	_detail_title.text = String(nd.name)
	_detail_desc.text = String(nd.desc)

	var req := String(nd.get("req", ""))
	if synced:
		_detail_req.text = "✓ 상점 [3배속 즉시 해금] 보유로 자동 해금됨!"
		_detail_req.add_theme_color_override("font_color", Color("7dffb0"))
	elif req != "" and SkillTree.node_level(App.profile, req) <= 0:
		_detail_req.text = "선행 노드 필요: %s" % String(SkillTree.node_by_id(req).get("name", req))
		_detail_req.add_theme_color_override("font_color", Color("ff8c9a"))
	elif not bool(can.ok) and lv < cap:
		_detail_req.text = String(can.reason)
		_detail_req.add_theme_color_override("font_color", Color("ffba70"))
	else:
		_detail_req.text = "최대 강화 완료!" if lv >= cap else "투자 가능!"
		_detail_req.add_theme_color_override("font_color", Color("7dffb0"))

	if synced:
		_invest_btn.text = "패스 연동 완료 (MAX)"
		_invest_btn.disabled = true
	elif lv >= cap:
		_invest_btn.text = "최대 레벨 (MAX)"
		_invest_btn.disabled = true
	elif is_gem:
		_invest_btn.text = "보석 강화 구매 (%d★)" % int(nd.get("gem_cost", 60))
		_invest_btn.disabled = not bool(can.ok)
	else:
		_invest_btn.text = "스킬 포인트 투자 (1 SP · %d/%d)" % [lv, cap]
		_invest_btn.disabled = not bool(can.ok)
	var btn_col := Color("ffcf5c") if is_gem else bcol
	LobbyTheme.style_button(_invest_btn, Color(btn_col, 0.36), btn_col, Color.WHITE, 9, 15)

func _on_invest_selected() -> void:
	var res := SkillTree.invest(App.profile, _selected_id)
	if bool(res.ok):
		App.save_meta()
		var nd := SkillTree.node_by_id(_selected_id)
		_status_lbl.text = "[%s] Lv.%d 강화 완료!" % [String(nd.name), int(res.level)]
		refresh()
		meta_changed.emit()
	else:
		_status_lbl.text = String(res.reason)

func _on_reset() -> void:
	var res := SkillTree.reset_active(App.profile)
	if bool(res.ok):
		App.save_meta()
		_status_lbl.text = "현재 프리셋 스킬 포인트가 모두 반환되었습니다! (보석 강화 유지)"
		refresh()
		meta_changed.emit()
	else:
		_status_lbl.text = String(res.reason)
