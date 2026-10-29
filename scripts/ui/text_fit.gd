extends RefCounted
## Text that fits its box and shows its numbers in an accent colour (user report 2026-10-23: card and ship texts were long, plain white,
## sometimes running into each other). The text is wrapped by words, centred line by line, and the font shrinks from `largest` toward
## `smallest` until it fits the box's height. Words that carry a digit (+30%, 5초, x2) are drawn in `accent`.

const CardText = preload("res://scripts/ui/card_text.gd")

## The text of a term inside `word`: the term's own word, or (an alias such as 느리게 for 감속, 불타는 for 화상) the word's first part.
static func _key_in(word: String, key: String) -> String:
	if word.contains(key): return key
	return CardText._strip(word.get_slice(char(0xA0), 0))

static func _is_key(word: String) -> bool:
	for c in word:
		if c >= "0" and c <= "9": return true
	return false

const ASIDE := Color(0.6, 0.65, 0.72) # bracketed asides
const GLUE := "\u00a0" # joins a stat name to its number so a line never breaks between them (2026-10-24, rule A)
const TERM_UNDERLINE_WIDTH := 1.5 # 관통 표기를 기준으로 모든 설명 용어의 밑줄을 통일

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
static func term_span(font: Font, word: String, token: String, size: int) -> Vector2:
	var start := word.find(token)
	if start < 0: return Vector2.ZERO
	var left := font.get_string_size(word.substr(0, start), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return Vector2(left, left + font.get_string_size(token, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)

static func draw(canvas: CanvasItem, font: Font, box: Rect2, text: String, largest: int, smallest: int, colour: Color, accent: Color, hits: Variant = null) -> void:
	var size := largest
	var wrapped := lines(font, text, box.size.x, size)
	while size > smallest and float(wrapped.size()) * float(size) * 1.32 > box.size.y:
		size -= 1
		wrapped = lines(font, text, box.size.x, size)
	# 2026-10-29 (user: lines broke awkwardly): when a slightly smaller size (up to 4 px) keeps every line of the text whole,
	# use it rather than wrapping a line onto a stray second one.
	var paragraphs := text.split("\n").size()
	if wrapped.size() > paragraphs:
		for smaller in range(size - 1, maxi(smallest, size - 6) - 1, -1): # up to 6 px smaller keeps every line whole (2026-10-29: was 4)
			var tried := lines(font, text, box.size.x, smaller)
			if tried.size() == paragraphs:
				size = smaller
				wrapped = tried
				break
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
		var under_tint: Variant = null # the term's own colour: every word of an underlined term wears it (2026-10-29: some were white)
		var in_aside := false # words in brackets are a grey aside (2026-10-29 user)
		for k in words.size():
			if under_left == 0 and hits is Array:
				var term: Array = CardText.term_at(words, k)
				if not term.is_empty():
					under_term = String(term[0]); under_left = int(term[1])
					under_start = x + term_span(font, words[k], _key_in(words[k], under_term.get_slice(" ", 0)), size).x
					under_tint = CardText.term_colour(under_term, tints, k, int(term[1]))
			var word := words[k]
			if word.begins_with("(") or word.contains("("): in_aside = true
			var tint: Color = accent if _is_key(word) else (tints[k] if tints[k] != null else colour)
			if under_left > 0 and under_tint != null and not _is_key(word): tint = under_tint
			# Brackets, commas and dots stay in the plain colour (2026-10-24: a bracket took the number's gold).
			var piece_x := x
			var parts: Array[String] = CardText.split_marks(word)
			# A key word keeps its colour only on the key itself: 체력의 -> 체력 green, 의 plain (2026-10-24).
			var keep := parts[1].length() if _is_key(word) or tints[k] == null or under_left > 0 else CardText.key_length(parts[1])
			var pieces: Array = [[parts[0], colour], [parts[1].substr(0, keep), tint], [parts[1].substr(keep), colour], [parts[2], colour]]
			if not word.contains(GLUE) and _is_key(parts[1]) and tints[k] == null:
				# A number with words after it ("90%까지입니다"): only the number and its unit are gold.
				var cut := 0
				while cut < parts[1].length() and "0123456789+-.,%×~/".contains(parts[1][cut]): cut += 1
				if cut < parts[1].length() and parts[1].substr(cut).begins_with("초"): cut += 1
				if cut > 0 and cut < parts[1].length():
					pieces = [[parts[0], colour], [parts[1].substr(0, cut), accent], [parts[1].substr(cut), colour], [parts[2], colour]]
			if word.contains(GLUE):
				# Words glued to a number (2026-10-29 user: "4초마다 운석을 55%" was all gold): only the parts with digits are gold,
				# the others keep their own colour (or the term's).
				pieces = []
				var glued := word.split(GLUE)
				for g in glued.size():
					var part: String = glued[g]
					var own: Variant = CardText.keyword_colour(part)
					var part_tint: Color = accent if _is_key(part) else (under_tint if under_left > 0 and under_tint != null else (own if own != null else colour))
					pieces.append([part, part_tint])
					if g < glued.size() - 1: pieces.append([GLUE, colour])
			if in_aside:
				for piece: Array in pieces: piece[1] = ASIDE
				if word.contains(")"): in_aside = false
			for piece: Array in pieces:
				if String(piece[0]) == "": continue
				canvas.draw_string(font, Vector2(piece_x, y), String(piece[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(piece[1], colour.a))
				piece_x += font.get_string_size(String(piece[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			var word_end := x + term_span(font, word, _key_in(word, under_term.get_slice(" ", under_term.get_slice_count(" ") - 1)), size).y if under_left == 1 else x
			x += font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + space
			if under_left > 0:
				under_left -= 1
				if under_left == 0:
					# The term's underline (dotted feel: a thin line in its colour) and its hover box.
					canvas.draw_line(Vector2(under_start, y + 3.0), Vector2(word_end, y + 3.0), Color(tint, 0.85 * colour.a), TERM_UNDERLINE_WIDTH, true)
					(hits as Array).append([Rect2(under_start, y - float(size), word_end - under_start, float(size) + 6.0), under_term])
		y += step
