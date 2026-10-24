extends RefCounted
## Text that fits its box and shows its numbers in an accent colour (user report 2026-10-23: card and ship texts were long, plain white,
## sometimes running into each other). The text is wrapped by words, centred line by line, and the font shrinks from `largest` toward
## `smallest` until it fits the box's height. Words that carry a digit (+30%, 5초, x2) are drawn in `accent`.

const CardText = preload("res://scripts/ui/card_text.gd")

static func _is_key(word: String) -> bool:
	for c in word:
		if c >= "0" and c <= "9": return true
	return false

const GLUE := "\u00a0" # joins a stat name to its number so a line never breaks between them (2026-10-24, rule A)

## The words of a paragraph with each number glued to up to three words before it (stopping at a comma), as long as the unit fits.
static func _glued(font: Font, paragraph: String, width: float, size: int) -> PackedStringArray:
	var words := paragraph.split(" ", false)
	var out := PackedStringArray()
	for word in words:
		var numeric := word.length() > 0 and ("+-×".contains(word[0]) or (word[0] >= "0" and word[0] <= "9"))
		if numeric and not out.is_empty():
			var take := 0
			for back in range(1, 4):
				if out.size() - back < 0: break
				var piece := out[out.size() - back]
				if piece.ends_with(",") or piece.ends_with("·") or piece == "·": break
				var unit := GLUE.join(out.slice(out.size() - back)) + GLUE + word
				if font.get_string_size(unit.replace(GLUE, " "), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width: break
				take = back
			if take > 0:
				var joined := GLUE.join(out.slice(out.size() - take)) + GLUE + word
				out.resize(out.size() - take)
				out.append(joined)
				continue
		out.append(word)
	return out

## Wraps `text` into lines that fit `width` at `size`.
static func lines(font: Font, text: String, width: float, size: int) -> Array[String]:
	var out: Array[String] = []
	for paragraph in text.split("\n"):
		var line := ""
		for word in _glued(font, paragraph, width, size):
			var trial := word if line == "" else line + " " + word
			if line != "" and font.get_string_size(trial.replace(GLUE, " "), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
				out.append(line)
				line = word
			else:
				line = trial
		out.append(line.replace(GLUE, " "))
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
			# A key word keeps its colour only on the key itself: 체력의 -> 체력 green, 의 plain (2026-10-24).
			var keep := parts[1].length() if _is_key(word) or tints[k] == null else CardText.key_length(parts[1])
			var pieces: Array = [[parts[0], colour], [parts[1].substr(0, keep), tint], [parts[1].substr(keep), colour], [parts[2], colour]]
			for piece: Array in pieces:
				if String(piece[0]) == "": continue
				canvas.draw_string(font, Vector2(piece_x, y), String(piece[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(piece[1], colour.a))
				piece_x += font.get_string_size(String(piece[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			var word_end := x + font.get_string_size(CardText.split_marks(word)[0] + CardText.split_marks(word)[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			x += font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + space
			if under_left > 0:
				under_left -= 1
				if under_left == 0:
					# The term's underline (dotted feel: a thin line in its colour) and its hover box.
					canvas.draw_line(Vector2(under_start, y + 3.0), Vector2(word_end, y + 3.0), Color(tint, 0.85 * colour.a), 1.5)
					(hits as Array).append([Rect2(under_start, y - float(size), word_end - under_start, float(size) + 6.0), under_term])
		y += step
