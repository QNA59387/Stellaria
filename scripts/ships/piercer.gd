extends "res://scripts/ships/ship_module.gd"
## 피어서's own perks, tiers 2 and 3 (user table 2026-12-11; numbers from docs/ai/SHIP_PERKS_OLD4_SPEC_20261212.md). The lance, its
## 관통 가속 trait and its built-in wall bounce stay in RunState / ShipKits / Synergy; this module adds the perks.
##   다중 반사: every main-gun lance bounces off the wall once more (EXTRA_BOUNCES); each bounce keeps Synergy.bounce_step's x1.5.
##   흡혈 창: every enemy the ship's own lance hits heals VAMP_HEAL (the beam's and the rift's hits too), at most VAMP_RATE a second;
##     what full health cannot take goes to the shield (not while it is broken).
##   차원 창: the gun is a beam lance (Synergy.fire_beam with shot.rift): RIFT_LANCE_DAMAGE x the shot to every enemy to the field's
##     edge, +15% for every enemy the firing passed (x3 at most; 무한 관통: its +30% rule), and each stretch keeps hurting for
##     RIFT_TIME s -- an enemy the firing missed that touches it takes the stretch's damage once.
##   생명 착취: a fatal hit is held off -- half health, and on the next tick the enemy shots within SIPHON_RADIUS are gone and every
##     enemy there loses SIPHON_SHARE of its maximum health (bosses and 차원 추격자 SIPHON_BOSS_SHARE), between SIPHON_MIN and
##     SIPHON_MAX x the attack; every 120 s.
## Also for every 피어서 lance (perk or not): shaped() keeps launch_damage / bounce_gain so 무한 관통 no longer wipes the bounce's x1.5.

const EXTRA_BOUNCES := 1
const BOUNCE_GAIN := 1.5 # Synergy.bounce_step's (kept there)
const BOUNCE_FX := 0.3

const VAMP_HEAL := 1.0
const VAMP_RATE := 6.0
const DROP_TIME := 0.35
const DROP_CAP := 24

const RIFT_LANCE_DAMAGE := 1.3
const RIFT_GROWTH := 1.15
const RIFT_GROWTH_CAP := 3.0
const RIFT_TIME := 1.0
const RIFT_CAP := 24
const RIFT_FLASH := 0.16

const SIPHON_RADIUS := 450.0
const SIPHON_SHARE := 0.25
const SIPHON_BOSS_SHARE := 0.04
const SIPHON_BOSSES := [13, 14, 26]
const SIPHON_MIN := 6.0
const SIPHON_MAX := 40.0
const SIPHON_RECHARGE := 120.0
const SIPHON_HEALTH := 0.5
const THREAD_TIME := 0.6
const THREAD_CAP := 24
const SIPHON_FLASH := 0.15

const CHAIN_LIFE := 1.5
const CHAIN_PULL := 140.0
const CHAIN_VULN := 0.20
const ABYSS_EVERY := 4
const ABYSS_WIDTH := 2.5
const ABYSS_DAMAGE := 2.60
const ABYSS_HEAL_SHARE := 0.02
const ABYSS_OVERKILL_SHARE := 0.50
const ABYSS_OVERKILL_CAP_MULT := 30.0

const VIOLET := Color(0.72, 0.45, 1.0)
const PINK := Color(1.0, 0.5, 0.85)
const MAGENTA := Color(1.0, 0.22, 0.82)

var vamp_bucket := VAMP_RATE
var siphon_ready_at := 0.0
var siphon_due := false
var _fx: Array = [] # [kind, a, b, life, extra]
var _flash := 0.0
var _chains: Array[Dictionary] = [] # [{a: int, b: int, left: float}]
var _abyss_volleys := 0
var _abyss_active := false
var abyss_overkill := 0.0

func _perk(id: String) -> bool:
	return s.stat(id) > 0.0

