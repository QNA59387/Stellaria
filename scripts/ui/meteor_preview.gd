extends Control
## The picture of a meteor in the codex (user request 2026-10-18): the game's own world drawing, bound to a state that holds this one meteor.
## It is drawn into a viewport three times the size it is shown at (so it stays sharp when the window is bigger than 1280 x 720) and every
## meteor is zoomed to the same body size as the ordinary meteor. The meteor turns slowly; shooters follow a point circling it.

## Loaded when first needed: the world script names the App autoload, which a script compiled before the autoloads exist cannot resolve.
const WORLD_PATH := "res://scripts/combat/world.gd"
const State = preload("res://scripts/core/run_state.gd")
const VIEW := Vector2(210, 210)
const OVERSAMPLE := 3
## Radius on the picture that a meteor body is fitted to (the ordinary meteor is the measure).
const FIT := 62.0
## Kinds whose drawn body is smaller than their radius say get a little more zoom, so every picture is as big as the ordinary meteor.
## 2026-10-20: kinds whose spikes, barrels, tails, discs or rings reached past the picture over their animation were zoomed out by the
## measured factor (tests/visual_fixes_capture.gd measure + tests/vf_preview_bounds.py: the furthest bright pixel stays within 90% of
## the half width). The amplifier keeps its zoom: only its buff range ring, an effect radius, reaches the edge.
const ZOOM := {0: 1.0, 1: 0.95, 2: 1.03, 4: 0.548, 5: 0.78, 6: 1.07, 7: 1.053, 8: 0.89, 9: 1.01, 10: 0.9, 12: 0.808, 13: 0.52, 14: 0.695, 15: 0.88, 16: 0.92, 17: 0.59, 18: 1.43, 19: 0.544, 20: 0.63, 21: 0.665, 22: 0.53, 23: 0.714, 24: 0.83, 25: 0.93, 26: 0.928}

var state: RefCounted
var world: Node2D
var stage: Node2D
var enemy: Dictionary = {}
var viewport := SubViewport.new()
var kind := -1
## The zoom table is off while it is being measured (tests/measure_preview.gd).
var use_boost := true
var _clock := 0.0

func _init() -> void:
	name = "MeteorPreview"
	custom_minimum_size = VIEW
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport.size = Vector2i(VIEW) * OVERSAMPLE
	viewport.size_2d_override = Vector2i(VIEW)
	viewport.size_2d_override_stretch = true
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var back := ColorRect.new()
	back.color = Color(0.02, 0.03, 0.09)
	back.size = VIEW
	viewport.add_child(back)
	var shown := TextureRect.new()
	shown.texture = viewport.get_texture()
	shown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.stretch_mode = TextureRect.STRETCH_SCALE
	shown.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shown)

func show_kind(kind_id: int, catalog: Dictionary, infected: bool = false) -> void:
	kind = kind_id
	if stage != null:
		stage.queue_free()
		stage = null
		world = null
	state = State.new()
	state.setup(catalog)
	state.spawning = false
	state.target_id = -1
	var meteor: Dictionary = state.meteors[kind]
	enemy = state.spawn_enemy(Vector2.ZERO, kind)
	enemy.pos = Vector2.ZERO
	enemy.velocity = Vector2.ZERO
	enemy.radius = float(meteor.radius)
	enemy.hp = enemy.max_hp
	enemy.rotation = 0.0
	if infected:
		enemy.infected = true
		enemy.max_hp = float(enemy.max_hp) * State.INFECTED_HEALTH
		enemy.hp = enemy.max_hp
		enemy.speed = float(enemy.speed) * State.INFECTED_SPEED
		enemy.radius = float(enemy.radius) * State.INFECTED_SIZE
		enemy.damage_scale = State.INFECTED_DAMAGE
		State.SpecialEnemies.apply_infected(enemy)
	state.player = Vector2(0, 200)
	world = load(WORLD_PATH).new()
	world.preview = true
	world.bind(state)
	if world.backdrop_layer != null: world.backdrop_layer.visible = false
	# The world resets its own position every frame (screen shake), so the placing and the zoom are done by a node above it.
	var fit := clampf(FIT * (float(ZOOM.get(kind, 1.0)) if use_boost else 1.0) / (float(enemy.radius) * 1.18), 0.5, 6.0)
	stage = Node2D.new()
	stage.scale = Vector2(fit, fit)
	stage.position = VIEW * 0.5
	stage.add_child(world)
	viewport.add_child(stage)

func _process(dt: float) -> void:
	if world == null or enemy.is_empty(): return
	_clock += dt
	state.elapsed += dt
	enemy.age = float(enemy.age) + dt
	enemy.rotation = float(enemy.rotation) + dt * 0.35
	enemy.pos = Vector2.ZERO
	enemy.velocity = Vector2.ZERO
	# Shooters, lenses and the like look at a point that goes slowly round the meteor.
	state.player = Vector2.from_angle(_clock * 0.5) * 220.0
	if kind == 17:
		# The prism's angle is 42 a + 2.5 a^2 degrees of its age; hand it the age that turns it at 20 degrees a second.
		var degrees := _clock * 20.0
		enemy.prism_age = (-42.0 + sqrt(42.0 * 42.0 + 10.0 * degrees)) / 5.0
