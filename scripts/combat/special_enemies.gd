extends RefCounted
## Phase-three dispatch boundary. Return true only when this module owns movement.
## Future patterns belong in separate handlers; unknown kinds keep their old path.
const Muzzle = preload("res://scripts/combat/muzzle.gd")
const MeteorAI = preload("res://scripts/combat/meteor_ai.gd")
const MeteorShove = preload("res://scripts/combat/meteor_shove.gd")
const Difficulty = preload("res://scripts/core/difficulty.gd")
## User request 2026-10-15: comet trails last longer (source: 4.095 s) and several comets must all
## keep their trails, so the shared cap is raised (source: 220 points for all of them together).
const MINE_SPIN := 1.3
const COMET_TRAIL_LIFE := 8.0
const TRAIL_CAP := 900
const KINDS := [4, 5, 9, 10, 15, 16, 17, 18, 19, 20, 21, 22, 23, 25, 26]
const DASH_KINDS := [4, 5]
## Half-width a dashing ?뚯쭊 / ?곗뇙 ?뚯쭊 adds to its own radius for contact and for the danger lane
## (was 8.5 for contact and 16 for the lane; user asked 2026-10-15 for the lane to be as wide as the
## meteor itself).
const DASH_MARGIN := 0.0
## Seconds of warning before a 시공 도약 leaps.
const TEMPORAL_WARNING := 1.0
const INFECTED_TEMPORAL_WARNING := 0.7
const CONTACT_DAMAGE := {4:34.0, 5:30.0, 9:20.0, 10:16.0, 12:26.0, 15:18.0, 16:22.0, 17:18.0, 18:26.0, 19:18.0, 20:22.0, 21:20.0, 22:16.0, 23:20.0, 25:24.0, 26:75.0}
const COLORS := {4:Color("ff8f37"), 5:Color("ff5f46"), 9:Color("ff64c0"), 10:Color("b373ff"), 15:Color("5ae597"), 16:Color("479fff"), 17:Color("b373ff"), 18:Color("ffbd47"), 19:Color("b373ff"), 20:Color("ffb750"), 21:Color("8be573"), 22:Color("ff5866"), 23:Color("479fff"), 25:Color("84daff"), 26:Color("ff3c3c")}
const EXPLOSION_RADIUS := 150.0
const EXPLOSION_DAMAGE := 28.0
const TEMPORAL_BULLET_COUNT := 10
const SUMMONED_BULLET_COUNT := 5
const TEMPORAL_BULLET_DAMAGE := 10.0
const MINE_RADIUS := 80.0
const INFECTED_MINE_BLAST_RADIUS := 150.0
const INFECTED_MINE_HP := 1000.0
const INFECTED_MINE_BASE_HP := 1000.0 / 3.0 * 10.0
const MINE_DAMAGE := 28.0
const PULSE_RADIUS := 190.0
const PULSE_DAMAGE := 32.0
const PULSE_BULLET_COUNT := 24
const WAVE_RADIUS := 275.0
const INFECTED_WAVE_RADIUS := 1800.0
const WAVE_DAMAGE := 28.0
const WAVE_SPEED := 160.0
const LASER_DAMAGE := 32.0
const LASER_WARNING := 0.85
const LASER_DURATION := 0.9
const SNIPER_DAMAGE := 26.0
const SNIPER_WARNING := 0.805
const SNIPER_PERIOD := 2.52
# User rule (2026-10-12): the aim follows the player until this long before the shot, so a
# player who is moving is narrowly missed and one who stands still is hit.
# Once this much warning time remains the aim is frozen.  The projectile is
# fired at that stored point, giving the player a real 0.1 s sidestep window.
const SNIPER_LOCK := 0.10
const SNIPER_BASE_SPEED := 7280.0
const BUFF_RADIUS := 250.0
const BUFF_PERIOD := 3.0 # 증폭 charges in 3 s (user 2026-10-28; was 5)
const BUFF_SPEED := 0.15
const BUFF_HP := 0.30
const LENS_RADIUS := 200.0
const SHIELD_RADIUS := 100.0
const SHIELD_PERIOD := 2.0
## User rule (2026-10-14, revised the same day from 110): each of the orbit meteor's three
## satellites is a shield plate that covers 100 degrees of the orbit (r+18 from the centre) and is 0.36 r thick.
const SHIELD_ARC := deg_to_rad(100.0)
## User rule (2026-10-14): the hatching meteor carries five small meteors circling it and
## drops one every two seconds (was three at a time every 5.625 s).
const HATCH_TOTAL := 5
const HATCH_INTERVAL := 2.0
## 소환's focus: one satellite back every this many seconds once none are left (user 2026-10-29); the infected one far faster.
const FOCUS_GAIN := 0.7
const INFECTED_FOCUS_GAIN := 0.1
const INFECTED_HATCH_TOTAL := 10
const INFECTED_HATCH_INTERVAL := 1.0
const INFECTED_HATCH_RELOAD := 3.0
const INFECTED_HATCH_BASE_HP := 300.0 / 3.0 * 10.0
const PRISM_LIFETIME := 6.5
## Prism rings (user request 2026-10-22): the first attack sends one hexagon, the second two, from the third on three; each ring
## starts fast and slows down, and it is gone once it has spread PRISM_RANGE px from the prism.
const PRISM_RANGE := 430.0
const RUSH_SPEED := 4200.0
const RUSH_WARNING := 1.35
const RUSH_COOLDOWN := 2.0
## The 종말의 관측자 wears eight plates round its eye; each holds this much and only stops shots that pass through it (user request 2026-10-18).
## Each of the eight shield plates has its own 5,000 health, separate from the boss (user request 2026-10-21).
const EYE_PLATE_HEALTH := 1000.0 # user request 2026-10-22 (was 5000)
## Health of a rock the boss summons and ties to itself (pattern #8, user request 2026-10-21).
const SUMMON_ROCK_HEALTH := 1000.0
const EYE_PLATE_COUNT := 8
const OUTLINES := {
	4:[Vector2(1,0),Vector2(-0.8,0.7),Vector2(-0.4,0),Vector2(-0.8,-0.7)],
	5:[Vector2(1,0),Vector2(0.3,0.8),Vector2(-0.2,0.4),Vector2(-0.9,0.65),Vector2(-0.6,0),Vector2(-0.9,-0.65),Vector2(-0.2,-0.4),Vector2(0.3,-0.8)],
	9:[Vector2(1,0.23),Vector2(0.2,0.23),Vector2(-0.25,0.75),Vector2(-0.85,0.65),Vector2(-0.85,-0.65),Vector2(-0.25,-0.75),Vector2(0.2,-0.23),Vector2(1,-0.23)],
	22:[Vector2(1,0.12),Vector2(-0.1,0.12),Vector2(-0.4,0.7),Vector2(-0.8,0),Vector2(-0.4,-0.7),Vector2(-0.1,-0.12),Vector2(1,-0.12)]
	,26:[Vector2(1.25,0),Vector2(0.35,0.9),Vector2(-0.9,1),Vector2(-0.65,0.35),Vector2(-1.1,0),Vector2(-0.65,-0.35),Vector2(-0.9,-1),Vector2(0.35,-0.9)]
}

static func initialize(e: Dictionary, speed_factor: float) -> void:
	if int(e.kind) not in KINDS: return
	if int(e.kind) == 9:
		e.screen_time = 0.0
		e.warning = 0.0
		e.laser = 0.0
		e.aim = e.pos
		return
	if int(e.kind) == 10:
		e.buff_timer = BUFF_PERIOD
		return
	if int(e.kind) == 15:
		e.lens_sound_timer = 0.0
		e.lens_absorbed = 0
		e.lens_absorbed_xp = 0.0
		e.lens_base_radius = float(e.radius)
		e.lens_base_hp = float(e.max_hp)
		return
	if int(e.kind) == 17:
		e.prism_age = 0.0
		e.screen_time = 0.0
		e.prism_first = false
		return
	if int(e.kind) == 23:
		e.satellites = [55.0,55.0,55.0]
		e.support_timer = SHIELD_PERIOD
		e.charge_announced = false
		return
	if int(e.kind) == 26:
		e.rush_stage = "approach"
		e.warning = 0.0
		e.dash = 0.0
		return
	if int(e.kind) == 19:
		e.screen_time = 0.0
		e.warning = 0.0
		e.aim = e.pos
		return
	if int(e.kind) == 16:
		e.screen_time = 0.0
		e.warning = 0.0
		e.mine_armed = false
		e.mine_pending = false
		e.mine_detonated = false
		return
	if int(e.kind) == 18:
		e.screen_time = 0.0
		e.warning = 0.0
		return
	if int(e.kind) == 25:
		e.screen_time = 0.0
		e.warning = 0.0
		return
	if int(e.kind) == 20:
		e.trail_started = false
		e.trail_pos = e.pos
		return
	if int(e.kind) == 21:
		e.attack = HATCH_INTERVAL
		e.hatch_count = 0
		e.hatchling = false
		return
	if int(e.kind) == 22:
		e.screen_time = 0.0
		e.warning = 0.0
		e.aim = e.pos
		return
	e.attack = 0.8
	e.screen_time = 0.0
	e.warning = 0.0
	e.dash = 0.0
	e.dash_left = 0
	e.aim = e.pos
	e.speed_factor = speed_factor

## 어려움·불가능 meteor traits that live on the meteor itself (P4-01; Difficulty.KIND_TRAITS): RunState.spawn_enemy stamps them
## right after initialize(), so the drawing (which has no run state) reads the same numbers as the rules.
static func apply_difficulty(s: RefCounted, e: Dictionary) -> void:
	match int(e.kind):
		9: e.laser_width_mult = float(Difficulty.kind_value(s, "laser_width"))
		10:
			e.buff_scale = float(Difficulty.kind_value(s, "buff_period"))
			e.buff_timer = buff_period(e)
		16: e.mine_scale = float(Difficulty.kind_value(s, "mine_radius"))
		21: e.hatch_total = HATCH_TOTAL + int(Difficulty.kind_value(s, "hatch_extra"))

## How many small meteors a (not infected) 소환 carries: 5, more on 어려움 / 불가능.
static func hatch_total(e: Dictionary) -> int:
	return int(e.get("hatch_total", HATCH_TOTAL))

## The 증폭's charge time (3 s, 1 s infected), shorter on 어려움 / 불가능.
static func buff_period(e: Dictionary) -> float:
	return (1.0 if bool(e.get("infected", false)) else BUFF_PERIOD) * float(e.get("buff_scale", 1.0))

