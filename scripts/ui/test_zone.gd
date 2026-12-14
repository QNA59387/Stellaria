extends SubViewportContainer
## The test zone on the ship selection (user request 2026-10-22, sketch: preview top left, test zone below it, numbers on the right):
## a small live field with the chosen ship and a dummy in the middle. Anywhere on the ship screen (2026-10-24), WASD flies the ship, Q dashes
## and Space fires the ultimate (it recharges in 3 s here), F tries the ship's starting upgrades in turn; the gun fires on its own at the
## dummy. The dummy heals after 3 s without hits; killed, it drops nothing and comes back where it stood 3 s later, a clock hand sweeping
## round the spot meanwhile (2026-10-24). Health, shield, dash cells and the ultimate show at the bottom as in a run. The damage of the
## last 5 s shows as DPS. It runs its own RunState and World, nothing touches a real run.

signal upgrade_changed(id: String)

const StartUpgrades = preload("res://scripts/core/start_upgrades.gd")
const SegBar = preload("res://scripts/ui/seg_bar.gd")
const StaminaBar = preload("res://scripts/ui/stamina_bar.gd")
const UltimateGauge = preload("res://scripts/ui/ultimate_gauge.gd")
const PerkPicker = preload("res://scripts/ui/perk_picker.gd")
const AudioDirector = preload("res://assets/audio/sfx/director.gd")
const HudPlate = preload("res://scripts/ui/hud_plate.gd")
const PerkPanel = preload("res://scripts/ui/perk_panel.gd")
const RESPAWN := 3.0

