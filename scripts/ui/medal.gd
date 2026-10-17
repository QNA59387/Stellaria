extends Control
## A round medal of a badge grade (or an empty ring for none): the leaderboard's detail page and the mission report use it.

const Fonts = preload("res://scripts/ui/fonts.gd")

var tier := 0
var tier_name := ""
var colour := Color(0.4, 0.45, 0.5)

func _init() -> void:
	custom_minimum_size = Vector2(44, 44)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var c := size * 0.5
	if tier > 0:
		draw_circle(c, 20.0, colour.darkened(0.55))
		draw_circle(c, 17.0, colour)
		draw_arc(c, 17.0, -2.6, -0.6, 12, Color(1, 1, 1, 0.55), 2.0, true)
	else:
		draw_arc(c, 17.0, 0.0, TAU, 28, Color(colour, 0.8), 1.6, true)
	if tier > 0:
		# A small star pressed into the medal, in the dark of the rim.
		var star := PackedVector2Array()
		for k in 10:
			star.append(c + Vector2.from_angle(-PI * 0.5 + float(k) * PI / 5.0) * (10.0 if k % 2 == 0 else 4.4))
		draw_colored_polygon(star, colour.darkened(0.45))
		draw_polyline(star + PackedVector2Array([star[0]]), colour.lightened(0.5), 1.0, true)