static func apply_infected(e: Dictionary) -> void:
	match int(e.kind):
		15:
			e.max_hp = float(e.max_hp) * 3.0
			e.hp = e.max_hp
			# Infection is applied after initialize(), so growth must start from the final infected body and HP.
			e.lens_base_radius = float(e.radius)
			e.lens_base_hp = float(e.max_hp)
		16:
			# 1000 health at the difficulty five seconds after the final boss falls (2.0 x 1.15), scaled by the difficulty it spawns at
			# (2026-10-30 user; it was 60x a plain mine and only slow to kill).
			e.max_hp = INFECTED_MINE_HP / 2.3 * float(e.get("difficulty_scale", 1.0))
			e.hp = e.max_hp
			e.speed = float(e.speed) * 1.3
			e.infected_mine_timer = 1.0
			e.attack = INF
		21:
			e.infected_hatch_charges = INFECTED_HATCH_TOTAL
			e.infected_hatch_reload = 0.0
			e.attack = INFECTED_HATCH_INTERVAL
		22:
			e.max_hp = float(e.max_hp) * 2.0
			e.hp = e.max_hp
			e.sniper_chain = 0
		23:
			# Three staggered defence rings. Each ring has three plates and every plate breaks on its second hit.
			e.satellites = [2.0, 2.0, 2.0, 2.0, 2.0, 2.0, 2.0, 2.0, 2.0] # two impacts each (user 2026-10-29, was three)
		17:
			e.max_hp = float(e.max_hp) * 2.5
			e.hp = e.max_hp
		9:
			e.laser_pause = 0.0
		19:
			# The temporal blast and its body both grow another 20% beyond the common infected size.
			e.radius = float(e.radius) * 1.2

static func duration(kind: int) -> float:
	return (0.336 * 0.7 if kind == 5 else 0.72) * 0.625

static func dash_duration(e: Dictionary) -> float:
	return duration(int(e.kind)) * (0.65 if bool(e.get("infected", false)) else 1.0) * float(e.get("dash_time_mult", 1.0))

## The difficulty's dash_speed / dash_reach arrive as dash_speed_mult and dash_time_mult (RunState.spawn_enemy, 2026-12-11).
static func dash_speed(e: Dictionary) -> float:
	return 1560.0 * float(e.speed_factor) * (2.0 if bool(e.get("infected", false)) else 1.0) * float(e.get("dash_speed_mult", 1.0))

static func dash_length(e: Dictionary) -> float:
	return dash_speed(e) * dash_duration(e)

static func drift(e: Dictionary, desired: Vector2, dt: float, response: float = 1.5) -> void:
	# Meteor steering (2026-10-29): while a run steps its meteors, the plain "towards the ship" velocity is reshaped by MeteorAI.
	var thrown := float(e.get("shove_left", 0.0))
	if thrown > 0.0:
		# Just thrown by a charge, a landing or a 반중력 shot: it keeps most of the throw instead of steering straight back.
		e.shove_left = maxf(0.0, thrown - dt)
		response *= 0.25
	elif MeteorAI.enabled and MeteorAI.current != null: desired = MeteorAI.steer(e, desired, dt)
	var decay := exp(-response*dt)
	e.pos += desired*dt+(e.velocity-desired)*(1-decay)/response
	e.velocity = desired+(e.velocity-desired)*decay

static func step(s: RefCounted, e: Dictionary, dt: float, raw_dt: float = -1.0) -> bool:
	if int(e.kind) not in KINDS: return false
	if e.hp <= 0: return true
	if raw_dt < 0: raw_dt = dt
	# dt is already adjusted by global and local slow in RunState; never scale twice.
	if int(e.get("hacked_left", 0)) > 0:
		# 해킹 (2026-10-28): a special meteor's own attack (laser, waves, mines, sniper ...) would aim at the ship, so while hacked it
		# holds still and attacks nothing; the shooting kinds turn their guns on the enemies in EnemyCombat.fire.
		drift(e, Vector2.ZERO, dt, 3.0)
		return true
	if int(e.kind) == 9:
		step_laser(s,e,dt,raw_dt)
		return true
	if int(e.kind) == 10:
		drift(e,e.pos.direction_to(s.nearest_pilot_pos(Vector2(e.pos)))*float(e.speed)*0.7,dt)
		return true
	if int(e.kind) == 15:
		drift(e,e.pos.direction_to(s.nearest_pilot_pos(Vector2(e.pos)))*float(e.speed)*0.7,dt)
		return true
	if int(e.kind) == 17:
		step_prism_enemy(s,e,dt,raw_dt)
		return true
	if int(e.kind) == 23:
		drift(e,e.pos.direction_to(s.nearest_pilot_pos(Vector2(e.pos)))*float(e.speed)*0.7,dt)
		return true
	if int(e.kind) == 26:
		if e.has("mini_cutter"):
			# The final boss's mini cutters move in BossSpecial.step_mini_cutters, the cutters of #23 in BossMoves._advance_slashes;
			# a cut's cutter goes when its cut does (pattern cleared, boss interrupted).
			if String(e.mini_cutter) == "slash" and not s.BossMoves.keeps_cut(s, e): s.enemies.erase(e)
			return true
		step_rush(s,e,raw_dt)
		return true
	if int(e.kind) == 19:
		step_temporal(s,e,dt,raw_dt)
		return true
	if int(e.kind) == 16:
		step_mine_layer(s,e,dt)
		return true
	if int(e.kind) == 18:
		step_pulse_core(s,e,dt,raw_dt)
		return true
	if int(e.kind) == 25:
		step_shockwave(s,e,dt,raw_dt)
		return true
	if int(e.kind) == 20:
		var comet_speed := 1.4 if bool(e.get("infected", false)) else 0.7
		var comet_turn: float = (2.125 if bool(e.get("infected", false)) else 0.85) * float(Difficulty.kind_value(s, "comet_turn"))
		drift(e,e.pos.direction_to(s.nearest_pilot_pos(Vector2(e.pos)))*float(e.speed)*comet_speed,dt,comet_turn)
		e.rotation += dt*0.3
		emit_comet_trail(s,e)
		return true
	if int(e.kind) == 22:
		step_sniper(s,e,dt,raw_dt)
		return true
	e.attack -= dt
	if int(e.kind) == 21:
		if bool(e.get("infected", false)):
			step_infected_hatcher(s,e,dt)
			return true
		# 집중 (user 2026-10-29): with no satellite left it stands still and focuses, taking one back every FOCUS_GAIN s until
		# all are back; it summons nothing while focusing. Gaining satellites and summoning are separate clocks.
		if _hatcher_focus(s, e, dt, hatch_total(e), FOCUS_GAIN, "hatch_count", true): return true
		drift(e,e.pos.direction_to(s.nearest_pilot_pos(Vector2(e.pos)))*float(e.speed)*0.7,dt)
		if e.attack <= 0 and int(e.hatch_count) < hatch_total(e):
			# Drop the next circling small meteor where it is now.
			hatch_at(s,e,hatch_orbit_position(e,int(e.hatch_count)))
			e.hatch_count = int(e.hatch_count)+1
			e.attack = HATCH_INTERVAL
			s.feedback.emit("hatch",e.pos)
			s.event.emit("hatch")
		return true
	var inside: bool = fully_inside(e)
	e.screen_time = float(e.screen_time)+dt if inside else 0.0
	if e.dash > 0:
		var travel := minf(dt,float(e.dash))
		e.pos += e.velocity*travel
		# A charge ploughs through its own side (2026-10-29): the meteors in its way are thrown aside.
		if int(e.kind) in DASH_KINDS: MeteorShove.shove(s, e.pos, float(e.radius) + MeteorShove.DASH_REACH, MeteorShove.DASH_POWER, e)
		e.dash = maxf(0,float(e.dash)-travel)
		if e.dash <= 0.00000001:
			e.dash = 0.0
			e.velocity *= 0.12
			if int(e.kind) == 5:
				e.dash_left = 1
				e.attack = (0.225 if bool(e.get("infected", false)) else 0.45) * float(Difficulty.kind_value(s, "chain_warn"))
			else: e.attack = 0.30 if e.dash_left > 0 else 2.6
		return true
	# 연속 돌진: the stop between charges is its warning; 어려움 / 불가능 shorten both (P4-01).
	var lead: float = 0.45 * float(Difficulty.kind_value(s, "chain_warn")) if int(e.kind) == 5 else (0.30 if e.dash_left > 0 else 0.85)
	if e.warning > 0:
		e.warning = maxf(0,float(e.warning)-dt)
		drift(e,Vector2.ZERO,dt,6.0)
		if e.warning == 0:
			if int(e.kind) == 5: e.dash_left = 1
			else:
				# 돌진: 어려움 / 불가능 add one / two more charges in a row, 0.3 s apart (P4-01).
				if e.dash_left == 0: e.dash_left = 1 + int(Difficulty.kind_value(s, "dash_chain"))
				e.dash_left -= 1
			e.velocity = e.pos.direction_to(e.aim) * dash_speed(e)
			e.dash = dash_duration(e)
			if bool(e.get("infected", false)) and int(e.kind) == 4:
				s.infected_dash_echoes.append({"delay":0.3, "pos":Vector2(e.pos), "velocity":Vector2(e.velocity) * 0.35, "life":float(e.dash) / 0.35, "radius":float(e.radius), "damage":CONTACT_DAMAGE[4] * s.threat(0.12) * float(e.get("damage_scale", 1.0)), "hit":false})
			s.event.emit("enemy_dash") # its own key since 2026-10-22 (the player's dash keeps "dash")
	elif e.attack <= lead and inside and e.screen_time >= 0.15:
		e.aim = s.nearest_pilot_pos(Vector2(e.pos))
		e.warning = lead
		e.velocity = Vector2.ZERO
		if int(e.kind) == 4 and e.dash_left == 0: pincer(s, e)
	else:
		drift(e,e.pos.direction_to(s.nearest_pilot_pos(Vector2(e.pos)))*float(e.speed)*(0.5 if e.attack > lead else 1.0),dt)
	return true

## 불가능 협공 (MASTER_PLAN_V2 P4-02, Claude 값 2026-12-12): when a 돌진 starts its first warning, the ready 돌진 standing furthest
## round the ship from it (at least PINCER_ANGLE apart, its own charge due within PINCER_READY s) starts its warning too, so the two
## come from both sides at once. One partner per warning; a meteor that was just pulled in does not pull another.
const PINCER_ANGLE := deg_to_rad(100.0)
const PINCER_READY := 1.2
static func pincer(s: RefCounted, e: Dictionary) -> void:
	if not MeteorAI.tactics_on(s) or s.Hack.is_hacked(e): return
	if float(e.get("pincer_at", -INF)) >= float(s.elapsed) - 0.01: return
	var p_target: Vector2 = s.nearest_pilot_pos(Vector2(e.pos))
	var mine: Vector2 = Vector2(e.pos) - p_target
	var partner: Dictionary = {}
	var widest := PINCER_ANGLE
	for other: Dictionary in s.enemies:
		if other == e or int(other.kind) != 4 or other.hp <= 0 or s.Hack.is_hacked(other): continue
		if float(other.dash) > 0.0 or float(other.warning) > 0.0 or int(other.get("dash_left", 0)) != 0: continue
		if float(other.attack) > PINCER_READY or not fully_inside(other) or float(other.get("screen_time", 0.0)) < 0.15: continue
		var apart := absf(mine.angle_to(Vector2(other.pos) - p_target))
		if apart >= widest:
			widest = apart
			partner = other
	if partner.is_empty(): return
	partner.aim = p_target
	partner.warning = 0.85
	partner.attack = minf(float(partner.attack), 0.85)
	partner.velocity = Vector2.ZERO
	partner.pincer_at = float(s.elapsed)
	e.pincer_at = float(s.elapsed)

