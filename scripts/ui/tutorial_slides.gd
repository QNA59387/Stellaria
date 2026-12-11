extends Control
## The game guide (user request 2026-10-29): shown when 게임 시작 is pressed, before the ship choice. One topic a page -- a picture on
## the left, a title and a few short lines on the right, the keys drawn as key caps. ←/→ (or A/D) and the buttons turn the pages,
## ENTER/SPACE goes on, ESC or 건너뛰기 skips straight to the ship choice. Every line here is checked against the game's own rules.

signal finished
## The last page's button: 출격 준비 before the first run, 메뉴로 when the menu's 게임 안내 opened it.
var last_label := "출격 준비  ▶"

const Fonts = preload("res://scripts/ui/fonts.gd")
const FONT_TITLE := preload("res://assets/fonts/BlackHanSans-Regular.ttf")
const GuideStage = preload("res://scripts/ui/guide_stage.gd")
const ControlsSettings = preload("res://scripts/ui/controls_settings.gd")
const PanelView = preload("res://scripts/ui/panel_view.gd")
const Info = preload("res://scripts/ui/info_panel.gd")
const RunState = preload("res://scripts/core/run_state.gd")
const PANEL := Vector2(1210, 650)
const SPECIAL_SCALE := 0.64
const SHOT_CROPS := {"cards": Rect2(240, 90, 800, 520), "perk": Rect2(270, 140, 740, 460), "upgrade": Rect2(100, 140, 1080, 340),
	"boss": Rect2(280, 30, 720, 660), "codex": Rect2(200, 60, 990, 640), "esc": Rect2(150, 80, 980, 620), "special": Rect2(200, 100, 880, 520)}
const ART := Vector2(600, 450)
const CYAN := Color(0.33, 0.9, 1.0)
const GOLD := Color(1.0, 0.82, 0.36)
const RED := Color(1.0, 0.32, 0.36)
const TEXT := Color(0.9, 0.94, 1.0)
const DIM := Color(0.62, 0.68, 0.78)

