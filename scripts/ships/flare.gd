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
##   불사조: a fatal hit is held off -- half health, and on the next tick every enemy shot is gone and every enemy burns
##     PHOENIX_BURN x the attack a second for PHOENIX_TIME s; every 120 s.

const FIELD_CELL := 40.0
const FIELD_LIFE := 1.5
const FIELD_MARGIN := 12.0
const FIELD_BODY := 20.0
const FIELD_SHARE := 0.40
const FIELD_TICK := 0.2
const FIELD_CAP := 400 # cells left burning behind the flame; the ones under it always burn
const IGNITE_TIME := 2.5
const GROUND_REBUILD := 0.05 # the burning ground is one triangle batch, rebuilt at most 20 times a second (its fade steps with it)
const GROUND_FADES := 8
const GROUND_TONGUES := 32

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
const PHOENIX_FX := 0.9

const LAVA_INTERVAL := 0.4
const LAVA_LIFE := 3.0
const LAVA_RADIUS := 55.0
const LAVA_DPS := 0.90
const LAVA_TICK := 0.2
const LAVA_MAX_STACK := 3
const LAVA_SLOW := 0.25
const MELT_BURN_BONUS := 1.40
const MELT_TIME := 3.0
const MELT_MISSING_SHARE := 0.04
const MELT_BOSS_SHARE := 0.006

const EnemyBars = preload("res://scripts/ui/enemy_bars.gd")

var cells := {} # Vector2i -> seconds left (불길 지대)
var lava_pools: Array[Dictionary] = []
var _lava_spawn_t := 0.0
var _lava_tick_t := 0.0
var _melt_tick_t := 0.0
var field_clock := 0.0
var wild_clock := 0.0
var layer_clock := 0.0
var phoenix_ready_at := 0.0
var phoenix_due := false
var _phoenix_fx := 0.0
var _hops: Array = [] # [from, to] of this pass's spreads, drawn a moment
# 용의 숨결's jets for this tick ([axis, length, width factor] each), worked out once and shared by every hit test and the drawing.
var _jets_cache: Array = []
var _jets_at := -1.0
var _jets_from := Vector2.INF
var _jets_aim := Vector2.INF
var _jets_wide := -1.0
# The burning ground's batch (draw_ground).
var _ground_points := PackedVector2Array()
var _ground_colours := PackedColorArray()
var _ground_built_at := -1.0
var _ground_count := -1
var _ground_shape := PackedVector2Array()
var _ground_tones: Array = []

func _perk(id: String) -> bool:
	return s.stat(id) > 0.0

