extends Control
## The moment a special card is taken (user request 2026-10-29: "스페셜 카드 획득 애니메이션과 효과"): over the picked card a white
## flash, a spinning burst of rays in the card's colour and a ring that rushes out; a gold plate with the card's name and new stage
## swells up in the middle, holds, then shrinks and flies down to the owned-upgrades corner leaving a trail of sparks. Pure drawing,
## never takes the mouse, frees itself when done.

const Fonts = preload("res://scripts/ui/fonts.gd")
const LIFE := 1.5
const SWELL := 0.25 # the plate grows in
const HOLD := 0.85 # until it starts to fly
const GOLD := Color(1.0, 0.84, 0.36)

var from := Vector2.ZERO # the picked card's centre on screen
var to := Vector2.ZERO # where it flies to
var tint := GOLD
var title := ""
var stage_text := ""
var _t := 0.0
var _sparks: Array = []

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _ready() -> void:
	if to == Vector2.ZERO: to = Vector2(150.0, size.y - 90.0)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for k in 36:
		var angle := rng.randf() * TAU
		_sparks.append({"dir": Vector2.from_angle(angle), "speed": rng.randf_range(260.0, 620.0), "size": rng.randf_range(2.0, 5.0), "spin": rng.randf_range(-6.0, 6.0)})

func _process(dt: float) -> void:
	_t += dt
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()

func _plate_centre() -> Vector2:
	var centre := size * 0.5 + Vector2(0, -40)
	if _t < HOLD: return from.lerp(centre, _ease(clampf(_t / SWELL, 0.0, 1.0)))
	var u := clampf((_t - HOLD) / (LIFE - HOLD), 0.0, 1.0)
	return centre.lerp(to, u * u)

static func _ease(u: float) -> float:
	return 1.0 - pow(1.0 - u, 3.0)

func _draw() -> void:
	# The flash over the picked card.
	var flash := clampf(1.0 - _t / 0.3, 0.0, 1.0)
	if flash > 0.0: draw_circle(from, 160.0 + 240.0 * (1.0 - flash), Color(1, 1, 1, 0.55 * flash))
	# The ring rushing out from it.
	var ring_u := clampf(_t / 0.6, 0.0, 1.0)
	if ring_u < 1.0: draw_arc(from, 40.0 + 520.0 * _ease(ring_u), 0.0, TAU, 72, Color(tint, 0.9 * (1.0 - ring_u)), 6.0 * (1.0 - ring_u) + 1.0, true)
	# Sparks flung out of the card.
	var spark_u := clampf(_t / 0.9, 0.0, 1.0)
	for spark: Dictionary in _sparks:
		if spark_u >= 1.0: break
		var at: Vector2 = from + Vector2(spark.dir) * float(spark.speed) * _ease(spark_u) * 0.9
		var r: float = float(spark.size) * (1.0 - spark_u)
		if r < 0.5: continue # a spark shrunk to nothing (a long frame) would be a degenerate polygon
		var turn: float = float(spark.spin) * _t
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r * 2.2).rotated(turn), at + Vector2(r, 0).rotated(turn), at + Vector2(0, r * 2.2).rotated(turn), at + Vector2(-r, 0).rotated(turn)]), Color(tint.lightened(0.4), 1.0 - spark_u))
	# The plate: rays behind it while it holds, then it shrinks and flies.
	var centre := _plate_centre()
	var grow := _ease(clampf(_t / SWELL, 0.0, 1.0))
	var fly := clampf((_t - HOLD) / (LIFE - HOLD), 0.0, 1.0)
	var scale := grow * (1.0 - 0.75 * fly)
	if scale <= 0.01: return
	if fly <= 0.0:
		var rays := 14
		for k in rays:
			var a := float(k) * TAU / float(rays) + _t * 0.9
			var reach := 230.0 * grow
			draw_colored_polygon(PackedVector2Array([centre, centre + Vector2.from_angle(a - 0.07) * reach, centre + Vector2.from_angle(a + 0.07) * reach]), Color(tint, 0.16 * grow))
	else:
		# A short trail of sparks behind the flying plate.
		for k in 6:
			var back := clampf(fly - 0.05 * float(k + 1), 0.0, 1.0)
			var spot := (size * 0.5 + Vector2(0, -40)).lerp(to, back * back)
			draw_circle(spot, 7.0 * (1.0 - float(k) / 6.0) * (1.0 - fly * 0.5), Color(tint.lightened(0.3), 0.5 * (1.0 - float(k) / 6.0)))
	var half := Vector2(250.0, 74.0 if stage_text != "" else 54.0) * scale
	var plate := Rect2(centre - half, half * 2.0)
	draw_rect(plate.grow(6.0 * scale), Color(tint, 0.25), true)
	draw_rect(plate, Color(0.06, 0.05, 0.1, 0.95), true)
	draw_rect(plate, tint, false, 3.0 * scale + 0.5)
	draw_rect(Rect2(plate.position, Vector2(plate.size.x, 5.0 * scale)), tint.lightened(0.2), true)
	if scale < 0.35: return
	var font := Fonts.ui_bold()
	var head := "스페셜 카드 획득"
	var head_size := int(18.0 * scale)
	var name_size := int(34.0 * scale)
	draw_string(font, Vector2(plate.position.x, plate.position.y + 30.0 * scale), head, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, head_size, Color(tint.lightened(0.35), 0.95))
	draw_string_outline(font, Vector2(plate.position.x, plate.position.y + 76.0 * scale), title, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, name_size, int(6.0 * scale), Color(0, 0, 0, 0.8))
	draw_string(font, Vector2(plate.position.x, plate.position.y + 76.0 * scale), title, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, name_size, Color.WHITE)
	if stage_text != "": draw_string(font, Vector2(plate.position.x, plate.position.y + 112.0 * scale), stage_text, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, int(20.0 * scale), GOLD)
