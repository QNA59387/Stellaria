extends PanelContainer
## Collapsible Global Lobby Chat & In-Game Co-op/Versus Chat widget.
## Renders PlayerProfile Drive gradient names; works locally/offline now and is structured
## to bind straight into a future online WebSocket/relay server.

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const PlayerProfile = preload("res://scripts/meta/player_profile.gd")

var channel_name := "글로벌 채팅"
var _expanded := false
var _toggle_btn: Button
var _body: VBoxContainer
var _log: RichTextLabel
var _input: LineEdit
var _messages: Array[String] = []

func setup(title_text: String, start_expanded: bool = false) -> void:
	channel_name = title_text
	_expanded = start_expanded

func _ready() -> void:
	_build()
	add_system_line("채팅 채널 [%s]에 연결되었습니다. (/help 명령어 확인)" % channel_name)
	_apply_expand()

func _build() -> void:
	var pal := LobbyTheme.palette(App.profile)
	add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.bg, 0.88), Color(pal.accent2, 0.55), 1, 10, 8, 6))
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	add_child(root)

	_toggle_btn = Button.new()
	_toggle_btn.custom_minimum_size = Vector2(260, 28)
	LobbyTheme.style_button(_toggle_btn, Color(pal.panel, 0.92), Color(pal.accent2, 0.55), pal.accent2, 7, 12)
	_toggle_btn.focus_mode = Control.FOCUS_NONE
	_toggle_btn.pressed.connect(func() -> void:
		_expanded = not _expanded
		_apply_expand())
	root.add_child(_toggle_btn)

	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 5)
	root.add_child(_body)

	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.custom_minimum_size = Vector2(300, 128)
	_log.add_theme_font_size_override("normal_font_size", 12)
	_body.add_child(_log)

	var in_row := HBoxContainer.new()
	in_row.add_theme_constant_override("separation", 6)
	_body.add_child(in_row)

	_input = LineEdit.new()
	_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input.custom_minimum_size = Vector2(0, 30)
	_input.placeholder_text = "메시지 입력 후 Enter..."
	_input.max_length = 120
	_input.text_submitted.connect(_on_submit)
	in_row.add_child(_input)

	var send_btn := Button.new()
	send_btn.text = "전송"
	send_btn.custom_minimum_size = Vector2(56, 30)
	send_btn.focus_mode = Control.FOCUS_NONE
	LobbyTheme.style_button(send_btn, Color(pal.accent, 0.4), pal.accent2, Color.WHITE, 6, 12)
	send_btn.pressed.connect(func() -> void: _on_submit(_input.text))
	in_row.add_child(send_btn)

func _apply_expand() -> void:
	if _body == null: return
	_body.visible = _expanded
	_toggle_btn.text = ("▼  %s 닫기" if _expanded else "💬  %s 열기") % channel_name
	custom_minimum_size = Vector2(320, 206) if _expanded else Vector2(210, 40)
	size = custom_minimum_size

func is_typing() -> bool:
	return _input != null and _input.has_focus()

func add_system_line(text: String) -> void:
	_push_line("[color=#8fd8ff][시스템][/color] [color=#c8d8f0]%s[/color]" % text)

func _on_submit(raw: String) -> void:
	var msg := raw.strip_edges()
	_input.text = ""
	if msg == "":
		_input.release_focus()
		return
	if msg == "/clear":
		_messages.clear()
		_log.text = ""
		return
	if msg == "/help":
		add_system_line("명령어: /clear (채팅 비우기), /help (도움말). 온라인 서버 연동 시 전체/팀 릴레이 자동 전환.")
		return
	var sender := PlayerProfile.styled_name_bbcode(App.profile)
	var safe := msg.replace("[", "(").replace("]", ")")
	_push_line("%s: [color=#ffffff]%s[/color]" % [sender, safe])
	_input.release_focus()

func _push_line(bb: String) -> void:
	_messages.append(bb)
	if _messages.size() > 40: _messages.remove_at(0)
	if _log != null:
		_log.text = "\n".join(_messages)
