extends SceneTree
## Every underlined term's hover box as the game draws it on a card (not in the suite): validation/term_boxes_<k>.png.
const CardView = preload("res://scripts/ui/card_view.gd")
func _initialize() -> void: call_deferred("go")
func go() -> void:
	var CT = load("res://scripts/ui/card_text.gd")
	var terms: Array = ["화상", "냉기 지대", "번개 연쇄", "도탄", "파편", "관통", "집중", "가까운"]
	for e: Array in CT.MORE_TERMS:
		if not terms.has(String(e[2])): terms.append(String(e[2]))
	var per := 18
	for page in range(0, terms.size(), per):
		var part := terms.slice(page, page + per)
		var canvas := Control.new()
		canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var back := ColorRect.new(); back.color = Color(0.03, 0.04, 0.09); back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(back); root.add_child(canvas)
		canvas.draw.connect(func() -> void:
			var font := canvas.get_theme_default_font()
			var tops := [12.0, 12.0, 12.0]
			for i in part.size():
				var column := tops.find(tops.min())
				var box: Rect2 = CardView.term_box(canvas, font, Vector2(14.0 + float(column) * 350.0 + 70.0, tops[column]), String(part[i]), String(CT.explain_on(null, String(part[i]), {"description": "7초마다 유성 6개
광역 피해 800%"})))
				tops[column] = box.end.y + 10.0)
		for f in 6: await process_frame
		root.get_texture().get_image().save_png("res://validation/term_boxes_%d.png" % (page / per + 1))
		canvas.queue_free(); back.queue_free()
		await process_frame
	print("TERMBOXES ", terms.size())
	quit()