static func step_infected_dash_echoes(s: RefCounted, dt: float) -> void:
	for echo: Dictionary in s.infected_dash_echoes.duplicate():
		if float(echo.delay) > 0.0:
			echo.delay = maxf(0.0, float(echo.delay) - dt)
			continue
		var travel := minf(dt, float(echo.life))
		var previous: Vector2 = echo.pos
		echo.pos = Vector2(echo.pos) + Vector2(echo.velocity) * travel
		echo.life = maxf(0.0, float(echo.life) - travel)
		if s.is_multi_pilot():
			var e_set: Dictionary = echo.get("hit_pilots", {})
			for p: RefCounted in s.pilots:
				var pi := int(p.index)
				if not bool(p.is_alive()) or e_set.has(pi): continue
				if s.segment_hits(previous, echo.pos, Vector2(p.hit_center()), float(echo.radius) + float(p.hit_radius())):
					e_set[pi] = true
					s.hurt_pilot(p, float(echo.damage))
			echo.hit_pilots = e_set
		elif not bool(echo.hit) and s.segment_hits(previous, echo.pos, s.hit_center(), float(echo.radius) + s.hit_radius()):
			echo.hit = true
			s.hurt(float(echo.damage))
		if float(echo.life) <= 0.0: s.infected_dash_echoes.erase(echo)
static func step_explosive(s: RefCounted, e: Dictionary, dt: float) -> void:
	e.attack -= dt
	var inside: bool = fully_inside(e)
	e.screen_time = float(e.screen_time)+dt if inside else 0.0
	if e.warning <= 0:
		var exp_target: Vector2 = s.nearest_pilot_pos(Vector2(e.pos))
		drift(e,e.pos.direction_to(exp_target)*float(e.speed)*0.7,dt)
		if inside and e.screen_time >= 3.0 and e.pos.distance_to(exp_target) < EXPLOSION_RADIUS:
			e.warning = 1.0
			e.attack = 5.0
			e.velocity = Vector2.ZERO
	if e.warning > 0:
		e.warning = maxf(0,float(e.warning)-dt)
		e.velocity = Vector2.ZERO
		if e.warning == 0:
			explode(s,e)

static func explode(s: RefCounted, e: Dictionary) -> void:
	s.effect.emit("enemy_explosion",e.pos,Vector2.ZERO,EXPLOSION_RADIUS)
	s.shake.emit(4.0, 0.25)
	if s.is_multi_pilot():
		s.hurt_pilots_in_circle(e.pos, EXPLOSION_RADIUS - s.hit_radius(), EXPLOSION_DAMAGE * s.threat(0.12))
	elif e.pos.distance_to(s.player) < EXPLOSION_RADIUS:
		s.hurt(EXPLOSION_DAMAGE*s.threat(0.12))
	e.exploded = true
	e.hp = 0.0
	e.last_damage_source = "self" # self-destruct: no summon kill heal
	s.event.emit("explosion")

static func death_explosion(s: RefCounted, e: Dictionary) -> void:
	if int(e.kind) != 12 or bool(e.get("exploded",false)): return
	s.effect.emit("enemy_explosion",e.pos,Vector2.ZERO,EXPLOSION_RADIUS)
	s.shake.emit(4.0, 0.25)
	if s.is_multi_pilot():
		s.hurt_pilots_in_circle(e.pos, EXPLOSION_RADIUS - s.hit_radius(), EXPLOSION_DAMAGE * s.threat(0.12))
	elif e.pos.distance_to(s.player) < EXPLOSION_RADIUS:
		s.hurt(EXPLOSION_DAMAGE*s.threat(0.12))

static func step_temporal(s: RefCounted, e: Dictionary, dt: float, warning_dt: float = -1.0) -> void:
	if warning_dt < 0: warning_dt = dt
	if bool(e.get("mini", false)):
		# 2026-10-29: a mini 시공 도약 from an infected shot loses a third of its health a second (3 s) and attacks once.
		e.hp = float(e.hp) - float(e.max_hp) * 0.33 * dt
		if float(e.hp) <= 0.0: e.hp = 0.0; e.last_damage_source = "self"; return
	e.attack -= dt
	var inside: bool = fully_inside(e)
	e.screen_time = float(e.screen_time)+dt if inside else 0.0
	# Source Game.tick: the movement code runs every tick; during the warning its target is
	# zero, so the meteor glides to a halt instead of stopping dead.
	drift(e,Vector2.ZERO if e.warning > 0 else e.pos.direction_to(s.nearest_pilot_pos(Vector2(e.pos)))*float(e.speed)*0.7,dt)
	# User request 2026-10-15: one second after it shows on screen it leaps (the warning is that second);
	# afterwards it leaps again every three seconds.
	var warning_length := INFECTED_TEMPORAL_WARNING if bool(e.get("infected", false)) else TEMPORAL_WARNING
	if e.warning <= 0 and inside and (not bool(e.get("warped_once", false)) or e.attack <= warning_length):
		# Arcade offset (cos age, sin age) in y-up space; clamp x 35..1245, Arcade y 35..620.
		var age := float(e.age)
		e.aim = (s.nearest_pilot_pos(Vector2(e.pos))+Vector2(cos(age),-sin(age))*150.0).clamp(Vector2(35,100),Vector2(1245,685))
		e.warning = warning_length
		e.warped_once = true
	if e.warning > 0:
		e.warning = maxf(0,float(e.warning)-warning_dt)
		if e.warning == 0:
			s.effect.emit("temporal_depart",e.pos,e.aim,45)
			e.pos = e.aim
			MeteorShove.shove(s, e.pos, MeteorShove.WARP_REACH, MeteorShove.WARP_POWER, e) # landing among its own side blasts them aside
			e.attack = 0.2 + INFECTED_TEMPORAL_WARNING if bool(e.get("infected", false)) else 3.0
			e.velocity = Vector2.ZERO
			s.effect.emit("temporal_arrive",e.pos,Vector2.ZERO,75)
			fire_temporal_volley(s,e)
			if bool(e.get("mini", false)): e.attack = INF # one attack only
			s.event.emit("teleport")

static func fire_temporal_volley(s: RefCounted, e: Dictionary) -> void:
	var speed: float = 330.0*(1.0+minf(1.0,s.elapsed/600.0))*0.30
	var infected := bool(e.get("infected", false))
	var count: int = 12 if infected else (SUMMONED_BULLET_COUNT if e.get("summoned",false) else TEMPORAL_BULLET_COUNT + int(Difficulty.kind_value(s, "warp_extra")))
	for i in count:
		if s.hostile.size() >= 240: break
		var angle := i*TAU/count
		# Infected (2026-10-30 user: it lagged with its rifts hanging about): the rifts crawl out at 40% for 1 s, then lock on and dash.
		s.hostile.append({"pos":e.pos,"velocity":Vector2.from_angle(angle)*speed*(0.4 if infected else 1.0),
			"damage":TEMPORAL_BULLET_DAMAGE*s.threat(0.12)*float(e.get("damage_scale",1.0)),"radius":7.0,
			"source":19,"age":0.0,"temporal":true,"no_summon":bool(e.get("summoned",false)),"void_rift":infected and not bool(e.get("mini",false)),"retarget_at":1.0 if infected else lerpf(1.0,2.0,float(i)/float(count-1)),
			"target_locked":false,"turn_left":0.0,"target_pos":Vector2.ZERO,"owner":int(e.id)})
	s.event.emit("pulse_core_shot")

static func step_mine_layer(s: RefCounted, e: Dictionary, dt: float) -> void:
	# Approach normally and finish a mine-laying wind-up already in progress.
	# Once detonation is requested it stops, turns white for one second, then bursts.
	var inside: bool = fully_inside(e)
	if bool(e.get("infected",false)) and not bool(e.get("infected_spawned_mine",false)):
		e.infected_mine_timer = float(e.get("infected_mine_timer",1.0))-dt
		if e.infected_mine_timer <= 0.0:
			e.infected_mine_timer += 1.0
			spawn_infected_mine(s,e)
	if bool(e.get("infected_spawned_mine",false)) and not bool(e.get("mine_pending",false)):
		e.hp = float(e.hp)-float(e.max_hp)*0.10*dt
		e.velocity = Vector2.ZERO
		if e.hp <= 0.0:
			arm_void_mine(e)
			return
	if not bool(e.get("mine_pending", false)):
		e.attack = float(e.attack) - dt
		e.screen_time = float(e.screen_time) + dt if inside else 0.0
		drift(e, e.pos.direction_to(s.nearest_pilot_pos(Vector2(e.pos))) * float(e.speed) * 0.7, dt)
		e.rotation = float(e.get("rotation", 0.0)) + dt * MINE_SPIN
	if not bool(e.get("mine_pending", false)) and e.pos.distance_to(s.nearest_pilot_pos(Vector2(e.pos))) <= MINE_RADIUS:
		arm_void_mine(e)
	if float(e.warning) > 0.0 and not bool(e.get("mine_armed", false)):
		e.warning = maxf(0.0, float(e.warning) - dt)
	if bool(e.get("mine_pending", false)) and not bool(e.get("mine_armed", false)) and float(e.warning) <= 0.0:
		e.mine_armed = true
		e.warning = 1.0
		e.velocity = Vector2.ZERO
	if not bool(e.get("mine_armed", false)): return
	e.warning = maxf(0.0, float(e.warning) - dt)
	if e.warning > 0.0: return
	var blast_radius := mine_blast_radius(e)
	s.effect.emit("mine_burst", e.pos, Vector2.ZERO, blast_radius)
	s.event.emit("mine")
	var mine_dmg: float = MINE_DAMAGE * float(s.threat(0.12)) * float(e.get("damage_scale", 1.0))
	if s.is_multi_pilot():
		for p: RefCounted in s.pilots:
			if bool(p.is_alive()) and e.pos.distance_to(Vector2(p.hit_center())) <= blast_radius + float(p.hit_radius()):
				if int(p.index) == 0: s.invincible = 0.0
				else: p.invincible = 0.0
				s.hurt_pilot(p, mine_dmg)
	elif e.pos.distance_to(s.hit_center()) <= blast_radius + s.hit_radius():
		s.invincible = 0.0
		s.hurt(mine_dmg)
	e.mine_detonated = true
	e.hp = 0.0
	e.last_damage_source = "self"

static func mine_blast_radius(e: Dictionary) -> float:
	var base := INFECTED_MINE_BLAST_RADIUS if bool(e.get("infected",false)) or bool(e.get("infected_spawned_mine",false)) else MINE_RADIUS
	return base * float(e.get("mine_scale", 1.0)) # larger on 어려움 / 불가능 (P4-01)

