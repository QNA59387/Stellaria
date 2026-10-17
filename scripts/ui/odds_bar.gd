extends Control
## One bar of the odds tab: a dark channel, the share as a coloured bar with a bright top and a soft glow, and ticks every quarter.

var share := 0.0
var colour := Color(0.3, 0.85, 1.0)

func _init() -> void:
	custom_minimum_size = Vector2(0, 24)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var channel := Rect2(Vector2(0, 4), Vector2(size.x, size.y - 8))
	draw_rect(channel, Color(0.03, 0.06, 0.1, 0.9))
	draw_rect(channel, Color(colour, 0.22), false, 1.0)
	var width := channel.size.x * clampf(share, 0.0, 1.0)
	if width > 0.5:
		var bar := Rect2(channel.position, Vector2(width, channel.size.y))
		draw_rect(bar.grow(2.0), Color(colour, 0.14))
		draw_rect(bar, colour.darkened(0.35))
		draw_rect(Rect2(bar.position, Vector2(width, bar.size.y * 0.5)), colour)
		draw_line(bar.position + Vector2(0, 1), bar.position + Vector2(width, 1), Color(1, 1, 1, 0.55), 1.2)
		draw_line(Vector2(bar.end.x, bar.position.y - 2), Vector2(bar.end.x, bar.end.y + 2), Color(1, 1, 1, 0.9), 2.0)
	for quarter in range(1, 4):
		var x := channel.size.x * float(quarter) * 0.25
		draw_line(Vector2(x, channel.position.y), Vector2(x, channel.end.y), Color(0, 0, 0, 0.35), 1.0)
