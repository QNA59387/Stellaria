extends "res://scripts/ships/ship_module.gd"
## 플레어's own perks, tiers 2 and 3 (user table 2026-12-11 with the third-round 2 B; numbers from
## docs/ai/SHIP_PERKS_OLD4_SPEC_20261212.md). The flamethrower itself stays in RunState._flamethrower / ShipKits; it asks this
## module about 용의 숨결's jet and tells it every damage tick.
##   불길 지대: the ground the flame covers burns FIELD_LIFE s; an enemy on it takes FIELD_SHARE of the flame's damage a second (every
##     FIELD_TICK s) and is set alight like a flame touch.
##   들불: every WILD_TICK s every burning enemy sets the others within WILD_RADIUS alight -- WILD_SHARE of the flame's damage a
##     second for WILD_TIME s -- and that fire spreads on, WILD_MAX_GEN hops at most (fire moves one hop a pass: a visible wave).
##   용의 숨결: the cone becomes a jet BREATH_REACH x as long (to the wall), BREATH_DAMAGE x; with 전방위 화염 eight jets; twice as
##     wide during 태양 폭발.
##   불사조: a fatal hit is held off -- half health, every enemy shot gone, every enemy burning PHOENIX_BURN x the attack a second
##     for PHOENIX_TIME s; every 120 s.

const FIELD_CELL := 40.0
const FIELD_LIFE := 1.5
const FIELD_MARGIN := 12.0
const FIELD_BODY := 20.0
const FIELD_SHARE := 0.40
const FIELD_TICK := 0.2
const FIELD_CAP := 400
const FIELD_EVICT := 0.75
const IGNITE_TIME := 2.5

const WILD_TICK := 0.5
const WILD_RADIUS := 240.0
const WILD_TIME := 3.0
const WILD_SHARE := 0.35
const WILD_MAX_GEN := 3
const WILD_GRACE := 0.25
const FLAME_GRACE := 0.25
const LAYER_TICK := 0.25
const WILD_FX := 12

const BREATH_REACH := 2.0
const BREATH_DAMAGE := 1.5
const BREATH_NEAR := 30.0
const BREATH_GROWTH := 0.10
const BREATH_ULT_WIDTH := 2.0
const BREATH_JETS := 8
const BREATH_PUFF_SPREAD := 0.044 # rad (2.5 degrees)

const PHOENIX_TIME := 5.0
const PHOENIX_BURN := 4.0
const PHOENIX_RECHARGE := 120.0
const PHOENIX_HEALTH := 0.5

var cells := {} # Vector2i -> seconds left (불길 지대)
var field_clock := 0.0
var wild_clock := 0.0
var layer_clock := 0.0
var phoenix_ready_at := 0.0
var _hops: Array = [] # [from, to] of this pass's spreads, drawn a moment

func _perk(id: String) -> bool:
	return s.stat(id) > 0.0

# --- the flame's questions ----------------------------------------------------------------------------------------------------
func breath_on() -> bool:
	return _perk("perk_dragon_breath")

## Multiplier on the flame's reach (용의 숨결: twice as long).
func flame_reach_factor() -> float:
	return BREATH_REACH if breath_on() else 1.0

## Multiplier on every flame tick's damage (용의 숨결).
func flame_factor() -> float:
	return BREATH_DAMAGE if breath_on() else 1.0

## The puffs' spread while the jet is on: a narrow stream, or eight of them with 전방위 화염.
func breath_puff_dir(facing: Vector2, ring: bool) -> Vector2:
	var axis := facing
	if ring: axis = facing.rotated(float(s.rng.randi_range(0, BREATH_JETS - 1)) * TAU / float(BREATH_JETS))
	return axis.rotated(s.rng.randf_range(-BREATH_PUFF_SPREAD, BREATH_PUFF_SPREAD))

func _jet_axes() -> Array:
	var facing: Vector2 = Vector2(s.aim) if Vector2(s.aim).length_squared() > 0.0 else Vector2.UP
	if not s.StartUpgrades.active(s, "su_flare_ring"): return [facing]
	var axes: Array = []
	for k in BREATH_JETS: axes.append(facing.rotated(float(k) * TAU / float(BREATH_JETS)))
	return axes

