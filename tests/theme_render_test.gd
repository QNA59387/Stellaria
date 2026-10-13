extends SceneTree
## Space theme (user direction 2026-10-13): the drawing code runs for every meteor kind and
## every HUD element without a script error, buffs appear as icons with a clock sweep and a
## hover text, and the HUD stays inside the logical 1280x720 screen.
## Headless: this proves that the draw code executes, not how it looks.
const State = preload("res://scripts/core/run_state.gd")
const Visuals = preload("res://scripts/ui/visuals.gd")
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

func verify() -> void:
	var app: Node = root.get_node("App")
	var screen := Rect2(0,0,1280,720)

	# --- Assets: present, readable before the editor imports them, cached.
	for name: String in ["glow","flare"]:
		var sprite := Visuals.texture(name)
		check(sprite != null and sprite.get_width() >= 256 and Visuals.texture(name) == sprite,"theme sprite %s loads and is cached" % name)
	check(Visuals.texture("no_such_sprite") == null,"a missing sprite is reported as null, not as an error")
	var fallback: Font = load("res://assets/fonts/BMHANNAPro.ttf")
	check(Visuals.number_font(fallback) != null,"the number font loads or falls back")
	check(FileAccess.file_exists("res://assets/theme/CREDITS.md") and FileAccess.file_exists("res://assets/fonts/OFL-Orbitron.txt"),"asset credits and the font licence are in the project")
	var spread: Array = []
	for i in 200: spread.append(Visuals.noise(i,5))
	check(spread.min() >= 0.0 and spread.max() < 1.0 and spread.max()-spread.min() > 0.8 and Visuals.noise(7,3) == Visuals.noise(7,3),"the per-meteor noise is stable and spread over 0..1")

	# --- Meteor look: fixed per id, different between ids, craters inside and apart.
	var first: Dictionary = Visuals.layout(4242, 11)
	check(Visuals.layout(4242, 11) == first and first.inner.size() == 6 and first.craters.size() >= 2 and first.craters.size() <= 4,"the same meteor id always gives the same facets and craters")
	var distinct := {}
	var craters_ok := true
	for id in range(1, 121):
		var look: Dictionary = Visuals.layout(id, 11)
		distinct[str(look.inner) + str(look.craters.size())] = true
		for i in look.craters.size():
			var spot: Vector2 = look.craters[i][0]
			var size: float = look.craters[i][1]
			craters_ok = craters_ok and spot.length() + size <= 0.70 and size >= 0.15 and size <= 0.24
			for j in i:
				craters_ok = craters_ok and spot.distance_to(look.craters[j][0]) >= (size + float(look.craters[j][1])) * 1.2 - 0.0001
		for reach: float in look.inner: craters_ok = craters_ok and reach >= 0.46 and reach <= 0.61
	check(distinct.size() >= 110,"different ids give different looks (%d of 120 distinct)" % distinct.size())
	check(craters_ok,"craters stay inside the top face and do not overlap; facet reach stays in its range")
	# One meteor in the mesh for the shader: triangles only, colour kept, outline flagged, normals short of 1.
	var outline := PackedVector2Array()
	for i in 11: outline.append(Vector2(400,300) + Vector2.from_angle(i * TAU / 11.0) * 30.0 * (0.8 + 0.2 * absf(sin(float(7 * 7 + i * 13)))))
	var built := {"points": PackedVector2Array(), "colors": PackedColorArray(), "uvs": PackedVector2Array()}
	var spots: Array = []
	Visuals.rock_mesh(built, Vector2(400,300), 30.0, outline, Color8(71,159,255), 4242, 0.4, spots)
	var sound: bool = built.points.size() > 60 and built.points.size() % 3 == 0 and built.colors.size() == built.points.size() and built.uvs.size() == built.points.size()
	var on_edge := 0
	for i in built.points.size():
		sound = sound and built.uvs[i].length() <= 0.95 and built.points[i].distance_to(Vector2(400,300)) <= 30.01
		if built.colors[i].a == 1.0:
			on_edge += 1
			sound = sound and outline.has(built.points[i])
	check(sound and on_edge >= 22,"a meteor becomes a triangle mesh inside its collision radius, with the outline flagged for the rim light")
	var again := {"points": PackedVector2Array(), "colors": PackedColorArray(), "uvs": PackedVector2Array()}
	Visuals.rock_mesh(again, Vector2(400,300), 30.0, outline, Color8(71,159,255), 4242, 0.4, [])
	check(again.points == built.points and again.uvs == built.uvs,"the same meteor builds the same mesh")
	check(not spots.is_empty() and spots.all(func(spot: Array) -> bool: return (spot[0] - Vector2(400,300)).normalized().dot((Visuals.STAR_POSITION - Vector2(400,300)).normalized()) > 0.7),"only the rim that faces the star blooms")
	check(ResourceLoader.exists("res://shaders/meteor.gdshader") and ResourceLoader.exists("res://shaders/space.gdshader"),"both shaders are in the project")
	check(Visuals.STAR_POSITION.x > 1280 and Visuals.STAR_POSITION.y < 0,"the star is outside the upper right corner")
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
	check(world.backdrop.show_behind_parent and world.rock_layer.show_behind_parent and world.backdrop.get_index() < world.rock_layer.get_index() and world.rock_layer.material is ShaderMaterial and world.backdrop.material is ShaderMaterial and world.rock_mesh.points.size() > 600,"the backdrop and the meteor mesh are shader layers behind the rest of the world")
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
	world._process(0.2)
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
	check(run.health_text.text == "82 / 100" and run.shield_text.text == "13 / 60" and run.experience_text.text == "30 / 90","bars carry their values")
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
	check(over.glyph == "overcharge" and over.color == Visuals.BUFF_COLORS.overcharge and is_equal_approx(over.remaining,1.0) and over.tooltip_text.begins_with("과충전: 10초 동안 공격력 +50%") and over.tooltip_text.contains("남은 시간 10.0초"),"the icon knows its buff; hovering names it with its effect and the time left")
	check(is_equal_approx(run.buff_icons["rapid"].remaining,0.5),"half of the base time left shows half a clock")
	check(run.buff_icons["phase"].caption == "×2" and run.buff_icons["phase"].remaining == 1.0 and run.buff_icons["phase"].tooltip_text.begins_with("위상: "),"phase guards show their count without a clock")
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
	check(screen.encloses(run.skill_row.get_global_rect()) and run.skill_row.get_global_rect().position.y > 600,"skill icons sit at the bottom left")

	# --- Layout.
	var fits := true
	for node: Control in [run.health,run.shield_bar,run.experience,run.level_text,run.clock_text,run.score_text,run.combo_text,run.combo_bar,run.key_row,run.buff_row,run.boss_status]:
		fits = fits and screen.encloses(node.get_global_rect())
	check(fits,"every HUD element is inside 1280x720")
	check(run.health.get_global_rect().end.y < 60 and run.experience.get_global_rect().end.y < 95 and not run.health.get_global_rect().intersects(run.experience.get_global_rect()) and not run.experience.get_global_rect().intersects(run.score_text.get_global_rect()),"the three top groups do not overlap and stay above the play field")
	var pause: Button = run.key_row.find_child("PauseButton",true,false)
	var hint_icons: Array = run.key_row.find_children("*","Control",true,false).filter(func(n: Node) -> bool: return n.get_script() == TimerIcon)
	check(pause != null and pause.focus_mode == Control.FOCUS_NONE and run.key_row.get_child_count() == 5 and run.key_row.get_global_rect().position.y > 620,"five key hints at the bottom right; the pause one is a mouse-only button")
	check(hint_icons.size() == 5 and hint_icons.map(func(n: Control) -> String: return n.glyph) == ["move","mouse","odds","book","pause"] and hint_icons[2].tooltip_text == "P: 카드 확률" and pause.tooltip_text == "ESC: 일시정지","each hint is an icon with its key and meaning on hover")
	pause.pressed.emit()
	check(run.state.paused and run.modal_kind == "pause","the ESC cap pauses")
	run._resume()
	run.queue_free(); await frames()
	check(not app.tutorial_mode,"fixture left no tutorial flag")
	print("THEME_RENDER checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
