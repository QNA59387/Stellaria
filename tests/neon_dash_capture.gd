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
var animate := false
var mode := ""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): prefix = args[0]
	animate = args.size() > 1 and args[1] == "anim"
	mode = args[1] if args.size() > 1 else ""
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
	if mode == "everything":
		# Every neon meteor on one big sheet, still and as a short animation.
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		root.size = Vector2i(2400, 1350)
		back.size = Vector2(2400, 1350)
		await process_frame
		sheet = "everything"
		for i in 3: await process_frame
		canvas.queue_redraw()
		await process_frame
		back_layer.queue_redraw(); glow_layer.queue_redraw()
		await process_frame
		await process_frame
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://validation/%s-everything.png" % prefix))
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://validation/anim"))
		for frame in 60:
			elapsed = 1.0 + float(frame) / 24.0
			canvas.queue_redraw()
			await process_frame
			back_layer.queue_redraw(); glow_layer.queue_redraw()
			await process_frame
			await process_frame
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://validation/anim/%s-everything-%03d.png" % [prefix, frame]))
		print("EVERYTHING ", prefix)
		quit()
		return
	if animate:
		# Animation frames (24 per second, 3 seconds) of the all-meteors sheet and the dash sheet.
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://validation/anim"))
		for name: String in ["all", "dash", "comet", "turn", "heavy"]:
			sheet = name
			for frame in (108 if name == "comet" or name == "turn" else 72):
				elapsed = 1.0 + float(frame) / 24.0
				canvas.queue_redraw()
				await process_frame
				back_layer.queue_redraw(); glow_layer.queue_redraw()
				await process_frame
				await process_frame
				root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://validation/anim/%s-%s-%03d.png" % [prefix, name, frame]))
			print("ANIMATED ", prefix, "-", name)
		quit()
		return
	for name: String in ["dash", "kinds", "all", "comet", "heavy"]:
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
	elif sheet == "comet": _paint_comet()
	elif sheet == "turn": _paint_comet_turn()
	elif sheet == "heavy": _paint_heavy()
	elif sheet == "everything": _paint_everything()
	elif sheet == "all": _paint_all()
	else: _paint_kinds()

func _paint_dash() -> void:
	# Same relation as the game: drawn radius = logic radius * 1.4; the lane is as wide as the
	# meteor (2 * logic radius) and starts at its tail.
	for row in 2:
		var chain := row == 1
		var y := 200.0 + 300.0 * row
		var logic := 14.0 if chain else 21.0
		var radius := logic * 1.18 * 1.6
		NeonSpecials.dash(canvas, glow, Vector2(260, y), radius, 0.0, chain, elapsed, 3, 0.0)
		var heading := Vector2(560, y).angle_to_point(Vector2(800, y - 60))
		var start := Vector2(560, y) - Vector2.from_angle(heading) * NeonSpecials.tail_reach(radius, chain)
		NeonSpecials.charge_lane(canvas, glow, start, Vector2(900, y - 85), logic * 1.6 * 2.0, NeonSpecials.colour_of(chain), elapsed)
		NeonSpecials.dash(canvas, glow, Vector2(560, y), radius, heading, chain, elapsed, 5, 0.0, true, false)
		NeonSpecials.dash(canvas, glow, Vector2(1060, y), radius, 0.0, chain, elapsed, 7, 0.0, false, true)

