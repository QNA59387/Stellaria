extends Button
## One entry of the enemy health bar gallery in the display settings: a sample bar (60% health, a little just lost) of one of the five looks.
## Pressing it chooses that look.

const EnemyBars = preload("res://scripts/ui/enemy_bars.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
var style := 0
var chosen := false

func _init() -> void:
	custom_minimum_size = Vector2(430, 54)
	flat = true
	focus_mode = Control.FOCUS_ALL

func _draw() -> void:
	var back := Color(0.10, 0.16, 0.26, 0.9) if chosen else Color(0.06, 0.09, 0.15, 0.8)
	draw_rect(Rect2(Vector2.ZERO, size), back)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.35, 0.85, 1.0, 0.9) if chosen else Color(0.3, 0.4, 0.55, 0.6), false, 2.0 if chosen else 1.0)
	var font := Fonts.ui_bold()
	draw_string(font, Vector2(14, 33), "%d  %s%s" % [style + 1, EnemyBars.NAMES[style], "  ✔" if chosen else ""], HORIZONTAL_ALIGNMENT_LEFT, 150, 20, Color(1, 1, 1))
	# 480 health: small divisions at 10, larger ones at 100.
	EnemyBars.draw(self, style, Vector2(190, 20), 220.0, 13.0, 0.62, 0.7, 480.0, false, Time.get_ticks_msec() * 0.001)

func _process(_dt: float) -> void:
	if is_visible_in_tree(): queue_redraw()