static func spawn_infected_mine(s: RefCounted, e: Dictionary) -> void:
	if s.BossFlow.fighting(s) or not s.has_minion_slot(): return
	var mine: Dictionary = s.spawn_enemy(e.pos,16)
	mine.infected_spawned_mine = true
	mine.hatchling = true
	mine.radius = float(mine.radius) * 0.6 # the mine's look, 40% smaller (2026-10-30 user)
	mine.minion_lifetime = 1000000.0 # its own 10% max-health decay is authoritative
	mine.max_hp = INFECTED_MINE_BASE_HP*s.threat(0.18)
	mine.hp = mine.max_hp
	mine.speed = 0.0
	mine.velocity = Vector2.ZERO
	mine.attack = INF
	mine.damage_scale = 2.0

static func arm_void_mine(e: Dictionary) -> void:
	if bool(e.get("mine_detonated", false)): return
	# Killed (not merely reached): it is dead and only its blast is left -- no health bar, no name (2026-10-28 user).
	# 2026-10-29 (user): from then on nothing aims at it, nothing damages it (no numbers) and shots pass through it.
	if float(e.hp) <= 0.0:
		e.mine_dead = true
		e.untargetable = true
	# Repeated damage must not strand a pending mine outside its update loop.
	e.hp = maxf(1.0, float(e.hp))
	if bool(e.get("mine_pending", false)) or bool(e.get("mine_armed", false)): return
	e.mine_pending = true
	e.hp = maxf(1.0, float(e.hp))
	if float(e.get("warning", 0.0)) <= 0.0:
		e.mine_armed = true
		e.warning = 1.0
		e.velocity = Vector2.ZERO

static func step_mines(s: RefCounted, dt: float) -> void:
	for zone: Dictionary in s.mine_zones.duplicate():
		zone.age = float(zone.age)+dt
		while int(zone.burst) > 0 and float(zone.age)+0.000001 >= float(zone.burst_at):
			zone.burst = int(zone.burst)-1
			zone.burst_at = float(zone.burst_at)+0.16
			var before: float = s.hp+s.shield
			if s.is_multi_pilot():
				var hit_m := 0
				for p: RefCounted in s.pilots:
					if bool(p.is_alive()) and zone.pos.distance_to(Vector2(p.hit_center())) <= MINE_RADIUS + float(p.hit_radius()):
						if int(p.index) == 0: s.invincible = 0.0
						else: p.invincible = 0.0
						if s.hurt_pilot(p, float(zone.damage)): hit_m += 1
				if hit_m > 0: zone.hits = int(zone.hits) + hit_m
			else:
				if zone.pos.distance_to(s.hit_center()) <= MINE_RADIUS+s.hit_radius():
					s.invincible = 0.0
					s.hurt(float(zone.damage))
				if s.hp+s.shield < before: zone.hits = int(zone.hits)+1
			s.effect.emit("mine_burst",zone.pos,Vector2.ZERO,MINE_RADIUS)
			s.event.emit("mine")
		if int(zone.burst) <= 0:
			s.mine_zones.erase(zone)

static func step_pulse_core(s: RefCounted, e: Dictionary, dt: float, warning_dt: float = -1.0) -> void:
	if warning_dt < 0: warning_dt = dt
	e.attack -= dt
	var inside: bool = fully_inside(e)
	e.screen_time = float(e.screen_time)+dt if inside else 0.0
	drift(e,e.pos.direction_to(s.nearest_pilot_pos(Vector2(e.pos)))*float(e.speed)*0.7,dt)
	# It turns like a solid (user request 2026-10-18).
	e.rotation = float(e.get("rotation",0.0))+dt*0.45
	if e.attack <= 0 and e.warning <= 0 and inside and e.screen_time >= 3.0:
		e.warning = 0.5 if bool(e.get("infected", false)) else 0.9
		e.attack = 2.0 if bool(e.get("infected", false)) else 3.4
	if e.warning > 0:
		e.warning = maxf(0,float(e.warning)-warning_dt)
		if e.warning == 0:
			s.effect.emit("pulse_core",e.pos,Vector2.ZERO,PULSE_RADIUS)
			if not bool(e.get("infected", false)):
				if s.is_multi_pilot(): s.hurt_pilots_in_circle(e.pos, PULSE_RADIUS - s.hit_radius(), PULSE_DAMAGE * s.threat(0.12))
				elif e.pos.distance_to(s.player) < PULSE_RADIUS: s.hurt(PULSE_DAMAGE*s.threat(0.12))
			fire_pulse_volley(s,e)

static func fire_pulse_volley(s: RefCounted, e: Dictionary) -> void:
	var speed: float = 330.0*(1.0+minf(1.0,s.elapsed/600.0))*0.30
	var infected := bool(e.get("infected", false))
	var count: int = 11 if infected else PULSE_BULLET_COUNT + int(Difficulty.kind_value(s, "pulse_extra"))
	var base_angle: float = Vector2(e.pos).angle_to_point(s.nearest_pilot_pos(Vector2(e.pos)))
	for i in count:
		if s.hostile.size() >= 240: break
		# An 80-degree fan with gentle steering narrows safe space without collapsing into one point.
		var angle: float = base_angle + deg_to_rad((float(i) - float(count - 1) * 0.5) * 8.0) if infected else float(i)*TAU/float(count)
		s.hostile.append({"pos":e.pos,"velocity":Vector2.from_angle(angle)*speed,
			"damage":PULSE_DAMAGE*s.threat(0.12)*float(e.get("damage_scale",1.0)),"radius":5.0,
			"source":18,"age":0.0,"homing_timer":1.2 if infected else 0.0,"owner":int(e.id)})
	s.event.emit("enemy_shoot")

static func step_shockwave(s: RefCounted, e: Dictionary, dt: float, raw_dt: float = -1.0) -> void:
	if raw_dt < 0: raw_dt = dt
	e.attack -= dt
	var inside: bool = fully_inside(e)
	e.screen_time = float(e.screen_time)+dt if inside else 0.0
	drift(e,e.pos.direction_to(s.nearest_pilot_pos(Vector2(e.pos)))*float(e.speed)*0.7,dt)
	if int(e.get("wave_bursts", 0)) > 0:
		e.wave_burst_timer = float(e.get("wave_burst_timer", 0.7)) - raw_dt
		if e.wave_burst_timer <= 0.0:
			e.wave_burst_timer += 0.7
			e.wave_bursts = int(e.wave_bursts) - 1
			emit_shockwave(s, e, bool(e.get("infected", false)))
	if e.attack <= 0 and e.warning <= 0 and inside and e.screen_time >= 3.0:
		e.warning = 1.0
		e.attack = 4.0
	if e.warning > 0:
		# Source warning uses only the global slow; local freeze fields affect movement/cooldown.
		var warning_dt := raw_dt*maxf(0.3,1.0-s.stat("slow"))
		e.warning = maxf(0,float(e.warning)-warning_dt)
		if e.warning == 0:
			var infected := bool(e.get("infected", false))
			emit_shockwave(s, e, infected)
			# Infected: two more rings 0.7 s apart; 어려움 / 불가능 give the plain one one / two more the same way (P4-01).
			var bursts: int = 2 if infected else int(Difficulty.kind_value(s, "wave_extra"))
			if bursts > 0:
				e.wave_bursts = bursts
				e.wave_burst_timer = 0.7

static func emit_shockwave(s: RefCounted, e: Dictionary, infected: bool) -> void:
	if s.waves.size() >= 24: return
	var limit := INFECTED_WAVE_RADIUS if infected else WAVE_RADIUS
	s.waves.append({"pos":e.pos,"radius":float(e.radius),"limit":limit,"hit":false,
		"damage":WAVE_DAMAGE*s.threat(0.12)*float(e.get("damage_scale",1.0))})
	s.effect.emit("shockwave",e.pos,Vector2.ZERO,limit)
	s.event.emit("wave")

const WAVE_FADE_TIME := 0.5

## How visible a shockwave ring is: full until its last WAVE_FADE_TIME s of travel, then down to nothing at its reach.
static func wave_alpha(wave: Dictionary) -> float:
	var left: float = (float(wave.limit) - float(wave.radius)) / WAVE_SPEED
	return clampf(left / WAVE_FADE_TIME, 0.0, 1.0)

static func step_waves(s: RefCounted, dt: float) -> void:
	var wave_dt := dt*maxf(0.3,1.0-s.stat("slow"))
	var ally_edges: Array = ally_prism_edges(s) if not s.prism_waves.is_empty() and not s.waves.is_empty() else []
	for wave: Dictionary in s.waves.duplicate():
		var old_radius: float = float(wave.radius)
		if float(wave.get("fade", 0.0)) > 0.0:
			wave.fade = maxf(0.0, float(wave.fade) - dt)
			if wave.fade <= 0.0: s.waves.erase(wave)
			continue
		# 2026-10-29 (user): the ring fades over its last WAVE_FADE_TIME s of travel and is gone at its full reach (it used to stand
		# there for 1 s and then fade); it stops hurting once it is mostly faded.
		var ally := bool(wave.get("ally", false))
		wave.radius = minf(float(wave.limit),float(wave.radius)+WAVE_SPEED*(dt if ally else wave_dt))
		if float(wave.radius) >= float(wave.limit):
			s.waves.erase(wave)
			continue
		if ally:
			# A hacked 충격파's ring (Hack._ally_wave, P1-10): every unhacked enemy its front passes is hit once; never the ship.
			if wave_alpha(wave) <= 0.35: continue
			for enemy: Dictionary in s.enemies.duplicate():
				if enemy.hp <= 0 or int(enemy.id) == int(wave.get("owner", -1)) or s.Hack.is_hacked(enemy) or bool(enemy.get("untargetable", false)): continue
				var gap: float = Vector2(wave.pos).distance_to(enemy.pos)
				if old_radius - float(enemy.radius) - 6.0 <= gap and gap <= float(wave.radius) + float(enemy.radius) + 6.0: s.Hack.strike(s, wave.volley, enemy)
			continue
		if not ally_edges.is_empty() and wave_alpha(wave) > 0.35: ring_breaks_ally_prism(s, wave.pos, old_radius, float(wave.radius), ally_edges)
		if wave_alpha(wave) > 0.35:
			var wave_dmg: float = float(wave.get("damage", WAVE_DAMAGE * float(s.threat(0.12))))
			if s.is_multi_pilot():
				var w_set: Dictionary = wave.get("hit_pilots", {})
				for p: RefCounted in s.pilots:
					var pi := int(p.index)
					if not bool(p.is_alive()) or w_set.has(pi) or float(p.dash_time) > 0.0: continue
					var pd: float = wave.pos.distance_to(Vector2(p.hit_center()))
					var pr := float(p.hit_radius())
					if old_radius - pr - 6.0 <= pd and pd <= float(wave.radius) + pr + 6.0:
						s.hurt_pilot(p, wave_dmg)
						w_set[pi] = true
				wave.hit_pilots = w_set
			elif not bool(wave.hit):
				var distance: float = wave.pos.distance_to(s.hit_center())
				if old_radius-s.hit_radius()-6.0 <= distance and distance <= float(wave.radius)+s.hit_radius()+6.0:
					# The dash crosses a wave safely even without the dash-invulnerability upgrade.
					if float(s.dash_time) <= 0.0: s.hurt(wave_dmg)
					wave.hit = true

