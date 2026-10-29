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
	paint(self, size * 0.5, 17.0, tier, colour)

## The medal (user request 2026-10-29, "배지 꾸며줘"): two ribbon tails behind, a notched rim, a domed face lit from the top left, an engraved
## inner ring and a glint; no star (removed 2026-10-21). An empty grade is a dashed ring. Shared with the leaderboard's rows.
static func paint(ci: CanvasItem, c: Vector2, r: float, grade: int, tint: Color, glint := 0.0) -> void:
	if grade <= 0:
		for k in 12:
			var a := float(k) * TAU / 12.0
			ci.draw_arc(c, r, a, a + TAU / 24.0, 4, Color(tint, 0.8), 1.6, true)
		return
	# Ribbon tails.
	var ribbon := tint.darkened(0.35)
	for side in [-1.0, 1.0]:
		var base := c + Vector2(side * r * 0.35, r * 0.55)
		var tail := PackedVector2Array([base + Vector2(-r * 0.28, 0), base + Vector2(r * 0.28, 0),
			base + Vector2(side * r * 0.45 + r * 0.22, r * 0.95), base + Vector2(side * r * 0.45, r * 0.75), base + Vector2(side * r * 0.45 - r * 0.22, r * 0.95)])
		ci.draw_colored_polygon(tail, ribbon)
	# Notched rim.
	var rim := PackedVector2Array()
	for k in 32: rim.append(c + Vector2.from_angle(float(k) * TAU / 32.0) * (r + (2.2 if k % 2 == 0 else 0.6)))
	ci.draw_colored_polygon(rim, tint.darkened(0.5))
	# Domed face: darker toward the lower right, a lighter cap at the upper left.
	ci.draw_circle(c, r * 0.92, tint.darkened(0.12))
	ci.draw_circle(c + Vector2(-r * 0.12, -r * 0.12), r * 0.72, tint)
	ci.draw_circle(c + Vector2(-r * 0.28, -r * 0.3), r * 0.32, tint.lightened(0.35))
	# Engraved inner ring and the highlight arc.
	ci.draw_arc(c, r * 0.6, 0.0, TAU, 28, tint.darkened(0.35), 1.4, true)
	ci.draw_arc(c, r * 0.92, -2.7, -0.9, 14, Color(1, 1, 1, 0.6), 1.8, true)
	# A four-pointed glint at the upper left (brighter on hover).
	var g := c + Vector2(-r * 0.38, -r * 0.42)
	var size := r * (0.32 + 0.12 * glint)
	ci.draw_colored_polygon(PackedVector2Array([g + Vector2(0, -size), g + Vector2(size * 0.22, 0), g + Vector2(0, size), g + Vector2(-size * 0.22, 0)]), Color(1, 1, 1, 0.75 + 0.25 * glint))
	ci.draw_colored_polygon(PackedVector2Array([g + Vector2(-size * 0.7, 0), g + Vector2(0, size * 0.18), g + Vector2(size * 0.7, 0), g + Vector2(0, -size * 0.18)]), Color(1, 1, 1, 0.6 + 0.3 * glint))