## Whether `at` (a body of `radius`) is inside the jet: along the axis up to its length (the wall stops it), within a half-width
## that grows from the nozzle.
func breath_covers(at: Vector2, radius: float) -> bool:
	var from: Vector2 = s.player
	var reach: float = s.flame_reach()
	var box: Rect2 = s.bounce_box if s.bounce_box.has_area() else Rect2(s.field)
	var wide: float = BREATH_ULT_WIDTH if float(s.ult_fire) > 0.0 else 1.0
	for axis: Vector2 in _jet_axes():
		var offset := at - from
		var along := offset.dot(axis)
		if along < -radius: continue
		var length := minf(reach, float(s.Synergy.ray_exit(box, from, axis)[0]))
		if along > length + radius: continue
		var half := (BREATH_NEAR + BREATH_GROWTH * clampf(along, 0.0, length)) * wide
		if absf(offset.cross(axis)) <= half + radius: return true
	return false

## The jets as polygons, exactly the hit test's shape: from the nozzle out to the wall or the reach, widening as it goes.
func jet_shapes() -> Array:
	var shapes: Array = []
	if not breath_on(): return shapes
	var from: Vector2 = s.player
	var reach: float = s.flame_reach()
	var box: Rect2 = s.bounce_box if s.bounce_box.has_area() else Rect2(s.field)
	var wide: float = BREATH_ULT_WIDTH if float(s.ult_fire) > 0.0 else 1.0
	for axis: Vector2 in _jet_axes():
		var length := minf(reach, float(s.Synergy.ray_exit(box, from, axis)[0]))
		var side := axis.orthogonal()
		var near := BREATH_NEAR * wide
		var far := (BREATH_NEAR + BREATH_GROWTH * length) * wide
		shapes.append(PackedVector2Array([from + side * near, from + axis * length + side * far, from + axis * length - side * far, from - side * near]))
	return shapes

# --- every flame tick (RunState._flamethrower) ----------------------------------------------------------------------------------
func on_flame_tick(_span: float) -> void:
	if _perk("perk_fire_field"): _lay_field()

func on_hit(bullet: Dictionary, enemy: Dictionary) -> void:
	if bool(bullet.get("flame", false)): enemy.flame_touch_at = float(s.elapsed)

## 불길 지대: every cell whose middle the flame covers (grown by FIELD_MARGIN) burns again for FIELD_LIFE s.
func _lay_field() -> void:
	var from: Vector2 = s.player
	var reach: float = float(s.flame_reach()) + FIELD_MARGIN
	var box: Rect2 = s.bounce_box if s.bounce_box.has_area() else Rect2(s.field)
	var low := Vector2i(floori((from.x - reach) / FIELD_CELL), floori((from.y - reach) / FIELD_CELL))
	var high := Vector2i(floori((from.x + reach) / FIELD_CELL), floori((from.y + reach) / FIELD_CELL))
	if cells.size() >= FIELD_CAP:
		for key: Vector2i in cells.keys():
			if float(cells[key]) < FIELD_EVICT: cells.erase(key)
	for x in range(low.x, high.x + 1):
		for y in range(low.y, high.y + 1):
			var key := Vector2i(x, y)
			var centre := Vector2((float(x) + 0.5) * FIELD_CELL, (float(y) + 0.5) * FIELD_CELL)
			if not box.has_point(centre): continue
			if not s.flame_covers(centre, FIELD_MARGIN): continue
			if not cells.has(key) and cells.size() >= FIELD_CAP: continue
			cells[key] = FIELD_LIFE

## The flame's damage a second on one enemy (용의 숨결 included), the yardstick of the ground and the spreading fire.
func stream_dps() -> float:
	return float(s.flame_dps()) * flame_factor()

