extends Node2D
## Debug sheet for the ordinary meteor art (user brief 2026-10-14): the six shapes of each
## size class side by side, enlarged in the upper rows and at real gameplay size in the bottom
## row, with switches for the starlight, the collision circles and the backdrop.
## Used by tests/theme_prototype_capture.gd; not part of the game.
const MeteorShapes = preload("res://scripts/ui/meteor_shapes.gd")
const Visuals = preload("res://scripts/ui/visuals.gd")
const GAME_RADIUS := {"small": 12.0, "medium": 21.0, "large": 35.0}
const SHEET_RADIUS := {"small": 34.0, "medium": 52.0, "large": 72.0}

var lit := true
var show_colliders := false
var with_backdrop := false
var body: Node2D
var lines: Node2D
var mesh := MeteorShapes.empty_mesh()
var circles: Array = []

func _ready() -> void:
	body = Node2D.new()
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/starlight.gdshader")
	body.material = material
	body.draw.connect(_draw_body)
	add_child(body)
	lines = Node2D.new()
	lines.draw.connect(_draw_lines)
	add_child(lines)

func refresh() -> void:
	body.material.set_shader_parameter("enabled", 1.0 if lit else 0.0)
	queue_redraw(); body.queue_redraw(); lines.queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("05061a") if with_backdrop else Color(0.16, 0.17, 0.22))
	if with_backdrop:
		var picture := Visuals.texture("background")
		if picture != null: draw_texture_rect(picture, Rect2(0, 0, 1280, 720), false)
	mesh = MeteorShapes.empty_mesh()
	circles.clear()
	var rows := [["small", 110.0], ["medium", 260.0], ["large", 450.0]]
	for row: Array in rows:
		var size := String(row[0])
		for index in MeteorShapes.VARIANTS:
			# Seed = index picks shape `index` unmirrored; every one is turned differently.
			var at := Vector2(150.0 + index * 196.0, float(row[1]))
			MeteorShapes.append(mesh, at, SHEET_RADIUS[size], size, index, index * 0.9 + 0.3, MeteorShapes.PALETTES[size], 0.0, lit)
			circles.append([at, SHEET_RADIUS[size]])
	# Bottom row: the same shapes at the size they have in the game, some mirrored.
	var x := 90.0
	for size: String in MeteorShapes.SIZES:
		for index in MeteorShapes.VARIANTS:
			var at := Vector2(x, 640.0)
			MeteorShapes.append(mesh, at, GAME_RADIUS[size], size, index + (MeteorShapes.VARIANTS if index % 2 == 1 else 0), index * 1.7, MeteorShapes.PALETTES[size], 0.0, lit)
			circles.append([at, GAME_RADIUS[size]])
			x += GAME_RADIUS[size] * 2.0 + 16.0

func _draw_body() -> void:
	var points: PackedVector2Array = mesh.points
	if points.is_empty(): return
	var order := PackedInt32Array()
	order.resize(points.size())
	for i in points.size(): order[i] = i
	RenderingServer.canvas_item_add_triangle_array(body.get_canvas_item(), order, points, mesh.colors, mesh.uvs)

func _draw_lines() -> void:
	if mesh.edge.size() >= 2: lines.draw_multiline_colors(mesh.edge, mesh.edge_colors, 1.5, true)
	if mesh.rim.size() >= 2: lines.draw_multiline_colors(mesh.rim, mesh.rim_colors, 1.4, true)
	if show_colliders:
		for circle: Array in circles: lines.draw_arc(circle[0], float(circle[1]), 0, TAU, 48, Color(0.2, 1.0, 0.4, 0.9), 1.0, true)
	# Arrow toward the star (upper right).
	var from := Vector2(1150, 110)
	var to := from + MeteorShapes.LIGHT * 70.0
	lines.draw_line(from, to, Color(1.0, 0.8, 0.5), 3.0, true)
	lines.draw_colored_polygon(PackedVector2Array([to + MeteorShapes.LIGHT * 14.0, to + MeteorShapes.LIGHT.orthogonal() * 8.0, to - MeteorShapes.LIGHT.orthogonal() * 8.0]), Color(1.0, 0.8, 0.5))