func _upgrade(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func damage_factor(bullet: Dictionary, enemy: Dictionary) -> float:
	if _upgrade("su_flare_melt") and bool(bullet.get("flame", false)) and float(enemy.get("burn_time", 0.0)) > 0.0:
		return MELT_BURN_BONUS
	return 1.0

# --- the kit (P3-01: moved here from ShipKits / Ultimates / RunState, unchanged) ---------------------------------------------------
## flame_gun: the gun is RunState's flamethrower (no shots, the flame's own cone and clock). ult_burst: 태양 폭발's cast flash.
## no_buffs: card buffs the flame cannot use. excluded_*: cards never offered (2026-10-23 / 2026-10-29: the flame has no shots to
## add to, speed up, pierce with or break on a hit).
const KIT := {
	"flame_gun": true,
	"ult_burst": 700.0,
	"no_buffs": ["triple"],
	"excluded_effects": ["velocity", "incendiary", "pierce", "homing", "plasma", "knockback", "shots", "shrapnel", "cascade", "missile", "rebound"],
	"excluded_ids": ["seek", "rebound", "arc", "pierce", "plasma", "knockback", "incendiary", "velocity_0", "velocity_1", "velocity_2",
		"velocity_3", "velocity_4", "double", "scatter", "volley"],
}

## The flame sets what it touches alight (최대 체력 비례 base burn, card_effects BURN_MAX_HP).
func gun_hit(_bullet: Dictionary, enemy: Dictionary) -> void:
	var base_ign: float = float(s.ShipKits.weapon("flare").get("ignite", 0.0)) + float(s.meta_trait("mech_3"))
	enemy.burn_time = maxf(float(enemy.get("burn_time", 0.0)), base_ign)
	enemy.burn = maxf(float(enemy.get("burn", 0.0)), s.attack_damage() * 0.25)
	if float(enemy.get("burn_time", 0.0)) > 0.0: enemy.burn_time = minf(8.0, float(enemy.burn_time) + 0.3)

## 태양 폭발.
func has_ultimate() -> bool:
	return true

func ultimate() -> void:
	s.Ultimates._flare(s)

# --- the flame's questions ----------------------------------------------------------------------------------------------------
func breath_on() -> bool:
	return _perk("perk_dragon_breath")

## Multiplier on the flame's reach (용의 숨결: twice as long).
func flame_reach_factor() -> float:
	var reach_trait := 1.18 if s.meta_trait("mech_1") > 0.0 else 1.0
	return (BREATH_REACH if breath_on() else 1.0) * reach_trait

## Multiplier on every flame tick's damage (용의 숨결 + Lv.15 태양 플레어 궁 강화).
func flame_factor() -> float:
	var ult_boost: float = (1.0 + float(s.meta_trait("ult_power"))) if float(s.ult_fire) > 0.0 else 1.0
	var base_boost: float = 1.0 + float(s.meta_trait("mech_4"))
	return (BREATH_DAMAGE if breath_on() else 1.0) * ult_boost * base_boost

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

## The jets of this tick: [axis, length (the wall stops it), width factor] each, worked out once a tick (the ship, its aim and
## 태양 폭발 are the key) and shared by every hit test, the ground and the drawing.
func _jets() -> Array:
	var wide: float = BREATH_ULT_WIDTH if float(s.ult_fire) > 0.0 else 1.0
	var now := float(s.elapsed)
	if now == _jets_at and Vector2(s.player) == _jets_from and Vector2(s.aim) == _jets_aim and wide == _jets_wide: return _jets_cache
	_jets_at = now
	_jets_from = s.player
	_jets_aim = s.aim
	_jets_wide = wide
	var reach: float = s.flame_reach()
	var box: Rect2 = s.bounce_box if s.bounce_box.has_area() else Rect2(s.field)
	_jets_cache = []
	for axis: Vector2 in _jet_axes(): _jets_cache.append([axis, minf(reach, float(s.Synergy.ray_exit(box, _jets_from, axis)[0])), wide])
	return _jets_cache

## Whether a body of `radius` at `offset` from the ship is inside a jet: along its axis up to its length, within a half-width that
## grows from the nozzle.
static func _jets_cover(jets: Array, offset: Vector2, radius: float) -> bool:
	for jet: Array in jets:
		var axis: Vector2 = jet[0]
		var along := offset.dot(axis)
		if along < -radius or along > float(jet[1]) + radius: continue
		var half := (BREATH_NEAR + BREATH_GROWTH * clampf(along, 0.0, float(jet[1]))) * float(jet[2])
		if absf(offset.cross(axis)) <= half + radius: return true
	return false

func breath_covers(at: Vector2, radius: float) -> bool:
	return _jets_cover(_jets(), at - Vector2(s.player), radius)

## The jets as polygons, exactly the hit test's shape: from the nozzle out to the wall or the reach, widening as it goes.
func jet_shapes() -> Array:
	var shapes: Array = []
	if not breath_on(): return shapes
	var from: Vector2 = s.player
	for jet: Array in _jets():
		var axis: Vector2 = jet[0]
		var length := float(jet[1])
		var side := axis.orthogonal()
		var near := BREATH_NEAR * float(jet[2])
		var far := (BREATH_NEAR + BREATH_GROWTH * length) * float(jet[2])
		shapes.append(PackedVector2Array([from + side * near, from + axis * length + side * far, from + axis * length - side * far, from - side * near]))
	return shapes

# --- every flame tick (RunState._flamethrower) ----------------------------------------------------------------------------------
func on_flame_tick(span: float) -> void:
	if _perk("perk_fire_field"): _lay_field()
	if _upgrade("su_flare_lava"):
		_lava_spawn_t += span
		while _lava_spawn_t >= LAVA_INTERVAL:
			_lava_spawn_t -= LAVA_INTERVAL
			var facing: Vector2 = Vector2(s.aim).normalized() if Vector2(s.aim).length_squared() > 0.0 else Vector2.UP
			var drop_dist := clampf(float(s.flame_reach()) * 0.55, 50.0, 175.0)
			var at: Vector2 = (Vector2(s.player) + facing * drop_dist).clamp(s.field.position + Vector2(20, 20), s.field.end - Vector2(20, 20))
			lava_pools.append({"pos": at, "life": LAVA_LIFE, "radius": LAVA_RADIUS})

## A touch of the flame: the flame's own fire takes over -- the spread fire and its memory end (they never stack with the flame),
## and the enemy is a generation-0 source again.
func on_hit(bullet: Dictionary, enemy: Dictionary) -> void:
	if not bool(bullet.get("flame", false)): return
	enemy.flame_touch_at = float(s.elapsed)
	if enemy.has("wild_memory"):
		enemy.wild_until = -1.0
		enemy.wild_memory = -1.0

## 불길 지대: every cell whose middle the flame covers (grown by FIELD_MARGIN) burns again for FIELD_LIFE s. Past FIELD_CAP the cells
## with the least life left go out first; the ones under the flame were just set full, so they always stay.
func _lay_field() -> void:
	var from: Vector2 = s.player
	var shape := _flame_shape()
	var reach: float = float(shape.reach) + FIELD_MARGIN
	var box: Rect2 = s.bounce_box if s.bounce_box.has_area() else Rect2(s.field)
	var low := Vector2i(floori((from.x - reach) / FIELD_CELL), floori((from.y - reach) / FIELD_CELL))
	var high := Vector2i(floori((from.x + reach) / FIELD_CELL), floori((from.y + reach) / FIELD_CELL))
	for x in range(low.x, high.x + 1):
		for y in range(low.y, high.y + 1):
			var centre := Vector2((float(x) + 0.5) * FIELD_CELL, (float(y) + 0.5) * FIELD_CELL)
			if not box.has_point(centre) or not _covers(shape, centre - from, FIELD_MARGIN): continue
			cells[Vector2i(x, y)] = FIELD_LIFE
	if cells.size() > FIELD_CAP: _trim_field()

func _trim_field() -> void:
	var fading: Array = []
	for key: Vector2i in cells:
		if float(cells[key]) < FIELD_LIFE: fading.append(key)
	fading.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return float(cells[a]) < float(cells[b]))
	for k in mini(cells.size() - FIELD_CAP, fading.size()): cells.erase(fading[k])

