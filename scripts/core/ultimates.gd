extends RefCounted
## Ultimates (user request 2026-10-16). Charge: 1.4 per second flying, 0.42 per kill, 25 per boss; fired with Space.
## (2026-10-23: time charge x2 (was 0.7), kill charge to 30% (was 1.4), the boss kill unchanged.)
##   오리온  역행        : (2026-10-22, was 재정비) the ship flies back along its last 5 s in 0.6 s, like Tracer's Recall, and
##                         comes back with the health, shield, stamina and parry cooldown it had then (never worse than now);
##                         on arrival 1 s invincible, enemies close by pushed away and enemy shots close by wiped.
##   플레어  태양 폭발    : a huge blast hurts everything on screen and sets it burning for 8 s; the burning spread when one dies.
##   스플리터 번개 폭풍    : for 3 s lightning keeps striking random enemies (three every 0.15 s), stunning them.
##   타이탄  철벽 요새    : 3 s in which nothing can hurt the ship; the damage it would have taken is stored and goes out as a shockwave.
##   스위프트 절대영도    : 5 s in which enemy shots and boss attacks stand still and every enemy is frozen (Freeze: x2 damage, the
##                         third hit breaks the ice with a 150% burst and a 3 s slow; a boss stays put until the ult ends).
##   피어서  절대 균열    : a field at the ship's position (it stays there) that cuts enemies' maximum health by 5% every 0.25 s down to
##                         -50% (-25% for bosses) and returns 1 health to the ship for each enemy cut per tick.
## All timers live on the run state (`ult_*`) and are advanced by `step`.

const MAX := 100.0
const PASSIVE_RATE := 1.4
const KILL_CHARGE := 0.42
const BOSS_CHARGE := 25.0

const GUARD_TIME := 4.0
## 철벽 요새's charge (user request 2026-10-22): the stored damage as a share of the ship's maximum health; 100% = its max health.
## The shockwave grows with it up to FORTRESS_CAP (1000% since 2026-10-23; it used to be unlimited, 16,000 by tanking on purpose).
const FORTRESS_CAP := 10.0 # 1000% (user request 2026-10-23)
## Damage blocked during 철벽 요새 is converted into stored release power at 250%.
## This changes the stored percentage, not the rate at which the ultimate gauge fills.
const FORTRESS_STORE_MULTIPLIER := 2.5
## Ramming during 철벽 요새: while touching an enemy the ram repeats every FORTRESS_RAM_GAP s and each adds FORTRESS_RAM_CHARGE
## (40% each; 0.35 fell just short with frame timing), so continuous contact during the current 3 s duration reaches about 600%.
const FORTRESS_RAM_GAP := 0.2
const FORTRESS_RAM_CHARGE := 0.40
## Ultimate charge by ship (user request 2026-10-22: by how much each ultimate is worth): the strongest fill slowest.
const CHARGE_RATE := {"orion": 1.30, "flare": 0.85, "splitter": 1.0, "titan": 0.90, "swift": 0.75, "piercer": 0.95, "nova_core": 0.425, "valkyrie": 1.25, "eclipse": 0.90, "bastion": 0.90, "virus": 0.95, "chronos": 0.90, "colossus": 1.0, "seraphim": 0.85, "venom": 0.80, "flasker": 0.85}
## 태양 폭발's buffs while it burns (user request 2026-10-22).
const FIRE_RATE_BONUS := 0.3
const FIRE_SPEED_BONUS := 0.25
## 절대 균열's afterimages: a meteor that dies with its maximum health cut leaves one for ECHO_TIME; a meteor touching it loses
## ECHO_CUT of its maximum health over ECHO_DRAIN seconds, once.
const ECHO_TIME := 10.0
const ECHO_CUT := 0.3
const ECHO_DRAIN := 3.0

