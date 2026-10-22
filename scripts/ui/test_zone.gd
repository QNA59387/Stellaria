extends SubViewportContainer
## The test zone on the ship selection (user request 2026-10-22, sketch: preview top left, test zone below it, numbers on the right):
## a small live field with the chosen ship and a dummy in the middle. While the mouse is over the zone, WASD flies the ship, Q dashes
## and Space fires the ultimate (it recharges in 3 s here); the gun fires on its own at the dummy. The dummy cannot die and heals after
## 3 s without hits; the damage of the last 5 s shows as DPS. It runs its own RunState and World, nothing touches a real run.

const State = preload("res://scripts/core/run_state.gd")
const World = preload("res://scripts/combat/world.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const VIEW := Vector2(640, 560) # the part of the field shown (it is drawn at half size)
const CENTRE := Vector2(640, 380)

var state: RefCounted
var world: Node2D
var view: SubViewport
var dummy: Dictionary = {}
var catalog: Dictionary = {}
var ship_id := "orion"
var hits: Array = [] # [time, amount]
var readout: Label
var ult_wait := 0.0

func _init() -> void:
	name = "TestZone"
	stretch = true
	stretch_shrink = 1
	custom_minimum_size = VIEW * 0.5
	mouse_filter = Control.MOUSE_FILTER_STOP

func setup(source_catalog: Dictionary, id: String) -> void:
	catalog = source_catalog
	view = SubViewport.new()
	view.size = Vector2i(VIEW * 0.5)
	# Drawn as if it were VIEW large, then shrunk into the half-size box.
	view.size_2d_override = Vector2i(VIEW)
	view.size_2d_override_stretch = true
	view.transparent_bg = false
	view.handle_input_locally = false
	add_child(view)
	readout = Label.new()
	readout.position = Vector2(8, 6)
	readout.add_theme_font_override("font", Fonts.button())
	readout.add_theme_font_size_override("font_size", 13)
	readout.size = Vector2(VIEW.x * 0.5 - 16.0, 40.0)
	readout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	readout.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	readout.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	readout.add_theme_constant_override("outline_size", 4)
	readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(readout)
	choose(id)

## Starts the zone over with ship `id`.
func choose(id: String) -> void:
	ship_id = id
	if world != null:
		view.remove_child(world)
		world.queue_free()
	state = State.new()
	state.setup(catalog, 7)
	state.apply_ship(id)
	state.spawning = false
	state.treasure_next = INF
	state.max_hp = 1.0e6; state.hp = 1.0e6
	state.player = CENTRE + Vector2(0, 170)
	state.target_mode = "ship"
	state.ult_charge = 100.0
	dummy = state.spawn_enemy(CENTRE - Vector2(0, 60), 2)
	dummy.speed = 0.0; dummy.velocity = Vector2.ZERO; dummy.max_hp = 50000.0; dummy.hp = 50000.0; dummy.attack = 999.0
	dummy.test_dummy = true
	state.damaged.connect(func(_at: Vector2, amount: float, _tag: String, id_hit: int, _lethal: bool) -> void:
		if amount > 0.0 and int(id_hit) == int(dummy.id): hits.append([Time.get_ticks_msec() * 0.001, amount]))
	world = World.new()
	world.name = "World"
	view.add_child(world)
	world.bind(state)
	view.canvas_transform = Transform2D(0.0, Vector2.ONE, 0.0, -(CENTRE - VIEW * 0.5))
	hits.clear()

func _physics_process(dt: float) -> void:
	if state == null: return
	var hovered := get_global_rect().has_point(get_global_mouse_position())
	var move := Vector2.ZERO
	if hovered:
		move = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	# The dummy stays put and whole, never dies; nothing else spawns.
	dummy.pos = CENTRE - Vector2(0, 60); dummy.velocity = Vector2.ZERO; dummy.attack = 999.0
	var now := Time.get_ticks_msec() * 0.001
	if not hits.is_empty() and now - float(hits[hits.size() - 1][0]) > 3.0: dummy.hp = dummy.max_hp
	dummy.hp = maxf(float(dummy.hp), 1.0)
	state.hp = state.max_hp
	state.advance_frame(dt, move, dummy.pos, true)
	var bounds := Rect2(CENTRE - VIEW * 0.5 + Vector2(30, 30), VIEW - Vector2(60, 60))
	state.player = state.player.clamp(bounds.position, bounds.end)
	ult_wait = maxf(0.0, ult_wait - dt)
	if ult_wait <= 0.0 and state.ult_charge < 100.0: state.ult_charge = 100.0
	while not hits.is_empty() and now - float(hits[0][0]) > 5.0: hits.pop_front()
	var total := 0.0
	for hit: Array in hits: total += float(hit[1])
	readout.text = "DPS %s\n(마우스를 올린 동안) WASD · Q 대쉬 · Space 궁극기" % _short(total / 5.0)

func _unhandled_input(event: InputEvent) -> void:
	if state == null or not get_global_rect().has_point(get_global_mouse_position()): return
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).physical_keycode == KEY_SPACE:
			if state.try_ultimate(): ult_wait = 3.0
			get_viewport().set_input_as_handled()
		elif (event as InputEventKey).physical_keycode == KEY_Q:
			var move := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
			state.try_dash(move if move != Vector2.ZERO else Vector2.UP, dummy.pos)
			get_viewport().set_input_as_handled()

static func _short(value: float) -> String:
	if value >= 10000.0: return "%.1fK" % (value / 1000.0)
	return str(int(round(value)))