## The flame's shape, worked out once for a lay and then tested per cell with plain arithmetic (RunState.flame_covers works the
## shape out again on every call). The test-only 레이저 / 벽 반사탄 flames keep RunState's exact test.
func _flame_shape() -> Dictionary:
	var reach: float = float(s.flame_reach())
	if s.stat("perk_laser") > 0.0 or s.stat("perk_bounce") > 0.0: return {"reach": reach, "exact": true}
	if breath_on(): return {"reach": reach, "jets": _jets()}
	var facing: Vector2 = Vector2(s.aim) if Vector2(s.aim).length_squared() > 0.0 else Vector2.UP
	return {"reach": reach, "ring": s.StartUpgrades.active(s, "su_flare_ring"), "facing": facing, "half": float(s.flame_half_angle())}

func _covers(shape: Dictionary, offset: Vector2, radius: float) -> bool:
	if shape.has("jets"): return _jets_cover(shape.jets, offset, radius)
	if shape.has("exact"): return s.flame_covers(Vector2(s.player) + offset, radius)
	var d := offset.length()
	if d - radius > float(shape.reach): return false
	if bool(shape.ring): return true
	return absf(Vector2(shape.facing).angle_to(offset)) <= float(shape.half) + atan2(radius, maxf(1.0, d))

## The flame's damage a second on one enemy (용의 숨결 included), the yardstick of the ground and the spreading fire.
func stream_dps() -> float:
	return float(s.flame_dps()) * flame_factor()

## Sets `enemy` alight like a touch of the flame. `burn` is the flame's burn share (attack x 0.25): a caller lighting many works it
## out once (attack_damage() walks the card pool).
func ignite(enemy: Dictionary, seconds: float, burn: float = -1.0) -> void:
	if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): return
	if burn < 0.0: burn = float(s.attack_damage()) * 0.25
	enemy.burn = maxf(float(enemy.get("burn", 0.0)), burn)
	enemy.burn_time = maxf(float(enemy.get("burn_time", 0.0)), seconds)

# --- every tick -----------------------------------------------------------------------------------------------------------------
func step(dt: float) -> void:
	if s.over: return
	if phoenix_due and not s.dying:
		phoenix_due = false
		_phoenix()
	_phoenix_fx = maxf(0.0, _phoenix_fx - dt)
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
	if not lava_pools.is_empty(): _step_lava(dt)
	if _upgrade("su_flare_melt"): _step_melt(dt)

