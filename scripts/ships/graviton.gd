extends "res://scripts/ships/ship_module.gd"
## 그래비톤 (gravity, 무속성, a gem ship -- 105-110% of the others; docs/ai/MOBILE_PLAN.md, user changes 2026-12-11, MASTER_PLAN_V2
## 3-2 #16-#20). The ship fires slow, heavy gravity shells at its target (2026-12-13 user: "공속을 매우 낮춰 ... 한발 데미지를
## 강력하게": one shell every 2.5 s before cards, the enemy it touches takes IMPACT_DAMAGE, and its singularity hurts 1.6x as much as
## before -- a shell is worth about 2.8x the old one, DPS about the same); a shell that touches an enemy or reaches
## the spot it was fired at becomes a singularity: SING_TIME s, radius SING_RADIUS, pulling ordinary meteors toward its middle and
## hurting what is inside every SING_TICK s; at the end it collapses with a blast. No count limit (a hidden cap of SING_CAP).
##   Merging (user: "주위에 중력장이 있으면 그 중력장과 합쳐지게", every new singularity): one that touches a singularity already there
##     merges into it as a layer -- while layers overlap their damage adds (three merged: 300%) and the radius grows less (r0 x
##     sqrt(n), at most MERGE_MAX). Each layer keeps its own SING_TIME and collapses for its own share when it runs out (2026-12-12
##     review: a well fed without pause had become permanent and endlessly strong); the well is gone with its last layer.
##   Trait 붕괴: a layer's collapse is +15% for every enemy pulled while it lasted (up to PULL_COUNT).
##   Start upgrades: (1) 사건의 지평선: radius +40%, +1 s; (2) 중력 렌즈: enemies inside take +25% damage (a mark, 1 s after
##     leaving); (3) 중력 증폭: for every enemy inside +8% damage and +5% radius, and every enemy it pulls adds 0.15 s (up to 10).
##   Ticks and collapses roll crits; every PROC_EVERY-th tick and every collapse go through Effects.impact (the on-hit cards).
##   Ultimate 블랙홀 ULT_TIME s on the ship (it follows): ordinary meteors within ULT_RADIUS spiral in and can neither move nor attack
##     nor hurt the ship (what they were about to do is called off); a weak bleed every 0.5 s (1% of current health + 15% of the
##     attack); at the end up to 500% (more the closer to the ship) and a push out. Not held: bosses and boss-like meteors (40%
##     slower inside), a boss's summoned rocks and crystals, and the meteors whose attacks work from afar (블랙홀 운석, 지뢰, 프리즘).
##   Perks: 연쇄 붕괴 (a collapse's shockwave, CHAIN_REACH x its radius, sets off the singularities it reaches -- touching ones have
##     merged already -- +20% each step), 중력 장갑 (enemy shots within 150 of the ship are 20% slower), 쌍성 (two singularities
##     circle the ship for good), 사건 역전 (a fatal hit opens the black hole at once and the ship comes back at half health; every
##     120 s).

const SHELL_RATE := 0.2 # like ShipKits rates: 2 x this shells a second before cards (2026-12-13 user: very slow; was 0.55)
const IMPACT_DAMAGE := 3.0 # x attack on the enemy a shell touches (2026-12-13 user: a strong single shot)
const SHELL_SPEED := 430.0
const SHELL_RADIUS := 9.0
const SHELL_RANGE := 560.0
const SHELL_SPREAD := 0.22 # rad between the shells of one volley

const SING_TIME := 1.5
const SING_RADIUS := 110.0
const SING_TICK := 0.25
const SING_DAMAGE := 0.4 # x attack a tick on what is inside, per layer (was 0.25; 2026-12-13 with the slower shells)
const SING_PULL := 130.0 # px/s toward the middle
const SING_CORE := 18.0 # they gather down to this far from the middle
const SING_CAP := 40
const MERGE_CAP := 6.0 # user rework: size and damage stack hit cap simultaneously at 6.0
const MERGE_MAX := sqrt(MERGE_CAP)
const COLLAPSE := 1.35 # x attack, per layer (was 0.85; 2026-12-13 with the slower shells)
const COLLAPSE_PER := 0.15
const PULL_COUNT := 10 # 붕괴 counts at most this many pulled enemies a layer
const PROC_EVERY := 4

