extends Control
## One card of the basic level-up draw (user request 2026-10-15): the three cards lie side by side
## face down with a soft, steady light in each card's rarity colour behind them; holding the mouse
## over a card flips it fast with a rarity reveal: a flash, shockwave rings in the rarity gradient,
## rays, a burst of sparks and shards, a light sweeping over the face, and for the high rarities a
## small shake of the card and embers that keep rising. The state lives in run.gd (`card_age`,
## `manual_reveals`, `state.cards`), so the modal can be rebuilt at any time without restarting
## an animation; this node only draws it and asks the run to reveal the card under the mouse. The
## real input target is the transparent Button that run.gd puts over it (clicks, keys, right-click
## reroll), so every rule stays where it was.

const Visuals = preload("res://scripts/ui/visuals.gd")

## Rarity colours for tiers 0..7 (일반 희귀 레어 에픽 전설 신화 신성 스페셜): a vivid main colour and a
## second colour the card, its rim and the effects blend toward.
const TIER_COLORS := [Color(0.62, 0.80, 1.0), Color(0.18, 1.0, 0.45), Color(0.15, 0.58, 1.0), Color(0.74, 0.28, 1.0), Color(1.0, 0.74, 0.08), Color(1.0, 0.16, 0.36), Color(0.20, 1.0, 0.94), Color(1.0, 0.30, 0.88)]
const TIER_SECOND := [Color(0.80, 0.90, 1.0), Color(0.86, 1.0, 0.25), Color(0.20, 0.95, 1.0), Color(1.0, 0.38, 0.82), Color(1.0, 0.36, 0.12), Color(1.0, 0.72, 0.20), Color(0.70, 0.55, 1.0), Color(0.45, 0.85, 1.0)]
const TIER_NAMES := ["일반", "희귀", "레어", "에픽", "전설", "신화", "신성", "스페셜"]
## Seconds the flip takes, and the slide-in of the cards when a draw opens (all quick on purpose).
const FLIP_TIME := 0.32
const DEAL_TIME := 0.22
const DEAL_STEP := 0.06
## Length of the reveal effects after the half turn.
const BURST_TIME := 0.9
const CARD := Vector2(210, 300)
const BOX := Vector2(244, 346)
const RADIUS := 14.0

var run # the run scene (scripts/core/run.gd)
var index := 0
var glow_layer: Node2D
var _back_style := StyleBoxFlat.new()
var _glow_style := StyleBoxFlat.new()
## 0..1 eased by the clock: how far this card is lifted (hovered) / pushed back (another is hovered).
var _lift := 0.0
var _dim := 0.0

func _init() -> void:
	custom_minimum_size = BOX
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back_style.set_corner_radius_all(int(RADIUS))
	_back_style.set_border_width_all(3)
	_back_style.anti_aliasing = true
	_glow_style.bg_color = Color(0, 0, 0, 0)
	_glow_style.set_corner_radius_all(18)
	_glow_style.shadow_offset = Vector2.ZERO

func _ready() -> void:
	pivot_offset = BOX * 0.5
	# The glow and the effects sit behind the card and add light instead of covering it.
	glow_layer = Node2D.new()
	glow_layer.show_behind_parent = true
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow_layer.material = additive
	glow_layer.draw.connect(_draw_glow)
	add_child(glow_layer)

func _process(_dt: float) -> void:
	if run == null or index >= run.state.cards.size(): return
	# Reveal the card under the mouse as soon as it has been dealt.
	if run.modal_kind == "cards" and run._needs_reveal(index) and run.card_age >= DEAL_STEP * float(index) + DEAL_TIME:
		if _art_rect().has_point(get_local_mouse_position()): run.reveal_card(index)
	_update_emphasis(_dt)
	queue_redraw()
	glow_layer.queue_redraw()

