extends RefCounted
## Text that fits its box and shows its numbers in an accent colour (user report 2026-10-23: card and ship texts were long, plain white,
## sometimes running into each other). The text is wrapped by words, centred line by line, and the font shrinks from `largest` toward
## `smallest` until it fits the box's height. Words that carry a digit (+30%, 5초, x2) are drawn in `accent`.

const CardText = preload("res://scripts/ui/card_text.gd")

static func _is_key(word: String) -> bool:
	for c in word:
		if c >= "0" and c <= "9": return true
	return false

## Wraps `text` into lines that fit `width` at `size`.
static func lines(font: Font, text: String, width: float, size: int) -> Array[String]:
	var out: Array[String] = []
	for paragraph in text.split("\n"):
		var line := ""
		for word in paragraph.split(" ", false):
			var trial := word if line == "" else line + " " + word
			if line != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
				out.append(line)
				line = word
			else:
				line = trial
		out.append(line)
	return out

## `hits` (optional) collects [Rect2, term] for the underlined terms (CardText.TERMS) so the caller can explain them on hover.
static func draw(canvas: CanvasItem, font: Font, box: Rect2, text: String, largest: int, smallest: int, colour: Color, accent: Color, hits: Variant = null) -> void:
	var size := largest
	var wrapped := lines(font, text, box.size.x, size)
	while size > smallest and float(wrapped.size()) * float(size) * 1.32 > box.size.y:
		size -= 1
		wrapped = lines(font, text, box.size.x, size)
	var step := float(size) * 1.32
	var y := box.position.y + float(size)
	var space := font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	for line in wrapped:
		var width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var x := box.position.x + (box.size.x - width) * 0.5
		var words := line.split(" ", false)
		var tints: Array = CardText.colours(words)
		var under_left := 0 # words still inside the current term
		var under_term := ""
		var under_start := 0.0
		for k in words.size():
			if under_left == 0 and hits is Array:
				var term: Array = CardText.term_at(words, k)
				if not term.is_empty(): under_term = String(term[0]); under_left = int(term[1]); under_start = x
			var word := words[k]
			var tint: Color = accent if _is_key(word) else (tints[k] if tints[k] != null else colour)
			# Brackets, commas and dots stay in the plain colour (2026-10-24: a bracket took the number's gold).
			var piece_x := x
			var parts: Array[String] = CardText.split_marks(word)
			for p in 3:
				if parts[p] == "": continue
				canvas.draw_string(font, Vector2(piece_x, y), parts[p], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(tint if p == 1 else colour, colour.a))
				piece_x += font.get_string_size(parts[p], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			var word_end := x + font.get_string_size(CardText.split_marks(word)[0] + CardText.split_marks(word)[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			x += font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + space
			if under_left > 0:
				under_left -= 1
				if under_left == 0:
					# The term's underline (dotted feel: a thin line in its colour) and its hover box.
					canvas.draw_line(Vector2(under_start, y + 3.0), Vector2(word_end, y + 3.0), Color(tint, 0.85 * colour.a), 1.5)
					(hits as Array).append([Rect2(under_start, y - float(size), word_end - under_start, float(size) + 6.0), under_term])
		y += step
