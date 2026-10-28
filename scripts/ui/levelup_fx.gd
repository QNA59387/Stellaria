extends Node2D
## The level-up moment (user request 2026-10-20, after MapleStory's celebration, in this game's neon):
## a ring bursting from the ship's feet, a column of light rising through it with sparkles, and
## "LEVEL UP" popping up over the ship with the new level. It plays before the cards are dealt, on
## the run's real-time clock (the simulation is suspended while a draw waits), and is short: the full
## version lasts FULL seconds, one that follows another within CHAIN seconds (queued levels) is
## shortened to SHORT, and any press skips to its end (which never chooses a card, see run.gd's gate).

const Fonts = preload("res://scripts/ui/fonts.gd")
const FULL := 1.15 # 2026-10-24: longer, for the richer show
const SHORT := 0.35
const CHAIN := 1.5
const GOLD := Color(1.0, 0.86, 0.38)
const CYAN := Color(0.45, 0.92, 1.0)

var at := Vector2.ZERO
var level := 1
var total := FULL
var left := 0.0

func play(where: Vector2, new_level: int, quick: bool) -> void:
	at = where
	level = new_level
	total = SHORT if quick else FULL
	left = total
	visible = true

func playing() -> bool:
	return left > 0.0

func skip() -> void:
	left = minf(left, 0.08)

## Advances the effect; true on the frame it ends.
func step(dt: float) -> bool:
	if left <= 0.0: return false
	left = maxf(0.0, left - dt)
	queue_redraw()
	if left <= 0.0:
		visible = false
		return true
	return false

