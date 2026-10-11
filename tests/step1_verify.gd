extends SceneTree

var failures := 0
var checks := 0

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)

func all_text(node: Node) -> String:
	var parts: Array[String] = []
	for child: Node in node.get_children():
		if child is Label or child is Button:
			parts.append(String(child.text))
		parts.append(all_text(child))
	return "\n".join(parts)

func run_checks() -> void:
	var scene := load("res://scenes/run.tscn") as PackedScene
	var run = scene.instantiate()
	root.add_child(run)
	await process_frame
	run.set_physics_process(false)

	run.state.discovered = {0: true, 3: true}
	run._show_codex()
	var locked_text := all_text(run.modal_column)
	check(run.state.paused and run.modal_kind == "codex", "codex pauses the run")
	check(locked_text.contains("일반  HP 24  속도 95  점수 100"), "discovered normal meteor details")
	check(locked_text.contains("분열  HP 50  속도 90  점수 180"), "discovered split meteor details")
	check(not locked_text.contains("소형  HP"), "undiscovered small meteor remains hidden")
	check(not locked_text.contains("대형  HP"), "undiscovered large meteor remains hidden")
	check(not locked_text.contains("보물  HP"), "undiscovered treasure meteor remains hidden")
	check(locked_text.count("직접 처치하면 해금") == 25, "all twenty-five undiscovered entries including bosses stay locked")

	run._resume()
	run.state.discovered = {0: true, 1: true, 2: true, 3: true, 4: true, 5: true, 6: true, 7: true, 8: true, 9: true, 10: true, 11: true, 12: true, 15: true, 16: true, 17: true, 18: true, 19: true, 20: true, 21: true, 22: true, 23: true, 24: true, 25: true, 26: true}
	run.state.discovered[13] = true
	run.state.discovered[14] = true
	run._show_codex()
	var unlocked_text := all_text(run.modal_column)
	for name: String in ["일반", "소형", "대형", "분열", "돌진", "연쇄 돌진", "단발", "연사", "산탄", "레이저", "증폭", "가속", "폭발", "중력 렌즈", "공허 지뢰", "프리즘", "맥동 성핵", "시공 도약", "혜성", "부화", "저격", "궤도", "보물", "충격파", "급속 돌진체"]:
		check(unlocked_text.contains(name + "  HP"), "unlocked meteor details: " + name)
	check(not unlocked_text.contains("???"), "fully discovered basic codex has no locked entry")

	run._resume()
	var common_card: Dictionary = {}
	for card: Dictionary in run.state.pool:
		if String(card.id) == "power_0":
			common_card = card
			break
	check(not common_card.is_empty(), "common test card exists")
	run.state.cards.clear()
	run.state.cards.append(common_card)
	run._show_cards()
	var card_text := all_text(run.modal_column)
	check(card_text.contains("[일반] 항성 화력 증폭"), "card button includes tier and name")
	check(card_text.contains("공격력 + 12%"), "card button includes effect description")
	check(card_text.contains("[0/5]"), "card button includes stack progress")

	var longest_card: Dictionary = {}
	for card: Dictionary in run.state.pool:
		if String(card.id) == "nova":
			longest_card = card
			break
	check(not longest_card.is_empty(), "longest test card exists")
	run.state.cards.clear()
	run.state.cards.append(longest_card)
	run._show_cards()
	var longest_button: Button = null
	for child: Node in run.modal_column.get_children():
		if child is Button:
			longest_button = child
			break
	check(longest_button != null, "longest card button exists")
	if longest_button != null:
		check(longest_button.text.contains("\n"), "long card title and description use separate lines")
		check(longest_button.text.contains("8초마다 반경 250에 일반 공격 200% 피해 · 범위 내 적 탄환 제거"), "longest card description remains complete")
		check(longest_button.custom_minimum_size.y >= 84.0, "two-line card button has enough height")

	run.queue_free()
	await process_frame
	print("STEP1_VERIFY: ", "PASS" if failures == 0 else "FAIL", " (", checks, " checks, ", failures, " failures)")
	quit(0 if failures == 0 else 1)

func _initialize() -> void:
	call_deferred("run_checks")