func _step_lava(dt: float) -> void:
	for i in range(lava_pools.size() - 1, -1, -1):
		lava_pools[i].life = float(lava_pools[i].life) - dt
		if float(lava_pools[i].life) <= 0.0: lava_pools.remove_at(i)
	if lava_pools.is_empty(): return
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or int(enemy.kind) in [13, 14, 24, 26] or s.Hack.is_hacked(enemy): continue
		for pool: Dictionary in lava_pools:
			var reach := float(pool.radius) + float(enemy.radius) * 0.5
			if Vector2(enemy.pos).distance_squared_to(Vector2(pool.pos)) <= reach * reach:
				enemy.pos = Vector2(enemy.pos) - Vector2(enemy.get("velocity", Vector2.ZERO)) * LAVA_SLOW * dt
				break
	_lava_tick_t -= dt
	if _lava_tick_t > 0.0: return
	_lava_tick_t += LAVA_TICK
	var per_pool := float(s.attack_damage()) * LAVA_DPS * LAVA_TICK
	var burn := float(s.attack_damage()) * 0.25
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
		var overlaps := 0
		for pool: Dictionary in lava_pools:
			var reach := float(pool.radius) + float(enemy.radius) * 0.5
			if Vector2(enemy.pos).distance_squared_to(Vector2(pool.pos)) <= reach * reach:
				overlaps += 1
				if overlaps >= LAVA_MAX_STACK: break
		if overlaps > 0:
			s.Effects.hit(s, "su_flare_lava", enemy, per_pool * float(overlaps), true, true, "burn")
			ignite(enemy, 1.5, burn)

func _step_melt(dt: float) -> void:
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0: continue
		if float(enemy.get("burn_time", 0.0)) > 0.0:
			enemy.melt_burn_t = float(enemy.get("melt_burn_t", 0.0)) + dt
		else:
			enemy.melt_burn_t = 0.0
	_melt_tick_t -= dt
	if _melt_tick_t > 0.0: return
	_melt_tick_t += 0.25
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or float(enemy.get("melt_burn_t", 0.0)) < MELT_TIME or s.Hack.is_hacked(enemy): continue
		var missing := maxf(0.0, float(enemy.max_hp) - float(enemy.hp))
		if missing <= 0.0: continue
		var share := MELT_BOSS_SHARE if int(enemy.kind) in [13, 14] else MELT_MISSING_SHARE
		s.Effects.hit(s, "su_flare_melt", enemy, missing * share * 0.25, false, true, "burn")

func _step_field(dt: float) -> void:
	for key: Vector2i in cells.keys():
		var left := float(cells[key]) - dt
		if left <= 0.0: cells.erase(key)
		else: cells[key] = left
	field_clock -= dt
	if field_clock > 0.0: return
	field_clock += FIELD_TICK
	var amount: float = stream_dps() * FIELD_SHARE * FIELD_TICK
	var burn: float = float(s.attack_damage()) * 0.25
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy) or bool(enemy.get("mine_dead", false)): continue
		if not _on_fire_ground(Vector2(enemy.pos), float(enemy.radius) + FIELD_BODY): continue
		s.Effects.hit(s, "perk_fire_field", enemy, amount, true, true, "burn")
		ignite(enemy, IGNITE_TIME, burn)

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

## 들불: one pass -- every burning enemy (a generation under WILD_MAX_GEN) lights the unlit ones within WILD_RADIUS. The sources
## (with their generation) are listed once at the start of the pass, so the fire moves one hop a pass; pairs compare by id and
## squared distance.
func _spread() -> void:
	var now := float(s.elapsed)
	var source_at := PackedVector2Array()
	var source_id := PackedInt32Array()
	var source_gen := PackedInt32Array()
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy) or not s.field.has_point(enemy.pos): continue
		if float(enemy.get("burn_time", 0.0)) <= 0.0: continue
		var gen := _generation(enemy)
		if gen >= WILD_MAX_GEN: continue
		source_at.append(enemy.pos)
		source_id.append(int(enemy.id))
		source_gen.append(gen)
	if source_at.is_empty(): return
	_hops = []
	var dps: float = stream_dps() * WILD_SHARE
	var burn: float = float(s.attack_damage()) * 0.25
	var count := source_at.size()
	for target: Dictionary in s.enemies:
		if target.hp <= 0 or bool(target.get("untargetable", false)) or s.Hack.is_hacked(target) or bool(target.get("mine_dead", false)): continue
		if now < float(target.get("wild_memory", -1.0)) or now < float(target.get("phoenix_until", -1.0)): continue
		if now - float(target.get("flame_touch_at", -99.0)) < FLAME_GRACE: continue
		var at: Vector2 = target.pos
		if not s.field.has_point(at): continue
		var id := int(target.id)
		var reach := WILD_RADIUS + float(target.radius)
		var reach_sq := reach * reach
		var best := -1
		var best_gen := 99
		var best_d := INF
		for k in count:
			if source_id[k] == id: continue
			var d := at.distance_squared_to(source_at[k])
			if d > reach_sq: continue
			var gen := source_gen[k]
			if gen < best_gen or (gen == best_gen and d < best_d):
				best_gen = gen
				best_d = d
				best = k
		if best < 0: continue
		var real: bool = float(target.get("burn_time", 0.0)) > 0.0 and now >= float(target.get("wild_memory", -1.0))
		target.wild_gen = 0 if real else best_gen + 1
		target.wild_until = now + WILD_TIME
		target.wild_memory = now + WILD_TIME + WILD_GRACE
		target.wild_dps = dps
		ignite(target, WILD_TIME, burn)
		if _hops.size() < WILD_FX: _hops.append([source_at[best], at, 0.3])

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
	s._revived()
	phoenix_due = true # the fire comes on the next tick (hurt() runs inside the hazard, shot and body loops)
	return true