## 루멘's ultimate charges 30% faster than the fastest other ship (2026-12-11 user: "궁극기는 다른 적보다 순환 빠르게";
## MASTER_PLAN_V2 3-2 #1, literal: faster than every ship -- 1.30 x 1.3 = 1.69).
const ABOVE_FASTEST := {"lumen": 1.3}
static func charge_rate(ship_id: String) -> float:
	if ABOVE_FASTEST.has(ship_id):
		var fastest := 0.0
		for other: String in CHARGE_RATE: fastest = maxf(fastest, float(CHARGE_RATE[other]))
		return fastest * float(ABOVE_FASTEST[ship_id])
	return float(CHARGE_RATE.get(ship_id, 1.0))
const REWIND_TIME := 0.6
const REWIND_SPAN := 5.0
const REWIND_STEP := 0.05
const REWIND_PUSH := 260.0
## 역행's shockwaves (user request 2026-10-23): one where the ship leaves and one where it lands. Each deals 100 at the base
## attack (7) and grows with attack upgrades, pushes ordinary enemies away and slows them by half for REWIND_SLOW_TIME s.
const REWIND_WAVE_DAMAGE := 150.0 # 100 -> 150 at base attack 7 (2026-10-23 balance: 오리온's ultimate was the weakest)
const REWIND_SLOW := 0.5
const REWIND_SLOW_TIME := 2.0
const FIRE_TIME := 8.0
const STORM_TIME := 3.0
const FORTRESS_TIME := 3.0
const FREEZE_TIME := 5.0
const ZONE_TIME := 4.0
const ZONE_RADIUS := 300.0
const ZONE_TICK := 0.25
const ZONE_CUT := 0.08 # 13 cuts reach 100% within the 4 s field (2026-10-22)
const ZONE_CAP := 0.5
const BOSS_CUT_PER_CAST := 0.25
const BOSS_CASTS := 2 # 절대 균열 locks after this many casts on a living boss

## Whether the ship's ultimate is locked now (피어서 after BOSS_CASTS casts on a boss that still lives; user decision 2026-10-23).
static func locked(s: RefCounted) -> bool:
	if not bool(s.ShipKits.traits(s).get("ult_boss_lock", false)): return false
	for enemy: Dictionary in s.enemies:
		if enemy.hp > 0 and int(enemy.kind) in [13, 14] and int(enemy.get("ult_casts", 0)) >= BOSS_CASTS: return true
	return false

## Every ship's module casts its own ultimate (P3-01: the original six too); a run with no ship applied (no module) gets 역행.
## The cast flash is KIT ult_burst wide (플레어's 700), else 300.
static func activate(s: RefCounted, _ship_id: String) -> void:
	if s.ship_module != null and s.ship_module.has_ultimate(): s.ship_module.ultimate()
	else: _orion(s)
	s.effect.emit("ultimate", s.player, Vector2.ZERO, float(s.ShipKits.traits(s).get("ult_burst", 300.0)))
	s.shake.emit(8.0, 0.5)

## What the rewind brings back, sampled every REWIND_STEP while flying (RunState.tick).
static func snapshot(s: RefCounted) -> Dictionary:
	return {"pos": Vector2(s.player), "aim": Vector2(s.aim), "velocity": Vector2(s.velocity), "dashing": float(s.dash_time) > 0.0, "hp": float(s.hp), "shield": float(s.shield), "shield_lock": float(s.shield_lock), "stamina": float(s.stamina), "parry_cd": float(s.parry_cd)}

## Records the ship's state for the rewind (only the 오리온 needs it, but it is cheap).
static func record(s: RefCounted, dt: float) -> void:
	if s.dying or s.ult_rewind > 0.0: return
	s.rewind_clock += dt
	if s.rewind_clock < REWIND_STEP: return
	s.rewind_clock = 0.0
	var sample := snapshot(s)
	sample.n = roundi(float(s.elapsed) / REWIND_STEP) # a fixed sample number: the preview's dashes stay where they were laid
	s.rewind_log.append(sample)
	while s.rewind_log.size() > int(REWIND_SPAN / REWIND_STEP): s.rewind_log.pop_front()

