extends RefCounted
## Phase-three dispatch boundary. Return true only when this module owns movement.
## Future patterns belong in separate handlers; unknown kinds keep their old path.
const Muzzle = preload("res://scripts/combat/muzzle.gd")
## User request 2026-10-15: comet trails last longer (source: 4.095 s) and several comets must all
## keep their trails, so the shared cap is raised (source: 220 points for all of them together).
const MINE_SPIN := 1.3
const COMET_TRAIL_LIFE := 8.0
const TRAIL_CAP := 900
const KINDS := [4, 5, 9, 10, 11, 12, 15, 16, 17, 18, 19, 20, 21, 22, 23, 25, 26]
const DASH_KINDS := [4, 5]
## Half-width a dashing ?뚯쭊 / ?곗뇙 ?뚯쭊 adds to its own radius for contact and for the danger lane
## (was 8.5 for contact and 16 for the lane; user asked 2026-10-15 for the lane to be as wide as the
## meteor itself).
const DASH_MARGIN := 0.0
## Seconds of warning before a 시공 도약 leaps.
const TEMPORAL_WARNING := 1.0
const CONTACT_DAMAGE := {4:34.0, 5:30.0, 9:20.0, 10:16.0, 11:16.0, 12:26.0, 15:18.0, 16:22.0, 17:18.0, 18:26.0, 19:18.0, 20:22.0, 21:20.0, 22:16.0, 23:20.0, 25:24.0, 26:75.0}
const COLORS := {4:Color("ff8f37"), 5:Color("ff5f46"), 9:Color("ff64c0"), 10:Color("b373ff"), 11:Color("ffbd47"), 12:Color("ff5d82"), 15:Color("5ae597"), 16:Color("479fff"), 17:Color("b373ff"), 18:Color("ffbd47"), 19:Color("b373ff"), 20:Color("ffb750"), 21:Color("8be573"), 22:Color("ff5866"), 23:Color("479fff"), 25:Color("84daff"), 26:Color("ff3c3c")}
const EXPLOSION_RADIUS := 150.0
const EXPLOSION_DAMAGE := 28.0
const TEMPORAL_BULLET_COUNT := 10
const SUMMONED_BULLET_COUNT := 5
const TEMPORAL_BULLET_DAMAGE := 10.0
const MINE_RADIUS := 80.0
const MINE_DAMAGE := 28.0
const PULSE_RADIUS := 190.0
const PULSE_DAMAGE := 32.0
const PULSE_BULLET_COUNT := 24
const WAVE_RADIUS := 200.0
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
const SNIPER_LOCK := 0.06
const SNIPER_BASE_SPEED := 7280.0
const BUFF_RADIUS := 180.0
const BUFF_PERIOD := 5.0
const BUFF_SPEED := 0.08
const BUFF_HP := 0.15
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
const PRISM_LIFETIME := 6.5
const RUSH_SPEED := 4200.0
const RUSH_WARNING := 1.35
const RUSH_COOLDOWN := 2.0
## The 종말의 관측자 wears eight plates round its eye; each holds this much and only stops shots that pass through it (user request 2026-10-18).
const EYE_PLATE_HEALTH := 10000.0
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
	if int(e.kind) == 11:
		e.speed = 45.0
		e.speed_factor = 1.0
		e.echo_boost = 0.0
		e.echo_boost_active = false
		return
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
		return
	if int(e.kind) == 17:
		e.prism_age = 0.0
		e.screen_time = 0.0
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
	if int(e.kind) == 12:
		e.attack = 0.0
		e.screen_time = 0.0
		e.warning = 0.0
		e.exploded = false
		return
	if int(e.kind) == 19:
		e.screen_time = 0.0
		e.warning = 0.0
		e.aim = e.pos
		return
	if int(e.kind) == 16:
		e.screen_time = 0.0
		e.warning = 0.0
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

static func duration(kind: int) -> float:
	return (0.336 * 0.7 if kind == 5 else 0.72) * 0.625

static func dash_length(e: Dictionary) -> float:
	return 1560.0 * float(e.speed_factor) * duration(int(e.kind))

static func drift(e: Dictionary, desired: Vector2, dt: float, response: float = 1.5) -> void:
	var decay := exp(-response*dt)
	e.pos += desired*dt+(e.velocity-desired)*(1-decay)/response
	e.velocity = desired+(e.velocity-desired)*decay

