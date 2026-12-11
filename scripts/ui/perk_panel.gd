extends Control
## The perk (특전) window, under the attribute window: a header that folds and unfolds it (click, or press F), under it the perk gauge
## (user request 2026-10-22: fills to 100% for each perk, three in a run, see RunState.perk_gauge) and, unfolded, three rows (perk 1 / 2 / 3)
## with the two perks on offer at each level as icon buttons. The chosen perk shines in blue-violet, the one not taken is dim, a level not reached
## yet is locked. Hover shows the name and what it does. It never pauses the game (user request 2026-10-17).

const HudPlate = preload("res://scripts/ui/hud_plate.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")

const WIDTH := 266.0 # the 기체 속성 panel's width (2026-10-30 user: the two were far apart in size; was 340)
const HEADER := 30.0 # as the 기체 속성 header (was 38)
const GAUGE := 26.0
const ROW := 60.0
const ACCENT := Color(0.40, 0.58, 1.0)
const SECOND := Color(0.68, 0.45, 1.0)

var header: Button
var body: Control
var expanded := false
var slots := {}
var _signature := ""
var _textures := {}
var gauge: Control
var gauge_part := 0.0
var gauge_tier := 0

var ship_id := ""

func _init(ship: String = "") -> void:
	ship_id = ship
	name = "PerkPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Keep the collapsed selector directly above the central vitals plate.  The
	# old right-side placement disappeared among enemies and edge warnings.
	position = Vector2(470.0, 516.0)
	size = Vector2(WIDTH, HEADER)
	header = Button.new()
	header.name = "PerkHeader"
	header.focus_mode = Control.FOCUS_NONE
	header.size = Vector2(WIDTH, HEADER)
	header.add_theme_font_size_override("font_size", 16) # the same size as the 기체 속성 header (2026-10-29 user)
	header.add_theme_color_override("font_color", ACCENT.lightened(0.25))
	header.pressed.connect(toggle)
	add_child(header)
	gauge = Control.new()
	gauge.name = "PerkGauge"
	gauge.position = Vector2(0, HEADER + 3.0)
	gauge.size = Vector2(WIDTH, GAUGE)
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gauge.draw.connect(_draw_gauge)
	add_child(gauge)
	size.y = HEADER + 3.0 + GAUGE
	body = Control.new()
	body.name = "PerkBody"
	# Unfold upward so the perk list never covers the health/shield bars (or downward when placed at the top, open_down).
	body.position = Vector2(0, -(ROW * 3.0 + 16.0))
	body.size = Vector2(WIDTH, ROW * 3.0 + 10.0)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.visible = false
	add_child(body)
	var plate := HudPlate.new()
	plate.cut = 12.0
	plate.size = body.size
	body.add_child(plate)
	var ship_pairs: Dictionary = Synergy.pairs_for(ship_id)
	var levels: Array = ship_pairs.keys()
	levels.sort()
	for row in levels.size():
		var level: int = levels[row]
		var tag := Label.new()
		tag.text = str(row + 1) # just the number: the panel is 266 wide now (2026-10-30)
		tag.position = Vector2(10, 5.0 + ROW * row + 14.0)
		tag.add_theme_font_size_override("font_size", 15)
		tag.add_theme_color_override("font_color", Color(0.7, 0.8, 0.95))
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(tag)
		var pair: Array = ship_pairs[level]
		for column in pair.size():
			var perk: Dictionary = pair[column]
			var slot := Button.new()
			slot.name = "Perk_" + String(perk.id)
			var slot_w := (WIDTH - 28.0 - 10.0) / 2.0 # two slots beside the level number, sized to the panel
			slot.position = Vector2(28.0 + (slot_w + 4.0) * column, 5.0 + ROW * row)
			slot.size = Vector2(slot_w, ROW - 6.0)
			slot.focus_mode = Control.FOCUS_NONE
			slot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART # a long name takes two lines instead of being cut
			slot.add_theme_font_size_override("font_size", 13)
			slot.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			slot.expand_icon = true
			slot.add_theme_constant_override("icon_max_width", 26)
			slot.text = String(perk.name)
			# The panel remains a quick overview; hover exposes the full effect.
			slot.tooltip_text = "%s\n%s" % [String(perk.name), String(perk.description)]
			var path := "res://assets/perks/%s.svg" % String(perk.id)
			if not ResourceLoader.exists(path): path = "res://assets/perks/%s.png" % String(perk.id)
			if ResourceLoader.exists(path): slot.icon = load(path)
			body.add_child(slot)
			slots[String(perk.id)] = {"button": slot, "level": level}

func toggle() -> void:
	set_expanded(not expanded)

var open_down := false # placed at the top right (2026-10-28): the list unfolds below the gauge

func set_expanded(value: bool) -> void:
	expanded = value
	body.visible = value
	if open_down: body.position = Vector2(0, HEADER + 3.0 + GAUGE + 6.0)
	size.y = HEADER + 3.0 + GAUGE

