extends Control
## Tab 1: 4-Branch Vertical Tech Skill Tree (76 nodes split cleanly into 4 vertical branch tabs).
## - Top Tabs: 화력·속성 / 전술·배속 / 생존·보스 / 방어·요새 — each renders top-to-bottom by prerequisite depth.
## - Crisp orthogonal neon parent->child lines, readable tech cards (full Korean name + Lv/Cap + keystone/gem badges),
##   smooth vertical scrolling (no zoom/pan hunting), 5 presets, 10-gem SP reset, and right-side detail inspector.

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const SkillTree = preload("res://scripts/meta/skill_tree.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")

signal meta_changed

const NODE_W := 152.0
const NODE_H := 58.0
const COL_GAP := 16.0
const ROW_H := 94.0
const PAD_X := 24.0
const PAD_Y := 26.0
const BRANCH_ICONS := {"attack": "⚔ ", "utility": "⚡ ", "survival": "💚 ", "defense": "🛡 "}

var _sp_lbl: Label
var _status_lbl: Label
var _preset_row: HBoxContainer
var _branch_row: HBoxContainer
var _reset_btn: Button
var _scroll: ScrollContainer
var _canvas: Control
var _detail_title: Label
var _detail_badge: Label
var _detail_desc: Label
var _detail_req: Label
var _invest_btn: Button

var _active_branch := "attack"
var _selected_id := "atk_1"
var _hovered_id := ""
var _node_rects: Dictionary = {} # node_id -> Rect2
var _branch_nodes: Array[Dictionary] = []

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

	# 4 Dedicated Tech-Branch Tabs
	_branch_row = HBoxContainer.new()
	_branch_row.add_theme_constant_override("separation", 8)
	col.add_child(_branch_row)

	# Main split: Left Vertical Scrollable Tree + Right Inspector Panel
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	col.add_child(body)

	var tree_frame := PanelContainer.new()
	tree_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tree_frame.clip_contents = true
	tree_frame.add_theme_stylebox_override("panel", LobbyTheme.box(Color(0.03, 0.04, 0.09, 0.92), Color(pal.accent, 0.45), 2, 12, 4, 4))
	body.add_child(tree_frame)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	tree_frame.add_child(_scroll)

	_canvas = Control.new()
	_canvas.name = "SkillTreeCanvas"
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_draw_vertical_tree)
	_canvas.gui_input.connect(_on_canvas_input)
	_scroll.add_child(_canvas)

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

	var tip := Label.new()
	tip.text = "클릭: 상세 확인 · 더블클릭: 즉시 투자"
	tip.add_theme_font_size_override("font_size", 11)
	tip.add_theme_color_override("font_color", Color(0.65, 0.74, 0.88))
	scol.add_child(tip)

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

func select_branch(bid: String) -> void:
	_active_branch = bid
	var nodes := SkillTree.nodes_in_branch(bid)
	var cur := SkillTree.node_by_id(_selected_id)
	if (cur.is_empty() or String(cur.get("branch", "")) != bid) and not nodes.is_empty():
		_selected_id = String(nodes[0].id)
	if _scroll != null:
		_scroll.scroll_vertical = 0
		_scroll.scroll_horizontal = 0
	refresh()