static func step(s: RefCounted, e: Dictionary, dt: float, raw_dt: float = -1.0) -> bool:
	if int(e.kind) not in KINDS: return false
	if e.hp <= 0: return true
	if raw_dt < 0: raw_dt = dt
	# dt is already adjusted by global and local slow in RunState; never scale twice.
	if int(e.kind) == 11:
		step_echo(s,e,dt)
		return true
	if int(e.kind) == 12:
		step_explosive(s,e,dt)
		return true
	if int(e.kind) == 9:
		step_laser(s,e,dt,raw_dt)
		return true
	if int(e.kind) == 10:
		drift(e,e.pos.direction_to(s.player)*float(e.speed)*0.7,dt)
		return true
	if int(e.kind) == 15:
		drift(e,e.pos.direction_to(s.player)*float(e.speed)*0.7,dt)
		return true
	if int(e.kind) == 17:
		step_prism_enemy(s,e,dt,raw_dt)
		return true
	if int(e.kind) == 23:
		drift(e,e.pos.direction_to(s.player)*float(e.speed)*0.7,dt)
		return true
	if int(e.kind) == 26:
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
		drift(e,e.pos.direction_to(s.player)*float(e.speed)*0.7,dt,0.85)
		e.rotation += dt*0.3
		emit_comet_trail(s,e)
		return true
	if int(e.kind) == 22:
		step_sniper(s,e,dt,raw_dt)
		return true
	e.attack -= dt
	if int(e.kind) == 21:
		drift(e,e.pos.direction_to(s.player)*float(e.speed)*0.7,dt)
		if e.attack <= 0 and int(e.hatch_count) < HATCH_TOTAL:
			# Drop the next circling small meteor where it is now.
			hatch_at(s,e,hatch_orbit_position(e,int(e.hatch_count)))
			e.hatch_count = int(e.hatch_count)+1
			e.attack = HATCH_INTERVAL
			s.feedback.emit("hatch",e.pos)
			s.event.emit("hatch")
		return true
	var inside: bool = e.pos.x > 0 and e.pos.x < 1280 and e.pos.y > 78 and e.pos.y < 720
	e.screen_time = float(e.screen_time)+dt if inside else 0.0
	if e.dash > 0:
		var travel := minf(dt,float(e.dash))
		e.pos += e.velocity*travel
		e.dash = maxf(0,float(e.dash)-travel)
		if e.dash <= 0.00000001:
			e.dash = 0.0
			e.velocity *= 0.12
			if int(e.kind) == 5:
				e.dash_left = 1
				e.attack = 0.45
			else: e.attack = 0.30 if e.dash_left > 0 else 2.6
		return true
	var lead := 0.45 if int(e.kind) == 5 else (0.30 if e.dash_left > 0 else 0.85)
	if e.warning > 0:
		e.warning = maxf(0,float(e.warning)-dt)
		drift(e,Vector2.ZERO,dt,6.0)
		if e.warning == 0:
			if int(e.kind) == 5: e.dash_left = 1
			else:
				if e.dash_left == 0: e.dash_left = 1
				e.dash_left -= 1
			e.velocity = e.pos.direction_to(e.aim)*1560.0*float(e.speed_factor)
			e.dash = duration(int(e.kind))
			s.event.emit("dash")
	elif e.attack <= lead and inside and e.screen_time >= 0.15:
		e.aim = s.player
		e.warning = lead
		e.velocity = Vector2.ZERO
	else:
		drift(e,e.pos.direction_to(s.player)*float(e.speed)*(0.5 if e.attack > lead else 1.0),dt)
	return true

static func step_explosive(s: RefCounted, e: Dictionary, dt: float) -> void:
	e.attack -= dt
	var inside: bool = e.pos.x > 0 and e.pos.x < 1280 and e.pos.y > 78 and e.pos.y < 720
	e.screen_time = float(e.screen_time)+dt if inside else 0.0
	if e.warning <= 0:
		drift(e,e.pos.direction_to(s.player)*float(e.speed)*0.7,dt)
		if inside and e.screen_time >= 3.0 and e.pos.distance_to(s.player) < EXPLOSION_RADIUS:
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
	if e.pos.distance_to(s.player) < EXPLOSION_RADIUS:
		s.hurt(EXPLOSION_DAMAGE*s.threat(0.12))
	e.exploded = true
	e.hp = 0.0
	s.event.emit("explosion")

static func death_explosion(s: RefCounted, e: Dictionary) -> void:
	if int(e.kind) != 12 or bool(e.get("exploded",false)): return
	s.effect.emit("enemy_explosion",e.pos,Vector2.ZERO,EXPLOSION_RADIUS)
	s.shake.emit(4.0, 0.25)
	if e.pos.distance_to(s.player) < EXPLOSION_RADIUS:
		s.hurt(EXPLOSION_DAMAGE*s.threat(0.12))

