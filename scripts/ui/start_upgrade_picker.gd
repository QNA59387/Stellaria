extends Control
## The starting-upgrade choice before a sortie (user design 2026-10-23): three cards for the chosen ship. Nothing is picked by where the
## mouse rests: a click on a card, or 1/2/3 to mark one and Enter/Space to confirm, picks it; Esc goes back. The sortie waits until a pick.

signal chosen(id: String)
signal cancelled

const StartUpgrades = preload("res://scripts/core/start_upgrades.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const FONT_TITLE := preload("res://assets/fonts/BlackHanSans-Regular.ttf")
const CARD := Vector2(330, 190)
const GAP := 26.0
const ACCENT := Color("40dfe8")
const GOLD := Color(1.0, 0.84, 0.36)

var choices: Array = []
var marked := -1 # chosen by key, waiting for Enter (never by the mouse alone)
var hovered := -1
var ship_name := ""
var _t := 0.0
var _grow := {} # per card: 0..1 toward the hover size
var allow_back := true # Esc goes back (on the ship screen); not inside a run
var _terms: Array = [] # underlined words [Rect2 on screen, term] for the hover text

func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

func open(ship_id: String, display_name: String) -> void:
	choices = StartUpgrades.of(ship_id)
	ship_name = display_name
	marked = -1; hovered = -1; _t = 0.0
	visible = true
	queue_redraw()

func _process(dt: float) -> void:
	if not visible: return
	_t += dt
	# Crossing the gap between two cards keeps the last card lit (2026-10-29 user: every card flashed bright for a frame in between).
	var mouse := get_local_mouse_position()
	var under := _card_at(mouse) if _t > _arrive(choices.size() - 1) else -1
	if under >= 0 or _t <= _arrive(choices.size() - 1) or not _row_rect().has_point(mouse): hovered = under
	# The mouse chooses by pointing (2026-10-30 user): the card under it becomes the chosen one, a click or Enter confirms it.
	if under >= 0 and under != marked:
		marked = under
		queue_redraw()
	tooltip_text = ""
	for hit: Array in _terms:
		if (hit[0] as Rect2).has_point(get_local_mouse_position()): tooltip_text = "%s\n%s" % [hit[1], load("res://scripts/ui/card_text.gd").explain(null, String(hit[1]))]
	for k in choices.size(): _grow[k] = move_toward(float(_grow.get(k, 0.0)), 1.0 if k == hovered else 0.0, dt * 8.0)
	queue_redraw()

## Cards rise one after another from the left (2026-10-23): when card `i` has fully arrived.
func _arrive(i: int) -> float:
	return 0.25 + 0.22 * float(i) + 0.28

func _rect(i: int) -> Rect2:
	var total := CARD.x * 3.0 + GAP * 2.0
	return Rect2(Vector2(640.0 - total * 0.5 + float(i) * (CARD.x + GAP), 270.0), CARD)

## The cards and the gaps between them.
func _row_rect() -> Rect2:
	if choices.is_empty(): return Rect2()
	var box := _rect(0)
	for i in range(1, choices.size()): box = box.merge(_rect(i))
	return box

func _card_at(point: Vector2) -> int:
	for i in choices.size():
		if _rect(i).has_point(point): return i
	return -1

## A click handed straight to the control (tests): the same as a click on screen at that point.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := _card_at(event.position)
		if i >= 0 and _t > _arrive(choices.size() - 1): _pick(i)
		accept_event()

## A click on a card takes it (2026-10-29 user: the mouse must choose too, not only 1 / 2 / 3 and Enter). Read from every input, so
## nothing laid over the picker can swallow the click.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not (event is InputEventMouseButton) or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT: return
	var i := _card_at(get_local_mouse_position())
	if i >= 0 and _t > _arrive(choices.size() - 1):
		get_viewport().set_input_as_handled()
		_pick(i)

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo: return
	var key: int = (event as InputEventKey).keycode
	if key in [KEY_1, KEY_2, KEY_3, KEY_KP_1, KEY_KP_2, KEY_KP_3]:
		marked = {KEY_1: 0, KEY_2: 1, KEY_3: 2, KEY_KP_1: 0, KEY_KP_2: 1, KEY_KP_3: 2}[key]
		queue_redraw()
	elif key in [KEY_LEFT, KEY_A]: marked = posmod(marked - 1, 3) if marked >= 0 else 0; queue_redraw()
	elif key in [KEY_RIGHT, KEY_D]: marked = posmod(marked + 1, 3) if marked >= 0 else 0; queue_redraw()
	elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and marked >= 0: _pick(marked)
	elif key == KEY_ESCAPE and allow_back:
		visible = false
		cancelled.emit()
	else: return
	get_viewport().set_input_as_handled()

func _pick(i: int) -> void:
	if i < 0 or i >= choices.size(): return
	visible = false
	chosen.emit(String(choices[i].id))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.01, 0.04, 0.82))
	_terms.clear()
	var title_font: Font = FONT_TITLE
	draw_string(title_font, Vector2(0, 190), "시작 업그레이드", HORIZONTAL_ALIGNMENT_CENTER, size.x, 40, Color(1, 1, 1))
	draw_string(Fonts.ui(), Vector2(0, 228), "%s  ·  하나를 골라 출격합니다" % ship_name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color(0.7, 0.85, 1.0))
	for i in choices.size():
		var r := _rect(i)
		# Rise: each card comes up from below with a small overshoot, left to right, one after another.
		var u := clampf((_t - (_arrive(i) - 0.28)) / 0.28, 0.0, 1.0)
		if u <= 0.0: continue
		var ease := 1.0 + 2.70158 * pow(u - 1.0, 3.0) + 1.70158 * pow(u - 1.0, 2.0)
		var appear := clampf(u * 1.6, 0.0, 1.0)
		var grow: float = float(_grow.get(i, 0.0))
		# The hovered card grows, the others dim.
		if hovered >= 0 and i != hovered: appear *= 0.45
		var centre := r.get_center() + Vector2(0, (1.0 - ease) * 120.0)
		var s := 1.0 + 0.08 * grow
		draw_set_transform(centre, 0.0, Vector2(s, s))
		r = Rect2(-r.size * 0.5, r.size)
		var lit := i == hovered or i == marked
		var c := 14.0
		var outline := PackedVector2Array([r.position + Vector2(c, 0), r.position + Vector2(r.size.x, 0), r.end - Vector2(0, c), r.end - Vector2(c, 0), r.position + Vector2(0, r.size.y), r.position + Vector2(0, c)])
		draw_colored_polygon(outline, Color(0.03, 0.07, 0.16, 0.95 * appear))
		var edge := GOLD if lit else ACCENT # the card under the mouse or chosen by key is outlined in gold (2026-10-29)
		draw_polyline(outline + PackedVector2Array([outline[0]]), Color(edge, appear), 3.0 if lit else 2.0, true)
		draw_string(Fonts.button(), r.position + Vector2(16, 30), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(edge, 0.9 * appear))
		var entry: Dictionary = choices[i]
		draw_string(title_font, r.position + Vector2(0, 70), String(entry.name), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 30, Color(1, 1, 1, appear))
		draw_line(r.position + Vector2(40, 90), r.position + Vector2(r.size.x - 40, 90), Color(edge, 0.7 * appear), 2.0)
		# The one-line effect with its numbers in gold (TextFit); underlined terms explain themselves on hover.
		var card_hits: Array = []
		load("res://scripts/ui/text_fit.gd").draw(self, Fonts.ui(), Rect2(r.position + Vector2(18, 104), Vector2(r.size.x - 36, 56 if entry.has("note") else 70)), String(entry.desc), 19, 14, Color(0.88, 0.93, 1.0, appear), Color(GOLD, appear), card_hits)
		for hit: Array in card_hits: _terms.append([Rect2((hit[0] as Rect2).position * s + centre, (hit[0] as Rect2).size * s), hit[1]])
		if entry.has("note"): draw_string(Fonts.ui(), r.position + Vector2(0, 176), String(entry.note), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Color(0.62, 0.66, 0.74, appear))
		draw_set_transform(Vector2.ZERO)
	draw_string(Fonts.ui(), Vector2(0, 520), "클릭으로 선택  ·  1 2 3 표시 후 Enter" + ("  ·  Esc 뒤로" if allow_back else ""), HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(0.6, 0.7, 0.85, 0.8))