## The gauge toward the next perk: `part` 0..1, `tier` perks taken so far.
func update_gauge(part: float, tier: int) -> void:
	if is_equal_approx(part, gauge_part) and tier == gauge_tier: return
	gauge_part = part
	gauge_tier = tier
	gauge.queue_redraw()

## A parallelogram `length` long inside the gauge, its ends leaning with the plate (8 px over the height).
func _slanted(w: float, h: float, length: float) -> PackedVector2Array:
	var top := 5.0
	var bottom := h - 5.0
	var left_top := 2.0 + 8.0 * (1.0 - top / h) + 6.0
	var left_bottom := 2.0 + 8.0 * (1.0 - bottom / h) + 6.0
	return PackedVector2Array([Vector2(left_top, top), Vector2(left_top + length, top), Vector2(left_bottom + length, bottom), Vector2(left_bottom, bottom)])

func _draw_gauge() -> void:
	var w := gauge.size.x
	var h := gauge.size.y
	var plate := PackedVector2Array([Vector2(8, 0), Vector2(w, 0), Vector2(w - 8, h), Vector2(0, h)])
	gauge.draw_colored_polygon(plate, Color(0.03, 0.05, 0.12, 0.92))
	var done := gauge_tier >= 3
	var fill := 1.0 if done else gauge_part
	var colour := ACCENT.lerp(SECOND, fill)
	# The track and the fill lean like the plate's ends (2026-10-29 user: a square fill looked wrong in a slanted plate).
	var track := _slanted(w, h, w - 64.0)
	gauge.draw_colored_polygon(track, Color(colour, 0.15))
	var bar := _slanted(w, h, (w - 64.0) * fill)
	if fill > 0.0:
		gauge.draw_colored_polygon(bar, Color(colour, 0.9))
		gauge.draw_line(bar[0], bar[1], Color(1, 1, 1, 0.6), 1.0)
	for k in 3:
		var pip := Vector2(w - 46.0 + 13.0 * float(k), h * 0.5)
		gauge.draw_circle(pip, 4.5, SECOND.lightened(0.3) if k < gauge_tier else Color(0.3, 0.35, 0.5, 0.8))
	gauge.draw_polyline(PackedVector2Array([plate[0], plate[1], plate[2], plate[3], plate[0]]), Color(colour, 0.6), 1.0, true)
	if fill >= 0.999 and not done:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
		gauge.draw_polyline(PackedVector2Array([bar[0], bar[1], bar[2], bar[3], bar[0]]), Color(1, 1, 1, 0.5 * pulse), 2.0, true)

## Refreshes the header and every slot from the run: `owned` is the perk dictionary, `level` the ship's level.
func update_perks(owned: Dictionary, level: int) -> void:
	var signature := "%d:%d:%s" % [level, gauge_tier, ",".join(PackedStringArray(owned.keys().map(func(k: Variant) -> String: return String(k))))]
	if signature == _signature: return
	_signature = signature
	var taken := 0
	for id: String in slots:
		if owned.has(id): taken += 1
	var ship_pairs: Dictionary = Synergy.pairs_for(ship_id)
	header.text = "특전  -  %d / %d   [F]" % [taken, ship_pairs.size()]
	for id: String in slots:
		var entry: Dictionary = slots[id]
		var button: Button = entry.button
		var chosen := owned.has(id)
		var level_perks: Array = ship_pairs[int(entry.level)]
		var sibling_taken := false
		for perk: Dictionary in level_perks:
			if owned.has(perk.id) and perk.id != id: sibling_taken = true
		var keys: Array = ship_pairs.keys()
		keys.sort()
		var reached := gauge_tier > keys.find(int(entry.level)) or chosen
		var colour := ACCENT.lerp(SECOND, 0.5)
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(4)
		if chosen:
			style.bg_color = Color(colour, 0.28)
			style.border_color = colour.lightened(0.3)
			style.set_border_width_all(2)
			style.shadow_color = Color(colour, 0.55)
			style.shadow_size = 6
			button.modulate = Color(1, 1, 1, 1)
		else:
			style.bg_color = Color(0.04, 0.07, 0.15, 0.85)
			style.border_color = Color(colour, 0.35 if reached and not sibling_taken else 0.18)
			style.set_border_width_all(1)
			button.modulate = Color(1, 1, 1, 0.9 if (reached and not sibling_taken) else 0.38)
		for state_name: String in ["normal", "hover", "pressed", "focus", "disabled"]: button.add_theme_stylebox_override(state_name, style)
		button.add_theme_color_override("font_color", Color(0.9, 0.94, 1.0))
		button.add_theme_color_override("font_hover_color", Color.WHITE)
		button.add_theme_color_override("icon_normal_color", colour.lightened(0.55) if chosen else Color(0.82, 0.88, 1.0))
		button.add_theme_color_override("icon_hover_color", Color.WHITE)
		button.add_theme_color_override("icon_pressed_color", Color.WHITE)

## The coloured hover box (RichTip, 2026-10-29).
func _make_custom_tooltip(for_text: String) -> Object:
	return preload("res://scripts/ui/rich_tip.gd").make(for_text)