const SLINGSHOT_SPEED := 1.60
const SLINGSHOT_SIZE := 1.30
const SLINGSHOT_DAMAGE := 1.45
const SLINGSHOT_TURN := 5.0
const SLINGSHOT_SEEK := 260.0
const WHITEHOLE_DAMAGE := 2.0
const WHITEHOLE_CLEAR := 220.0
const WHITEHOLE_BUFF := 1.35
const WHITEHOLE_TIME := 2.0

const HORIZON_RADIUS := 1.4
const HORIZON_TIME := 1.0
const LENS_VULN := 0.25
const LENS_TIME := 1.0
const AMP_DAMAGE := 0.08
const AMP_RADIUS := 0.05
const AMP_TIME := 0.15
const AMP_MAX := 10

const ULT_TIME := 5.0
const ULT_RADIUS := 450.0
const ULT_SPIN := 1.3 # rad/s round the ship
const ULT_PULL := 80.0 # px/s inward
const ULT_CORE := 46.0
const ULT_BLEED_TICK := 0.5
const ULT_BLEED_HP := 0.01
const ULT_BLEED_ATTACK := 0.15
const ULT_END := 5.0
const ULT_PUSH := 900.0
const ULT_BOSS_SLOW := 0.4
const ULT_RELEASE_WAIT := 0.8 # a released meteor attacks no sooner than this

const CHAIN_STEP := 0.2
const CHAIN_REACH := 2.0 # 연쇄 붕괴: how far a collapse sets off others (x its radius); singularities that touch have merged already
const ARMOR_RADIUS := 150.0
const ARMOR_SLOW := 0.2
const TWIN_ORBIT := 115.0
const TWIN_RADIUS := 70.0
const TWIN_SPIN := 1.4
const TWIN_DAMAGE := 0.25 # x attack a tick: 쌍성 kept the old singularity tick when the shells got heavier
const REVERSE_RECHARGE := 120.0
const REVERSE_HEALTH := 0.5
const BOSSLIKE := [13, 14, 24, 26]
const FAR_ACTING := [15, 16, 17] # 블랙홀 운석 (eats experience, pulls the ship), 지뢰 (its blast), 프리즘 (its rings): never held

const TONE := Color(0.62, 0.42, 1.0)
const RIM := Color(0.85, 0.7, 1.0)

var shells: Array = [] # {pos, to, vel, share, gone}
var singularities: Array = [] # {pos, stack, left, total, merged_count, amp, tick, ticks, pulled, inside, gone}
var _spin_fx: Array[Dictionary] = [] # rapid-spin implosion after collapse
var whitehole_buff_until := -1.0
var follow_ups: Array = [] # 연속 사격: {at, share}
var throw_timer := 0.0
var ult_time := 0.0
var ult_tick := 0.0
var ult_held := {} # enemy id -> true: in the black hole
var reverse_ready_at := 0.0
var twin_tick := 0.0
var _aim_at := Vector2.INF