static func step_laser(s: RefCounted, e: Dictionary, dt: float, raw_dt: float = -1.0) -> void:
	if raw_dt < 0: raw_dt = dt
	e.attack -= dt
	var inside: bool = fully_inside(e)
	e.screen_time = float(e.screen_time)+dt if inside else 0.0
	var global_dt := raw_dt*maxf(0.3,1.0-s.stat("slow"))
	var infected := bool(e.get("infected", false))
	var laser_target: Vector2 = s.nearest_pilot_pos(Vector2(e.pos))
	var desired: Vector2 = e.pos.direction_to(laser_target)*float(e.speed)*0.7 if e.warning <= 0 and e.laser <= 0 and float(e.get("laser_pause",0.0)) <= 0.0 else Vector2.ZERO
	drift(e,desired,dt)
	if infected and float(e.get("laser_pause",0.0)) > 0.0:
		e.laser_pause = maxf(0.0, float(e.laser_pause)-global_dt)
		if e.laser_pause == 0.0:
			e.aim = laser_target
			e.warning = 0.6
			s.event.emit("warning_lethal")
		return
	if e.warning <= 0 and e.laser <= 0:
		if e.attack <= LASER_WARNING and inside and e.screen_time >= 3.0:
			if infected:
				e.laser_pause = 0.5
				e.attack = INF
			else:
				e.aim = laser_target
				e.warning = LASER_WARNING
				s.event.emit("warning_general")
	if e.warning > 0:
		e.warning = maxf(0,float(e.warning)-global_dt)
		if e.warning == 0:
			e.laser = 0.08 if infected else LASER_DURATION * float(Difficulty.kind_value(s, "laser_time"))
			e.laser_full = e.laser # how long this beam lasts (the drawing fades over it)
			e.attack = 3.0
			s.event.emit("laser")
	if e.laser > 0:
		e.laser = maxf(0,float(e.laser)-global_dt)
		var direction: Vector2 = e.pos.direction_to(e.aim)
		var offset: Vector2 = s.player-e.pos
		var muzzle_half_width: float = (maxf(4.0,float(e.radius)*0.22) if infected else 7.0) * float(e.get("laser_width_mult", 1.0))
		beam_breaks_ally_prism(s, e.pos, direction, muzzle_half_width)
		var laser_dmg: float = INF if infected else LASER_DAMAGE*s.threat(0.12)*float(e.get("damage_scale",1.0))
		if not s.pilot0_downed and offset.dot(direction) > 0 and absf(offset.cross(direction)) < s.hit_radius()+muzzle_half_width:
			# 빙결 반사탄: the beam that meets an open parry is sent back as an ice lance and stops (the parry blocks the hit too).
			if s.Parry.laser(s, int(e.id), e): e.laser = 0.0
			var taken: bool = s.ship_module != null and s.ship_module.on_laser(int(e.id), e)
			# Infected: a boundless hit, not a kill through the shield -- a shield still stops it once (2026-10-30 user).
			if not taken: s.hurt(laser_dmg)
		if s.is_multi_pilot() and float(e.laser) > 0.0:
			for wi in range(1, s.pilots.size()):
				var wp: RefCounted = s.pilots[wi]
				if not bool(wp.is_alive()): continue
				var w_off: Vector2 = Vector2(wp.pos) - Vector2(e.pos)
				if w_off.dot(direction) > 0.0 and absf(w_off.cross(direction)) < float(wp.hit_radius()) + muzzle_half_width:
					s.hurt_pilot(wp, laser_dmg)

static func step_sniper(s: RefCounted, e: Dictionary, dt: float, raw_dt: float = -1.0) -> void:
	if raw_dt < 0: raw_dt = dt
	e.attack -= dt
	var inside: bool = fully_inside(e)
	e.screen_time = float(e.screen_time)+dt if inside else 0.0
	var snip_target: Vector2 = s.nearest_pilot_pos(Vector2(e.pos))
	var distance: float = e.pos.distance_to(snip_target)
	var factor := 1.0 if distance > 380 else (-0.65 if distance < 260 else 0.0)
	drift(e,e.pos.direction_to(snip_target)*float(e.speed)*factor if e.warning <= 0 else Vector2.ZERO,dt)
	if e.warning <= 0:
		if e.attack <= 0 and inside and e.screen_time >= 3.0:
			e.aim = snip_target
			e.sniper_chain = 0
			e.warning = 1.0 if bool(e.get("infected",false)) else SNIPER_WARNING
			e.attack = INF if bool(e.get("infected",false)) else SNIPER_PERIOD
			s.event.emit("warning_sniper")
	if e.warning > 0:
		var warning_dt := raw_dt*maxf(0.3,1.0-s.stat("slow"))
		e.warning = maxf(0,float(e.warning)-warning_dt)
		if e.warning > SNIPER_LOCK: e.aim = snip_target
		if e.warning == 0:
			fire_sniper(s,e)
			if bool(e.get("infected",false)):
				e.sniper_chain = int(e.get("sniper_chain",0))+1
				if int(e.sniper_chain) < 4:
					e.aim = snip_target
					e.warning = [0.8,0.5,0.3][int(e.sniper_chain)-1]
					s.event.emit("warning_sniper")
				else:
					e.attack = SNIPER_PERIOD

static func fire_sniper(s: RefCounted, e: Dictionary) -> void:
	if s.hostile.size() >= 240: return
	var speed: float = SNIPER_BASE_SPEED*(1.0+minf(1.0,s.elapsed/600.0))*0.30*float(Difficulty.kind_value(s, "sniper_speed"))
	s.hostile.append({"pos":Muzzle.origin(22,e.pos,float(e.radius),e.aim),"velocity":e.pos.direction_to(e.aim)*speed,
		"damage":SNIPER_DAMAGE*s.threat(0.12)*s.Synergy.enemy_damage_factor(s,e),"radius":3.0,"source":22,"age":0.0,"lethal":false,"boundless":bool(e.get("infected",false)),"owner":int(e.id)})
	s.event.emit("sniper")

static func _feed_lens(lens: Dictionary, count: int = 1) -> void:
	var absorbed := mini(1000, int(lens.get("lens_absorbed", 0)) + count)
	lens.lens_absorbed = absorbed
	# One swallowed object adds 0.1% size, capped at +100%. Every +1% size adds +0.5% max HP.
	var growth := minf(1.0, float(absorbed) * 0.001)
	var old_max := float(lens.max_hp)
	var base_radius := float(lens.get("lens_base_radius", lens.radius))
	var base_hp := float(lens.get("lens_base_hp", lens.max_hp))
	lens.radius = base_radius * (1.0 + growth)
	lens.max_hp = base_hp * (1.0 + growth * 0.5)
	lens.hp = minf(float(lens.max_hp), float(lens.hp) + maxf(0.0, float(lens.max_hp) - old_max))

static func step_support(s: RefCounted, dt: float) -> void:
	var living: Array[Dictionary] = []
	for enemy: Dictionary in s.enemies:
		if enemy.hp > 0:
			living.append(enemy)
			var shields: Array = enemy.get("ally_shields",[])
			for shield: Dictionary in shields.duplicate():
				shield.life = float(shield.life)-dt
				if shield.life <= 0 or not bool(shield.get("active",true)): shields.erase(shield)
			enemy.ally_shields = shields
	for amplifier: Dictionary in living:
		if int(amplifier.kind) != 10: continue
		var period := buff_period(amplifier)
		amplifier.buff_timer = float(amplifier.get("buff_timer",period))-dt
		if amplifier.buff_timer > 0: continue
		amplifier.buff_timer = float(amplifier.buff_timer)+period
		for target: Dictionary in living:
			if int(target.kind) in [10,13,14,26]: continue
			if not bool(amplifier.get("infected",false)) and amplifier.pos.distance_to(target.pos) > BUFF_RADIUS: continue
			if int(target.get("buff_stacks",0)) > 0: continue
			target.buff_stacks = 1
			var extra: float = float(target.max_hp)*BUFF_HP
			target.max_hp = float(target.max_hp)+extra
			target.hp = float(target.hp)+extra
			target.speed = float(target.speed)*(1.0+BUFF_SPEED)
			target.speed_factor = float(target.get("speed_factor",1.0))*(1.0+BUFF_SPEED)
			s.effect.emit("enemy_buff",target.pos,amplifier.pos,float(target.radius)+12.0)
		# The infected one reaches the whole screen every second: its field is drawn over everything instead of a burst each time.
		if not bool(amplifier.get("infected",false)):
			s.effect.emit("buff_cast",amplifier.pos,Vector2.ZERO,BUFF_RADIUS)
			s.event.emit("shield_cast")
	for lens: Dictionary in living:
		if int(lens.kind) != 15 or float(s.ult_freeze) > 0.0: continue # 절대영도: the lens stands still too
		if s.Hack.is_hacked(lens):
			# Hacked (P1-10): it pulls and crushes the enemies instead (Hack._ally_lens); it leaves the ship, its shots and the
			# experience alone. The disc still turns with how much it is feeding.
			lens.spin = float(lens.get("spin", 0.0)) + dt * (1.6 + 1.4 * float(lens.get("feeding", 0.0)))
			continue
		lens.lens_sound_timer = maxf(0,float(lens.get("lens_sound_timer",0))-dt)
		var pulled := false
		var growth_scale := float(lens.radius) / maxf(1.0, float(lens.get("lens_base_radius", lens.radius)))
		var absorb_radius := LENS_RADIUS * growth_scale
		# Both versions swallow experience. Only the infected lens bends player shots;
		# those shots remain alive, collide normally and deal their full damage.
		for gem: Dictionary in s.gems.duplicate():
			if Vector2(lens.pos).distance_to(Vector2(gem.pos)) > absorb_radius: continue
			lens.lens_absorbed_xp = float(lens.get("lens_absorbed_xp", 0.0)) + float(gem.get("value", 0.0))
			s.gems.erase(gem)
			_feed_lens(lens)
			pulled = true
		if bool(lens.get("infected", false)):
			for bullet: Dictionary in s.bullets:
				var offset: Vector2 = Vector2(lens.pos) - Vector2(bullet.pos)
				if offset.length() > absorb_radius or offset.length_squared() <= 0.0001: continue
				var velocity: Vector2 = Vector2(bullet.get("velocity", Vector2.ZERO))
				var speed := maxf(1.0, velocity.length())
				var pull := clampf(dt * lerpf(2.5, 7.0, 1.0 - offset.length() / absorb_radius), 0.0, 0.55)
				bullet.velocity = velocity.lerp(offset.normalized() * speed, pull)
				pulled = true
		# Only the infected lens consumes hostile shots, healing for 1000% of their damage.
		# This check runs before projectile movement, so very fast sniper shots can still cross the field between checks.
		if bool(lens.get("infected", false)):
			for bullet: Dictionary in s.hostile.duplicate():
				if Vector2(lens.pos).distance_to(Vector2(bullet.pos)) > absorb_radius: continue
				lens.hp = minf(float(lens.max_hp), float(lens.hp) + float(bullet.get("damage", 0.0)) * 10.0)
				s.hostile.erase(bullet)
				_feed_lens(lens)
				pulled = true
		# A noticeable nuisance, but weaker than normal movement so the player can always escape.
		var lens_pull_mult: float = float(Difficulty.kind_value(s, "lens_pull"))
		if not s.pilot0_downed:
			var player_offset: Vector2 = Vector2(lens.pos) - Vector2(s.player)
			if player_offset.length() > 1.0 and player_offset.length() < absorb_radius * 1.25:
				var pull_ratio := 1.0 - player_offset.length() / (absorb_radius * 1.25)
				s.player_knock += player_offset.normalized() * (170.0 + 230.0 * pull_ratio) * lens_pull_mult * dt
				pulled = true
		if s.is_multi_pilot():
			for wi in range(1, s.pilots.size()):
				var wp: RefCounted = s.pilots[wi]
				if not bool(wp.is_alive()): continue
				var w_off: Vector2 = Vector2(lens.pos) - Vector2(wp.pos)
				if w_off.length() > 1.0 and w_off.length() < absorb_radius * 1.25:
					var wr := 1.0 - w_off.length() / (absorb_radius * 1.25)
					wp.player_knock = Vector2(wp.player_knock) + w_off.normalized() * (170.0 + 230.0 * wr) * lens_pull_mult * dt
					pulled = true
		# Feeding (user request 2026-10-21): rises fast while shots are being pulled in, falls slowly; the
		# drawing turns the disc faster and brighter with it. `spin` is the disc's accumulated turn.
		lens.feeding = minf(1.0, float(lens.get("feeding", 0.0)) + dt * 1.2) if pulled else maxf(0.0, float(lens.get("feeding", 0.0)) - dt * 0.6)
		lens.spin = float(lens.get("spin", 0.0)) + dt * (1.6 + 1.4 * float(lens.feeding)) # a calm speed-up (user request 2026-10-22)
		if pulled and lens.lens_sound_timer <= 0:
			lens.lens_sound_timer = 1.25
			s.event.emit("gravity_pull")
	for orbit: Dictionary in living:
		if int(orbit.kind) != 23: continue
		orbit.support_timer = float(orbit.get("support_timer",SHIELD_PERIOD))-dt
		if orbit.support_timer > 0: continue
		orbit.support_timer = float(orbit.support_timer)+SHIELD_PERIOD
		# P1-10: a hacked 방패 shields only the hacked meteors round it, an unhacked one never shields a hacked meteor.
		var hacked_side: bool = s.Hack.is_hacked(orbit)
		for target: Dictionary in living:
			if target == orbit or orbit.pos.distance_to(target.pos) > SHIELD_RADIUS: continue
			if s.Hack.is_hacked(target) != hacked_side: continue
			target.ally_shields = [{"life":4.0,"active":true}]
		s.effect.emit("shield_cast",orbit.pos,Vector2.ZERO,SHIELD_RADIUS)
		s.event.emit("shield_cast")

