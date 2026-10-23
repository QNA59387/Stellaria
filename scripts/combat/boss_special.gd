extends RefCounted
## Advanced rules from reference/arcade/encounters.py, reflected into y-down coordinates.
const CENTER := Vector2(640,360)
## Arena radius the final boss closes in to on its second bar, by phase, and how fast (px/s).
## (Screen units; the evolved final boss fights in phase 3 only since 2026-10-21.)
const ARENA_SQUEEZE := {3: 520.0}
const ARENA_CLOSE_SPEED := 5.0

static func owner(s: RefCounted, id: int) -> Dictionary:
	for e: Dictionary in s.enemies:
		if int(e.id) == id and e.hp > 0: return e
	return {}

static func shielded(s: RefCounted, e: Dictionary) -> bool:
	for c: Dictionary in s.boss_cores:
		if int(c.owner) == int(e.id): return true
	return false

static func clear(s: RefCounted) -> void:
	s.boss_cores.clear(); s.boss_marks.clear()
	s.boss_summons.clear(); s.boss_teleports.clear()
	s.boss_shots.clear(); s.boss_zones.clear(); s.boss_fields.clear(); s.boss_safe.clear(); s.boss_clones.clear()
	s.boss_slashes.clear(); s.boss_cover.clear(); s.boss_waves.clear(); s.boss_rings.clear()
	s.boss_arena_radius = 730.0

static func ranged(s: RefCounted, e: Dictionary) -> float:
	return s.BossFlow.RANGED_DAMAGE[int(e.kind)]*s.threat(0.12)

static func core(s: RefCounted, e: Dictionary) -> Dictionary:
	if shielded(s,e): return {}
	s.uid += 1
	var at: Vector2 = e.pos+Vector2(-210 if s.rng.randf() < 0.5 else 210,s.rng.randf_range(-95,95))
	at = at.clamp(Vector2(100,150),Vector2(1180,580))
	if int(e.kind) == 14 and int(e.phase) == 3 and s.boss_arena_radius < 700:
		at = Vector2(640,370)+(at-Vector2(640,370)).limit_length(s.boss_arena_radius-58)
	# The final boss's barrier core has a fixed 300 health (user request 2026-10-23); the mid boss keeps 3.5% of its maximum.
	var hp := 300.0 if int(e.kind) == 14 else maxf(50,float(e.max_hp)*0.035)
	var result := {"id":-s.uid,"owner":int(e.id),"kind":int(e.kind),"pos":at,
		"hp":hp,"max_hp":hp,"life":8.0,"radius":36.0}
	s.boss_cores.append(result); e.special_lock = 8.0
	s.event.emit("boss_skill")
	return result

static func hit_core(s: RefCounted, target: Dictionary, amount: float) -> void:
	if not s.boss_cores.has(target) or amount <= 0: return
	s.total_damage += amount # Source core hit: full shot damage, overkill included.
	s.note_damage(minf(amount,maxf(0.0,float(target.hp))))
	target.hp -= amount
	if target.hp > 0: return
	s.boss_cores.erase(target)
	var e := owner(s,int(target.owner))
	if not e.is_empty():
		var dealt := minf(e.hp,e.max_hp*0.10)
		e.hp -= dealt; s.total_damage += dealt
		e.special_lock = 0.0; e.phase_flash = maxf(e.phase_flash,0.55)
	s.effect.emit("blast",target.pos,Vector2.ZERO,125); s.event.emit("kill")

static func beam(s: RefCounted, e: Dictionary, a: Vector2, b: Vector2, delay: float, damage: float, width: float = 28) -> Dictionary:
	var h := {"owner":int(e.id),"from":a,"to":b,"delay":delay,"age":0.0,
		"hit":false,"source":int(e.kind),"damage":damage,"width":width}
	s.boss_hazards.append(h)
	return h

static func rotating(s: RefCounted, e: Dictionary, count: int) -> void:
	for h: Dictionary in s.boss_hazards.duplicate():
		if h.get("rotating",false) and int(h.owner) == int(e.id): s.boss_hazards.erase(h)
	var base: float = e.pos.angle_to_point(s.player)
	for index in count:
		var h := beam(s,e,e.pos,e.pos,1.25,ranged(s,e)*0.55,34)
		h.rotating = true; h.start = base-index*TAU/count
		h.speed = -0.20; h.hit_cooldown = 0.0

static func summon(s: RefCounted, e: Dictionary) -> void:
	for index in (3 if int(e.phase) >= 2 else 1):
		s.boss_summons.append({"owner":int(e.id),"pos":s.player.clamp(Vector2(65,100),Vector2(1215,620)),
			"delay":0.7+index*3.0,"initial":0.7})
	s.event.emit("boss_skill")

