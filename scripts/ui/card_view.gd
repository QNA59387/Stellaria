extends Control
const TextFit = preload("res://scripts/ui/text_fit.gd")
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
const Synergy = preload("res://scripts/combat/synergy.gd")
const AttrIcons = preload("res://scripts/ui/attr_icons.gd")
const CardLines = preload("res://scripts/core/card_lines.gd")
const CardRules = preload("res://scripts/core/card_rules.gd")

## Rarity colours for tiers 0..7 (일반 희귀 레어 에픽 전설 신화 신성 스페셜): a vivid main colour and a
## second colour the card, its rim and the effects blend toward.
const TIER_COLORS := [Color(0.62, 0.80, 1.0), Color(0.18, 1.0, 0.45), Color(0.15, 0.58, 1.0), Color(0.74, 0.28, 1.0), Color(1.0, 0.74, 0.08), Color(1.0, 0.16, 0.36), Color(0.20, 1.0, 0.94), Color(1.0, 0.30, 0.88)]
const TIER_SECOND := [Color(0.80, 0.90, 1.0), Color(0.86, 1.0, 0.25), Color(0.20, 0.95, 1.0), Color(1.0, 0.38, 0.82), Color(1.0, 0.36, 0.12), Color(1.0, 0.72, 0.20), Color(0.70, 0.55, 1.0), Color(0.45, 0.85, 1.0)]
## A 특성 (perk) card is its own thing: a glowing blue with violet in it, unlike the pink 스페셜 card.
const PERK_COLOR := Color(0.24, 0.52, 1.0)
const PERK_SECOND := Color(0.64, 0.38, 1.0)
const TIER_NAMES := ["일반", "희귀", "레어", "에픽", "전설", "신화", "신성", "스페셜"]
## Drum-roll before a high rarity turns over (seconds, by rarity 0..7): 전설 and above hold the card
## back, shaking faster and faster, before it snaps over.
const SUSPENSE := [0.0, 0.0, 0.0, 0.0, 0.9, 1.3, 1.8, 2.2]
## Seconds the flip takes, and the slide-in of the cards when a draw opens (all quick on purpose).
const FLIP_TIME := 0.32
const DEAL_TIME := 0.22
const DEAL_STEP := 0.06
## Length of the reveal effects after the half turn.
const BURST_TIME := 0.9
const CARD := Vector2(210, 300)
const BOX := Vector2(244, 346)
const RADIUS := 14.0
## Cut corners (the card is a chamfered plate, not a rounded one): the big cuts sit at the top left and
## bottom right, the small ones at the other two.
const CUT_BIG := 26.0
const CUT_SMALL := 9.0
const FONT_TITLE := preload("res://assets/fonts/GmarketSansBold.otf")
const FONT_NUM := preload("res://assets/fonts/Orbitron-Bold.ttf")

var run # the run scene (scripts/core/run.gd)
var index := 0
var glow_layer: Node2D
var _back_style := StyleBoxFlat.new()
var _glow_style := StyleBoxFlat.new()
## 0..1 eased by the clock: how far this card is lifted (hovered) / pushed back (another is hovered).
var _lift := 0.0
var _dim := 0.0
var _redraw_elapsed := 0.0
var _was_hovered := false
var _reverse := 0.0
var _preview_stage := 0 # > 0 while the RMB preview shows that stage's front (greyscale)
var _preview_revision_seen := -1
var _was_active := false

func _init() -> void:
	custom_minimum_size = BOX
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back_style.set_corner_radius_all(int(RADIUS))
	_back_style.set_border_width_all(3)
	_back_style.anti_aliasing = true
	_glow_style.bg_color = Color(0, 0, 0, 0)
	_glow_style.set_corner_radius_all(6)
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

const GREY_SHADER := "shader_type canvas_item;\nvoid fragment() { float g = dot(COLOR.rgb, vec3(0.30, 0.59, 0.11)); COLOR = vec4(vec3(g * 0.55), COLOR.a); }"

func _process(_dt: float) -> void:
	if run == null or index >= run.state.cards.size(): return
	# A card broken by 등급 상승 turns black and white (2026-10-28).
	var fx_on: bool = not run.upgrade_fx.is_empty() and int(run.upgrade_fx.index) == index and float(run.card_age) - float(run.upgrade_fx.start) < fx_charge(run, run.upgrade_fx) + run.UPGRADE_FLASH
	var broken: bool = (bool(run.state.cards[index].get("destroyed", false)) and not fx_on) or (run.state.special_draw and _reverse >= 0.25)
	if broken and material == null:
		var grey := ShaderMaterial.new()
		grey.shader = Shader.new()
		grey.shader.code = GREY_SHADER
		material = grey
		glow_layer.visible = false # no coloured halo round a broken card
		queue_redraw()
	elif not broken and material != null:
		material = null
		glow_layer.visible = true
	# Reveal the card under the mouse as soon as it has been dealt.
	if run.modal_kind == "cards" and run._needs_reveal(index) and run.card_age >= DEAL_STEP * float(index) + DEAL_TIME:
		if _art_rect().has_point(get_local_mouse_position()): run.reveal_card(index)
	var before_lift := _lift
	var before_dim := _dim
	var before_reverse := _reverse
	if run.state.special_draw and int(run.special_preview_index) == index and int(run.special_preview_revision) != _preview_revision_seen:
		_preview_revision_seen = int(run.special_preview_revision)
		_reverse = 0.0
	var reverse_target := 1.0 if run.state.special_draw and int(run.special_preview_index) == index else 0.0
	_reverse = move_toward(_reverse, reverse_target, _dt / FLIP_TIME)
	_update_emphasis(_dt)
	# Once a card has settled it is static until the pointer reaches it. The old
	# unconditional redraw rebuilt three dense vector cards every frame and was
	# the main reason opening/drawing cards felt like a freeze.
	var hovered := _art_rect().has_point(get_local_mouse_position())
	var revealed: float = run.manual_reveals[index] if index < run.manual_reveals.size() else -1.0
	var revealing: bool = revealed >= 0.0 and float(run.card_age) - revealed < FLIP_TIME + BURST_TIME
	var moving: bool = not is_equal_approx(before_lift, _lift) or not is_equal_approx(before_dim, _dim) or not is_equal_approx(before_reverse, _reverse)
	_redraw_elapsed += _dt
	var upgrading: bool = not run.upgrade_fx.is_empty() and int(run.upgrade_fx.index) == index and float(run.card_age) - float(run.upgrade_fx.start) < fx_charge(run, run.upgrade_fx) + run.UPGRADE_FLASH + run.UPGRADE_CLEAR + 0.1
	var active: bool = float(run.card_age) < 3.0 or hovered or revealing or moving or upgrading or _denied() >= 0.0
	# A glitch card keeps moving (2026-10-28 user request: its glitch should animate), redrawn at 30 Hz only.
	var glitchy: bool = index < run.state.cards.size() and (run.state.cards[index].has("glitch") or bool(run.state.cards[index].get("glitch_family", false)))
	if glitchy and not active and _redraw_elapsed >= 1.0 / 30.0: active = true
	# A turned high rarity keeps its embers rising even when the mouse is on another card (2026-10-30 user: the special card froze
	# mid-animation when pointing elsewhere); 30 Hz is enough for them.
	var embers: bool = revealed >= 0.0 and float(run.card_age) - revealed >= FLIP_TIME and _tier() >= 3
	if embers and not active and _redraw_elapsed >= 1.0 / 30.0: active = true
	# Animated cards used to redraw at 30 Hz even when the game was running at 60 Hz,
	# which made flipping and hover motion feel like frame drops.
	if hovered != _was_hovered or (_was_active and not active) or (active and _redraw_elapsed >= 1.0 / 60.0):
		_redraw_elapsed = 0.0
		queue_redraw()
		glow_layer.queue_redraw()
	_was_hovered = hovered
	_was_active = active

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