static func _orion(s: RefCounted) -> void:
	if s.rewind_log.is_empty(): s.rewind_log.append(snapshot(s))
	var path: Array = [Vector2(s.player)]
	for i in range(s.rewind_log.size() - 1, -1, -1): path.append(Vector2(s.rewind_log[i].pos))
	s.rewind_path = path
	_rewind_wave(s, Vector2(s.player)) # the shockwave where the ship leaves
	s.effect.emit("rewind_arrive", s.player, Vector2.ZERO, REWIND_PUSH)
	s.ult_rewind = REWIND_TIME
	s.invincible = maxf(s.invincible, REWIND_TIME + 0.05)
	s.dash_time = 0.0
	s.destination = Vector2.INF
	s.velocity = Vector2.ZERO

## The flight back: the ship follows its recorded path from now to 5 s ago, faster at the start and slowing into the end.
static func _rewind_step(s: RefCounted, dt: float) -> void:
	s.ult_rewind = maxf(0.0, s.ult_rewind - dt)
	var path: Array = s.rewind_path
	if path.size() > 1:
		var u: float = 1.0 - float(s.ult_rewind) / REWIND_TIME
		var eased: float = 1.0 - pow(1.0 - u, 2.0)
		var f: float = eased * float(path.size() - 1)
		var i := mini(int(f), path.size() - 2)
		s.player = Vector2(path[i]).lerp(Vector2(path[i + 1]), f - float(i))
	s.invincible = maxf(s.invincible, 0.05)
	if s.ult_rewind <= 0.0: _rewind_arrive(s)

static func _rewind_arrive(s: RefCounted) -> void:
	var back: Dictionary = s.rewind_log[0] if not s.rewind_log.is_empty() else snapshot(s)
	var bounds: Rect2 = s.player_bounds()
	s.player = Vector2(back.pos).clamp(bounds.position, bounds.end) # the field may have changed since
	s.BossSpecial.constrain_player(s)
	var hp_before: float = float(s.hp)
	s.hp = clampf(maxf(s.hp, float(back.hp)), 0.0, s.max_hp)
	var healed_hp := float(s.hp) > hp_before + 0.01
	s.shield = clampf(maxf(s.shield, float(back.shield)), 0.0, s.stat("shield"))
	s.shield_lock = minf(s.shield_lock, float(back.shield_lock))
	s.stamina = clampf(maxf(s.stamina, float(back.stamina)), 0.0, s.max_stamina())
	s.parry_cd = minf(s.parry_cd, float(back.parry_cd))
	s.invincible = maxf(s.invincible, 1.0)
	var guard_add: float = float(s.meta_trait("mech_rewind_guard"))
	if guard_add > 0.0: s.ult_guard = maxf(float(s.ult_guard), guard_add)
	if s.ship_module != null: s.ship_module.on_rewind_complete(healed_hp)
	# The landing shockwave: damage, push (bosses stand) and slow; enemy shots close by are gone.
	_rewind_wave(s, Vector2(s.player))
	for bullet: Dictionary in s.hostile.duplicate():
		if s.player.distance_to(bullet.pos) < REWIND_PUSH * 0.85: s.hostile.erase(bullet)
	s.rewind_log.clear()
	s.rewind_path = []
	s.effect.emit("rewind_arrive", s.player, Vector2.ZERO, REWIND_PUSH)
	s.shake.emit(5.0, 0.3)