## Sets `enemy` alight like a touch of the flame.
func ignite(enemy: Dictionary, seconds: float) -> void:
	if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): return
	enemy.burn = maxf(float(enemy.get("burn", 0.0)), float(s.attack_damage()) * 0.25)
	enemy.burn_time = maxf(float(enemy.get("burn_time", 0.0)), seconds)

# --- every tick -----------------------------------------------------------------------------------------------------------------
func step(dt: float) -> void:
	if s.over: return
	if not cells.is_empty():
		if not _perk("perk_fire_field"): cells.clear()
		else: _step_field(dt)
	if _perk("perk_wildfire"):
		wild_clock -= dt
		if wild_clock <= 0.0:
			wild_clock += WILD_TICK
			_spread()
	layer_clock -= dt
	if layer_clock <= 0.0:
		layer_clock += LAYER_TICK
		_layers()

func _step_field(dt: float) -> void:
	for key: Vector2i in cells.keys():
		var left := float(cells[key]) - dt
		if left <= 0.0: cells.erase(key)
		else: cells[key] = left
	field_clock -= dt
	if field_clock > 0.0: return
	field_clock += FIELD_TICK
	var amount: float = stream_dps() * FIELD_SHARE * FIELD_TICK
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy) or bool(enemy.get("mine_dead", false)): continue
		if not _on_fire_ground(Vector2(enemy.pos), float(enemy.radius) + FIELD_BODY): continue
		s.Effects.hit(s, "perk_fire_field", enemy, amount, true, true, "burn")
		ignite(enemy, IGNITE_TIME)

## Whether a lit cell's middle lies within `reach` of `at` (only the cells under its box are looked at).
func _on_fire_ground(at: Vector2, reach: float) -> bool:
	var low := Vector2i(floori((at.x - reach) / FIELD_CELL), floori((at.y - reach) / FIELD_CELL))
	var high := Vector2i(floori((at.x + reach) / FIELD_CELL), floori((at.y + reach) / FIELD_CELL))
	for x in range(low.x, high.x + 1):
		for y in range(low.y, high.y + 1):
			if not cells.has(Vector2i(x, y)): continue
			var centre := Vector2((float(x) + 0.5) * FIELD_CELL, (float(y) + 0.5) * FIELD_CELL)
			if centre.distance_squared_to(at) <= reach * reach: return true
	return false

## 들불: one pass -- every burning enemy (a generation under WILD_MAX_GEN) lights the unlit ones within WILD_RADIUS.
func _spread() -> void:
	var now := float(s.elapsed)
	var sources: Array = []
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy) or not s.field.has_point(enemy.pos): continue
		if float(enemy.get("burn_time", 0.0)) <= 0.0: continue
		if _generation(enemy) >= WILD_MAX_GEN: continue
		sources.append(enemy)
	if sources.is_empty(): return
	_hops = []
	var dps: float = stream_dps() * WILD_SHARE
	for target: Dictionary in s.enemies:
		if target.hp <= 0 or bool(target.get("untargetable", false)) or s.Hack.is_hacked(target) or bool(target.get("mine_dead", false)): continue
		if not s.field.has_point(target.pos): continue
		if now < float(target.get("wild_memory", -1.0)) or now < float(target.get("phoenix_until", -1.0)): continue
		if now - float(target.get("flame_touch_at", -99.0)) < FLAME_GRACE: continue
		var best: Dictionary = {}
		var best_gen := 99
		var best_d := INF
		for source: Dictionary in sources:
			if source == target: continue
			var d: float = Vector2(source.pos).distance_to(target.pos)
			if d > WILD_RADIUS + float(target.radius): continue
			var gen := _generation(source)
			if gen < best_gen or (gen == best_gen and d < best_d):
				best_gen = gen
				best_d = d
				best = source
		if best.is_empty(): continue
		var real: bool = float(target.get("burn_time", 0.0)) > 0.0 and now >= float(target.get("wild_memory", -1.0))
		target.wild_gen = 0 if real else best_gen + 1
		target.wild_until = now + WILD_TIME
		target.wild_memory = now + WILD_TIME + WILD_GRACE
		target.wild_dps = dps
		ignite(target, WILD_TIME)
		if _hops.size() < WILD_FX: _hops.append([Vector2(best.pos), Vector2(target.pos), 0.3])