const State = preload("res://scripts/core/run_state.gd")
const World = preload("res://scripts/combat/world.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const DEFAULT_BOX := Vector2(308, 308) # the zone on screen
const DEFAULT_VIEW := Vector2(440, 440) # the part of the field shown, drawn at 0.7 (user request 2026-10-23: it looked too small)
const DEFAULT_CENTRE := Vector2(640, 380)
const DUMMY_HP := 3000.0 # user request 2026-10-23: 50,000 was far too much

var state: RefCounted
var world: Node2D
var view: SubViewport
var dummy: Dictionary = {}
var catalog: Dictionary = {}
var ship_id := "orion"
var hits: Array = [] # [time, amount]
var readout: Label
var upgrade := "" # the starting upgrade being tried (F)
const SPAWN_FLASH := 0.7 # the arrival burst (2026-10-28: longer, showier)
var respawn_left := 0.0 # > 0 while the dummy is dead
var spawn_flash := 0.0 # the arrival burst
var hud: Control
## The run's own HUD pieces (user request 2026-10-24: the same as in a run), laid out as there and scaled into the zone.
var hud_root: Control
var health_bar: Control
var shield_bar: Control
var stamina_bar: Control
var ult_gauge: Control
var health_text: Label
var shield_text: Label
var perk_picker: Control
var audio: Node
var modal_kind := "" # AudioDirector reads the same property from a real Run.
## The game guide's use (2026-10-29): what the zone lets the player do besides moving and shooting the dummy.
var allow_ult := true
var allow_perks := true
var allow_upgrade_key := true
## The run's 특전 panel (F shows the picked perks and what they do), on the perk page only (2026-10-30 user).
var perk_panel: Control
## Ship selection keeps the original square preview.  GuideZone opts into the
## wider instance layout before setup(), without mutating this shared class.
var box_size := DEFAULT_BOX
var field_size := DEFAULT_VIEW
var field_centre := DEFAULT_CENTRE

## Sharper (user report 2026-10-23: the zone looked low-resolution): the field renders at OVERSAMPLE times the box and the whole zone
## is scaled down by the same factor, so it keeps its size on screen with twice the pixels. Labels inside are sized for that.
const OVERSAMPLE := 2.0

func _init() -> void:
	name = "TestZone"
	stretch = true
	stretch_shrink = 1
	clip_contents = true # the compact perk overlay must never spill into the ship screen
	custom_minimum_size = box_size * OVERSAMPLE
	scale = Vector2.ONE / OVERSAMPLE
	mouse_filter = Control.MOUSE_FILTER_STOP

## The zone's rectangle on screen (the scale is not part of get_global_rect).
func screen_rect() -> Rect2:
	return Rect2(global_position, box_size)

## Must be called before setup(). `field` preserves the world aspect ratio;
## the guide supplies a wider camera window while ship select uses defaults.
func configure_dimensions(box: Vector2, field: Vector2 = Vector2.ZERO) -> void:
	box_size = box
	field_size = field if not field.is_zero_approx() else DEFAULT_VIEW
	field_centre = DEFAULT_CENTRE
	custom_minimum_size = box_size * OVERSAMPLE

func setup(source_catalog: Dictionary, id: String) -> void:
	catalog = source_catalog
	view = SubViewport.new()
	view.size = Vector2i(box_size * OVERSAMPLE)
	# Drawn as if it were VIEW large, then shrunk into the box.
	view.size_2d_override = Vector2i(field_size)
	view.size_2d_override_stretch = true
	view.transparent_bg = false
	view.handle_input_locally = false
	add_child(view)
	readout = Label.new()
	readout.position = Vector2(8, 6) * OVERSAMPLE
	readout.add_theme_font_override("font", Fonts.button())
	readout.add_theme_font_size_override("font_size", int(15 * OVERSAMPLE))
	readout.size = Vector2(box_size.x - 16.0, 46.0) * OVERSAMPLE
	readout.add_theme_color_override("font_color", Color(0.45, 1.0, 0.85)) # DPS in its own colour (user request 2026-10-23)
	readout.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	readout.add_theme_constant_override("outline_size", int(4 * OVERSAMPLE))
	readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(readout)
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.size = box_size * OVERSAMPLE
	hud.draw.connect(_draw_hud)
	add_child(hud)
	_build_run_hud()
	perk_picker = PerkPicker.new()
	perk_picker.compact_preview = true
	_fit_perk_picker()
	perk_picker.picked.connect(func(index: int) -> void: if state != null: state.take_perk(index))
	add_child(perk_picker)
	_make_perk_panel(id)
	audio = AudioDirector.new()
	audio.name = "TestSFX"
	add_child(audio)
	choose(id)

## Starts the zone over with ship `id`.
## The 특전 panel for ship `id` (the perk pairs differ per ship since 2026-12-11): made again when the ship changes.
func _make_perk_panel(id: String) -> void:
	var was_visible := true
	if perk_panel != null:
		was_visible = perk_panel.visible
		remove_child(perk_panel)
		perk_panel.queue_free()
	perk_panel = PerkPanel.new(id)
	perk_panel.open_down = true
	perk_panel.position = Vector2(box_size.x * OVERSAMPLE - PerkPanel.WIDTH - 10.0, 10.0)
	perk_panel.visible = was_visible
	add_child(perk_panel)

func choose(id: String, keep_upgrade: bool = false) -> void:
	var ship_changed := id != ship_id
	if ship_changed and perk_panel != null and String(perk_panel.get("ship_id")) != id: _make_perk_panel(id)
	if ship_changed and perk_picker != null:
		perk_picker.reset_context()
		modal_kind = ""
	if not keep_upgrade: upgrade = ""
	ship_id = id
	state = State.new()
	state.setup(catalog, 7)
	state.apply_ship(id)
	state.spawning = false
	state.treasure_next = INF
	# The ship keeps its real maximum health (철벽 요새 measures its charge against it); it is refilled every tick instead.
	state.player = field_centre + Vector2(0, 100)
	state.target_mode = "ship"
	# Walls at the edge of what the zone shows (2026-10-24: bouncing shots flew to the far field walls and came back late).
	# Use the visible play rim, not the hidden overscan edge. This also leaves
	# enough travel for Flare's cone to visibly reflect inside the preview.
	# 2026-10-28 (user): the walls are the shown edge itself -- a laser bent 30 px short of it.
	state.bounce_box = Rect2(field_centre - field_size * 0.5, field_size)
	state.ult_charge = 100.0
	state.start_upgrade = upgrade
	# Test mode exposes each perk immediately; choosing one advances to the next pair.
	state.perk_gauge = float(state.PERK_COSTS[state.perk_tier])
	_spawn_dummy()
	state.damaged.connect(func(_at: Vector2, amount: float, _tag: String, id_hit: int, _lethal: bool) -> void:
		if amount > 0.0 and int(id_hit) == int(dummy.id): hits.append([Time.get_ticks_msec() * 0.001, amount]))
	upgrade_changed.emit(upgrade)
	if world == null:
		world = World.new()
		world.name = "World"
		view.add_child(world)
		world.bind(state)
	else:
		world.reset_preview(state)
	if audio != null: audio.attach_run(self)
	view.canvas_transform = Transform2D(0.0, Vector2.ONE, 0.0, -(field_centre - field_size * 0.5))
	hits.clear()

func _spawn_dummy() -> void:
	dummy = state.spawn_enemy(field_centre - Vector2(0, 60), 2)
	dummy.speed = 0.0; dummy.velocity = Vector2.ZERO; dummy.max_hp = DUMMY_HP; dummy.hp = DUMMY_HP; dummy.attack = 999.0
	dummy.test_dummy = true
	respawn_left = 0.0

## A click on a starting-upgrade box: try it, or stop trying it when it is the one already on.
func set_upgrade(id: String) -> void:
	upgrade = "" if id == upgrade else id
	choose(ship_id, true)

## F: no upgrade -> the first -> the second -> the third -> none; the zone starts over with it.
func cycle_upgrade() -> void:
	var ids: Array = [""]
	for entry: Dictionary in StartUpgrades.of(ship_id): ids.append(String(entry.id))
	upgrade = ids[(ids.find(upgrade) + 1) % ids.size()]
	choose(ship_id, true)

func _physics_process(dt: float) -> void:
	if state == null: return
	# The keys work without the mouse over the zone (user request 2026-10-24).
	var move := Vector2.ZERO
	if is_visible_in_tree():
		move = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	# The dummy stays put; killed, it comes back after RESPAWN s and drops nothing.
	var now := Time.get_ticks_msec() * 0.001
	if respawn_left > 0.0:
		respawn_left -= dt
		if respawn_left <= 0.0:
			_spawn_dummy()
			spawn_flash = SPAWN_FLASH
	elif not state.enemies.has(dummy) or float(dummy.hp) <= 0.0:
		respawn_left = RESPAWN
	else:
		dummy.pos = field_centre - Vector2(0, 60); dummy.velocity = Vector2.ZERO; dummy.attack = 999.0
		if not hits.is_empty() and now - float(hits[hits.size() - 1][0]) > 3.0: dummy.hp = dummy.max_hp
	spawn_flash = maxf(0.0, spawn_flash - dt)
	state.gems.clear(); state.chests.clear() # no experience or chests here
	state.xp = 0
	state.hp = state.max_hp
	var sim_dt: float = dt * (state.ship_module.build_time_scale(false) if state.ship_module != null else 1.0)
	state.advance_frame(sim_dt, move, field_centre - Vector2(0, 60), true)
	var bounds := Rect2(field_centre - field_size * 0.5 + Vector2(30, 30), field_size - Vector2(60, 60)) # the whole zone (2026-10-24: it could not go below the HUD line)
	state.player = state.player.clamp(bounds.position, bounds.end)
	# The gauge fills a third a second here (user request 2026-10-24), so it is ready about 3 s after use.
	# 궁극 가속 speeds the test refill too (2026-10-28 user), as it does the run's passive charge.
	state.ult_charge = minf(state.Ultimates.MAX, state.ult_charge + state.Ultimates.MAX * 0.33 * dt * (2.5 if state.stat("perk_parry") > 0.0 else 1.0))
	if allow_perks and state.perk_tier < state.PERK_COSTS.size():
		state.perk_gauge = float(state.PERK_COSTS[state.perk_tier])
	if not allow_ult: state.ult_charge = 0.0
	perk_picker.visible = allow_perks
	if ult_gauge != null and ult_gauge.visible != allow_ult:
		ult_gauge.visible = allow_ult
		_fit_run_hud()
	if allow_perks: perk_picker.refresh(state.perk_choices(), state.perk_tier, dt)
	perk_panel.visible = allow_perks and not allow_upgrade_key # the guide's perk page; the ship screen's F keeps cycling upgrades
	if perk_panel.visible:
		perk_panel.update_gauge(state.perk_part(), state.perk_tier)
		perk_panel.update_perks(state.perks, state.perk_tier)
	while not hits.is_empty() and now - float(hits[0][0]) > 5.0: hits.pop_front()
	var total := 0.0
	for hit: Array in hits: total += float(hit[1])
	readout.text = "DPS %s" % _short(total / 5.0)
	# As in a run (2026-10-24): the HUD fades while the ship flies behind it.
	if hud_root != null:
		var ship_at: Vector2 = (state.player - (field_centre - field_size * 0.5)) * (box_size * OVERSAMPLE / field_size)
		var hud_area := Rect2(hud_root.position, Vector2(600, 96) * hud_root.scale).grow(20.0 * OVERSAMPLE)
		hud_root.modulate.a = move_toward(hud_root.modulate.a, 0.3 if hud_area.has_point(ship_at) else 1.0, dt * 4.0)
		# A closed prompt may yield to the ship, but an active perk choice must
		# stay fully readable regardless of anything crossing the preview.
		var perk_local: Rect2 = perk_picker.occlusion_rect()
		var perk_area := Rect2(perk_picker.position + perk_local.position * perk_picker.scale, perk_local.size * perk_picker.scale).grow(12.0 * OVERSAMPLE)
		var perk_open := bool(perk_picker.get("open"))
		var perk_blocked: bool = not perk_open and not perk_local.size.is_zero_approx() and perk_area.has_point(ship_at)
		perk_picker.modulate.a = move_toward(perk_picker.modulate.a, 0.3 if perk_blocked else 1.0, dt * 4.0)
	hud.queue_redraw()

## The run's HUD (run.gd): the ultimate gauge left of a plate holding the health and shield bars and the stamina bar, at the run's
## sizes, then scaled to fit the zone's bottom edge.
func _build_run_hud() -> void:
	hud_root = Control.new()
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud_root)
	var plate := HudPlate.new()
	plate.position = Vector2(80, 6)
	plate.size = Vector2(520, 90)
	plate.cut = 18.0
	hud_root.add_child(plate)
	var vitals := VBoxContainer.new()
	vitals.position = Vector2(98, 18)
	vitals.add_theme_constant_override("separation", 6)
	vitals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(vitals)
	health_bar = _vital(vitals, "plus", Color("ff4d6d"), Vector2(458, 22))
	health_text = health_bar.get_child(0)
	shield_bar = _vital(vitals, "shield", Color("35c9f5"), Vector2(458, 18))
	shield_text = shield_bar.get_child(0)
	stamina_bar = StaminaBar.new()
	stamina_bar.custom_minimum_size = Vector2(458, 12)
	vitals.add_child(stamina_bar)
	ult_gauge = UltimateGauge.new()
	ult_gauge.position = Vector2(0, 0)
	hud_root.add_child(ult_gauge)
	_fit_run_hud()