static func special(s: RefCounted, e: Dictionary, dt: float, ready: bool) -> void:
	e.special_timer = float(e.special_timer)-dt
	if not ready or e.special_timer > 0 or e.dash > 0 or e.laser > 0 or e.warning > 0 or shielded(s,e): return
	e.special_timer = (7.2 if int(e.phase) >= 2 else 10.0) if int(e.kind) == 13 else (6.5 if int(e.phase) >= 3 else 8.0)
	e.core_cycle = int(e.core_cycle)+1
	if int(e.core_cycle)%3 == 0:
		core(s,e); e.attack = maxf(e.attack,2); return
	e.attack = 4.0; e.special_lock = 3.2; e.velocity = Vector2.ZERO
	var base: float = e.pos.angle_to_point(s.player)
	if int(e.kind) == 13:
		if int(e.core_cycle)%2 == 0:
			s.boss_teleports.append({"owner":int(e.id),"pos":s.player.clamp(Vector2(80,120),Vector2(1200,615)),"life":0.95})
		else:
			for index in (2 if int(e.phase) >= 2 else 1):
				var at: Vector2 = s.player+s.velocity*(0.34+index*0.42)
				s.boss_marks.append({"owner":int(e.id),"pos":at.clamp(Vector2(70,100),Vector2(1210,610)),
					"radius":82.0 if int(e.phase) == 1 else 94.0,"delay":1.05-index*0.12,
					"age":0.0,"hit":false,"damage":ranged(s,e)*0.9})
			var count := 15 if int(e.phase) >= 2 else 9
			for index in count:
				beam(s,e,e.pos,e.pos+Vector2.from_angle(base-index*TAU/count)*1600,1.30+(index%3)*0.36,ranged(s,e)*0.85)
	elif int(e.core_cycle)%2 == 0:
		for offset: float in [-0.45,-0.22,0.0,0.22,0.45]:
			var shot: Dictionary = s.BossFlow._shot(s,e,base-offset)
			# A rejected shot must not change a pre-existing projectile.
			if not shot.is_empty(): shot.homing_timer = 2.2 if int(e.phase) >= 3 else 1.6
	else:
		var damage := ranged(s,e)*1.1
		match int(e.boss_pattern)%3:
			0:
				for x: float in [180,480,780,1080]: beam(s,e,Vector2(x,720),Vector2(x,78),1.35,damage)
				for y: float in [140,340,540]: beam(s,e,Vector2(0,720-y),Vector2(1280,720-y),2.35,damage)
			1:
				for offset: float in [-320,0,320]:
					beam(s,e,Vector2(-160+offset,720),Vector2(1120+offset,78),1.25,damage)
					beam(s,e,Vector2(1440-offset,720),Vector2(160-offset,78),2.05,damage)
			2:
				for x: float in [120,320,520,760,960,1160]: beam(s,e,Vector2(x,720),Vector2(x,78),1.15+absf(640-x)/900,damage)
				for y: int in [110,260,410,560]: beam(s,e,Vector2(0,720-y),Vector2(1280,720-y),2.15+(y%3)*0.12,damage)
	s.event.emit("boss_skill")

static func advance(s: RefCounted, dt: float) -> void:
	for target: Dictionary in s.boss_cores.duplicate():
		var e := owner(s,int(target.owner))
		if e.is_empty(): s.boss_cores.erase(target); continue
		target.life -= dt
		if target.life <= 0:
			s.boss_cores.erase(target); e.overdrive_timer = 10.0
			e.special_timer = minf(e.special_timer,0.55); e.attack = minf(e.attack,0.45)
			e.special_lock = 0.0; s.event.emit("boss_skill")
	for marker: Dictionary in s.boss_summons.duplicate():
		var e := owner(s,int(marker.owner))
		if e.is_empty(): s.boss_summons.erase(marker); continue
		if marker.delay > 0.7: marker.pos = s.player.clamp(Vector2(65,100),Vector2(1215,620))
		marker.delay -= dt
		if marker.delay > 0: continue
		# Godot safety bound: pattern summons bypass only the duel's random-spawn lock.
		if s.enemies.size() < 20:
			var child: Dictionary = s.spawn_enemy(marker.pos,0)
			child.speed = 0.0; child.velocity = Vector2.ZERO
			child.max_hp = s.SpecialEnemies.SUMMON_ROCK_HEALTH; child.hp = child.max_hp; child.boss_summoned = true
			var h := beam(s,e,e.pos,child.pos,0.4,ranged(s,e)*0.8,14)
			h.tether = true; h.child_uid = int(child.id); h.hit_cooldown = 0.0
		s.boss_summons.erase(marker)
	# The final boss's second bar: the arena closes in slowly (user request 2026-10-20), to
	# ARENA_SQUEEZE[phase]; it opens again at once when that boss is gone or in its last stand.
	var squeeze := 730.0
	for e: Dictionary in s.enemies:
		if int(e.kind) == 14 and int(e.get("bar",1)) >= 2 and e.hp > 0 and not s.BossFinale.active(e):
			squeeze = float(ARENA_SQUEEZE.get(int(e.phase),730.0))
	if squeeze < s.boss_arena_radius: s.boss_arena_radius = maxf(squeeze,s.boss_arena_radius-ARENA_CLOSE_SPEED*dt)
	else: s.boss_arena_radius = minf(squeeze,s.boss_arena_radius+400.0*dt)
	for warp: Dictionary in s.boss_teleports.duplicate():
		var e := owner(s,int(warp.owner))
		if e.is_empty(): s.boss_teleports.erase(warp); continue
		warp.life -= dt
		if warp.life <= 0:
			e.pos = warp.pos; e.velocity = Vector2.ZERO
			if s.player.distance_to(e.pos) < e.radius+8.5+24: s.hurt(ranged(s,e))
			s.effect.emit("boss_phase",e.pos,Vector2.ZERO,e.radius+55)
			s.boss_teleports.erase(warp); s.event.emit("boss_skill")

