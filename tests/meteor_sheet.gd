extends Node2D
## Debug sheets for the meteor art (user briefs of 2026-10-14). Used by
## tests/theme_prototype_capture.gd; not part of the game.
##  - "sample": one large meteor in three states side by side (base colour and form,
##    directional light, light with bloom), enlarged on top and at real gameplay size below,
##    plus the same meteor turned to four angles to show that the light stays in the upper right.
##  - "variants": the six shapes of each size class, enlarged and at gameplay size.
const MeteorShapes = preload("res://scripts/ui/meteor_shapes.gd")
const Visuals = preload("res://scripts/ui/visuals.gd")
const GAME_RADIUS := {"small": 12.0, "medium": 21.0, "large": 35.0}
const SHEET_RADIUS := {"small": 34.0, "medium": 52.0, "large": 72.0}

var mode := "sample"
var lit := true
var show_colliders := false
var with_backdrop := true
var sample_seed := 2
# One body layer per light state: 0 base only, 1 lit.
var bodies: Array[Node2D] = []
var meshes: Array = []
var lines: Node2D
var glow_layer: Node2D
var edge_meshes: Array = []
var circles: Array = []

func _ready() -> void:
	for state in 2:
		var body := Node2D.new()
		var material := ShaderMaterial.new()
		material.shader = load("res://shaders/rocklight.gdshader")
		material.set_shader_parameter("light", float(state))
		body.material = material
		body.draw.connect(_draw_body.bind(state))
		add_child(body)
		bodies.append(body)
		meshes.append(MeteorShapes.empty_mesh())
	lines = Node2D.new()
	lines.draw.connect(_draw_lines)
	add_child(lines)
	glow_layer = Node2D.new()
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow_layer.material = additive
	glow_layer.draw.connect(_draw_glow)
	add_child(glow_layer)

func refresh() -> void:
	queue_redraw()
	for body: Node2D in bodies: body.queue_redraw()
	lines.queue_redraw(); glow_layer.queue_redraw()

## Places one meteor. `state`: 0 base form only, 1 lit, 2 lit with highlights and bloom.
func _place(at: Vector2, radius: float, size: String, seed_value: int, turn: float, state: int) -> void:
	var target: Dictionary = meshes[mini(state, 1)]
	var before: int = target.glows.size()
	MeteorShapes.append(target, at, radius, size, seed_value, turn, MeteorShapes.BASE[size], 0.0, state >= 1)
	if state < 2:
		# No bloom in this state: drop the glow spots this meteor added.
		target.glows.resize(before)
	circles.append([at, radius])

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("05061a") if with_backdrop else Color(0.16, 0.17, 0.22))
	if with_backdrop:
		var picture := Visuals.texture("background")
		if picture != null: draw_texture_rect(picture, Rect2(0, 0, 1280, 720), false)
	meshes = [MeteorShapes.empty_mesh(), MeteorShapes.empty_mesh()]
	circles.clear()
	if mode == "sample":
		# Top: the same large meteor, enlarged four times, in the three states.
		for state in 3: _place(Vector2(230.0 + state * 330.0, 235.0), 140.0, "large", sample_seed, 0.6, state)
		# Middle: the same at real gameplay size.
		for state in 3: _place(Vector2(230.0 + state * 330.0, 470.0), GAME_RADIUS.large, "large", sample_seed, 0.6, state)
		# Bottom: lit, turned in steps of a quarter turn, at twice the gameplay size.
		for step in 6: _place(Vector2(160.0 + step * 150.0, 610.0), GAME_RADIUS.large * 2.0, "large", sample_seed, 0.6 + step * TAU / 6.0, 2)
		# Right: a medium and a small one for the colour comparison, enlarged and real size.
		_place(Vector2(1150, 300), 84.0, "medium", 1, 0.3, 2)
		_place(Vector2(1150, 430), GAME_RADIUS.medium, "medium", 1, 0.3, 2)
		_place(Vector2(1150, 520), 48.0, "small", 4, 1.1, 2)
		_place(Vector2(1150, 610), GAME_RADIUS.small, "small", 4, 1.1, 2)
		return
	var rows := [["small", 110.0], ["medium", 260.0], ["large", 450.0]]
	for row: Array in rows:
		var size := String(row[0])
		for index in MeteorShapes.VARIANTS: _place(Vector2(150.0 + index * 196.0, float(row[1])), SHEET_RADIUS[size], size, index, index * 0.9 + 0.3, 2 if lit else 0)
	var x := 90.0
	for size: String in MeteorShapes.SIZES:
		for index in MeteorShapes.VARIANTS:
			_place(Vector2(x, 640.0), GAME_RADIUS[size], size, index + (MeteorShapes.VARIANTS if index % 2 == 1 else 0), index * 1.7, 2 if lit else 0)
			x += GAME_RADIUS[size] * 2.0 + 16.0

func _draw_body(state: int) -> void:
	var mesh: Dictionary = meshes[state]
	var points: PackedVector2Array = mesh.points
	if points.is_empty(): return
	var order := PackedInt32Array()
	order.resize(points.size())
	for i in points.size(): order[i] = i
	RenderingServer.canvas_item_add_triangle_array(bodies[state].get_canvas_item(), order, points, mesh.colors, mesh.uvs)

func _draw_lines() -> void:
	for mesh: Dictionary in meshes:
		if mesh.edge.size() >= 2: lines.draw_multiline_colors(mesh.edge, mesh.edge_colors, 1.6, true)
		if mesh.rim.size() >= 2: lines.draw_multiline_colors(mesh.rim, mesh.rim_colors, 1.5, true)
	if show_colliders:
		for circle: Array in circles: lines.draw_arc(circle[0], float(circle[1]), 0, TAU, 64, Color(0.2, 1.0, 0.4, 0.9), 1.0, true)
	# Arrow toward the star (upper right).
	var from := Vector2(1150, 110)
	var to := from + MeteorShapes.LIGHT * 70.0
	lines.draw_line(from, to, Color(1.0, 0.8, 0.5), 3.0, true)
	lines.draw_colored_polygon(PackedVector2Array([to + MeteorShapes.LIGHT * 14.0, to + MeteorShapes.LIGHT.orthogonal() * 8.0, to - MeteorShapes.LIGHT.orthogonal() * 8.0]), Color(1.0, 0.8, 0.5))

func _draw_glow() -> void:
	for mesh: Dictionary in meshes:
		for spot: Array in mesh.glows: Visuals.glow(glow_layer, spot[0], float(spot[1]), spot[2])