func _generation(enemy: Dictionary) -> int:
	return int(enemy.get("wild_gen", 0)) if float(s.elapsed) < float(enemy.get("wild_memory", -1.0)) else 0

## The spreading fire's and 불사조's own burning (kept apart from the cards' burn share, which is max()'d and never reset).
func _layers() -> void:
	var now := float(s.elapsed)
	var scale: float = float(s.Synergy.burn_scale(s))
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0: continue
		if now < float(enemy.get("wild_until", -1.0)):
			s.Effects.hit(s, "perk_wildfire", enemy, float(enemy.get("wild_dps", 0.0)) * scale * LAYER_TICK, false, false, "burn")
		if enemy.hp > 0 and now < float(enemy.get("phoenix_until", -1.0)):
			s.Effects.hit(s, "perk_phoenix", enemy, float(enemy.get("phoenix_dps", 0.0)) * scale * LAYER_TICK, false, false, "burn")
	for hop: Array in _hops: hop[2] = float(hop[2]) - LAYER_TICK
	_hops = _hops.filter(func(hop: Array) -> bool: return float(hop[2]) > 0.0)

# --- 불사조 -------------------------------------------------------------------------------------------------------------------
func save_from_death() -> bool:
	if not _perk("perk_phoenix") or float(s.elapsed) < phoenix_ready_at: return false
	phoenix_ready_at = float(s.elapsed) + PHOENIX_RECHARGE
	s.hp = maxf(1.0, float(s.max_hp) * PHOENIX_HEALTH)
	s.hostile.clear()
	var now := float(s.elapsed)
	var dps: float = float(s.attack_damage()) * PHOENIX_BURN
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy) or bool(enemy.get("mine_dead", false)): continue
		enemy.phoenix_until = now + PHOENIX_TIME
		enemy.phoenix_dps = dps
		enemy.wild_until = -1.0
		enemy.wild_memory = -1.0
		ignite(enemy, PHOENIX_TIME)
	s._revived()
	s.effect.emit("revive_burst", s.player, Vector2.ZERO, 420.0)
	return true

# --- drawing ------------------------------------------------------------------------------------------------------------------
## The burning ground, under the meteors (world.gd calls it right after the cold trail).
func draw_ground(canvas: Node2D) -> void:
	if cells.is_empty(): return
	var time := float(Time.get_ticks_msec()) * 0.001
	var drawn := 0
	for key: Vector2i in cells:
		var fade: float = clampf(float(cells[key]) / 0.5, 0.0, 1.0)
		var jitter := Vector2(float((key.x * 73 + key.y * 37) % 17) - 8.0, float((key.x * 29 + key.y * 61) % 17) - 8.0)
		var centre := Vector2((float(key.x) + 0.5) * FIELD_CELL, (float(key.y) + 0.5) * FIELD_CELL) + jitter
		canvas.draw_circle(centre, 26.0, Color(0.85, 0.18, 0.04, 0.18 * fade))
		canvas.draw_circle(centre + Vector2(0, -3), 15.0, Color(1.0, 0.55, 0.15, 0.14 * fade))
		drawn += 1
		if drawn <= 32:
			var sway := sin(time * 7.0 + float(key.x * 3 + key.y)) * 3.0
			canvas.draw_line(centre, centre + Vector2(sway, -12.0 - 4.0 * fade), Color(1.0, 0.85, 0.4, 0.6 * fade), 2.0, true)

func draw(canvas: Node2D, glows: Array) -> void:
	for hop: Array in _hops:
		var life: float = clampf(float(hop[2]) / 0.3, 0.0, 1.0)
		canvas.draw_line(hop[0], hop[1], Color(1.0, 0.5, 0.12, 0.55 * life), 3.0, true)
		glows.append([hop[1], 26.0, Color(1.0, 0.45, 0.1, 0.4 * life)])