## 등급 상승 timing (P5-03 [CARD-ENH-FX], Claude 값 2026-12-12): the whitening charge takes longer the higher the card's rarity before
## the lift (일반 0.8 s as before → 신화 1.8 s), and on a fail or a break the gauge climbs almost to the top, hangs, then drops.
const LIFT_CHARGE_BY_TIER := [0.8, 0.9, 1.05, 1.25, 1.5, 1.8]
const LIFT_FAIL_PEAK := 0.93 # how close a failing gauge gets
const LIFT_FAIL_TURN := 0.78 # the share of the charge it spends climbing to that peak
const LIFT_FAIL_DROP := 0.18 # where it has fallen to when the charge ends

## How long the charge lasts for a card of rarity `tier` (before the lift).
static func lift_charge(tier: int) -> float:
	return float(LIFT_CHARGE_BY_TIER[clampi(tier, 0, LIFT_CHARGE_BY_TIER.size() - 1)])

## The charge time of the running lift `fx` (its own, or the screen's UPGRADE_CHARGE for an effect made without one).
static func fx_charge(screen, fx: Dictionary) -> float:
	return float(fx.charge) if fx.has("charge") else float(screen.UPGRADE_CHARGE)

## How full the gauge is at `u` (0..1 of the charge): a success fills steadily to the top; a fail or a break eases up to
## LIFT_FAIL_PEAK, never touching the top, then falls back to LIFT_FAIL_DROP before the red / black flash.
static func lift_gauge(u: float, result: String) -> float:
	u = clampf(u, 0.0, 1.0)
	if result != "fail" and result != "break": return u
	if u < LIFT_FAIL_TURN:
		var climb := u / LIFT_FAIL_TURN
		return LIFT_FAIL_PEAK * (1.0 - (1.0 - climb) * (1.0 - climb)) # slows as it nears the top
	var fall := (u - LIFT_FAIL_TURN) / (1.0 - LIFT_FAIL_TURN)
	return lerpf(LIFT_FAIL_PEAK, LIFT_FAIL_DROP, fall * fall) # hangs, then drops

static func suspense_time(tier: int) -> float:
	return float(SUSPENSE[clampi(tier, 0, SUSPENSE.size() - 1)])

## [charge 0..1, beat -1..1] while a high-rarity card is being held back (since < 0 is the time left).
func _suspense(flip: float, since: float, tier: int) -> Array:
	var delay := suspense_time(tier)
	if flip < 0.0 or delay <= 0.0 or since >= 0.0: return [0.0, 0.0]
	var elapsed := delay + since
	var x := clampf(elapsed / delay, 0.0, 1.0)
	return [x, sin(TAU * (2.5 * elapsed + 3.6 * delay * pow(x, 2.5)))]

func _art_rect() -> Rect2:
	return Rect2((BOX - CARD) * 0.5, CARD)

## Animation numbers shared by the glow and the card: [dealt 0..1, flip 0..1 or -1 face down, seconds since the reveal or -1].
func _phase() -> Array:
	var t: float = run.card_age
	var absolute_age: float = run.card_age
	if run.card_replaced_at is Dictionary and run.card_replaced_at.has(index):
		t = maxf(0.0, t - float(run.card_replaced_at[index]))
	var dealt := clampf((t - DEAL_STEP * float(index)) / DEAL_TIME, 0.0, 1.0)
	dealt = 1.0 - pow(1.0 - dealt, 3.0)
	var revealed: float = run.manual_reveals[index] if index < run.manual_reveals.size() else -1.0
	var flip := -1.0 if revealed < 0.0 else clampf((absolute_age - revealed) / FLIP_TIME, 0.0, 1.0)
	return [dealt, flip, -1.0 if revealed < 0.0 else absolute_age - revealed]

func _is_perk() -> bool:
	return index >= 0 and index < run.state.cards.size() and bool(run.state.cards[index].get("perk", false))

func _tier() -> int:
	var fx: Dictionary = run.upgrade_fx
	if not fx.is_empty() and int(fx.index) == index and fx.has("before") and float(run.card_age) - float(fx.start) < fx_charge(run, fx) + run.UPGRADE_FLASH:
		return clampi(int(fx.before.tier), 0, TIER_COLORS.size() - 1) # the old rarity until the flash
	return clampi(int(run.state.cards[index].tier), 0, TIER_COLORS.size() - 1)

func _center(dealt: float) -> Vector2:
	return BOX * 0.5 + Vector2(0, (1.0 - dealt) * 80.0)

## A tiny deterministic random number for particle `k` of this card (0..1), stable between frames.
func _rand(k: int, salt: int) -> float:
	return Visuals.noise(index * 977 + salt * 131 + int(run.card_key.hash() % 9973), k * 7 + salt)

## How far into the refusal shake this card is (0..1), or -1: a special card with nothing to turn over to (2026-10-30 user).
const DENY_TIME := 0.45
func _denied() -> float:
	var deny: Dictionary = run.get("card_denied") if run.get("card_denied") is Dictionary else {} # the guide's card pages have none
	if deny.is_empty() or int(deny.index) != index: return -1.0
	var t := float(run.card_age) - float(deny.at)
	return t / DENY_TIME if t >= 0.0 and t < DENY_TIME else -1.0

