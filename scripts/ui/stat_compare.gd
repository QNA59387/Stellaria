extends Control
## The ship selection's number rows (user request 2026-10-22): one row per stat, DPS first, the name in the display font and the value
## in the number font. Hovering a row opens a small card beside the plate: the value, the average of all six ships, and a green up
## arrow (better than average), a red down arrow (worse) or a grey dash (within 5%) with the difference in percent.

const Fonts = preload("res://scripts/ui/fonts.gd")
const FONT_NUM := preload("res://assets/fonts/Orbitron-Bold.ttf")
const ROW_H := 20.5 # 13 rows and the header fit the 300 px plate (user report 2026-10-23: the last row was cut off)
const GOOD := Color(0.35, 1.0, 0.5)
const BAD := Color(1.0, 0.36, 0.38)
const EVEN := Color(0.62, 0.66, 0.74)

var rows: Array = []
var averages: Dictionary = {}
var hovered := -1

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func set_rows(values: Array, average: Dictionary) -> void:
	rows = values
	averages = average
	custom_minimum_size = Vector2(222, ROW_H * float(rows.size() + 1))
	size = custom_minimum_size
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var index := int((event as InputEventMouseMotion).position.y / ROW_H) - 1
		var next := index if index >= 0 and index < rows.size() else -1
		if next != hovered:
			hovered = next
			queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and hovered != -1:
		hovered = -1
		queue_redraw()

## -1, 0 or 1: worse, about even (within 5%) or better than the average.
static func verdict(value: float, average: float, better: int) -> int:
	if absf(average) < 0.0001: return 0
	var diff := (value - average) / absf(average)
	if absf(diff) <= 0.05: return 0
	return 1 if diff * float(better) > 0.0 else -1

func _draw() -> void:
	var name_font := Fonts.button()
	draw_string(name_font, Vector2(0, ROW_H * 0.72), "기체 수치", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.62, 0.72, 0.85))
	for i in rows.size():
		var row: Dictionary = rows[i]
		var top := ROW_H * float(i + 1)
		if i == hovered: draw_rect(Rect2(Vector2(-6, top + 1), Vector2(size.x + 12, ROW_H - 2)), Color(0.28, 0.85, 1.0, 0.14))
		var first := i == 0
		draw_string(name_font, Vector2(0, top + ROW_H * 0.72), String(row.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.86, 0.45) if first else Color(0.80, 0.87, 0.96))
		var text := String(row.text)
		var width := FONT_NUM.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string(FONT_NUM, Vector2(size.x - width, top + ROW_H * 0.72), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.86, 0.45))
	if hovered >= 0: _draw_card(rows[hovered], ROW_H * float(hovered + 1))

## The comparison card, to the left of the plate at the hovered row.
func _draw_card(row: Dictionary, top: float) -> void:
	var average := float(averages.get(row.name, 0.0))
	var value := float(row.value)
	var call := verdict(value, average, int(row.get("better", 1)))
	var colour := GOOD if call > 0 else (BAD if call < 0 else EVEN)
	var card := Rect2(Vector2(-232, top - 18), Vector2(212, 60))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.05, 0.11, 0.97)
	style.border_color = Color(colour, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	draw_style_box(style, card)
	var name_font := Fonts.button()
	draw_string(name_font, card.position + Vector2(12, 22), String(row.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.9, 0.95, 1.0))
	draw_string(name_font, card.position + Vector2(12, 46), "평균", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.62, 0.70, 0.82))
	var average_text := ("%.2f" % average) if average < 10.0 else ("%.1f" % average)
	draw_string(FONT_NUM, card.position + Vector2(48, 46), average_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.85, 0.9, 1.0))
	# The arrow and the difference.
	var mark := card.position + Vector2(card.size.x - 64, 30)
	if call > 0: draw_colored_polygon(PackedVector2Array([mark + Vector2(0, -10), mark + Vector2(9, 6), mark + Vector2(-9, 6)]), colour)
	elif call < 0: draw_colored_polygon(PackedVector2Array([mark + Vector2(0, 10), mark + Vector2(9, -6), mark + Vector2(-9, -6)]), colour)
	else: draw_rect(Rect2(mark + Vector2(-8, -2), Vector2(16, 4)), colour)
	var diff := 0.0 if absf(average) < 0.0001 else (value - average) / absf(average) * 100.0
	draw_string(FONT_NUM, mark + Vector2(14, 6), "%+d%%" % roundi(diff), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, colour)