## Fits the HUD across the zone, centred: 600 run px with the ultimate gauge, the 520 px plate alone without it (2026-10-30 user:
## the plate sat off to the right when the gauge was hidden).
func _fit_run_hud() -> void:
	var with_ult := ult_gauge == null or ult_gauge.visible
	var left := 0.0 if with_ult else 80.0
	var width := 600.0 - left
	# The guide's field can be wide, but its HUD keeps the same physical scale
	# as the regular 308px preview. Scaling it to the whole field made the
	# health plate dominate the tutorial.
	var visual_width := minf(DEFAULT_BOX.x - 12.0, box_size.x - 12.0)
	var fit := visual_width * OVERSAMPLE / width
	hud_root.scale = Vector2(fit, fit)
	var rendered_width := width * fit
	hud_root.position = Vector2((box_size.x * OVERSAMPLE - rendered_width) * 0.5 - left * fit, box_size.y * OVERSAMPLE - 96.0 * fit - 30.0 * OVERSAMPLE)

## The wide guide field needs the prompt centred over the ship, not at the old
## fixed left-edge coordinate. It grows only a little to keep the normal UI's
## proportions while making the choices readable.
func _fit_perk_picker() -> void:
	if perk_picker == null: return
	var scale_factor := 0.72 * clampf(box_size.x / DEFAULT_BOX.x, 1.0, 1.35)
	perk_picker.scale = Vector2(scale_factor, scale_factor)
	perk_picker.position = Vector2((box_size.x * OVERSAMPLE - 1280.0 * scale_factor) * 0.5, 5.0 * OVERSAMPLE)

