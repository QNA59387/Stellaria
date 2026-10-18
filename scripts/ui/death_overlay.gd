extends Control
## The screen over the field while the ship is dying (user request 2026-10-18: a showier death): a white flash at the moment of the hit, red light
## pressing in from the edges, a flare line sweeping across, scanlines, and the title glitching in letter by letter with a colour split.
## Pure drawing; `age` runs in seconds from the hit, `progress` 0..1 over the whole sequence.

const TITLE := "전투기 격추"
const TAG := "S I G N A L   L O S T"
const FONT_TITLE := preload("res://assets/fonts/BlackHanSans-Regular.ttf")
const FONT_NUM := preload("res://assets/fonts/Audiowide-Regular.ttf")

var age := 0.0
var progress := 0.0

func _init() -> void:
	name = "DeathOverlay"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(_dt: float) -> void:
	if is_visible_in_tree(): queue_redraw()

func _noise(i: int, j: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(j) * 78.233) * 43758.5453, 1.0)

func _draw() -> void:
	var w := size.x
	var h := size.y
	var centre := Vector2(w * 0.5, h * 0.46)
	var pulse := 0.5 + 0.5 * sin(age * 9.0)
	# The flash of the hit.
	if age < 0.28:
		var f := 1.0 - age / 0.28
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.92, 0.9, 0.85 * f * f))
	# Red light from the edges.
	var edge := clampf(age / 0.8, 0.0, 1.0) * (0.45 + 0.2 * pulse)
	var clear := Color(1.0, 0.1, 0.15, 0.0)
	var red := Color(1.0, 0.1, 0.15, edge)
	var depth := 180.0 + 40.0 * pulse
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, depth), Vector2(0, depth)]), PackedColorArray([red, red, clear, clear]))
	draw_polygon(PackedVector2Array([Vector2(0, h), Vector2(w, h), Vector2(w, h - depth), Vector2(0, h - depth)]), PackedColorArray([red, red, clear, clear]))
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(depth, 0), Vector2(depth, h), Vector2(0, h)]), PackedColorArray([red, clear, clear, red]))
	draw_polygon(PackedVector2Array([Vector2(w, 0), Vector2(w - depth, 0), Vector2(w - depth, h), Vector2(w, h)]), PackedColorArray([red, clear, clear, red]))
	# Scanlines once the picture starts to break up.
	var scan := clampf((age - 0.3) / 0.6, 0.0, 1.0)
	if scan > 0.0:
		var y := fposmod(age * 90.0, 7.0)
		while y < h:
			draw_line(Vector2(0, y), Vector2(w, y), Color(0, 0, 0, 0.16 * scan), 1.0)
			y += 7.0
		# One bright band travelling down.
		var band := fposmod(age * 0.5, 1.0) * (h + 160.0) - 80.0
		draw_rect(Rect2(0, band, w, 60), Color(1.0, 0.3, 0.35, 0.05 * scan))
	# The flare line across the middle: it opens from the centre.
	var open := clampf((age - 0.1) / 0.5, 0.0, 1.0)
	if open > 0.0:
		var half := w * 0.5 * (1.0 - pow(1.0 - open, 3.0))
		for k in 4:
			draw_line(centre + Vector2(-half, 0), centre + Vector2(half, 0), Color(1.0, 0.25, 0.3, 0.10 + 0.04 * float(3 - k)), 14.0 - 3.0 * float(k), true)
		draw_line(centre + Vector2(-half, 0), centre + Vector2(half, 0), Color(1.0, 0.92, 0.9, 0.9), 2.0, true)
	# The title: letter by letter, colour split, jitter in short bursts.
	var reveal := clampf((age - 0.35) / 0.9, 0.0, 1.0)
	if reveal <= 0.0: return
	var letters := int(ceil(reveal * float(TITLE.length())))
	var shown := TITLE.substr(0, letters)
	var size_px := 84 + int(progress * 20.0)
	var width := FONT_TITLE.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var full_width := FONT_TITLE.get_string_size(TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var base := Vector2((w - full_width) * 0.5, h * 0.46 - 40.0 + FONT_TITLE.get_ascent(size_px) * 0.5)
	var burst := fposmod(age * 7.0, 1.0) < 0.18 and age < 2.3
	var jitter := Vector2((_noise(int(age * 24.0), 1) - 0.5) * 22.0, (_noise(int(age * 24.0), 2) - 0.5) * 8.0) if burst else Vector2.ZERO
	var split := 5.0 + 9.0 * (1.0 - clampf((age - 0.35) / 1.4, 0.0, 1.0)) + (10.0 if burst else 0.0)
	var fade := 1.0
	draw_string_outline(FONT_TITLE, base + jitter, shown, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 14, Color(0.2, 0.0, 0.04, 0.9 * fade))
	draw_string(FONT_TITLE, base + jitter + Vector2(-split, 0), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, Color(0.2, 0.9, 1.0, 0.75 * fade))
	draw_string(FONT_TITLE, base + jitter + Vector2(split, 0), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, Color(1.0, 0.15, 0.25, 0.8 * fade))
	draw_string(FONT_TITLE, base + jitter, shown, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, Color(1.0, 0.94, 0.94, fade))
	# A cut slice of the title that slides sideways now and then.
	if burst:
		var slice_y := base.y - float(size_px) * 0.5 + _noise(int(age * 24.0), 3) * float(size_px) * 0.6
		draw_rect(Rect2(base.x - 20.0, slice_y, width + 40.0, 6.0), Color(1.0, 0.2, 0.3, 0.55))
	# The tag under it, blinking, and a thin rule each side.
	if reveal >= 1.0:
		var tag_size := 22
		var tag_width := FONT_NUM.get_string_size(TAG, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_size).x
		var blink := 0.55 + 0.45 * sin(age * 6.0)
		var tag_at := Vector2((w - tag_width) * 0.5, base.y + 54.0)
		draw_string(FONT_NUM, tag_at, TAG, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_size, Color(1.0, 0.88, 0.88, blink))
		var rule_len := minf(260.0, (w - tag_width) * 0.5 - 40.0)
		draw_line(Vector2(tag_at.x - 24.0 - rule_len, tag_at.y - 8.0), Vector2(tag_at.x - 24.0, tag_at.y - 8.0), Color(1.0, 0.3, 0.38, 0.6 * blink), 2.0)
		draw_line(Vector2(tag_at.x + tag_width + 24.0, tag_at.y - 8.0), Vector2(tag_at.x + tag_width + 24.0 + rule_len, tag_at.y - 8.0), Color(1.0, 0.3, 0.38, 0.6 * blink), 2.0)