func _paint_kinds() -> void:
	# Original names (config.py METEORS): 궤도, 공허 지뢰, 산탄 / 레이저, 충격파, 증폭 / 프리즘, 부화.
	var order := [23, 16, 8, 9, 25, 10, 17, 21, 24, 20, 22, 15]
	var names := ["궤도", "공허 지뢰", "산탄", "레이저", "충격파", "증폭", "프리즘", "부화", "보물", "혜성", "저격", "중력 렌즈"]
	var font: Font = preload("res://assets/fonts/BMHANNAPro.ttf")
	for i in order.size():
		var kind: int = order[i]
		var center := Vector2(170 + 310 * (i % 4), 110 + 235 * (i / 4))
		var enemy := {"id": 11 + i, "kind": kind, "pos": center, "radius": 30.0, "age": 2.0, "satellites": [1.0, 1.0, 1.0], "support_timer": 1.0, "attack": 0.4, "hatch_count": 0, "warning": 0.5 if kind == 22 else 0.0, "velocity": Vector2(-240, 70), "laser": 0.0, "prism_age": 2.0 + elapsed}
		NeonKinds.draw(canvas, glow, enemy, center, 30.0 * 1.4, 0.8 + float(i) + (elapsed - 1.37) * 0.3, elapsed, center + Vector2(200, 0), 0.0)
		var label := "%d. %s" % [i + 1, names[i]]
		canvas.draw_string(font, center + Vector2(-100, 105), label, HORIZONTAL_ALIGNMENT_CENTER, 200, 22, Color(0.92, 0.96, 1.0))

## Every neon-drawn meteor together (original names): the three ordinary sizes, 분열, 돌진,
## 연쇄 돌진 and the eight NeonKinds.
func _paint_all() -> void:
	var font: Font = preload("res://assets/fonts/BMHANNAPro.ttf")
	var cells := [
		{"name": "소형", "size": "small"}, {"name": "일반(중형)", "size": "medium"}, {"name": "대형", "size": "large"},
		{"name": "돌진", "dash": false}, {"name": "연쇄 돌진", "dash": true},
	]
	var order := [23, 16, 8, 9, 25, 10, 17, 21, 24, 20, 22, 15]
	var names := ["궤도", "공허 지뢰", "산탄", "레이저", "충격파", "증폭", "프리즘", "부화", "보물", "혜성", "저격", "중력 렌즈"]
	for i in order.size(): cells.append({"name": names[i], "kind": order[i]})
	for i in cells.size():
		var cell: Dictionary = cells[i]
		var center := Vector2(130 + 255 * (i % 5), 80 + 170 * (i / 5))
		if cell.has("size"):
			var radius := {"small": 20.0, "medium": 32.0, "large": 46.0}[cell.size] as float
			NeonGem.draw(canvas, glow, center, radius * 1.4, 0.8 + float(i) + (elapsed - 1.37) * 0.3, cell.size, 11 + i)
		elif cell.has("dash"):
			NeonSpecials.dash(canvas, glow, center, 42.0 * (14.0 / 21.0 if cell.dash else 1.0), -0.3, cell.dash, elapsed, 3 + i, 0.0)
		else:
			var kind: int = cell.kind
			var enemy := {"id": 11 + i, "kind": kind, "pos": center, "radius": 30.0, "age": 2.0, "satellites": [1.0, 1.0, 1.0], "support_timer": 1.0, "attack": 0.4, "hatch_count": 0, "warning": 0.5 if kind == 22 else 0.0, "velocity": Vector2(-240, 70), "laser": 0.0, "prism_age": 2.0 + elapsed}
			NeonKinds.draw(canvas, glow, enemy, center, 30.0 * 1.4, 0.8 + float(i) + (elapsed - 1.37) * 0.3, elapsed, center + Vector2(200, 0), 0.0)
		canvas.draw_string(font, center + Vector2(-100, 82), cell.name, HORIZONTAL_ALIGNMENT_CENTER, 200, 22, Color(0.92, 0.96, 1.0))

## The comet and the damage trail it leaves: same spacing, lifetime and drawing as the game
## (run_state/special_enemies trails, world.gd), the comet flying left to right.
func _paint_comet() -> void:
	var font: Font = preload("res://assets/fonts/BMHANNAPro.ttf")
	var speed := 260.0
	var t := fposmod(elapsed - 1.0, 5.0)
	var r := 23.0
	var start_x := 60.0
	var y_at := 360.0
	var comet_x := start_x + speed * t
	var spacing := maxf(16.0, r * 1.35)
	var trails: Array = []
	var k := 0
	while start_x + float(k) * spacing <= comet_x:
		var x := start_x + float(k) * spacing
		var life := 4.095 - (comet_x - x) / speed
		if life > 0.0: trails.append({"pos": Vector2(x, y_at), "radius": r, "life": life, "owner": 5})
		k += 1
	NeonKinds.draw_trails(canvas, glow, trails, elapsed, {5: Vector2(comet_x, y_at)})
	var enemy := {"id": 5, "kind": 20, "pos": Vector2(comet_x, y_at), "radius": r, "age": 2.0, "velocity": Vector2(speed, 0.0)}
	NeonKinds.draw(canvas, glow, enemy, Vector2(comet_x, y_at), r * 1.18, 0.8 + t * 0.3, elapsed, Vector2(comet_x + 200.0, y_at), 0.0)
	canvas.draw_string(font, Vector2(40, 60), "혜성 - 지나간 자리의 피해 구역 (수명 4.1초)", HORIZONTAL_ALIGNMENT_LEFT, 800, 22, Color(0.92, 0.96, 1.0))