## Computes a clean top-to-bottom vertical layout for the active branch sorted by parent order to avoid edge crossings.
func _layout_active_branch() -> void:
	_branch_nodes = SkillTree.nodes_in_branch(_active_branch)
	_node_rects.clear()
	if _branch_nodes.is_empty(): return

	var by_id: Dictionary = {}
	for nd: Dictionary in _branch_nodes:
		by_id[String(nd.id)] = nd

	var depth_of: Dictionary = {}
	var max_depth := 0
	for nd: Dictionary in _branch_nodes:
		var nid := String(nd.id)
		var d := 0
		var cur := nd
		var guard := 0
		while String(cur.get("req", "")) != "" and guard < 16:
			var req_id := String(cur.get("req", ""))
			if not by_id.has(req_id): break
			d += 1
			cur = by_id[req_id]
			guard += 1
		depth_of[nid] = d
		max_depth = maxi(max_depth, d)

	var rows: Array = []
	for _r in max_depth + 1: rows.append([])
	for nd: Dictionary in _branch_nodes:
		var d: int = int(depth_of[String(nd.id)])
		(rows[d] as Array).append(nd)

	var max_cols := 1
	for r_arr: Array in rows:
		max_cols = maxi(max_cols, r_arr.size())

	var canvas_w := maxf(880.0, PAD_X * 2.0 + float(max_cols) * NODE_W + float(maxi(0, max_cols - 1)) * COL_GAP)
	var canvas_h := PAD_Y * 2.0 + float(max_depth + 1) * ROW_H + 16.0
	_canvas.custom_minimum_size = Vector2(canvas_w, canvas_h)

	var center_x_of: Dictionary = {}
	for d in rows.size():
		var row_nodes: Array = rows[d]
		if d > 0:
			row_nodes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var pa := float(center_x_of.get(String(a.get("req", "")), 0.0))
				var pb := float(center_x_of.get(String(b.get("req", "")), 0.0))
				if not is_equal_approx(pa, pb): return pa < pb
				return String(a.id) < String(b.id))
		var cnt := row_nodes.size()
		var total_w := float(cnt) * NODE_W + float(maxi(0, cnt - 1)) * COL_GAP
		var start_x := (canvas_w - total_w) * 0.5
		var y := PAD_Y + float(d) * ROW_H
		for i in cnt:
			var nd: Dictionary = row_nodes[i]
			var nid := String(nd.id)
			var x := start_x + float(i) * (NODE_W + COL_GAP)
			_node_rects[nid] = Rect2(x, y, NODE_W, NODE_H)
			center_x_of[nid] = x + NODE_W * 0.5

func _pick_node_at(pos: Vector2) -> String:
	for nid: String in _node_rects:
		if (_node_rects[nid] as Rect2).has_point(pos):
			return nid
	return ""

func _on_canvas_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var hit := _pick_node_at(mb.position)
			if hit != "":
				_selected_id = hit
				_refresh_inspector()
				_canvas.queue_redraw()
				if mb.double_click:
					_on_invest_selected()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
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

func _draw_vertical_tree() -> void:
	var c := _canvas
	var bcol := _branch_color(_active_branch)
	var font_b := Fonts.ui_bold()
	var font_r := Fonts.ui()

	# Subtle vertical guide lanes & depth headers
	var drawn_rows: Dictionary = {}
	for nid: String in _node_rects:
		var rect: Rect2 = _node_rects[nid]
		var ry := int(rect.position.y)
		if not drawn_rows.has(ry):
			drawn_rows[ry] = true
			c.draw_line(Vector2(14.0, rect.position.y + NODE_H * 0.5), Vector2(c.custom_minimum_size.x - 14.0, rect.position.y + NODE_H * 0.5), Color(bcol, 0.06), 1.0)

	# 1. Orthogonal parent-bottom -> child-top neon tech connectors
	for nd: Dictionary in _branch_nodes:
		var nid := String(nd.id)
		var req := String(nd.get("req", ""))
		if req == "" or not _node_rects.has(nid) or not _node_rects.has(req): continue
		var pr: Rect2 = _node_rects[req]
		var cr: Rect2 = _node_rects[nid]
		var p_from := Vector2(pr.position.x + pr.size.x * 0.5, pr.end.y)
		var p_to := Vector2(cr.position.x + cr.size.x * 0.5, cr.position.y)
		var mid_y := (p_from.y + p_to.y) * 0.5
		var lv := SkillTree.node_level(App.profile, nid)
		var req_lv := SkillTree.node_level(App.profile, req)
		var is_gem := SkillTree.is_gem_node(nd)
		var line_col := Color("ffdf6b") if (is_gem and lv > 0) else (bcol if lv > 0 else (Color(bcol, 0.55) if req_lv > 0 else Color(0.36, 0.42, 0.54, 0.35)))
		var w := 3.0 if lv > 0 else 1.8
		var pts := PackedVector2Array([p_from, Vector2(p_from.x, mid_y), Vector2(p_to.x, mid_y), p_to])
		if lv > 0:
			c.draw_polyline(pts, Color(line_col, 0.25), w * 2.5, true)
		c.draw_polyline(pts, line_col, w, true)

	# 2. Tech Node Cards
	for nd: Dictionary in _branch_nodes:
		var nid := String(nd.id)
		if not _node_rects.has(nid): continue
		var rect: Rect2 = _node_rects[nid]
		var lv := SkillTree.node_level(App.profile, nid)
		var cap := int(nd.cap)
		var maxed := lv >= cap
		var can := bool(SkillTree.can_invest(App.profile, nid).ok)
		var is_gem := SkillTree.is_gem_node(nd)
		var is_key := String(nd.kind) == "keystone"
		var is_sel := (nid == _selected_id)
		var is_hov := (nid == _hovered_id)

		var fill := Color(0.07, 0.09, 0.16, 0.96)
		var rim := Color(0.36, 0.42, 0.54, 0.65)
		if is_gem:
			fill = Color(0.30, 0.21, 0.05, 0.96) if lv > 0 else Color(0.16, 0.12, 0.05, 0.94)
			rim = Color("ffe675") if lv > 0 else (Color("ffba52") if can else Color(0.62, 0.50, 0.26, 0.65))
		elif lv > 0:
			fill = bcol.darkened(0.62)
			rim = Color("7dffb0") if maxed else bcol.lightened(0.18)
		elif can:
			fill = bcol.darkened(0.78)
			rim = bcol

		if is_sel or is_hov:
			c.draw_rect(rect.grow(3.0), Color(rim, 0.22), true)
		c.draw_rect(rect, fill, true)
		c.draw_rect(rect, Color.WHITE if is_sel else (rim.lightened(0.25) if is_hov else rim), false, 2.5 if (is_sel or is_key or is_gem) else 1.5)

		# Top kind tag & level readout
		var tag := "✦ 보석" if is_gem else ("★ 핵심" if is_key else "T%d" % int(nd.tier))
		var tag_col := Color("ffe885") if is_gem else (Color("ffdf7a") if is_key else Color(bcol, 0.9))
		c.draw_string(font_b, rect.position + Vector2(8.0, 17.0), tag, HORIZONTAL_ALIGNMENT_LEFT, 68.0, 11, tag_col)

		var lv_str := "완료 ★" if (is_gem and lv > 0) else ("%d★" % int(nd.get("gem_cost", 60)) if is_gem else ("MAX" if maxed else "Lv.%d/%d" % [lv, cap]))
		var lv_col := Color("7dffb0") if maxed else (Color("ffe885") if is_gem else (Color.WHITE if (lv > 0 or can) else Color(0.60, 0.65, 0.76)))
		c.draw_string(font_b, rect.position + Vector2(70.0, 17.0), lv_str, HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - 78.0, 11, lv_col)

		# Full node name (cleanly readable without zooming!)
		var clean_name := String(nd.name).replace("★ ", "").replace("✦ ", "").replace(" (보석)", "")
		c.draw_string(font_b if (is_key or is_gem) else font_r, rect.position + Vector2(6.0, 42.0), clean_name, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 12.0, 13, Color("fff0a8") if is_gem else (Color.WHITE if (lv > 0 or can or is_sel) else Color(0.76, 0.82, 0.92)))