## One 역행 shockwave at `at`: REWIND_WAVE_DAMAGE at the base attack (scaled by the current attack), ordinary enemies pushed
## out to REWIND_PUSH, everything in it (bosses too) slowed by REWIND_SLOW for REWIND_SLOW_TIME s.
static func _rewind_wave(s: RefCounted, at: Vector2) -> void:
	var amount: float = s.attack_damage() * REWIND_WAVE_DAMAGE / 7.0 # 14.3x attack (the ratio set at base attack 7; it grows with the 2026-10-23 buff)
	# 시간 붕괴 + 기체 레벨 특성 궁 강화:
	amount *= s.StartUpgrades.value(s, "su_orion_collapse", "wave_damage", 1.0) * (1.0 + s.meta_trait("ult_power"))
	var reach: float = REWIND_PUSH * s.StartUpgrades.value(s, "su_orion_collapse", "wave_radius", 1.0)
	s.effect.emit("rewind_wave", at, Vector2.ZERO, reach)
	for enemy: Dictionary in s.enemies.duplicate():
		if enemy.hp <= 0: continue
		var offset: Vector2 = Vector2(enemy.pos) - at
		var distance: float = offset.length()
		if distance > reach + float(enemy.radius): continue
		s.Effects.hit(s, "ult", enemy, amount, true, true, "")
		enemy.rewind_slow_until = float(s.elapsed) + REWIND_SLOW_TIME + s.meta_trait("ult_dur")
		var boss_hit: bool = int(enemy.kind) in [13, 14]
		var seal_time: float = 2.0 + float(s.meta_trait("ult_dur"))
		if s.StartUpgrades.active(s, "su_orion_collapse"):
			seal_time = s.StartUpgrades.value(s, "su_orion_collapse", "seal_boss" if boss_hit else "seal", seal_time)
		enemy.seal_until = maxf(float(enemy.get("seal_until", 0.0)), float(s.elapsed) + seal_time)
		enemy.seal_length = enemy.seal_until - float(s.elapsed)
		if int(enemy.kind) in [13, 14] or s.SpecialEnemies.rush_locked(enemy): continue # bosses stand; a 차원 추격자 keeps its line
		var away := offset.normalized() if distance > 0.01 else Vector2.UP
		enemy.pos = Vector2(enemy.pos) + away * (REWIND_PUSH + float(enemy.radius) - distance) * 0.7
		enemy.velocity = Vector2(enemy.get("velocity", Vector2.ZERO)) + away * 260.0
	s.shake.emit(5.0, 0.3)

## 태양 폭발 (user decision 2026-10-24): for FIRE_TIME s the flamethrower reaches 30% further and its cone opens 30 degrees wider; with
## 전방위 화염 (already all round) it reaches 30% further and burns 30% harder. The flame turns deep red meanwhile (world.gd).
const FIRE_REACH := 1.3
const FIRE_WIDEN := PI / 12.0 # each side: 30 degrees in all
const FIRE_RING_DAMAGE := 1.3
static func _flare(s: RefCounted) -> void:
	s.ult_fire = FIRE_TIME + s.meta_trait("ult_dur")

## Advances every running ultimate (called each tick).
static func step(s: RefCounted, dt: float) -> void:
	_step_echoes(s, dt)
	if s.ult_rewind > 0.0: _rewind_step(s, dt)
	record(s, dt)
	s.ult_guard = maxf(0.0, s.ult_guard - dt)
	s.ult_fire = maxf(0.0, s.ult_fire - dt)
	s.ult_freeze = maxf(0.0, s.ult_freeze - dt)
	if s.ship_module != null: s.ship_module.step_ultimate(dt)
	if s.ult_storm > 0.0:
		s.ult_storm -= dt
		s.ult_storm_tick -= dt
		if s.ult_storm_tick <= 0.0:
			s.ult_storm_tick = 0.15
			_strike(s)
		if s.ult_storm <= 0.0: _storm_refund(s)
	if s.ult_fortress > 0.0:
		s.ult_fortress -= dt
		if s.ult_fortress <= 0.0: _fortress_burst(s)
	if not s.ult_zone.is_empty():
		var zone: Dictionary = s.ult_zone
		if s.StartUpgrades.active(s, "su_piercer_rift"): zone.pos = s.player # 이동 균열: the rift moves with the ship
		zone.life = float(zone.life) - dt
		zone.tick = float(zone.tick) - dt
		if zone.tick <= 0.0:
			zone.tick = ZONE_TICK
			_cut(s, zone)
		if zone.life <= 0.0: s.ult_zone = {}