## The comet flying a curve (a circle, then it straightens out): head, tail streak and the damage
## ribbon all follow the turn. Positions are re-derived from the same path for the whole trail.
func _paint_comet_turn() -> void:
	var font: Font = preload("res://assets/fonts/BMHANNAPro.ttf")
	var speed := 260.0
	var radius_path := 210.0
	var omega := speed / radius_path
	var centre := Vector2(640, 390)
	var t := elapsed - 1.0
	var r := 23.0
	var spacing := maxf(16.0, r * 1.35)
	var step := spacing / speed
	# Points are laid down at fixed times and stay where they are, like the game's trail.
	var trails: Array = []
	for n in int(t / step) + 1:
		var emitted := float(n) * step
		var life := 4.095 - (t - emitted)
		if life > 0.0:
			trails.append({"pos": centre + Vector2.from_angle(omega * emitted - PI * 0.5) * radius_path, "radius": r, "life": life, "owner": 7})
	NeonKinds.draw_trails(canvas, glow, trails, elapsed, {7: centre + Vector2.from_angle(omega * t - PI * 0.5) * radius_path})
	var head := centre + Vector2.from_angle(omega * t - PI * 0.5) * radius_path
	var velocity := Vector2.from_angle(omega * t) * speed
	var enemy := {"id": 5, "kind": 20, "pos": head, "radius": r, "age": 2.0, "velocity": velocity}
	NeonKinds.draw(canvas, glow, enemy, head, r * 1.18, 0.8 + t * 0.3, elapsed, head + velocity, 0.0)
	canvas.draw_string(font, Vector2(40, 60), "혜성 - 회전할 때의 머리와 트레일", HORIZONTAL_ALIGNMENT_LEFT, 800, 22, Color(0.92, 0.96, 1.0))

## The eight heavier designs at their real in-game size (logic radius * 1.18).
func _paint_heavy() -> void:
	var font: Font = preload("res://assets/fonts/BMHANNAPro.ttf")
	var entries := [[6, "단발", 22.0], [7, "연사", 24.0], [12, "폭발", 23.0], [18, "맥동 성핵", 32.0], [19, "시공 도약", 24.0], [13, "성간 파쇄자", 57.0], [14, "종말의 관측자", 65.0], [26, "급속 돌진체", 100.0]]
	for i in entries.size():
		var kind: int = entries[i][0]
		var radius: float = entries[i][2]
		var center := Vector2(160 + 320 * (i % 4), 180 + 360 * (i / 4))
		var enemy := {"id": 11 + i, "kind": kind, "pos": center, "radius": radius, "age": 2.0, "phase": 2, "rotation": elapsed * 0.4, "attack": 0.4 + fposmod(elapsed, 1.0), "warning": 0.0, "velocity": Vector2(260, 0), "dash": 0.0, "hp": 10}
		if kind == 18:
			# The 3.4 s pulse cycle: the volley goes out at 0, the charge (warning) runs 2.5-3.4.
			var t := fposmod(elapsed - 1.0, 3.4)
			enemy.attack = maxf(0.0, 2.5 - t)
			enemy.warning = (3.4 - t) if t >= 2.5 else 0.0
		NeonKinds.draw(canvas, glow, enemy, center, radius * 1.18, 0.8 + float(i) + (elapsed - 1.37) * 0.3, elapsed, center + Vector2(300, 0), 0.0)
		canvas.draw_string(font, center + Vector2(-100, 160), "%s" % entries[i][1], HORIZONTAL_ALIGNMENT_CENTER, 200, 22, Color(0.92, 0.96, 1.0))

