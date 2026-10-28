extends Control
## Overwatch-style perk picker (user request 2026-10-23). When the perk gauge is full, a small prompt at the bottom says a perk can be
## chosen; ALT opens and closes the picker. The fight never stops: the two perks of the current tier sit side by side in the lower middle
## of the screen as tall cards (icon in a hexagon, name, what it does, the key that takes it). Hover or keys 1 / 2 highlight, a click or the
## key takes it. The run owns the input (run.gd) and calls `refresh` every frame.

signal picked(index: int)

const Fonts = preload("res://scripts/ui/fonts.gd")

const ORANGE := Color(0.98, 0.62, 0.10)
const ORANGE_HOT := Color(1.0, 0.80, 0.40)
const PANEL := Color(0.05, 0.07, 0.11, 0.86)
const PANEL_HOVER := Color(0.10, 0.10, 0.12, 0.92)
const TEXT := Color(0.95, 0.96, 1.0)
const DIM := Color(0.70, 0.76, 0.86)
const CARD := Vector2(320, 270)
const GAP := 42.0

var open := false
var choices: Array = []
var tier := 0
var ready_now := false
var hovered := -1
var _anim := 0.0 # 0 closed .. 1 open
var _cards: Array[Control] = []
var _prompt: Control
var _icons := {}
var _t := 0.0
var compact_preview := false # test-zone scaling needs larger internal type

func _init() -> void:
	name = "PerkPicker"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	_prompt = Control.new()
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.position = Vector2(640 - 190, 540) # large and clear, immediately above the vitals plate
	_prompt.size = Vector2(380, 42)
	_prompt.draw.connect(_draw_prompt)
	add_child(_prompt)
	for i in 2:
		var card := Control.new()
		card.size = CARD
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.draw.connect(_draw_card.bind(i))
		card.mouse_entered.connect(func() -> void: hovered = i)
		card.mouse_exited.connect(func() -> void:
			if hovered == i: hovered = -1)
		card.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				accept_event()
				_take(i))
		card.visible = false
		add_child(card)
		_cards.append(card)

## Called by the run each frame: `offer` is the pair on offer now (empty when the gauge is not full), `perk_tier` the perks taken so far.
func refresh(offer: Array, perk_tier: int, dt: float) -> void:
	_t += dt
	ready_now = not offer.is_empty()
	tier = perk_tier
	if not ready_now and open: set_open(false)
	choices = offer
	_anim = move_toward(_anim, 1.0 if open else 0.0, dt * 7.0)
	var eased := 1.0 - pow(1.0 - _anim, 3.0)
	var total := CARD.x * 2.0 + GAP
	for i in _cards.size():
		var card := _cards[i]
		card.visible = _anim > 0.01 and i < choices.size()
		card.modulate.a = eased
		var lift := -10.0 if i == hovered else 0.0
		card.position = Vector2(640.0 - total * 0.5 + float(i) * (CARD.x + GAP), 270.0 + (1.0 - eased) * 40.0 + lift)
		card.queue_redraw()
	_prompt.visible = ready_now and not open
	_prompt.queue_redraw()
	queue_redraw()

func set_open(value: bool) -> void:
	if value and not ready_now: return
	open = value
	if not value: hovered = -1

func toggle() -> void:
	set_open(not open)

## A preview can replace its ship/state without replacing this Control. Clear
## every visual/input remnant so the previous ship's pair cannot survive for a frame.
func reset_context() -> void:
	open = false
	ready_now = false
	choices.clear()
	hovered = -1
	tier = 0
	_anim = 0.0
	_prompt.visible = false
	for card: Control in _cards: card.visible = false
	queue_redraw()

## Local area whose text/cards should fade when the preview ship passes behind it.
func occlusion_rect() -> Rect2:
	if open or _anim > 0.01: return Rect2(0, 194, 1280, 382)
	if _prompt.visible: return Rect2(_prompt.position, _prompt.size)
	return Rect2()

## Keys 1 / 2 (run.gd forwards them while the picker is open).
func take_key(index: int) -> void:
	if open and index >= 0 and index < choices.size(): _take(index)

func _take(index: int) -> void:
	if not open or index >= choices.size(): return
	set_open(false)
	picked.emit(index)

func _icon(id: String) -> Texture2D:
	if _icons.has(id): return _icons[id]
	var path := "res://assets/perks/%s.svg" % id
	if not ResourceLoader.exists(path): path = "res://assets/perks/%s.png" % id
	var texture: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_icons[id] = texture
	return texture