## 폭풍 회수: when the storm ends, 5% of the gauge back per enemy it killed, at most 10 (50%).
static func _storm_refund(s: RefCounted) -> void:
	if s.StartUpgrades.active(s, "su_splitter_refund") and not s.storm_kills.is_empty():
		var up: Dictionary = s.StartUpgrades.find("su_splitter_refund")
		var back: float = float(up.refund_per_kill) * float(mini(int(up.refund_kills), s.storm_kills.size()))
		s.ult_charge = minf(MAX, float(s.ult_charge) + back)
		s.effect.emit("ult_refund", s.player, Vector2(back, 0.0), 0.0)
	s.storm_kills = {}

## 번개 폭풍: three random enemies on screen are struck.
static func _strike(s: RefCounted) -> void:
	var targets: Array[Dictionary] = []
	for enemy: Dictionary in s.enemies:
		if enemy.hp > 0 and Rect2(0, 78, 1280, 642).has_point(enemy.pos): targets.append(enemy)
	var strike_count: int = 3 + int(s.meta_trait("mech_2"))
	for i in mini(strike_count, targets.size()):
		var pick: int = s.rng.randi_range(0, targets.size() - 1)
		var enemy: Dictionary = targets[pick]
		targets.remove_at(pick)
		var boss: bool = int(enemy.kind) in [13, 14]
		s.Effects.hit(s, "ult", enemy, s.attack_damage() * (2.0 if boss else 4.5) * (1.0 + s.meta_trait("ult_power")), true, true, "shock")
		if enemy.hp <= 0: s.storm_kills[int(enemy.id)] = true # 폭풍 회수 counts each enemy the storm itself killed, once
		if not boss: enemy.stun_time = maxf(float(enemy.get("stun_time", 0.0)), 0.7)
		s.effect.emit("ult_bolt", Vector2(enemy.pos.x + s.rng.randf_range(-60.0, 60.0), float(enemy.pos.y) - 520.0), enemy.pos, 0.0)
	if not targets.is_empty() or s.ult_storm_tick > 0.0: s.shake.emit(2.5, 0.12)

## A meteor whose maximum health 절대 균열 cut has died: it leaves an afterimage its own size (called from the kill loop).
static func on_kill(s: RefCounted, enemy: Dictionary) -> void:
	if float(enemy.get("ult_cut", 0.0)) <= 0.0 or int(enemy.kind) in [13, 14]: return
	s.void_echoes.append({"pos": Vector2(enemy.pos), "radius": float(enemy.radius) * 1.6, "life": ECHO_TIME, "kind": int(enemy.kind)})
	s.effect.emit("void_burst", enemy.pos, Vector2.ZERO, float(enemy.radius) * 2.2)
	while s.void_echoes.size() > 24: s.void_echoes.pop_front()

static func _step_echoes(s: RefCounted, dt: float) -> void:
	for echo: Dictionary in s.void_echoes.duplicate():
		echo.life = float(echo.life) - dt
		if float(echo.life) <= 0.0:
			s.void_echoes.erase(echo)
			continue
		for enemy: Dictionary in s.enemies:
			if enemy.hp <= 0 or bool(enemy.get("echo_touched", false)) or int(enemy.kind) in [13, 14]: continue
			if Vector2(enemy.pos).distance_to(echo.pos) > float(echo.radius) + float(enemy.radius): continue
			enemy.echo_touched = true
			enemy.echo_drain = ECHO_DRAIN
			enemy.echo_rate = float(enemy.max_hp) * ECHO_CUT / ECHO_DRAIN
	for enemy: Dictionary in s.enemies:
		if float(enemy.get("echo_drain", 0.0)) <= 0.0 or enemy.hp <= 0: continue
		var step := minf(dt, float(enemy.echo_drain))
		enemy.echo_drain = float(enemy.echo_drain) - step
		var amount: float = float(enemy.echo_rate) * step
		enemy.max_hp = maxf(1.0, float(enemy.max_hp) - amount)
		enemy.hp = float(enemy.hp) - amount
		enemy.last_damage_source = "ult" # a kill by the drain is the ultimate's, not a summon's
		enemy.ghost = float(enemy.hp)