## One enemy record with believable state for drawing `kind`.
func _dummy_enemy(kind: int, radius: float, index: int, centre: Vector2) -> Dictionary:
	var enemy := {"id": 11 + index, "kind": kind, "pos": centre, "radius": radius, "age": 2.0, "phase": 2, "rotation": elapsed * 0.4, "attack": 0.4 + fposmod(elapsed, 1.0), "warning": 0.0, "velocity": Vector2(260, 0), "dash": 0.0, "hp": 10, "satellites": [1.0, 1.0, 1.0], "support_timer": 1.0, "hatch_count": 0, "laser": 0.0, "prism_age": 2.0 + elapsed}
	if kind == 18:
		var t := fposmod(elapsed - 1.0, 3.4)
		enemy.attack = maxf(0.0, 2.5 - t)
		enemy.warning = (3.4 - t) if t >= 2.5 else 0.0
	if kind == 22: enemy.warning = 0.5
	if kind == 19:
		# The 3 s teleport cycle: calm for 1.8 s, a 1.2 s warning, then it lands at the marked spot
		# (the sheet swaps the two spots each cycle).
		var t := fposmod(elapsed - 1.0, 3.0)
		var cycle := int(floorf((elapsed - 1.0) / 3.0))
		var a := centre + Vector2(-80, 24)
		var b := centre + Vector2(80, -24)
		enemy.pos = a if cycle % 2 == 0 else b
		enemy.aim = b if cycle % 2 == 0 else a
		enemy.attack = 3.0 - t
		enemy.warning = (3.0 - t) if t >= 1.8 else 0.0
		if t < 1.8: enemy.attack = 3.0 - t
	return enemy

func _paint_everything() -> void:
	var font: Font = preload("res://assets/fonts/BMHANNAPro.ttf")
	var entries := [
		["소형", -1, 12.0], ["일반", -2, 21.0], ["대형", -3, 35.0], ["돌진", 4, 21.0], ["연쇄 돌진", 5, 14.0],
		["단발", 6, 22.0], ["연사", 7, 24.0], ["산탄", 8, 27.0], ["레이저", 9, 29.0], ["증폭", 10, 34.0], ["폭발", 12, 23.0],
		["성간 파쇄자", 13, 57.0], ["종말의 관측자", 14, 65.0], ["중력 렌즈", 15, 29.0], ["공허 지뢰", 16, 22.0], ["프리즘", 17, 26.0],
		["맥동 성핵", 18, 32.0], ["시공 도약", 19, 24.0], ["혜성", 20, 23.0], ["부화", 21, 32.0], ["저격", 22, 23.0], ["궤도", 23, 40.0],
		["보물", 24, 20.0], ["충격파", 25, 30.0], ["급속 돌진체", 26, 100.0]]
	for i in entries.size():
		var kind: int = entries[i][1]
		var radius: float = entries[i][2]
		var cell_centre := Vector2(170 + 340 * (i % 7), 150 + 330 * (i / 7))
		var body := radius * 1.18
		var turn := 0.8 + float(i) + (elapsed - 1.37) * 0.3
		if kind < 0:
			NeonGem.draw(canvas, glow, cell_centre, body, turn, {-1: "small", -2: "medium", -3: "large"}[kind], 11 + i)
		elif kind == 4 or kind == 5:
			NeonSpecials.dash(canvas, glow, cell_centre, body, 0.0, kind == 5, elapsed, 3 + i, 0.0)
		else:
			var dummy := _dummy_enemy(kind, radius, i, cell_centre)
			var here: Vector2 = dummy.pos
			NeonKinds.draw(canvas, glow, dummy, here, body, turn, elapsed, here + Vector2(300, 0), 0.0)
		canvas.draw_string(font, cell_centre + Vector2(-120, 172), "%s" % entries[i][0], HORIZONTAL_ALIGNMENT_CENTER, 240, 24, Color(0.92, 0.96, 1.0))
