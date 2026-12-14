extends ScrollContainer
## The 조작 settings (user request 2026-10-29): how the gun aims and fires, and every key. Used as the ESC panel's 조작 tab and from the
## game guide. Changes are saved at once (App) and, in a run, applied to its state.
##   조준 기준 -- the enemy nearest the ship or the mouse
##   자동 발사 -- on: the gun fires by itself; off: it fires while the left button is held
##   에임 보정 -- with manual fire: an enemy near the cursor counts as aimed at (it gets the green outline); 감도 is how near
##   키 설정 -- click a key, press the new one (ESC cancels); a key another action had is swapped to it

const Fonts = preload("res://scripts/ui/fonts.gd")
const CYAN := Color(0.33, 0.9, 1.0)
const DIM := Color(0.62, 0.68, 0.78)

var state: RefCounted # the run's state, null on the menu
var _waiting := "" # the action waiting for its new key
var _body: VBoxContainer

func _init(run_state: RefCounted = null, area: Vector2 = Vector2(900, 470)) -> void:
	state = run_state
	name = "ControlsBody"
	custom_minimum_size = area
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	add_child(_body)
	_build()

func _app() -> Node:
	return Engine.get_main_loop().root.get_node("App")

func _build() -> void:
	for child in _body.get_children(): child.queue_free()
	var app := _app()
	_section("조준과 사격")
	_choice("조준 기준", "총이 노릴 적을 고르는 기준", ["기체 기준", "마우스 기준"], 0 if app.target_mode == "ship" else 1, func(i: int) -> void:
		app.remember_target_mode("ship" if i == 0 else "mouse")
		if state != null: state.target_mode = app.target_mode)
	_choice("자동 발사", "끄면 마우스 왼쪽 버튼을 누르고 있는 동안 발사합니다", ["켜짐", "꺼짐"], 0 if app.fire_mode == "auto" else 1, func(i: int) -> void:
		app.fire_mode = "auto" if i == 0 else "manual"
		app.remember_setting("fire_mode", app.fire_mode)
		if state != null: state.fire_mode = app.fire_mode)
	_choice("에임 보정", "자동 발사를 끈 때, 조준점 근처의 적을 노리고 초록 윤곽선으로 표시합니다", ["켜짐", "꺼짐"], 0 if app.aim_assist else 1, func(i: int) -> void:
		app.aim_assist = i == 0
		app.remember_setting("aim_assist", app.aim_assist)
		if state != null: state.aim_assist = app.aim_assist)
	_slider("마우스 감도", "조준점에서 이 거리 안의 적을 노립니다 (클수록 넓게)", 30.0, 160.0, app.assist_reach, func(v: float) -> void:
		app.assist_reach = v
		app.remember_setting("assist_reach", v)
		if state != null: state.assist_reach = v)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 28) # room between the two sections (user 2026-10-29)
	_body.add_child(gap)
	_section("키 설정")
	var note := _label("바꿀 슬롯을 누른 뒤 새 키 또는 마우스 버튼(휠 클릭 · 마우스 4 · 마우스 5)을 누르세요. 키가 겹쳐도 자동으로 바뀌지 않고 경고만 표시됩니다. ESC 취소, ↺ 개별 초기화.", 15, DIM)
	_body.add_child(note)
	var conflicts: Dictionary = app.key_conflicts()
	if not conflicts.is_empty():
		var parts: Array[String] = []
		for code_v: Variant in conflicts:
			var names: Array = conflicts[code_v]
			parts.append("[%s]: %s" % [app.key_name(int(code_v)), " · ".join(names)])
		var warn_box := PanelContainer.new()
		warn_box.add_theme_stylebox_override("panel", _plate(Color(0.26, 0.09, 0.11, 0.92), Color("ff6b78")))
		_body.add_child(warn_box)
		var wlbl := _label("⚠ 중복된 조작키가 있습니다 — " + "  /  ".join(parts), 15, Color("ffadb6"))
		wlbl.add_theme_font_override("font", Fonts.ui_bold())
		warn_box.add_child(wlbl)
	for entry: Array in app.REBINDABLE:
		_key_row(String(entry[0]), String(entry[1]), String(entry[2]), conflicts)
	var reset := _button("전체 키 초기화 (기본값)", func() -> void:
		_app().reset_keys()
		_build())
	reset.custom_minimum_size = Vector2(240, 42)
	_body.add_child(reset)

func _section(text: String) -> void:
	var title := _label(text, 22, CYAN)
	title.add_theme_font_override("font", Fonts.ui_bold())
	_body.add_child(title)