## The dark band behind the open picker, with the title above the cards.
func _draw() -> void:
	if _anim <= 0.01: return
	var eased := 1.0 - pow(1.0 - _anim, 3.0)
	draw_rect(Rect2(0, 194, 1280, 382), Color(0.0, 0.0, 0.0, 0.42 * eased))
	var title_font := Fonts.title()
	var title := "특전 선택"
	var title_size := 40 if compact_preview else 30
	var w := title_font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
	draw_string_outline(title_font, Vector2(640 - w * 0.5, 228), title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, 6, Color(0, 0, 0, 0.8 * eased))
	draw_string(title_font, Vector2(640 - w * 0.5, 228), title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, Color(TEXT, eased))
	var sub_font := Fonts.ui_bold()
	var sub := "특전 %d / 3   ·   하나만 고를 수 있습니다" % (tier + 1)
	var sub_size := 20 if compact_preview else 14
	var sw := sub_font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size).x
	draw_string(sub_font, Vector2(640 - sw * 0.5, 252), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size, Color(ORANGE_HOT, 0.9 * eased))
	if not compact_preview:
		var hint := "[1] [2] 또는 클릭으로 선택   ·   [ALT] 닫기   ·   선택하는 동안에도 전투는 계속됩니다"
		var hw := sub_font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string_outline(sub_font, Vector2(640 - hw * 0.5, 568), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.8 * eased))
		draw_string(sub_font, Vector2(640 - hw * 0.5, 568), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(DIM, eased))

static func _hexagon(centre: Vector2, r: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k in 6: points.append(centre + Vector2.from_angle(PI / 6.0 + float(k) * TAU / 6.0) * r)
	return points

func _draw_card(i: int) -> void:
	if i >= choices.size(): return
	var card := _cards[i]
	var perk: Dictionary = choices[i]
	var hot := i == hovered
	var s := card.size
	var cut := 18.0
	var outline := PackedVector2Array([Vector2(cut, 0), Vector2(s.x, 0), Vector2(s.x, s.y - cut), Vector2(s.x - cut, s.y), Vector2(0, s.y), Vector2(0, cut)])
	card.draw_colored_polygon(outline, PANEL_HOVER if hot else PANEL)
	# A soft orange glow along the top, stronger on the highlighted card.
	card.draw_rect(Rect2(cut, 0, s.x - cut, 3), Color(ORANGE, 1.0 if hot else 0.55))
	var closed := outline.duplicate()
	closed.append(outline[0])
	card.draw_polyline(closed, Color(ORANGE_HOT if hot else ORANGE, 0.95 if hot else 0.35), 2.5 if hot else 1.5, true)
	# The icon in a hexagon.
	var centre := Vector2(s.x * 0.5, 62)
	var pulse := 0.5 + 0.5 * sin(_t * 4.0)
	card.draw_colored_polygon(_hexagon(centre, 40), Color(ORANGE, 0.22 + (0.12 * pulse if hot else 0.0)))
	var ring := _hexagon(centre, 40)
	ring.append(ring[0])
	card.draw_polyline(ring, Color(ORANGE_HOT, 0.9 if hot else 0.6), 2.0, true)
	var texture := _icon(String(perk.id))
	if texture != null: card.draw_texture_rect(texture, Rect2(centre - Vector2(26, 26), Vector2(52, 52)), false, Color(1, 1, 1))
	# The key that takes it, in the top-left corner.
	var key_font := Fonts.button()
	card.draw_rect(Rect2(14, 12, 26, 24), Color(ORANGE, 0.9 if hot else 0.5))
	card.draw_string(key_font, Vector2(22, 31), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.05, 0.05, 0.08))
	# Name and description.
	var name_font := Fonts.button()
	var name_text := String(perk.name)
	var name_size := 29 if compact_preview else 21
	var nw := name_font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x
	card.draw_string(name_font, Vector2(s.x * 0.5 - nw * 0.5, 130), name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, ORANGE_HOT if hot else TEXT)
	card.draw_line(Vector2(40, 142), Vector2(s.x - 40, 142), Color(ORANGE, 0.35), 1.0)
	var body_font := Fonts.ui()
	var body_size := 20 if compact_preview else 14
	card.draw_multiline_string(body_font, Vector2(18, 164), String(perk.description), HORIZONTAL_ALIGNMENT_CENTER, s.x - 36, body_size, 5, Color(DIM.lerp(TEXT, 0.5 if hot else 0.0)))
	if String(perk.get("note", "")) != "": card.draw_string(body_font, Vector2(18, s.y - 18), String(perk.note), HORIZONTAL_ALIGNMENT_CENTER, s.x - 36, 16 if compact_preview else 12, Color(0.62, 0.66, 0.74))

## The "a perk can be chosen" prompt, pulsing, while the picker is closed.
func _draw_prompt() -> void:
	var s := _prompt.size
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	var plate := PackedVector2Array([Vector2(12, 0), Vector2(s.x, 0), Vector2(s.x - 12, s.y), Vector2(0, s.y)])
	_prompt.draw_colored_polygon(plate, Color(0.05, 0.06, 0.10, 0.85))
	var line := plate.duplicate()
	line.append(plate[0])
	_prompt.draw_polyline(line, Color(ORANGE, 0.5 + 0.5 * pulse), 2.0, true)
	var font := Fonts.ui_bold()
	_prompt.draw_rect(Rect2(18, 7, 52, 28), Color(ORANGE, 0.85 + 0.15 * pulse))
	_prompt.draw_string(font, Vector2(27, 28), "ALT", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.05, 0.05, 0.08))
	_prompt.draw_string(font, Vector2(84, 28), "특전을 선택할 수 있습니다", HORIZONTAL_ALIGNMENT_LEFT, -1, 24 if compact_preview else 18, TEXT)