func _draw() -> void:
	if left <= 0.0: return
	var t := 1.0 - left / total
	var pop := minf(1.0, t / 0.25)
	var fade := 1.0 - smoothstep(0.75, 1.0, t)
	# A brief full-screen coloured flash makes the event readable even when the
	# ship is buried under late-game enemies, without hiding the action.
	var flash := maxf(0.0, 1.0 - t / 0.18)
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(CYAN.lerp(Color.WHITE, 0.75), 0.20 * flash))
	# 2026-10-24 (user: "flashier"): turning rays of light behind the ship, a full shockwave and a second one, and a burst of
	# sparks flying out, all before the ring and the column below.
	var rays := 12
	for k in rays:
		var a := float(k) * TAU / float(rays) + t * 1.4
		var reach := 150.0 * smoothstep(0.0, 0.3, t) * (0.75 + 0.25 * sin(float(k) * 1.7))
		var spread := 0.09
		var ray_colour := GOLD.lerp(Color.WHITE, 0.6)
		draw_polygon(PackedVector2Array([at, at + Vector2.from_angle(a - spread) * reach, at + Vector2.from_angle(a + spread) * reach]),
			PackedColorArray([Color(ray_colour, 0.55 * fade), Color(ray_colour, 0.0), Color(ray_colour, 0.0)]))
	for k in 2:
		var wave := clampf(t * 2.2 - float(k) * 0.25, 0.0, 1.0)
		if wave > 0.0 and wave < 1.0:
			draw_arc(at, 30.0 + 220.0 * wave, 0.0, TAU, 72, Color(CYAN.lerp(Color.WHITE, 0.4), 0.85 * (1.0 - wave)), 6.0 * (1.0 - wave) + 1.5, true)
	var burst := smoothstep(0.0, 0.5, t)
	for k in 28:
		var dir := Vector2.from_angle(float(k) * 2.399)
		var dist := (60.0 + 140.0 * fposmod(float(k) * 0.618, 1.0)) * burst
		var p := at + dir * dist
		var colour := (GOLD if k % 2 == 0 else CYAN).lerp(Color.WHITE, 0.3)
		draw_line(p - dir * 10.0 * (1.0 - burst), p, Color(colour, fade * (1.0 - burst * 0.6)), 2.5, true)
		draw_circle(p, 2.4 * (1.0 - burst * 0.5), Color(colour, fade))
	# Large rotating diamonds form a second, slower celebratory layer.
	for k in 16:
		var angle := float(k) * TAU / 16.0 - t * 2.0
		var orbit := 55.0 + 175.0 * smoothstep(0.05, 0.8, t)
		var centre := at + Vector2.from_angle(angle) * orbit
		var diamond_size := 7.0 + 5.0 * sin(t * PI)
		var diamond := PackedVector2Array([centre + Vector2(0, -diamond_size), centre + Vector2(diamond_size * 0.65, 0), centre + Vector2(0, diamond_size), centre - Vector2(diamond_size * 0.65, 0)])
		draw_colored_polygon(diamond, Color(GOLD if k % 2 == 0 else CYAN, 0.78 * fade))
	if t < 0.12: draw_circle(at, 60.0 * (1.0 - t / 0.12) + 20.0, Color(1, 1, 1, 0.55 * (1.0 - t / 0.12))) # the first flash
	# The ring at the feet, flattened like a floor.
	for k in 2:
		var ring := clampf(t * 1.5 - float(k) * 0.2, 0.0, 1.0)
		if ring <= 0.0 or ring >= 1.0: continue
		var points := PackedVector2Array()
		for i in 49:
			var a := float(i) * TAU / 48.0
			points.append(at + Vector2(cos(a), sin(a) * 0.38) * (20.0 + 90.0 * ring) + Vector2(0, 14))
		draw_polyline(points, Color(GOLD, 0.35 * (1.0 - ring)), 9.0, true)
		draw_polyline(points, Color(1, 1, 1, 0.9 * (1.0 - ring)), 2.0, true)
	# The column of light.
	var height := 240.0 * smoothstep(0.0, 0.35, t)
	var width := 34.0 * (1.0 - 0.5 * t)
	# A wide translucent foot continues below the ship instead of ending on one hard horizontal edge.
	for layer in 4:
		var spread := 1.0 + float(layer) * 0.72
		var alpha := (0.22 - float(layer) * 0.035) * fade
		draw_polygon(PackedVector2Array([at + Vector2(-width * spread, 34 + layer * 8), at + Vector2(width * spread, 34 + layer * 8), at + Vector2(width * 0.62, 0), at + Vector2(-width * 0.62, 0)]), PackedColorArray([Color(CYAN, 0.0), Color(CYAN, 0.0), Color(CYAN, alpha), Color(CYAN, alpha)]))
	# The bright core itself also continues below the ship.  Keeping the fully lit waist at y=4 and
	# fading a wider tail to zero removes the obvious horizontal cut that remained over the shield.
	draw_polygon(PackedVector2Array([at + Vector2(-width * 1.35, 72), at + Vector2(width * 1.35, 72), at + Vector2(width, 4), at + Vector2(width * 0.4, -height), at + Vector2(-width * 0.4, -height), at + Vector2(-width, 4)]), PackedColorArray([Color(CYAN, 0.0), Color(CYAN, 0.0), Color(CYAN, 0.45 * fade), Color(CYAN, 0.0), Color(CYAN, 0.0), Color(CYAN, 0.45 * fade)]))
	draw_polygon(PackedVector2Array([at + Vector2(-width * 0.55, 62), at + Vector2(width * 0.55, 62), at + Vector2(width * 0.3, 3), at + Vector2(width * 0.1, -height * 0.9), at + Vector2(-width * 0.1, -height * 0.9), at + Vector2(-width * 0.3, 3)]), PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.8 * fade), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.8 * fade)]))
	# Narrow crossing lances make the centre richer without hiding the ship.
	for k in 6:
		var base_x := (float(k) - 2.5) * 14.0
		var tip_x := base_x * 0.18 + sin(float(k) * 2.1 + t * 5.0) * 12.0
		draw_colored_polygon(PackedVector2Array([at + Vector2(base_x - 3.0, 28), at + Vector2(base_x + 3.0, 28), at + Vector2(tip_x + 1.0, -height * 0.88), at + Vector2(tip_x - 1.0, -height * 0.88)]), Color(GOLD if k % 2 == 0 else CYAN, 0.22 * fade))
	draw_circle(at + Vector2(0, 18), 52.0 * (0.7 + 0.3 * sin(t * PI)), Color(CYAN, 0.12 * fade))
	# Sparkles rising.
	for k in 14:
		var rise := fposmod(t * 1.6 + float(k) * 0.071, 1.0)
		var p := at + Vector2(sin(float(k) * 2.7) * 38.0, -rise * 200.0)
		var s := 3.0 * (1.0 - rise) * fade
		draw_line(p - Vector2(s, 0), p + Vector2(s, 0), Color(GOLD.lerp(Color.WHITE, 0.4), fade), 1.5, true)
		draw_line(p - Vector2(0, s), p + Vector2(0, s), Color(GOLD.lerp(Color.WHITE, 0.4), fade), 1.5, true)
	# The words, on a band of light that sweeps out from the middle, with a glow and a short swing.
	var font := Fonts.title()
	# Drawn at one size and scaled (2026-10-29 optimisation): a new font size every frame made the font build fresh outlined
	# glyphs each frame of the pop, a 40-70 ms hitch on the first level-up.
	var size := 40
	var grow := 0.6 + 0.4 * pop + 0.18 * sin(pop * PI)
	var y := at.y - 64.0 - 18.0 * t
	var band := 200.0 * smoothstep(0.0, 0.3, t)
	draw_polygon(PackedVector2Array([Vector2(at.x - band, y - 16.0), Vector2(at.x, y - 22.0), Vector2(at.x + band, y - 16.0), Vector2(at.x + band, y + 4.0), Vector2(at.x, y + 10.0), Vector2(at.x - band, y + 4.0)]),
		PackedColorArray([Color(GOLD, 0.0), Color(GOLD, 0.45 * fade), Color(GOLD, 0.0), Color(GOLD, 0.0), Color(GOLD, 0.45 * fade), Color(GOLD, 0.0)]))
	draw_set_transform(Vector2(at.x, y) * (1.0 - grow), 0.0, Vector2(grow, grow))
	for g in 3: draw_string_outline(font, Vector2(at.x - 160.0, y), "LEVEL UP", HORIZONTAL_ALIGNMENT_CENTER, 320, size, 14 + 6 * g, Color(GOLD, 0.12 * fade))
	draw_string_outline(font, Vector2(at.x - 160.0, y), "LEVEL UP", HORIZONTAL_ALIGNMENT_CENTER, 320, size, 8, Color(0.02, 0.03, 0.08, 0.9 * fade))
	draw_string(font, Vector2(at.x - 160.0, y), "LEVEL UP", HORIZONTAL_ALIGNMENT_CENTER, 320, size, Color(GOLD, fade))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var number := Fonts.number()
	draw_string_outline(number, Vector2(at.x - 100.0, y + 26.0), "LV %d" % level, HORIZONTAL_ALIGNMENT_CENTER, 200, 18, 6, Color(0.02, 0.03, 0.08, 0.9 * fade))
	draw_string(number, Vector2(at.x - 100.0, y + 26.0), "LV %d" % level, HORIZONTAL_ALIGNMENT_CENTER, 200, 18, Color(CYAN, fade))

