extends SubViewportContainer
## A small live field for the game guide (user request 2026-10-29: "GIF처럼 상황을 만들어서"): the real RunState and World, drawn as
## in play, playing one short staged scene on a loop. Nothing here touches a real run.
##   move   -- the ship weaves, the gun fires on its own, meteors break and drop orbs the ship gathers
##   dash   -- a laser meteor fires; the ship dashes across the beam (a dash is not invincible) and its shield breaks
##   shield -- a huge shot hits the shield and is stopped whole; the next shots, with the shield down, take health
##   ult    -- the gauge fills and the ship fires its ultimate among meteors

const State = preload("res://scripts/core/run_state.gd")
const World = preload("res://scripts/combat/world.gd")
const VIEW := Vector2(520, 420) # the part of the field shown
const CENTRE := Vector2(640, 380)
const LOOP := {"move": 7.0, "dash": 4.5, "shield": 5.0, "ult": 6.0}

var scene := "move"
var state: RefCounted
var world: Node2D
var view: SubViewport
var t := 0.0
var _laser: Dictionary = {}
var _dashed := false
var _fired := 0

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
	view.transparent_bg = false
	add_child(view)

func _ready() -> void:
	_start()

func _app() -> Node:
	return get_tree().root.get_node("App")

func _start() -> void:
	t = 0.0
	_dashed = false
	_fired = 0
	state = State.new()
	state.setup(_app().source_catalog, 11)
	state.apply_ship("orion")
	state.spawning = false
	state.treasure_next = INF
	state.target_mode = "ship"
	state.player = CENTRE + Vector2(0, 110)
	state.bounce_box = Rect2(CENTRE - VIEW * 0.5, VIEW)
	match scene:
		"move":
			for k in 3:
				var e: Dictionary = state.spawn_enemy(CENTRE + Vector2(-150 + 150 * k, -120), [0, 1, 2][k])
				e.velocity = Vector2.ZERO; e.speed = 0.0; e.hp = 18.0; e.max_hp = 18.0
		"dash":
			_laser = state.spawn_enemy(CENTRE + Vector2(0, -150), 9)
			_laser.velocity = Vector2.ZERO; _laser.speed = 0.0; _laser.hp = 1e9; _laser.max_hp = 1e9
			_laser.screen_time = 5.0; _laser.attack = 0.4
			state.player = CENTRE + Vector2(-150, 60)
			state.shield = 12.0
		"shield":
			state.shield = 40.0
			state.player = CENTRE + Vector2(0, 40)
		"ult":
			for k in 5:
				var e: Dictionary = state.spawn_enemy(CENTRE + Vector2(-180 + 90 * k, -110 + 40 * (k % 2)), [0, 1, 6, 2, 0][k])
				e.velocity = Vector2.ZERO; e.speed = 0.0; e.hp = 600.0; e.max_hp = 600.0; e.attack = 999.0
			state.ult_charge = 0.0
	if world == null:
		world = World.new()
		world.name = "World"
		view.add_child(world)
		world.bind(state)
	else:
		world.reset_preview(state)
	view.canvas_transform = Transform2D(0.0, Vector2.ONE, 0.0, -(CENTRE - VIEW * 0.5))

func _physics_process(dt: float) -> void:
	if state == null or not is_visible_in_tree(): return
	t += dt
	if t >= float(LOOP.get(scene, 6.0)):
		_start()
		return
	var move := Vector2.ZERO
	state.hp = maxf(state.hp, state.max_hp * 0.4) # never dies on the page
	match scene:
		"move":
			move = Vector2(cos(t * 1.4), sin(t * 2.0) * 0.4)
		"dash":
			# The beam fires down from the meteor; the ship crosses it with a dash while it burns.
			_laser.pos = CENTRE + Vector2(0, -150)
			if float(_laser.get("warning", 0.0)) > 0.0: _laser.aim = CENTRE + Vector2(0, 200)
			if not _dashed and float(_laser.get("laser", 0.0)) > 0.05:
				_dashed = true
				state.try_dash(Vector2.RIGHT, state.player + Vector2(300, 0))
			if not _dashed: move = Vector2(0.15, 0)
		"shield":
			# One huge shot into a full shield, then small ones once it is down.
			var times := [0.6, 2.4, 3.2, 4.0]
			if _fired < times.size() and t >= float(times[_fired]):
				var damage := 9999.0 if _fired == 0 else 8.0
				state.hostile.append({"pos": state.player + Vector2(-230, 0), "velocity": Vector2(420, 0), "age": 0.0,
					"radius": 16.0 if _fired == 0 else 6.0, "damage": damage, "source": 6})
				_fired += 1
		"ult":
			state.ult_charge = minf(state.Ultimates.MAX, state.ult_charge + state.Ultimates.MAX * dt / 2.0)
			if t > 2.2 and state.ult_charge >= state.Ultimates.MAX: state.try_ultimate()
			move = Vector2(sin(t * 1.2) * 0.3, 0)
	state.advance_frame(dt, move, state.player + Vector2(0, -200), true)
	var bounds := Rect2(CENTRE - VIEW * 0.5 + Vector2(30, 30), VIEW - Vector2(60, 60))
	state.player = state.player.clamp(bounds.position, bounds.end)