## [title, art, keys, lines, practice]. art is "live:<scene>" (the real game, GuideStage), "shot:<name>" (a screenshot of the game's
## own screen, assets/guide/) or "keys" (every key). In keys and lines {action} becomes that action's key as bound now, [[...]] is gold
## and <<RRGGBB:...>> is that colour. practice (optional): [what to do, what shows once it is done] -- the player tries it on the page.
## 2026-10-29 rewrite (user): the game's own pictures, attributes are the ship's, the game stops while a perk is chosen, a dash is not
## invincible, 사망 instead of 격추, no enemy spoilers, 조작 키 second, practice for the ultimate and the dash, the boss unseen.
const PAGES := [
	["이동과 사격", "live:move", ["{move_up}", "{move_left}", "{move_down}", "{move_right}", "↑←↓→", "좌클릭"], [
		"[[{move_up}{move_left}{move_down}{move_right}]] 또는 방향키로 움직입니다.\n[[좌클릭]]한 곳으로도 이동합니다.",
		"사격은 [[자동]]입니다.\n기본은 [[마우스 기준]](조준점에서 가까운 적)입니다.\n[[ESC → 조작 탭]]에서 [[기체 기준]](기체에서 가까운 적)으로 바꿀 수 있습니다.",
		"부순 운석이 떨어뜨린 [[경험치 구슬]]을 모으면\n레벨이 오릅니다."]],
	["조작", "keys", [], [
		"키 변경: [[ESC → 조작 탭]] 또는 오른쪽 [[키 설정하기]]",
		"[[조준 기준]](마우스·기체)과 [[자동 발사]] 켜기·끄기도 여기서 정합니다.",
		"자동 발사를 끄면 [[좌클릭]]을 누르는 동안 쏩니다.\n[[에임 보정]]은 조준점 근처의 적을 초록 윤곽선으로 잡아 주며, [[마우스 감도]]로 그 범위를 정합니다."]],
	["카드", "level_draw", ["{select_card_1}", "{select_card_2}", "{select_card_3}"], [
		"레벨이 오를 때마다 카드 [[3장]] 중 1장을 고릅니다. 카드를 눌러 [[뒤집고]], 숫자 키나 클릭으로 고릅니다.",
		"[[60초]] 안에 고르지 않으면 자동으로 골라집니다. 마지막 10초에는 경고가 울립니다.",
		"카드의 [[밑줄 친 단어]]에 마우스를 올리면 자세한 설명이 나옵니다."]],
	["속성", "zone:attribute", ["{attribute}"], [
		"속성은 [[기체마다 정해져]] 있습니다.\n고른 기체의 속성 카드가 [[가장 자주]] 나옵니다.",
		"[[{attribute}]]로 속성 창을 열면 속성별 카드 확률을 볼 수 있습니다.",
		"위에서 기체를 [[눌러 고르고]], 아래에서 움직이며 더미를 쏴 보세요."]],
	["기본 업그레이드", "zone:upgrade", [], [
		"기체를 고르고 [[출격]]을 누르면, 기체마다 준비된 [[시작 업그레이드 3개]] 중 하나를 고릅니다.",
		"고른 업그레이드는 [[그 판에만]] 적용됩니다. 판마다 새로 고를 수 있습니다.",
		"위의 업그레이드를 [[눌러]] 속성에서 고른 기체로 더미에 시험해 보세요."]],
	["특전", "zone:perk", ["{perk_select}", "{perk_panel}"], [
		"특전 게이지가 [[100%]]가 되면 [[{perk_select}]]로 특전 2개 중 하나를 고릅니다. 한 판에 3번까지입니다.",
		"특전을 고르는 동안에는 [[게임이 멈춥니다]].",
		"[[{perk_panel}]]로 고른 특전과 그 [[설명]]을 볼 수 있습니다."]],
	["궁극기", "live:ult", ["{ultimate}"], [
		"궁극기 게이지가 가득 차면 [[{ultimate}]]로 사용합니다. 효과는 [[기체마다 다릅니다]].",
		"지금 기체는 [[오리온]]입니다.\n오리온의 궁극기는 [[5초 전 위치]]로 되돌아갑니다.\n왼쪽 화면에서 움직이다가 게이지가 가득 차면 써 보세요."],
		["게이지가 차면 {ultimate}로 궁극기를 써 보세요", "궁극기 사용 성공!"]],
	["보호막과 체력", "live:shield", [], [
		"공격을 맞으면 [[보호막]]이 먼저 깎이고, 보호막이 없을 때 [[체력]]이 줄어듭니다.",
		"보호막이 조금이라도 남아 있으면 [[아무리 큰 피해도 한 번은 전부]] 막아 줍니다.",
		"깨진 보호막은 잠시 뒤 다시 차오릅니다. 체력이 [[0]]이 되면 사망합니다."]],
	["대시", "live:dash", ["{dash}"], [
		"[[{dash}]]로 짧게 돌진합니다. 이동 키 방향으로 나갑니다.",
		"대시는 [[무적이 아닙니다]]. 공격 위를 지나가면 그대로 맞아 보호막이 깨집니다. 특전 [[섬광 대쉬]]를 고르면 대시 중 무적이 됩니다.",
		"가운데 레이저는 닿으면 [[999]] 피해입니다. [[{move_up}]]를 누른 채 [[{dash}]]로 건너면 보호막이 한 번 막아 줍니다."],
		["{move_up}를 누른 채 {dash}로 레이저를 건너 보세요", "레이저 돌파 성공!"]],
	["보스", "live:boss", [], [
		"[[2분]]이 지나면 중간 보스가 나타납니다. 위쪽 체력 바를 보며 싸우세요.",
		"중간 보스를 쓰러뜨리고 2분 뒤 [[최종 보스]]가 나타납니다. 어떤 모습인지는 직접 만나 보세요."]],
	["스페셜 카드", "special_draw", [], [
		"판 전체를 바꾸는 [[강력한 효과]]입니다. [[보스를 처치]]하면 나옵니다.",
		"한 번에 [[3번]] 고르며, 고르는 [[시간 제한은 없습니다]].",
		"카드는 최대 [[3레벨]]로 나뉘며, [[1레벨]]뿐인 카드도 있습니다.",
		"[[우클릭]]으로 다음 레벨 능력을 확인합니다.\n미리보기 중에 [[좌클릭]]하면 원래 단계로 돌아갑니다.",
		"왼쪽 카드를 직접 뒤집고 골라 보세요."],
		["우클릭 다음 레벨 보기 · 좌클릭 선택"]],
	["도감과 일시 정지", "tutorial_codex", ["{help}", "{light_pause}", "{pause_codex}"], [
		"[[{help}]] 운석 도감에는 [[이번 판에 만난 운석]]만 나옵니다. 아직 못 본 운석은 ???입니다.",
		"[[{light_pause}]] 일시 정지는 싸우는 도중에 [[잠깐 멈추고]] 카드나 운석 설명을 천천히 읽을 때 쓰는 도구입니다.",
		"아래에서 [[운석]]과 [[카드]] 도감을 직접 눌러 보고, 검색·필터·스크롤도 시험해 보세요."]],
]

