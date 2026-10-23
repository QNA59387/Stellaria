extends Control
## The chosen ship's three starting upgrades on the selection screen (user request 2026-10-24: in the info plate's empty half, one box
## each, easy to read). F in the test zone cycles through them; the one being tried there is lit.

const StartUpgrades = preload("res://scripts/core/start_upgrades.gd")
const TextFit = preload("res://scripts/ui/text_fit.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const GAP := 6.0
const ACCENT := Color("40dfe8")
const GOLD := Color(1.0, 0.84, 0.36)

var ship_id := "orion"
var active_id := ""

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func show_ship(id: String, active: String) -> void:
	ship_id = id
	active_id = active
	queue_redraw()

func _draw() -> void:
	var choices: Array = StartUpgrades.of(ship_id)
	if choices.is_empty(): return
	var h := (size.y - GAP * float(choices.size() - 1)) / float(choices.size())
	for i in choices.size():
		var entry: Dictionary = choices[i]
		var box := Rect2(0, float(i) * (h + GAP), size.x, h)
		var lit := String(entry.id) == active_id
		draw_rect(box, Color(0.04, 0.09, 0.17, 0.95) if lit else Color(0.03, 0.06, 0.12, 0.85))
		draw_rect(box, Color(GOLD, 0.9) if lit else Color(ACCENT, 0.45), false, 2.0 if lit else 1.0)
		draw_string(Fonts.ui_bold(), box.position + Vector2(10, 19), String(entry.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, GOLD if lit else Color(1, 1, 1))
		if lit: draw_string(Fonts.ui(), box.position + Vector2(0, 19), "시험 중", HORIZONTAL_ALIGNMENT_RIGHT, box.size.x - 10.0, 12, GOLD)
		TextFit.draw(self, Fonts.ui(), Rect2(box.position + Vector2(8, 24), Vector2(box.size.x - 16.0, box.size.y - 26.0)), String(entry.desc), 13, 10, Color(0.82, 0.88, 0.96), GOLD)
