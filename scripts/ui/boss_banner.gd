extends Control
## Title cards for the boss fights (user request 2026-10-16, Souls-like): a dark band across the screen with the name opening out
## letter by letter when a boss arrives, a short "PHASE" line at a phase change, and a gold "격파" card when it falls.
## Pure drawing; it never takes the mouse.

const INTRO := 3.0
const PHASE_TIME := 1.6
const FELLED := 3.4
const RIFT_TIME := 2.6

var kind := ""
var age := 0.0
var life := 0.0
var title := ""
var subtitle := ""
var accent := Color.WHITE
var _font: Font

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func play_intro(boss_title: String, boss_subtitle: String, colour: Color) -> void:
	_start("intro", INTRO, boss_title, boss_subtitle, colour)

func play_phase(boss_title: String, phase_text: String, colour: Color) -> void:
	_start("phase", PHASE_TIME, boss_title, phase_text, colour)

## A rift or zone card (P6): a thinner band higher up, the name and one line under it.
func play_rift(rift_title: String, line: String, colour: Color) -> void:
	_start("rift", RIFT_TIME, rift_title, line, colour)

func play_felled(boss_title: String, colour: Color) -> void:
	_start("felled", FELLED, "보스 격파", boss_title, Color(1.0, 0.82, 0.30))

func _start(new_kind: String, new_life: float, new_title: String, new_subtitle: String, colour: Color) -> void:
	kind = new_kind
	age = 0.0
	life = new_life
	title = new_title
	subtitle = new_subtitle
	accent = colour
	queue_redraw()

func _process(dt: float) -> void:
	if kind == "": return
	age += dt
	if age >= life: kind = ""
	queue_redraw()