static func step_temporal(s: RefCounted, e: Dictionary, dt: float, warning_dt: float = -1.0) -> void:
	if warning_dt < 0: warning_dt = dt
	e.attack -= dt
	var inside: bool = e.pos.x > 0 and e.pos.x < 1280 and e.pos.y > 78 and e.pos.y < 720
	e.screen_time = float(e.screen_time)+dt if inside else 0.0
	# Source Game.tick: the movement code runs every tick; during the warning its target is
	# zero, so the meteor glides to a halt instead of stopping dead.
	drift(e,Vector2.ZERO if e.warning > 0 else e.pos.direction_to(s.player)*float(e.speed)*0.7,dt)
	# User request 2026-10-15: one second after it shows on screen it leaps (the warning is that second);
	# afterwards it leaps again every three seconds.
	if e.warning <= 0 and inside and (not bool(e.get("warped_once", false)) or e.attack <= TEMPORAL_WARNING):
		# Arcade offset (cos age, sin age) in y-up space; clamp x 35..1245, Arcade y 35..620.
		var age := float(e.age)
		e.aim = (s.player+Vector2(cos(age),-sin(age))*150.0).clamp(Vector2(35,100),Vector2(1245,685))
		e.warning = TEMPORAL_WARNING
		e.warped_once = true
	if e.warning > 0:
		e.warning = maxf(0,float(e.warning)-warning_dt)
		if e.warning == 0:
			s.effect.emit("temporal_depart",e.pos,e.aim,45)
			e.pos = e.aim
			e.attack = 3.0
			e.velocity = Vector2.ZERO
			s.effect.emit("temporal_arrive",e.pos,Vector2.ZERO,75)
			fire_temporal_volley(s,e)
			s.event.emit("teleport")

static func fire_temporal_volley(s: RefCounted, e: Dictionary) -> void:
	var speed: float = 330.0*(1.0+minf(1.0,s.elapsed/600.0))*0.30
	var count := SUMMONED_BULLET_COUNT if e.get("summoned",false) else TEMPORAL_BULLET_COUNT
	for i in count:
		if s.hostile.size() >= 240: break
		var angle := i*TAU/count
		s.hostile.append({"pos":e.pos,"velocity":Vector2.from_angle(angle)*speed,
			"damage":TEMPORAL_BULLET_DAMAGE*s.threat(0.12),"radius":7.0,
			"source":19,"age":0.0,"temporal":true,"retarget_at":lerpf(1.0,2.0,float(i)/float(count-1)),
			"target_locked":false,"turn_left":0.0,"target_pos":Vector2.ZERO})
	s.event.emit("enemy_shoot")

static func step_mine_layer(s: RefCounted, e: Dictionary, dt: float) -> void:
	e.attack -= dt
	var inside: bool = e.pos.x > 0 and e.pos.x < 1280 and e.pos.y > 78 and e.pos.y < 720
	e.screen_time = float(e.screen_time)+dt if inside else 0.0
	drift(e,e.pos.direction_to(s.player)*float(e.speed)*0.7,dt)
	# User request 2026-10-15: the mine tumbles as it comes (it had no rotation at all).
	e.rotation = float(e.get("rotation",0.0))+dt*MINE_SPIN
	if e.attack <= 0 and e.warning <= 0 and inside and e.screen_time >= 3.0:
		e.warning = 0.35
		e.attack = 3.0
	if e.warning > 0:
		e.warning = maxf(0,float(e.warning)-dt)
		if e.warning == 0 and s.mine_zones.size() < 24:
			s.mine_zones.append({"pos":e.pos,"age":0.0,"burst":2,"burst_at":0.0,"hits":0,
				"damage":MINE_DAMAGE*s.threat(0.12),"instant":true})
			s.effect.emit("mine_armed",e.pos,Vector2.ZERO,MINE_RADIUS)

static func step_mines(s: RefCounted, dt: float) -> void:
	for zone: Dictionary in s.mine_zones.duplicate():
		zone.age = float(zone.age)+dt
		while int(zone.burst) > 0 and float(zone.age)+0.000001 >= float(zone.burst_at):
			zone.burst = int(zone.burst)-1
			zone.burst_at = float(zone.burst_at)+0.16
			var before: float = s.hp+s.shield
			if zone.pos.distance_to(s.player) <= MINE_RADIUS+8.5:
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
	var inside: bool = e.pos.x > 0 and e.pos.x < 1280 and e.pos.y > 78 and e.pos.y < 720
	e.screen_time = float(e.screen_time)+dt if inside else 0.0
	drift(e,e.pos.direction_to(s.player)*float(e.speed)*0.7,dt)
	# It turns like a solid (user request 2026-10-18).
	e.rotation = float(e.get("rotation",0.0))+dt*0.45
	if e.attack <= 0 and e.warning <= 0 and inside and e.screen_time >= 3.0:
		e.warning = 0.9
		e.attack = 3.4
	if e.warning > 0:
		e.warning = maxf(0,float(e.warning)-warning_dt)
		if e.warning == 0:
			s.effect.emit("pulse_core",e.pos,Vector2.ZERO,PULSE_RADIUS)
			if e.pos.distance_to(s.player) < PULSE_RADIUS:
				s.hurt(PULSE_DAMAGE*s.threat(0.12))
			fire_pulse_volley(s,e)

