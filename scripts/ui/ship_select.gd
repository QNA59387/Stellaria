extends Control
## Ship selection (user request 2026-10-16): the menu's start entry opens this before a run. Left the six ships, centre a preview
## with name and role, right the hexagon chart (six axes, real starting numbers in the tooltips), pros and cons and the start
## cards; below Back and Launch. Every ship is open from the start; the last choice is remembered by App.

signal launched(ship_id: String)
signal closed

const Ships = preload("res://scripts/core/ships.gd")
const Visuals = preload("res://scripts/ui/visuals.gd")
const HudPlate = preload("res://scripts/ui/hud_plate.gd")

const ACCENT := Color("40dfe8")

var catalog: Dictionary = {}
var selected := Ships.DEFAULT
var list_buttons := {}
var launch_button: Button
var back_button: Button
var preview_view: Control
var chart: Control
var name_label: Label
var role_label: Label
var desc_label: Label
var stats_label: Label
var stats_value_label: Label
var info_label: Label
var cards_label: Label

## Draws the chosen ship large, slowly turning its engines; nothing here touches the run.
class Preview extends Control:
	var ship_style: Dictionary = {}
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(_dt: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var time := Time.get_ticks_msec() * 0.001
		var centre := size * 0.5 + Vector2(0, 34.0 + 5.0 * sin(time * 1.6))
		
		draw_set_transform(centre, 0.0, Vector2.ONE * 3.3)
		Visuals.ship(self, Vector2.ZERO, -PI * 0.5, time, false, true, ship_style)
		draw_set_transform(Vector2.ZERO)

## The hexagon: rings at 2/4/6/8/10, one axis per stat, the ship's polygon filled. Hovering an axis shows its numbers.
class Hex extends Control:
	var labels: Array = []
	var scores: Array = []
	var tips: Array = []
	var colour := Color("40dfe8")
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		custom_minimum_size = Vector2(300, 270)
	func set_data(new_labels: Array, new_scores: Array, new_tips: Array, new_colour: Color) -> void:
		labels = new_labels
		scores = new_scores
		tips = new_tips
		colour = new_colour
		queue_redraw()
	func _centre() -> Vector2:
		return size * 0.5 + Vector2(0, 4)
	func _radius() -> float:
		return minf(size.x, size.y) * 0.5 - 40.0
	func _point(index: int, fraction: float) -> Vector2:
		var angle := -PI * 0.5 + float(index) * TAU / 6.0
		return _centre() + Vector2.from_angle(angle) * _radius() * fraction
	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			var best := -1
			var near := 64.0
			for i in labels.size():
				var d := get_local_mouse_position().distance_to(_point(i, 1.0 + 0.16))
				if d < near:
					near = d
					best = i
			tooltip_text = "%s %.1f / 10\n%s" % [labels[best], scores[best], tips[best]] if best >= 0 else ""
	func _draw() -> void:
		if labels.is_empty(): return
		for ring in range(2, 11, 2):
			var line := PackedVector2Array()
			for i in 6: line.append(_point(i, float(ring) / 10.0))
			line.append(line[0])
			draw_polyline(line, Color(0.55, 0.75, 0.95, 0.30 if ring < 10 else 0.6), 1.2, true)
		for i in 6: draw_line(_centre(), _point(i, 1.0), Color(0.55, 0.75, 0.95, 0.30), 1.0, true)
		var shape := PackedVector2Array()
		for i in 6: shape.append(_point(i, clampf(float(scores[i]) / 10.0, 0.0, 1.0)))
		draw_colored_polygon(shape, Color(colour, 0.28))
		shape.append(shape[0])
		draw_polyline(shape, colour, 2.4, true)
		for i in 6:
			draw_circle(_point(i, clampf(float(scores[i]) / 10.0, 0.0, 1.0)), 3.6, colour.lightened(0.4))
			var label_at := _point(i, 1.0 + 0.16)
			var text := "%s %.1f" % [labels[i], scores[i]]
			draw_string(get_theme_default_font(), label_at + Vector2(-44, 5), text, HORIZONTAL_ALIGNMENT_CENTER, 88, 15, Color(0.9, 0.95, 1.0))

func setup(source_catalog: Dictionary, current: String) -> void:
	catalog = source_catalog
	selected = Ships.safe_id(current)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color("050d19")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var title := Label.new()
	title.text = "기체 선택"
	title.position = Vector2(40, 22)
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", ACCENT)
	add_child(title)
	var hint := Label.new()
	hint.text = "육각형은 시작 카드까지 적용된 출격 시 성능입니다 · 축에 마우스를 올리면 실제 수치가 보입니다"
	hint.position = Vector2(40, 66)
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color("95abc3"))
	add_child(hint)
	# Left: the list.
	var list := VBoxContainer.new()
	list.position = Vector2(40, 108)
	list.add_theme_constant_override("separation", 8)
	add_child(list)
	for ship: Dictionary in Ships.SHIPS:
		var button := Button.new()
		button.name = "Ship_" + String(ship.id)
		button.text = "%s  -  %s" % [ship.name, ship.role]
		button.custom_minimum_size = Vector2(300, 62)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.toggle_mode = true
		button.add_theme_font_size_override("font_size", 21)
		var chosen_style := StyleBoxFlat.new()
		chosen_style.bg_color = Color(ship.style.get("neon", ACCENT), 0.22)
		chosen_style.border_color = ship.style.get("neon", ACCENT)
		chosen_style.set_border_width_all(2)
		chosen_style.set_corner_radius_all(3)
		button.add_theme_stylebox_override("pressed", chosen_style)
		button.add_theme_stylebox_override("hover_pressed", chosen_style)
		button.pressed.connect(_choose.bind(String(ship.id)))
		list.add_child(button)
		list_buttons[ship.id] = button
	# Centre: the preview and the text under it.
	var centre_plate := HudPlate.new()
	centre_plate.position = Vector2(372, 108)
	centre_plate.size = Vector2(300, 480)
	centre_plate.cut = 18.0
	add_child(centre_plate)
	preview_view = Preview.new()
	preview_view.position = Vector2(372, 118)
	preview_view.size = Vector2(300, 250)
	add_child(preview_view)
	name_label = _label(Vector2(384, 372), Vector2(276, 40), 32, Color.WHITE)
	role_label = _label(Vector2(384, 414), Vector2(276, 28), 20, ACCENT)
	desc_label = _label(Vector2(384, 450), Vector2(276, 130), 18, Color("c3d3e6"))
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Right: the chart, pros and cons, the start cards.
	chart = Hex.new()
	chart.position = Vector2(700, 100)
	chart.size = Vector2(300, 270)
	add_child(chart)
	# Far right: the numbers behind the chart.
	stats_label = _label(Vector2(1022, 112), Vector2(236, 260), 17, Color("d5e2f3"))
	stats_value_label = _label(Vector2(1022, 112), Vector2(236, 260), 17, Color.WHITE)
	stats_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	info_label = _label(Vector2(700, 376), Vector2(520, 110), 18, Color("d5e2f3"))
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cards_label = _label(Vector2(700, 484), Vector2(520, 110), 17, Color("b6c8dc"))
	cards_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Below: Back and Launch.
	back_button = _bottom_button("뒤로 가기  /  ESC", Vector2(372, 628), func() -> void: closed.emit())
	launch_button = _bottom_button("출격", Vector2(700, 628), func() -> void: launched.emit(selected))
	launch_button.add_theme_font_size_override("font_size", 28)
	_choose(selected)
	launch_button.grab_focus()