## Once every card is turned, the one under the mouse grows and brightens, the other two shrink
## and darken, all eased over a fraction of a second (not a jump).
func _update_emphasis(dt: float) -> void:
	var all_open := true
	for i in run.state.cards.size():
		var revealed: float = run.manual_reveals[i] if i < run.manual_reveals.size() else -1.0
		if revealed < 0.0 or float(run.card_age) - revealed < FLIP_TIME: all_open = false
	var mine := all_open and _art_rect().has_point(get_local_mouse_position())
	var other := false
	if all_open and not mine:
		for sibling in get_parent().get_children():
			if sibling != self and sibling is Control and sibling.has_method("is_pointed") and sibling.is_pointed(): other = true
	_lift = move_toward(_lift, 1.0 if mine else 0.0, dt * 5.0)
	_dim = move_toward(_dim, 1.0 if other else 0.0, dt * 5.0)
	var lift_eased := _lift * _lift * (3.0 - 2.0 * _lift)
	var dim_eased := _dim * _dim * (3.0 - 2.0 * _dim)
	scale = Vector2.ONE * (1.0 + 0.16 * lift_eased - 0.08 * dim_eased)
	var shade := 1.0 - 0.55 * dim_eased
	modulate = Color(shade, shade, shade, 1.0)
	z_index = 1 if _lift > 0.02 else 0

## True while the mouse is over this card's face (for the other cards' dimming).
func is_pointed() -> bool:
	return _art_rect().has_point(get_local_mouse_position())

func _art_rect() -> Rect2:
	return Rect2((BOX - CARD) * 0.5, CARD)

## Animation numbers shared by the glow and the card: [dealt 0..1, flip 0..1 or -1 face down, seconds since the reveal or -1].
func _phase() -> Array:
	var t: float = run.card_age
	var dealt := clampf((t - DEAL_STEP * float(index)) / DEAL_TIME, 0.0, 1.0)
	dealt = 1.0 - pow(1.0 - dealt, 3.0)
	var revealed: float = run.manual_reveals[index] if index < run.manual_reveals.size() else -1.0
	var flip := -1.0 if revealed < 0.0 else clampf((t - revealed) / FLIP_TIME, 0.0, 1.0)
	return [dealt, flip, -1.0 if revealed < 0.0 else t - revealed]

func _tier() -> int:
	return clampi(int(run.state.cards[index].tier), 0, TIER_COLORS.size() - 1)

func _center(dealt: float) -> Vector2:
	return BOX * 0.5 + Vector2(0, (1.0 - dealt) * 80.0)

## A tiny deterministic random number for particle `k` of this card (0..1), stable between frames.
func _rand(k: int, salt: int) -> float:
	return Visuals.noise(index * 977 + salt * 131 + int(run.card_key.hash() % 9973), k * 7 + salt)

## Position offset of the card from the shake that follows the reveal of a high rarity.
func _shake(since: float, tier: int) -> Vector2:
	if since < FLIP_TIME * 0.5 or since > FLIP_TIME * 0.5 + 0.28 or tier < 3: return Vector2.ZERO
	var left := 1.0 - (since - FLIP_TIME * 0.5) / 0.28
	var strength := 3.0 + float(tier - 3) * 1.4
	return Vector2(sin(since * 90.0), cos(since * 77.0)) * strength * left