static func fire_pulse_volley(s: RefCounted, e: Dictionary) -> void:
	var speed: float = 330.0*(1.0+minf(1.0,s.elapsed/600.0))*0.30
	for i in PULSE_BULLET_COUNT:
		if s.hostile.size() >= 240: break
		var angle := i*TAU/PULSE_BULLET_COUNT
		s.hostile.append({"pos":e.pos,"velocity":Vector2.from_angle(angle)*speed,
			"damage":PULSE_DAMAGE*s.threat(0.12),"radius":5.0,
			"source":18,"age":0.0})
	s.event.emit("enemy_shoot")

static func step_shockwave(s: RefCounted, e: Dictionary, dt: float, raw_dt: float = -1.0) -> void:
	if raw_dt < 0: raw_dt = dt
	e.attack -= dt
	var inside: bool = e.pos.x > 0 and e.pos.x < 1280 and e.pos.y > 78 and e.pos.y < 720
	e.screen_time = float(e.screen_time)+dt if inside else 0.0
	drift(e,e.pos.direction_to(s.player)*float(e.speed)*0.7,dt)
	if e.attack <= 0 and e.warning <= 0 and inside and e.screen_time >= 3.0:
		e.warning = 1.0
		e.attack = 4.0
	if e.warning > 0:
		# Source warning uses only the global slow; local freeze fields affect movement/cooldown.
		var warning_dt := raw_dt*maxf(0.3,1.0-s.stat("slow"))
		e.warning = maxf(0,float(e.warning)-warning_dt)
		if e.warning == 0 and s.waves.size() < 24:
			s.waves.append({"pos":e.pos,"radius":float(e.radius),"limit":WAVE_RADIUS,"hit":false})
			s.effect.emit("shockwave",e.pos,Vector2.ZERO,WAVE_RADIUS)
			s.event.emit("wave")

static func step_waves(s: RefCounted, dt: float) -> void:
	var wave_dt := dt*maxf(0.3,1.0-s.stat("slow"))
	for wave: Dictionary in s.waves.duplicate():
		var old_radius: float = float(wave.radius)
		wave.radius = minf(float(wave.limit),old_radius+WAVE_SPEED*wave_dt)
		var distance: float = wave.pos.distance_to(s.player)
		if not bool(wave.hit) and old_radius-8.5-6.0 <= distance and distance <= float(wave.radius)+8.5+6.0:
			s.hurt(WAVE_DAMAGE*s.threat(0.12))
			wave.hit = true
		if float(wave.radius) >= float(wave.limit): s.waves.erase(wave)

static func step_laser(s: RefCounted, e: Dictionary, dt: float, raw_dt: float = -1.0) -> void:
	if raw_dt < 0: raw_dt = dt
	e.attack -= dt
	var inside: bool = e.pos.x > 0 and e.pos.x < 1280 and e.pos.y > 78 and e.pos.y < 720
	e.screen_time = float(e.screen_time)+dt if inside else 0.0
	var global_dt := raw_dt*maxf(0.3,1.0-s.stat("slow"))
	var desired: Vector2 = e.pos.direction_to(s.player)*float(e.speed)*0.7 if e.warning <= 0 and e.laser <= 0 else Vector2.ZERO
	drift(e,desired,dt)
	if e.warning <= 0 and e.laser <= 0:
		if e.attack <= LASER_WARNING and inside and e.screen_time >= 3.0:
			e.aim = s.player
			e.warning = LASER_WARNING
	if e.warning > 0:
		e.warning = maxf(0,float(e.warning)-global_dt)
		if e.warning == 0:
			e.laser = LASER_DURATION
			e.attack = 3.0
			s.event.emit("laser")
	if e.laser > 0:
		e.laser = maxf(0,float(e.laser)-global_dt)
		var direction: Vector2 = e.pos.direction_to(e.aim)
		var offset: Vector2 = s.player-e.pos
		if offset.dot(direction) > 0 and absf(offset.cross(direction)) < 8.5+7.0:
			s.hurt(LASER_DAMAGE*s.threat(0.12))