## Position offset of the card from the shake that follows the reveal of a high rarity, or a refusal's quick side to side buzz.
func _shake(since: float, tier: int) -> Vector2:
	var deny := _denied()
	if deny >= 0.0: return Vector2(sin(deny * TAU * 6.0) * 9.0 * (1.0 - deny), 0.0)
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
	var colour: Color = PERK_COLOR if _is_perk() else TIER_COLORS[tier]
	var second: Color = PERK_SECOND if _is_perk() else TIER_SECOND[tier]
	var power := 0.55 + 0.45 * float(tier) / 6.0
	var centre := _center(dealt) + _shake(since, tier)
	var fancy: bool = run.state.special_draw or run.state.perk_draw
	if fancy and dealt > 0.0:
		# The special draw's steady show: slow god-rays and a ring that cycles through the colours, behind every card.
		var spin: float = float(run.card_age)
		for k in 3:
			var angle := float(k) * TAU / 3.0 + spin * 0.45
			glow_layer.draw_polygon(PackedVector2Array([centre, centre + Vector2.from_angle(angle - 0.08) * 360.0, centre + Vector2.from_angle(angle + 0.08) * 360.0]), PackedColorArray([Color(second, 0.26 * dealt), Color(colour, 0.0), Color(colour, 0.0)]))
		var hue := fposmod(spin * 0.25 + float(index) * 0.21, 1.0)
		if run.state.perk_draw: hue = 0.60 + 0.15 * (0.5 + 0.5 * sin(spin * 0.9 + float(index))) # perks stay in blue and violet
		glow_layer.draw_arc(centre, 150.0, 0.0, TAU, 32, Color.from_hsv(hue, 0.55, 1.0, 0.6 * dealt), 4.0, true)
		glow_layer.draw_arc(centre, 160.0 + 6.0 * sin(spin * 2.0), 0.0, TAU, 32, Color.from_hsv(fposmod(hue + (0.08 if run.state.perk_draw else 0.5), 1.0), 0.45, 1.0, 0.35 * dealt), 2.0, true)
		# Each special stage adds one crisp orbit, so a stage increase is visible at a glance.
		if run.state.special_draw:
			var stage := int(run.state.owned.get(run.state.cards[index].id, 0)) + 1
			for rank in clampi(stage, 1, 3):
				glow_layer.draw_arc(centre, 170.0 + float(rank) * 8.0, spin * (0.35 + rank * 0.08), spin * (0.35 + rank * 0.08) + PI * 1.35, 48, Color(second, (0.35 + rank * 0.1) * dealt), 2.0 + rank, true)
		for k in 6:
			var cycle := fposmod(spin * 0.4 + _rand(k, 11), 1.0)
			var mote := centre + Vector2((_rand(k, 12) - 0.5) * CARD.x * 1.4, CARD.y * 0.6 - cycle * CARD.y * 1.3)
			Visuals.glow(glow_layer, mote, 7.0, Color(Color.from_hsv(fposmod(hue + float(k) * (0.012 if run.state.perk_draw else 0.08), 1.0), 0.4, 1.0), sin(cycle * PI) * 0.8 * dealt))
	# The halo: soft and steady (no pulsing, no growing), a little warmer once the card is turned.
	var squeeze := 1.0 if flip < 0.0 or flip >= 1.0 else maxf(0.25, absf(cos(flip * PI)))
	var punch := 0.0 if since < FLIP_TIME * 0.5 else clampf(1.0 - (since - FLIP_TIME * 0.5) / 0.30, 0.0, 1.0)
	var sus := _suspense(flip, since, tier)
	var charge: float = sus[0]
	var beat: float = sus[1]
	if charge > 0.0: punch = maxf(punch, charge * (0.30 + 0.35 * (0.5 + 0.5 * beat)))
	_glow_style.shadow_color = Color(colour.lerp(Color.WHITE, 0.4 * punch), ((0.26 if flip < 0.0 else 0.34) + 0.55 * punch) * dealt)
	_glow_style.shadow_size = int(32.0 + 40.0 * punch)
	var halo := Vector2(CARD.x * squeeze, CARD.y)
	glow_layer.draw_style_box(_glow_style, Rect2(centre - halo * 0.5, halo))
	if charge > 0.0:
		# The drum roll: light gathers, rings contract on the card, sparks stream in and a glow throbs.
		var roll_time := suspense_time(tier) * charge
		Visuals.glow(glow_layer, centre, 90.0 + 120.0 * charge, Color(second.lerp(Color.WHITE, 0.2 + 0.5 * charge), (0.10 + 0.45 * charge) * (0.6 + 0.4 * (0.5 + 0.5 * beat))))
		for ring in 2:
			var cycle := fposmod(roll_time * (0.9 + 1.6 * charge) + float(ring) * 0.5, 1.0)
			glow_layer.draw_arc(centre, 40.0 + 220.0 * (1.0 - cycle), 0.0, TAU, 64, Color(colour, 0.7 * cycle * charge), 2.0 + 3.0 * cycle, true)
		for k in 8 + tier * 3:
			var cycle := fposmod(roll_time * (0.8 + 1.4 * charge) + _rand(k, 5), 1.0)
			var angle := _rand(k, 6) * TAU + roll_time * 0.8
			var spark := centre + Vector2.from_angle(angle) * (30.0 + 250.0 * (1.0 - cycle))
			Visuals.glow(glow_layer, spark, 6.0, Color((colour if k % 2 == 0 else second).lerp(Color.WHITE, 0.4), 0.8 * cycle * charge))
		return
	if flip < 0.0 or since < 0.0: return
	var burst := clampf((since - FLIP_TIME * 0.5) / BURST_TIME, 0.0, 1.0)
	if since >= FLIP_TIME * 0.5 and burst < 1.0:
		var fade := (1.0 - burst) * (1.0 - burst)
		# 1. A flash at the half turn.
		var flash := clampf(1.0 - (since - FLIP_TIME * 0.5) / 0.16, 0.0, 1.0)
		if flash > 0.0:
			Visuals.glow(glow_layer, centre, 230.0, Color(second.lerp(Color.WHITE, 0.5), 0.9 * flash))
		# 2. Shockwave rings: colour on the outside, second colour inside, quick.
		var rings := 2 + tier / 3 + (3 if fancy else 0)
		for ring in rings:
			var spread := clampf((burst * 1.6) - float(ring) * 0.16, 0.0, 1.0)
			if spread <= 0.0: continue
			var eased := 1.0 - pow(1.0 - spread, 2.0)
			var width := 7.0 * (1.0 - spread) + 1.5
			glow_layer.draw_arc(centre, 40.0 + 230.0 * eased, 0.0, TAU, 72, Color(colour, 0.9 * (1.0 - spread) * power), width, true)
			glow_layer.draw_arc(centre, 30.0 + 214.0 * eased, 0.0, TAU, 72, Color(second, 0.7 * (1.0 - spread) * power), width * 0.55, true)
		# 3. Rays leaving the card, alternating the two colours.
		var rays := 8 + tier * 2 + (12 if fancy else 0)
		for k in rays:
			var angle := float(k) * TAU / float(rays) + 0.5 * burst
			var near := 96.0 + 40.0 * burst
			var far := near + (120.0 + 150.0 * float(k % 3) / 2.0) * pow(burst, 0.6)
			var tint: Color = colour if k % 2 == 0 else second
			glow_layer.draw_line(centre + Vector2.from_angle(angle) * near, centre + Vector2.from_angle(angle) * far, Color(tint.lerp(Color.WHITE, 0.35), 0.85 * fade * power), 3.5 * (1.0 - burst) + 1.0, true)
		# 4. Sparks: a burst thrown out of the card, pulled down by gravity, streaking along their path.
		var sparks := 20 + tier * 9 + (50 if fancy else 0)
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
				if size < 0.6: continue # a shard shrunk to nothing is not a polygon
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

## Underlined terms on the face ([Rect2 in card space, term]) and the face's transform, for the hover explanation (2026-10-24).
var _terms: Array = []
var _xform := Transform2D()