var page := 0
var _buttons: Dictionary = {}
var _stage: Control
var _field: Control # the card page's free-flight field under the cards
var _shots: Dictionary = {}
var _controls: Control # the key settings opened from the 조작 키 page
var _prompt: Control # the practice line, above the live scene
var _gauge: Control # the run's own ultimate gauge on the ultimate page
var _tutorial_panel: RefCounted # isolated state; it never reads or saves a live run

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_buttons.prev = _make_button("◀  이전", func() -> void: turn(-1))
	_buttons.next = _make_button("다음  ▶", func() -> void: turn(1), true)
	_buttons.skip = _make_button("건너뛰기 · ESC", ask_skip, false, true)
	_buttons.keys = _make_button("키 설정하기", open_controls)
	_show_page()
	grab_focus()

func _make_button(text: String, action: Callable, main := false, quiet := false) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", Fonts.button())
	b.add_theme_font_size_override("font_size", 20)
	b.focus_mode = Control.FOCUS_NONE
	var edge: Color = DIM if quiet else CYAN
	var fill := Color(0.10, 0.42, 0.55) if main else Color(0.05, 0.09, 0.15)
	b.add_theme_stylebox_override("normal", _plate(fill, Color(edge, 0.75)))
	b.add_theme_stylebox_override("hover", _plate(fill.lightened(0.15), Color.WHITE))
	b.add_theme_stylebox_override("pressed", _plate(fill.darkened(0.2), edge))
	b.add_theme_stylebox_override("disabled", _plate(Color(0.04, 0.06, 0.1), Color(DIM, 0.25)))
	b.add_theme_color_override("font_color", Color.WHITE if not quiet else Color(0.8, 0.85, 0.92))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(DIM, 0.4))
	b.pressed.connect(action)
	add_child(b)
	return b

