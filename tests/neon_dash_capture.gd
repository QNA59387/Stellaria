extends SceneTree
## Close-up art-review sheets, run hidden and silent:
## <prefix>-dash.png — 돌진 and 연쇄 돌진 drifting, charging (with the danger lane) and dashing,
## plus 분열; <prefix>-kinds.png — the nine special kinds of neon_kinds.gd in a 3x3 grid.
const NeonSpecials = preload("res://scripts/ui/neon_specials.gd")
const NeonGem = preload("res://scripts/ui/neon_gem.gd")
const NeonKinds = preload("res://scripts/ui/neon_kinds.gd")

var canvas: Node2D
var glow_layer: Node2D
var back_layer: Node2D
var glow := NeonGem.empty_glow()
var prefix := "neon-sheet"
var sheet := "dash"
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
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	back_layer = Node2D.new()
	back_layer.material = additive
	back_layer.draw.connect(func() -> void: NeonGem.draw_glow_back(back_layer, glow))
	root.add_child(back_layer)
	canvas = Node2D.new()
	canvas.draw.connect(_paint)
	root.add_child(canvas)
	glow_layer = Node2D.new()
	glow_layer.material = additive
	glow_layer.draw.connect(func() -> void: NeonGem.draw_glow(glow_layer, glow))
	root.add_child(glow_layer)
	for name: String in ["dash", "kinds"]:
		sheet = name
		for i in 3: await process_frame
		canvas.queue_redraw()
		await process_frame
		back_layer.queue_redraw(); glow_layer.queue_redraw()
		await process_frame
		await process_frame
		var image := root.get_texture().get_image()
		image.save_png(ProjectSettings.globalize_path("res://validation/%s-%s.png" % [prefix, name]))
		print("CAPTURED ", prefix, "-", name)
	quit()

func _paint() -> void:
	glow = NeonGem.empty_glow()
	if sheet == "dash": _paint_dash()
	else: _paint_kinds()

func _paint_dash() -> void:
	for row in 2:
		var chain := row == 1
		var y := 200.0 + 300.0 * row
		NeonSpecials.dash(canvas, glow, Vector2(260, y), 46.0, 0.0, chain, elapsed, 3, 0.0)
		NeonSpecials.charge_lane(canvas, glow, Vector2(560, y), Vector2(800, y - 60), (30.0 + 16.0) * 2.0, NeonSpecials.colour_of(chain), elapsed)
		NeonSpecials.dash(canvas, glow, Vector2(560, y), 46.0, Vector2(560, y).angle_to_point(Vector2(800, y - 60)), chain, elapsed, 5, 0.0, true, false)
		NeonSpecials.dash(canvas, glow, Vector2(1060, y), 46.0, 0.0, chain, elapsed, 7, 0.0, false, true)
	NeonSpecials.split(canvas, glow, Vector2(1180, 60), 30.0, 0.7, 4, 0.0)

func _paint_kinds() -> void:
	# Order of the user's sample sheet: 방패, 지뢰, 산탄 / 광선, 소환, 파동 / 증폭, 프리즘, 부화.
	var order := [23, 16, 8, 9, 15, 25, 10, 17, 21]
	for i in order.size():
		var kind: int = order[i]
		var center := Vector2(220 + 420 * (i % 3), 125 + 235 * (i / 3))
		var enemy := {"id": 11 + i, "kind": kind, "pos": center, "radius": 30.0, "age": 2.0, "satellites": [1.0, 1.0, 1.0], "support_timer": 1.0, "attack": 0.4, "hatch_count": 0, "warning": 0.0, "laser": 0.0, "prism_age": 2.0}
		NeonKinds.draw(canvas, glow, enemy, center, 30.0 * 1.4, 0.8 + float(i), elapsed, center + Vector2(200, 0), 0.0)