## The soft steady light behind the card, then the reveal effects, all additive.
func _draw_glow() -> void:
	if run == null or index >= run.state.cards.size(): return
	var phase := _phase()
	var dealt: float = phase[0]
	var flip: float = phase[1]
	var since: float = phase[2]
	var tier := _tier()
	var colour: Color = TIER_COLORS[tier]
	var second: Color = TIER_SECOND[tier]
	var power := 0.55 + 0.45 * float(tier) / 6.0
	var centre := _center(dealt) + _shake(since, tier)
	# The halo: soft and steady (no pulsing, no growing), a little warmer once the card is turned.
	var squeeze := 1.0 if flip < 0.0 or flip >= 1.0 else maxf(0.25, absf(cos(flip * PI)))
	var punch := 0.0 if since < FLIP_TIME * 0.5 else clampf(1.0 - (since - FLIP_TIME * 0.5) / 0.30, 0.0, 1.0)
	_glow_style.shadow_color = Color(colour.lerp(Color.WHITE, 0.4 * punch), ((0.26 if flip < 0.0 else 0.34) + 0.55 * punch) * dealt)
	_glow_style.shadow_size = int(32.0 + 40.0 * punch)
	var halo := Vector2(CARD.x * squeeze, CARD.y)
	glow_layer.draw_style_box(_glow_style, Rect2(centre - halo * 0.5, halo))
	if flip < 0.0 or since < 0.0: return
	var burst := clampf((since - FLIP_TIME * 0.5) / BURST_TIME, 0.0, 1.0)
	if since >= FLIP_TIME * 0.5 and burst < 1.0:
		var fade := (1.0 - burst) * (1.0 - burst)
		# 1. A flash at the half turn.
		var flash := clampf(1.0 - (since - FLIP_TIME * 0.5) / 0.16, 0.0, 1.0)
		if flash > 0.0:
			Visuals.glow(glow_layer, centre, 230.0, Color(second.lerp(Color.WHITE, 0.5), 0.9 * flash))
		# 2. Shockwave rings: colour on the outside, second colour inside, quick.
		var rings := 2 + tier / 3
		for ring in rings:
			var spread := clampf((burst * 1.6) - float(ring) * 0.16, 0.0, 1.0)
			if spread <= 0.0: continue
			var eased := 1.0 - pow(1.0 - spread, 2.0)
			var width := 7.0 * (1.0 - spread) + 1.5
			glow_layer.draw_arc(centre, 40.0 + 230.0 * eased, 0.0, TAU, 72, Color(colour, 0.9 * (1.0 - spread) * power), width, true)
			glow_layer.draw_arc(centre, 30.0 + 214.0 * eased, 0.0, TAU, 72, Color(second, 0.7 * (1.0 - spread) * power), width * 0.55, true)
		# 3. Rays leaving the card, alternating the two colours.
		var rays := 8 + tier * 2
		for k in rays:
			var angle := float(k) * TAU / float(rays) + 0.5 * burst
			var near := 96.0 + 40.0 * burst
			var far := near + (120.0 + 150.0 * float(k % 3) / 2.0) * pow(burst, 0.6)
			var tint: Color = colour if k % 2 == 0 else second
			glow_layer.draw_line(centre + Vector2.from_angle(angle) * near, centre + Vector2.from_angle(angle) * far, Color(tint.lerp(Color.WHITE, 0.35), 0.85 * fade * power), 3.5 * (1.0 - burst) + 1.0, true)
		# 4. Sparks: a burst thrown out of the card, pulled down by gravity, streaking along their path.
		var sparks := 20 + tier * 9
		var life := since - FLIP_TIME * 0.5
		for k in sparks:
			var angle := _rand(k, 1) * TAU
			var speed := 150.0 + 360.0 * _rand(k, 2)
			var age := life - 0.04 * float(k % 4)
			if age <= 0.0 or age > 0.85: continue
			var velocity := Vector2.from_angle(angle) * speed
			var at := centre + velocity * age + Vector2(0, 260.0) * age * age
			var before := age - 0.045
			var behind := centre + velocity * before + Vector2(0, 260.0) * before * before
			var tint: Color = colour if k % 3 != 0 else (second if k % 2 == 0 else Color.WHITE)
			glow_layer.draw_line(behind, at, Color(tint.lerp(Color.WHITE, 0.3), 1.0 - age / 0.85), 2.0 + 2.0 * _rand(k, 3), true)
		# 5. Shards for the high rarities: bigger diamonds that tumble outward.
		if tier >= 3:
			for k in 6 + tier * 2:
				var angle := _rand(k, 4) * TAU
				var age := life - 0.02 * float(k % 5)
				if age <= 0.0 or age > 0.7: continue
				var at := centre + Vector2.from_angle(angle) * (90.0 + 250.0 * age * (0.6 + 0.4 * _rand(k, 5)))
				var size := (5.0 + 5.0 * _rand(k, 6)) * (1.0 - age / 0.7)
				var turn := angle + age * 6.0
				var tint: Color = second if k % 2 == 0 else colour
				var diamond := PackedVector2Array([at + Vector2.from_angle(turn) * size * 1.6, at + Vector2.from_angle(turn + PI * 0.5) * size, at + Vector2.from_angle(turn + PI) * size * 1.6, at + Vector2.from_angle(turn - PI * 0.5) * size])
				glow_layer.draw_colored_polygon(diamond, Color(tint.lerp(Color.WHITE, 0.4), 0.95 * (1.0 - age / 0.7)))
		# 6. The strongest rarities get slow god-rays behind the card for the length of the burst.
		if tier >= 5:
			for k in 5:
				var angle := float(k) * TAU / 5.0 + since * 0.9
				var left := centre + Vector2.from_angle(angle - 0.10) * 330.0
				var right := centre + Vector2.from_angle(angle + 0.10) * 330.0
				glow_layer.draw_polygon(PackedVector2Array([centre, left, right]), PackedColorArray([Color(second, 0.30 * fade), Color(colour, 0.0), Color(colour, 0.0)]))
	# Embers that keep rising round a turned high-rarity card (a few, slow, no swaying).
	if tier >= 3 and flip >= 1.0:
		for k in 3 + tier:
			var cycle := fposmod(float(run.card_age) * 0.35 + _rand(k, 7), 1.0)
			var ember := centre + Vector2((_rand(k, 8) - 0.5) * CARD.x * 1.15, CARD.y * 0.55 - cycle * CARD.y * 1.1)
			var tint: Color = colour if k % 2 == 0 else second
			Visuals.glow(glow_layer, ember, 8.0, Color(tint.lerp(Color.WHITE, 0.4), sin(cycle * PI) * 0.7))