func refresh() -> void:
	var pal := LobbyTheme.palette(App.profile)
	var tree := SkillTree.ensure(App.profile)
	var avail := SkillTree.available_points(App.profile)
	var total := MetaProgression.total_skill_points(App.profile)
	_sp_lbl.text = "스킬 포인트 %d / %d  ·  4개 테크 트리 (%d노드)" % [avail, total, SkillTree.NODES.size()]
	_reset_btn.text = "SP 초기화 (%d★)" % SkillTree.RESET_GEM_COST
	_reset_btn.disabled = SkillTree.spent_points(App.profile) <= 0 or int(App.profile.get("gems", 0)) < SkillTree.RESET_GEM_COST

	# Presets
	for c: Node in _preset_row.get_children(): c.queue_free()
	var unlocked := int(tree.unlocked_presets)
	var active := int(tree.active_preset)
	for i in SkillTree.MAX_PRESETS:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(86, 34)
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

	# 4 Dedicated Tech-Branch Tabs
	for c: Node in _branch_row.get_children(): c.queue_free()
	for b: Dictionary in SkillTree.BRANCHES:
		var bid := String(b.id)
		var bcol: Color = b.color
		var sel := (bid == _active_branch)
		var spent_b := 0
		for nd: Dictionary in SkillTree.nodes_in_branch(bid):
			if not SkillTree.is_gem_node(nd):
				spent_b += SkillTree.node_level(App.profile, String(nd.id))
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 38)
		btn.text = "%s%s  (%d SP)" % [String(BRANCH_ICONS.get(bid, "")), String(b.name), spent_b]
		LobbyTheme.style_button(btn, Color(bcol, 0.44 if sel else 0.14), bcol if sel else Color(bcol, 0.48), Color.WHITE, 9, 14)
		btn.pressed.connect(func() -> void: select_branch(bid))
		_branch_row.add_child(btn)

	_layout_active_branch()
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