static func step_sniper(s: RefCounted, e: Dictionary, dt: float, raw_dt: float = -1.0) -> void:
	if raw_dt < 0: raw_dt = dt
	e.attack -= dt
	var inside: bool = e.pos.x > 0 and e.pos.x < 1280 and e.pos.y > 78 and e.pos.y < 720
	e.screen_time = float(e.screen_time)+dt if inside else 0.0
	var distance: float = e.pos.distance_to(s.player)
	var factor := 1.0 if distance > 380 else (-0.65 if distance < 260 else 0.0)
	drift(e,e.pos.direction_to(s.player)*float(e.speed)*factor if e.warning <= 0 else Vector2.ZERO,dt)
	if e.warning <= 0:
		if e.attack <= 0 and inside and e.screen_time >= 3.0:
			e.aim = s.player
			e.warning = SNIPER_WARNING
			e.attack = SNIPER_PERIOD
	if e.warning > 0:
		var warning_dt := raw_dt*maxf(0.3,1.0-s.stat("slow"))
		e.warning = maxf(0,float(e.warning)-warning_dt)
		if e.warning > SNIPER_LOCK: e.aim = s.player
		if e.warning == 0: fire_sniper(s,e)

static func fire_sniper(s: RefCounted, e: Dictionary) -> void:
	if s.hostile.size() >= 240: return
	var speed := SNIPER_BASE_SPEED*(1.0+minf(1.0,s.elapsed/600.0))*0.30
	s.hostile.append({"pos":Muzzle.origin(22,e.pos,float(e.radius),e.aim),"velocity":e.pos.direction_to(e.aim)*speed,
		"damage":SNIPER_DAMAGE*s.threat(0.12)*s.Synergy.enemy_damage_factor(s,e),"radius":3.0,"source":22,"age":0.0})
	s.event.emit("sniper")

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
		amplifier.buff_timer = float(amplifier.get("buff_timer",BUFF_PERIOD))-dt
		if amplifier.buff_timer > 0: continue
		amplifier.buff_timer = float(amplifier.buff_timer)+BUFF_PERIOD
		for target: Dictionary in living:
			if int(target.kind) in [10,13,14,26] or amplifier.pos.distance_to(target.pos) > BUFF_RADIUS: continue
			if int(target.get("buff_stacks",0)) > 0: continue
			target.buff_stacks = 1
			var extra: float = float(target.max_hp)*BUFF_HP
			target.max_hp = float(target.max_hp)+extra
			target.hp = float(target.hp)+extra
			target.speed = float(target.speed)*(1.0+BUFF_SPEED)
			target.speed_factor = float(target.get("speed_factor",1.0))*(1.0+BUFF_SPEED)
			s.effect.emit("enemy_buff",target.pos,amplifier.pos,float(target.radius)+12.0)
		s.effect.emit("buff_cast",amplifier.pos,Vector2.ZERO,BUFF_RADIUS)
		s.event.emit("shield_cast")
	for lens: Dictionary in living:
		if int(lens.kind) != 15: continue
		lens.lens_sound_timer = maxf(0,float(lens.get("lens_sound_timer",0))-dt)
		var pulled := false
		for bullet: Dictionary in s.bullets:
			var offset: Vector2 = lens.pos-bullet.pos
			var distance := offset.length()
			if distance <= 1 or distance >= LENS_RADIUS: continue
			var blocked := false
			for blocker: Dictionary in living:
				if blocker == lens: continue
				var projection: float = Vector2(blocker.pos-bullet.pos).dot(offset)/maxf(1,distance*distance)
				if projection <= 0 or projection >= 1: continue
				var nearest: Vector2 = bullet.pos+offset*projection
				if blocker.pos.distance_to(nearest) < float(blocker.radius)+float(bullet.get("radius",4)):
					blocked = true
					break
			if not blocked:
				var current := maxf(260,bullet.velocity.length())
				var desired := minf(820,current*1.06)
				bullet.velocity = bullet.velocity.lerp(offset.normalized()*desired,1-exp(-4.2*dt))
				bullet.target_id = int(lens.id)
				bullet.launch_angle = bullet.velocity.angle()
			else:
				var strength := 1500*pow(1-distance/LENS_RADIUS,2)+350
				bullet.velocity += offset.normalized()*strength*dt
			pulled = true
		if pulled and lens.lens_sound_timer <= 0:
			lens.lens_sound_timer = 1.25
			s.event.emit("gravity_pull")
	for orbit: Dictionary in living:
		if int(orbit.kind) != 23: continue
		orbit.support_timer = float(orbit.get("support_timer",SHIELD_PERIOD))-dt
		if orbit.support_timer > 0: continue
		orbit.support_timer = float(orbit.support_timer)+SHIELD_PERIOD
		for target: Dictionary in living:
			if target == orbit or orbit.pos.distance_to(target.pos) > SHIELD_RADIUS: continue
			target.ally_shields = [{"life":4.0,"active":true}]
		s.effect.emit("shield_cast",orbit.pos,Vector2.ZERO,SHIELD_RADIUS)
		s.event.emit("shield_cast")