func _upgrade(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func extra_shots() -> int:
	if _upgrade("su_piercer_abyss"):
		_abyss_volleys += 1
		_abyss_active = (_abyss_volleys % ABYSS_EVERY == 0)
	else:
		_abyss_active = false
	return 0

# --- the kit (P3-01: moved here from ShipKits / Ultimates / RunState, unchanged) ---------------------------------------------------
## ult_boss_lock: 절대 균열 locks after Ultimates.BOSS_CASTS casts on a living boss (user 2026-10-23). excluded_*: the lance pierces
## and seeks on its own.
const KIT := {"ult_boss_lock": true, "excluded_effects": ["pierce", "seeker"], "excluded_ids": ["pierce", "seeker"]}

## The lance grows with every enemy it passes (ShipKits.PIERCE_GROWTH a hit; 무한 관통 its own way).
func gun_hit(bullet: Dictionary, _enemy: Dictionary) -> void:
	if bullet.has("beam_hit"): return # a beam (차원 창) grows in Synergy._beam_segment; its shot.damage is set per hit
	if s.StartUpgrades.active(s, "su_piercer_infinite"):
		# 무한 관통: +30% of the shot's first damage per enemy passed, up to +350%; the shot grows 5% a pierce, up to +60%.
		# The first damage is the launch damage times the wall bounces' gain (2026-12-12: it used to wipe the bounce's x1.5).
		var up: Dictionary = s.StartUpgrades.find("su_piercer_infinite")
		if not bullet.has("base_damage"):
			bullet.base_damage = float(bullet.damage)
			bullet.base_radius = float(bullet.radius)
		bullet.pierced = int(bullet.get("pierced", 0)) + 1
		var first := float(bullet.get("launch_damage", bullet.base_damage)) * float(bullet.get("bounce_gain", 1.0))
		bullet.damage = first * (1.0 + minf(float(up.pierce_damage_max), float(up.pierce_damage) * float(bullet.pierced)))
		bullet.radius = float(bullet.base_radius) * (1.0 + minf(float(up.pierce_size_max), float(up.pierce_size) * float(bullet.pierced)))
	else:
		bullet.damage = float(bullet.damage) * s.ShipKits.PIERCE_GROWTH

## 절대 균열.
func has_ultimate() -> bool:
	return true

func seeker_power_bonus() -> float:
	return 0.35 if s.meta_trait("mech_1") > 0.0 else 0.0 # Lv.15 유도 증폭: 유도 소환체 피해 +35%

func ultimate() -> void:
	s.ult_zone = {"pos": s.player, "radius": s.Ultimates.ZONE_RADIUS, "life": s.Ultimates.ZONE_TIME + s.meta_trait("ult_dur"), "tick": 0.0}

func excluded(card: Dictionary) -> bool:
	# The beam lance has no bullet to widen (the beam rule already drops pierce, homing and velocity).
	return _perk("perk_rift_lance") and String(card.get("effect", "")) == "bullet_size"

# --- 다중 반사 and the lance's own numbers ----------------------------------------------------------------------------------------
func extra_bounces() -> int:
	return EXTRA_BOUNCES if _perk("perk_multi_bounce") else 0

func shaped(bullet: Dictionary) -> void:
	bullet.bounce_left = int(bullet.get("bounce_left", 0)) + extra_bounces()
	if _abyss_active and not bool(bullet.get("drone", false)):
		bullet.abyss = true
		bullet.radius = float(bullet.get("radius", 5.0)) * ABYSS_WIDTH
		bullet.damage = float(bullet.damage) * ABYSS_DAMAGE + abyss_overkill
		abyss_overkill = 0.0
		_abyss_active = false
	# 무한 관통 rebuilds the damage from these on every hit (ShipKits.on_bullet_hit): the bounce gains survive.
	bullet.launch_damage = float(bullet.damage)
	bullet.bounce_gain = 1.0
	if _perk("perk_vampire_lance"): bullet.vamp = true

## A lance (or a beam's corner) at the wall: the flash. `normal` points back into the field.
func on_bounce(shot: Dictionary, at: Vector2, normal: Vector2) -> void:
	if bool(shot.get("split", false)): return
	if not shot.has("beam_hit") and String(shot.get("style", "")) != "piercer": return
	var heading: Vector2 = Vector2(shot.get("velocity", normal)).normalized()
	var walls := int(shot.get("bounced", 1)) if not shot.has("beam_hit") else 1
	_add_fx(["lance_bounce", at, heading, BOUNCE_FX, [normal, walls]])

# --- 흡혈 창 ------------------------------------------------------------------------------------------------------------------
func on_hit(bullet: Dictionary, enemy: Dictionary) -> void:
	if bullet.has("src") or bool(bullet.get("drone", false)): return # fragments (rebound, shrapnel, missile) and drones do not heal
	lance_hit(enemy)
	if _upgrade("su_piercer_chain") and int(enemy.get("id", 0)) > 0 and not s.Hack.is_hacked(enemy):
		var ids: Array = bullet.get("chain_ids", [])
		var eid := int(enemy.id)
		if not ids.is_empty():
			var prev_id := int(ids[ids.size() - 1])
			if prev_id != eid:
				_chains.append({"a": prev_id, "b": eid, "left": CHAIN_LIFE})
				enemy.vuln = maxf(float(enemy.get("vuln", 0.0)), CHAIN_VULN)
				enemy.vuln_until = maxf(float(enemy.get("vuln_until", -1.0)), float(s.elapsed) + CHAIN_LIFE)
				for other: Dictionary in s.enemies:
					if int(other.id) == prev_id and other.hp > 0:
						other.vuln = maxf(float(other.get("vuln", 0.0)), CHAIN_VULN)
						other.vuln_until = maxf(float(other.get("vuln_until", -1.0)), float(s.elapsed) + CHAIN_LIFE)
						break
		ids.append(eid)
		bullet.chain_ids = ids
	if bool(bullet.get("abyss", false)):
		s.heal(float(s.max_hp) * ABYSS_HEAL_SHARE)
		if float(enemy.hp) <= 0.0:
			var over := absf(float(enemy.hp))
			abyss_overkill = minf(float(s.attack_damage()) * ABYSS_OVERKILL_CAP_MULT, abyss_overkill + over * ABYSS_OVERKILL_SHARE)

## One hit of the ship's lance (bullet, piece, beam or rift) on `enemy`.
func lance_hit(enemy: Dictionary) -> void:
	if not _perk("perk_vampire_lance") or s.dying or s.over: return
	if int(enemy.get("id", 0)) < 0 or s.Hack.is_hacked(enemy): return
	if vamp_bucket < 1.0: return
	vamp_bucket -= 1.0
	var added: float = s.heal(VAMP_HEAL)
	var shielded := 0.0
	if added < VAMP_HEAL and float(s.shield_lock) <= 0.0:
		shielded = clampf(VAMP_HEAL - added, 0.0, maxf(0.0, float(s.stat("shield")) - float(s.shield)))
		s.shield = float(s.shield) + shielded
	if added > 0.0 or shielded > 0.0: _add_fx(["vamp_drop", Vector2(enemy.pos), Vector2.ZERO, DROP_TIME, shielded > added])

# --- 차원 창 ------------------------------------------------------------------------------------------------------------------
## The growth on the k-th enemy a beam firing reaches (Synergy._beam_segment): x1.15 per enemy passed, at most x3; with 무한 관통
## its own +30% per enemy, at most +350%.
static func growth(state: RefCounted, shot: Dictionary) -> float:
	var passed := int(shot.get("passed", 0))
	if state.StartUpgrades.active(state, "su_piercer_infinite"):
		var up: Dictionary = state.StartUpgrades.find("su_piercer_infinite")
		return 1.0 + minf(float(up.pierce_damage_max), float(up.pierce_damage) * float(passed))
	return minf(RIFT_GROWTH_CAP, pow(RIFT_GROWTH, float(passed)))

## Keeps RIFT_CAP rifts hurting: the oldest stops at the next one (Synergy._add_beam calls it).
static func limit_rifts(state: RefCounted) -> void:
	var live := 0
	for beam: Dictionary in state.beams:
		if bool(beam.get("rift", false)) and float(beam.get("linger", 0.0)) > 0.0: live += 1
	if live <= RIFT_CAP: return
	for beam: Dictionary in state.beams:
		if live <= RIFT_CAP: break
		if bool(beam.get("rift", false)) and float(beam.get("linger", 0.0)) > 0.0:
			beam.linger = 0.0
			live -= 1

# --- 생명 착취 ------------------------------------------------------------------------------------------------------------------
func save_from_death() -> bool:
	if not _perk("perk_life_siphon") or float(s.elapsed) < siphon_ready_at: return false
	siphon_ready_at = float(s.elapsed) + SIPHON_RECHARGE
	s.hp = maxf(1.0, float(s.max_hp) * SIPHON_HEALTH)
	s._revived()
	siphon_due = true # the drain comes on the next tick (hurt() runs inside the hazard, shot and body loops)
	return true

func _drain() -> void:
	var at: Vector2 = s.player
	for shot_left: Dictionary in s.hostile.duplicate():
		if at.distance_to(shot_left.pos) <= SIPHON_RADIUS: s.hostile.erase(shot_left)
	var attack: float = float(s.attack_damage())
	var threads := 0
	for enemy: Dictionary in s.enemies.duplicate():
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or bool(enemy.get("mine_dead", false)) or s.Hack.is_hacked(enemy): continue
		if at.distance_to(enemy.pos) > SIPHON_RADIUS + float(enemy.radius): continue
		var share := SIPHON_BOSS_SHARE if int(enemy.kind) in SIPHON_BOSSES else SIPHON_SHARE
		var amount := clampf(float(enemy.max_hp) * share, SIPHON_MIN * attack, SIPHON_MAX * attack)
		var from := Vector2(enemy.pos)
		s.Effects.hit(s, "perk_life_siphon", enemy, amount, false, true, "drain")
		if threads < THREAD_CAP:
			_fx.append(["siphon_thread", from, Vector2.ZERO, THREAD_TIME, 1.0 if threads % 2 == 0 else -1.0])
			threads += 1
	_flash = SIPHON_FLASH
	s.event.emit("life_siphon")

# --- every tick -------------------------------------------------------------------------------------------------------------
func step(dt: float) -> void:
	vamp_bucket = minf(VAMP_RATE, vamp_bucket + VAMP_RATE * dt)
	if siphon_due and not s.dying and not s.over:
		siphon_due = false
		_drain()
	_flash = maxf(0.0, _flash - dt)
	if not _fx.is_empty():
		for item: Array in _fx: item[3] = float(item[3]) - dt
		_fx = _fx.filter(func(item: Array) -> bool: return float(item[3]) > 0.0)
	if not _chains.is_empty(): _step_chains(dt)

func _step_chains(dt: float) -> void:
	var by_id := {}
	for enemy: Dictionary in s.enemies:
		if enemy.hp > 0: by_id[int(enemy.id)] = enemy
	for i in range(_chains.size() - 1, -1, -1):
		var ch: Dictionary = _chains[i]
		ch.left = float(ch.left) - dt
		var ea: Variant = by_id.get(int(ch.a))
		var eb: Variant = by_id.get(int(ch.b))
		if float(ch.left) <= 0.0 or ea == null or eb == null:
			_chains.remove_at(i)
			continue
		var pa := Vector2(ea.pos)
		var pb := Vector2(eb.pos)
		var dist := pa.distance_to(pb)
		if dist > float(ea.radius) + float(eb.radius) + 4.0:
			var pull := CHAIN_PULL * dt
			var dir := pa.direction_to(pb)
			if int(ea.kind) not in [13, 14, 24, 26] and not s.SpecialEnemies.rush_locked(ea): ea.pos = pa + dir * pull
			if int(eb.kind) not in [13, 14, 24, 26] and not s.SpecialEnemies.rush_locked(eb): eb.pos = pb - dir * pull

func _add_fx(item: Array) -> void:
	var kind := String(item[0])
	var same := 0
	for other: Array in _fx:
		if String(other[0]) == kind: same += 1
	if same >= (DROP_CAP if kind == "vamp_drop" else 32): return
	_fx.append(item)

# --- drawing ------------------------------------------------------------------------------------------------------------------
func draw(canvas: Node2D, glows: Array) -> void:
	_draw_rifts(canvas, glows)
	if not _chains.is_empty():
		var by_id := {}
		for enemy: Dictionary in s.enemies:
			if enemy.hp > 0: by_id[int(enemy.id)] = enemy
		for ch: Dictionary in _chains:
			var ea: Variant = by_id.get(int(ch.a))
			var eb: Variant = by_id.get(int(ch.b))
			if ea == null or eb == null: continue
			var fade := clampf(float(ch.left) / 0.4, 0.0, 1.0)
			canvas.draw_line(Vector2(ea.pos), Vector2(eb.pos), Color(0.95, 0.22, 0.48, 0.85 * fade), 2.5, true)
	if _flash > 0.0:
		canvas.draw_rect(Rect2(s.field).grow(400.0), Color(0.25, 0.05, 0.45, 0.25 * _flash / SIPHON_FLASH), true)
	var ship: Vector2 = s.player
	for item: Array in _fx:
		var life := float(item[3])
		match String(item[0]):
			"lance_bounce":
				var t := 1.0 - life / BOUNCE_FX
				var at: Vector2 = item[1]
				var normal: Vector2 = item[4][0]
				var tone: Color = VIOLET if int(item[4][1]) <= 1 else Color(1.0, 0.82, 0.96)
				var along := normal.orthogonal()
				canvas.draw_line(at - along * 22.0, at + along * 22.0, Color(tone, 0.9 * (1.0 - t)), 3.0 - 1.5 * t, true)
				var heading: Vector2 = item[2]
				for k in 6:
					var d := heading.rotated((float(k) - 2.5) * 0.22)
					var p := at + d * (8.0 + 46.0 * t) * (0.7 + 0.1 * float(k % 3))
					canvas.draw_line(p - d * 5.0, p, Color(tone.lerp(Color.WHITE, 0.4), 0.85 * (1.0 - t)), 1.5, true)
				if t < 0.4: glows.append([at, 30.0, Color(tone, 0.4 * (1.0 - t / 0.4))])
			"vamp_drop":
				var go := clampf(1.0 - life / DROP_TIME, 0.0, 1.0)
				var shield_drop := bool(item[4])
				var to: Vector2 = s.shield_draw_center() + Vector2(item[1]).direction_to(s.shield_draw_center()) * -s.shield_draw_radius() if shield_drop else ship
				var eased := go * go * (3.0 - 2.0 * go)
				var p: Vector2 = Vector2(item[1]).lerp(to, eased)
				var core := Color(0.85, 0.18, 0.45) if not shield_drop else Color(0.7, 0.88, 1.0)
				var rim := Color(1.0, 0.6, 0.8) if not shield_drop else Color(0.95, 0.98, 1.0)
				if go < 0.85:
					canvas.draw_circle(p, 3.5, Color(rim, 0.55))
					canvas.draw_circle(p, 2.5, core)
				else:
					var flash := (go - 0.85) / 0.15
					canvas.draw_circle(to, 6.0 * (0.5 + flash), Color(rim, 0.6 * (1.0 - flash)))
			"siphon_thread":
				var t := 1.0 - life / THREAD_TIME
				var from: Vector2 = item[1]
				var bulge: Vector2 = from.direction_to(ship).orthogonal() * from.distance_to(ship) * 0.25 * float(item[4])
				var mid: Vector2 = from.lerp(ship, 0.5) + bulge
				var points := PackedVector2Array()
				var colours := PackedColorArray()
				var fade := 1.0 - clampf((t - 0.75) / 0.25, 0.0, 1.0)
				var bead := clampf(t / 0.75, 0.0, 1.0)
				for k in 10:
					var u := float(k) / 9.0
					if u < bead - 0.35: continue # the thread fades behind the bead
					points.append(from.lerp(mid, u).lerp(mid.lerp(ship, u), u))
					colours.append(Color(Color(0.85, 0.15, 0.4).lerp(Color(0.71, 0.55, 1.0), u), 0.8 * fade))
				if points.size() >= 2: canvas.draw_polyline_colors(points, colours, 2.0, true)
				var head: Vector2 = from.lerp(mid, bead).lerp(mid.lerp(ship, bead), bead)
				canvas.draw_circle(head, 3.0, Color(1.0, 0.9, 1.0, fade))
				if t < 0.35:
					canvas.draw_arc(from, lerpf(28.0, 8.0, t / 0.35), 0.0, TAU, 20, Color(0.71, 0.55, 1.0, 0.8 * (1.0 - t / 0.35)), 2.0, true)

## 차원 창's beams: the firing as a spear (0.16 s), then the rift as a jagged crack while it still hurts. Batched: each layer is one
## draw_multiline_colors call however many rifts there are.
func _draw_rifts(canvas: Node2D, glows: Array) -> void:
	var dark := PackedVector2Array()
	var dark_c := PackedColorArray()
	var edges := PackedVector2Array()
	var edges_c := PackedColorArray()
	for beam: Dictionary in s.beams:
		if not bool(beam.get("rift", false)): continue
		var from := Vector2(beam.from)
		var to := Vector2(beam.to)
		var length := from.distance_to(to)
		if length < 1.0: continue
		var along := from.direction_to(to)
		var side := along.orthogonal()
		if float(beam.life) > 0.0:
			var fade := clampf(float(beam.life) / float(beam.max), 0.0, 1.0)
			canvas.draw_line(from, to, Color(0.55, 0.2, 0.95, 0.25 * fade), 20.0, false)
			var head := to - along * 24.0
			canvas.draw_colored_polygon(PackedVector2Array([from + side * 5.0, head + side * 3.0, head - side * 3.0, from - side * 5.0]), Color(MAGENTA, 0.8 * fade))
			canvas.draw_colored_polygon(PackedVector2Array([to, head + side * 12.0, head + along * 6.0, head - side * 12.0]), Color(MAGENTA.lerp(Color.WHITE, 0.25), 0.9 * fade))
			canvas.draw_line(from, head + along * 8.0, Color(1, 1, 1, 0.95 * fade), 3.0, false)
			glows.append([head, 46.0, Color(0.8, 0.25, 1.0, 0.45 * fade)])
		var left := clampf(float(beam.get("linger", 0.0)) / RIFT_TIME, 0.0, 1.0)
		if left <= 0.0: continue
		# The crack's shape is worked out once per stretch (it never moves) and only its fade changes.
		if not beam.has("crack"): beam.crack = _crack(from, to, along, side, length)
		var crack: Array = beam.crack
		var lines: PackedVector2Array = crack[0]
		var rims: PackedVector2Array = crack[1]
		var shards: PackedVector2Array = crack[2]
		dark.append_array(lines)
		dark_c.append_array(_filled(lines.size() >> 1, Color(0.09, 0.02, 0.12, 0.75 * left)))
		edges.append_array(rims)
		edges_c.append_array(_filled(rims.size() >> 1, Color(0.82, 0.48, 1.0, left)))
		# The shards drift out of the crack as it closes (the part that moves: a few points).
		for k in range(0, shards.size(), 3):
			var p: Vector2 = shards[k]
			var drift: Vector2 = shards[k + 1] * (4.0 + 10.0 * left)
			edges.append(p + drift); edges.append(p + drift * 0.6 + shards[k + 2])
			edges_c.append(Color(0.95, 0.75, 1.0, 0.8 * left))
	if not dark.is_empty(): canvas.draw_multiline_colors(dark, dark_c, 5.0)
	if not edges.is_empty(): canvas.draw_multiline_colors(edges, edges_c, 1.5)

## A rift's crack: zig-zag points every 26 px, +-4 px from a per-stretch seed, as [centre segments, the two rims' segments,
## shards (point, outward unit, a 3 px step along) every 4th point].
static func _crack(from: Vector2, to: Vector2, along: Vector2, side: Vector2, length: float) -> Array:
	var lines := PackedVector2Array()
	var rims := PackedVector2Array()
	var shards := PackedVector2Array()
	var seed := int(absf(from.x) * 7.0 + absf(from.y) * 13.0 + absf(to.x) * 3.0)
	var count := mini(120, maxi(2, int(length / 26.0)))
	var rim := side * 3.0
	var last := from
	for k in range(1, count + 1):
		var u := float(k) / float(count)
		var wobble := 0.0 if k == count else float(((seed + k * 37) % 9) - 4)
		var p := from.lerp(to, u) + side * wobble
		lines.append(last); lines.append(p)
		rims.append(last + rim); rims.append(p + rim)
		rims.append(last - rim); rims.append(p - rim)
		if k % 4 == 0:
			shards.append(p); shards.append(side * (1.0 if (seed + k) % 2 == 0 else -1.0)); shards.append(along * 3.0)
		last = p
	return [lines, rims, shards]

static func _filled(count: int, color: Color) -> PackedColorArray:
	var colors := PackedColorArray()
	colors.resize(count)
	colors.fill(color)
	return colors

## The cast of the ultimate, this ship's own look over world.gd's common flash (P3-01: moved from world._draw_ult_cast unchanged).
func draw_ult_cast(canvas: Node2D, _glows: Array, cast: float, at: Vector2, reach: float, _col: Color, _view: Rect2) -> void:
	var fade: float = 1.0 - cast
	var quick: float = clampf(cast * 2.2, 0.0, 1.0)
	canvas.draw_circle(at, reach * 0.55 * quick, Color(0.12, 0.02, 0.2, 0.55 * fade))
	for i in 30:
		var swirl: float = float(i) * 2.399 + cast * 5.0
		var rr: float = reach * (1.0 - cast) * fposmod(float(i) * 0.137 + 0.2, 1.0)
		canvas.draw_circle(at + Vector2.from_angle(swirl) * rr, 3.0 * fade + 1.0, Color(0.95, 0.7, 1.0, 0.85 * fade))
	canvas.draw_arc(at, reach * (1.0 - 0.8 * cast), 0.0, TAU, 96, Color(0.9, 0.5, 1.0, 0.9 * fade), 6.0, false)