## 0.. FORTRESS_CAP: the stored damage over the ship's maximum health.
static func fortress_charge(s: RefCounted) -> float:
	return minf(FORTRESS_CAP * (1.0 + s.meta_trait("ult_power")), float(s.ult_absorbed) / maxf(1.0, float(s.max_hp)))

## The shockwave's damage per enemy: 10x attack, up to 50x at 100% (2026-10-22: it follows the ship's attack, not the health it soaked,
## which reached 10,000+ late in a run).
static func fortress_power(s: RefCounted) -> float:
	# Past 100% each further 100% adds 6x (1000% = 104x attack), so a full charge is a big blast without the old runaway.
	var charge := fortress_charge(s)
	return s.attack_damage() * (10.0 + 40.0 * minf(charge, 1.0) + 6.0 * maxf(0.0, charge - 1.0))

## 철벽 요새 ends: the damage it held off goes out as a shockwave.
static func _fortress_burst(s: RefCounted) -> void:
	var power: float = fortress_power(s)
	var short: bool = bool(s.fortress_half)
	if short: power *= s.StartUpgrades.value(s, "su_titan_emergency", "fortress_burst", 1.0) # 비상 요새: half the burst
	for enemy: Dictionary in s.enemies:
		if enemy.hp > 0 and s.player.distance_to(enemy.pos) < 480.0 + float(enemy.radius):
			s.Effects.hit(s, "ult", enemy, power * (0.3 if int(enemy.kind) in [13, 14] else 1.0), true, true, "blast")
	s.hostile.clear()
	s.effect.emit("ultimate", s.player, Vector2.ZERO, 480.0)
	s.shake.emit(10.0, 0.6)
	s.ult_absorbed = 0.0
	s.fortress_half = false
	if short: return # 비상 요새 does not bring the shield back
	# Then the shield comes back full (user request 2026-10-23).
	s.shield_lock = 0.0
	s.shield = s.stat("shield")

## 절대 균열: every tick cuts the maximum health of the enemies inside by 5% of their original, down to -50% (-25% for bosses), and gives
## the ship 1 health for each enemy cut.
static func _cut(s: RefCounted, zone: Dictionary) -> void:
	var healed := 0
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0: continue
		if enemy.pos.distance_to(zone.pos) > float(zone.radius) + float(enemy.radius): continue
		var boss: bool = int(enemy.kind) in [13, 14]
		# Meteors can be cut all the way (2026-10-22): at 100% they burst. A boss loses up to 25% per cast, and each cast adds another 25%
		# (user decision 2026-10-23); after the second cast on a boss the ultimate locks while that boss lives (boss_locks_ultimate).
		var cap: float = 1.0
		if boss:
			var casts: Dictionary = zone.get("bosses", {})
			if not casts.has(int(enemy.id)):
				casts[int(enemy.id)] = true
				zone.bosses = casts
				enemy.ult_casts = int(enemy.get("ult_casts", 0)) + 1
			cap = minf(0.95, (BOSS_CUT_PER_CAST + s.meta_trait("ult_power") * 0.25) * float(enemy.ult_casts))
		var origin: float = float(enemy.get("ult_origin", enemy.max_hp))
		enemy.ult_origin = origin
		var cut: float = float(enemy.get("ult_cut", 0.0))
		if cut >= cap - 0.0001: continue
		var step: float = minf(ZONE_CUT * s.StartUpgrades.value(s, "su_piercer_rift", "rift_cut", 1.0), cap - cut)
		var amount: float = origin * step
		enemy.ult_cut = cut + step
		enemy.max_hp = maxf(1.0, float(enemy.max_hp) - amount)
		enemy.hp = float(enemy.hp) - amount
		enemy.last_damage_source = "ult"
		enemy.ghost = float(enemy.hp)
		if not boss and float(enemy.ult_cut) >= 0.9999:
			enemy.hp = 0.0
			enemy.void_burst = true
		s.damaged.emit(enemy.pos, amount, "drain", int(enemy.id), enemy.hp <= 0)
		healed += 1
	if healed > 0: s.heal(float(healed) * s.StartUpgrades.value(s, "su_piercer_rift", "rift_heal", 1.0))
