extends SubViewportContainer
## The test zone on the ship selection (user request 2026-10-22, sketch: preview top left, test zone below it, numbers on the right):
## a small live field with the chosen ship and a dummy in the middle. While the mouse is over the zone, WASD flies the ship, Q dashes
## and Space fires the ultimate (it recharges in 3 s here); the gun fires on its own at the dummy. The dummy cannot die and heals after
## 3 s without hits; the damage of the last 5 s shows as DPS. It runs its own RunState and World, nothing touches a real run.

const State = preload("res://scripts/core/run_state.gd")
const World = preload("res://scripts/combat/world.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const BOX := Vector2(308, 308) # the zone on screen
const VIEW := Vector2(440, 440) # the part of the field shown, drawn at 0.7 (user request 2026-10-23: it looked too small)
const CENTRE := Vector2(640, 380)
const DUMMY_HP := 3000.0 # user request 2026-10-23: 50,000 was far too much

var state: RefCounted
var world: Node2D
var view: SubViewport
var dummy: Dictionary = {}
var catalog: Dictionary = {}
var ship_id := "orion"
var hits: Array = [] # [time, amount]
var readout: Label
var ult_wait := 0.0

## Sharper (user report 2026-10-23: the zone looked low-resolution): the field renders at OVERSAMPLE times the box and the whole zone
## is scaled down by the same factor, so it keeps its size on screen with twice the pixels. Labels inside are sized for that.
const OVERSAMPLE := 2.0

func _init() -> void:
	name = "TestZone"
	stretch = true
	stretch_shrink = 1
	custom_minimum_size = BOX * OVERSAMPLE
	scale = Vector2.ONE / OVERSAMPLE
	mouse_filter = Control.MOUSE_FILTER_STOP

## The zone's rectangle on screen (the scale is not part of get_global_rect).
func screen_rect() -> Rect2:
	return Rect2(global_position, BOX)

func setup(source_catalog: Dictionary, id: String) -> void:
	catalog = source_catalog
	view = SubViewport.new()
	view.size = Vector2i(BOX * OVERSAMPLE)
	# Drawn as if it were VIEW large, then shrunk into the box.
	view.size_2d_override = Vector2i(VIEW)
	view.size_2d_override_stretch = true
	view.transparent_bg = false
	view.handle_input_locally = false
	add_child(view)
	readout = Label.new()
	readout.position = Vector2(8, 6) * OVERSAMPLE
	readout.add_theme_font_override("font", Fonts.button())
	readout.add_theme_font_size_override("font_size", int(15 * OVERSAMPLE))
	readout.size = Vector2(BOX.x - 16.0, 46.0) * OVERSAMPLE
	readout.add_theme_color_override("font_color", Color(0.45, 1.0, 0.85)) # DPS in its own colour (user request 2026-10-23)
	readout.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	readout.add_theme_constant_override("outline_size", int(4 * OVERSAMPLE))
	readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(readout)
	var keys := Label.new()
	keys.text = "WASD · Q 대쉬 · Space 궁극기"
	keys.position = Vector2(8, BOX.y - 24.0) * OVERSAMPLE
	keys.size = Vector2(BOX.x - 16.0, 20.0) * OVERSAMPLE
	keys.add_theme_font_size_override("font_size", int(13 * OVERSAMPLE))
	keys.add_theme_color_override("font_color", Color(0.75, 0.82, 0.92, 0.85))
	keys.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	keys.add_theme_constant_override("outline_size", int(4 * OVERSAMPLE))
	keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(keys)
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
	# The ship keeps its real maximum health (철벽 요새 measures its charge against it); it is refilled every tick instead.
	state.player = CENTRE + Vector2(0, 170)
	state.target_mode = "ship"
	state.ult_charge = 100.0
	dummy = state.spawn_enemy(CENTRE - Vector2(0, 60), 2)
	dummy.speed = 0.0; dummy.velocity = Vector2.ZERO; dummy.max_hp = DUMMY_HP; dummy.hp = DUMMY_HP; dummy.attack = 999.0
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
	var hovered := screen_rect().has_point(get_global_mouse_position())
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
	# The ultimate's state (user report 2026-10-23: some ultimates seemed not to fire; 역행 and 태양 폭발 show little on a lone dummy).
	var ult_line := "궁극기 준비 · Space" if state.ult_ready() else ("궁극기 사용! 재충전 %.0f초" % ult_wait if ult_wait > 0.0 else "")
	readout.text = "DPS %s\n%s" % [_short(total / 5.0), ult_line]

## Read before the GUI (user report 2026-10-23: with a ship button focused, Space pressed the button and the ultimate never came).
func _input(event: InputEvent) -> void:
	if state == null or not screen_rect().has_point(get_global_mouse_position()): return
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
