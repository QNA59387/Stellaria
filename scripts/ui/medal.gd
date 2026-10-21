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
	# (The star pressed into the medal was removed on 2026-10-21, user request.)
