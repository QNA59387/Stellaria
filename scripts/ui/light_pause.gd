extends Control
## The light pause (user request 2026-10-22): the pause button no longer opens the ESC panel. The game stops, the field behind the
## HUD is dimmed (the host darkens the world and its backdrop; the HUD stays bright so its numbers and texts can be read), and
## "일시정지" stands in the middle with how to go on. ESC still opens the full panel. The host puts this control under every
## other HUD element, so the dark veil it draws covers the field and the backdrop but not the HUD.

const Fonts = preload("res://scripts/ui/fonts.gd")
const ACCENT := Color(0.28, 0.85, 1.0)

var shown_at := 0.0

func _init() -> void:
	name = "LightPause"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func open() -> void:
	shown_at = Time.get_ticks_msec() * 0.001
	visible = true
	queue_redraw()

func close() -> void:
	visible = false

func _process(_dt: float) -> void:
	if visible: queue_redraw()

func _draw() -> void:
	var t := Time.get_ticks_msec() * 0.001 - shown_at
	var appear := clampf(t / 0.18, 0.0, 1.0)
	var centre := size * 0.5 + Vector2(0, -40)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.01, 0.03, 0.58 * appear))
	var title := "일시정지"
	var font := Fonts.title()
	var font_size := 64
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	# A band behind the word, opening sideways.
	var band := Rect2(Vector2(0, centre.y - 58), Vector2(size.x, 116))
	var band_w := size.x * appear
	draw_rect(Rect2(Vector2((size.x - band_w) * 0.5, band.position.y), Vector2(band_w, band.size.y)), Color(0.02, 0.05, 0.10, 0.62))
	draw_line(Vector2((size.x - band_w) * 0.5, band.position.y), Vector2((size.x + band_w) * 0.5, band.position.y), Color(ACCENT, 0.7), 2.0)
	draw_line(Vector2((size.x - band_w) * 0.5, band.end.y), Vector2((size.x + band_w) * 0.5, band.end.y), Color(ACCENT, 0.7), 2.0)
	var at := Vector2(centre.x - width * 0.5, centre.y + font_size * 0.32)
	draw_string_outline(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Color(0.02, 0.15, 0.25, 0.9 * appear))
	draw_string(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.93, 0.98, 1.0, appear))
	var hint := "P 키나 일시정지 버튼으로 계속  ·  ESC 메뉴  ·  Q 출격 포기"
	var small := Fonts.ui_bold()
	var hint_w := small.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var pulse := 0.65 + 0.35 * sin(t * 3.0)
	draw_string(small, Vector2(centre.x - hint_w * 0.5, centre.y + 82), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.75, 0.88, 1.0, appear * pulse))