func _draw() -> void:
	if run == null or index >= run.state.cards.size(): return
	var phase := _phase()
	var dealt: float = phase[0]
	var flip: float = phase[1]
	var since: float = phase[2]
	var card: Dictionary = run.state.cards[index]
	var tier := _tier()
	var hovered := _art_rect().has_point(get_local_mouse_position()) and dealt >= 1.0
	var swing := 0.0 if flip < 0.0 or flip >= 1.0 else sin(flip * PI)
	# A snappy reveal: the card jumps up as it turns and settles with a little bounce.
	var settle := 0.0
	if flip >= 1.0 and since > FLIP_TIME: settle = 0.07 * sin((since - FLIP_TIME) * 22.0) * exp(-(since - FLIP_TIME) * 9.0)
	var lift := -26.0 * swing - (7.0 if hovered and flip < 0.0 else 0.0)
	var squeeze := 1.0 if flip < 0.0 else absf(cos(flip * PI))
	var grow := 1.0 + 0.16 * swing + settle
	var centre := _center(dealt) + Vector2(0, lift) + _shake(since, tier)
	var tilt := 0.0 if flip < 0.0 or flip >= 1.0 else sin(flip * PI) * 0.07 * (1.0 if index % 2 == 0 else -1.0)
	draw_set_transform(centre, tilt, Vector2(maxf(0.02, squeeze) * grow, grow))
	var rect := Rect2(-CARD * 0.5, CARD)
	if flip < 0.5:
		_draw_back(rect, tier, hovered, dealt)
	else:
		_draw_front(rect, card, tier, since)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_back(rect: Rect2, tier: int, hovered: bool, dealt: float) -> void:
	var colour: Color = TIER_COLORS[tier]
	var edge := Color(0.55, 0.70, 1.0).lerp(colour, 0.35 if hovered else 0.15)
	_back_style.border_color = Color(edge, dealt)
	_back_style.bg_color = Color(0.05, 0.07, 0.17, dealt)
	draw_style_box(_back_style, rect)
	var mid := rect.get_center()
	var t: float = run.card_age
	# A faint diagonal sheen crossing the back now and then.
	var sheen := fposmod(t * 0.45 + float(index) * 0.23, 1.8) - 0.4
	if sheen > 0.0 and sheen < 1.0 and dealt >= 1.0:
		var x := rect.position.x + sheen * rect.size.x
		var band := PackedVector2Array([Vector2(x - 8.0, rect.end.y - 4.0), Vector2(x + 14.0, rect.end.y - 4.0), Vector2(x + 44.0, rect.position.y + 4.0), Vector2(x + 22.0, rect.position.y + 4.0)])
		var clipped := PackedVector2Array()
		for point: Vector2 in band: clipped.append(Vector2(clampf(point.x, rect.position.x + 4.0, rect.end.x - 4.0), point.y))
		draw_colored_polygon(clipped, Color(edge.lerp(Color.WHITE, 0.5), 0.12 * sin(sheen * PI)))
	for k in 4:
		var size := 86.0 - 18.0 * float(k)
		var shape := PackedVector2Array([mid + Vector2(0, -size), mid + Vector2(size * 0.62, 0), mid + Vector2(0, size), mid + Vector2(-size * 0.62, 0), mid + Vector2(0, -size)])
		draw_polyline(shape, Color(edge, (0.55 - 0.1 * float(k)) * dealt), 2.0, true)
	var star := PackedVector2Array()
	for i in 8: star.append(mid + Vector2.from_angle(float(i) * PI * 0.25 - PI * 0.5 + t * 0.4) * (22.0 if i % 2 == 0 else 8.0))
	draw_colored_polygon(star, Color(edge.lerp(Color.WHITE, 0.4), 0.9 * dealt))
	draw_arc(mid, 92.0, t * 0.6, t * 0.6 + PI * 0.8, 20, Color(edge, 0.5 * dealt), 2.0, true)
	draw_arc(mid, 92.0, t * 0.6 + PI, t * 0.6 + PI * 1.8, 20, Color(edge, 0.5 * dealt), 2.0, true)
	var hint := "뒤집기" if hovered else str(index + 1)
	draw_string(get_theme_default_font(), Vector2(rect.position.x, rect.end.y - 22.0), hint, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 20, Color(edge.lerp(Color.WHITE, 0.4), 0.8 * dealt))