func _upgrade(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func _perk(id: String) -> bool:
	return s.stat(id) > 0.0

func own_gun() -> bool:
	return true

func excluded(card: Dictionary) -> bool:
	return String(card.get("effect", "")) in ["pierce", "rebound", "homing", "knockback"]

func shot_zone() -> Vector2:
	return Vector2(ARMOR_RADIUS, 1.0 - ARMOR_SLOW) if _perk("perk_graviton_armor") else Vector2(0.0, 1.0)

func rate_factor() -> float:
	return WHITEHOLE_BUFF if float(s.elapsed) < whitehole_buff_until else 1.0

func speed_bonus_factor() -> float:
	return WHITEHOLE_BUFF if float(s.elapsed) < whitehole_buff_until else 1.0

func shell_interval() -> float:
	return 1.0 / (2.0 * float(s.rate_scale()) * float(s.Synergy.crisis_rate(s)) * float(s.Synergy.focus_rate_factor(s)) * SHELL_RATE * float(s.ShipKits.rate_factor(s)))

func base_radius() -> float:
	return SING_RADIUS * (HORIZON_RADIUS if _upgrade("su_graviton_horizon") else 1.0) * (1.20 if s.meta_trait("mech_1") > 0.0 else 1.0) * float(s.bullet_size_factor()) * float(s.Synergy.gravity_radius_scale(s))

func base_time() -> float:
	return SING_TIME + (HORIZON_TIME if _upgrade("su_graviton_horizon") else 0.0) + float(s.meta_trait("mech_sing_time"))

## Unified stack (capped at MERGE_CAP simultaneously for both size and damage).
func stack_of(one: Dictionary) -> float:
	return minf(MERGE_CAP, float(one.get("stack", 1.0)))

func time_of(one: Dictionary) -> float:
	return maxf(0.0, float(one.get("left", 0.0)))

func radius_of(one: Dictionary) -> float:
	var grow: float = clampf(sqrt(maxf(1.0, stack_of(one))), 1.0, MERGE_MAX)
	var amp := 1.0 + AMP_RADIUS * float(mini(AMP_MAX, int(one.get("inside", 0)))) if _upgrade("su_graviton_amp") else 1.0
	return base_radius() * grow * amp

func attack() -> float:
	return float(s.attack_damage()) * (1.0 + 0.35 * s.stat("plasma"))

## What a singularity or the twins may move: no boss-like meteor, no boss's rock or crystal, nothing on a warned dash.
func _pullable(enemy: Dictionary) -> bool:
	if int(enemy.kind) in BOSSLIKE or bool(enemy.get("boss_summoned", false)) or bool(enemy.get("heal_crystal", false)): return false
	return float(enemy.get("dash", 0.0)) <= 0.0 and not enemy.has("rush_entry")

## What the black hole may hold: pullable, and not one whose attack works from afar.
func _holdable(enemy: Dictionary) -> bool:
	return _pullable(enemy) and not int(enemy.kind) in FAR_ACTING

# --- the shells ---------------------------------------------------------------------------------------------------------
func fire(target: Dictionary, _dt: float) -> void:
	if throw_timer > 0.0: return
	throw_timer = shell_interval()
	_volley(Vector2(target.pos), 1.0)
	s.Hack.on_attack(s, target)
	for k in int(s.stat("double_tap")):
		follow_ups.append({"at": float(s.elapsed) + 0.08 * float(k + 1), "share": float(s.double_tap_damage_factor())})
	_aim_at = Vector2(target.pos)

func _volley(at: Vector2, share: float) -> void:
	var count: int = mini(7, 1 + int(s.stat("shots")) + (2 if s.active_buffs.has("triple") else 0))
	var ordinary: int = count - mini(count, int(s.barrel_bonus_shots())) # 쌍열 포신's extra shells at its share, as on a volley
	var from: Vector2 = Vector2(s.player) + Vector2(s.aim) * 20.0
	var heading := from.direction_to(at)
	if heading == Vector2.ZERO: heading = Vector2.UP
	var reach: float = minf(SHELL_RANGE, from.distance_to(at))
	for k in count:
		var turn := (float(k) - float(count - 1) * 0.5) * SHELL_SPREAD
		var dir := heading.rotated(turn)
		var part: float = share * (float(s.barrel_damage_factor()) if k >= ordinary else 1.0)
		shells.append({"pos": from, "to": from + dir * reach, "vel": dir * SHELL_SPEED * float(s.velocity_scale()), "share": part, "gone": false})
	s.event.emit("shoot")

func step(dt: float) -> void:
	if s.over: return
	throw_timer -= dt
	for k in range(follow_ups.size() - 1, -1, -1):
		if float(follow_ups[k].at) > float(s.elapsed): continue
		var next: Dictionary = follow_ups[k]
		follow_ups.remove_at(k)
		if not s.dying and _aim_at != Vector2.INF: _volley(_aim_at, float(next.share))
	_step_shells(dt)
	_step_singularities(dt)
	if _perk("perk_graviton_twin"): _step_twins(dt)
	for i in range(_spin_fx.size() - 1, -1, -1):
		_spin_fx[i].life = float(_spin_fx[i].life) - dt
		if float(_spin_fx[i].life) <= 0.0: _spin_fx.remove_at(i)

func _step_shells(dt: float) -> void:
	var any_gone := false
	for shell: Dictionary in shells:
		var from := Vector2(shell.pos)
		var to := Vector2(shell.to)
		# 중력 슬링샷 (SU 4): passing near an existing singularity boosts speed/size/damage and curves toward enemies.
		if _upgrade("su_graviton_slingshot") and not bool(shell.get("boosted", false)):
			for one: Dictionary in singularities:
				if bool(one.gone): continue
				if from.distance_to(Vector2(one.pos)) <= radius_of(one) + 20.0:
					shell.boosted = true
					var dir := Vector2(shell.vel).normalized()
					shell.vel = Vector2(shell.vel) * SLINGSHOT_SPEED
					shell.to = from + dir * maxf(260.0, from.distance_to(to) * 1.4)
					to = Vector2(shell.to)
					shell.impact_mult = SLINGSHOT_DAMAGE
					shell.radius_mult = SLINGSHOT_SIZE
					s.effect.emit("gravity", from, Vector2.ZERO, 28.0)
					break
		if bool(shell.get("boosted", false)):
			var best: Dictionary = {}
			var best_d := SLINGSHOT_SEEK * SLINGSHOT_SEEK
			for enemy: Dictionary in s.enemies:
				if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
				var d := from.distance_squared_to(Vector2(enemy.pos))
				if d < best_d:
					best_d = d
					best = enemy
			if not best.is_empty():
				var spd := Vector2(shell.vel).length()
				var wanted := from.direction_to(Vector2(best.pos)) * spd
				shell.vel = Vector2(shell.vel).lerp(wanted, minf(1.0, SLINGSHOT_TURN * dt)).normalized() * spd
		var travel := Vector2(shell.vel).length() * dt
		var arrived := from.distance_to(to) <= travel
		var next: Vector2 = to if arrived else from + Vector2(shell.vel) * dt
		shell.pos = next
		var srad := SHELL_RADIUS * float(shell.get("radius_mult", 1.0))
		var touched := false
		for enemy: Dictionary in near(from, next, srad):
			if enemy.hp <= 0: continue
			var reach := srad + float(enemy.radius)
			if Geometry2D.get_closest_point_to_segment(enemy.pos, from, next).distance_squared_to(enemy.pos) > reach * reach: continue
			if bool(enemy.get("untargetable", false)) or (int(enemy.id) > 0 and s.Hack.is_hacked(enemy)): continue
			touched = true
			# The heavy shell itself: IMPACT_DAMAGE on what it hits (crits, on-hit cards).
			_strike(enemy, from, attack() * IMPACT_DAMAGE * float(shell.share) * float(shell.get("impact_mult", 1.0)), true, "main", "")
			break
		if touched or arrived or not Rect2(s.field).grow(40.0).has_point(next):
			shell.gone = true
			any_gone = true
			if touched or arrived: open(next, float(shell.share))
	if any_gone: shells = shells.filter(func(shell: Dictionary) -> bool: return not bool(shell.gone))

## A new singularity at `at`, or merged into the one it touches (unified duration reset to base_time, capped at MERGE_CAP).
func open(at: Vector2, share: float) -> void:
	var r0 := base_radius()
	var into: Dictionary = {}
	var best := INF
	for one: Dictionary in singularities:
		if bool(one.gone): continue
		var gap: float = at.distance_to(one.pos)
		if gap < radius_of(one) + r0 and gap < best:
			best = gap
			into = one
	if into.is_empty() and singularities.size() >= SING_CAP:
		for one: Dictionary in singularities: # at the hidden cap it joins the nearest
			if bool(one.gone): continue
			var gap: float = at.distance_to(one.pos)
			if gap < best:
				best = gap
				into = one
	if not into.is_empty():
		into.stack = minf(MERGE_CAP, float(into.stack) + share)
		into.merged_count = int(into.get("merged_count", 0)) + 1
		var bt := base_time()
		into.left = bt # unified duration resets to the incoming singularity's duration
		into.total = maxf(float(into.total), bt)
		s.effect.emit("gravity", into.pos, Vector2.ZERO, radius_of(into))
		return
	var bt := base_time()
	singularities.append({"pos": at, "stack": minf(MERGE_CAP, share), "left": bt, "total": bt, "merged_count": 0, "amp": 0, "tick": 0.0, "ticks": 0,
		"pulled": {}, "inside": 0, "gone": false})
	s.event.emit("gravity_pull")

func _step_singularities(dt: float) -> void:
	var any_gone := false
	for one: Dictionary in singularities:
		if bool(one.gone):
			any_gone = true
			continue
		one.left = float(one.left) - dt
		var at := Vector2(one.pos)
		var radius := radius_of(one)
		var pulled: Dictionary = one.pulled
		var inside := 0
		var tick := float(one.tick) - dt
		var hurt_now := tick <= 0.0
		if hurt_now:
			tick += SING_TICK
			one.ticks = int(one.ticks) + 1
		one.tick = tick
		var stack := stack_of(one)
		for enemy: Dictionary in near(at, at, radius):
			if enemy.hp <= 0 or int(enemy.id) < 0: continue
			var gap: float = at.distance_to(enemy.pos)
			if gap > radius + float(enemy.radius) * 0.5: continue
			if bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
			inside += 1
			var id := int(enemy.id)
			if _pullable(enemy):
				if not pulled.has(id):
					pulled[id] = true
					if _upgrade("su_graviton_amp") and int(one.amp) < AMP_MAX:
						one.amp = int(one.amp) + 1
						one.left = float(one.left) + AMP_TIME
				if gap > SING_CORE: enemy.pos = Vector2(enemy.pos).move_toward(at, minf(gap - SING_CORE, SING_PULL * float(s.Synergy.gravity_pull_scale(s)) * dt))
			if _upgrade("su_graviton_lens"):
				enemy.vuln = maxf(float(enemy.get("vuln", 0.0)) if float(enemy.get("vuln_until", -1.0)) > float(s.elapsed) else 0.0, LENS_VULN)
				enemy.vuln_until = float(s.elapsed) + LENS_TIME
			if hurt_now: _strike(enemy, at, attack() * SING_DAMAGE * (1.0 + float(s.meta_trait("mech_sing_dps"))) * stack * _amp(one), int(one.ticks) % PROC_EVERY == 0, "main", "")
		one.inside = inside
		if float(one.left) <= 0.0:
			_burst(one, stack, mini(PULL_COUNT, pulled.size()), 0)
			_spin_fx.append({"pos": at, "radius": radius, "life": 0.35, "max": 0.35, "weight": stack})
			one.gone = true
			any_gone = true
			_chain(one, 0)
	if any_gone: singularities = singularities.filter(func(one: Dictionary) -> bool: return not bool(one.gone))

func _amp(one: Dictionary) -> float:
	if not _upgrade("su_graviton_amp"): return 1.0
	return 1.0 + AMP_DAMAGE * float(mini(AMP_MAX, int(one.get("inside", 0))))

## One hit of the ship's gravity: a crit roll; through Effects.impact (the on-hit cards) when `procs`.
func _strike(enemy: Dictionary, from: Vector2, amount: float, procs: bool, source: String, tag: String) -> void:
	var crit: bool = s.rng.randf() < minf(1.0, 0.05 + s.stat("crit"))
	if crit: amount *= 2.0 + 0.01 * s.stat("crit_dmg")
	if int(enemy.id) < 0:
		s.BossSpecial.hit_core(s, enemy, amount)
	elif procs:
		var heading: Vector2 = from.direction_to(enemy.pos) if from != Vector2(enemy.pos) else Vector2.UP
		s.Effects.impact(s, shot({"pos": Vector2(enemy.pos), "velocity": heading * 300.0, "damage": amount, "radius": 8.0, "hit": {}, "pierce": 0,
			"age": 0.0, "crit": crit, "src": source}), enemy)
	else:
		s.Effects.hit(s, source, enemy, amount, true, true, "crit" if crit else tag)

## A collapse: a blast over the well's radius for its unified stack, +15% for each enemy pulled.
func _burst(one: Dictionary, share: float, pulled_count: int, step: int) -> void:
	var at := Vector2(one.pos)
	var radius := radius_of(one)
	var whitehole: bool = _upgrade("su_graviton_whitehole") and int(one.get("merged_count", 0)) >= 1
	var amount: float = attack() * COLLAPSE * (1.0 + float(s.meta_trait("mech_burst"))) * float(s.Synergy.gravity_charge_scale(s)) * share * (1.0 + COLLAPSE_PER * float(maxi(0, pulled_count))) * _amp(one) * (1.0 + CHAIN_STEP * float(step)) * (WHITEHOLE_DAMAGE if whitehole else 1.0)
	for enemy: Dictionary in near(at, at, radius):
		if enemy.hp <= 0: continue
		if at.distance_to(enemy.pos) > radius + float(enemy.radius): continue
		if bool(enemy.get("untargetable", false)) or (int(enemy.id) > 0 and s.Hack.is_hacked(enemy)): continue
		_strike(enemy, at, amount, true, "su_graviton_whitehole" if whitehole else "main", "blast")
	if whitehole:
		for h: Dictionary in s.hostile.duplicate():
			if at.distance_to(Vector2(h.pos)) <= WHITEHOLE_CLEAR: s.hostile.erase(h)
		whitehole_buff_until = float(s.elapsed) + WHITEHOLE_TIME
		s.effect.emit("ultimate", at, Vector2.ZERO, WHITEHOLE_CLEAR)
	s.effect.emit("blast", at, Vector2.ZERO, radius)
	s.event.emit("blackhole_collapse")

## 연쇄 붕괴: a well that has gone sets off the singularities its shockwave reaches -- +20% a step.
func _chain(one: Dictionary, step: int) -> void:
	if not _perk("perk_graviton_chain"): return
	var at := Vector2(one.pos)
	var reach: float = radius_of(one) * CHAIN_REACH
	for other: Dictionary in singularities:
		if bool(other.gone) or other == one: continue
		if at.distance_to(other.pos) > reach + radius_of(other): continue
		other.gone = true
		_burst(other, stack_of(other), mini(PULL_COUNT, (other.pulled as Dictionary).size()), step + 1)
		_spin_fx.append({"pos": Vector2(other.pos), "radius": radius_of(other), "life": 0.35, "max": 0.35, "weight": stack_of(other)})
		_chain(other, step + 1)

# --- 쌍성 ------------------------------------------------------------------------------------------------------------------
func twin_positions() -> Array:
	var spin := float(s.elapsed) * TWIN_SPIN
	return [Vector2(s.player) + Vector2.from_angle(spin) * TWIN_ORBIT, Vector2(s.player) + Vector2.from_angle(spin + PI) * TWIN_ORBIT]

func _step_twins(dt: float) -> void:
	twin_tick -= dt
	var hurt_now := twin_tick <= 0.0
	if hurt_now: twin_tick += SING_TICK
	for at: Vector2 in twin_positions():
		for enemy: Dictionary in near(at, at, TWIN_RADIUS):
			if enemy.hp <= 0 or int(enemy.id) < 0: continue
			var gap: float = at.distance_to(enemy.pos)
			if gap > TWIN_RADIUS + float(enemy.radius) * 0.5: continue
			if bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
			if _pullable(enemy) and gap > SING_CORE: enemy.pos = Vector2(enemy.pos).move_toward(at, minf(gap - SING_CORE, SING_PULL * 0.6 * dt))
			if hurt_now: _strike(enemy, at, attack() * TWIN_DAMAGE, false, "perk_graviton_twin", "")

# --- 블랙홀 ------------------------------------------------------------------------------------------------------------------
func has_ultimate() -> bool:
	return true

func ultimate() -> void:
	ult_time = ULT_TIME + s.meta_trait("ult_dur")
	ult_tick = ULT_BLEED_TICK
	ult_held = {}

func step_ultimate(dt: float) -> void:
	if ult_time <= 0.0: return
	ult_time = maxf(0.0, ult_time - dt)
	var centre := Vector2(s.player)
	ult_tick -= dt
	var bleed := ult_tick <= 0.0
	if bleed: ult_tick += ULT_BLEED_TICK
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)): continue
		var offset: Vector2 = Vector2(enemy.pos) - centre
		var gap := offset.length()
		var id := int(enemy.id)
		if s.Hack.is_hacked(enemy):
			if ult_held.has(id): # hacked meanwhile: an ally now, let go
				ult_held.erase(id)
				enemy.held_until = -1.0
			continue
		var ult_rad: float = ULT_RADIUS + (100.0 if float(s.meta_trait("ult_dur")) > 0.0 else 0.0)
		if not _holdable(enemy):
			if int(enemy.kind) in BOSSLIKE and gap <= ult_rad + float(enemy.radius):
				enemy.slow_power = maxf(float(enemy.get("slow_power", 0.0)) if float(enemy.get("slow_until", -1.0)) > float(s.elapsed) else 0.0, ULT_BOSS_SLOW)
				enemy.slow_until = maxf(float(enemy.get("slow_until", -1.0)), float(s.elapsed) + 0.1)
			continue
		if not ult_held.has(id):
			if gap > ult_rad + float(enemy.radius): continue
			ult_held[id] = true
			# Whatever it was about to do is called off (it would go off from point blank when let go).
			enemy.warning = 0.0
			enemy.laser = 0.0
			enemy.laser_pause = 0.0
			enemy.dash = 0.0
			enemy.attack = maxf(float(enemy.get("attack", 0.0)), 1.0)
		# Held: it cannot move or attack (RunState skips it) and it does not hurt the ship; it turns round the ship and sinks in.
		enemy.held_until = float(s.elapsed) + 0.1
		var core: float = ULT_CORE + float(enemy.radius)
		var inward := maxf(core, gap - ULT_PULL * dt)
		var angle := offset.angle() + ULT_SPIN * dt
		enemy.pos = centre + Vector2.from_angle(angle) * inward
		enemy.velocity = Vector2.ZERO
		if enemy.has("trail_pos"): enemy.trail_pos = enemy.pos # a 혜성 lays no trail across the ship when let go
		if bleed: _strike(enemy, centre, float(enemy.hp) * ULT_BLEED_HP + attack() * ULT_BLEED_ATTACK, false, "ult", "drain")
	if ult_time <= 0.0: _ult_end(centre)