func _phoenix() -> void:
	s.hostile.clear()
	var now := float(s.elapsed)
	var dps: float = float(s.attack_damage()) * PHOENIX_BURN
	var burn: float = float(s.attack_damage()) * 0.25
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy) or bool(enemy.get("mine_dead", false)): continue
		enemy.phoenix_until = now + PHOENIX_TIME
		enemy.phoenix_dps = dps
		enemy.wild_until = -1.0
		enemy.wild_memory = -1.0
		ignite(enemy, PHOENIX_TIME, burn)
	_phoenix_fx = PHOENIX_FX
	s.event.emit("ultimate_flare")

# --- drawing ------------------------------------------------------------------------------------------------------------------
## The burning ground, under the meteors (world.gd calls it right after the cold trail): one triangle batch for every cell (two
## soft glows each), rebuilt when the cells change or every GROUND_REBUILD s, and one line batch for the first GROUND_TONGUES
## cells' flame tongues -- two draw calls however much burns (the Iris Xe laptop is bound by draw calls).
func draw_ground(canvas: Node2D) -> void:
	for pool: Dictionary in lava_pools:
		var fade := clampf(float(pool.life) / 0.6, 0.0, 1.0)
		var r := float(pool.radius)
		canvas.draw_circle(Vector2(pool.pos), r, Color(0.95, 0.28, 0.06, 0.28 * fade))
		canvas.draw_circle(Vector2(pool.pos), r * 0.62, Color(1.0, 0.58, 0.14, 0.32 * fade))
		canvas.draw_arc(Vector2(pool.pos), r, 0.0, TAU, 24, Color(1.0, 0.72, 0.25, 0.55 * fade), 1.8, true)
	if cells.is_empty(): return
	var now := float(s.elapsed)
	if cells.size() != _ground_count or now - _ground_built_at >= GROUND_REBUILD or now < _ground_built_at: _build_ground()
	if not _ground_points.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), EnemyBars.order(_ground_points.size()), _ground_points, _ground_colours)
	var time := float(Time.get_ticks_msec()) * 0.001
	var lines := PackedVector2Array()
	var tones := PackedColorArray()
	for key: Vector2i in cells:
		if tones.size() >= GROUND_TONGUES: break
		var fade: float = clampf(float(cells[key]) / 0.5, 0.0, 1.0)
		var centre := _cell_spot(key)
		lines.append(centre)
		lines.append(centre + Vector2(sin(time * 7.0 + float(key.x * 3 + key.y)) * 3.0, -12.0 - 4.0 * fade))
		tones.append(Color(1.0, 0.85, 0.4, 0.6 * fade))
	if not tones.is_empty(): canvas.draw_multiline_colors(lines, tones, 2.0)

## A cell's drawn middle: its centre with a fixed jitter, so the patches do not line up.
static func _cell_spot(key: Vector2i) -> Vector2:
	var jitter := Vector2(float(posmod(key.x * 73 + key.y * 37, 17)) - 8.0, float(posmod(key.x * 29 + key.y * 61, 17)) - 8.0)
	return Vector2((float(key.x) + 0.5) * FIELD_CELL, (float(key.y) + 0.5) * FIELD_CELL) + jitter