## A button plate: dark fill, a bevelled border, a brighter line along the top.
func _plate(fill: Color, edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(2)
	box.border_width_top = 3
	box.set_corner_radius_all(4)
	box.corner_detail = 2
	box.shadow_color = Color(edge, 0.25)
	box.shadow_size = 6
	box.set_content_margin_all(8)
	return box

func _panel_rect() -> Rect2:
	return Rect2((size - PANEL) * 0.5, PANEL)

func _art_rect() -> Rect2:
	return Rect2(_panel_rect().position + Vector2(28, 66), ART)

func _layout() -> void:
	var r := _panel_rect()
	var y := r.end.y - 66.0
	var w := 210.0
	_buttons.prev.position = Vector2(r.position.x + 28.0, y); _buttons.prev.size = Vector2(w, 48)
	_buttons.next.position = Vector2(r.end.x - 28.0 - w, y); _buttons.next.size = Vector2(w, 48)
	_buttons.skip.position = Vector2(r.get_center().x - w * 0.5, y); _buttons.skip.size = Vector2(w, 48)
	_buttons.keys.position = Vector2(_art_rect().end.x + 36.0, r.end.y - 150.0); _buttons.keys.size = Vector2(220, 50)
	_buttons.keys.visible = String(PAGES[page][1]) == "keys"
	_buttons.prev.disabled = page == 0
	_buttons.next.text = last_label if page == PAGES.size() - 1 else "다음  ▶"
	if _stage != null:
		_stage.position = _art_rect().position
		_stage.size = ART / _stage.scale.x
	if _field != null:
		_field.position = _art_rect().position
		# The cards sit in the upper part of the picture over the field.
		_stage.size = Vector2(ART.x, ART.y * 0.5) / _stage.scale.x

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and not _buttons.is_empty(): _layout()

## Puts up page `page`: its live scene (a staged scene in the real game) when it has one.
func _show_page() -> void:
	if _stage != null:
		_stage.queue_free()
		_stage = null
	if _field != null:
		_field.queue_free()
		_field = null
	var art := String(PAGES[page][1])
	if art.begins_with("live:"):
		_stage = GuideStage.new(art.trim_prefix("live:"), ART)
		add_child(_stage)
		move_child(_stage, 0)
	elif art.begins_with("zone:"):
		# A try-it page: choices over the ship screen's test zone (GuideZone).
		_stage = load("res://scripts/ui/guide_zone.gd").new(art.trim_prefix("zone:"), ART)
		add_child(_stage)
	elif art == "level_draw":
		_stage = load("res://scripts/ui/guide_level_draw.gd").new()
		_stage.scale = Vector2.ONE * 0.74 # the cards fill the picture (2026-10-30 user: no ship here)
		add_child(_stage)
	elif art == "special_draw":
		# A real special draw with the game's own cards, shrunk into the picture.
		_stage = load("res://scripts/ui/guide_special_draw.gd").new()
		_stage.scale = Vector2.ONE * SPECIAL_SCALE
		add_child(_stage)
	elif art == "tutorial_codex":
		_stage = VBoxContainer.new()
		_stage.name = "TutorialCodex"
		_stage.scale = Vector2.ONE * 0.67
		_stage.add_theme_constant_override("separation", 8)
		add_child(_stage)
		_open_tutorial_codex(Info.METEORS)
	if _gauge != null:
		_gauge.queue_free()
		_gauge = null
	if art == "live:ult":
		_gauge = load("res://scripts/ui/ultimate_gauge.gd").new()
		_gauge.position = _art_rect().position + Vector2(16, ART.y - 140)
		add_child(_gauge)
	if _prompt == null:
		_prompt = Control.new()
		_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_prompt.draw.connect(_draw_prompt)
		add_child(_prompt)
	_layout()
	queue_redraw()

## The same PanelView/CodexBook classes as ESC, with a fresh throw-away
## RunState and only the two catalogue tabs.  This makes click/search/filter/
## scroll functional without exposing or changing an in-progress run.
func _open_tutorial_codex(tab: int) -> void:
	if _stage == null: return
	for child in _stage.get_children():
		_stage.remove_child(child)
		child.queue_free()
	var app: Node = get_tree().root.get_node("App")
	var preview_state := RunState.new()
	preview_state.setup(app.source_catalog, 7)
	preview_state.apply_ship("orion")
	var all_seen := {}
	for meteor: Dictionary in app.source_catalog.meteors:
		all_seen[int(meteor.id)] = true
	_tutorial_panel = PanelView.new()
	_tutorial_panel.setup(preview_state, app.source_catalog, all_seen, false)
	_tutorial_panel.set_visible_tabs([Info.METEORS, Info.CARDS])
	_tutorial_panel.tab_selected.connect(func(next_tab: int) -> void: _open_tutorial_codex(next_tab))
	_tutorial_panel.fill(_stage, tab)

func turn(step: int) -> void:
	if _controls != null or _confirm != null: return
	if page + step >= PAGES.size():
		close()
		return
	page = clampi(page + step, 0, PAGES.size() - 1)
	_show_page()

func close() -> void:
	finished.emit()
	queue_free()

## 건너뛰기 asks once more (user 2026-10-29): "정말로 튜토리얼을 그만두겠습니까?" -- 그만두기 / 계속 보기.
var _confirm: Control
func ask_skip() -> void:
	if _confirm != null or _controls != null: return
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var box := Panel.new()
	box.size = Vector2(520, 220)
	box.position = (size - box.size) * 0.5
	box.add_theme_stylebox_override("panel", _plate(Color(0.03, 0.06, 0.11, 1.0), CYAN))
	shade.add_child(box)
	var question := Label.new()
	question.text = "정말로 튜토리얼을 그만두겠습니까?"
	question.add_theme_font_override("font", Fonts.ui_bold())
	question.add_theme_font_size_override("font_size", 24)
	question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	question.position = Vector2(0, 46)
	question.size = Vector2(box.size.x, 40)
	box.add_child(question)
	var hint := Label.new()
	hint.text = "ENTER 그만두기 · ESC 계속 보기"
	hint.add_theme_font_override("font", Fonts.ui())
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position = Vector2(0, 90)
	hint.size = Vector2(box.size.x, 24)
	box.add_child(hint)
	var stay := _make_button("계속 보기", close_confirm)
	var leave := _make_button("그만두기", close, true)
	for pair: Array in [[stay, 40.0], [leave, box.size.x - 40.0 - 200.0]]:
		var b: Button = pair[0]
		b.reparent(box)
		b.position = Vector2(float(pair[1]), 140.0)
		b.size = Vector2(200, 48)
	_confirm = shade

func close_confirm() -> void:
	if _confirm == null: return
	_confirm.queue_free()
	_confirm = null

## The key settings over the guide (the same panel as the ESC menu's 조작 tab).
func open_controls() -> void:
	if _controls != null: return
	var r := _panel_rect().grow(-10)
	var holder := Panel.new()
	holder.position = r.position
	holder.size = r.size
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.03, 0.06, 0.11, 1.0)
	box.border_color = CYAN
	box.set_border_width_all(2)
	holder.add_theme_stylebox_override("panel", box)
	add_child(holder)
	var settings := ControlsSettings.new(null, r.size - Vector2(60, 120))
	settings.position = Vector2(30, 30)
	holder.add_child(settings)
	var done := Button.new()
	done.text = "닫기"
	done.add_theme_font_override("font", Fonts.button())
	done.add_theme_font_size_override("font_size", 20)
	done.focus_mode = Control.FOCUS_NONE
	done.position = Vector2(r.size.x * 0.5 - 90.0, r.size.y - 70.0)
	done.size = Vector2(180, 48)
	done.pressed.connect(close_controls)
	holder.add_child(done)
	_controls = holder