func _vital(parent: Node, glyph: String, colour: Color, bar_size: Vector2) -> Control:
	var bar: Control = SegBar.new()
	bar.custom_minimum_size = bar_size
	bar.set("colour", colour)
	bar.set("glyph", glyph)
	parent.add_child(bar)
	var value := Label.new()
	value.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	value.offset_left = 24.0
	value.offset_top = 2.0
	value.offset_bottom = 2.0
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.add_theme_font_override("font", Fonts.button())
	value.add_theme_font_size_override("font_size", int(bar_size.y) - 7)
	value.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	value.add_theme_constant_override("outline_size", 4)
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(value)
	return bar

func _update_run_hud() -> void:
	if hud_root == null or state == null: return
	health_bar.max_value = state.max_hp
	health_bar.value = state.hp
	health_text.text = "%d / %d" % [ceili(state.hp), int(state.max_hp)]
	shield_bar.max_value = state.stat("shield")
	shield_bar.value = state.shield
	shield_text.text = "%d / %d" % [ceili(state.shield), int(state.stat("shield"))]
	shield_text.add_theme_font_override("font", Fonts.button())
	if state.shield_lock > 0:
		# Broken: as in a run, the bar refills over the recharge time and says how long is left (2026-10-24).
		var recharge: float = 1.0 - state.shield_lock / state.Synergy.shield_lock_time(state)
		shield_bar.value = state.stat("shield") * recharge
		shield_bar.modulate = Color(0.45, 0.55, 0.70).lerp(Color(0.75, 1.0, 1.0), recharge)
		shield_text.text = "재충전 %.1f초" % state.shield_lock
		shield_text.add_theme_font_override("font", Fonts.ui_bold())
	else:
		shield_bar.modulate = Color.WHITE
	stamina_bar.max_value = state.max_stamina()
	stamina_bar.value = state.stamina
	ult_gauge.value = state.ult_charge / state.Ultimates.MAX
	ult_gauge.ship_id = ship_id
	ult_gauge.locked = state.Ultimates.locked(state)
	ult_gauge.ready_to_fire = state.ult_ready() and not ult_gauge.locked
	ult_gauge.title = String(state.Ships.by_id(ship_id).ultimate.name)
	ult_gauge.tooltip_text = "궁극기 · %s\nSPACE로 사용합니다.  충전 %d%%" % [ult_gauge.title, int(ult_gauge.value * 100.0)]