static func step_prism_enemy(s: RefCounted, e: Dictionary, dt: float, raw_dt: float) -> void:
	e.attack = float(e.attack)-dt
	e.prism_age = float(e.get("prism_age",0))+raw_dt
	var inside: bool = fully_inside(e)
	e.screen_time = float(e.get("screen_time",0))+dt if inside else 0.0
	drift(e,e.pos.direction_to(s.nearest_pilot_pos(Vector2(e.pos)))*float(e.speed)*0.7,dt)
	if not bool(e.get("prism_first", false)) and inside and e.screen_time >= 0.5:
		emit_prism(s,e)
		e.prism_first = true
		e.attack = 10.0
	elif bool(e.get("prism_first", false)) and e.attack <= 0 and inside:
		emit_prism(s,e)
		e.attack = 10.0

static func prism_angle(age: float) -> float:
	return deg_to_rad(42*age+2.5*age*age)

static func prism_line(owner: Dictionary, edge: Dictionary) -> Array[Vector2]:
	var angle := prism_angle(float(owner.get("prism_age",owner.age)))+int(edge.side)*TAU/6.0
	# The source angle lives in y-up space; negate it so the hexagon turns the same way on screen.
	return [owner.pos+Vector2.from_angle(-angle)*float(edge.radius),owner.pos+Vector2.from_angle(-(angle+TAU/6.0))*float(edge.radius)]

static func emit_prism(s: RefCounted, e: Dictionary, ally: Dictionary = {}) -> void:
	var owned := 0
	for edge: Dictionary in s.prism_waves:
		if int(edge.owner) == int(e.id): owned += 1
	if not ally.is_empty():
		# A hacked 프리즘 (Hack._ally_prism, P1-10): Hack.PRISM_TIERS violet rings sharing one volley; they cut enemies, not the
		# ship, and the ship's shots pass through them.
		if owned >= 18 or s.prism_waves.size() >= 216: return
		for tier in s.Hack.PRISM_TIERS:
			for side in 6:
				var ally_edge := {"owner":int(e.id),"tier":tier,"side":side,"radius":float(e.radius)*(0.5+0.25*float(tier)),"hp":1.0,"age":0.0,
					"infected":false,"ally":true,"volley":ally}
				var ally_line := prism_line(e,ally_edge)
				ally_edge.a = ally_line[0]; ally_edge.b = ally_line[1]; ally_edge.old_a = ally_line[0]; ally_edge.old_b = ally_line[1]
				s.prism_waves.append(ally_edge)
		s.event.emit("wave")
		return
	var infected := bool(e.get("infected", false))
	# 어려움 / 불가능 (P4-01): it builds up to one / two more rings than the three on 보통.
	var ring_cap: int = 3 + int(Difficulty.kind_value(s, "prism_rings"))
	if owned >= (60 if infected else 6 * ring_cap) or s.prism_waves.size() >= 216: return
	e.prism_casts = int(e.get("prism_casts", 0)) + 1
	var ring_count := 5 if infected else mini(ring_cap, int(e.prism_casts))
	for tier in ring_count:
		var hp: float = (2.0 + float(tier) * 1.25)*maxf(1,float(e.max_hp)/100.0)
		for side in 6:
			var edge := {"owner":int(e.id),"tier":tier,"side":side,"radius":float(e.radius)*(0.5+0.25*float(tier)),"hp":hp,"age":0.0,"infected":infected}
			var line := prism_line(e,edge)
			edge.a = line[0]; edge.b = line[1]; edge.old_a = line[0]; edge.old_b = line[1]
			s.prism_waves.append(edge)
	s.event.emit("wave")

static func step_prisms(s: RefCounted, dt: float) -> void:
	var owners := {}
	for enemy: Dictionary in s.enemies:
		if int(enemy.kind) == 17 and enemy.hp > 0: owners[int(enemy.id)] = enemy
	for edge: Dictionary in s.prism_waves.duplicate():
		var infected := bool(edge.get("infected", false))
		var lifetime := PRISM_LIFETIME * (2.0 if infected else 1.0)
		if edge.hp <= 0 or edge.age >= lifetime or not owners.has(int(edge.owner)):
			s.prism_waves.erase(edge)
			continue
		# Hacked (2026-12-12 user: "프리즘은 적만 공격"): the hostile rings it cast before go at once; only its violet rings cut.
		if not bool(edge.get("ally", false)) and s.Hack.is_hacked(owners[int(edge.owner)]):
			s.prism_waves.erase(edge)
			continue
		edge.age = float(edge.age)+dt
		# Fast at first, slowing down: 2.6x the old speed at the start, decaying.
		var tier_speed := 19.5 * (1.0 + 0.5 * float(edge.tier))
		edge.radius = float(edge.radius)+tier_speed*2.6*exp(-0.35*float(edge.age))*dt*(0.5 if infected else 1.0)
		var max_range := PRISM_RANGE * (1.3 if infected else 1.0)
		if float(edge.radius) > max_range:
			s.prism_waves.erase(edge)
			continue
		edge.old_a = edge.a; edge.old_b = edge.b
		var line := prism_line(owners[int(edge.owner)],edge)
		edge.a = line[0]; edge.b = line[1]
		if bool(edge.get("ally", false)):
			for enemy: Dictionary in s.enemies.duplicate():
				if enemy.hp <= 0 or int(enemy.id) == int(edge.owner) or s.Hack.is_hacked(enemy) or bool(enemy.get("untargetable", false)): continue
				if (edge.volley as Dictionary).ids.has(int(enemy.id)): continue
				if Geometry2D.get_closest_point_to_segment(enemy.pos,edge.a,edge.b).distance_to(enemy.pos) <= float(enemy.radius)+4.0+int(edge.tier):
					s.Hack.strike(s, edge.volley, enemy)
			continue
		s.hurt_pilots_on_segment_exact(edge.a, edge.b, 11.5 + float(int(edge.tier)), 7.0 * s.threat(0.12) * (1.0 + float(int(edge.tier)) * 0.3))

static func intercept_prism(s: RefCounted, bullet: Dictionary, previous: Vector2) -> bool:
	for edge: Dictionary in s.prism_waves:
		if edge.hp <= 0 or bool(edge.get("ally", false)): continue
		var radius: float = float(bullet.get("radius",4))+3+int(edge.tier)
		if segments_near(previous,bullet.pos,edge.a,edge.b,radius) or segments_near(previous,bullet.pos,edge.old_a,edge.old_b,radius) or segments_near(previous,bullet.pos,edge.old_a,edge.a,radius) or segments_near(previous,bullet.pos,edge.old_b,edge.b,radius):
			var dealt := minf(float(edge.hp),float(bullet.damage))
			edge.hp = 0.0
			s.total_damage += dealt
			s.feedback.emit("hit_enemy",(edge.a+edge.b)*0.5)
			# A piercing shot breaks the ring and flies on, using one pierce per ring (user request 2026-10-24).
			if int(bullet.get("prism_passes", 0)) < int(bullet.get("pierce", 0)):
				bullet.prism_passes = int(bullet.get("prism_passes", 0)) + 1
				continue
			return true
	return false

## A hacked 프리즘's violet rings break on the enemies' attacks (2026-12-12 user: "적 탄환에 프리즘 부숴지는 거"), as its hostile
## rings break on the ship's shots: a hostile shot that crosses one breaks it and stops there; a hostile laser beam or shockwave
## ring breaks every one it crosses and goes on. These read the ally edges once (ally_prism_edges) so a tick without a hacked
## prism costs nothing.
static func ally_prism_edges(s: RefCounted) -> Array:
	var found: Array = []
	for edge: Dictionary in s.prism_waves:
		if bool(edge.get("ally", false)) and float(edge.hp) > 0.0: found.append(edge)
	return found

