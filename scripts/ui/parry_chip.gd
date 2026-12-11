extends Control
## The parry (패링) timer of the HUD: a small round badge beside the vitals plate. Ready it glows; while it recharges a sweep shows how much is left
## and the seconds are written in the middle. Only shown once the perk is taken.

const Fonts = preload("res://scripts/ui/fonts.gd")
const COLOUR := Color(0.55, 1.0, 0.92)

var remaining := 0.0
var period := 2.0 # 패링 waits 2 s since 2026-10-23

func _init() -> void:
	name = "ParryChip"
	custom_minimum_size = Vector2(46, 46)
	size = Vector2(46, 46)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip_text = "빙결 반사탄 패링 (우클릭)"

func _process(_dt: float) -> void:
	if is_visible_in_tree() and (remaining > 0.0 or Engine.get_process_frames() % 2 == 0): queue_redraw() # the ready pulse at half rate (CPU pass 2026-10-23)

func _draw() -> void:
	var c := size * 0.5
	var ready := remaining <= 0.0
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
	draw_circle(c, 22.0, Color(0.02, 0.06, 0.10, 0.9))
	if ready:
		draw_arc(c, 21.0, 0.0, TAU, 40, Color(COLOUR, 0.55 + 0.35 * pulse), 3.0, true)
	else:
		draw_arc(c, 21.0, 0.0, TAU, 40, Color(COLOUR, 0.20), 3.0, true)
		draw_arc(c, 21.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - clampf(remaining / period, 0.0, 1.0)), 40, COLOUR, 3.0, true)
	# A buckler with a chevron turning back.
	var buckler := PackedVector2Array([c + Vector2(-9, -9), c + Vector2(9, -9), c + Vector2(9, 1), c + Vector2(0, 11), c + Vector2(-9, 1), c + Vector2(-9, -9)])
	draw_polyline(buckler, Color(COLOUR, 0.95 if ready else 0.4), 2.0, true)
	if ready: draw_polyline(PackedVector2Array([c + Vector2(-4, 1), c + Vector2(0, -4), c + Vector2(4, 1)]), Color(1, 1, 1, 0.95), 2.0, true)
	else:
		var text := "%.1f" % remaining
		var font := Fonts.number()
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, c + Vector2(-width * 0.5, 5.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)

## The coloured hover box (RichTip, 2026-10-29).
func _make_custom_tooltip(for_text: String) -> Object:
	return preload("res://scripts/ui/rich_tip.gd").make(for_text)
