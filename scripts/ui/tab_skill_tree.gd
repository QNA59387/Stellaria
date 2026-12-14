extends Control
## Tab 1: Shared 4-Branch Skill Tree (pooled SP across all ships, 40 nodes / 420 SP,
## 5 presets unlocked with Nether-Star gems, and 10-gem reset).

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const SkillTree = preload("res://scripts/meta/skill_tree.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")

signal meta_changed

var _branch := "attack"
var _sp_lbl: Label
var _status_lbl: Label
var _preset_row: HBoxContainer
var _branch_row: HBoxContainer
var _node_grid: GridContainer
var _reset_btn: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	refresh()

func _build() -> void:
	var pal := LobbyTheme.palette(App.profile)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 26
	col.offset_right = -26
	col.offset_top = 10
	col.offset_bottom = -10
	col.add_theme_constant_override("separation", 10)
	add_child(col)

	# Top bar: SP pool + Presets + Reset
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	col.add_child(top)

	_sp_lbl = Label.new()
	_sp_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_sp_lbl.add_theme_font_size_override("font_size", 19)
	_sp_lbl.add_theme_color_override("font_color", pal.accent2)
	top.add_child(_sp_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)

	_preset_row = HBoxContainer.new()
	_preset_row.add_theme_constant_override("separation", 6)
	top.add_child(_preset_row)

	_reset_btn = Button.new()
	_reset_btn.custom_minimum_size = Vector2(150, 36)
	LobbyTheme.style_button(_reset_btn, Color("38182d"), Color("ff5c77"), Color("ffd8e0"), 8, 14)
	_reset_btn.pressed.connect(_on_reset)
	top.add_child(_reset_btn)

	# Branch selector
	_branch_row = HBoxContainer.new()
	_branch_row.add_theme_constant_override("separation", 8)
	col.add_child(_branch_row)

	# 2x5 Grid of the selected branch's 10 nodes
	_node_grid = GridContainer.new()
	_node_grid.columns = 5
	_node_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_node_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_node_grid.add_theme_constant_override("h_separation", 10)
	_node_grid.add_theme_constant_override("v_separation", 10)
	col.add_child(_node_grid)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 14)
	_status_lbl.add_theme_color_override("font_color", Color("ffdf7a"))
	col.add_child(_status_lbl)