static func _break_ally_edge(s: RefCounted, edge: Dictionary) -> void:
	edge.hp = 0.0
	s.effect.emit("hack_fizzle", (Vector2(edge.a) + Vector2(edge.b)) * 0.5, Vector2.ZERO, 14.0)

## A hostile shot from `previous` to its position: true when it broke an ally ring (the caller removes the shot).
static func shot_breaks_ally_prism(s: RefCounted, bullet: Dictionary, previous: Vector2, edges: Array) -> bool:
	var at: Vector2 = bullet.pos
	var radius: float = float(bullet.get("radius", 4))
	var travel: float = previous.distance_to(at)
	for edge: Dictionary in edges:
		if float(edge.hp) <= 0.0: continue
		var a: Vector2 = edge.a
		var b: Vector2 = edge.b
		# Cheap reject: the shot is nowhere near this side's span.
		if at.distance_to((a + b) * 0.5) > a.distance_to(b) * 0.5 + a.distance_to(edge.old_a) + travel + radius + 8.0: continue
		var reach: float = radius + 3.0 + int(edge.tier)
		if segments_near(previous, at, a, b, reach) or segments_near(previous, at, edge.old_a, edge.old_b, reach):
			_break_ally_edge(s, edge)
			return true
	return false

## A hostile beam from `from` along `direction` (half width `half_width`) breaks every ally ring side it crosses.
static func beam_breaks_ally_prism(s: RefCounted, from: Vector2, direction: Vector2, half_width: float) -> void:
	if s.prism_waves.is_empty(): return
	var to: Vector2 = from + direction * 3000.0
	for edge: Dictionary in ally_prism_edges(s):
		if segments_near(from, to, edge.a, edge.b, half_width + 3.0 + int(edge.tier)): _break_ally_edge(s, edge)

## A hostile shockwave ring whose front went from `inner` to `outer` round `centre` breaks every ally ring side it passed.
static func ring_breaks_ally_prism(s: RefCounted, centre: Vector2, inner: float, outer: float, edges: Array) -> void:
	for edge: Dictionary in edges:
		if float(edge.hp) <= 0.0: continue
		var near: float = Geometry2D.get_closest_point_to_segment(centre, edge.a, edge.b).distance_to(centre)
		var far: float = maxf(centre.distance_to(edge.a), centre.distance_to(edge.b))
		if near <= outer + 6.0 and far >= inner - 6.0: _break_ally_edge(s, edge)

## The crystal shards that circle the 성간 파쇄자 (always 3 since 2026-10-16). They stop every shot and never break
## (user request 2026-10-16). The drawing in neon_kinds `_crusher` uses the same numbers: orbit = radius x 1.18 x 0.92 x 1.85.
static func boss_shards(e: Dictionary, elapsed: float) -> Array[Vector2]:
	var result: Array[Vector2] = []
	if int(e.kind) != 13 or e.hp <= 0: return result
	elapsed = float(e.get("age", 0.0))
	var count := 3
	var orbit := float(e.radius) * 2.008
	for i in count: result.append(e.pos + Vector2.from_angle(elapsed * 0.75 + float(i) * TAU / float(count)) * orbit)
	return result

static func boss_shard_radius(e: Dictionary) -> float:
	return float(e.radius) * 0.40

static func satellite_position(e: Dictionary, index: int) -> Vector3:
	var satellites: Array = e.get("satellites",[])
	var infected_orbit := bool(e.get("infected", false)) and satellites.size() >= 9
	var layer := index / 3 if infected_orbit else 0
	var slot := index % 3 if infected_orbit else index
	# Three plates per ring; a plain shield with more of them (어려움 / 불가능, P4-01) spaces them evenly.
	var per_ring := 3 if infected_orbit else maxi(3, satellites.size())
	# Each outer ring is rotated into the gaps of the previous ring.
	var angle := float(e.age) * 1.8 + slot * TAU / float(per_ring) + (float(layer) * PI / 3.0 if infected_orbit else 0.0)
	var distance := float(e.radius) + 18.0 + (float(layer) * (plate_half_width(e) * 2.0 + 8.0) if infected_orbit else 0.0)
	# Negated: the source orbits counter-clockwise in y-up space.
	var position: Vector2 = e.pos+Vector2.from_angle(-angle)*distance
	return Vector3(position.x,position.y,float(e.radius)*0.28)

static func intercept_satellite(s: RefCounted, bullet: Dictionary, previous: Vector2) -> bool:
	var contact := first_satellite_contact(s,bullet,previous)
	if contact.is_empty(): return false
	hit_satellite(s,bullet,contact)
	return true

static func first_satellite_contact(s: RefCounted, bullet: Dictionary, previous: Vector2) -> Dictionary:
	var result: Dictionary = {}
	var first := INF
	for enemy: Dictionary in s.enemies:
		if int(enemy.kind) != 23 or enemy.hp <= 0: continue
		if bullet.get("hit",{}).has(enemy.id): continue
		var satellites: Array = enemy.get("satellites",[])
		for index in satellites.size():
			if float(satellites[index]) <= 0: continue
			var contact := plate_contact(enemy,index,previous,bullet.pos,float(bullet.get("radius",4)))
			if contact < first:
				first = contact
				result = {"contact":contact,"enemy":enemy,"index":index,"center":previous.lerp(bullet.pos,contact)}
	return result

static func hit_satellite(s: RefCounted, bullet: Dictionary, contact: Dictionary) -> void:
	var satellites: Array = contact.enemy.satellites
	var index := int(contact.index)
	# Ordinary plates break at once; infected plates crack once and break on the second impact.
	satellites[index] = maxf(0.0, float(satellites[index]) - (1.0 if bool(contact.enemy.get("infected", false)) else float(satellites[index])))
	var plate := satellite_position(contact.enemy,int(contact.index))
	s.effect.emit("satellite_break" if float(satellites[index]) <= 0.0 else "shield_hit",Vector2(plate.x,plate.y),Vector2.ZERO,float(contact.enemy.radius))
	s.feedback.emit("hit_enemy",contact.center)

static func player_hits_satellite(e: Dictionary, player: Vector2, player_radius: float = 8.5) -> bool:
	if int(e.kind) != 23 or e.hp <= 0: return false
	var satellites: Array = e.get("satellites",[])
	for index in satellites.size():
		if float(satellites[index]) <= 0: continue
		if in_plate(e,index,player,player_radius): return true
	return false

## How much of the orbit one plate covers: 100 degrees, narrower when more than three plates share a ring (어려움 / 불가능,
## P4-01) so they never overlap -- more plates to break, about the same cover.
static func shield_arc(e: Dictionary) -> float:
	var satellites: Array = e.get("satellites", [])
	var per_ring := 3 if bool(e.get("infected", false)) and satellites.size() >= 9 else maxi(3, satellites.size())
	return minf(SHIELD_ARC, TAU / float(per_ring) * 0.85)

## Half the thickness of a shield plate.
static func plate_half_width(e: Dictionary) -> float:
	return maxf(4.0,float(e.radius)*0.18)

## Whether `point` (with `margin`) touches the `index`-th shield plate.
static func in_plate(e: Dictionary, index: int, point: Vector2, margin: float) -> bool:
	var sat := satellite_position(e,index)
	var middle: Vector2 = Vector2(sat.x,sat.y)-e.pos
	var offset: Vector2 = point-e.pos
	if absf(offset.length()-middle.length()) > plate_half_width(e)+margin: return false
	var reach := shield_arc(e)*0.5+margin/maxf(1.0,middle.length())
	return absf(middle.angle_to(offset)) <= reach

## First fraction (0..1) of the segment a->b that touches the plate, INF if none. Sampled finely
## enough that a bullet cannot pass through a plate in one step.
static func plate_contact(e: Dictionary, index: int, a: Vector2, b: Vector2, margin: float) -> float:
	var steps := maxi(1,ceili(a.distance_to(b)/maxf(2.0,plate_half_width(e))))
	for i in steps+1:
		var t := float(i)/float(steps)
		if in_plate(e,index,a.lerp(b,t),margin): return t
	return INF

## Attacks start only once the whole body is on screen (2026-12-11 user: meteors hit from outside the map -- the check used the
## centre alone, so a large meteor fired while mostly off screen). The top 78 px are the HUD.
static func fully_inside(e: Dictionary) -> bool:
	var r: float = float(e.get("radius", 0.0))
	return e.pos.x - r > 0.0 and e.pos.x + r < 1280.0 and e.pos.y - r > 78.0 and e.pos.y + r < 720.0

static func segments_near(a: Vector2, b: Vector2, c: Vector2, d: Vector2, radius: float) -> bool:
	if Geometry2D.segment_intersects_segment(a,b,c,d) != null: return true
	var first := minf(Geometry2D.get_closest_point_to_segment(a,c,d).distance_to(a),Geometry2D.get_closest_point_to_segment(b,c,d).distance_to(b))
	var second := minf(Geometry2D.get_closest_point_to_segment(c,a,b).distance_to(c),Geometry2D.get_closest_point_to_segment(d,a,b).distance_to(d))
	return minf(first,second) <= radius

## A 차원 추격자 on its warned line (the warning or the dash): nothing may move it off that line or cut its warning short --
## shockwaves, knockback and seals keep away (MASTER_PLAN_V2 P1-04; 2026-12-11 user: it turned mid-dash onto a ship that was not
## on its path).
static func rush_locked(e: Dictionary) -> bool:
	return int(e.get("kind", -1)) == 26 and String(e.get("rush_stage", "")) in ["warning", "dash"]

static func prepare_rush(s: RefCounted, e: Dictionary) -> void:
	var direction := Vector2.from_angle(s.rng.randf()*TAU)
	var target_at: Vector2 = s.nearest_pilot_pos(Vector2(640.0, 360.0))
	var distances: Array[float] = []
	if direction.x > 0: distances.append((target_at.x+float(e.radius)+20)/direction.x)
	elif direction.x < 0: distances.append((1280+float(e.radius)+20-target_at.x)/-direction.x)
	if direction.y > 0: distances.append((target_at.y+float(e.radius)+20)/direction.y)
	elif direction.y < 0: distances.append((720+float(e.radius)+20-target_at.y)/-direction.y)
	var distance: float = distances.min()
	e.rush_entry = target_at-direction*distance
	e.rush_trail = []
	e.pos = e.rush_entry-direction*1280*0.65
	e.rush_stage = "approach"; e.warning = 0.0; e.dash = 0.0
	e.aim = target_at
	e.velocity = direction*RUSH_SPEED

