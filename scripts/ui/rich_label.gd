extends RichTextLabel
## A codex text whose underlined terms explain themselves in the same box as on a card (CardView.term_box: the term in its colour,
## the text with its numbers and key words coloured), user request 2026-10-29.

const CardView = preload("res://scripts/ui/card_view.gd")
var hover_term := ""
var hover_text := ""

func _make_custom_tooltip(_for_text: String) -> Object:
	if hover_term == "" or hover_text == "": return null
	var box := Control.new()
	var font := get_theme_default_font()
	box.custom_minimum_size = Vector2(CardView.TERM_BOX_WIDTH, CardView.term_box_height(font, hover_text))
	var term := hover_term
	var text := hover_text
	box.draw.connect(func() -> void: CardView.term_box(box, box.get_theme_default_font(), Vector2.ZERO, term, text))
	return box