## The dummy's return clock (2026-10-24).
func _draw_hud() -> void:
	if state == null: return
	var k := OVERSAMPLE
	var font: Font = Fonts.ui()
	_update_run_hud()
	# The dummy's return: a dial at its spot whose hand sweeps once round in RESPAWN s, the swept part filled.
	if respawn_left > 0.0:
		var spot := (field_centre - Vector2(0, 60) - (field_centre - field_size * 0.5)) * (box_size * k / field_size)
		var r := 26.0 * k
		var done := 1.0 - respawn_left / RESPAWN
		var pie := PackedVector2Array([spot])
		for i in 33: pie.append(spot + Vector2.from_angle(-PI * 0.5 + TAU * done * float(i) / 32.0) * r)
		hud.draw_circle(spot, r, Color(0.05, 0.1, 0.2, 0.55))
		if done > 0.0: hud.draw_colored_polygon(pie, Color(0.5, 0.85, 1.0, 0.35))
		hud.draw_arc(spot, r, 0.0, TAU, 48, Color(0.6, 0.9, 1.0, 0.9), 2.0 * k)
		hud.draw_line(spot, spot + Vector2.from_angle(-PI * 0.5 + TAU * done) * r, Color(1, 1, 1), 2.0 * k)
		hud.draw_string(font, spot + Vector2(-r, r + 18.0 * k), "%.1f" % respawn_left, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, int(13 * k), Color(0.85, 0.92, 1.0))
		# Matter gathering (2026-10-24: the plain dial was too simple): sparks spiral in from outside and a second ring tightens.
		for i in 14:
			var phase := fposmod(done * 2.0 + float(i) / 14.0, 1.0)
			var reach := r * (2.6 - 2.2 * phase)
			var spark := spot + Vector2.from_angle(float(i) * 2.4 + done * 9.0 + phase * 2.0) * reach
			hud.draw_circle(spark, (1.2 + 1.6 * phase) * k, Color(0.6, 0.9, 1.0, 0.85 * sin(phase * PI)))
		hud.draw_arc(spot, r * (2.2 - 1.2 * done), 0.0, TAU, 48, Color(0.5, 0.85, 1.0, 0.35 * done), 1.5 * k)
		# 2026-10-28 (user: still too simple): a summoning sigil -- two hexagons turning against each other with rune ticks,
		# streaks of light drawn in from all sides, and a pillar of light rising over the last second.
		var now_t := Time.get_ticks_msec() * 0.001
		for ring in 2:
			var hex := PackedVector2Array()
			var turn := now_t * (1.2 if ring == 0 else -0.8)
			var size := r * (1.55 + 0.35 * float(ring))
			for i in 7: hex.append(spot + Vector2.from_angle(turn + float(i) * TAU / 6.0) * size)
			hud.draw_polyline(hex, Color(0.55, 0.9, 1.0, (0.25 + 0.45 * done) * (1.0 if ring == 0 else 0.7)), 1.5 * k, true)
			for i in 6:
				var at := spot + Vector2.from_angle(turn + (float(i) + 0.5) * TAU / 6.0) * size * 0.92
				hud.draw_line(at, at + Vector2.from_angle(turn + (float(i) + 0.5) * TAU / 6.0) * 6.0 * k, Color(0.8, 0.97, 1.0, 0.5 + 0.4 * done), 2.0 * k)
		for i in 10:
			var phase2 := fposmod(now_t * 1.6 + float(i) * 0.137, 1.0)
			var dir := Vector2.from_angle(float(i) * TAU / 10.0 + 0.3)
			var outer := spot + dir * r * (3.2 - 2.4 * phase2)
			hud.draw_line(outer, outer - dir * r * 0.5 * phase2, Color(0.7, 0.95, 1.0, 0.7 * sin(phase2 * PI) * (0.4 + 0.6 * done)), 2.0 * k, true)
		if done > 0.66:
			var rise := (done - 0.66) / 0.34
			var width := r * (0.25 + 0.5 * rise)
			hud.draw_rect(Rect2(spot.x - width * 0.5, spot.y - r * 5.0 * rise, width, r * 5.0 * rise), Color(0.75, 0.95, 1.0, 0.18 + 0.25 * rise))
			hud.draw_rect(Rect2(spot.x - width * 0.15, spot.y - r * 5.0 * rise, width * 0.3, r * 5.0 * rise), Color(1, 1, 1, 0.35 * rise))
	if spawn_flash > 0.0:
		# The arrival: a white flash, two rings opening out, a shock of shards and the sigil breaking outward.
		var spot2 := (field_centre - Vector2(0, 60) - (field_centre - field_size * 0.5)) * (box_size * k / field_size)
		var u := 1.0 - spawn_flash / SPAWN_FLASH
		hud.draw_circle(spot2, 34.0 * k * (0.4 + 0.8 * u), Color(1, 1, 1, 0.8 * (1.0 - u) * (1.0 - u)))
		for ring in 2:
			var ru := clampf(u * 1.3 - 0.2 * float(ring), 0.0, 1.0)
			hud.draw_arc(spot2, 30.0 * k * (0.6 + 2.2 * ru), 0.0, TAU, 56, Color(0.7, 0.95, 1.0, 0.9 * (1.0 - ru)), (4.0 - float(ring)) * k * (1.0 - ru) + k, true)
		for i in 16:
			var d := Vector2.from_angle(float(i) * TAU / 16.0 + 0.2 * float(i % 3))
			var start := spot2 + d * 30.0 * k * (0.5 + 2.0 * u)
			hud.draw_line(start, start + d * 12.0 * k * (1.0 - u), Color(0.85, 0.98, 1.0, 1.0 - u), 2.5 * k, true)
		for i in 6:
			var a0 := float(i) * TAU / 6.0
			var piece := spot2 + Vector2.from_angle(a0) * 30.0 * k * (1.5 + 2.5 * u)
			hud.draw_line(piece, piece + Vector2.from_angle(a0 + PI * 0.5) * 14.0 * k, Color(0.55, 0.9, 1.0, 0.8 * (1.0 - u)), 2.0 * k, true)