## Where the cutter has been in the last moments, for the ribbon it leaves (neon_kinds `_rush_trail`).
static func push_rush_trail(s: RefCounted, e: Dictionary) -> void:
	var trail: Array = e.get("rush_trail", [])
	if trail.is_empty() or Vector2(trail[trail.size()-1][0]).distance_squared_to(e.pos) > 4.0:
		trail.append([Vector2(e.pos),float(s.elapsed)])
	while trail.size() > 60 or (trail.size() > 1 and float(s.elapsed)-float(trail[0][1]) > 0.7): trail.pop_front()
	e.rush_trail = trail

static func step_rush(s: RefCounted, e: Dictionary, dt: float) -> void:
	if not e.has("rush_entry"): prepare_rush(s,e)
	push_rush_trail(s,e)
	if e.rush_stage == "approach":
		var distance: float = e.pos.distance_to(e.rush_entry)
		if distance <= RUSH_SPEED*dt:
			var rush_target: Vector2 = s.nearest_pilot_pos(Vector2(e.rush_entry))
			e.pos = e.rush_entry; e.aim = rush_target
			e.velocity = e.pos.direction_to(rush_target)*RUSH_SPEED
			e.warning = maxf(0.75, RUSH_WARNING * float(Difficulty.kind_value(s, "rush_warn"))); e.rush_stage = "warning"
		else: e.pos = e.pos.move_toward(e.rush_entry,RUSH_SPEED*dt)
		return
	if e.rush_stage == "warning":
		# The dash goes down the warned line, whatever nudged the cutter meanwhile (2026-12-11).
		e.velocity = Vector2(e.pos).direction_to(e.aim) * RUSH_SPEED if Vector2(e.pos).distance_to(e.aim) > 1.0 else Vector2(e.velocity)
		e.warning = maxf(0,float(e.warning)-dt)
		if e.warning == 0:
			e.rush_stage = "dash"; e.dash = 1.0; s.event.emit("rush")
		return
	if e.rush_stage == "chase":
		e.rush_timer = maxf(0,float(e.rush_timer)-dt)
		if e.rush_timer == 0:
			e.velocity = Vector2(640,360).direction_to(e.pos)*RUSH_SPEED
			e.rush_stage = "exit"
		else:
			# It waits off screen for its next run; it used to drift toward the ship here and could touch it unwarned (2026-12-11).
			e.velocity = Vector2.ZERO
		return
	var old: Vector2 = e.pos
	e.pos += e.velocity*dt
	if e.rush_stage == "exit":
		if e.pos.x < -float(e.radius)-120 or e.pos.x > 1280+float(e.radius)+120 or e.pos.y < -float(e.radius)-120 or e.pos.y > 720+float(e.radius)+120: prepare_rush(s,e)
		return
	s.last_attacker_id = int(e.id)
	s.hurt_pilots_on_segment(old, e.pos, float(e.radius), 75.0 * s.threat(0.12), true) # 절단자: kills through a shield; only invincibility stops it
	s.last_attacker_id = 0
	if e.pos.x < -float(e.radius)-50 or e.pos.x > 1280+float(e.radius)+50 or e.pos.y < -float(e.radius)-50 or e.pos.y > 720+float(e.radius)+50:
		e.rush_stage = "chase"; e.rush_timer = RUSH_COOLDOWN * float(Difficulty.kind_value(s, "rush_rest")); e.dash = 0.0; e.velocity = Vector2.ZERO

static func hatch(s: RefCounted, e: Dictionary, offsets: Array) -> void:
	# User rule (2026-10-12): hatchlings are short-lived minions outside the ordinary ceiling.
	if s.BossFlow.fighting(s): return
	for offset: float in offsets:
		if not s.has_minion_slot(): return # at most MINION_CAP minions at once (2026-10-23)
		var child: Dictionary = s.spawn_enemy(e.pos+Vector2(offset*float(e.radius),0),1)
		child.hatchling = true

## Where the hatching meteor's `index`-th circling small meteor is now (they turn with age).
static func hatch_orbit_position(e: Dictionary, index: int) -> Vector2:
	return e.pos+Vector2.from_angle(float(e.age)*0.9+index*TAU/float(hatch_total(e)))*float(e.radius)*2.0

static func hatch_at(s: RefCounted, e: Dictionary, position: Vector2) -> void:
	if s.BossFlow.fighting(s) or not s.has_minion_slot(): return
	var child: Dictionary = s.spawn_enemy(position,1)
	child.hatchling = true

## The 소환 focus: when the satellites run out (`key` counts them used, or left with `used_counts` false) it holds still and takes
## one back every `gain` s until `total` are back. Returns true while focusing (the caller then does nothing else).
static func _hatcher_focus(s: RefCounted, e: Dictionary, dt: float, total: int, gain: float, key: String, used_counts: bool) -> bool:
	var left: int = total - int(e.get(key, 0)) if used_counts else int(e.get(key, 0))
	if not bool(e.get("focusing", false)):
		if left > 0: return false
		e.focusing = true
		e.focus_clock = 0.0
		s.event.emit("warning_general")
	drift(e, Vector2.ZERO, dt, 4.0)
	e.focus_clock = float(e.focus_clock) + dt
	while float(e.focus_clock) >= gain and left < total:
		e.focus_clock = float(e.focus_clock) - gain
		left += 1
		e[key] = total - left if used_counts else left
		e.focus_flash = 1.0
		s.feedback.emit("hatch", e.pos)
	e.focus_flash = maxf(0.0, float(e.get("focus_flash", 0.0)) - dt * 4.0)
	if left >= total:
		e.focusing = false
		e.attack = maxf(float(e.attack), 0.4) # a breath before the first summon again
	return bool(e.focusing)

static func step_infected_hatcher(s: RefCounted, e: Dictionary, dt: float) -> void:
	if _hatcher_focus(s, e, dt, INFECTED_HATCH_TOTAL, INFECTED_FOCUS_GAIN, "infected_hatch_charges", false): return
	var ih_target: Vector2 = s.nearest_pilot_pos(Vector2(e.pos))
	var distance: float = e.pos.distance_to(ih_target)
	var direction: Vector2 = Vector2(e.pos).direction_to(ih_target)
	var spacing := 1.0 if distance > 470.0 else (-0.8 if distance < 330.0 else 0.0)
	drift(e,direction*float(e.speed)*spacing,dt,2.0)
	if int(e.get("infected_hatch_charges",0)) <= 0: return # the focus above takes them back
	if e.attack > 0.0: return
	if not s.has_minion_slot():
		e.attack = 0.2
		return
	var child: Dictionary = s.spawn_enemy(e.pos,1)
	child.hatchling = true
	child.minion_lifetime = 5.0
	child.max_hp = INFECTED_HATCH_BASE_HP*s.threat(0.18)
	child.hp = child.max_hp
	child.speed = float(child.speed)*1.5
	e.infected_hatch_charges = int(e.infected_hatch_charges)-1
	e.attack = INFECTED_HATCH_INTERVAL
	s.feedback.emit("hatch",e.pos)
	s.event.emit("hatch")

static func emit_comet_trail(s: RefCounted, e: Dictionary) -> void:
	if not bool(e.trail_started):
		e.trail_started = true
		e.trail_pos = e.pos
		if s.trails.size() < TRAIL_CAP:
			s.trails.append({"pos":e.pos,"radius":float(e.radius),"life":COMET_TRAIL_LIFE,"owner":int(e.id),"infected":bool(e.get("infected", false))})
	var spacing := maxf(16,float(e.radius)*1.35)
	var travel: float = e.trail_pos.distance_to(e.pos)
	while travel >= spacing and s.trails.size() < TRAIL_CAP:
		e.trail_pos = e.trail_pos.move_toward(e.pos,spacing)
		s.trails.append({"pos":e.trail_pos,"radius":float(e.radius),"life":COMET_TRAIL_LIFE,"owner":int(e.id),"infected":bool(e.get("infected", false))})
		travel = e.trail_pos.distance_to(e.pos)

## Where plate `index` of the observer lies now: [centre angle, half angle]. The same numbers as the drawing in neon_kinds `_observer`.
static func eye_plate_arc(elapsed: float, index: int) -> Array:
	var a0 := float(index) * TAU / 8.0 - PI * 0.5 + 0.06 - elapsed * 0.18
	var a1 := a0 + TAU / 8.0 - 0.12
	return [(a0 + a1) * 0.5, (a1 - a0) * 0.5]

## The radii the plates occupy, from the boss's centre.
static func eye_plate_radii(e: Dictionary) -> Vector2:
	var body := float(e.radius) * 1.18 * 0.70
	return Vector2(body * 1.26, body * 1.64)

## First point (as a fraction of the segment a -> b) where a shot passes through a living plate of the observer, or INF; with the plate's index.
static func eye_plate_contact(s: RefCounted, e: Dictionary, a: Vector2, b: Vector2, margin: float) -> Array:
	var plates: Array = e.get("plates", [])
	if int(e.kind) != 14 or e.hp <= 0 or plates.is_empty(): return [INF, -1]
	var radii := eye_plate_radii(e)
	var steps := maxi(4, int(a.distance_to(b) / 3.0))
	for step in steps + 1:
		var t := float(step) / float(steps)
		var point := a.lerp(b, t)
		var offset: Vector2 = point - e.pos
		var distance := offset.length()
		if distance < radii.x - margin or distance > radii.y + margin: continue
		var angle := offset.angle()
		for index in plates.size():
			if float(plates[index]) <= 0.0: continue
			var arc := eye_plate_arc(float(e.get("age", 0.0)), index)
			if absf(angle_difference(float(arc[0]), angle)) <= float(arc[1]): return [t, index]
	return [INF, -1]

static func hit_eye_plate(s: RefCounted, e: Dictionary, index: int, amount: float, at: Vector2) -> void:
	var plates: Array = e.plates
	plates[index] = maxf(0.0, float(plates[index]) - amount)
	s.total_damage += amount
	s.feedback.emit("hit_enemy", at)
	if float(plates[index]) <= 0.0:
		s.effect.emit("satellite_break", at, Vector2.ZERO, float(e.radius) * 0.4)
		s.shake.emit(3.0, 0.2)

## A comet that dies stops its trail where it died (user request 2026-10-20): one last point at the
## place of death closes the ribbon, nothing is added ahead of it, and the end is drawn with a rounded
## cap (NeonKinds.draw_trails) that fades with the rest of the trail.
static func comet_death(s: RefCounted, e: Dictionary) -> void:
	if int(e.kind) != 20 or not bool(e.get("trail_started", false)): return
	var last: Vector2 = e.get("trail_pos", e.pos)
	if last.distance_to(e.pos) > 2.0 and s.trails.size() < TRAIL_CAP:
		s.trails.append({"pos":e.pos,"radius":float(e.radius),"life":COMET_TRAIL_LIFE,"owner":int(e.id),"end":true,"infected":bool(e.get("infected", false))})
	elif not s.trails.is_empty() and int(s.trails[-1].get("owner", -1)) == int(e.id):
		s.trails[-1].end = true
	e.trail_started = false # nothing may extend it any more