func refresh() -> void:
	var pal := LobbyTheme.palette(App.profile)
	var tree := SkillTree.ensure(App.profile)
	var avail := SkillTree.available_points(App.profile)
	var total := MetaProgression.total_skill_points(App.profile)
	_sp_lbl.text = "공용 스킬 포인트  %d / %d  (기체 합산 최대 420)" % [avail, total]
	_reset_btn.text = "초기화 (보석 %d)" % SkillTree.RESET_GEM_COST
	_reset_btn.disabled = SkillTree.spent_points(App.profile) <= 0 or int(App.profile.get("gems", 0)) < SkillTree.RESET_GEM_COST

	# Presets
	for c: Node in _preset_row.get_children(): c.queue_free()
	var unlocked := int(tree.unlocked_presets)
	var active := int(tree.active_preset)
	for i in SkillTree.MAX_PRESETS:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(96, 36)
		if i < unlocked:
			btn.text = "프리셋 %d" % (i + 1)
			var sel := i == active
			LobbyTheme.style_button(btn, Color(pal.accent, 0.55) if sel else Color(pal.panel, 0.9), pal.accent2 if sel else Color(pal.accent, 0.4), Color.WHITE, 8, 13)
			btn.pressed.connect(func() -> void:
				SkillTree.select_preset(App.profile, i)
				App.save_meta()
				_status_lbl.text = "프리셋 %d 활성화" % (i + 1)
				refresh()
				meta_changed.emit())
		elif i == unlocked:
			var cost := SkillTree.next_preset_cost(App.profile)
			btn.text = "+슬롯 (%d★)" % cost
			LobbyTheme.style_button(btn, Color("20183a"), Color("8fd8ff"), Color("c8f0ff"), 8, 12)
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
			LobbyTheme.style_button(btn, Color(pal.bg, 0.6), Color(0.4, 0.4, 0.5, 0.3), Color(0.5, 0.5, 0.6), 8, 12)
		_preset_row.add_child(btn)

	# Branches
	for c: Node in _branch_row.get_children(): c.queue_free()
	for b: Dictionary in SkillTree.BRANCHES:
		var bid := String(b.id)
		var bcol: Color = b.color
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 42)
		var spent_b := 0
		for nd: Dictionary in SkillTree.nodes_in_branch(bid):
			spent_b += SkillTree.node_level(App.profile, String(nd.id))
		btn.text = "%s  (%d / 105)" % [String(b.name), spent_b]
		var sel := bid == _branch
		LobbyTheme.style_button(btn, Color(bcol, 0.32 if sel else 0.10), bcol if sel else Color(bcol, 0.35), Color.WHITE, 9, 16)
		btn.pressed.connect(func() -> void:
			_branch = bid
			refresh())
		_branch_row.add_child(btn)

	# Nodes in selected branch
	for c: Node in _node_grid.get_children(): c.queue_free()
	var bcolor := Color("ff5c77")
	for b: Dictionary in SkillTree.BRANCHES:
		if String(b.id) == _branch: bcolor = b.color
	for nd: Dictionary in SkillTree.nodes_in_branch(_branch):
		var nid := String(nd.id)
		var lv := SkillTree.node_level(App.profile, nid)
		var cap := int(nd.cap)
		var can := SkillTree.can_invest(App.profile, nid)
		var is_special := nd.has("special")
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var border := Color("ffdf7a") if is_special else (bcolor if lv > 0 else Color(bcolor, 0.35))
		card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.92 if lv > 0 else 0.72), border, 2 if (lv > 0 or is_special) else 1, 10, 10, 10))
		_node_grid.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)
		var tier_lbl := Label.new()
		tier_lbl.text = ("★ 핵심 노드 · T%d" % int(nd.tier)) if is_special else ("TIER %d" % int(nd.tier))
		tier_lbl.add_theme_font_size_override("font_size", 11)
		tier_lbl.add_theme_color_override("font_color", Color("ffdf7a") if is_special else bcolor)
		v.add_child(tier_lbl)
		var name_lbl := Label.new()
		name_lbl.text = String(nd.name)
		name_lbl.add_theme_font_override("font", Fonts.ui_bold())
		name_lbl.add_theme_font_size_override("font_size", 16)
		name_lbl.add_theme_color_override("font_color", Color.WHITE)
		v.add_child(name_lbl)
		var desc_lbl := Label.new()
		desc_lbl.text = String(nd.desc)
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc_lbl.add_theme_font_size_override("font_size", 13)
		desc_lbl.add_theme_color_override("font_color", Color(0.84, 0.87, 0.96))
		v.add_child(desc_lbl)
		var req := String(nd.get("req", ""))
		if req != "" and SkillTree.node_level(App.profile, req) <= 0:
			var rlbl := Label.new()
			rlbl.text = "선행: %s" % String(SkillTree.node_by_id(req).get("name", req))
			rlbl.add_theme_font_size_override("font_size", 12)
			rlbl.add_theme_color_override("font_color", Color("ff8090"))
			v.add_child(rlbl)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 34)
		btn.text = "MAX (%d/%d)" % [lv, cap] if lv >= cap else "투자 (%d/%d)" % [lv, cap]
		btn.disabled = not bool(can.ok)
		LobbyTheme.style_button(btn, Color(bcolor, 0.35), bcolor, Color.WHITE, 7, 14)
		btn.pressed.connect(func() -> void:
			var res := SkillTree.invest(App.profile, nid)
			if bool(res.ok):
				App.save_meta()
				_status_lbl.text = "[%s] Lv.%d 강화 완료!" % [String(nd.name), int(res.level)]
				refresh()
				meta_changed.emit()
			else:
				_status_lbl.text = String(res.reason))
		v.add_child(btn)

func _on_reset() -> void:
	var res := SkillTree.reset_active(App.profile)
	if bool(res.ok):
		App.save_meta()
		_status_lbl.text = "현재 프리셋 스킬 포인트가 모두 반환되었습니다!"
		refresh()
		meta_changed.emit()
	else:
		_status_lbl.text = String(res.reason)