func _build_ground() -> void:
	if _ground_shape.is_empty(): _ground_template()
	_ground_points = PackedVector2Array()
	_ground_colours = PackedColorArray()
	for key: Vector2i in cells:
		var level := int(round(clampf(float(cells[key]) / 0.5, 0.0, 1.0) * float(GROUND_FADES)))
		if level <= 0: continue
		_ground_points.append_array(Transform2D(0.0, _cell_spot(key)) * _ground_shape)
		_ground_colours.append_array(_ground_tones[level])
	_ground_built_at = float(s.elapsed)
	_ground_count = cells.size()

## One cell's look around the origin: a wide dark red glow and a smaller orange one a little higher, each a fan of GROUND_SIDES
## triangles bright in the middle and clear at the rim; its colours at every fade level.
const GROUND_SIDES := 8
func _ground_template() -> void:
	for layer in 2:
		var radius := 26.0 if layer == 0 else 15.0
		var middle := Vector2.ZERO if layer == 0 else Vector2(0.0, -3.0)
		for k in GROUND_SIDES:
			_ground_shape.append_array(PackedVector2Array([middle, middle + Vector2.from_angle(float(k) * TAU / float(GROUND_SIDES)) * radius,
				middle + Vector2.from_angle(float(k + 1) * TAU / float(GROUND_SIDES)) * radius]))
	_ground_tones = []
	for level in GROUND_FADES + 1:
		var fade := float(level) / float(GROUND_FADES)
		var tones := PackedColorArray()
		for layer in 2:
			var core := Color(0.85, 0.18, 0.04, 0.32 * fade) if layer == 0 else Color(1.0, 0.55, 0.15, 0.26 * fade)
			var rim := Color(core.r, core.g, core.b, 0.05 * fade if layer == 0 else 0.0)
			for k in GROUND_SIDES: tones.append_array(PackedColorArray([core, rim, rim]))
		_ground_tones.append(tones)

func draw(canvas: Node2D, glows: Array) -> void:
	if _phoenix_fx > 0.0:
		# 불사조: a ring of fire racing out from the ship and a tall flare on it.
		var go := 1.0 - _phoenix_fx / PHOENIX_FX
		var r := 60.0 + 620.0 * go
		canvas.draw_arc(s.player, r, 0.0, TAU, 64, Color(1.0, 0.55, 0.12, 0.8 * (1.0 - go)), 10.0 * (1.0 - go) + 2.0, true)
		canvas.draw_arc(s.player, r * 0.86, 0.0, TAU, 56, Color(1.0, 0.85, 0.35, 0.5 * (1.0 - go)), 3.0, true)
		glows.append([s.player, 120.0 * (1.0 - go) + 40.0, Color(1.0, 0.5, 0.1, 0.6 * (1.0 - go))])
	for hop: Array in _hops:
		var life: float = clampf(float(hop[2]) / 0.3, 0.0, 1.0)
		canvas.draw_line(hop[0], hop[1], Color(1.0, 0.5, 0.12, 0.55 * life), 3.0, true)
		glows.append([hop[1], 26.0, Color(1.0, 0.45, 0.1, 0.4 * life)])

## The cast of the ultimate, this ship's own look over world.gd's common flash (P3-01: moved from world._draw_ult_cast unchanged).
func draw_ult_cast(canvas: Node2D, _glows: Array, cast: float, at: Vector2, reach: float, _col: Color, _view: Rect2) -> void:
	var fade: float = 1.0 - cast
	var quick: float = clampf(cast * 2.2, 0.0, 1.0)
	canvas.draw_circle(at, reach * (0.08 + 0.92 * quick), Color(1.0, 0.55, 0.15, 0.20 * fade))
	canvas.draw_circle(at, reach * (0.05 + 0.5 * quick), Color(1.0, 0.85, 0.5, 0.35 * fade))
	for i in 28:
		var d := Vector2.from_angle(float(i) * TAU / 28.0)
		var from: Vector2 = at + d * reach * (0.1 + 0.5 * quick)
		canvas.draw_line(from, from + d * reach * (0.15 + 0.45 * fade) * (1.0 if i % 2 == 0 else 0.55), Color(1.0, 0.8, 0.4, 0.85 * fade), 4.0 * fade + 1.0, false)
	canvas.draw_arc(at, reach * (0.1 + 0.8 * clampf(cast * 1.25, 0.0, 1.0)), 0.0, TAU, 96, Color(1.0, 0.45, 0.1, 0.8 * fade), 18.0 * fade + 2.0, false)
