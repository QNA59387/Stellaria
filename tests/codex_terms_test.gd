extends SceneTree
## The codex underlines card terms with a hover explanation (user 2026-10-29); every term explains itself without a run.
const CardText = preload("res://scripts/ui/card_text.gd")
const Rich = preload("res://scripts/ui/rich.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void:
	var terms: Array = ["화상", "냉기 지대", "번개 연쇄", "도탄", "파편", "관통", "집중", "체력 높은 운석"]
	for entry: Array in CardText.MORE_TERMS: terms.append(String(entry[2]))
	for term: String in terms:
		check(String(CardText.explain(null, term)) != "", "%s explains itself outside a run" % term)
	var marked := Rich.markup("체력 높은 운석에게 피해 증가, 화상 피해와 공격 속도")
	check(marked.contains("[url=체력 높은 운석][u]") and marked.contains("[url=화상][u]") and marked.contains("[url=공격 속도][u]"), "codex text underlines its terms")
	check(marked.count("[url=") == marked.count("[/url]"), "every underline closes")
	var white := Color(0.86, 0.92, 0.98).to_html(false)
	check(not marked.contains(white), "no underlined term is left in the plain colour")
	var words := "체력 높은 운석에게".split(" ")
	check(CardText.term_colour("체력 높은 운석", CardText.colours(words), 0, 3) != null, "a term always has a colour")
	print("CODEX_TERMS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