func _draw_term_help() -> void:
	if _terms.is_empty(): return
	var at: Vector2 = _xform.affine_inverse() * get_local_mouse_position()
	for hit: Array in _terms:
		if not (hit[0] as Rect2).has_point(at): continue
		var CardText: GDScript = load("res://scripts/ui/card_text.gd")
		var text: String = CardText.explain_on(run.state, String(hit[1]), run.state.cards[index] if index < run.state.cards.size() else {})
		if text == "": return
		var font := get_theme_default_font()
		var lines := TextFit.lines(font, text, TERM_BOX_WIDTH - 24.0, 15)
		term_box(self, font, get_local_mouse_position() + Vector2(-TERM_BOX_WIDTH * 0.5, -40.0 - 22.0 * float(lines.size()) - 30.0), String(hit[1]), text)
		return

const TERM_BOX_WIDTH := 330.0 # wide enough that most sentences keep to one line (2026-10-29; was 260)
## A term's hover box at `top_left`: the term in its own colour, the explanation below with its numbers and key words coloured.
## How tall term_box draws `text` (the codex's tooltip sizes itself with it).
static func term_box_height(font: Font, text: String) -> float:
	text = text.replace(". ", ".\n")
	var paragraphs := text.split("\n").size()
	var size_px := 15
	var lines := TextFit.lines(font, text, TERM_BOX_WIDTH - 24.0, size_px)
	while lines.size() > paragraphs and size_px > 12:
		size_px -= 1
		lines = TextFit.lines(font, text, TERM_BOX_WIDTH - 24.0, size_px)
	return 40.0 + float(size_px) * 1.32 * float(lines.size())

static func term_box(canvas: CanvasItem, font: Font, top_left: Vector2, term: String, text: String) -> Rect2:
	var CardText: GDScript = load("res://scripts/ui/card_text.gd")
	text = text.replace(". ", ".\n") # one sentence a line, so no sentence breaks off mid-way (2026-10-29 user)
	# The largest size (15 down to 12) at which every paragraph stays on one line; past that the box wraps at 12 (2026-10-29 user:
	# sentences broke mid-way). The box is as tall as the lines drawn.
	var paragraphs := text.split("\n").size()
	var size_px := 15
	var lines := TextFit.lines(font, text, TERM_BOX_WIDTH - 24.0, size_px)
	while lines.size() > paragraphs and size_px > 12:
		size_px -= 1
		lines = TextFit.lines(font, text, TERM_BOX_WIDTH - 24.0, size_px)
	var step := float(size_px) * 1.32
	var box := Rect2(top_left, Vector2(TERM_BOX_WIDTH, 40.0 + step * float(lines.size())))
	canvas.draw_rect(box, Color(0.02, 0.05, 0.10, 0.96))
	canvas.draw_rect(box, Color(0.5, 0.8, 1.0, 0.8), false, 1.5)
	canvas.draw_string(font, box.position + Vector2(12, 24), term, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, CardText.term_colour(term, [], 0, 0)) # the term in its own colour (2026-10-29)
	TextFit.draw(canvas, font, Rect2(box.position + Vector2(12, 32), Vector2(TERM_BOX_WIDTH - 24.0, step * float(lines.size()) + 4.0)), text, size_px, size_px, Color(0.86, 0.92, 0.98), Color(1.0, 0.84, 0.36))
	return box

