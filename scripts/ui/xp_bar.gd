extends Control
## The experience bar along the bottom of the screen (user request 2026-10-18, after the picture): a thin black-edged bar filled with green and,
## above its left end, a squared tab with the level. No experience numbers. `value` / `max_value` work like a ProgressBar's; the first child
## label carries the level text.

const Fonts = preload("res://scripts/ui/fonts.gd")
const GREEN := Color(0.46, 0.92, 0.22)
const BAR_HEIGHT := 9.0
const TAB := Vector2(86, 24)

var value := 0.0:
	set(new_value):
		value = new_value
		queue_redraw()
var max_value := 100.0:
	set(new_value):
		max_value = maxf(1.0, new_value)
		queue_redraw()
var label: Label

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, BAR_HEIGHT + TAB.y + 2.0)
	label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(2, 0)
	label.size = Vector2(TAB.x - 14.0, TAB.y)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", Fonts.number())
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(0.92, 1.0, 0.85))
	add_child(label)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and label != null: label.position.y = size.y - BAR_HEIGHT - TAB.y

func _draw() -> void:
	var y0 := size.y - BAR_HEIGHT
	var black := Color(0.0, 0.0, 0.0, 0.95)
	# The tab: square on the left, its right edge slanted down into the bar.
	var tab := PackedVector2Array([Vector2(0, y0 - TAB.y), Vector2(TAB.x - 12.0, y0 - TAB.y), Vector2(TAB.x, y0), Vector2(0, y0)])
	draw_colored_polygon(tab, Color(0.03, 0.07, 0.05, 0.94))
	draw_polyline(tab + PackedVector2Array([tab[0]]), black, 2.5, true)
	draw_polyline(tab + PackedVector2Array([tab[0]]), Color(GREEN, 0.95), 1.5, true)
	# The bar.
	draw_rect(Rect2(0, y0, size.x, BAR_HEIGHT), Color(0.02, 0.05, 0.03, 0.92))
	var fraction := clampf(value / max_value, 0.0, 1.0)
	if fraction > 0.0:
		var width := (size.x - 4.0) * fraction
		draw_rect(Rect2(2, y0 + 2, width, BAR_HEIGHT - 4), GREEN.darkened(0.2))
		draw_rect(Rect2(2, y0 + 2, width, (BAR_HEIGHT - 4) * 0.5), GREEN.lightened(0.15))
		draw_line(Vector2(2 + width, y0 + 1), Vector2(2 + width, y0 + BAR_HEIGHT - 1), Color(1, 1, 1, 0.8), 1.5)
	draw_rect(Rect2(0, y0, size.x, BAR_HEIGHT), black, false, 2.0)
	# A continuous pale-green line round the track itself, lighter and quieter than the tab's border
	# (user request 2026-10-20).
	draw_rect(Rect2(0.5, y0 + 0.5, size.x - 1.0, BAR_HEIGHT - 1.0), Color(GREEN.lightened(0.45), 0.6), false, 1.0)
