extends PanelContainer
## The damage record on the pause tab (user request 2026-10-21): on the left of the pause panel, every attribute with the damage it
## dealt this run (its share as a bar); clicking one opens it to its cards, largest first, each with its damage and share. Summons
## (드론, 궤도 위성, 추적 소환수), the gun, ultimates and the rest are in too. Data: DamageBook.groups.

const DamageBook = preload("res://scripts/ui/damage_book.gd")
const AttrIcons = preload("res://scripts/ui/attr_icons.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const FONT_NUM := preload("res://assets/fonts/Orbitron-Bold.ttf")
const ACCENT := Color(0.28, 0.85, 1.0)
const MUTED := Color(0.55, 0.65, 0.76)
const NEUTRAL := Color(0.78, 0.84, 0.94)
const ULT := Color(1.0, 0.82, 0.35)

var state: RefCounted
## Attributes opened to their cards (kept while the panel is rebuilt by a click).
var opened: Dictionary = {}
var list: VBoxContainer
var total_label: Label

func _init(run_state: RefCounted = null) -> void:
	state = run_state
	name = "DamageReport"
	custom_minimum_size = Vector2(330, 400)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.05, 0.09, 0.85)
	style.border_color = Color(ACCENT, 0.4)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	var title := Label.new()
	title.text = "피해 기록"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", Fonts.ui_bold())
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", ACCENT.lightened(0.3))
	head.add_child(title)
	var sum := Label.new()
	sum.name = "Total"
	total_label = sum
	sum.add_theme_font_override("font", FONT_NUM)
	sum.add_theme_font_size_override("font_size", 16)
	sum.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	head.add_child(sum)
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color(ACCENT, 0.45)
	column.add_child(rule)
	var scroll := ScrollContainer.new()
	scroll.name = "DamageScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	refresh()

static func colour_of(attr: String) -> Color:
	if attr == "궁극기": return ULT
	return AttrIcons.colour_of(attr) if AttrIcons.has_icon(attr) else NEUTRAL

## Rebuilds the rows from the run's record.
func refresh() -> void:
	if state == null or list == null: return
	for child: Node in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var everything: float = DamageBook.total(state)
	total_label.text = DamageBook.short(everything) if everything > 0.0 else ""
	var groups: Array = DamageBook.groups(state)
	if groups.is_empty():
		var note := Label.new()
		note.text = "아직 준 피해가 없습니다."
		note.add_theme_font_size_override("font_size", 16)
		note.add_theme_color_override("font_color", MUTED)
		list.add_child(note)
		return
	for group: Dictionary in groups:
		var attr := String(group.attr)
		var row := _row(attr, float(group.total), float(group.total) / maxf(1.0, everything), bool(opened.get(attr, false)))
		list.add_child(row)
		if bool(opened.get(attr, false)):
			for card: Dictionary in group.cards:
				list.add_child(_card_row(String(card.name), float(card.amount), float(card.amount) / maxf(1.0, float(group.total)), colour_of(attr)))

func toggle(attr: String) -> void:
	opened[attr] = not bool(opened.get(attr, false))
	refresh()

## An attribute: its badge, name, damage, share and a bar; a click opens it.
func _row(attr: String, amount: float, share: float, open: bool) -> Button:
	var colour := colour_of(attr)
	var button := Button.new()
	button.name = "Attr_%s" % attr
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 52)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for key in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(colour, 0.10 if key == "normal" else 0.2)
		style.border_color = Color(colour, 0.75)
		style.border_width_left = 4
		style.set_corner_radius_all(4)
		button.add_theme_stylebox_override(key, style)
	button.pressed.connect(toggle.bind(attr))
	var face := _Face.new()
	face.attr = attr; face.colour = colour; face.amount = amount; face.share = share; face.open = open
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(face)
	return button

func _card_row(card_name: String, amount: float, share: float, colour: Color) -> Control:
	var face := _Face.new()
	face.card = card_name; face.colour = colour; face.amount = amount; face.share = share
	face.custom_minimum_size = Vector2(0, 36)
	return face

## One drawn row: an attribute (badge, name, arrow) or a card (indented name), the number and share on the right, a bar under it.
class _Face extends Control:
	var attr := ""
	var card := ""
	var colour := Color.WHITE
	var amount := 0.0
	var share := 0.0
	var open := false

	func _draw() -> void:
		var font: Font = Fonts.ui_bold()
		var numbers: Font = FONT_NUM
		var h := size.y
		if attr != "":
			var badge := Vector2(22, h * 0.42)
			if AttrIcons.has_icon(attr): AttrIcons.draw_icon(self, attr, badge, 11.0)
			else:
				draw_circle(badge, 13.5, Color(colour, 0.25))
				draw_circle(badge, 11.0, Color(0.03, 0.04, 0.09, 0.96))
				draw_arc(badge, 11.0, 0.0, TAU, 32, colour, 2.2, true)
				if attr == "궁극기":
					var star := PackedVector2Array()
					for i in 10: star.append(badge + Vector2.from_angle(-PI * 0.5 + float(i) * PI / 5.0) * (6.5 if i % 2 == 0 else 2.8))
					draw_colored_polygon(star, colour)
				else:
					draw_circle(badge, 3.0, colour)
					draw_arc(badge, 6.5, 0.0, TAU, 20, Color(colour, 0.7), 1.2, true)
			draw_string(font, Vector2(42, h * 0.42 + 6), attr, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, colour.lightened(0.35))
			# The arrow: down when open.
			var tip := Vector2(42 + font.get_string_size(attr, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 14, h * 0.42)
			var arrow := PackedVector2Array([tip + Vector2(-4, -3), tip + Vector2(4, -3), tip + Vector2(0, 3)]) if open else PackedVector2Array([tip + Vector2(-2, -4), tip + Vector2(-2, 4), tip + Vector2(4, 0)])
			draw_colored_polygon(arrow, Color(colour, 0.85))
		else:
			draw_string(font, Vector2(30, h * 0.45 + 5), card, HORIZONTAL_ALIGNMENT_LEFT, size.x - 150, 15, Color(0.88, 0.93, 1.0))
		var number := DamageBook.short(amount)
		var percent := "%d%%" % roundi(share * 100.0)
		var number_size := 14 if attr != "" else 12
		var percent_x := size.x - 6.0 - numbers.get_string_size(percent, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(numbers, Vector2(percent_x, h * 0.42 + 5), percent, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(colour, 0.9))
		var number_x := size.x - 56.0 - numbers.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, number_size).x
		draw_string(numbers, Vector2(number_x, h * 0.42 + 5), number, HORIZONTAL_ALIGNMENT_LEFT, -1, number_size, Color(1.0, 0.9, 0.55))
		# The share bar.
		var left := 42.0 if attr != "" else 30.0
		var bar := Rect2(left, h - 9.0, size.x - left - 8.0, 4.0)
		draw_rect(bar, Color(colour, 0.15))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(share, 0.0, 1.0), bar.size.y)), Color(colour, 0.85))