static func advance_marks(s: RefCounted, dt: float) -> void:
	for mark: Dictionary in s.boss_marks.duplicate():
		if owner(s,int(mark.owner)).is_empty(): s.boss_marks.erase(mark); continue
		mark.age += dt
		if mark.age >= mark.delay and not mark.hit:
			mark.hit = true
			if s.player.distance_to(mark.pos) < mark.radius+8.5: s.hurt(mark.damage)
			s.effect.emit("blast",mark.pos,Vector2.ZERO,mark.radius)
		if mark.age >= mark.delay+0.45: s.boss_marks.erase(mark)

static func persistent(s: RefCounted, h: Dictionary, dt: float) -> bool:
	if not h.get("tether",false) and not h.get("rotating",false): return false
	var e := owner(s,int(h.owner))
	if e.is_empty(): s.boss_hazards.erase(h); return true
	h.age += dt; h.hit_cooldown = maxf(0,h.hit_cooldown-dt); h.from = e.pos
	if h.get("tether",false):
		var child := owner(s,int(h.child_uid))
		if child.is_empty(): s.boss_hazards.erase(h); return true
		h.to = child.pos
	else:
		var angle: float = h.start+h.speed*maxf(0,h.age-h.delay)
		h.to = e.pos+Vector2.from_angle(angle)*1800
		if h.get("clock",false) and float(h.age) >= float(h.until):
			s.boss_hazards.erase(h); return true
		# While the boss winds up or charges, its turning beams switch off (and for a moment after), so a charge across the screen
		# can always be dodged (user request 2026-10-16).
		if float(e.get("dash",0.0)) > 0.0 or float(e.get("warning",0.0)) > 0.0: h.pause = 0.9
		h.pause = maxf(0.0,float(h.get("pause",0.0))-dt)
	if h.age >= h.delay and h.hit_cooldown <= 0 and float(h.get("pause",0.0)) <= 0.0:
		var closest := Geometry2D.get_closest_point_to_segment(s.player,h.from,h.to)
		# The clock laser has a gap (a stretch of its length) the player can slip through.
		var in_gap: bool = h.get("clock",false) and closest.distance_to(h.from) > float(h.gap_from) and closest.distance_to(h.from) < float(h.gap_to)
		if h.get("clock",false) and s.BossMoves.covered(s,h.from,s.player): in_gap = true
		if not in_gap and closest.distance_to(s.player) < 8.5+float(h.width)/2:
			s.hurt(h.damage); h.hit_cooldown = 0.7 if h.get("tether",false) else 0.65
	return true

static func constrain_player(s: RefCounted) -> void:
	if s.boss_arena_radius < 700:
		# The radius is kept in screen units and scaled to the field (the evolved final boss's is 1.5x).
		s.player = CENTER+(s.player-CENTER).limit_length(s.boss_arena_radius*s.field_k()-8.5)

static func constrain_boss(s: RefCounted, e: Dictionary) -> void:
	if int(e.kind) != 14 or s.boss_arena_radius >= 700: return
	var limit: float = s.boss_arena_radius*s.field_k()-e.radius-18
	if e.pos.distance_to(CENTER) > limit:
		e.pos = CENTER+(e.pos-CENTER).limit_length(limit); e.velocity *= 0.25
