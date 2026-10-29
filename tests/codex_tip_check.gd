extends SceneTree
## The codex hover box next to the card one (not in the suite): validation/codex_tip.png.
func _initialize() -> void: call_deferred("go")
func go() -> void:
	var Rich = load("res://scripts/ui/rich.gd")
	var CT = load("res://scripts/ui/card_text.gd")
	var back := ColorRect.new(); back.color = Color(0.03, 0.04, 0.09); back.size = Vector2(1280, 720)
	root.add_child(back)
	var label: RichTextLabel = Rich.label("7초마다 유성 6개\n광역 피해 800%", 22)
	label.position = Vector2(40, 40); label.size = Vector2(400, 80)
	root.add_child(label)
	label.set("hover_term", "광역 피해")
	label.set("hover_text", CT.explain_on(null, "광역 피해", {"description": "광역 피해 800%"}))
	var tip: Control = label._make_custom_tooltip("")
	tip.position = Vector2(40, 140)
	root.add_child(tip)
	label.set("hover_term", "냉기 지대"); label.set("hover_text", CT.explain(null, "냉기 지대"))
	var tip2: Control = label._make_custom_tooltip("")
	tip2.position = Vector2(420, 140)
	root.add_child(tip2)
	for i in 8: await process_frame
	root.get_texture().get_image().get_region(Rect2i(0, 0, 1200, 420)).save_png("res://validation/codex_tip.png")
	print("CODEXTIP ", tip.custom_minimum_size)
	quit()