func _arena_pos(local: Vector2) -> Vector2:
	return (field_centre - field_size * 0.5) + Vector2(local.x / maxf(1.0, size.x), local.y / maxf(1.0, size.y)) * field_size

## Read before the GUI (user report 2026-10-23: with a ship button focused, Space pressed the button and the ultimate never came).
func _input(event: InputEvent) -> void:
	if state == null or not is_visible_in_tree(): return # the keys work anywhere on the ship screen (2026-10-24)
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		var local := get_local_mouse_position()
		if Rect2(Vector2.ZERO, size).has_point(local):
			var arena_pos := _arena_pos(local)
			if mb.button_index == MOUSE_BUTTON_RIGHT:
				if state.ship_module != null and state.ship_module.ship_action(arena_pos):
					get_viewport().set_input_as_handled()
					return
				elif state.Parry.available(state):
					state.Parry.trigger(state)
					get_viewport().set_input_as_handled()
					return
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				if state.ship_module != null and state.ship_module.field_click(arena_pos):
					get_viewport().set_input_as_handled()
					return
			elif mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				var dir := 1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1
				if state.ship_module != null and state.ship_module.on_mouse_wheel(dir):
					get_viewport().set_input_as_handled()
					return
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).physical_keycode == KEY_ESCAPE and state.ship_module != null and state.ship_module.cancel_build_mode():
			get_viewport().set_input_as_handled()
			return
		if (event as InputEventKey).physical_keycode == KEY_V and state.ship_module != null and state.ship_module.on_mouse_wheel(1):
			get_viewport().set_input_as_handled()
			return
		if not allow_ult and (event as InputEventKey).physical_keycode == KEY_SPACE: return
		if allow_perks and not allow_upgrade_key and (event as InputEventKey).physical_keycode == KEY_F:
			perk_panel.toggle() # the perk page: F opens the picked perks, as in a run
			get_viewport().set_input_as_handled()
			return
		if not allow_upgrade_key and (event as InputEventKey).physical_keycode == KEY_F: return
		if not allow_perks and (event as InputEventKey).physical_keycode in [KEY_ALT, KEY_1, KEY_2]: return
		if (event as InputEventKey).physical_keycode == KEY_SPACE:
			state.try_ultimate()
			get_viewport().set_input_as_handled()
		elif (event as InputEventKey).physical_keycode == KEY_F:
			cycle_upgrade()
			get_viewport().set_input_as_handled()
		elif (event as InputEventKey).physical_keycode == KEY_ALT:
			perk_picker.toggle()
			get_viewport().set_input_as_handled()
		elif perk_picker.open and (event as InputEventKey).physical_keycode in [KEY_1, KEY_2]:
			perk_picker.take_key(0 if (event as InputEventKey).physical_keycode == KEY_1 else 1)
			get_viewport().set_input_as_handled()
		elif (event as InputEventKey).physical_keycode == KEY_Q:
			var move := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
			state.try_dash(move if move != Vector2.ZERO else Vector2.UP, dummy.pos)
			get_viewport().set_input_as_handled()

static func _short(value: float) -> String:
	if value >= 10000.0: return "%.1fK" % (value / 1000.0)
	return str(int(round(value)))
