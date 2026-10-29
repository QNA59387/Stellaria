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
	# 2026-10-29 (user): the codex underlines the same terms the cards do, in their colour, with the explanation on hover (`label`).
	var opens := {}
	var closes := {}
	var plain := text.replace(NL, " " + NL + " ").split(" ")
	if plain.size() == words.size():
		var k := 0
		while k < plain.size():
			var term: Array = CardText.term_at(plain, k) if plain[k] != NL and plain[k] != "" else []
			if term.is_empty():
				k += 1
				continue
			var span: int = mini(int(term[1]), plain.size() - k)
			var colour: Color = CardText.term_colour(String(term[0]), tints, k, span)
			for j in range(k, k + span): if tints[j] == null: tints[j] = colour
			opens[k] = String(term[0])
			# 광역 피해 keeps the percent written after it, so its hover can work out this card's damage (2026-10-29 user).
			if String(term[0]) == "광역 피해" and k + span < plain.size() and plain[k + span].ends_with("%"):
				opens[k] = "광역 피해|" + plain[k + span].trim_suffix("%").trim_prefix("+")
			closes[k + span - 1] = true
			k += span
	for i in words.size():
		if not words[i].contains("[") and tints[i] != null:
			var parts: Array[String] = CardText.split_marks(words[i]) # brackets and commas keep the plain colour
			words[i] = "%s[color=#%s]%s[/color]%s" % [parts[0], (tints[i] as Color).to_html(false), parts[1], parts[2]]
		if opens.has(i): words[i] = "[url=%s][u]%s" % [opens[i], words[i]]
		if closes.has(i): words[i] = "%s[/u][/url]" % words[i]
	return _glue(" ".join(words).replace(" " + NL + " ", NL))

const NL := "\n"

## A rich label breaks a Korean word between syllables; a word joiner between two syllables keeps each word whole (lines break at spaces).
static func _glue(text: String) -> String:
	var out := ""
	var previous := 0
	var in_tag := false # nothing is glued inside a tag (a [url=term] must keep its term as written)
	for i in text.length():
		var code := text.unicode_at(i)
		if text[i] == "[": in_tag = true
		elif text[i] == "]": in_tag = false
		var syllable := code >= 0xAC00 and code <= 0xD7A3 and not in_tag
		if syllable and previous != 0: out += char(0x2060)
		out += text[i]
		previous = code if syllable else 0
	return out

## A text that grows with its content and wraps; `size` is the body size.
static func label(text: String, size: int = 19) -> RichTextLabel:
	var rich: RichTextLabel = preload("res://scripts/ui/rich_label.gd").new() # its hover box is the card one (2026-10-29)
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
	# Underlined terms explain themselves on hover (the label passes every other mouse event on).
	rich.meta_underlined = false
	rich.mouse_filter = Control.MOUSE_FILTER_PASS
	rich.meta_hover_started.connect(func(meta: Variant) -> void:
		var CardText: GDScript = load("res://scripts/ui/card_text.gd")
		# The run's numbers when the codex is open in a run.
		var scene: Node = rich.get_tree().current_scene if rich.is_inside_tree() else null
		var state: RefCounted = scene.get("state") if scene != null and scene.get("state") is RefCounted else null
		var key := String(meta)
		var tip_text: String = String(CardText.explain_on(state, key.get_slice("|", 0), {"description": "광역 피해 %s%%" % key.get_slice("|", 1)})) if key.contains("|") else String(CardText.explain(state, key))
		rich.set("hover_term", key.get_slice("|", 0))
		rich.set("hover_text", tip_text)
		rich.tooltip_text = tip_text)
	rich.meta_hover_ended.connect(func(_meta: Variant) -> void: rich.tooltip_text = "")
	return rich
