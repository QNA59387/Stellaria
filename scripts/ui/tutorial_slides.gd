extends Control
## The game guide (user request 2026-10-29): shown when 게임 시작 is pressed, before the ship choice. One topic a page -- a picture on
## the left, a title and a few short lines on the right, the keys drawn as key caps. ←/→ (or A/D) and the buttons turn the pages,
## ENTER/SPACE goes on, ESC or 건너뛰기 skips straight to the ship choice. Every line here is checked against the game's own rules.

signal finished

const Fonts = preload("res://scripts/ui/fonts.gd")
const FONT_TITLE := preload("res://assets/fonts/BlackHanSans-Regular.ttf")
const SHIP := preload("res://assets/ships/ship_orion.png")
const PANEL := Vector2(1120, 600)
const ART := Vector2(400, 420)
const CYAN := Color(0.33, 0.9, 1.0)
const GOLD := Color(1.0, 0.82, 0.36)
const RED := Color(1.0, 0.32, 0.36)
const TEXT := Color(0.9, 0.94, 1.0)
const DIM := Color(0.62, 0.68, 0.78)

## [title, art, keys, lines]. In a line, [[...]] marks a highlighted word.
const PAGES := [
	["이동과 사격", "move", ["W", "A", "S", "D", "마우스 클릭"], [
		"[[WASD]] 또는 방향키로 움직입니다. 마우스로 클릭한 곳으로도 이동합니다.",
		"사격은 [[자동]]입니다. 조준된 운석을 알아서 쏩니다.",
		"부순 운석이 떨어뜨린 [[구슬]]을 모으면 레벨이 오릅니다."]],
	["카드", "cards", ["1", "2", "3"], [
		"레벨이 오를 때마다 카드 [[3장]] 중 1장을 고릅니다. 숫자 키나 클릭으로 고릅니다.",
		"[[60초]] 안에 고르지 않으면 자동으로 골라집니다. 마지막 10초에는 경고가 울립니다.",
		"카드의 [[밑줄 친 단어]]에 마우스를 올리면 자세한 설명이 나옵니다."]],
	["속성", "attribute", ["E"], [
		"[[E]]로 속성을 고릅니다. 고른 속성의 카드가 [[가장 자주]] 나옵니다.",
		"기체마다 기본 속성이 있습니다. 원하는 빌드에 맞춰 바꾸세요."]],
	["기본 업그레이드", "upgrade", [], [
		"출격 직전에 기체마다 준비된 [[기본 업그레이드 3개]] 중 하나를 고릅니다.",
		"고른 업그레이드는 [[그 판에만]] 적용됩니다. 판마다 새로 고를 수 있습니다."]],
	["특전", "perk", ["ALT", "F"], [
		"특전 게이지가 [[100%]]가 되면 [[ALT]]로 특전 2개 중 하나를 고릅니다. 한 판에 3번까지입니다.",
		"특전을 고르는 동안에도 [[게임은 계속]]됩니다. 안전할 때 고르세요.",
		"[[F]]로 특전 창을 접고 펼 수 있습니다."]],
	["궁극기", "ult", ["SPACE"], [
		"궁극기 게이지가 가득 차면 [[SPACE]]로 사용합니다.",
		"효과는 [[기체마다 다릅니다]]. 기체 선택 화면에서 확인할 수 있습니다."]],
	["대시", "dash", ["Q"], [
		"[[Q]]로 짧게 돌진합니다. 이동 키 방향으로, 키를 안 누르면 마우스 쪽으로 나갑니다.",
		"대시하는 동안은 [[무적]]입니다. 위험한 공격을 지나칠 때 쓰세요."]],
	["보호막과 체력", "shield", [], [
		"공격을 맞으면 [[보호막]]이 먼저 깎이고, 보호막이 없을 때 [[체력]]이 줄어듭니다.",
		"보호막이 조금이라도 남아 있으면 [[아무리 큰 피해도 한 번은 전부]] 막아 줍니다.",
		"깨진 보호막은 잠시 뒤 다시 차오릅니다. 체력이 [[0]]이 되면 격추됩니다."]],
	["보호막을 뚫는 공격", "pierce", [], [
		"[[절단자]]의 돌진과 [[감염된 저격 운석]]의 탄은 보호막을 무시하고 [[즉시 격추]]시킵니다.",
		"붉은 [[경고선]]이 보이면 옆으로 피하거나, 대시의 무적으로 넘기세요."]],
	["보스", "boss", [], [
		"[[2분]]이 지나면 중간 보스가 나타납니다. 위쪽 체력 바를 보며 싸우세요.",
		"중간 보스를 쓰러뜨리고 2분 뒤 [[최종 보스]]가 나타납니다.",
		"최종 보스를 쓰러뜨린 뒤에는 [[절단자]]가 점점 빠르게 몰려옵니다."]],
	["도감과 메뉴", "menu", ["H", "O", "ESC", "P"], [
		"[[H]] 운석 도감 · [[O]] 카드 뽑기 확률",
		"[[ESC]] 메뉴: 현재 스탯, 보유 강화, 화면·소리 설정",
		"[[P]] 일시 정지. ESC 메뉴의 일시 정지 버튼으로도 멈출 수 있습니다."]],
]

