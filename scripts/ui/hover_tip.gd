extends Control
## The game's own hover text (user request 2026-10-17): whatever control the mouse rests on shows its `tooltip_text` at once beside the pointer, in a
## panel above every window; a buff lying on the field shows its name and effect when the mouse is near it. It lives in the App autoload's top
## layer, so it works in the menus, on the ship selection and in a run alike. (The engine's own tooltip is switched off in project.godot.)

const BUFF_NAMES := {"explosion": "폭발", "repair": "수리", "phase": "무적", "rapid": "가속", "triple": "다중 사격", "pierce": "관통", "overcharge": "강화 사격", "absorb": "흡수"}
const BUFF_DETAILS := {
	"explosion": "획득 즉시 화면 전체 적에게 공격력 500% 피해", "repair": "획득 즉시 최대 체력의 50% 수리", "phase": "다음 피해를 완전히 막음\n최대 3회",
	"rapid": "12초 동안 이동 속도 +40%", "triple": "12초 동안 발사 탄환 +2", "pierce": "14초 동안 관통 +3", "overcharge": "10초 동안 공격력 +100%",
	"absorb": "화면의 모든 경험치 구슬을 즉시 끌어당김"}
const Fonts = preload("res://scripts/ui/fonts.gd")
const REACH := 36.0

var _panel: PanelContainer
var _label: RichTextLabel
const Rich = preload("res://scripts/ui/rich.gd")

func _init() -> void:
	name = "HoverTip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.05, 0.11, 0.96)
	style.border_color = Color(0.38, 0.85, 1.0, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 6
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	# Coloured like the cards (2026-10-24): numbers gold, key words in their colours, the first line a white title.
	_label = RichTextLabel.new()
	_label.bbcode_enabled = true
	_label.fit_content = true
	_label.scroll_active = false
	_label.custom_minimum_size.x = 0.0
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_override("normal_font", Fonts.ui())
	_label.add_theme_font_override("bold_font", Fonts.ui_bold())
	_label.add_theme_font_size_override("normal_font_size", 16)
	_label.add_theme_font_size_override("bold_font_size", 17)
	_label.add_theme_color_override("default_color", Color(0.88, 0.93, 1.0))
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_label)

## The text to show for the mouse at `at` (viewport coordinates): the hovered control's tooltip, else the field buff near the pointer, else "".
func text_at(at: Vector2) -> String:
	var hovered := get_viewport().gui_get_hovered_control()
	if hovered != null and hovered != self and hovered.tooltip_text != "": return hovered.tooltip_text
	# Controls that another HUD element lies over (the ultimate gauge, user report 2026-10-22: hovering showed nothing) register in
	# the "tooltip_spots" group and are found by their rectangle.
	for node: Node in get_tree().get_nodes_in_group("tooltip_spots"):
		var spot := node as Control
		if spot != null and spot.is_visible_in_tree() and spot.tooltip_text != "" and spot.get_global_rect().has_point(at): return spot.tooltip_text
	var scene: Node = get_tree().current_scene
	if scene == null or scene.get("state") == null:
		scene = null
		for child in get_tree().root.get_children():
			if child.get("state") != null and child.get("buff_icons") != null:
				scene = child
				break
	if scene != null and scene.get("state") != null:
		var state: RefCounted = scene.state
		var covered: bool = state != null and (state.paused or not state.cards.is_empty() or (scene.get("overlay") != null and (scene.overlay as Control).visible))
		if state != null and not state.over and not covered:
			for pickup: Dictionary in state.buff_pickups:
				if Vector2(pickup.pos).distance_to(at) <= REACH:
					var kind := String(pickup.kind)
					return "%s\n%s\n사라지기까지 %.0f초" % [BUFF_NAMES.get(kind, kind), BUFF_DETAILS.get(kind, ""), maxf(0.0, 12.0 - float(pickup.age))]
	return ""

var _shown := ""

func _process(_dt: float) -> void:
	var at := get_viewport().get_mouse_position()
	var text := text_at(at)
	if text == "":
		_panel.visible = false
		return
	if _shown != text:
		# A text that only ticks (a buff's seconds left) keeps the panel's size: resizing every frame made it flicker (2026-10-22).
		var font: Font = Fonts.ui()
		var widest := 0.0
		for line in text.split("\n"): widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
		var width := minf(widest + 4.0, 380.0)
		var same_shape: bool = _panel.visible and text.count("\n") == _shown.count("\n") and absf(width - _label.custom_minimum_size.x) < 24.0
		_shown = text
		var first := text.get_slice("\n", 0)
		var rest := text.substr(first.length() + 1) if text.contains("\n") else ""
		_label.text = "[b][color=#ffffff]%s[/color][/b]%s" % [first, ("\n" + Rich.markup(rest)) if rest != "" else ""]
		if not same_shape:
			# Wrap long text at a readable width.
			_label.custom_minimum_size.x = 0.0
			_label.size = Vector2.ZERO
			_panel.size = Vector2.ZERO
			_label.custom_minimum_size.x = width
	_panel.visible = true
	var screen := Vector2(1280, 720)
	var target := at + Vector2(18, 20)
	var panel_size := _panel.get_combined_minimum_size()
	_panel.size = panel_size # a container keeps a stale big size while its text was wrapping narrow: always take the real one
	if target.x + panel_size.x > screen.x - 6.0: target.x = at.x - panel_size.x - 14.0
	if target.y + panel_size.y > screen.y - 6.0: target.y = at.y - panel_size.y - 14.0
	_panel.position = target.clamp(Vector2(4, 4), screen - panel_size - Vector2(4, 4))
