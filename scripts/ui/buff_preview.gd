extends Control
## The picture of a buff in the codex: its orb as it floats on the field, drawn large on a dark plate.

const Icons = preload("res://scripts/ui/icons.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")

var kind := "explosion"

func _init() -> void:
	name = "BuffPreview"
	custom_minimum_size = Vector2(210, 210)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_dt: float) -> void:
	if is_visible_in_tree(): queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.09))
	draw_set_transform(size * 0.5 + Vector2(0, 26), 0.0, Vector2(2.5, 2.5))
	Icons.draw_pickup(self, Fonts.ui_bold(), kind, Vector2.ZERO, Time.get_ticks_msec() * 0.001, false)