## The end: everything still held takes up to 500%, more the closer it is to the ship, and is pushed out.
func _ult_end(centre: Vector2) -> void:
	for enemy: Dictionary in s.enemies:
		if not ult_held.has(int(enemy.id)) or enemy.hp <= 0: continue
		enemy.held_until = -1.0
		enemy.attack = maxf(float(enemy.get("attack", 0.0)), ULT_RELEASE_WAIT)
		if s.Hack.is_hacked(enemy): continue
		var gap: float = centre.distance_to(enemy.pos)
		var share: float = ULT_END * clampf(1.0 - gap / ULT_RADIUS, 0.2, 1.0) * (1.0 + s.meta_trait("ult_power"))
		_strike(enemy, centre, attack() * share, true, "ult", "blast")
	ult_held = {}
	s.SpecialEnemies.MeteorShove.shove(s, centre, ULT_RADIUS, ULT_PUSH, {}, false)
	s.effect.emit("blast", centre, Vector2.ZERO, 180.0)
	s.event.emit("blackhole_collapse")

func ult_left() -> float:
	return ult_time

func ult_total() -> float:
	return ULT_TIME

# --- 사건 역전 --------------------------------------------------------------------------------------------------------------
func save_from_death() -> bool:
	if not _perk("perk_graviton_reverse") or float(s.elapsed) < reverse_ready_at: return false
	reverse_ready_at = float(s.elapsed) + REVERSE_RECHARGE
	s.hp = maxf(1.0, float(s.max_hp) * REVERSE_HEALTH)
	if ult_time <= 0.0: ultimate()
	else: ult_time = ULT_TIME # a black hole already open starts over
	s._revived()
	return true