static func step_prism_enemy(s: RefCounted, e: Dictionary, dt: float, raw_dt: float) -> void:
	e.attack = float(e.attack)-dt
	e.prism_age = float(e.get("prism_age",0))+raw_dt
	var inside: bool = e.pos.x > 0 and e.pos.x < 1280 and e.pos.y > 78 and e.pos.y < 720
	e.screen_time = float(e.get("screen_time",0))+dt if inside else 0.0
	drift(e,e.pos.direction_to(s.player)*float(e.speed)*0.7,dt)
	if e.attack <= 0 and inside and e.screen_time >= 3.0:
		emit_prism(s,e)
		e.attack = 10.0

static func prism_angle(age: float) -> float:
	return deg_to_rad(42*age+2.5*age*age)

static func prism_line(owner: Dictionary, edge: Dictionary) -> Array[Vector2]:
	var angle := prism_angle(float(owner.get("prism_age",owner.age)))+int(edge.side)*TAU/6.0
	# The source angle lives in y-up space; negate it so the hexagon turns the same way on screen.
	return [owner.pos+Vector2.from_angle(-angle)*float(edge.radius),owner.pos+Vector2.from_angle(-(angle+TAU/6.0))*float(edge.radius)]

static func emit_prism(s: RefCounted, e: Dictionary) -> void:
	var owned := 0
	for edge: Dictionary in s.prism_waves:
		if int(edge.owner) == int(e.id): owned += 1
	if owned >= 18 or s.prism_waves.size() >= 216: return
	for tier in 3:
		var hp: float = [2.0,3.0,4.5][tier]*maxf(1,float(e.max_hp)/100.0)
		for side in 6:
			var edge := {"owner":int(e.id),"tier":tier,"side":side,"radius":float(e.radius)*[0.5,0.75,1.0][tier],"hp":hp,"age":0.0}
			var line := prism_line(e,edge)
			edge.a = line[0]; edge.b = line[1]; edge.old_a = line[0]; edge.old_b = line[1]
			s.prism_waves.append(edge)
	s.event.emit("wave")

static func step_prisms(s: RefCounted, dt: float) -> void:
	var owners := {}
	for enemy: Dictionary in s.enemies:
		if int(enemy.kind) == 17 and enemy.hp > 0: owners[int(enemy.id)] = enemy
	for edge: Dictionary in s.prism_waves.duplicate():
		if edge.hp <= 0 or edge.age >= PRISM_LIFETIME or not owners.has(int(edge.owner)):
			s.prism_waves.erase(edge)
			continue
		edge.age = float(edge.age)+dt
		edge.radius = float(edge.radius)+[19.5,29.25,48.75][int(edge.tier)]*dt
		edge.old_a = edge.a; edge.old_b = edge.b
		var line := prism_line(owners[int(edge.owner)],edge)
		edge.a = line[0]; edge.b = line[1]
		if Geometry2D.get_closest_point_to_segment(s.player,edge.a,edge.b).distance_to(s.player) <= 11.5+int(edge.tier):
			s.hurt(7.0*s.threat(0.12)*(1+int(edge.tier)*0.3))

static func intercept_prism(s: RefCounted, bullet: Dictionary, previous: Vector2) -> bool:
	for edge: Dictionary in s.prism_waves:
		if edge.hp <= 0: continue
		var radius: float = float(bullet.get("radius",4))+3+int(edge.tier)
		if segments_near(previous,bullet.pos,edge.a,edge.b,radius) or segments_near(previous,bullet.pos,edge.old_a,edge.old_b,radius) or segments_near(previous,bullet.pos,edge.old_a,edge.a,radius) or segments_near(previous,bullet.pos,edge.old_b,edge.b,radius):
			var dealt := minf(float(edge.hp),float(bullet.damage))
			edge.hp = 0.0
			s.total_damage += dealt
			s.feedback.emit("hit_enemy",(edge.a+edge.b)*0.5)
			return true
	return false

## The crystal shards that circle the 성간 파쇄자 (always 3 since 2026-10-16). They stop every shot and never break
## (user request 2026-10-16). The drawing in neon_kinds `_crusher` uses the same numbers: orbit = radius x 1.18 x 0.92 x 1.85.
static func boss_shards(e: Dictionary, elapsed: float) -> Array[Vector2]:
	var result: Array[Vector2] = []
	if int(e.kind) != 13 or e.hp <= 0: return result
	var count := 3
	var orbit := float(e.radius) * 2.008
	for i in count: result.append(e.pos + Vector2.from_angle(elapsed * 0.75 + float(i) * TAU / float(count)) * orbit)
	return result

static func boss_shard_radius(e: Dictionary) -> float:
	return float(e.radius) * 0.40

