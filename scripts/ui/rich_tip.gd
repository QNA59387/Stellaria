extends RefCounted
## The coloured hover box (user request 2026-10-29: the HUD's hover texts were plain white): the name before ":" in bold accent,
## numbers in gold and key words in their colours (Rich.markup), on a dark plate with a cyan rim. Controls return it from
## _make_custom_tooltip.

const Rich = preload("res://scripts/ui/rich.gd")

static func make(text: String) -> Control:
	if text == "": return null
	var cut := text.find(": ")
	var body := text if cut < 0 else "*%s*: %s" % [text.substr(0, cut), text.substr(cut + 2)]
	var plate := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.06, 0.11, 0.96)
	style.border_color = Color(0.33, 0.9, 1.0, 0.85)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	plate.add_theme_stylebox_override("panel", style)
	var label := Rich.label(body.replace("  ·  ", "\n"), 18)
	label.custom_minimum_size.x = clampf(float(text.length()) * 11.0, 160.0, 460.0)
	plate.add_child(label)
	return plate