var page := 0
var _time := 0.0
var _buttons: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_buttons.prev = _make_button("이전", func() -> void: turn(-1))
	_buttons.next = _make_button("다음", func() -> void: turn(1))
	_buttons.skip = _make_button("건너뛰기 · ESC", close)
	_layout()
	grab_focus()

func _make_button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", Fonts.button())
	b.add_theme_font_size_override("font_size", 20)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	add_child(b)
	return b

func _panel_rect() -> Rect2:
	return Rect2((size - PANEL) * 0.5, PANEL)

func _layout() -> void:
	var r := _panel_rect()
	var y := r.end.y - 66.0
	_buttons.prev.position = Vector2(r.position.x + 440.0, y); _buttons.prev.size = Vector2(140, 46)
	_buttons.next.position = Vector2(r.end.x - 196.0, y); _buttons.next.size = Vector2(170, 46)
	_buttons.skip.position = Vector2(r.position.x + 26.0, y); _buttons.skip.size = Vector2(190, 46)
	_buttons.prev.disabled = page == 0
	_buttons.next.text = "출격 준비 ▶" if page == PAGES.size() - 1 else "다음 ▶"

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and not _buttons.is_empty(): _layout()

func turn(step: int) -> void:
	if page + step >= PAGES.size():
		close()
		return
	page = clampi(page + step, 0, PAGES.size() - 1)
	_time = 0.0
	_layout()
	queue_redraw()

func close() -> void:
	finished.emit()
	queue_free()

func _gui_input(event: InputEvent) -> void:
	_key(event)

func _unhandled_input(event: InputEvent) -> void:
	_key(event)

