extends RefCounted
## Coloured text for the codex (user request 2026-10-18): numbers with their unit turn gold, `*word*` is bold in the accent colour and `~word~`
## is bold in a warning red. The result is BBCode for a RichTextLabel set up by `label`.

const Fonts = preload("res://scripts/ui/fonts.gd")
const GOLD := "#ffd36b"
const ACCENT := "#7ee8ff"
const DANGER := "#ff8c8c"

static var _numbers: RegEx
static var _accent: RegEx
static var _danger: RegEx

static func markup(text: String) -> String:
	if _numbers == null:
		_numbers = RegEx.new()
		_numbers.compile(r"([+\-×]?\d[\d,.]*(?:%|/초|초|발|개|칸|배|단계|번|겹|마리|회|분|명|기|°)?)")
		_accent = RegEx.new()
		_accent.compile(r"\*([^*]+)\*")
		_danger = RegEx.new()
		_danger.compile("~([^~]+)~")
	var out := _numbers.sub(text, "[color=%s]$1[/color]" % GOLD, true)
	out = _accent.sub(out, "[b][color=%s]$1[/color][/b]" % ACCENT, true)
	out = _danger.sub(out, "[b][color=%s]$1[/color][/b]" % DANGER, true)
	# Key words in their colours (2026-10-23), outside any tag already placed.
	var CardText: GDScript = load("res://scripts/ui/card_text.gd")
	var words := out.replace(NL, " " + NL + " ").split(" ")
	var tints: Array = CardText.colours(words)
	for i in words.size():
		if words[i].contains("[") or tints[i] == null: continue
		var parts: Array[String] = CardText.split_marks(words[i]) # brackets and commas keep the plain colour
		words[i] = "%s[color=#%s]%s[/color]%s" % [parts[0], (tints[i] as Color).to_html(false), parts[1], parts[2]]
	return _glue(" ".join(words).replace(" " + NL + " ", NL))

const NL := "\n"

## A rich label breaks a Korean word between syllables; a word joiner between two syllables keeps each word whole (lines break at spaces).
static func _glue(text: String) -> String:
	var out := ""
	var previous := 0
	for i in text.length():
		var code := text.unicode_at(i)
		var syllable := code >= 0xAC00 and code <= 0xD7A3
		if syllable and previous != 0: out += char(0x2060)
		out += text[i]
		previous = code if syllable else 0
	return out

## A text that grows with its content and wraps; `size` is the body size.
static func label(text: String, size: int = 19) -> RichTextLabel:
	var rich := RichTextLabel.new()
	rich.bbcode_enabled = true
	rich.fit_content = true
	rich.scroll_active = false
	rich.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rich.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rich.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rich.add_theme_font_override("normal_font", Fonts.ui())
	rich.add_theme_font_override("bold_font", Fonts.ui_bold())
	rich.add_theme_font_size_override("normal_font_size", size)
	rich.add_theme_font_size_override("bold_font_size", size)
	rich.add_theme_color_override("default_color", Color(0.86, 0.92, 0.98))
	rich.add_theme_constant_override("line_separation", 5)
	rich.text = markup(text)
	return rich
