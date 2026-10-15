extends SceneTree
## Five hostile-bullet looks side by side (user request 2026-10-15), hidden and silent:
##   godot --path . --audio-driver Dummy --disable-vsync -s tests/bullet_samples_capture.gd -- <prefix>
## <prefix>-bullets.png: per style a 5x enlargement, then flight at game size over a dark and a bright
## nebula patch, then a stream of twelve.
const NeonBullet = preload("res://scripts/ui/neon_bullet.gd")
const NeonGem = preload("res://scripts/ui/neon_gem.gd")

var canvas: Node2D
var glow_layer: Node2D
var glow := NeonGem.empty_glow()
var elapsed := 1.2

func _initialize() -> void: call_deferred("capture")

func capture() -> void:
	var prefix := "bullets"
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): prefix = args[0]
	root.size = Vector2i(1280, 720)
	var back := ColorRect.new()
	back.color = Color(0.03, 0.025, 0.09)
	back.size = Vector2(1280, 720)
	root.add_child(back)
	canvas = Node2D.new()
	canvas.draw.connect(_paint)
	root.add_child(canvas)
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow_layer = Node2D.new()
	glow_layer.material = additive
	glow_layer.draw.connect(func() -> void: NeonGem.draw_glow(glow_layer, glow))
	root.add_child(glow_layer)
	for i in 3: await process_frame
	canvas.queue_redraw()
	await process_frame
	glow_layer.queue_redraw()
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://validation/%s-bullets.png" % prefix))
	print("CAPTURED ", prefix, "-bullets")
	quit()

func _paint() -> void:
	glow = NeonGem.empty_glow()
	var font: Font = preload("res://assets/fonts/BMHANNAPro.ttf")
	# A bright nebula patch (the hardest background) behind the right-hand part of each row.
	for row in 5:
		var y := 70.0 + 140.0 * row
		canvas.draw_rect(Rect2(660, y - 58, 620, 116), Color(0.62, 0.30, 0.78, 0.55))
		canvas.draw_rect(Rect2(660, y - 58, 310, 116), Color(0.20, 0.45, 0.90, 0.45))
		canvas.draw_string(font, Vector2(14, y - 40), NeonBullet.NAMES[row], HORIZONTAL_ALIGNMENT_LEFT, 240, 22, Color(0.92, 0.96, 1.0))
		# 5x enlargement (radius 5 -> 25).
		NeonBullet.draw(canvas, glow, row, Vector2(130, y + 10), Vector2.RIGHT, 25.0, elapsed)
		# Game size, flying right and down-left, over dark ground.
		NeonBullet.draw(canvas, glow, row, Vector2(330, y), Vector2.RIGHT, 5.0, elapsed)
		NeonBullet.draw(canvas, glow, row, Vector2(430, y + 20), Vector2(-1, 0.4).normalized(), 5.0, elapsed + 0.2)
		NeonBullet.draw(canvas, glow, row, Vector2(530, y - 10), Vector2(0.3, 1).normalized(), 5.0, elapsed + 0.4)
		# Over the bright patch and as a stream (a ring volley's worth of spacing).
		for k in 12:
			var x := 690.0 + 48.0 * float(k)
			NeonBullet.draw(canvas, glow, row, Vector2(x, y + 22.0 * sin(float(k) * 0.9)), Vector2.RIGHT, 5.0, elapsed + 0.1 * float(k))