func _label(at: Vector2, label_size: Vector2, font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.position = at
	label.size = label_size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label

func _bottom_button(text: String, at: Vector2, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = at
	button.custom_minimum_size = Vector2(300, 56)
	button.size = Vector2(300, 56)
	button.pressed.connect(action)
	add_child(button)
	return button

## Selects a ship and fills the right and centre panels from the ship table and a preview state.
func _choose(id: String) -> void:
	selected = Ships.safe_id(id)
	var ship := Ships.by_id(selected)
	for key: String in list_buttons: list_buttons[key].set_pressed_no_signal(key == selected)
	var state := Ships.preview(selected, catalog)
	var rows := Ships.metrics(state)
	var scores := []
	var tips := []
	for row: Dictionary in rows:
		scores.append(float(row.score))
		tips.append(String(row.text))
	var colour: Color = ship.style.get("neon", ACCENT)
	chart.set_data(Ships.AXES, scores, tips, colour)
	(preview_view as Preview).ship_style = Ships.style_of(selected)
	name_label.text = String(ship.name)
	var numbers := Ships.stat_lines(state)
	var names: Array[String] = ["기체 수치"]
	var values: Array[String] = [""]
	for row: Array in numbers:
		names.append(String(row[0]))
		values.append(String(row[1]))
	stats_label.text = "\n".join(names)
	stats_value_label.text = "\n".join(values)
	role_label.text = "%s  -  속성 %s" % [ship.role, ship.attr]
	desc_label.text = String(ship.desc)
	info_label.text = "장점  %s\n단점  %s\n궁극기  %s" % [ship.pros, ship.cons, Ships.ultimate_text(selected)]
	var lines: Array[String] = ["시작 카드"]
	for card_id: String in ship.cards:
		for card: Dictionary in catalog.upgrades:
			if card.id == card_id: lines.append("  · %s  —  %s" % [card.name, card.description])
	cards_label.text = "\n".join(lines)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo(): return
	if event.is_action_pressed("pause_codex"):
		get_viewport().set_input_as_handled()
		closed.emit()
