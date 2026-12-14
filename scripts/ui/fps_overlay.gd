extends Control
## The frame counter in the top-left corner (user request 2026-10-24): 켜짐 shows the frame rate; 고급 adds the counts (quality,
## enemies, shots, draw calls, GPU time) and where the frame goes: one bar for the whole frame budget (1 s / the frame cap) split into
## coloured parts -- game logic, the drawing passes, waiting for the GPU -- and what is left over (여유).

const Fonts = preload("res://scripts/ui/fonts.gd")
const WIDTH := 330.0
const FREE_COLOUR := Color(0.32, 0.36, 0.42)

var app: Node

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(10, 62)

func _draw() -> void:
	if app == null: return
	var font: Font = Fonts.ui()
	var fps := roundi(Engine.get_frames_per_second())
	var fps_colour := Color(0.6, 1.0, 0.7) if fps >= 55 else (Color(1.0, 0.85, 0.4) if fps >= 40 else Color(1.0, 0.45, 0.45))
	_text(font, Vector2(0, 18), "%d FPS" % fps, 18, fps_colour)
	if String(app.fps_mode) != "advanced": return
	var info: Dictionary = app.perf_info
	if info.is_empty():
		_text(font, Vector2(0, 40), "전투 중에만 분석", 14, Color(0.7, 0.75, 0.82))
		return
	_text(font, Vector2(0, 40), "품질 %d · 적 %d · 탄 %d · 드로우콜 %d · GPU %.1fms" % [info.quality, info.enemies, info.shots, info.draws, info.gpu], 14, Color(0.85, 0.9, 0.96))
	# The frame budget bar.
	var parts: Array = info.parts
	var x := 0.0
	var bar := Rect2(0, 50, WIDTH, 14)
	draw_rect(bar, Color(0, 0, 0, 0.55))
	for part: Array in parts:
		var w: float = WIDTH * clampf(float(part[1]) / 100.0, 0.0, 1.0)
		if w <= 0.0: continue
		draw_rect(Rect2(x, bar.position.y, minf(w, WIDTH - x), bar.size.y), part[2])
		x += w
		if x >= WIDTH: break
	draw_rect(bar, Color(1, 1, 1, 0.5), false, 1.0)
	# The legend, one line each, the biggest first.
	var y := 84.0
	for part: Array in parts:
		draw_rect(Rect2(0, y - 10, 10, 10), part[2])
		_text(font, Vector2(16, y), String(part[0]), 14, Color(part[2]).lightened(0.35))
		_text(font, Vector2(150, y), "%d%%" % roundi(float(part[1])), 14, Color(1.0, 0.9, 0.55))
		y += 18.0

func _text(font: Font, at: Vector2, text: String, size: int, colour: Color) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0, 0, 0, 0.9))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)