static func satellite_position(e: Dictionary, index: int) -> Vector3:
	var satellites: Array = e.get("satellites",[])
	var angle := float(e.age)*1.8+index*TAU/maxi(1,satellites.size())
	# Negated: the source orbits counter-clockwise in y-up space.
	var position: Vector2 = e.pos+Vector2.from_angle(-angle)*(float(e.radius)+18)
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
	# User rule (2026-10-15): a shield plate breaks on the first shot it blocks and never comes back
	# (it had 55 health that damage wore down). The break is shown by the "satellite_break" effect.
	var satellites: Array = contact.enemy.satellites
	satellites[int(contact.index)] = 0.0
	var plate := satellite_position(contact.enemy,int(contact.index))
	s.effect.emit("satellite_break",Vector2(plate.x,plate.y),Vector2.ZERO,float(contact.enemy.radius))
	s.feedback.emit("hit_enemy",contact.center)

static func player_hits_satellite(e: Dictionary, player: Vector2) -> bool:
	if int(e.kind) != 23 or e.hp <= 0: return false
	var satellites: Array = e.get("satellites",[])
	for index in satellites.size():
		if float(satellites[index]) <= 0: continue
		if in_plate(e,index,player,8.5): return true
	return false

## Half the thickness of a shield plate.
static func plate_half_width(e: Dictionary) -> float:
	return maxf(4.0,float(e.radius)*0.18)

## Whether `point` (with `margin`) touches the `index`-th shield plate.
static func in_plate(e: Dictionary, index: int, point: Vector2, margin: float) -> bool:
	var sat := satellite_position(e,index)
	var middle: Vector2 = Vector2(sat.x,sat.y)-e.pos
	var offset: Vector2 = point-e.pos
	if absf(offset.length()-middle.length()) > plate_half_width(e)+margin: return false
	var reach := SHIELD_ARC*0.5+margin/maxf(1.0,middle.length())
	return absf(middle.angle_to(offset)) <= reach

## First fraction (0..1) of the segment a->b that touches the plate, INF if none. Sampled finely
## enough that a bullet cannot pass through a plate in one step.
static func plate_contact(e: Dictionary, index: int, a: Vector2, b: Vector2, margin: float) -> float:
	var steps := maxi(1,ceili(a.distance_to(b)/maxf(2.0,plate_half_width(e))))
	for i in steps+1:
		var t := float(i)/float(steps)
		if in_plate(e,index,a.lerp(b,t),margin): return t
	return INF

static func segments_near(a: Vector2, b: Vector2, c: Vector2, d: Vector2, radius: float) -> bool:
	if Geometry2D.segment_intersects_segment(a,b,c,d) != null: return true
	var first := minf(Geometry2D.get_closest_point_to_segment(a,c,d).distance_to(a),Geometry2D.get_closest_point_to_segment(b,c,d).distance_to(b))
	var second := minf(Geometry2D.get_closest_point_to_segment(c,a,b).distance_to(c),Geometry2D.get_closest_point_to_segment(d,a,b).distance_to(d))
	return minf(first,second) <= radius

static func prepare_rush(s: RefCounted, e: Dictionary) -> void:
	var direction := Vector2.from_angle(s.rng.randf()*TAU)
	var distances: Array[float] = []
	if direction.x > 0: distances.append((s.player.x+float(e.radius)+20)/direction.x)
	elif direction.x < 0: distances.append((1280+float(e.radius)+20-s.player.x)/-direction.x)
	if direction.y > 0: distances.append((s.player.y+float(e.radius)+20)/direction.y)
	elif direction.y < 0: distances.append((720+float(e.radius)+20-s.player.y)/-direction.y)
	var distance: float = distances.min()
	e.rush_entry = s.player-direction*distance
	e.rush_trail = []
	e.pos = e.rush_entry-direction*1280*0.65
	e.rush_stage = "approach"; e.warning = 0.0; e.dash = 0.0
	e.aim = s.player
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
			e.pos = e.rush_entry; e.aim = s.player
			e.velocity = e.pos.direction_to(s.player)*RUSH_SPEED
			e.warning = RUSH_WARNING; e.rush_stage = "warning"
		else: e.pos = e.pos.move_toward(e.rush_entry,RUSH_SPEED*dt)
		return
	if e.rush_stage == "warning":
		e.warning = maxf(0,float(e.warning)-dt)
		if e.warning == 0:
			e.rush_stage = "dash"; e.dash = 1.0; s.event.emit("rush")
		return
	if e.rush_stage == "chase":
		e.rush_timer = maxf(0,float(e.rush_timer)-dt)
		if e.rush_timer == 0:
			e.velocity = Vector2(640,360).direction_to(e.pos)*RUSH_SPEED
			e.rush_stage = "exit"
		else: drift(e,e.pos.direction_to(s.player)*float(e.speed)*0.65,dt,3.0)
		return
	var old: Vector2 = e.pos
	e.pos += e.velocity*dt
	if e.rush_stage == "exit":
		if e.pos.x < -float(e.radius)-120 or e.pos.x > 1280+float(e.radius)+120 or e.pos.y < -float(e.radius)-120 or e.pos.y > 720+float(e.radius)+120: prepare_rush(s,e)
		return
	if Geometry2D.get_closest_point_to_segment(s.player,old,e.pos).distance_to(s.player) < float(e.radius)+8.5:
		s.hurt(75.0*s.threat(0.12), true) # 절단자: kills through a shield; only invincibility stops it
	if e.pos.x < -float(e.radius)-50 or e.pos.x > 1280+float(e.radius)+50 or e.pos.y < -float(e.radius)-50 or e.pos.y > 720+float(e.radius)+50:
		e.rush_stage = "chase"; e.rush_timer = RUSH_COOLDOWN; e.dash = 0.0; e.velocity = Vector2.ZERO