## Draws `text` centred at `centre` with letters spread by `spacing` pixels, each fading in `stagger` seconds after the one before.
func _spaced(text: String, centre: Vector2, font_size: int, spacing: float, colour: Color, stagger: float, local_age: float, outline: Color) -> void:
	var widths: Array[float] = []
	var total := 0.0
	for i in text.length():
		var ch_width := _font.get_string_size(text.substr(i, 1), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		widths.append(ch_width)
		total += ch_width + spacing
	total -= spacing
	var x := centre.x - total * 0.5
	for i in text.length():
		var appear := clampf((local_age - stagger * float(i)) / 0.35, 0.0, 1.0)
		var ch_colour := Color(colour, colour.a * appear)
		var lift := (1.0 - appear) * 14.0
		if appear > 0.0:
			draw_string_outline(_font, Vector2(x, centre.y + lift), text.substr(i, 1), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Color(outline, outline.a * appear))
			draw_string(_font, Vector2(x, centre.y + lift), text.substr(i, 1), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ch_colour)
		x += float(widths[i]) + spacing

func _draw() -> void:
	if kind == "": return
	if _font == null: _font = load("res://assets/fonts/BlackHanSans-Regular.ttf")
	var w := size.x
	var centre_y := size.y * (0.40 if kind != "phase" else 0.30)
	var fade_in := clampf(age / 0.4, 0.0, 1.0)
	var fade_out := clampf((life - age) / 0.8, 0.0, 1.0)
	var alpha := minf(fade_in, fade_out)
	match kind:
		"intro":
			var band_h := 150.0 * (1.0 - pow(1.0 - clampf(age / 0.5, 0.0, 1.0), 3.0))
			draw_rect(Rect2(0, centre_y - band_h * 0.5, w, band_h), Color(0, 0, 0, 0.62 * alpha))
			var sweep := clampf(age / 1.1, 0.0, 1.0)
			draw_line(Vector2(w * 0.5 - w * 0.42 * sweep, centre_y - band_h * 0.5), Vector2(w * 0.5 + w * 0.42 * sweep, centre_y - band_h * 0.5), Color(accent, 0.9 * alpha), 2.0)
			draw_line(Vector2(w * 0.5 - w * 0.42 * sweep, centre_y + band_h * 0.5), Vector2(w * 0.5 + w * 0.42 * sweep, centre_y + band_h * 0.5), Color(accent, 0.9 * alpha), 2.0)
			var spacing := lerpf(46.0, 14.0, 1.0 - pow(1.0 - clampf(age / 1.6, 0.0, 1.0), 3.0))
			_spaced(title, Vector2(w * 0.5, centre_y + 8.0), 58, spacing, Color(1.0, 0.95, 0.9, alpha), 0.06, age - 0.35, Color(0.1, 0.0, 0.04, alpha))
			if age > 1.0:
				var sub_alpha := alpha * clampf((age - 1.0) / 0.5, 0.0, 1.0)
				_spaced(subtitle, Vector2(w * 0.5, centre_y + 50.0), 20, 5.0, Color(accent.lightened(0.45), sub_alpha), 0.02, age - 1.0, Color(0, 0, 0, sub_alpha))
		"phase":
			draw_rect(Rect2(0, centre_y - 36, w, 72), Color(0, 0, 0, 0.5 * alpha))
			_spaced(subtitle, Vector2(w * 0.5, centre_y + 12.0), 40, lerpf(30.0, 12.0, clampf(age / 0.6, 0.0, 1.0)), Color(1.0, 0.88, 0.8, alpha), 0.05, age, Color(0.1, 0.0, 0.0, alpha))
			draw_line(Vector2(w * 0.3, centre_y + 30), Vector2(w * 0.7, centre_y + 30), Color(accent, 0.8 * alpha), 2.0)
		"rift":
			var rift_y := size.y * 0.24
			var band := 92.0 * clampf(age / 0.3, 0.0, 1.0)
			draw_rect(Rect2(0, rift_y - band * 0.5, w, band), Color(0, 0, 0, 0.5 * alpha))
			draw_line(Vector2(w * 0.32, rift_y - band * 0.5), Vector2(w * 0.68, rift_y - band * 0.5), Color(accent, 0.85 * alpha), 2.0)
			draw_line(Vector2(w * 0.32, rift_y + band * 0.5), Vector2(w * 0.68, rift_y + band * 0.5), Color(accent, 0.85 * alpha), 2.0)
			_spaced(title, Vector2(w * 0.5, rift_y + 4.0), 36, lerpf(22.0, 8.0, clampf(age / 0.6, 0.0, 1.0)), Color(accent.lightened(0.35), alpha), 0.04, age, Color(0, 0, 0, alpha))
			if subtitle != "" and age > 0.35:
				_spaced(subtitle, Vector2(w * 0.5, rift_y + 32.0), 17, 2.0, Color(1, 1, 1, alpha * clampf((age - 0.35) / 0.4, 0.0, 1.0)), 0.01, age - 0.35, Color(0, 0, 0, alpha))
		"felled":
			var band_h := 170.0 * clampf(age / 0.35, 0.0, 1.0)
			draw_rect(Rect2(0, centre_y - band_h * 0.5, w, band_h), Color(0, 0, 0, 0.72 * alpha))
			var glow_alpha := alpha * (0.5 + 0.2 * sin(age * 6.0))
			draw_rect(Rect2(0, centre_y - 3, w, 6), Color(1.0, 0.8, 0.3, 0.10 * glow_alpha))
			_spaced(title, Vector2(w * 0.5, centre_y + 14.0), 72, lerpf(60.0, 20.0, 1.0 - pow(1.0 - clampf(age / 1.4, 0.0, 1.0), 3.0)), Color(1.0, 0.84, 0.32, alpha), 0.08, age - 0.1, Color(0.25, 0.1, 0.0, alpha))
			if age > 0.9:
				_spaced(subtitle, Vector2(w * 0.5, centre_y + 58.0), 22, 8.0, Color(1.0, 0.92, 0.7, alpha * clampf((age - 0.9) / 0.5, 0.0, 1.0)), 0.03, age - 0.9, Color(0, 0, 0, alpha))