func _label(text: String, size_px: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", Fonts.ui())
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", colour)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Fonts.button())
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(action)
	# Plain plates; a chosen option is filled in cyan so it reads at a glance.
	b.add_theme_stylebox_override("normal", _plate(Color(0.06, 0.1, 0.16), Color(CYAN, 0.35)))
	b.add_theme_stylebox_override("hover", _plate(Color(0.09, 0.15, 0.24), Color(CYAN, 0.7)))
	b.add_theme_stylebox_override("pressed", _plate(Color(0.12, 0.55, 0.7), CYAN))
	b.add_theme_stylebox_override("hover_pressed", _plate(Color(0.14, 0.62, 0.78), Color.WHITE))
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
	return b

func _plate(fill: Color, edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(6)
	return box

func _row(title: String, about: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var names := VBoxContainer.new()
	names.custom_minimum_size = Vector2(420, 0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := _label(title, 19, Color.WHITE)
	t.add_theme_font_override("font", Fonts.ui_bold())
	names.add_child(t)
	names.add_child(_label(about, 14, DIM))
	row.add_child(names)
	_body.add_child(row)
	return row

func _choice(title: String, about: String, options: Array, chosen: int, on_pick: Callable) -> void:
	var row := _row(title, about)
	var buttons: Array[Button] = []
	for i in options.size():
		var b := _button(String(options[i]), func() -> void: pass)
		b.toggle_mode = true
		b.button_pressed = i == chosen
		b.custom_minimum_size = Vector2(130, 42)
		buttons.append(b)
		row.add_child(b)
	for i in buttons.size():
		buttons[i].pressed.connect(func() -> void:
			for k in buttons.size(): buttons[k].set_pressed_no_signal(k == i)
			on_pick.call(i))

func _slider(title: String, about: String, low: float, high: float, value: float, on_change: Callable) -> void:
	var row := _row(title, about)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 5.0
	slider.value = value
	slider.custom_minimum_size = Vector2(200, 42)
	slider.focus_mode = Control.FOCUS_NONE
	row.add_child(slider)
	var number := _label("%d" % roundi(value), 19, Color(1.0, 0.9, 0.55))
	number.custom_minimum_size = Vector2(56, 0)
	row.add_child(number)
	slider.value_changed.connect(func(v: float) -> void:
		number.text = "%d" % roundi(v)
		on_change.call(v))

const MOVES := ["move_up", "move_down", "move_left", "move_right"]

func _key_row(action: String, title: String, about: String, conflicts: Dictionary = {}) -> void:
	var row := _row(title, about)
	var keys: Array = _app().keys_of(action)
	# Every rebindable action supports 2 independent slots (slot 0 primary + slot 1 secondary) + per-action reset!
	for slot in 2:
		var tag := "%s|%d" % [action, slot]
		var code := int(keys[slot]) if slot < keys.size() else 0
		var shown: String = _app().key_name(code) if code != 0 else "미할당"
		var is_dup := code != 0 and conflicts.has(code)
		var prefix := ("WASD " if slot == 0 else "방향 ") if action in MOVES else ("키1 " if slot == 0 else "키2 ")
		var label_txt := ("⚠ " if is_dup else "") + prefix + shown
		var cell := _button(label_txt if _waiting != tag else "입력 대기…", func() -> void:
			_waiting = tag
			_build())
		cell.name = "Key_%s_%d" % [action, slot]
		cell.custom_minimum_size = Vector2(124, 40)
		if _waiting == tag:
			cell.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
		elif is_dup:
			cell.add_theme_stylebox_override("normal", _plate(Color(0.24, 0.08, 0.10), Color("ff6b78")))
			cell.add_theme_color_override("font_color", Color("ffadb6"))
			cell.tooltip_text = "중복 키 경고: %s" % " · ".join(conflicts[code])
		row.add_child(cell)
	var rst := _button("↺", func() -> void:
		_app().reset_key(action)
		_build())
	rst.tooltip_text = "이 조작키를 기본값으로 되돌립니다"
	rst.custom_minimum_size = Vector2(40, 40)
	row.add_child(rst)

func _input(event: InputEvent) -> void:
	if _waiting == "": return
	var code := 0
	if event is InputEventKey and event.pressed and not event.echo:
		code = (event as InputEventKey).physical_keycode
	elif event is InputEventMouseButton and event.pressed:
		var mb: int = int((event as InputEventMouseButton).button_index)
		if mb in [MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]:
			code = -mb
		else:
			return
	else:
		return
	get_viewport().set_input_as_handled()
	var action := _waiting
	_waiting = ""
	if code != KEY_ESCAPE:
		if action.contains("|"): _app().set_key(action.get_slice("|", 0), code, int(action.get_slice("|", 1)))
		else: _app().set_key(action, code)
	_build()

## True while a key is being changed (the panel then leaves ESC alone).
func capturing() -> bool:
	return _waiting != ""
