extends Control
## An attribute shown as a proper badge (user request 2026-10-21: not a plain word in a box): a slanted plate in the attribute's colour with
## its animated motif running across it (embers, snow, arcs ...), the attribute's icon in a ring at the left, the name in bold and a
## bright edge that a light sweeps along. Attributes without an icon (무속성) get a plain ring.

const AttrIcons = preload("res://scripts/ui/attr_icons.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")

var group := ""
var caption := ""
var font_size := 17

func setup(attr: String, text: String = "", size_px: int = 17) -> Control:
	group = attr
	caption = text if text != "" else attr
	font_size = size_px
	var width := Fonts.ui_bold().get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	custom_minimum_size = Vector2(width + 64.0, font_size + 20.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self

func _process(_dt: float) -> void:
	queue_redraw()

func _draw() -> void:
	var colour := AttrIcons.colour_of(group) if AttrIcons.has_icon(group) else Color(0.78, 0.84, 0.94)
	var time := Time.get_ticks_msec() * 0.001
	var h := size.y
	var w := size.x
	var slant := h * 0.35
	var plate := PackedVector2Array([Vector2(slant, 0), Vector2(w, 0), Vector2(w - slant, h), Vector2(0, h)])
	# The plate: dark, tinted by the colour, lighter at the top.
	draw_polygon(plate, PackedColorArray([Color(colour.darkened(0.55), 0.95), Color(colour.darkened(0.45), 0.95), Color(colour.darkened(0.75), 0.95), Color(colour.darkened(0.8), 0.95)]))
	if AttrIcons.has_icon(group): AttrIcons.draw_motif(self, group, Rect2(Vector2(h * 0.9, 2), Vector2(w - h * 1.2, h - 4)), time, 0.8)
	# The edge, and a light running along its top.
	var closed := PackedVector2Array(plate)
	closed.append(plate[0])
	draw_polyline(closed, Color(colour, 0.9), 1.6, true)
	var run := fposmod(time * 0.6, 1.6)
	if run < 1.0:
		var x0 := slant + (w - slant) * maxf(0.0, run - 0.15)
		var x1 := slant + (w - slant) * minf(1.0, run + 0.05)
		draw_line(Vector2(x0, 1), Vector2(x1, 1), Color(1, 1, 1, 0.8), 2.0, true)
	# The icon in its ring, the name.
	var centre := Vector2(h * 0.62, h * 0.5)
	var r := h * 0.36
	if AttrIcons.has_icon(group): AttrIcons.draw_icon(self, group, centre, r, time)
	else:
		draw_circle(centre, r, Color(0.03, 0.04, 0.09, 0.96))
		draw_arc(centre, r, 0.0, TAU, 32, colour, 2.0, true)
		draw_circle(centre, r * 0.3, colour)
	var font := Fonts.ui_bold()
	var at := Vector2(h * 1.15, h * 0.5 + font_size * 0.36)
	draw_string_outline(font, at, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(colour.darkened(0.8), 0.9))
	draw_string(font, at, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour.lightened(0.55))
