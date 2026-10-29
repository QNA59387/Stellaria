extends SubViewportContainer
## A small live field for the game guide (user request 2026-10-29: "GIF처럼 상황을 만들어서"): the real RunState and World, drawn as
## in play. Nothing here touches a real run.
##   move   -- staged: the ship weaves, the gun fires on its own, meteors break and drop orbs the ship gathers
##   shield -- staged: a huge shot is stopped whole by the shield; with the shield down the next shots take health
##   ult    -- practice: the player moves and fires the ultimate with its key (no gun); `done` once used
##   dash   -- practice: a laser meteor fires at the ship; the player dashes across the beam (a dash is not invincible); `done` once
##             the ship has crossed a burning beam
##   boss   -- the final boss as a black silhouette, unknown until met

const State = preload("res://scripts/core/run_state.gd")
const World = preload("res://scripts/combat/world.gd")
const VIEW := Vector2(520, 420) # the part of the field shown
const CENTRE := Vector2(640, 380)
const LOOP := {"move": 7.0, "shield": 5.0}
const SILHOUETTE := "shader_type canvas_item;\nvoid fragment() { vec4 c = texture(TEXTURE, UV); COLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.05, 0.4, c.a)); }"

var scene := "move"
var state: RefCounted
var world: Node2D
var view: SubViewport
var t := 0.0
var done := false # a practice scene was carried out
var _laser: Dictionary = {}
var _fired := 0
var _dash_from := 0.0 # where the ship was when the dash began (x)
var _since_done := 0.0

func _init(scene_name: String, box: Vector2) -> void:
	scene = scene_name
	stretch = true
	custom_minimum_size = box
	size = box
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	view = SubViewport.new()
	view.size = Vector2i(box)
	view.size_2d_override = Vector2i(VIEW)
	view.size_2d_override_stretch = true
	view.transparent_bg = scene == "boss"
	add_child(view)
	if scene == "boss":
		var shade := ShaderMaterial.new()
		shade.shader = Shader.new()
		shade.shader.code = SILHOUETTE
		material = shade

func _ready() -> void:
	_start()

func _app() -> Node:
	return get_tree().root.get_node("App")

func _start() -> void:
	t = 0.0
	_fired = 0
	state = State.new()
	state.setup(_app().source_catalog, 11)
	state.apply_ship("orion")
	state.spawning = false
	state.treasure_next = INF
	state.target_mode = "ship"
	state.player = CENTRE + Vector2(0, 110)
	state.bounce_box = Rect2(CENTRE - VIEW * 0.5, VIEW)
	state.tutorial_safe = true # the ship never dies on a guide page (health stops at 1)
	match scene:
		"move":
			for k in 3:
				var e: Dictionary = state.spawn_enemy(CENTRE + Vector2(-150 + 150 * k, -120), [0, 1, 2][k])
				e.velocity = Vector2.ZERO; e.speed = 0.0; e.hp = 18.0; e.max_hp = 18.0
		"dash":
			# The mid boss's rock-to-rock laser (a tether), drawn across the middle: always on, no timing to catch.
			var left: Dictionary = state.spawn_enemy(CENTRE + Vector2(-VIEW.x * 0.5 + 34.0, -20.0), 0)
			var right: Dictionary = state.spawn_enemy(CENTRE + Vector2(VIEW.x * 0.5 - 34.0, -20.0), 0)
			for rock: Dictionary in [left, right]:
				rock.velocity = Vector2.ZERO; rock.speed = 0.0; rock.hp = 1e9; rock.max_hp = 1e9; rock.boss_summoned = true; rock.attack = 999.0
			var beam: Dictionary = state.BossSpecial.beam(state, left, left.pos, right.pos, 0.0, 999.0, 14) # 999: the shield takes it whole
			beam.tether = true; beam.child_uid = int(right.id); beam.hit_cooldown = 0.0
			beam.source = 13 # drawn in the mid boss's laser colour (an ordinary rock has none)
			_laser = {"y": CENTRE.y - 20.0}
			state.player = CENTRE + Vector2(0, 110)
		"shield":
			state.shield = 40.0
			state.player = CENTRE + Vector2(0, 40)
		"ult":
			for k in 5:
				var e: Dictionary = state.spawn_enemy(CENTRE + Vector2(-180 + 90 * k, -110 + 40 * (k % 2)), [0, 1, 6, 2, 0][k])
				e.velocity = Vector2.ZERO; e.speed = 0.0; e.hp = 400.0; e.max_hp = 400.0; e.attack = 999.0
			state.ult_charge = 0.0 # fills 20% a second from the moment the page opens
		"boss":
			state.elapsed = 400.0
			state.mid_boss_spawned = true
			state.final_due = -1.0
			state.player = CENTRE + Vector2(0, 2000) # off the picture: only the boss is shown
			state.invincible = 1e9
	if world == null:
		world = World.new()
		world.name = "World"
		view.add_child(world)
		world.full_hit_numbers = true
		world.bind(state)
	else:
		world.reset_preview(state)
	if scene == "boss":
		state.BossFlow._call(state, 14) # the final boss, at once
		var backdrop := world.get_node_or_null("Backdrop")
		if backdrop != null: backdrop.visible = false
	view.canvas_transform = Transform2D(0.0, Vector2.ONE, 0.0, -(CENTRE - VIEW * 0.5))