# --- drawing ----------------------------------------------------------------------------------------------------------
func draw(canvas: Node2D, glows: Array) -> void:
	var time := float(Time.get_ticks_msec()) * 0.001
	for shell: Dictionary in shells:
		var at := Vector2(shell.pos)
		canvas.draw_circle(at, SHELL_RADIUS, Color(0.12, 0.05, 0.22, 0.95))
		canvas.draw_arc(at, SHELL_RADIUS + 2.0, time * 6.0, time * 6.0 + 4.0, 12, Color(RIM, 0.9), 2.0, true)
		glows.append([at, 22.0, Color(TONE, 0.45)])
	for one: Dictionary in singularities:
		_vortex(canvas, Vector2(one.pos), radius_of(one), time, clampf(time_of(one) / maxf(0.01, float(one.total)), 0.0, 1.0), stack_of(one), glows)
	for fx: Dictionary in _spin_fx:
		var u := clampf(float(fx.life) / maxf(0.01, float(fx.max)), 0.0, 1.0)
		_vortex(canvas, Vector2(fx.pos), float(fx.radius) * u, time * 5.0 + (1.0 - u) * 8.0, u, float(fx.weight), glows)
	if _perk("perk_graviton_twin"):
		for at: Vector2 in twin_positions(): _vortex(canvas, at, TWIN_RADIUS, time, 1.0, 1.0, glows)
	if ult_time > 0.0:
		_vortex(canvas, Vector2(s.player), ULT_RADIUS, time * 0.6, clampf(ult_time / ULT_TIME, 0.0, 1.0), 3.0, glows)
	if _perk("perk_graviton_armor"):
		canvas.draw_arc(s.player, ARMOR_RADIUS, 0.0, TAU, 64, Color(TONE, 0.14), 1.5, true)