static func step_echo(s: RefCounted, e: Dictionary, dt: float) -> void:
	if e.velocity == Vector2.ZERO:
		e.velocity = e.pos.direction_to(s.player)*30.0
	if bool(e.echo_boost_active):
		e.echo_boost = minf(1,float(e.echo_boost)+dt/1.8)
	var current_speed := minf(150,30*pow(5,float(e.echo_boost)))
	e.velocity = e.velocity.normalized()*current_speed
	e.pos += e.velocity*dt
	e.rotation += dt*0.3
	var hit_x: bool = e.pos.x < e.radius or e.pos.x > 1280-e.radius
	var hit_y: bool = e.pos.y < e.radius or e.pos.y > 720-e.radius
	if hit_x or hit_y:
		e.pos = e.pos.clamp(Vector2(e.radius,e.radius),Vector2(1280-e.radius,720-e.radius))
		if hit_x: e.velocity.x = -e.velocity.x
		if hit_y: e.velocity.y = -e.velocity.y
		e.echo_boost = 0.0
		e.echo_boost_active = true
		e.velocity = e.velocity.normalized()*30.0

static func hatch(s: RefCounted, e: Dictionary, offsets: Array) -> void:
	# User rule (2026-10-12): hatchlings are short-lived minions outside the ordinary ceiling.
	if s.BossFlow.fighting(s): return
	for offset: float in offsets:
		var child: Dictionary = s.spawn_enemy(e.pos+Vector2(offset*float(e.radius),0),1)
		child.hatchling = true

## Where the hatching meteor's `index`-th circling small meteor is now (they turn with age).
static func hatch_orbit_position(e: Dictionary, index: int) -> Vector2:
	return e.pos+Vector2.from_angle(float(e.age)*0.9+index*TAU/HATCH_TOTAL)*float(e.radius)*2.0

static func hatch_at(s: RefCounted, e: Dictionary, position: Vector2) -> void:
	if s.BossFlow.fighting(s): return
	var child: Dictionary = s.spawn_enemy(position,1)
	child.hatchling = true

static func emit_comet_trail(s: RefCounted, e: Dictionary) -> void:
	if not bool(e.trail_started):
		e.trail_started = true
		e.trail_pos = e.pos
		if s.trails.size() < TRAIL_CAP:
			s.trails.append({"pos":e.pos,"radius":float(e.radius),"life":COMET_TRAIL_LIFE,"owner":int(e.id)})
	var spacing := maxf(16,float(e.radius)*1.35)
	var travel: float = e.trail_pos.distance_to(e.pos)
	while travel >= spacing and s.trails.size() < TRAIL_CAP:
		e.trail_pos = e.trail_pos.move_toward(e.pos,spacing)
		s.trails.append({"pos":e.trail_pos,"radius":float(e.radius),"life":COMET_TRAIL_LIFE,"owner":int(e.id)})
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
			var arc := eye_plate_arc(float(s.elapsed), index)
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

## A comet that dies leaves its trail tapering on ahead: points that carry on along its heading with a shrinking radius, so the ribbon narrows to
## nothing over a stretch instead of ending flat (user request 2026-10-17/18).
static func comet_death(s: RefCounted, e: Dictionary) -> void:
	if int(e.kind) != 20 or not bool(e.get("trail_started", false)): return
	var direction: Vector2 = Vector2(e.get("velocity", Vector2.ZERO))
	if direction.length() < 1.0: return
	direction = direction.normalized()
	var spacing := maxf(16.0, float(e.radius) * 1.35)
	var at: Vector2 = e.get("trail_pos", e.pos)
	var count := 7
	for i in count:
		if s.trails.size() >= TRAIL_CAP: break
		at = at.move_toward(e.pos, spacing) if at.distance_to(e.pos) > 1.0 and i == 0 else at + direction * spacing
		var shrink := 1.0 - float(i + 1) / float(count + 1)
		s.trails.append({"pos":at,"radius":float(e.radius) * shrink,"life":COMET_TRAIL_LIFE * (0.55 + 0.45 * shrink),"owner":int(e.id)})
