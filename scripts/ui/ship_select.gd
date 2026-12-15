extends Control
## Ship selection (user request 2026-10-16): the menu's start entry opens this before a run. Left the six ships, centre a preview
## with name and role, right the hexagon chart (six axes, real starting numbers in the tooltips), pros and cons and the start
## cards; below Back and Launch. Every ship is open from the start; the last choice is remembered by App.

signal launched(ship_id: String)
signal closed

const Ships = preload("res://scripts/core/ships.gd")
const ShipKits = preload("res://scripts/core/ship_kits.gd")
const Visuals = preload("res://scripts/ui/visuals.gd")
const HudPlate = preload("res://scripts/ui/hud_plate.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const Nebula = preload("res://scripts/ui/nebula_backdrop.gd")
const PlateButton = preload("res://scripts/ui/menu_button.gd")
const FONT_TITLE := preload("res://assets/fonts/BlackHanSans-Regular.ttf")

const ACCENT := Color("40dfe8")

var catalog: Dictionary = {}
var selected := Ships.DEFAULT
var list_buttons := {}
var launch_button: Button
## The difficulty row left of the buttons (2026-12-11 user): 쉬움 / 보통 / 어려움 / 불가능, the closed ones locked with their condition.
var difficulty_buttons := {}
var back_button: Button
var preview_view: Control
var chart: Control
var name_label: Label
var role_label: Label
var desc_label: Label
var stats_label: Label
var stats_value_label: Label
## The number rows with the hover comparison (scripts/ui/stat_compare.gd) and the averages of all ships.
var stat_rows: Control
var averages: Dictionary = {}
var info_label: Label
var cards_label: Label
var info_rich: RichTextLabel
var test_zone: Control
var upgrade_slots: Control
var tutorial_preview := false
var tutorial_page := 0
var tutorial_hint: Label
var tutorial_next: Button

## Draws the chosen ship large, slowly turning its engines; nothing here touches the run.
class Preview extends Control:
	var ship_style: Dictionary = {}
	var scale_k := 3.3
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(_dt: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var time := Time.get_ticks_msec() * 0.001
		# Held still (the slow up-and-down read as awkward, user report 2026-10-21); only its engines move.
		var centre := size * 0.5 + Vector2(0, 34.0 * scale_k / 3.3)

		draw_set_transform(centre, 0.0, Vector2.ONE * scale_k)
		Visuals.ship(self, Vector2.ZERO, -PI * 0.5, time, false, true, ship_style)
		draw_set_transform(Vector2.ZERO)

## The hexagon: rings at 2/4/6/8/10, one axis per stat, the ship's polygon filled. Hovering an axis shows its numbers.
class Hex extends Control:
	var labels: Array = []
	var scores: Array = []
	var tips: Array = []
	var colour := Color("40dfe8")
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		custom_minimum_size = Vector2(300, 270)
	func set_data(new_labels: Array, new_scores: Array, new_tips: Array, new_colour: Color) -> void:
		labels = new_labels
		scores = new_scores
		tips = new_tips
		colour = new_colour
		queue_redraw()
	func _centre() -> Vector2:
		return size * 0.5 + Vector2(0, 4)
	func _radius() -> float:
		return minf(size.x, size.y) * 0.5 - 40.0
	func _point(index: int, fraction: float) -> Vector2:
		var angle := -PI * 0.5 + float(index) * TAU / 6.0
		return _centre() + Vector2.from_angle(angle) * _radius() * fraction
	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			var best := -1
			var near := 64.0
			for i in labels.size():
				var d := get_local_mouse_position().distance_to(_point(i, 1.0 + 0.16))
				if d < near:
					near = d
					best = i
			tooltip_text = "%s %.1f / 10\n%s" % [labels[best], scores[best], tips[best]] if best >= 0 else ""
	func _draw() -> void:
		if labels.is_empty(): return
		for ring in range(2, 11, 2):
			var line := PackedVector2Array()
			for i in 6: line.append(_point(i, float(ring) / 10.0))
			line.append(line[0])
			draw_polyline(line, Color(0.55, 0.75, 0.95, 0.30 if ring < 10 else 0.6), 1.2, true)
		for i in 6: draw_line(_centre(), _point(i, 1.0), Color(0.55, 0.75, 0.95, 0.30), 1.0, true)
		var shape := PackedVector2Array()
		for i in 6: shape.append(_point(i, clampf(float(scores[i]) / 10.0, 0.0, 1.0)))
		draw_colored_polygon(shape, Color(colour, 0.28))
		shape.append(shape[0])
		draw_polyline(shape, colour, 2.4, true)
		for i in 6:
			draw_circle(_point(i, clampf(float(scores[i]) / 10.0, 0.0, 1.0)), 3.6, colour.lightened(0.4))
			var label_at := _point(i, 1.0 + 0.16)
			var text := "%s %.1f" % [labels[i], scores[i]]
			draw_string(Fonts.ui_bold(), label_at + Vector2(-44, 5), text, HORIZONTAL_ALIGNMENT_CENTER, 88, 15, Color(0.9, 0.95, 1.0))

func setup(source_catalog: Dictionary, current: String, show_tutorial: bool = false) -> void:
	catalog = source_catalog
	selected = Ships.safe_id(current)
	tutorial_preview = show_tutorial
	if get_tree() != null and get_tree().root.has_node("App"): get_tree().root.get_node("App").start_upgrade = "" # a new sortie chooses again
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Fonts.make_theme(20)
	var shade := ColorRect.new()
	shade.color = Color("040a14")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	add_child(Nebula.new())
	var title := Label.new()
	title.text = "기체 선택"
	title.position = Vector2(70, 24)
	title.add_theme_font_override("font", FONT_TITLE)
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(0.93, 0.98, 1.0))
	title.add_theme_color_override("font_outline_color", Color(0.02, 0.2, 0.32, 0.9))
	title.add_theme_constant_override("outline_size", 8)
	add_child(title)
	var rule := ColorRect.new()
	rule.position = Vector2(70, 76)
	rule.size = Vector2(1140, 2)
	rule.color = Color(ACCENT, 0.4)
	add_child(rule)
	# Left: scrollable 2-column ship list (supports 17+ ships cleanly without overlapping bottom controls).
	var list_scroll := ScrollContainer.new()
	list_scroll.position = Vector2(36, 102)
	list_scroll.size = Vector2(318, 438)
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(list_scroll)
	var list := GridContainer.new()
	list.columns = 2
	list.add_theme_constant_override("h_separation", 6)
	list.add_theme_constant_override("v_separation", 5)
	list_scroll.add_child(list)
	for ship: Dictionary in Ships.SHIPS:
		var button: Button = PlateButton.new()
		button.name = "Ship_" + String(ship.id)
		button.text = String(ship.name)
		button.tooltip_text = String(ship.role)
		button.custom_minimum_size = Vector2(146, 44)
		button.toggle_mode = true
		button.colour = ship.style.get("neon", ACCENT)
		button.pressed.connect(_choose.bind(String(ship.id)))
		list.add_child(button)
		list_buttons[ship.id] = button
	# Centre (user sketch 2026-10-22): the preview with name and role on top, the test zone under it.
	var centre_plate := HudPlate.new()
	centre_plate.position = Vector2(366, 100)
	centre_plate.size = Vector2(312, 188)
	centre_plate.cut = 14.0
	add_child(centre_plate)
	preview_view = Preview.new()
	preview_view.position = Vector2(366, 100)
	preview_view.size = Vector2(170, 188)
	preview_view.set("scale_k", 1.9)
	add_child(preview_view)
	name_label = _label(Vector2(530, 150), Vector2(146, 40), 30, Color.WHITE)
	name_label.add_theme_font_override("font", FONT_TITLE)
	role_label = _label(Vector2(530, 196), Vector2(146, 28), 17, ACCENT)
	role_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label = _label(Vector2(0, 0), Vector2(1, 1), 1, Color(0, 0, 0, 0)) # the description moved into the text on the right
	desc_label.visible = false
	var zone_plate := HudPlate.new()
	zone_plate.position = Vector2(366, 298)
	zone_plate.size = Vector2(320, 320)
	zone_plate.cut = 14.0
	add_child(zone_plate)
	test_zone = load("res://scripts/ui/test_zone.gd").new()
	test_zone.position = Vector2(372, 308)
	add_child(test_zone)
	test_zone.setup(catalog, selected)
	test_zone.upgrade_changed.connect(func(id: String) -> void:
		if upgrade_slots != null: upgrade_slots.show_ship(selected, id)
		# Rebuild the displayed numbers/hexagon against the test-zone upgrade.
		# _choose does not restart the zone when the ship id is unchanged.
		_choose(selected))
	# Test controls belong to the selection UI, not over the combat picture.
	# The empty space below the ship list keeps them readable without taking
	# space from the test arena or overlapping the stats/detail panels.
	var controls_plate := HudPlate.new()
	controls_plate.name = "TestControlsPlate"
	controls_plate.position = Vector2(40, 544)
	controls_plate.size = Vector2(300, 74)
	controls_plate.cut = 10.0
	add_child(controls_plate)
	var controls := _label(Vector2(52, 550), Vector2(276, 62), 13, Color("c8d5e6"))
	controls.name = "TestControls"
	controls.text = "테스트 조작\nWASD 이동 · Q 대쉬 · SPACE 궁극기\nF 업그레이드 · ALT 특전"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Right: the chart, pros and cons, the start cards.
	chart = Hex.new()
	chart.position = Vector2(700, 100)
	chart.size = Vector2(300, 270)
	add_child(chart)
	# Far right: the numbers behind the chart, on their own plate, one row per stat (user report
	# 2026-10-21: the list ran into the text below it).
	var stats_plate := HudPlate.new()
	stats_plate.position = Vector2(1012, 100)
	stats_plate.size = Vector2(250, 300)
	stats_plate.cut = 12.0
	add_child(stats_plate)
	stats_label = _label(Vector2(1026, 108), Vector2(222, 286), 15, Color("9fb4cc"))
	stats_label.add_theme_constant_override("line_spacing", 1)
	stats_value_label = _label(Vector2(1026, 108), Vector2(222, 286), 15, Color(1.0, 0.86, 0.45))
	stats_value_label.add_theme_constant_override("line_spacing", 1)
	stats_value_label.add_theme_font_override("font", Fonts.ui_bold())
	stats_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# The plain labels keep the text (tests read it); the rows draw it, with DPS and the comparison on hover.
	stats_label.visible = false
	stats_value_label.visible = false
	stat_rows = load("res://scripts/ui/stat_compare.gd").new()
	stat_rows.name = "StatRows"
	stat_rows.position = Vector2(1026, 108)
	add_child(stat_rows)
	averages = Ships.stat_averages(catalog)
	# Below the chart: pros, cons and the ultimate as coloured headed rows.
	var info_plate := HudPlate.new()
	info_plate.position = Vector2(698, 412)
	info_plate.size = Vector2(564, 196)
	info_plate.cut = 12.0
	add_child(info_plate)
	info_rich = RichTextLabel.new()
	info_rich.position = Vector2(714, 424)
	info_rich.size = Vector2(262, 176) # the right half holds the starting upgrades (2026-10-24)
	upgrade_slots = load("res://scripts/ui/start_upgrade_slots.gd").new()
	upgrade_slots.position = Vector2(988, 424)
	upgrade_slots.size = Vector2(262, 176)
	add_child(upgrade_slots)
	upgrade_slots.picked.connect(func(id: String) -> void: if test_zone != null: test_zone.set_upgrade(id))
	info_rich.bbcode_enabled = true
	info_rich.scroll_active = false
	info_rich.mouse_filter = Control.MOUSE_FILTER_PASS
	info_rich.meta_underlined = true
	# An underlined term (집중, ...) explains itself under the mouse (2026-10-24).
	info_rich.meta_hover_started.connect(func(meta: Variant) -> void: info_rich.tooltip_text = "%s\n%s" % [str(meta), load("res://scripts/ui/card_text.gd").explain(null, str(meta))])
	info_rich.meta_hover_ended.connect(func(_meta: Variant) -> void: info_rich.tooltip_text = "")
	info_rich.add_theme_font_override("normal_font", Fonts.ui())
	info_rich.add_theme_font_override("bold_font", Fonts.ui_bold())
	info_rich.add_theme_font_size_override("normal_font_size", 15)
	info_rich.add_theme_font_size_override("bold_font_size", 15)
	info_rich.add_theme_color_override("default_color", Color("dfe9f6"))
	info_rich.add_theme_constant_override("line_separation", 0)
	add_child(info_rich)
	info_label = _label(Vector2(0, 0), Vector2(1, 1), 1, Color(0, 0, 0, 0)) # kept for the tests that read the text
	info_label.visible = false
	cards_label = _label(Vector2(700, 600), Vector2(1, 1), 1, Color("b6c8dc"))
	cards_label.visible = false
	# Below: Back and Launch.
	back_button = _bottom_button("뒤로 가기  /  ESC", Vector2(372, 628), func() -> void: closed.emit())
	# 출격 first asks for the ship's starting upgrade (user design 2026-10-23); the sortie leaves only after a pick.
	launch_button = _bottom_button("출격", Vector2(700, 628), func() -> void:
		# A tutorial carries the test-zone upgrade straight into its short practice
		# run; a normal sortie keeps the full starting-upgrade picker.
		if tutorial_preview:
			get_tree().root.get_node("App").ask_start_upgrade = false
			get_tree().root.get_node("App").start_upgrade = String(test_zone.upgrade)
		else:
			get_tree().root.get_node("App").ask_start_upgrade = true
		launched.emit(selected))
	launch_button.set("primary", true)
	if not tutorial_preview: _build_difficulty_row()
	_choose(selected)
	if tutorial_preview: _build_tutorial_preview()
	launch_button.grab_focus()

## Lightweight pre-flight tutorial prototype.  It intentionally uses a small
## fixed banner first; the final art/spotlights can be refined after the user
## has judged the direction in-game.
func _build_tutorial_preview() -> void:
	var plate := HudPlate.new()
	plate.name = "TutorialPreflight"
	plate.position = Vector2(318, 10)
	plate.size = Vector2(742, 76)
	plate.cut = 12.0
	plate.z_index = 40
	add_child(plate)
	tutorial_hint = _label(Vector2(338, 17), Vector2(540, 62), 15, Color("eef7ff"))
	tutorial_hint.name = "TutorialPreflightText"
	tutorial_hint.z_index = 41
	tutorial_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tutorial_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tutorial_next = PlateButton.new()
	tutorial_next.name = "TutorialPreflightNext"
	tutorial_next.text = "다음 안내"
	tutorial_next.position = Vector2(884, 24)
	tutorial_next.size = Vector2(158, 48)
	tutorial_next.custom_minimum_size = Vector2(158, 48)
	tutorial_next.z_index = 41
	tutorial_next.pressed.connect(_next_tutorial_preview)
	add_child(tutorial_next)
	_show_tutorial_preview()

func _next_tutorial_preview() -> void:
	tutorial_page = mini(2, tutorial_page + 1)
	_show_tutorial_preview()

func _show_tutorial_preview() -> void:
	if tutorial_hint == null: return
	var pages := [
		"준비 안내 1/3 · 기체마다 역할과 기본 속성이 다릅니다. 속성은 해당 계열 카드가 나올 가능성을 높입니다.",
		"준비 안내 2/3 · 중앙 시험장에서 F로 기본 업그레이드, ALT로 특전, SPACE로 궁극기를 미리 체험하세요.",
		"준비 안내 3/3 · 시험장 결과는 기록되지 않습니다. 원하는 기체와 업그레이드를 정한 뒤 출격하세요.",
	]
	tutorial_hint.text = pages[tutorial_page]
	tutorial_next.text = "확인" if tutorial_page >= 2 else "다음 안내"

## The selection screen's short lines per ship.
const SHORT := {
	"orion": {"desc": "균형 잡힌 기본 기체.", "ult": "5초 전 위치로 되감기, 출발·도착에 충격파", "weapon": "쌍열 기본탄", "trait": "집중 시 공격력·최대 체력 +30%"},
	"flare": {"desc": "가까이서 불태우는 화염 기체.", "ult": "8초간 화염 사거리 +30%, 부채꼴 +30도", "weapon": "화염 방사 (근거리 부채꼴)", "trait": "닿으면 불붙임, 화상 연장"},
	"splitter": {"desc": "여러 발로 넓게 쏘는 연사 기체.", "ult": "3초간 번개 연타 + 스턴", "weapon": "넓은 산개탄 2발", "trait": "5번째 사격마다 +2발"},
	"titan": {"desc": "단단하게 들이받는 방어 기체.", "ult": "6초 무적 돌진, 끝에 충격파 (최대 1000%)", "weapon": "산탄 5발 (가까울수록 강함)", "trait": "충돌 피해 -60%, 들이받기 6배"},
	"swift": {"desc": "빠르게 움직이며 얼리는 기체.", "ult": "5초간 적 탄 정지, 모든 적 빙결 (언 적 피해 2배, 3번 맞으면 깨지며 150%)", "weapon": "빠른 연사", "trait": "처치 시 스테미나 +4, 냉기 위 적 피해 +30%"},
	"piercer": {"desc": "한 발로 꿰뚫는 관통 기체.", "ult": "영역 안 적 최대 체력 감소 + 회복", "weapon": "가속 창 (벽 반사)", "trait": "관통마다 피해 +15%"},
	"swarm": {"desc": "드론 무리로 싸우는 소환 기체.", "ult": "6초간 드론 2배·연사 +50%, 끝에 전원 돌격 (300%)", "weapon": "약한 주포 + 드론 3대", "trait": "처치 시 6초 소형 드론 (최대 4)"},
	"lumen": {"desc": "비출수록 강해지는 광선 기체.", "ult": "5초간 굵은 관통 광선이 적 무리를 향해 회전", "weapon": "지속 광선 (사거리 420)", "trait": "최대 위력 1초 → 화상 3초"},
	"spectre": {"desc": "운석을 해킹해 아군으로 부리는 기체.", "ult": "5초간 모든 운석 해킹, 서로 공격", "weapon": "유도 해킹 유탄 (1타 바이러스 → 2타 해킹)", "trait": "해킹된 운석이 죽을 때 공격 한 번 더"},
	"graviton": {"desc": "적을 끌어모아 터뜨리는 중력 기체.", "ult": "5초 블랙홀: 반경 450 운석을 붙잡았다가 최대 500%", "weapon": "무거운 중력탄 300% → 특이점", "trait": "붕괴: 끌어당긴 적마다 폭발 +15%"},
	"phantom": {"desc": "순간이동으로 베는 섬광 기체.", "ult": "3초 무적, 0.075초마다 순간이동 (40번, 90%)", "weapon": "튕기는 단검 4연투 (사거리 300)", "trait": "순간이동한 자리에 잔상, 적 탄을 끌어들임"},
	"oracle": {"desc": "앞을 읽고 쏘는 예지 기체.", "ult": "체력 많은 적 5로 오각형, 안 800%, 선 위 +700%", "weapon": "예측 별탄", "trait": "반경 150 안 적 탄 50% 감속"},
	"reaper": {"desc": "낫을 깔아 베고 처형하는 기체.", "ult": "10초간 좌클릭으로 처형 낫 3개", "weapon": "떨어진 자리에 남는 낫 (우클릭 회수)", "trait": "체력 10% 이하 즉시 처형, 1% 회복"},
	"mirror": {"desc": "튕기는 원반과 받아치기의 반사 기체.", "ult": "4초간 닿는 탄·레이저 2배 반사, 유령 원반", "weapon": "튕기는 원반", "trait": "보호막으로 막은 탄 3배 반사, 대쉬 직후 받아치기"},
	"nova_core": {"desc": "차징 플라즈마 레이저와 붕괴 영역의 특수 기체.", "ult": "3초 가속 수축 영역 → 1초 암전 → 초신성 폭발 (대쉬 불가 · 피격 시 취소)", "weapon": "차징 관통 레이저 (100% 시 적 탄 격추)", "trait": "정지 시 공속·차징 가속 (+45%)"},
	"valkyrie": {"desc": "고방어·근중거리 180도 도끼 전사 기체.", "ult": "3초간 표식·회전 도끼 최대치 (적 4 · 본인 8), 회전·투척 가속", "weapon": "180도 도끼 베기 · 우클릭 확정 치명타 투척", "trait": "받는 피해 -28% · 표식당 회전 도끼 생성"},
	"eclipse": {"desc": "빛과 어둠을 즉시 전환하는 교차 콤보 기체.", "ult": "4초간 빛·어둠 동시 확정 치명타 · 표식 처치 시 연장+장판 연쇄", "weapon": "빛(초고속 레이저+0.2초 잔상) ↔ 어둠(3대상 S곡선 관통탄)", "trait": "빛·어둠 교차 표식 콤보 (유턴 복귀 / 3연쇄 곡선탄)"},
	"bastion": {"desc": "일반 5종(8대) + 영구 궁 포탑 3종(4대)으로 요새를 짓는 시즈 기체.", "ult": "휠 전환: 전체 포탑 폭주+전기 울타리 ↔ 영구 궁 포탑(인페르노·EMP·벙커) 건설", "weapon": "약한 주포 + 우클릭 건설 모드(솔로 30% 슬로우 · 철거 반환)", "trait": "시작 1대 + 60초마다 포탑 +1 · 궁 건설 취소 시 게이지 유지"},
	"virus": {"desc": "악성코드 중첩·전염·폭파로 적을 붕괴시키는 해킹 기체.", "ult": "모든 적 탄환을 아군 유도 파편(280%)으로 역해킹 + 전원 최대 감염", "weapon": "데이터 펄스 (최대 5중첩) · 우클릭 [강제 실행] 일제 폭파", "trait": "중첩당 취약+7%·감속+7%·지속피해 · 처치 시 3명 전염"},
	"chronos": {"desc": "3초 전 과거 분신과 시간 역행으로 싸우는 빙결 기체.", "ult": "6초간 3초·6초 분신 동시 활성화 + 피격 적·탄환 1초 전으로 역행", "weapon": "크로노 빙결탄 + 과거 분신 동시 사격 · 우클릭 위치 교대", "trait": "분신과 위치 맞바꾸기 + 양쪽 빙결 폭발"},
	"colossus": {"desc": "기본 체력 300 · 피격 궁 충전 · 영구 체력 성장 거신 기체.", "ult": "5초간 피격 100% 체력 흡수+크기·피해+30%+광폭화 · 종료 시 최대 체력 영구 +5%", "weapon": "중량 거신포 (최대 체력 비례 피해·치명타 · 우클릭 없음)", "trait": "정지 시 체력 지속 회복 · 체력 30% 이하 광폭화(공속+50%·이속+30%)"},
	"seraphim": {"desc": "협동·멀티 특화 추가 생명력·치유 지원 기체.", "ult": "즉시 풀피 + 12초간 아군·적 회복/추가 생명력 → 종료(Space 취소) 시 적 일제 역전 폭발", "weapon": "관통 제한 없는 성광 빔 (적마다 20%씩 약해짐 · 체력 재생 비례 피해 · 아군 치유/추가 생명력)", "trait": "적 적중 시 가까운 팀원에게 치유 곡사탄 · 본인 100%/팀원 50% 추가 생명력"},
	"venom": {"desc": "2단계 굴절 독침과 무한 독안개로 적을 교란하는 독 기체.", "ult": "무한 독안개(최대 3개 영구 · 추가 15초) · 안개 내 일반 적 어그로 상실·이탈", "weapon": "느린 고화력 2단계 굴절 독침 (사거리 끝 폭발 → 최인접 적 굴절 추격·폭발)", "trait": "폭발 적중 시 5초 표식 · 주변 185px 적에게 독 자동 전이"},
	"flasker": {"desc": "겹칠수록 공격 피해가 배로 쌓이는 맹독 유리병 장판 기체.", "ult": "10초간 겹치지 않는 초대형 웅덩이 5개(독 틱 2배·장판 0.25초) → 종료 시 자동 기폭", "weapon": "맹독 유리병 투척 (겹친 장판 공격 피해 2배 중첩 · 우클릭 일반 장판 일제 기폭)", "trait": "장판 공격력 피해 중첩 + 비중첩 독 · 우클릭은 궁 장판 기폭 안 함"},
}

var upgrade_picker: Control
func _ask_upgrade() -> void:
	if upgrade_picker == null:
		upgrade_picker = load("res://scripts/ui/start_upgrade_picker.gd").new()
		upgrade_picker.name = "StartUpgradePicker"
		add_child(upgrade_picker)
		upgrade_picker.chosen.connect(func(id: String) -> void:
			get_tree().root.get_node("App").start_upgrade = id
			launched.emit(selected))
		upgrade_picker.cancelled.connect(func() -> void: launch_button.grab_focus())
	var ship: Dictionary = Ships.by_id(selected)
	upgrade_picker.open(selected, String(ship.get("name", selected)))

func _label(at: Vector2, label_size: Vector2, font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.position = at
	label.size = label_size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label

func _build_difficulty_row() -> void:
	if get_tree() == null or not get_tree().root.has_node("App"): return
	var app: Node = get_tree().root.get_node("App")
	var Difficulty: GDScript = load("res://scripts/core/difficulty.gd")
	var row := HBoxContainer.new()
	row.name = "DifficultyRow"
	row.position = Vector2(24, 634)
	row.add_theme_constant_override("separation", 6)
	add_child(row)
	for id: String in Difficulty.IDS:
		var open: bool = id in app.unlocked_difficulties
		var button := Button.new()
		button.text = Difficulty.name_of(id) if open else "🔒 " + Difficulty.name_of(id)
		button.toggle_mode = true
		button.disabled = not open
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(68, 44)
		button.add_theme_font_size_override("font_size", 15)
		button.add_theme_font_override("font", Fonts.ui_bold())
		button.tooltip_text = String(Difficulty.SUMMARY.get(id, "")) if open else String(Difficulty.UNLOCK_TEXT.get(id, ""))
		# The chosen one lit in its colour, the others dark, the closed ones grey.
		var tone: Color = {"easy": Color("5fe3a1"), "normal": Color("4fd2ff"), "hard": Color("ffb347"), "nightmare": Color("c46bff"), "impossible": Color("ff4f6d")}[id]
		for state_name: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			var box := StyleBoxFlat.new()
			var lit := state_name in ["pressed", "hover_pressed"]
			box.bg_color = Color(tone, 0.28) if lit else (Color(0.05, 0.07, 0.11, 0.6) if state_name == "disabled" else Color(0.06, 0.09, 0.15, 0.92))
			box.border_color = tone if lit else (Color(0.35, 0.38, 0.45, 0.5) if state_name == "disabled" else Color(tone, 0.45 if state_name != "hover" else 0.8))
			box.set_border_width_all(2 if lit else 1)
			box.set_corner_radius_all(5)
			button.add_theme_stylebox_override(state_name, box)
		button.add_theme_color_override("font_pressed_color", Color.WHITE)
		button.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
		button.add_theme_color_override("font_color", tone.lerp(Color.WHITE, 0.35))
		button.add_theme_color_override("font_disabled_color", Color(0.45, 0.48, 0.55))
		button.button_pressed = id == String(app.difficulty)
		button.pressed.connect(func() -> void:
			app.remember_difficulty(id)
			for other: String in difficulty_buttons: difficulty_buttons[other].set_pressed_no_signal(other == String(app.difficulty)))
		row.add_child(button)
		difficulty_buttons[id] = button

func _bottom_button(text: String, at: Vector2, action: Callable) -> Button:
	var button: Button = PlateButton.new()
	button.text = text
	button.position = at
	button.centred = true
	button.custom_minimum_size = Vector2(300, 56)
	button.size = Vector2(300, 56)
	button.pressed.connect(action)
	add_child(button)
	return button

## Selects a ship and fills the right and centre panels from the ship table and a preview state.
func _choose(id: String) -> void:
	selected = Ships.safe_id(id)
	var ship := Ships.by_id(selected)
	for key: String in list_buttons: list_buttons[key].set_pressed_no_signal(key == selected)
	var state := Ships.preview(selected, catalog)
	if test_zone != null: state.start_upgrade = String(test_zone.upgrade)
	var rows := Ships.metrics(state)
	var scores := []
	var tips := []
	for row: Dictionary in rows:
		scores.append(float(row.score))
		tips.append(String(row.text))
	var colour: Color = ship.style.get("neon", ACCENT)
	chart.set_data(Ships.AXES, scores, tips, colour)
	(preview_view as Preview).ship_style = Ships.style_of(selected)
	name_label.text = String(ship.name)
	var numbers := Ships.stat_lines(state)
	var names: Array[String] = ["기체 수치"]
	var values: Array[String] = [""]
	for row: Array in numbers:
		names.append(String(row[0]))
		values.append(String(row[1]))
	stats_label.text = "\n".join(names)
	stats_value_label.text = "\n".join(values)
	stat_rows.set_rows(Ships.stat_values(state), averages)
	role_label.text = "%s  -  속성 %s" % [ship.role, ship.attr]
	desc_label.text = String(ship.desc)
	if test_zone != null and test_zone.get("ship_id") != selected: test_zone.choose(selected)
	if upgrade_slots != null: upgrade_slots.show_ship(selected, String(test_zone.upgrade) if test_zone != null else "")
	info_label.text = "장점  %s\n단점  %s\n궁극기  %s" % [ship.pros, ship.cons, Ships.ultimate_text(selected)]
	# Short lines only (user request 2026-10-23: no pros/cons, the ultimate and the rest in a few words).
	var short: Dictionary = SHORT.get(selected, {})
	info_rich.text = load("res://scripts/ui/rich.gd")._glue(_mark_terms("%s\n[b][color=#ffd15c]궁극기 %s[/color][/b]   %s\n[b][color=#8fd8ff]무기[/color][/b]   %s\n[b][color=#c9a6ff]특성 %s[/color][/b]   %s" % [String(short.get("desc", ship.desc)), String(ship.ultimate.name), _hl(String(short.get("ult", ""))), _hl(String(short.get("weapon", ""))), ShipKits.TRAITS.get(selected, ["", ""])[0], _hl(String(short.get("trait", "")))]))
	# The text shrinks until it fits its plate (user report 2026-10-23: long ultimates ran past it).
	var length := info_rich.get_parsed_text().length()
	var size := 15 if length < 260 else (14 if length < 320 else 13)
	info_rich.add_theme_font_size_override("normal_font_size", size)
	info_rich.add_theme_font_size_override("bold_font_size", size)
	cards_label.text = ""

## Numbers in gold (user request 2026-10-23: plain white text read poorly).
static var _number_word: RegEx
static func _hl(text: String) -> String:
	if _number_word == null:
		_number_word = RegEx.new()
		_number_word.compile("[^ ,()]*[0-9][^ ,()]*")
	# A number never parts from its unit or from the word before it (2026-10-24: "6" and "배" split over two lines): word joiners
	# inside it and a no-break space before it.
	var out := ""
	var at := 0
	for found: RegExMatch in _number_word.search_all(text):
		var before := text.substr(at, found.get_start() - at)
		if before.ends_with(" "): before = before.left(before.length() - 1) + " "
		out += before + "[color=#ffd15c]" + char(0x2060).join(found.get_string().split("")) + "[/color]"
		at = found.get_end()
	return out + text.substr(at)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo(): return
	if event.is_action_pressed("pause_codex"):
		get_viewport().set_input_as_handled()
		closed.emit()

## Underlines the terms that explain themselves on hover (CardText.explain), as links the label reports.
static func _mark_terms(text: String) -> String:
	for term: String in ["집중"]:
		text = text.replace(term, "[url=%s]%s[/url]" % [term, term])
	# Two-word stats stay on one line.
	for phrase: String in ["최대 체력", "최대 보호막", "공격 속도", "이동 속도", "탄환 속도"]:
		text = text.replace(phrase, phrase.replace(" ", char(0x00a0)))
	return text.replace("·", char(0x2060) + "·" + char(0x2060)) # no break around a middle dot (공격력·최대 체력)