## A gravity well: a dark core, a faint disc to its edge, and spiral arms turning in.
func _vortex(canvas: Node2D, at: Vector2, radius: float, time: float, life: float, weight: float, glows: Array) -> void:
	canvas.draw_circle(at, radius, Color(TONE, 0.07 + 0.05 * life))
	canvas.draw_arc(at, radius, 0.0, TAU, 48, Color(RIM, 0.25 + 0.3 * life), 1.5, true)
	var arms := 3
	var spin_mult := 1.0 + (4.5 * (1.0 - life / 0.35) if life < 0.35 else 0.0)
	for k in arms:
		var points := PackedVector2Array()
		for i in 9:
			var t := float(i) / 8.0
			var a := time * 2.2 * spin_mult + float(k) * TAU / float(arms) + t * 2.4
			points.append(at + Vector2.from_angle(a) * radius * (0.18 + 0.82 * t))
		canvas.draw_polyline(points, Color(RIM, 0.55 * life), 2.0, true)
	var core := minf(26.0, 9.0 + 3.0 * weight)
	canvas.draw_circle(at, core, Color(0.05, 0.0, 0.1, 0.95))
	canvas.draw_arc(at, core + 2.0, 0.0, TAU, 24, Color(RIM, 0.9), 2.0, true)
	glows.append([at, core * 3.0, Color(TONE, 0.5)])
