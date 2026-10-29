extends SceneTree
## One look at the coloured hover box (not in the suite).
func _initialize() -> void: call_deferred("go")
func go() -> void:
	var CardText = load("res://scripts/ui/card_text.gd")
	var card := {"name": "빙결 장판", "description": "4초마다 운석을 {slow} 느리게 하는 냉기 지대 생성", "effect": "freeze"}
	var tip: Control = load("res://scripts/ui/rich_tip.gd").make("%s: %s  ·  %.0f초마다 발동" % [card.name, CardText.live(null, card), 3.0])
	var back := ColorRect.new(); back.color = Color(0.02, 0.03, 0.08); back.size = Vector2(700, 200)
	root.add_child(back)
	tip.position = Vector2(20, 20)
	root.add_child(tip)
	for i in 10: await process_frame
	root.get_texture().get_image().get_region(Rect2i(0, 0, 700, 200)).save_png("res://validation/rich_tip.png")
	quit()
