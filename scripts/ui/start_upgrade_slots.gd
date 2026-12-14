extends Control
## The chosen ship's three starting upgrades on the selection screen (user request 2026-10-24: in the info plate's empty half, one box
## each, easy to read). F in the test zone cycles through them, or a click picks one (a second click on it stops it); the one being
## tried there is lit.

const StartUpgrades = preload("res://scripts/core/start_upgrades.gd")
const TextFit = preload("res://scripts/ui/text_fit.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const GAP := 6.0
const ACCENT := Color("40dfe8")
const GOLD := Color(1.0, 0.84, 0.36)

signal picked(id: String)

var ship_id := "orion"
var active_id := ""
var _hover := -1
var _terms: Array = [] # [Rect2, term] of the underlined words, for the hover text
const CardText = preload("res://scripts/ui/card_text.gd")

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _box_at(point: Vector2) -> int:
	var count := StartUpgrades.of(ship_id).size()
	if count == 0: return -1
	var h := (size.y - GAP * float(count - 1)) / float(count)
	var i := int(point.y / (h + GAP))
	return i if i >= 0 and i < count and point.y - float(i) * (h + GAP) <= h else -1

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var now := _box_at(event.position)
		if now != _hover: _hover = now; queue_redraw()
		# An underlined word explains itself under the mouse (the game's hover text reads tooltip_text).
		tooltip_text = ""
		for hit: Array in _terms:
			if (hit[0] as Rect2).has_point(event.position): tooltip_text = "%s\n%s" % [hit[1], CardText.explain(null, String(hit[1]))]
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := _box_at(event.position)
		if i >= 0: picked.emit(String(StartUpgrades.of(ship_id)[i].id))
		accept_event()

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _hover != -1: _hover = -1; queue_redraw()

func show_ship(id: String, active: String) -> void:
	ship_id = id
	active_id = active
	queue_redraw()

func _draw() -> void:
	var choices: Array = StartUpgrades.of(ship_id)
	_terms.clear()
	if choices.is_empty(): return
	var h := (size.y - GAP * float(choices.size() - 1)) / float(choices.size())
	for i in choices.size():
		var entry: Dictionary = choices[i]
		var box := Rect2(0, float(i) * (h + GAP), size.x, h)
		var lit := String(entry.id) == active_id
		var req_lv: int = int(entry.get("unlock_level", 1))
		draw_rect(box, Color(0.04, 0.09, 0.17, 0.95) if lit else Color(0.03, 0.06, 0.12, 0.85))
		draw_rect(box, Color(GOLD, 0.9) if lit else Color(ACCENT, 0.85 if i == _hover else 0.45), false, 2.0 if lit or i == _hover else 1.0)
		var title_txt := String(entry.name) + (("  [Lv.%d]" % req_lv) if req_lv > 1 else "")
		draw_string(Fonts.ui_bold(), box.position + Vector2(10, 17), title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13 if choices.size() >= 4 else 15, GOLD if lit else Color(1, 1, 1))
		if lit: draw_string(Fonts.ui(), box.position + Vector2(0, 17), "시험 중", HORIZONTAL_ALIGNMENT_RIGHT, box.size.x - 10.0, 11, GOLD)
		TextFit.draw(self, Fonts.ui(), Rect2(box.position + Vector2(8, 21), Vector2(box.size.x - 16.0, box.size.y - 22.0)), String(entry.desc), 12 if choices.size() >= 4 else 13, 9, Color(0.82, 0.88, 0.96), GOLD, _terms)

## The coloured hover box (RichTip, 2026-10-29).
func _make_custom_tooltip(for_text: String) -> Object:
	return preload("res://scripts/ui/rich_tip.gd").make(for_text)