func close_controls() -> void:
	if _controls == null: return
	_controls.queue_free()
	_controls = null
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	_key(event)

func _unhandled_input(event: InputEvent) -> void:
	_key(event)

func _key(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo: return
	var key: int = (event as InputEventKey).physical_keycode
	if _confirm != null:
		if key == KEY_ESCAPE: close_confirm()
		elif key in [KEY_ENTER, KEY_KP_ENTER]: close()
		else: return
	elif _controls != null:
		if key == KEY_ESCAPE: close_controls()
		else: return
	elif key == KEY_ESCAPE: ask_skip()
	elif key in [KEY_RIGHT, KEY_ENTER, KEY_KP_ENTER]: turn(1) # SPACE and letters stay free for the practice pages
	elif key in [KEY_LEFT, KEY_BACKSPACE]: turn(-1)
	else: return
	get_viewport().set_input_as_handled()

func _process(_dt: float) -> void:
	queue_redraw()
	if _prompt != null: _prompt.queue_redraw()
	if _gauge != null and _stage != null and _stage.state != null:
		_gauge.value = float(_stage.state.ult_charge) / float(_stage.state.Ultimates.MAX)
		_gauge.ship_id = "orion"
		_gauge.ready_to_fire = _stage.state.ult_ready()

## {action} -> that action's first key as bound now.
func _fill(text: String) -> String:
	var app := get_tree().root.get_node("App")
	for entry: Array in app.REBINDABLE:
		var action := String(entry[0])
		if text.contains("{" + action + "}"):
			var keys: Array = app.keys_of(action)
			text = text.replace("{" + action + "}", app.key_name(int(keys[0])) if not keys.is_empty() else "-")
	return text

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.05, 0.86))
	var r := _panel_rect()
	draw_rect(r, Color(0.03, 0.06, 0.11, 0.97))
	draw_rect(r, Color(CYAN, 0.55), false, 2.0)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 4)), Color(CYAN, 0.9))
	var entry: Array = PAGES[page]
	draw_string(Fonts.ui_bold(), r.position + Vector2(30, 44), "게임 안내", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(CYAN, 0.9))
	draw_string(Fonts.number(), r.position + Vector2(r.size.x - 130, 44), "%d / %d" % [page + 1, PAGES.size()], HORIZONTAL_ALIGNMENT_RIGHT, 100, 18, DIM)
	var art := _art_rect()
	draw_rect(art, Color(0.0, 0.0, 0.0, 0.4))
	var kind := String(entry[1])
	if kind.begins_with("shot:"): _draw_shot(kind.trim_prefix("shot:"), art)
	elif kind == "keys": _draw_keys(art)
	elif kind == "attributes": _draw_attributes(art)
	elif kind == "live:boss":
		for k in 6: draw_circle(art.get_center(), 220.0 - 30.0 * float(k), Color(0.45, 0.12, 0.6, 0.06 + 0.03 * float(k)))
		# (? ? ? is drawn by the overlay above the boss: _draw_prompt, 2026-10-29)
	draw_rect(art, Color(CYAN, 0.35), false, 1.5)
	if entry.size() > 4: _draw_practice(entry[4], art)
	var x := art.end.x + 36.0
	var width := r.end.x - x - 30.0
	draw_string(FONT_TITLE, Vector2(x, r.position.y + 112), String(entry[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color.WHITE)
	var keys: Array = entry[2]
	var kx := x
	var ky := r.position.y + 136.0
	for k: String in keys:
		kx += _key_cap(Vector2(kx, ky), _fill(k)) + 8.0
	var y := ky + (70.0 if not keys.is_empty() else 14.0)
	for line: String in entry[3]:
		y = _rich_line(_fill(line), Vector2(x + 14.0, y), width - 14.0) + 14.0
	var dots_x := r.get_center().x - float(PAGES.size() - 1) * 9.0
	for i in PAGES.size():
		draw_circle(Vector2(dots_x + float(i) * 18.0, r.end.y - 86.0), 4.5 if i == page else 3.0, CYAN if i == page else Color(DIM, 0.5))

## A screenshot of the game's own screen, fitted into the picture box.
## The practice line under the live scene, and a success mark once done. Drawn by an overlay above the scene.
func _draw_practice(practice: Array, _box: Rect2) -> void:
	if _prompt != null: _prompt.queue_redraw()

func _draw_prompt() -> void:
	var entry: Array = PAGES[page]
	if String(entry[1]) == "live:boss":
		var box := _art_rect()
		_prompt.draw_string_outline(FONT_TITLE, Vector2(box.position.x, box.end.y - 40.0), "? ? ?", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 46, 8, Color(0.05, 0.0, 0.1, 0.9))
		_prompt.draw_string(FONT_TITLE, Vector2(box.position.x, box.end.y - 40.0), "? ? ?", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 46, Color(0.9, 0.75, 1.0))
	if entry.size() <= 4 or _stage == null: return
	var art := _art_rect()
	var live_hint: Variant = _stage.get("hint")
	var text := _fill(String(live_hint) if live_hint != null else String(entry[4][0]))
	var band := Rect2(Vector2(art.position.x, art.end.y - 48.0), Vector2(art.size.x, 48.0))
	_prompt.draw_rect(band, Color(0.0, 0.0, 0.0, 0.62))
	_prompt.draw_string(Fonts.ui_bold(), band.position + Vector2(0, 32), "▶ " + text, HORIZONTAL_ALIGNMENT_CENTER, band.size.x, 22, GOLD)

func _draw_shot(shot: String, box: Rect2) -> void:
	if not _shots.has(shot):
		var path := "res://assets/guide/%s.png" % shot
		_shots[shot] = load(path) if ResourceLoader.exists(path) else null
	var texture: Texture2D = _shots[shot]
	if texture == null: return
	# The part of the screen that matters, in 1280 x 720 screen units (whole pictures were too small to read).
	var crop: Rect2 = SHOT_CROPS.get(shot, Rect2(Vector2.ZERO, Vector2(1280, 720)))
	var k := texture.get_size().x / 1280.0
	if texture.get_size().x < 1000.0: crop = Rect2(Vector2.ZERO, texture.get_size() / k) # already cut to its window
	var source := Rect2(crop.position * k, crop.size * k)
	var fit := minf(box.size.x / source.size.x, box.size.y / source.size.y)
	var shown := source.size * fit
	draw_texture_rect_region(texture, Rect2(box.get_center() - shown * 0.5, shown), source)

## The six ships with their attributes: each a plate in its attribute's colour with the game's own attribute motif and icon, the ship's
## picture and name; one after another lights up.
const SHIP_ATTRS := [["orion", "오리온", "체력"], ["flare", "플레어", "화염"], ["splitter", "스플리터", "전기"],
	["titan", "타이탄", "방벽"], ["swift", "스위프트", "빙결"], ["piercer", "피어서", "흡수"]]
var _ship_pictures: Dictionary = {}
func _draw_attributes(box: Rect2) -> void:
	var AttrIcons = load("res://scripts/ui/attr_icons.gd")
	var now := Time.get_ticks_msec() * 0.001
	var lit := int(now / 1.2) % SHIP_ATTRS.size()
	var cell := Vector2((box.size.x - 40.0) / 3.0, (box.size.y - 34.0) / 2.0)
	for i in SHIP_ATTRS.size():
		var entry: Array = SHIP_ATTRS[i]
		var colour: Color = AttrIcons.colour_of(String(entry[2]))
		var plate := Rect2(box.position + Vector2(10.0 + float(i % 3) * (cell.x + 10.0), 12.0 + float(i / 3) * (cell.y + 10.0)), cell)
		var on := i == lit
		draw_rect(plate, Color(colour.darkened(0.82), 0.95))
		AttrIcons.draw_motif(self, String(entry[2]), plate.grow(-6.0), now, 0.9 if on else 0.4)
		draw_rect(plate, Color(colour, 1.0 if on else 0.55), false, 3.0 if on else 1.5)
		if not _ship_pictures.has(entry[0]): _ship_pictures[entry[0]] = load("res://assets/ships/ship_%s.png" % entry[0])
		var picture: Texture2D = _ship_pictures[entry[0]]
		var side := minf(cell.x, cell.y) * (0.5 if on else 0.44)
		draw_texture_rect(picture, Rect2(plate.get_center() + Vector2(-side * 0.5, -side * 0.5 - 22.0), Vector2(side, side)), false)
		draw_string(Fonts.ui_bold(), Vector2(plate.position.x, plate.end.y - 44.0), String(entry[1]), HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 18, Color.WHITE)
		var tag_w := 96.0
		var tag := Rect2(Vector2(plate.get_center().x - tag_w * 0.5, plate.end.y - 34.0), Vector2(tag_w, 26.0))
		draw_rect(tag, Color(colour, 0.25 if not on else 0.45))
		AttrIcons.draw_icon(self, String(entry[2]), tag.position + Vector2(16.0, 13.0), 9.0, now)
		draw_string(Fonts.ui_bold(), tag.position + Vector2(26.0, 19.0), String(entry[2]), HORIZONTAL_ALIGNMENT_CENTER, tag_w - 30.0, 17, colour.lightened(0.25))

## Every key, two columns of key cap and name.
func _draw_keys(box: Rect2) -> void:
	var app := get_tree().root.get_node("App")
	var list: Array = app.REBINDABLE
	var per := ceili(float(list.size()) / 2.0)
	for i in list.size():
		var column := i / per
		var row := i % per
		var at := box.position + Vector2(18.0 + 296.0 * float(column), 14.0 + 43.0 * float(row))
		var keys: Array = app.keys_of(String(list[i][0]))
		var names: Array = []
		for code: int in keys: names.append(app.key_name(code))
		var w := _key_cap(at, " / ".join(PackedStringArray(names)) if not names.is_empty() else "-", 15, 34.0)
		draw_string(Fonts.ui(), at + Vector2(w + 10.0, 24.0), String(list[i][1]), HORIZONTAL_ALIGNMENT_LEFT, 280.0 - w - 10.0, 17, TEXT)

## A key cap; returns its width.
func _key_cap(at: Vector2, label: String, size_px: int = 20, height: float = 44.0) -> float:
	var font := Fonts.ui_bold()
	var w := maxf(height, font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x + 24.0)
	var cap := Rect2(at, Vector2(w, height))
	draw_rect(Rect2(cap.position + Vector2(0, 4), cap.size), Color(0.0, 0.0, 0.0, 0.6))
	draw_rect(cap, Color(0.12, 0.17, 0.26))
	draw_rect(cap, Color(CYAN, 0.8), false, 1.5)
	draw_string(font, cap.position + Vector2(0, height * 0.5 + float(size_px) * 0.36), label, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, Color.WHITE)
	return w

## One guide line, wrapped at spaces: [[marked]] parts in gold and <<RRGGBB:...>> parts in that colour (only those, not a particle
## after them); returns the y under it.
func _rich_line(line: String, at: Vector2, width: float) -> float:
	var font := Fonts.ui()
	var size_px := 22
	var height := 32.0
	# Runs of [text, colour]; then pieces [text, colour, glued to the piece before].
	var runs: Array = []
	var rest := line
	while rest != "":
		var gold := rest.find("[[")
		var tint := rest.find("<<")
		var next := mini(gold if gold >= 0 else 99999, tint if tint >= 0 else 99999)
		if next == 99999:
			runs.append([rest, TEXT]); break
		if next > 0: runs.append([rest.substr(0, next), TEXT])
		if next == gold:
			var close := rest.find("]]", next)
			runs.append([rest.substr(next + 2, close - next - 2), GOLD]); rest = rest.substr(close + 2)
		else:
			var close := rest.find(">>", next)
			var inner := rest.substr(next + 2, close - next - 2)
			runs.append([inner.substr(7), Color("#" + inner.substr(0, 6))]); rest = rest.substr(close + 2)
	var pieces: Array = []
	var glued := false
	for run: Array in runs:
		var parts := String(run[0]).split("\n")
		for n in parts.size():
			if n > 0:
				pieces.append(["\n", run[1], false])
				glued = false
			var words := parts[n].split(" ")
			for k in words.size():
				if words[k] != "": pieces.append([words[k], run[1], glued and k == 0])
			glued = not parts[n].ends_with(" ") and parts[n] != ""
	draw_circle(at + Vector2(-14, height * 0.5 + 4), 3.5, Color(CYAN, 0.9))
	var pos := at
	var space := font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	for k in pieces.size():
		var piece: Array = pieces[k]
		var text: String = piece[0]
		if text == "\n":
			pos = Vector2(at.x, pos.y + height)
			continue
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
		if k > 0 and not bool(piece[2]) and pos.x > at.x: pos.x += space
		if not bool(piece[2]) and pos.x + w > at.x + width and pos.x > at.x + space:
			pos = Vector2(at.x, pos.y + height)
		draw_string(font, pos + Vector2(0, 25), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, piece[1])
		pos.x += w
	return pos.y + height