func _draw() -> void:
	if run == null or index >= run.state.cards.size(): return
	var phase := _phase()
	var dealt: float = phase[0]
	var flip: float = phase[1]
	var since: float = phase[2]
	var card: Dictionary = run.state.cards[index]
	# While 등급 상승 is still whitening or flashing, the old card is shown; the new one appears as the colour clears.
	var fx: Dictionary = run.upgrade_fx
	if not fx.is_empty() and int(fx.index) == index and float(run.card_age) - float(fx.start) < fx_charge(run, fx) + run.UPGRADE_FLASH and fx.has("before"):
		card = fx.before
	var tier := _tier()
	var hovered := _art_rect().has_point(get_local_mouse_position()) and dealt >= 1.0
	var swing := 0.0 if flip < 0.0 or flip >= 1.0 else sin(flip * PI)
	# A calm turn: eased, a small lift and growth while it is edge on, no bounce afterwards.
	var eased := flip * flip * (3.0 - 2.0 * flip) if flip >= 0.0 else -1.0
	var sus := _suspense(flip, since, tier)
	var charge: float = sus[0]
	var beat: float = sus[1]
	var lift := -12.0 * swing - 7.0 * charge - (7.0 if hovered and flip < 0.0 else 0.0)
	var squeeze := 1.0 if flip < 0.0 else absf(cos(eased * PI))
	# Held back: it pulses to the beat, and in the last instant draws in before it snaps over.
	var grow := 1.0 + 0.07 * swing + 0.03 * maxf(0.0, beat) * charge - 0.06 * clampf((charge - 0.88) / 0.12, 0.0, 1.0)
	var rattle := Vector2(sin(since * 91.0), cos(since * 83.0)) * (1.0 + 7.0 * charge * charge) if charge > 0.0 else Vector2.ZERO
	var centre := _center(dealt) + Vector2(0, lift) + _shake(since, tier) + rattle
	var tilt := 0.0 if flip < 0.0 or flip >= 1.0 else sin(flip * PI) * 0.03 * (1.0 if index % 2 == 0 else -1.0)
	if charge > 0.0: tilt += 0.012 * sin(since * 57.0) * charge
	# RMB preview performs a full 360-degree turn, swapping to the preview face at
	# the first edge and ending upright instead of leaving a mirrored half-turn.
	var reverse_squeeze := absf(cos(_reverse * TAU))
	draw_set_transform(centre, tilt, Vector2(maxf(0.02, squeeze * reverse_squeeze) * grow, grow))
	_xform = Transform2D(tilt, Vector2(maxf(0.02, squeeze * reverse_squeeze) * grow, grow), 0.0, centre)
	_terms.clear()
	var rect := Rect2(-CARD * 0.5, CARD)
	# The RMB preview turns the card round and shows its FRONT for the previewed stage, in black and white (2026-10-28 user: no back).
	_preview_stage = clampi(int(run.special_preview_stage), 1, int(card.cap)) if run.state.special_draw and _reverse >= 0.25 and flip >= 0.5 else 0
	if flip < 0.5:
		_draw_back(rect, tier, hovered, dealt, charge, beat)
	else:
		_draw_front(rect, card, tier, since)
	_draw_upgrade_fx(rect)
	# Refused: a red rim and a crossed circle blink twice over the card while it buzzes.
	var deny := _denied()
	if deny >= 0.0:
		var blink := 1.0 if fposmod(deny * 4.0, 2.0) < 1.0 else 0.35
		var red := Color(1.0, 0.22, 0.25, blink * (1.0 - deny * 0.6))
		var loop := _cut_points(rect.grow(4.0))
		loop.append(loop[0])
		draw_polyline(loop, red, 5.0, true)
		draw_colored_polygon(_cut_points(rect), Color(1.0, 0.1, 0.12, 0.18 * blink * (1.0 - deny)))
		var mid := rect.get_center()
		draw_arc(mid, 34.0, 0.0, TAU, 40, red, 6.0, true)
		draw_line(mid + Vector2(-24, -24), mid + Vector2(24, 24), red, 6.0, true)
	# A card that can be acted on wears a pulsing frame along its cut corners (2026-10-30 user): green when 강화 can try it (first),
	# else yellow when 새로고침 can change it.
	var frame_colour: Variant = null
	if run.has_method("card_can_lift") and run.card_can_lift(index): frame_colour = LIFT_GREEN
	elif run.has_method("card_can_reroll") and run.card_can_reroll(index): frame_colour = REROLL_YELLOW
	if frame_colour != null:
		var pulse := 0.8 + 0.2 * sin(float(run.card_age) * 5.0)
		for ring: Array in [[14.0, 10.0, 0.18], [9.0, 5.0, 0.45], [6.0, 3.0, 1.0]]:
			var loop := _cut_points(rect.grow(float(ring[0])))
			loop.append(loop[0])
			draw_polyline(loop, Color(frame_colour if ring[2] < 1.0 else (frame_colour as Color).lightened(0.3), float(ring[2]) * pulse), float(ring[1]), true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_term_help()

func _draw_special_next(rect: Rect2, card: Dictionary, tier: int, dealt: float) -> void:
	# A real reverse side for special cards: the next-stage card is shown on the
	# card itself instead of replacing the screen hint with a line of text.
	_draw_back(rect, tier, false, dealt)
	var colour: Color = TIER_COLORS[tier]
	var stage := clampi(int(run.special_preview_stage), 1, int(card.cap))
	var heading := "%d단계 미리보기" % stage
	draw_string_outline(FONT_TITLE, Vector2(rect.position.x, rect.position.y + 58), heading, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 24, 5, Color(0,0,0,0.8))
	draw_string(FONT_TITLE, Vector2(rect.position.x, rect.position.y + 58), heading, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 24, colour.lerp(Color.WHITE, 0.55))
	draw_multiline_string(FONT_TITLE, Vector2(rect.position.x + 14, rect.position.y + 118), String(card.name), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 28, 26, 2, Color.WHITE)
	var text := CardRules.special_effect_at(card, stage)
	TextFit.draw(self, get_theme_default_font(), Rect2(rect.position.x + 18, rect.position.y + 150, rect.size.x - 36, 105), text, 19, 13, Color(0.72,0.74,0.78), Color(0.82,0.82,0.82))
	draw_rect(rect.grow(-5.0), Color(0.08, 0.08, 0.10, 0.30))
	draw_string(FONT_NUM, Vector2(rect.position.x, rect.end.y - 18), "RMB  NEXT", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 13, Color(0.68, 0.70, 0.76, 0.9))

## The outline of a chamfered plate, clockwise from the top edge.
func _cut_points(rect: Rect2, inset: float = 0.0) -> PackedVector2Array:
	var r := rect.grow(-inset)
	var big := maxf(2.0, CUT_BIG - inset * 0.6)
	var small := maxf(1.0, CUT_SMALL - inset * 0.3)
	return PackedVector2Array([
		Vector2(r.position.x + big, r.position.y), Vector2(r.end.x - small, r.position.y), Vector2(r.end.x, r.position.y + small),
		Vector2(r.end.x, r.end.y - big), Vector2(r.end.x - big, r.end.y), Vector2(r.position.x + small, r.end.y),
		Vector2(r.position.x, r.end.y - small), Vector2(r.position.x, r.position.y + big)])

func _closed(points: PackedVector2Array) -> PackedVector2Array:
	var loop := PackedVector2Array(points)
	loop.append(points[0])
	return loop

## Short bright brackets at the four corners, drawn in `colour` (a sharp, finished edge).
func _corner_marks(rect: Rect2, colour: Color, length: float = 16.0) -> void:
	var r := rect.grow(-7.0)
	var big := CUT_BIG - 4.0
	var marks := PackedVector2Array([
		Vector2(r.position.x + big, r.position.y), Vector2(r.position.x + big + length, r.position.y),
		Vector2(r.position.x, r.position.y + big), Vector2(r.position.x, r.position.y + big + length),
		Vector2(r.end.x - length - 4.0, r.position.y), Vector2(r.end.x - 4.0, r.position.y),
		Vector2(r.end.x, r.position.y + 4.0), Vector2(r.end.x, r.position.y + 4.0 + length),
		Vector2(r.position.x + 4.0, r.end.y), Vector2(r.position.x + 4.0 + length, r.end.y),
		Vector2(r.position.x, r.end.y - 4.0), Vector2(r.position.x, r.end.y - 4.0 - length),
		Vector2(r.end.x - big - length, r.end.y), Vector2(r.end.x - big, r.end.y),
		Vector2(r.end.x, r.end.y - big - length), Vector2(r.end.x, r.end.y - big)])
	draw_multiline(marks, colour, 2.0, true)

func _draw_back(rect: Rect2, tier: int, hovered: bool, dealt: float, charge: float = 0.0, beat: float = 0.0) -> void:
	var colour: Color = PERK_COLOR if _is_perk() else TIER_COLORS[tier]
	var second: Color = PERK_SECOND if _is_perk() else TIER_SECOND[tier]
	# Each rarity has its own back colour, richer the higher the rarity.
	var strength := 0.45 + 0.07 * float(tier)
	var edge := Color(0.55, 0.70, 1.0).lerp(colour, 0.78 if tier > 0 else 0.35).lerp(Color.WHITE, (0.55 * charge * (0.5 + 0.5 * beat)) + (0.12 if hovered else 0.0))
	var outline := _cut_points(rect)
	var shades := PackedColorArray()
	for point: Vector2 in outline:
		var down := clampf((point.y - rect.position.y) / rect.size.y, 0.0, 1.0)
		var top_colour := Color(0.04, 0.05, 0.13).lerp(colour, strength * (1.0 - down) + 0.35 * charge)
		var foot_colour := Color(0.02, 0.03, 0.08).lerp(second, 0.22 * strength + 0.25 * charge)
		var shade := top_colour.lerp(foot_colour, pow(down, 0.8))
		shade.a = dealt
		shades.append(shade)
	draw_polygon(outline, shades)
	var mid := rect.get_center()
	var t: float = run.card_age
	# A faint diagonal sheen crossing the back now and then.
	var sheen := fposmod(t * 0.45 + float(index) * 0.23, 1.8) - 0.4
	if sheen > 0.0 and sheen < 1.0 and dealt >= 1.0:
		var x := rect.position.x + sheen * rect.size.x
		var band := PackedVector2Array([Vector2(x - 8.0, rect.end.y - 4.0), Vector2(x + 14.0, rect.end.y - 4.0), Vector2(x + 44.0, rect.position.y + 4.0), Vector2(x + 22.0, rect.position.y + 4.0)])
		var clipped := PackedVector2Array()
		for point: Vector2 in band: clipped.append(Vector2(clampf(point.x, rect.position.x + 4.0, rect.end.x - 4.0), point.y))
		draw_colored_polygon(clipped, Color(edge.lerp(Color.WHITE, 0.5), 0.14 * sin(sheen * PI)))
	# A fine inner frame and a layered diamond with a four-point star.
	draw_polyline(_closed(_cut_points(rect, 8.0)), Color(edge, 0.40 * dealt), 1.0, true)
	for k in 4:
		var size := 86.0 - 18.0 * float(k)
		var shape := PackedVector2Array([mid + Vector2(0, -size), mid + Vector2(size * 0.62, 0), mid + Vector2(0, size), mid + Vector2(-size * 0.62, 0), mid + Vector2(0, -size)])
		draw_polyline(shape, Color(edge, (0.70 - 0.1 * float(k)) * dealt), 2.0, true)
	var star := PackedVector2Array()
	var star_spin := t * 0.4 + charge * charge * 6.0
	for i in 8: star.append(mid + Vector2.from_angle(float(i) * PI * 0.25 - PI * 0.5 + star_spin) * ((24.0 + 10.0 * charge) if i % 2 == 0 else 7.0))
	draw_colored_polygon(star, Color(edge.lerp(Color.WHITE, 0.5), 0.95 * dealt))
	draw_arc(mid, 94.0, t * 0.6, t * 0.6 + PI * 0.8, 20, Color(edge, 0.55 * dealt), 2.0, true)
	draw_arc(mid, 94.0, t * 0.6 + PI, t * 0.6 + PI * 1.8, 20, Color(edge, 0.55 * dealt), 2.0, true)
	var rim_colour := Color(edge.lerp(Color.WHITE, 0.15), dealt)
	draw_polyline(_closed(outline), rim_colour, 2.6 + 1.4 * charge, true)
	_corner_marks(rect, Color(edge.lerp(Color.WHITE, 0.55), 0.95 * dealt))
	var hint := "뒤집기" if hovered else "0%d" % (index + 1)
	if charge > 0.0: hint = ""
	draw_string(FONT_TITLE if hovered else FONT_NUM, Vector2(rect.position.x, rect.end.y - 22.0), hint, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 20, Color(edge.lerp(Color.WHITE, 0.4), 0.9 * dealt))

func _draw_front(rect: Rect2, card: Dictionary, tier: int, since: float) -> void:
	var colour: Color = PERK_COLOR if bool(card.get("perk", false)) else TIER_COLORS[tier]
	var second: Color = PERK_SECOND if bool(card.get("perk", false)) else TIER_SECOND[tier]
	var outline := _cut_points(rect)
	# The face: near black, tinted from the top with the rarity colour into the second colour at the foot.
	var face_colours := PackedColorArray()
	for point: Vector2 in outline:
		var down := clampf((point.y - rect.position.y) / rect.size.y, 0.0, 1.0)
		face_colours.append(Color(0.04, 0.05, 0.11).lerp(colour, 0.30 * pow(1.0 - down, 1.6)).lerp(second, 0.20 * pow(down, 2.2)))
	draw_polygon(outline, face_colours)
	# The attribute of the card: a motif on the face and a badge on the divider (instead of a text tag).
	var group := "특성" if bool(card.get("perk", false)) else (String(card.attr) if card.has("attr") else CardLines.group_of(card))
	AttrIcons.draw_motif(self, group, rect.grow(-6.0), float(run.card_age))
	# Header: a slanted band in the rarity gradient with a cut corner at the top left.
	var band := PackedVector2Array([
		Vector2(rect.position.x + CUT_BIG, rect.position.y), Vector2(rect.end.x - CUT_SMALL, rect.position.y), Vector2(rect.end.x, rect.position.y + CUT_SMALL),
		Vector2(rect.end.x, rect.position.y + 38.0), Vector2(rect.position.x, rect.position.y + 54.0), Vector2(rect.position.x, rect.position.y + CUT_BIG)])
	var band_colours := PackedColorArray()
	for point: Vector2 in band: band_colours.append(colour.lerp(second, clampf((point.x - rect.position.x) / rect.size.x, 0.0, 1.0)).darkened(0.30))
	draw_polygon(band, band_colours)
	draw_line(Vector2(rect.end.x, rect.position.y + 38.0), Vector2(rect.position.x, rect.position.y + 54.0), Color(colour.lerp(Color.WHITE, 0.5), 0.9), 2.0, true)
	# Rarity pips: one lit diamond per rarity step, in the rarity colour, on the left of the band.
	for k in 8:
		var at := Vector2(rect.position.x + 34.0 + float(k) * 11.0, rect.position.y + 14.0)
		var pip := PackedVector2Array([at + Vector2(0, -4.5), at + Vector2(3.5, 0), at + Vector2(0, 4.5), at + Vector2(-3.5, 0)])
		draw_colored_polygon(pip, Color(colour.lerp(Color.WHITE, 0.5), 1.0) if k <= tier else Color(1, 1, 1, 0.12))
	# The rarity name, in the rarity colour (brightened) on a dark outline, popping as the face arrives.
	var pop := 1.0 + 0.35 * clampf(1.0 - (since - FLIP_TIME * 0.5) / 0.3, 0.0, 1.0)
	var title_size := int(24.0 * pop)
	var tier_label: String = "특성" if bool(card.get("perk", false)) else TIER_NAMES[tier]
	var name_colour := colour.lerp(Color.WHITE, 0.55)
	draw_string_outline(FONT_TITLE, rect.position + Vector2(0, 40), tier_label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, title_size, 6, Color(0, 0, 0, 0.75))
	draw_string(FONT_TITLE, rect.position + Vector2(0, 40), tier_label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, title_size, name_colour)
	# The card's name: heavy and white, with a light edge in the rarity colour.
	draw_multiline_string_outline(FONT_TITLE, rect.position + Vector2(14, 98), String(card.name), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 28.0, 27, 2, 5, Color(0, 0, 0, 0.6))
	draw_multiline_string(FONT_TITLE, rect.position + Vector2(14, 98), String(card.name), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 28.0, 27, 2, Color(1, 1, 1))
	# A sharp divider: a slim bar with a diamond in the middle, in the rarity gradient.
	var attributed := AttrIcons.has_icon(group)
	var divider_y := rect.position.y + (150.0 if attributed else 142.0)
	var gap := 10.0 if not AttrIcons.has_icon(group) else 18.0
	draw_line(Vector2(rect.position.x + 22.0, divider_y), Vector2(rect.get_center().x - gap, divider_y), Color(colour, 0.9), 2.0, true)
	draw_line(Vector2(rect.get_center().x + gap, divider_y), Vector2(rect.end.x - 22.0, divider_y), Color(second, 0.9), 2.0, true)
	if AttrIcons.has_icon(group):
		AttrIcons.draw_icon(self, group, Vector2(rect.get_center().x, divider_y), 12.0, float(run.card_age))
	else:
		var gem := PackedVector2Array([Vector2(rect.get_center().x, divider_y - 5.0), Vector2(rect.get_center().x + 6.0, divider_y), Vector2(rect.get_center().x, divider_y + 5.0), Vector2(rect.get_center().x - 6.0, divider_y)])
		draw_colored_polygon(gem, colour.lerp(Color.WHITE, 0.6))
	# The foot: the owned count as a little bar of cells (filled for each copy held), then the figures.
	var owned := int(run.state.owned.get(card.id, 0))
	var cap := int(card.cap)
	var foot_y := rect.end.y - 40.0
	# The description fits the space above the advice line (user report 2026-10-23: long texts ran into it) and its numbers stand
	# out in gold so the effect reads at a glance.
	var text_top := rect.position.y + (166.0 if attributed else 150.0)
	# A cap or condition goes under it, small and grey (user request 2026-10-23: no brackets inside the effect).
	var note: String = load("res://scripts/ui/card_text.gd").note(run.state, card)
	# The two lost-health cards already state their entire conditional effect in
	# the main coloured line. Repeating its formula underneath only crowds the
	# card; the detailed explanation remains available from the hover term.
	if String(card.get("line_id", "")) in ["crisis_atk", "crisis_rate", "combo_atk", "score_rate"]: note = ""
	if run.state.special_draw:
		# 2026-10-28 (user: too cluttered): the effect in large type, and only for a staged card one grey line per number from now to
		# after this stage; a one-of card (cap 1) shows just its effect. The catalog note ("현재 25 -> 25") is not used here.
		note = ""
		if int(card.cap) > 1 and _preview_stage <= 0:
			note = CardRules.special_current_after_text(run.state, card).replace("현재 ", "")
	var note_lines: PackedStringArray = note.split("\n") if note != "" else PackedStringArray()
	# 글리치 (2026-10-28): a divider, the glitch's own line and the current glitch chance under the effect.
	var glitch: Dictionary = card.get("glitch", {})
	var glitch_family := bool(card.get("glitch_family", false))
	var glitch_rows := 2 if not glitch.is_empty() else 0
	var text_bottom := foot_y - 26.0 - 18.0 * float(note_lines.size()) - (26.0 if glitch_rows > 0 else 0.0)
	var face_text: String = load("res://scripts/ui/card_text.gd").live(run.state, card)
	if run.state.special_draw:
		var current_stage := int(run.state.owned.get(card.id, 0))
		var shown_stage := _preview_stage if _preview_stage > 0 else mini(int(card.cap), current_stage + 1)
		face_text = CardRules.special_effect_at(card, shown_stage)
		if _preview_stage > 0: face_text = "%d단계\n%s" % [shown_stage, face_text]
	TextFit.draw(self, get_theme_default_font(), Rect2(rect.position.x + 16.0, text_top, rect.size.x - 32.0, text_bottom - text_top), face_text, 21, 13, Color(0.90, 0.94, 1.0), Color(1.0, 0.84, 0.36), _terms)
	for n in note_lines.size(): draw_string(get_theme_default_font(), Vector2(rect.position.x, text_bottom + 14.0 + 18.0 * float(n)), note_lines[n], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 14, Color(0.62, 0.66, 0.74))
	if glitch_rows > 0: _draw_glitch_rows(rect, text_bottom + 18.0 * float(note_lines.size()) + 6.0, glitch)
	if glitch_family or not glitch.is_empty(): _draw_glitch_skin(rect, glitch)
	var cells := mini(cap, 10) if cap < 99 else 0 # no cap: no cells and no count (2026-10-24)
	if cells > 0:
		var cell_w := minf(16.0, (rect.size.x - 60.0) / float(cells))
		var start_x := rect.get_center().x - cell_w * float(cells) * 0.5
		for k in cells:
			var cell := Rect2(start_x + float(k) * cell_w + 1.0, foot_y, cell_w - 2.0, 5.0)
			draw_rect(cell, colour.lerp(Color.WHITE, 0.25) if k < owned else Color(1, 1, 1, 0.10))
	# Card advice (2026-10-23): what this card does for the ship now, and a ribbon on the best one.
	var advice: Dictionary = run.card_advice if run.card_advice is Dictionary else {}
	var results: Array = advice.get("results", [])
	if index < results.size():
		var reason := String(results[index].get("reason", ""))
		if reason != "":
			draw_string(FONT_NUM, Vector2(rect.position.x, foot_y - 10.0), reason, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 15, Color(0.55, 1.0, 0.75) if int(advice.get("best", -1)) == index else Color(0.75, 0.82, 0.95, 0.8))
	if int(advice.get("best", -1)) == index:
		var ribbon := Rect2(rect.get_center().x - 46.0, rect.position.y - 30.0, 92.0, 26.0) # above the rarity band, not over it
		draw_rect(ribbon, Color(0.20, 0.85, 0.50, 0.95))
		draw_rect(ribbon, Color(1, 1, 1, 0.8), false, 1.5)
		draw_string(FONT_TITLE, Vector2(ribbon.position.x, ribbon.position.y + 20.0), "추천", HORIZONTAL_ALIGNMENT_CENTER, ribbon.size.x, 18, Color(0.02, 0.10, 0.05))
	var foot := "%d / %d" % [owned, cap] if cap < 99 else ""
	if since >= FLIP_TIME and _art_rect().has_point(get_local_mouse_position()): foot += "    SELECT"
	draw_string(FONT_NUM, Vector2(rect.position.x, rect.end.y - 14.0), foot, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 15, Color(0.80, 0.88, 1.0))
	# The rim: a gradient between the two colours around the whole plate, plus bright corner marks.
	var rim := _closed(outline)
	var rim_colours := PackedColorArray()
	for i in rim.size():
		var along := float(i) / float(rim.size() - 1)
		rim_colours.append(colour.lerp(second, 0.5 + 0.5 * sin(along * TAU * 2.0)).lerp(Color.WHITE, 0.15))
	draw_polyline_colors(rim, rim_colours, 3.2, true)
	draw_polyline(_closed(_cut_points(rect, 7.0)), Color(colour.lerp(second, 0.5), 0.35), 1.0, true)
	_corner_marks(rect, Color(colour.lerp(Color.WHITE, 0.7), 0.95))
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
	if glitch_family or not glitch.is_empty(): _draw_glitch_plate(rect) # last, over the rim and the shine

const LIFT_GREEN := Color(0.3, 1.0, 0.45)
const REROLL_YELLOW := Color(1.0, 0.84, 0.3)
const GLITCH_UP := Color(0.35, 1.0, 0.55)
const GLITCH_DOWN := Color(1.0, 0.35, 0.35)
const GLITCH_MARK := Color(1.0, 0.25, 0.85)

## The glitch block: a divider, an arrow with the change (green up, red down) and the current glitch chance.
func _draw_glitch_rows(rect: Rect2, top: float, glitch: Dictionary) -> void:
	# 2026-10-28 user request: only the change and its arrow after the percent ("+33% ▲"); no word, no chance.
	draw_line(Vector2(rect.position.x + 30.0, top), Vector2(rect.end.x - 30.0, top), Color(GLITCH_MARK, 0.7), 1.5, true)
	var up := bool(glitch.get("up", true))
	var colour := GLITCH_UP if up else GLITCH_DOWN
	# 2026-10-29 (user): the real change in the card's unit first ("+2%" when 10% becomes 12%), the glitch percent after it in grey brackets.
	var label := String(glitch.get("change", "%+d%%" % int(glitch.get("pct", 0))))
	var aside := " (%d%%)" % absi(int(glitch.get("pct", 0))) if glitch.has("change") else ""
	var font := get_theme_default_font()
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var aside_width := font.get_string_size(aside, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x if aside != "" else 0.0
	var x := rect.get_center().x - (width + 18.0 + aside_width) * 0.5
	var y := top + 19.0
	draw_string(font, Vector2(x, y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, colour)
	if aside != "": draw_string(font, Vector2(x + width + 18.0, y), aside, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.62, 0.66, 0.72))
	var ax := x + width + 6.0
	var tip := Vector2(ax + 6.0, y - 13.0) if up else Vector2(ax + 6.0, y - 1.0)
	var base_y := y - 2.0 if up else y - 12.0
	draw_colored_polygon(PackedVector2Array([tip, Vector2(ax, base_y), Vector2(ax + 12.0, base_y)]), colour)

## The glitch look: torn magenta/cyan slices that jump now and then over the plate, and 글리치 at the foot.
func _draw_glitch_skin(rect: Rect2, glitch: Dictionary) -> void:
	# Mild, always moving: a soft scan band sweeping down, a few torn slices that jump a few times a second,
	# blinking pixel blocks at the edges and a colour-split 글리치 plate. Never covers the text for long.
	var t := float(run.card_age) + float(index) * 0.37
	var inner := rect.grow(-6.0)
	var band_y := inner.position.y + fposmod(t * 0.45, 1.0) * inner.size.y
	draw_rect(Rect2(inner.position.x, band_y, inner.size.x, 3.0), Color(GLITCH_MARK, 0.16))
	draw_rect(Rect2(inner.position.x, band_y + 5.0, inner.size.x, 1.0), Color(0.2, 0.95, 1.0, 0.14))
	var beat := floori(t * 6.0)
	for k in 2:
		var h := fposmod(sin(float(beat * 13 + k * 7)) * 43758.5453, 1.0)
		if h < 0.35: continue # most beats show only one slice or none
		var y := inner.position.y + 14.0 + fposmod(h * 7.3, 1.0) * (inner.size.y - 28.0)
		var shift := (fposmod(h * 91.0, 1.0) - 0.5) * 10.0
		var width := inner.size.x * (0.35 + 0.5 * fposmod(h * 3.7, 1.0))
		var x := inner.position.x + fposmod(h * 17.0, 1.0) * (inner.size.x - width)
		draw_rect(Rect2(x + shift, y, width, 2.0 + 2.0 * h), Color(GLITCH_MARK, 0.30))
		draw_rect(Rect2(x - shift, y + 3.0, width * 0.8, 1.5), Color(0.2, 0.95, 1.0, 0.26))
	for k in 6:
		var p := fposmod(sin(float(floori(t * 3.0) * 31 + k * 11)) * 13758.5453, 1.0)
		if p < 0.5: continue
		var corner := Vector2(inner.position.x if k % 2 == 0 else inner.end.x - 6.0, inner.position.y + fposmod(p * 5.1, 1.0) * inner.size.y)
		draw_rect(Rect2(corner, Vector2(4.0 + 3.0 * p, 3.0)), Color(GLITCH_MARK if k % 3 else Color(0.2, 0.95, 1.0), 0.55))

## 글리치 on the bottom edge, always purple, drawn last so nothing covers it; its letters split into cyan/magenta now and then.
func _draw_glitch_plate(rect: Rect2) -> void:
	var t := float(run.card_age) + float(index) * 0.37
	var plate := Rect2(rect.get_center().x - 34.0, rect.end.y + 6.0, 68.0, 20.0) # its top sits on the card's bottom line
	draw_rect(plate, Color(0.05, 0.02, 0.08, 1.0))
	draw_rect(plate, GLITCH_MARK, false, 1.5)
	var split := 1.5 if fposmod(t * 2.3, 1.0) < 0.25 else 0.0
	var at := Vector2(plate.position.x, plate.position.y + 15.0)
	if split > 0.0:
		draw_string(FONT_TITLE, at + Vector2(-split, 0), "글리치", HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 13, Color(0.2, 0.95, 1.0, 0.8))
		draw_string(FONT_TITLE, at + Vector2(split, 0), "글리치", HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 13, Color(1.0, 0.6, 0.95, 0.8))
	draw_string(FONT_TITLE, at, "글리치", HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 13, GLITCH_MARK)

## 등급 상승 (2026-10-29 user): the card fills with white ("이이잉"), and once white it flashes green (success), red (fail) or
## black (break) before clearing to show what it became. Drawn over the card in its own transform.
func _draw_upgrade_fx(rect: Rect2) -> void:
	var fx: Dictionary = run.upgrade_fx
	if fx.is_empty() or int(fx.index) != index: return
	var t: float = float(run.card_age) - float(fx.start)
	if t < 0.0: return # stale future-timestamp FX must never paint a card white
	var charge: float = fx_charge(run, fx)
	var flash: float = run.UPGRADE_FLASH
	var clear: float = run.UPGRADE_CLEAR
	if t > charge + flash + clear: return
	var shape := _cut_points(rect)
	if t < charge:
		# The gauge (P5-03): a white tide rising up the card; a failing one stops just short of the top and sinks, its line reddening.
		var u := t / charge
		var g := lift_gauge(u, String(fx.result))
		var sinking := 0.0
		if String(fx.result) in ["fail", "break"] and u > LIFT_FAIL_TURN: sinking = (u - LIFT_FAIL_TURN) / (1.0 - LIFT_FAIL_TURN)
		var line := Color(1, 1, 1, 0.9).lerp(Color(1.0, 0.3, 0.3, 0.95), sinking)
		draw_colored_polygon(shape, Color(1, 1, 1, 0.92 * g * g))
		var y := rect.end.y - rect.size.y * g
		draw_line(Vector2(rect.position.x + 6.0, y), Vector2(rect.end.x - 6.0, y), line, 3.0, true)
		draw_polyline(_closed(shape), Color(line, 0.5 + 0.5 * g), 2.0 + 4.0 * g + sin(t * 60.0) * g, true)
		return
	var colour: Color = {"success": Color(0.25, 1.0, 0.45), "jackpot": Color(1.0, 0.85, 0.3), "fail": Color(1.0, 0.25, 0.25), "break": Color(0.02, 0.02, 0.03)}.get(String(fx.result), Color.WHITE)
	if t < charge + flash:
		var f := (t - charge) / flash
		draw_colored_polygon(shape, Color(1, 1, 1, 0.92).lerp(colour, minf(1.0, f * 3.0)))
		draw_polyline(_closed(shape), colour.lightened(0.3), 5.0, true)
		return
	var fade := 1.0 - (t - charge - flash) / clear
	draw_colored_polygon(shape, Color(colour, 0.85 * fade))