## The points of a rounded rectangle, clockwise from the end of the top edge.
func _round_points(rect: Rect2, radius: float, steps: int = 6) -> PackedVector2Array:
	var points := PackedVector2Array()
	var corners := [[Vector2(rect.end.x - radius, rect.position.y + radius), -PI * 0.5], [Vector2(rect.end.x - radius, rect.end.y - radius), 0.0], [Vector2(rect.position.x + radius, rect.end.y - radius), PI * 0.5], [Vector2(rect.position.x + radius, rect.position.y + radius), PI]]
	for corner: Array in corners:
		for i in steps + 1: points.append((corner[0] as Vector2) + Vector2.from_angle(float(corner[1]) + float(i) / float(steps) * PI * 0.5) * radius)
	return points

func _draw_front(rect: Rect2, card: Dictionary, tier: int, since: float) -> void:
	var colour: Color = TIER_COLORS[tier]
	var second: Color = TIER_SECOND[tier]
	var outline := _round_points(rect, RADIUS)
	# The face: dark, tinted from the top with the rarity colour into the second colour at the foot.
	var face_colours := PackedColorArray()
	for point: Vector2 in outline:
		var down := clampf((point.y - rect.position.y) / rect.size.y, 0.0, 1.0)
		face_colours.append(Color(0.05, 0.06, 0.13).lerp(colour, 0.34 * pow(1.0 - down, 1.6)).lerp(second, 0.22 * pow(down, 2.2)))
	draw_polygon(outline, face_colours)
	# Header band: the rarity gradient left to right, rounded at the top and cut straight below.
	var band_points := PackedVector2Array()
	for i in 7: band_points.append(Vector2(rect.end.x - RADIUS, rect.position.y + RADIUS) + Vector2.from_angle(-PI * 0.5 + float(i) / 6.0 * PI * 0.5) * RADIUS)
	band_points.append(Vector2(rect.end.x, rect.position.y + 46.0))
	band_points.append(Vector2(rect.position.x, rect.position.y + 46.0))
	for i in 7: band_points.append(Vector2(rect.position.x + RADIUS, rect.position.y + RADIUS) + Vector2.from_angle(PI + float(i) / 6.0 * PI * 0.5) * RADIUS)
	var band_colours := PackedColorArray()
	for point: Vector2 in band_points: band_colours.append(colour.lerp(second, clampf((point.x - rect.position.x) / rect.size.x, 0.0, 1.0)).darkened(0.10))
	draw_polygon(band_points, band_colours)
	var font := get_theme_default_font()
	# The rarity name pops as the face arrives.
	var pop := 1.0 + 0.35 * clampf(1.0 - (since - FLIP_TIME * 0.5) / 0.3, 0.0, 1.0)
	var title_size := int(25.0 * pop)
	draw_string_outline(font, rect.position + Vector2(0, 33), TIER_NAMES[tier], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, title_size, 5, Color(0, 0, 0, 0.55))
	draw_string(font, rect.position + Vector2(0, 33), TIER_NAMES[tier], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, title_size, Color(1, 1, 1))
	draw_multiline_string(font, rect.position + Vector2(14, 86), String(card.name), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 28.0, 28, 2, Color(1, 1, 1))
	draw_line(rect.position + Vector2(24, 134), rect.position + Vector2(rect.size.x - 24.0, 134), Color(colour.lerp(second, 0.5), 0.8), 2.0, true)
	var description := String(card.description).replace("+", "+ ")
	draw_multiline_string(font, rect.position + Vector2(16, 164), description, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 32.0, 22, 6, Color(0.90, 0.94, 1.0), TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
	var foot := "%d / %d" % [int(run.state.owned.get(card.id, 0)), int(card.cap)]
	if since >= FLIP_TIME and _art_rect().has_point(get_local_mouse_position()): foot += "   ·   클릭하여 선택"
	draw_string(font, Vector2(rect.position.x, rect.end.y - 16.0), foot, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 17, Color(0.78, 0.85, 0.98))
	# The rim: a gradient between the two colours around the whole card.
	var rim := PackedVector2Array(outline)
	rim.append(outline[0])
	var rim_colours := PackedColorArray()
	for i in rim.size():
		var along := float(i) / float(rim.size() - 1)
		rim_colours.append(colour.lerp(second, 0.5 + 0.5 * sin(along * TAU * 2.0)).lerp(Color.WHITE, 0.15))
	draw_polyline_colors(rim, rim_colours, 3.5, true)
	# A white flash over the face as it comes round, then one quick light sweep (and a recurring shimmer from tier 3).
	var flash := clampf(1.0 - (since - FLIP_TIME * 0.5) / 0.25, 0.0, 1.0)
	if flash > 0.0: draw_colored_polygon(outline, Color(1, 1, 1, 0.7 * flash * flash))
	var sweep := -1.0
	if since >= FLIP_TIME * 0.5 and since < FLIP_TIME * 0.5 + 0.45: sweep = (since - FLIP_TIME * 0.5) / 0.45
	elif tier >= 3 and since >= FLIP_TIME: sweep = fposmod(float(run.card_age) * 0.5 + float(index) * 0.3, 2.2) - 0.6
	if sweep > 0.0 and sweep < 1.0:
		var x := rect.position.x - 40.0 + sweep * (rect.size.x + 80.0)
		var shine := PackedVector2Array([Vector2(x - 14.0, rect.end.y - 3.0), Vector2(x + 22.0, rect.end.y - 3.0), Vector2(x + 62.0, rect.position.y + 3.0), Vector2(x + 26.0, rect.position.y + 3.0)])
		var clipped := PackedVector2Array()
		for point: Vector2 in shine: clipped.append(Vector2(clampf(point.x, rect.position.x + 4.0, rect.end.x - 4.0), point.y))
		draw_colored_polygon(clipped, Color(1, 1, 1, 0.30 * sin(sweep * PI)))
