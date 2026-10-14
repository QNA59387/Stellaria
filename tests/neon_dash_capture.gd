extends SceneTree
## Close-up sheet of the neon dash meteors (돌진, 연쇄 돌진) in their three states — drifting,
## charging with the danger lane, dashing — plus 분열, at a large size for art review.
## Run hidden and silent; writes validation/<prefix>.png.
const NeonSpecials = preload("res://scripts/ui/neon_specials.gd")
const NeonGem = preload("res://scripts/ui/neon_gem.gd")

var canvas: Node2D
var glow_layer: Node2D
var glow := NeonGem.empty_glow()
var prefix := "neon-dash-sheet"
var elapsed := 1.37

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): prefix = args[0]
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(1280, 720)
	var back := ColorRect.new()
	back.color = Color(0.03, 0.025, 0.09)
	back.size = Vector2(1280, 720)
	root.add_child(back)
	canvas = Node2D.new()
	canvas.draw.connect(_paint)
	root.add_child(canvas)
	glow_layer = Node2D.new()
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow_layer.material = additive
	glow_layer.draw.connect(func() -> void: NeonGem.draw_glow(glow_layer, glow))
	root.add_child(glow_layer)
	for i in 3: await process_frame
	canvas.queue_redraw(); glow_layer.queue_redraw()
	await process_frame
	await process_frame
	var image := root.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("res://validation/%s.png" % prefix))
	print("CAPTURED ", prefix)
	quit()

func _paint() -> void:
	glow = NeonGem.empty_glow()
	for row in 2:
		var chain := row == 1
		var y := 200.0 + 300.0 * row
		NeonSpecials.dash(canvas, glow, Vector2(260, y), 46.0, 0.0, chain, elapsed, 3, 0.0)
		NeonSpecials.charge_lane(canvas, glow, Vector2(560, y), Vector2(800, y - 60), (30.0 + 16.0) * 2.0, NeonSpecials.colour_of(chain), elapsed)
		NeonSpecials.dash(canvas, glow, Vector2(560, y), 46.0, Vector2(560, y).angle_to_point(Vector2(800, y - 60)), chain, elapsed, 5, 0.0, true, false)
		NeonSpecials.dash(canvas, glow, Vector2(1060, y), 46.0, 0.0, chain, elapsed, 7, 0.0, false, true)
	NeonSpecials.split(canvas, glow, Vector2(1180, 60), 30.0, 0.7, 4, 0.0)
	glow_layer.queue_redraw()