func _physics_process(dt: float) -> void:
	if state == null or not is_visible_in_tree(): return
	t += dt
	if LOOP.has(scene) and t >= float(LOOP[scene]):
		_start()
		return
	var move := Vector2.ZERO
	var firing := true
	state.hp = maxf(state.hp, state.max_hp * 0.4) # never dies on the page
	match scene:
		"move":
			move = Vector2(cos(t * 1.4), sin(t * 2.0) * 0.4)
		"shield":
			var times := [0.6, 2.4, 3.2, 4.0]
			if _fired < times.size() and t >= float(times[_fired]):
				state.hostile.append({"pos": state.player + Vector2(-230, 0), "velocity": Vector2(420, 0), "age": 0.0,
					"radius": 16.0 if _fired == 0 else 6.0, "damage": 9999.0 if _fired == 0 else 8.0, "source": 6})
				_fired += 1
		"ult", "dash":
			# Practice: the player's own keys; the gun stays quiet.
			firing = false
			move = Input.get_vector("move_left", "move_right", "move_up", "move_down")
			if Input.is_action_just_pressed("dash"):
				_dash_from = state.player.y
				state.try_dash(move, state.player + (move if move != Vector2.ZERO else Vector2.RIGHT) * 200.0)
			if scene == "ult":
				# The gauge fills 20% a second (full in 5 s -- just as far back as 오리온's rewind reaches).
				state.ult_charge = minf(state.Ultimates.MAX, state.ult_charge + state.Ultimates.MAX * 0.2 * dt)
				if Input.is_action_just_pressed("ultimate") and state.try_ultimate(): done = true
			else:
				# Crossing the beam inside a dash.
				var beam_y := float(_laser.y)
				if float(state.dash_time) > 0.0 and signf(_dash_from - beam_y) != signf(state.player.y - beam_y): done = true
				if state.shield <= 0.0 and float(state.get("shield_lock")) > 2.0: state.shield_lock = 2.0 # it comes back soon here
		"boss":
			firing = false
			state.invincible = 1e9
	state.advance_frame(dt, move, state.player + Vector2(0, -200), firing)
	if scene != "boss":
		var bounds := Rect2(CENTRE - VIEW * 0.5 + Vector2(30, 30), VIEW - Vector2(60, 60))
		state.player = state.player.clamp(bounds.position, bounds.end)
	if scene == "boss":
		var boss: Dictionary = state.BossFlow.current(state)
		if not boss.is_empty():
			boss.hp = maxf(float(boss.hp), 1.0)
			boss.pos = CENTRE + Vector2(0, 10) # held in the middle of the picture
