extends SceneTree
## Space theme (user direction 2026-10-13): the drawing code runs for every meteor kind and
## every HUD element without a script error, buffs appear as icons with a clock sweep and a
## hover text, and the HUD stays inside the logical 1280x720 screen.
## Headless: this proves that the draw code executes, not how it looks.
const State = preload("res://scripts/core/run_state.gd")
const Visuals = preload("res://scripts/ui/visuals.gd")
const Shapes = preload("res://scripts/ui/meteor_shapes.gd")
const TimerIcon = preload("res://scripts/ui/timer_icon.gd")
const Info = preload("res://scripts/ui/info_panel.gd")
var checks := 0
var failures := 0
var draws := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func frames(count: int = 3) -> void:
	for i in count: await process_frame

func polygon_area(polygon: PackedVector2Array) -> float:
	var twice := 0.0
	for i in polygon.size(): twice += polygon[i].cross(polygon[(i + 1) % polygon.size()])
	return absf(twice) * 0.5

func verify() -> void:
	var app: Node = root.get_node("App")
	var screen := Rect2(0,0,1280,720)

	# --- Assets: present, readable before the editor imports them, cached.
	for name: String in ["glow","flare"]:
		var sprite := Visuals.texture(name)
		check(sprite != null and sprite.get_width() >= 256 and Visuals.texture(name) == sprite,"theme sprite %s loads and is cached" % name)
	check(Visuals.texture("no_such_sprite") == null,"a missing sprite is reported as null, not as an error")
	var fallback: Font = load("res://assets/fonts/Pretendard-Medium.ttf")
	check(Visuals.number_font(fallback) != null,"the number font loads or falls back")
	check(
		FileAccess.file_exists("res://assets/theme/CREDITS.md")
		and FileAccess.file_exists("res://assets/fonts/OFL-Orbitron.txt")
		and FileAccess.file_exists("res://assets/fonts/OFL-Pretendard.txt"),
		"asset credits and font licences are in the project"
	)
	for weight: String in ["Medium", "SemiBold", "Bold"]:
		check(load("res://assets/fonts/Pretendard-%s.ttf" % weight) != null,"Pretendard %s loads" % weight)
	var spread: Array = []
	for i in 200: spread.append(Visuals.noise(i,5))
	check(spread.min() >= 0.0 and spread.max() < 1.0 and spread.max()-spread.min() > 0.8 and Visuals.noise(7,3) == Visuals.noise(7,3),"the per-meteor noise is stable and spread over 0..1")

	# --- Meteor art: six carved shapes per size, no fan from the middle, few deep craters.
	var shapes_ok := true
	var silhouettes := {}
	for size: String in Shapes.SIZES:
		var set_of: Array = Shapes.variants(size)
		shapes_ok = shapes_ok and set_of.size() == 6 and Shapes.variants(size) == set_of
		for shape: Dictionary in set_of:
			var outline: PackedVector2Array = shape.outline
			silhouettes[str(outline)] = true
			var longest := 0.0
			var shortest := 9.0
			for point: Vector2 in outline:
				longest = maxf(longest, point.length()); shortest = minf(shortest, point.length())
			shapes_ok = shapes_ok and outline.size() >= 8 and outline.size() <= 14 and is_equal_approx(longest, 1.0) and shortest >= 0.66
			# The rim is a ring of cut faces; inside it lie three to seven broad faces.
			var inner_faces: Array = shape.faces.slice(outline.size())
			shapes_ok = shapes_ok and shape.ridges.size() == outline.size() and inner_faces.size() >= 3 and inner_faces.size() <= 7
			# No corner is shared by every inner face: they do not converge on one spot (a fan).
			if inner_faces.size() > 3:
				var shared: Array = Array(inner_faces[0].polygon)
				for face: Dictionary in inner_faces: shared = shared.filter(func(corner: Vector2) -> bool: return Array(face.polygon).has(corner))
				shapes_ok = shapes_ok and shared.is_empty()
			# Inner faces lean different ways (that is what the light reads).
			var leans := {}
			for face: Dictionary in inner_faces: leans[str((face.lean as Vector2).snapped(Vector2(0.01, 0.01)))] = true
			shapes_ok = shapes_ok and leans.size() == inner_faces.size()
			shapes_ok = shapes_ok and shape.corners.size() % 3 == 0 and shape.corners.size() == shape.facing.size() and shape.corners.size() == shape.shade.size()
			for i in shape.corners.size(): shapes_ok = shapes_ok and shape.corners[i].length() <= 1.0001 and shape.facing[i].length() < 1.0
			var count: int = shape.craters.size()
			shapes_ok = shapes_ok and count >= int(Shapes.CRATER_COUNT[size][0]) and count <= int(Shapes.CRATER_COUNT[size][1])
			for i in count:
				var spot: Vector2 = shape.craters[i][0]
				var crater_size: float = shape.craters[i][1]
				shapes_ok = shapes_ok and spot.length() + crater_size * 1.3 <= 0.7201
				for j in i: shapes_ok = shapes_ok and spot.distance_to(shape.craters[j][0]) >= (crater_size + float(shape.craters[j][1])) * 1.32 - 0.0001
	check(shapes_ok,"every shape: 8-14 rim points with a ring of cut faces, inner faces that lean differently and do not all meet in one point, separate craters inside")
	check(silhouettes.size() == 18,"eighteen different silhouettes")
	var coverage_ok := true
	var gradients_ok := true
	for size: String in Shapes.SIZES:
		for shape: Dictionary in Shapes.variants(size):
			var covered := 0.0
			for face: Dictionary in shape.faces: covered += polygon_area(face.polygon)
			coverage_ok = coverage_ok and absf(covered - polygon_area(shape.outline)) < 0.0001
			# Every face faces outward like a ball at its middle, and its direction still curves
			# across it (corners differ), so light forms a gradient over the face.
			var corner := 0
			for face: Dictionary in shape.faces:
				var span: int = (face.polygon.size() - 2) * 3
				gradients_ok = gradients_ok and shape.facing[corner].distance_to(shape.facing[corner + 1]) > 0.001
				var middle := Vector2.ZERO
				for point: Vector2 in face.polygon: middle += point
				middle /= float(face.polygon.size())
				if middle.length() > 0.25: gradients_ok = gradients_ok and (face.lean as Vector2).dot(middle) > 0.0
				corner += span
	check(coverage_ok,"facet areas cover every silhouette exactly, without lost surface area")
	check(gradients_ok,"every face faces outward like a ball and curves across its width on all 18 shapes")
	check(absf(Shapes.BASE.small.h - Shapes.BASE.medium.h) > 0.2 and absf(Shapes.BASE.medium.h - Shapes.BASE.large.h) > 0.2 and absf(Shapes.BASE.small.h - Shapes.BASE.large.h) > 0.1,"the three sizes have clearly different colours (mint, coral, blue-lavender)")
	# Crater geometry: the wall faces inward (so its far side takes the light), the floor is flat and dark.
	var hollow := {"corners": PackedVector2Array(), "facing": PackedVector2Array(), "shade": PackedFloat32Array(), "faces": [], "craters": [], "ridges": []}
	Shapes._add_crater(hollow, Vector2.ZERO, 0.2, 1.0, 0.0)
	var wall_inward := true
	var floor_dark := true
	var lip_outward := true
	var parts := {}
	for i in hollow.corners.size():
		# The three parts are told apart by how much they are darkened.
		var dim: float = hollow.shade[i]
		parts[snappedf(dim, 0.01)] = true
		if is_equal_approx(dim, 1.14): lip_outward = lip_outward and hollow.facing[i].dot(hollow.corners[i]) > 0.0 and hollow.corners[i].length() >= 0.17
		elif is_equal_approx(dim, 0.90): wall_inward = wall_inward and hollow.facing[i].dot(hollow.corners[i]) < 0.0 and hollow.facing[i].length() > 0.5
		else: floor_dark = floor_dark and hollow.facing[i] == Vector2.ZERO and dim <= 0.80 and hollow.corners[i].length() <= 0.105
	floor_dark = floor_dark and parts.size() == 3
	check(wall_inward and floor_dark and lip_outward,"a crater has an outward lip, an inward wall and a flat dark floor")
	# One meteor in the frame mesh: inside its collision circle, same result for the same id.
	var built := Shapes.empty_mesh()
	Shapes.append(built, Vector2(400,300), 30.0, "large", 4242, 0.4, Shapes.BASE.large)
	var inside: bool = built.points.size() > 150 and built.points.size() % 3 == 0 and built.colors.size() == built.points.size() and built.uvs.size() == built.points.size()
	for i in built.points.size(): inside = inside and built.points[i].distance_to(Vector2(400,300)) <= 30.01 and built.uvs[i].length() < 1.0
	check(inside,"a meteor is drawn inside its collision radius and every point carries a surface direction")
	var again := Shapes.empty_mesh()
	Shapes.append(again, Vector2(400,300), 30.0, "large", 4242, 0.4, Shapes.BASE.large)
	check(again.points == built.points and again.colors == built.colors and again.uvs == built.uvs,"the same id gives the same meteor")
	var other := Shapes.empty_mesh()
	Shapes.append(other, Vector2(400,300), 30.0, "large", 4243, 0.4, Shapes.BASE.large)
	check(other.points != built.points,"another id gives another meteor")
	# Turning: the surface directions turn with the meteor, so the light stays in the upper right.
	var quarter := Shapes.empty_mesh()
	Shapes.append(quarter, Vector2(400,300), 30.0, "large", 4242, 0.4 + PI / 2, Shapes.BASE.large)
	var turned_ok: bool = quarter.uvs.size() == built.uvs.size()
	for i in built.uvs.size(): turned_ok = turned_ok and quarter.uvs[i].is_equal_approx(built.uvs[i].rotated(PI / 2)) and (quarter.points[i] - Vector2(400,300)).is_equal_approx((built.points[i] - Vector2(400,300)).rotated(PI / 2))
	check(turned_ok,"a quarter turn of the meteor turns every point and its surface direction by the same quarter turn")
	var mirrored := Shapes.empty_mesh()
	Shapes.append(mirrored, Vector2.ZERO, 30.0, "large", 4242 + Shapes.VARIANTS, 0.0, Shapes.BASE.large)
	var straight := Shapes.empty_mesh()
	Shapes.append(straight, Vector2.ZERO, 30.0, "large", 4242, 0.0, Shapes.BASE.large)
	var mirror_ok: bool = mirrored.uvs.size() == straight.uvs.size()
	for i in straight.uvs.size(): mirror_ok = mirror_ok and is_equal_approx(mirrored.points[i].x, -straight.points[i].x) and is_equal_approx(mirrored.uvs[i].x, -straight.uvs[i].x) and is_equal_approx(mirrored.uvs[i].y, straight.uvs[i].y)
	check(mirror_ok,"a mirrored meteor mirrors its surface directions as well")
	# Highlights and bloom only toward the star; the dark outline only on the far side.
	var rim_ok: bool = built.rim.size() >= 2
	for i in range(0, built.rim.size(), 2): rim_ok = rim_ok and (((built.rim[i] + built.rim[i+1]) * 0.5) - Vector2(400,300)).normalized().dot(Shapes.LIGHT) > 0.2
	var edge_ok: bool = built.edge.size() >= 2 and built.edge.size() < Shapes.variants("large")[4242 % 6].outline.size() * 2
	for i in range(0, built.edge.size(), 2): edge_ok = edge_ok and (((built.edge[i] + built.edge[i+1]) * 0.5) - Vector2(400,300)).normalized().dot(Shapes.LIGHT) < 0.3
	check(rim_ok and edge_ok,"sharp highlights lie on the side that faces the star, the dark outline on the other side; no outline all around")
	var glow_ok: bool = built.glows.size() >= 1 and built.glows.size() <= 4
	for spot: Array in built.glows:
		var offset: Vector2 = (spot[0] as Vector2) - Vector2(400,300)
		# Either the halo around the meteor (wide, faint, centred) or bloom on an edge facing the star.
		var halo: bool = offset.length() < 30.0 * 0.2 and float(spot[1]) > 30.0 and (spot[2] as Color).a <= 0.25
		glow_ok = glow_ok and (halo or offset.normalized().dot(Shapes.LIGHT) > 0.5)
	check(glow_ok,"one faint halo around the meteor plus a few blooms on edges facing the star")
	var plain := Shapes.empty_mesh()
	Shapes.append(plain, Vector2(400,300), 30.0, "large", 4242, 0.4, Shapes.BASE.large, 0.0, false)
	check(plain.rim.is_empty() and plain.glows.is_empty() and plain.points == built.points,"the form is the same without highlights")
	check(ResourceLoader.exists("res://shaders/rocklight.gdshader") and not ResourceLoader.exists("res://shaders/space.gdshader") and FileAccess.file_exists("res://shaders/disabled/space.gdshader"),"the rock light shader is active; the old backdrop shader is kept aside")
	# --- Clock sweep of the icon.
	var icon := TimerIcon.new()
	icon.size = Vector2(46,46)
	icon.remaining = 1.0
	check(icon.sweep_points(Vector2(23,23),20).is_empty(),"a full timer has no dark wedge")
	icon.remaining = 0.75
	var wedge := icon.sweep_points(Vector2(23,23),20)
	check(wedge.size() >= 4 and wedge[0] == Vector2(23,23) and wedge[1].is_equal_approx(Vector2(23,3)) and wedge[wedge.size()-1].is_equal_approx(Vector2(43,23)),"a quarter gone: the wedge runs from twelve to three o'clock, clockwise")
	icon.remaining = 0.5
	wedge = icon.sweep_points(Vector2(23,23),20)
	check(wedge[wedge.size()-1].is_equal_approx(Vector2(23,43)) and Array(wedge).slice(1).all(func(p: Vector2) -> bool: return p.x >= 22.99),"half gone: it ends at six o'clock and stays on the right half")
	icon.remaining = 0.0
	wedge = icon.sweep_points(Vector2(23,23),20)
	check(wedge.size() > 30 and wedge[wedge.size()-1].is_equal_approx(Vector2(23,3)),"time over: the wedge closes the circle")
	icon.update(2.0,"x"); check(icon.remaining == 1.0 and icon.caption == "x","values are clamped")
	icon.free()

	# --- The run screen draws every kind of thing.
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	run.set_physics_process(false)
	var s: RefCounted = run.state
	s.spawning = false; s.treasure_next = INF; s.hp = 1e9; s.max_hp = 1e9
	var world: Node2D = run.get_node("World")
	world.draw.connect(func() -> void: draws += 1)
	var index := 0
	for kind in 27:
		if kind in State.BossFlow.KINDS: continue
		var enemy: Dictionary = s.spawn_enemy(Vector2(120+(index%8)*140,170+int(index/8.0)*150),kind)
		enemy.speed = 0.0; enemy.warning = 0.5 if kind in [9,12,16,18,19,22,25] else float(enemy.get("warning",0.0))
		enemy.hp = float(enemy.max_hp)*0.5
		index += 1
	var tiny: Dictionary = s.spawn_enemy(Vector2(1100,600),1); tiny.radius = 3.0; tiny.hatchling = true
	for i in State.Effects.BUFFS.size(): s.buff_pickups.append({"pos":Vector2(200+i*90,640),"kind":State.Effects.BUFFS.keys()[i],"life":10.0})
	s.gems.append({"pos":Vector2(300,500),"value":6,"velocity":Vector2.ZERO,"attract":0.0})
	s.gems.append({"pos":Vector2(340,500),"value":200,"velocity":Vector2.ZERO,"attract":0.0})
	s.fire_bullet(s.player,Vector2.RIGHT,1.0)
	s.hostile.append({"pos":Vector2(700,300),"velocity":Vector2(50,0),"age":0.0,"radius":5.0,"damage":0.0,"source":6})
	s.invincible = 1.0
	run._update_hud(); await frames(4)
	check(draws >= 2,"the world drew itself with all 25 ordinary kinds, pickups, crystals and shots (%d draws)" % draws)
	check(world.rock_layer.show_behind_parent and world.edge_layer.show_behind_parent and world.rock_layer.material is ShaderMaterial and world.rock_mesh.points.size() > 600,"all meteor bodies are one mesh behind the rest of the world")
	var backdrop: CanvasLayer = world.backdrop_layer
	check(backdrop.layer < 0 and backdrop.get_node("Base") is ColorRect and (backdrop.get_node_or_null("Picture") == null) == (Visuals.texture(world.BACKGROUND_NAME) == null) and run.get_node("HUD").layer > backdrop.layer,"the backdrop is a fixed layer below the world and the HUD; no procedural backdrop is drawn")
	var picture: TextureRect = backdrop.get_node_or_null("Picture")
	check(picture == null or (picture.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED and picture.get_global_rect().encloses(Rect2(0,0,1280,720))),"a backdrop picture fills the screen without distortion")
	check(world.glow_layer != null and world.glow_layer.material.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD and world.glow_layer.get_parent() == world and not world.glows.is_empty(),"bright spots go to an additive pass inside the world, not to the HUD layer")
	check(run.get_node("HUD") is CanvasLayer and not run.get_node("HUD").is_ancestor_of(world.glow_layer),"the HUD is a separate layer above the world")
	# A shot that lands flashes briefly on the side facing the ship and is gone a moment later.
	var struck: Dictionary = s.enemies[0]
	s.feedback.emit("hit_enemy",struck.pos)
	check(world.impacts.size() == 1 and world.hit_glow.has(int(struck.id)) and world.impacts[0].pos.distance_to(struck.pos) <= float(struck.radius) and world.flashes.all(func(f: Dictionary) -> bool: return f.kind != "hit_enemy"),"a hit adds one flash on the meteor's surface")
	var facing_ship: Vector2 = Vector2(struck.pos).direction_to(s.player)
	check(world.impacts[0].away.is_equal_approx(facing_ship) and is_equal_approx(float(world.impacts[0].life),world.IMPACT_TIME) and world.IMPACT_TIME >= 0.05 and world.IMPACT_TIME <= 0.12,"the flash faces the ship and lasts a tenth of a second")
	for i in 40: s.feedback.emit("hit_enemy",struck.pos)
	check(world.impacts.size() <= 24,"many hits at once are capped")
	world._process(0.3) # the white hit flash lasts 0.24 s (user request 2026-10-17)
	check(world.impacts.is_empty() and world.hit_glow.is_empty(),"flashes and the brighter rim end by themselves")
	s.enemies.clear(); s.elapsed = 180.0; s.mid_boss_spawned = false
	var boss: Dictionary = State.BossFlow.begin(s,13); boss.pos = Vector2(640,300); boss.warning = 0.4; boss.phase = 2
	var before := draws
	run._update_hud(); await frames(4)
	check(draws > before and run.boss_health.visible,"the mid boss and its bar draw")
	s.enemies.clear(); s.encounter_stage = "ordinary"; s.final_boss_spawned = false
	boss = State.BossFlow.begin(s,14); boss.pos = Vector2(640,300); boss.phase = 3
	before = draws
	run._update_hud(); await frames(4)
	check(draws > before,"the final boss draws")
	s.enemies.clear(); s.encounter_stage = "ordinary"

	# --- HUD content.
	s.hp = 82.0; s.max_hp = 100.0; s.shield = 12.4; s.stats.shield = 60.0; s.shield_lock = 0.0
	s.xp = 30.0; s.next_xp = 90; s.level = 12; s.elapsed = 328.0; s.score = 12430; s.kills = 77; s.combo = 0
	run._update_hud()
	check(run.health_text.text == "82 / 100" and run.shield_text.text == "13 / 60" and run.experience_text.text.ends_with("30 / 90"),"bars carry their values")
	check(run.level_text.text == "Lv 12" and run.clock_text.text == "05:28" and run.score_text.text == "SCORE  12,430" and run.combo_text.text == "KILLS  77" and run.combo_bar.modulate.a == 0.0,"level, clock, score and kills; no combo bar without a combo")
	s.combo = 30; s.combo_timer = 1.25; s.shield_lock = 1.5
	run._update_hud()
	check(run.combo_text.text == "COMBO  30   ×1.3" and run.combo_bar.value == 1.25 and run.combo_bar.modulate.a == 1.0 and run.shield_text.text == "재충전 1.5초","a combo shows its multiplier and timer; a locked shield shows the wait")

	# --- Buff icons instead of text.
	check(run.buff_icons.is_empty() and run.effects_status.text == "","no buff: no icon and no text line")
	s.active_buffs["overcharge"] = 10.0; s.active_buffs["rapid"] = 6.0; s.phase_charges = 2; s.card_rerolls = 1
	run._update_hud(); await frames()
	check(run.buff_icons.size() == 3 and run.buff_row.get_child_count() == 3,"three active buffs show three icons")
	check(not run.effects_status.text.contains("과충전") and not run.effects_status.text.contains("위상") and run.effects_status.text.contains("재추첨 1회"),"buff names are no longer written out; other notices stay")
	var over: Control = run.buff_icons["overcharge"]
	check(over.glyph == "overcharge" and over.color == Visuals.BUFF_COLORS.overcharge and is_equal_approx(over.remaining,1.0) and over.tooltip_text.begins_with("강화 사격: 10초 동안 공격력 +100%") and over.tooltip_text.contains("남은 시간 10.0초"),"the icon knows its buff; hovering names it with its effect and the time left")
	check(is_equal_approx(run.buff_icons["rapid"].remaining,0.5),"half of the base time left shows half a clock")
	check(run.buff_icons["phase"].caption == "×2" and run.buff_icons["phase"].remaining == 1.0 and run.buff_icons["phase"].tooltip_text.begins_with("무적: "),"phase guards show their count without a clock")
	check(over.mouse_filter == Control.MOUSE_FILTER_PASS and over.get_global_rect().size.x >= 40 and screen.encloses(over.get_global_rect()),"icons can be hovered and are on screen")
	s.active_buffs["overcharge"] = 13.5
	run._update_hud()
	s.active_buffs["overcharge"] = 6.75
	run._update_hud()
	check(is_equal_approx(over.remaining,0.5),"a refreshed buff is measured against its longest time")
	s.active_buffs.erase("overcharge"); s.active_buffs.erase("rapid"); s.phase_charges = 0
	run._update_hud(); await frames()
	check(run.buff_icons.is_empty() and run.buff_row.get_child_count() == 0 and run.buff_peaks.is_empty(),"icons disappear with their buffs")

	# --- Timed skills at the bottom left.
	var nova: Dictionary = s.pool.filter(func(card: Dictionary) -> bool: return String(card.effect) == "nova")[0]
	s.owned[nova.id] = 1; s.stats.nova = 1.0; s.special_timer = 6.0
	run._update_hud(); await frames()
	check(run.skill_icons.size() == 1 and is_equal_approx(run.skill_icons["nova"].remaining,0.75) and run.skill_icons["nova"].caption == "2.0" and run.skill_icons["nova"].tooltip_text.begins_with(String(nova.name)+": "),"an owned timed skill shows its cooldown; the clock clears as it comes closer")
	check(screen.encloses(run.skill_row.get_global_rect()) and run.skill_row.get_global_rect().position.y > 500,"skill icons sit at the bottom left")

	# --- Layout.
	var fits := true
	for node: Control in [run.health,run.shield_bar,run.experience,run.level_text,run.clock_text,run.score_text,run.combo_text,run.combo_bar,run.key_row,run.buff_row,run.boss_status]:
		fits = fits and screen.encloses(node.get_global_rect())
	check(fits,"every HUD element is inside 1280x720")
	# HUD layout of 2026-10-15: vitals bottom centre, the experience bar along the bottom edge, timer and score on top.
	check(run.health.get_global_rect().position.y > 590 and run.experience.get_global_rect().position.y > 690 and not run.health.get_global_rect().intersects(run.experience.get_global_rect()) and not run.clock_text.get_global_rect().intersects(run.score_text.get_global_rect()) and run.clock_text.get_global_rect().end.y < 70,"vitals bottom centre, experience bar along the bottom, clock and score on top without overlap")
	var pause: Button = run.key_row.find_child("PauseButton",true,false)
	var hint_icons: Array = run.key_row.find_children("*","Control",true,false).filter(func(n: Node) -> bool: return n.get_script() == TimerIcon)
	check(pause != null and pause.focus_mode == Control.FOCUS_NONE and run.key_row.get_child_count() == 6 and run.key_row.get_global_rect().position.y > 620,"six key hints at the bottom right; the pause one is a mouse-only button")
	check(hint_icons.size() == 6 and hint_icons.map(func(n: Control) -> String: return n.glyph) == ["move","mouse","odds","book","pause","dash"] and hint_icons[2].tooltip_text == "P: 카드 확률" and pause.tooltip_text == "ESC: 일시정지","each hint is an icon with its key and meaning on hover")
	pause.pressed.emit()
	check(run.state.paused and run.modal_kind == "pause","the ESC cap pauses")
	run._resume()
	run.queue_free(); await frames()
	check(not app.tutorial_mode,"fixture left no tutorial flag")
	print("THEME_RENDER checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
