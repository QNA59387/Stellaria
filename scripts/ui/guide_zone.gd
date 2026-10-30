extends Control
## The game guide's try-it pages (user request 2026-10-29): a strip of choices over the ship screen's test zone (TestZone, a live
## field with a dummy). The ship chosen on the 속성 page carries over to the next pages.
##   attribute -- the six ships to click; the zone only lets the ship fly and shoot the dummy (no ultimate, perks or upgrades)
##   upgrade   -- the chosen ship's three starting upgrades to click; the zone tries the one picked
##   perk      -- the zone with its perk picker (ALT opens it, 1 / 2 take one); a strip says how

const TestZone = preload("res://scripts/ui/test_zone.gd")
const StartUpgrades = preload("res://scripts/core/start_upgrades.gd")
const AttrIcons = preload("res://scripts/ui/attr_icons.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const SHIPS := [["orion", "오리온", "체력"], ["flare", "플레어", "화염"], ["splitter", "스플리터", "전기"],
	["titan", "타이탄", "방벽"], ["swift", "스위프트", "빙결"], ["piercer", "피어서", "흡수"]]
const STRIP := 124.0

## The ship picked on the 속성 page (kept while the guide is open and after, for the next time it opens).
static var chosen_ship := "orion"

var mode := "attribute"
var zone: Control
var _cells: Array = [] # [Rect2, id] -- the clickable choices in the strip
var _pictures: Dictionary = {}
var _upgrade := ""

func _init(page_mode: String, box: Vector2) -> void:
	mode = page_mode
	size = box
	custom_minimum_size = box
	mouse_filter = Control.MOUSE_FILTER_STOP

func _ready() -> void:
	zone = TestZone.new()
	# The guide owns a 600 px-wide illustration well.  Use all of that width
	# instead of centring the ship-select square inside it; the field camera
	# grows with it, so the extra width is real playable space rather than a
	# stretched picture.  ShipSelect never calls this and remains 308 x 308.
	var top := STRIP + 8.0 if mode != "perk" else 72.0
	var zone_box := Vector2(size.x - 12.0, size.y - top - 6.0)
	var guide_view := Vector2(440.0 * zone_box.x / 308.0, 440.0 * zone_box.y / 308.0)
	zone.configure_dimensions(zone_box, guide_view)
	zone.allow_ult = false
	zone.allow_perks = mode == "perk"
	zone.allow_upgrade_key = false
	add_child(zone)
	zone.setup(get_tree().root.get_node("App").source_catalog, chosen_ship)
	zone.position = Vector2(6.0, top)
	_layout_cells()

func _layout_cells() -> void:
	_cells.clear()
	if mode == "attribute":
		var w := (size.x - 7.0 * 6.0) / 6.0
		for i in SHIPS.size(): _cells.append([Rect2(Vector2(6.0 + float(i) * (w + 6.0), 6.0), Vector2(w, STRIP - 8.0)), String(SHIPS[i][0])])
	elif mode == "upgrade":
		var list: Array = StartUpgrades.of(chosen_ship)
		var w := (size.x - 6.0 * float(list.size() + 1)) / float(maxi(1, list.size()))
		for i in list.size(): _cells.append([Rect2(Vector2(6.0 + float(i) * (w + 6.0), 6.0), Vector2(w, STRIP - 8.0)), String(list[i].id)])

func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton) or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT: return
	for cell: Array in _cells:
		if (cell[0] as Rect2).has_point(event.position):
			if mode == "attribute":
				chosen_ship = String(cell[1])
				zone.choose(chosen_ship)
			else:
				_upgrade = "" if _upgrade == String(cell[1]) else String(cell[1])
				zone.upgrade = _upgrade
				zone.choose(chosen_ship, true)
			accept_event()
			queue_redraw()
			return

func _process(_dt: float) -> void:
	queue_redraw()

func _draw() -> void:
	var now := Time.get_ticks_msec() * 0.001
	var font := Fonts.ui_bold()
	if mode == "attribute":
		for i in SHIPS.size():
			var entry: Array = SHIPS[i]
			var box: Rect2 = _cells[i][0]
			var on := String(entry[0]) == chosen_ship
			var colour: Color = AttrIcons.colour_of(String(entry[2]))
			draw_rect(box, Color(colour.darkened(0.8), 0.95))
			AttrIcons.draw_motif(self, String(entry[2]), box.grow(-4.0), now, 0.9 if on else 0.35)
			draw_rect(box, Color(colour, 1.0 if on else 0.5), false, 3.0 if on else 1.5)
			if not _pictures.has(entry[0]): _pictures[entry[0]] = load("res://assets/ships/ship_%s.png" % entry[0])
			var side := minf(box.size.x, 56.0) * (1.0 if on else 0.85)
			draw_texture_rect(_pictures[entry[0]], Rect2(Vector2(box.get_center().x - side * 0.5, box.position.y + 8.0), Vector2(side, side)), false)
			draw_string(font, Vector2(box.position.x, box.end.y - 30.0), String(entry[1]), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 15, Color.WHITE)
			AttrIcons.draw_icon(self, String(entry[2]), Vector2(box.get_center().x - 22.0, box.end.y - 14.0), 7.0, now)
			draw_string(font, Vector2(box.get_center().x - 12.0, box.end.y - 8.0), String(entry[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, colour.lightened(0.25))
	elif mode == "upgrade":
		var list: Array = StartUpgrades.of(chosen_ship)
		for i in list.size():
			var box: Rect2 = _cells[i][0]
			var on := String(list[i].id) == _upgrade
			draw_rect(box, Color(0.05, 0.1, 0.17, 0.95) if not on else Color(0.1, 0.32, 0.45, 0.98))
			draw_rect(box, Color(0.33, 0.9, 1.0, 1.0 if on else 0.45), false, 3.0 if on else 1.5)
			draw_string(font, Vector2(box.position.x, box.position.y + 24.0), String(list[i].name), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 17, Color(1.0, 0.85, 0.4) if on else Color.WHITE)
			draw_multiline_string(Fonts.ui(), Vector2(box.position.x + 6.0, box.position.y + 46.0), String(list[i].desc), HORIZONTAL_ALIGNMENT_CENTER, box.size.x - 12.0, 13, 5, Color(0.82, 0.88, 0.96))
	else:
		draw_string(font, Vector2(0, 30), "ALT로 특전 창을 열고 1 / 2로 고르세요", HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color(1.0, 0.82, 0.36))
		draw_string(Fonts.ui(), Vector2(0, 58), "게이지는 여기서 늘 가득 찹니다 · 고른 특전은 바로 적용됩니다", HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color(0.75, 0.82, 0.92))