func _key(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo: return
	var key: int = (event as InputEventKey).physical_keycode
	if key in [KEY_ESCAPE]: close()
	elif key in [KEY_RIGHT, KEY_D, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]: turn(1)
	elif key in [KEY_LEFT, KEY_A, KEY_BACKSPACE]: turn(-1)
	else: return
	get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	_time += dt
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.05, 0.86))
	var r := _panel_rect()
	draw_rect(r, Color(0.03, 0.06, 0.11, 0.97))
	draw_rect(r, Color(CYAN, 0.55), false, 2.0)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 4)), Color(CYAN, 0.9))
	var entry: Array = PAGES[page]
	# Header: the guide's name and the page count.
	draw_string(Fonts.ui_bold(), r.position + Vector2(30, 44), "게임 안내", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(CYAN, 0.9))
	draw_string(Fonts.number(), r.position + Vector2(r.size.x - 130, 44), "%d / %d" % [page + 1, PAGES.size()], HORIZONTAL_ALIGNMENT_RIGHT, 100, 18, DIM)
	# The picture.
	var art := Rect2(r.position + Vector2(30, 70), ART)
	draw_rect(art, Color(0.0, 0.0, 0.0, 0.35))
	draw_rect(art, Color(CYAN, 0.25), false, 1.0)
	_draw_art(String(entry[1]), art)
	# Title, keys, lines.
	var x := art.end.x + 40.0
	var width := r.end.x - x - 34.0
	draw_string(FONT_TITLE, Vector2(x, r.position.y + 118), String(entry[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color.WHITE)
	var keys: Array = entry[2]
	var kx := x
	var ky := r.position.y + 146.0
	for k: String in keys:
		kx += _key_cap(Vector2(kx, ky), k) + 10.0
	var y := ky + (78.0 if not keys.is_empty() else 20.0)
	for line: String in entry[3]:
		y = _rich_line(line, Vector2(x, y), width) + 18.0
	# Page dots.
	var dots_x := r.position.x + r.size.x * 0.5 - float(PAGES.size()) * 9.0 + 120.0
	for i in PAGES.size():
		draw_circle(Vector2(dots_x + float(i) * 18.0, r.end.y - 84.0), 4.5 if i == page else 3.0, CYAN if i == page else Color(DIM, 0.5))

## A key cap; returns its width.
func _key_cap(at: Vector2, label: String) -> float:
	var font := Fonts.ui_bold()
	var w := maxf(44.0, font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 26.0)
	var cap := Rect2(at, Vector2(w, 44))
	draw_rect(Rect2(cap.position + Vector2(0, 4), cap.size), Color(0.0, 0.0, 0.0, 0.6))
	draw_rect(cap, Color(0.12, 0.17, 0.26))
	draw_rect(cap, Color(CYAN, 0.8), false, 1.5)
	draw_string(font, cap.position + Vector2(0, 30), label, HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color.WHITE)
	return w

## One guide line, wrapped at spaces, with the [[marked]] parts (only those, not a particle after them) in gold; returns the y under it.
func _rich_line(line: String, at: Vector2, width: float) -> float:
	var font := Fonts.ui()
	var size_px := 23
	var height := 34.0
	# Pieces: [text, gold, glued to the piece before (no space between)].
	var pieces: Array = []
	var gold := false
	var glued := false
	for chunk: String in line.replace("]]", "[[").split("[["):
		var words := chunk.split(" ")
		for k in words.size():
			if words[k] != "": pieces.append([words[k], gold, glued and k == 0])
		glued = not chunk.ends_with(" ") and chunk != ""
		gold = not gold
	draw_circle(at + Vector2(-14, height * 0.5 + 4), 3.5, Color(CYAN, 0.9))
	var pos := at
	var space := font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	for k in pieces.size():
		var piece: Array = pieces[k]
		var text: String = piece[0]
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
		if k > 0 and not bool(piece[2]): pos.x += space
		if not bool(piece[2]) and pos.x + w > at.x + width and pos.x > at.x + space:
			pos = Vector2(at.x, pos.y + height)
		draw_string(font, pos + Vector2(0, 26), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, GOLD if bool(piece[1]) else TEXT)
		pos.x += w
	return pos.y + height

# --- Pictures: simple animated sketches in the game's neon look.

func _draw_art(kind: String, box: Rect2) -> void:
	var c := box.get_center()
	var t := _time
	match kind:
		"move":
			var at := c + Vector2(sin(t * 1.3) * 60.0, cos(t * 0.9) * 30.0)
			for k in 4:
				var dir := Vector2.from_angle(float(k) * PI * 0.5)
				_arrow(c + dir * 120.0, dir, Color(CYAN, 0.5))
			_ship(at, 0.0)
			for i in 3:
				var rock := c + Vector2(-120 + 120 * i, -150)
				_rock(rock, 22.0, Color(0.75, 0.55, 1.0))
				var shot := at.lerp(rock, fposmod(t * 1.5 + float(i) * 0.33, 1.0))
				draw_line(shot, shot + (rock - at).normalized() * 14.0, Color(0.6, 1.0, 1.0), 3.0)
			for i in 5:
				draw_circle(c + Vector2(-140 + 70 * i, 150 + sin(t * 3.0 + i) * 6.0), 6.0, Color(0.45, 1.0, 0.6))
		"cards":
			for i in 3:
				var lift := 18.0 if int(t * 0.8) % 3 == i else 0.0
				var card := Rect2(c + Vector2(-120 + 120 * i - 50, -90 - lift), Vector2(100, 150))
				draw_rect(card, Color(0.07, 0.11, 0.2))
				draw_rect(card, (GOLD if lift > 0.0 else Color(CYAN, 0.7)), false, 2.0)
				draw_string(Fonts.number(), card.position + Vector2(0, 40), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, card.size.x, 30, Color.WHITE)
				draw_line(card.position + Vector2(18, 90), card.position + Vector2(82, 90), Color(TEXT, 0.6), 2.0)
				draw_line(card.position + Vector2(18, 108), card.position + Vector2(70, 108), Color(TEXT, 0.4), 2.0)
			var left: float = 60.0 - fposmod(t * 6.0, 60.0)
			draw_string(Fonts.number(), c + Vector2(-100, 140), "%02d" % int(left), HORIZONTAL_ALIGNMENT_CENTER, 200, 34, RED if left <= 10.0 else Color.WHITE)
		"attribute":
			var colours := [Color(1.0, 0.45, 0.2), Color(0.45, 0.8, 1.0), Color(1.0, 0.9, 0.3), Color(0.5, 1.0, 0.55), Color(0.85, 0.5, 1.0), Color(1.0, 0.4, 0.6)]
			for i in colours.size():
				var a := float(i) * TAU / float(colours.size()) - PI * 0.5 + t * 0.4
				var p := c + Vector2.from_angle(a) * 120.0
				var chosen := i == int(t * 0.7) % colours.size()
				_hexagon(p, 40.0 if chosen else 30.0, colours[i], chosen)
			_hexagon(c, 50.0, CYAN, true)
			draw_string(FONT_TITLE, c + Vector2(-60, 16), "E", HORIZONTAL_ALIGNMENT_CENTER, 120, 44, Color.WHITE)
		"upgrade":
			for i in 3:
				var picked := int(t * 0.7) % 3 == i
				var card := Rect2(c + Vector2(-160, -150 + 105 * i), Vector2(320, 86))
				draw_rect(card, Color(0.07, 0.1, 0.18))
				draw_rect(card, GOLD if picked else Color(CYAN, 0.5), false, 2.5 if picked else 1.5)
				draw_texture_rect(SHIP, Rect2(card.position + Vector2(14, 13), Vector2(60, 60)), false, Color(1, 1, 1, 0.9))
				draw_line(card.position + Vector2(96, 32), card.position + Vector2(280, 32), Color(TEXT, 0.7), 3.0)
				draw_line(card.position + Vector2(96, 56), card.position + Vector2(240, 56), Color(TEXT, 0.4), 2.0)
		"perk":
			var fill := fposmod(t * 0.35, 1.2)
			var bar := Rect2(c + Vector2(-150, 130), Vector2(300, 18))
			draw_rect(bar, Color(0.1, 0.12, 0.2))
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * minf(1.0, fill), bar.size.y)), Color(0.6, 0.45, 1.0))
			if fill >= 1.0:
				for i in 2:
					var card := Rect2(c + Vector2(-140 + 150 * i, -150), Vector2(130, 220))
					draw_rect(card, Color(0.09, 0.07, 0.2))
					draw_rect(card, Color(0.7, 0.55, 1.0), false, 2.0)
					_hexagon(card.get_center() + Vector2(0, -30), 34.0, Color(0.7, 0.55, 1.0), true)
					draw_string(Fonts.number(), card.position + Vector2(0, 200), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, card.size.x, 24, Color.WHITE)
			else:
				draw_string(Fonts.ui_bold(), c + Vector2(-150, -10), "특전 게이지", HORIZONTAL_ALIGNMENT_CENTER, 300, 26, Color(0.75, 0.65, 1.0))
		"ult":
			var charge := fposmod(t * 0.4, 1.3)
			var ring := minf(1.0, charge)
			draw_arc(c, 110.0, -PI * 0.5, -PI * 0.5 + TAU * ring, 64, GOLD if ring >= 1.0 else CYAN, 12.0, true)
			_ship(c, 0.0)
			if charge > 1.0:
				var burst := (charge - 1.0) / 0.3
				draw_arc(c, 110.0 + 120.0 * burst, 0, TAU, 64, Color(GOLD, 1.0 - burst), 6.0, true)
		"dash":
			var p := fposmod(t * 0.8, 1.0)
			var from := c + Vector2(-140, 60)
			var to := c + Vector2(140, -60)
			var at := from.lerp(to, smoothstep(0.2, 0.45, p))
			draw_line(from, at, Color(CYAN, 0.5), 18.0)
			for k in 3: draw_line(from + Vector2(0, -20 + 20 * k), at + Vector2(0, -20 + 20 * k), Color(1, 1, 1, 0.25), 2.0)
			_ship(at, 0.0)
			if p > 0.2 and p < 0.45: draw_string(Fonts.ui_bold(), at + Vector2(-60, -60), "무적", HORIZONTAL_ALIGNMENT_CENTER, 120, 26, GOLD)
			draw_line(c + Vector2(-40, -160), c + Vector2(-40, 160), Color(RED, 0.5), 10.0)
		"shield":
			var hit := fposmod(t * 0.5, 1.0)
			var bullet := c + Vector2(-190 + 140 * minf(1.0, hit * 2.0), 0)
			_ship(c, 0.0)
			var up := hit < 0.5
			draw_circle(c, 80.0, Color(CYAN, 0.10 if up else 0.04))
			draw_arc(c, 80.0, 0, TAU, 64, Color(CYAN, 0.9 if up else 0.25), 4.0, true)
			if hit < 0.5:
				draw_circle(bullet, 18.0, RED)
				draw_string(Fonts.number(), bullet + Vector2(-60, -30), "9999", HORIZONTAL_ALIGNMENT_CENTER, 120, 22, RED)
			else:
				draw_string(Fonts.ui_bold(), c + Vector2(-110, 130), "한 번은 전부 막음", HORIZONTAL_ALIGNMENT_CENTER, 220, 24, CYAN)
		"pierce":
			var p := fposmod(t * 0.6, 1.0)
			draw_rect(Rect2(c + Vector2(-200, -26), Vector2(400, 52)), Color(RED, 0.18 + 0.12 * sin(t * 12.0)))
			draw_line(c + Vector2(-200, 0), c + Vector2(200, 0), Color(RED, 0.9), 2.0)
			var head := c + Vector2(-200 + 400 * p, 0)
			draw_colored_polygon(PackedVector2Array([head + Vector2(30, 0), head + Vector2(-20, -24), head + Vector2(-10, 0), head + Vector2(-20, 24)]), Color(1.0, 0.45, 0.3))
			_ship(c + Vector2(0, 100), 0.0)
			draw_arc(c + Vector2(0, 100), 70.0, 0, TAU, 48, Color(CYAN, 0.5), 3.0, true)
			draw_string(Fonts.ui_bold(), c + Vector2(-120, -60), "보호막 무시 · 즉시 격추", HORIZONTAL_ALIGNMENT_CENTER, 240, 24, RED)
		"boss":
			var bar := Rect2(c + Vector2(-170, -170), Vector2(340, 16))
			draw_rect(bar, Color(0.15, 0.04, 0.06))
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * (0.55 + 0.4 * cos(t * 0.5)), bar.size.y)), RED)
			for k in 12:
				var a := float(k) * TAU / 12.0 + t * 0.3
				draw_line(c + Vector2.from_angle(a) * 50.0, c + Vector2.from_angle(a) * 110.0, Color(1.0, 0.3, 0.45, 0.8), 5.0)
			draw_circle(c, 52.0, Color(0.35, 0.05, 0.2))
			draw_circle(c, 30.0, Color(1.0, 0.35, 0.7))
			draw_circle(c, 10.0, Color(0.1, 0.0, 0.05))
		"menu":
			var rows := [["H", "운석 도감"], ["O", "뽑기 확률"], ["ESC", "메뉴"], ["P", "일시 정지"]]
			for i in rows.size():
				var y := c.y - 150.0 + 82.0 * float(i)
				var w := _key_cap(Vector2(c.x - 150.0, y), rows[i][0])
				draw_string(Fonts.ui_bold(), Vector2(c.x - 150.0 + w + 20.0, y + 31.0), rows[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, TEXT)

func _ship(at: Vector2, angle: float) -> void:
	var s := Vector2(70, 70)
	draw_set_transform(at, angle, Vector2.ONE)
	draw_texture_rect(SHIP, Rect2(-s * 0.5, s), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _rock(at: Vector2, r: float, colour: Color) -> void:
	var pts := PackedVector2Array()
	for i in 7: pts.append(at + Vector2.from_angle(float(i) * TAU / 7.0 + _time * 0.6) * r * (0.85 + 0.15 * sin(float(i) * 2.3)))
	draw_colored_polygon(pts, colour.darkened(0.4))
	pts.append(pts[0])
	draw_polyline(pts, colour, 2.0)

func _hexagon(at: Vector2, r: float, colour: Color, lit: bool) -> void:
	var pts := PackedVector2Array()
	for i in 7: pts.append(at + Vector2.from_angle(float(i) * TAU / 6.0 - PI * 0.5) * r)
	draw_colored_polygon(pts.slice(0, 6), Color(colour, 0.35 if lit else 0.12))
	draw_polyline(pts, colour if lit else Color(colour, 0.5), 3.0 if lit else 1.5)

func _arrow(at: Vector2, dir: Vector2, colour: Color) -> void:
	var side := dir.orthogonal()
	draw_colored_polygon(PackedVector2Array([at + dir * 18.0, at - dir * 10.0 + side * 14.0, at - dir * 10.0 - side * 14.0]), colour)
