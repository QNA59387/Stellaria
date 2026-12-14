extends RefCounted
## Advanced rules from reference/arcade/encounters.py, reflected into y-down coordinates.
const CENTER := Vector2(640,360)
## Arena radius the final boss closes in to on its second bar, by phase, and how fast (px/s).
## (Screen units; the evolved final boss fights in phase 3 only since 2026-10-21.)
const ARENA_SQUEEZE := {3: 420.0} # phase 3 keeps closing in, slowly (user request 2026-10-23; was 520)
const ARENA_CLOSE_SPEED := 4.0

static func owner(s: RefCounted, id: int) -> Dictionary:
	for e: Dictionary in s.enemies:
		if int(e.id) == id and e.hp > 0: return e
	return {}

static func shielded(s: RefCounted, e: Dictionary) -> bool:
	if float(e.get("imp_invuln", 0.0)) > 0.0: return true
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
	var real_core := minf(amount, maxf(0.0, float(target.hp)))
	s.note_damage(real_core)
	if s.is_multi_pilot():
		var pid: int = clampi(int(s.active_pilot_id), 0, s.pilots.size() - 1)
		s.CoopRules.add(s.coop_tally, pid, "damage", real_core)
		s.CoopRules.add(s.coop_tally, pid, "boss_damage", real_core)
	target.hp -= amount
	s.damaged.emit(target.pos, amount, "block", int(target.get("id", -1)), target.hp <= 0) # grey numbers on the shield (2026-10-24)
	if target.hp > 0: return
	s.boss_cores.erase(target)
	var e := owner(s,int(target.owner))
	if not e.is_empty():
		var dealt := minf(e.hp,e.max_hp*0.10)
		e.hp -= dealt; s.total_damage += dealt
		if s.is_multi_pilot():
			var pid2: int = clampi(int(s.active_pilot_id), 0, s.pilots.size() - 1)
			s.CoopRules.add(s.coop_tally, pid2, "damage", dealt)
			s.CoopRules.add(s.coop_tally, pid2, "boss_damage", dealt)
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
	var base: float = e.pos.angle_to_point(s.nearest_pilot_pos(Vector2(e.pos)))
	for index in count:
		var h := beam(s,e,e.pos,e.pos,1.25,ranged(s,e)*0.55,34)
		h.rotating = true; h.start = base-index*TAU/count
		h.speed = -0.20; h.hit_cooldown = 0.0

static func summon(s: RefCounted, e: Dictionary) -> void:
	for index in (3 if int(e.phase) >= 2 else 1):
		s.boss_summons.append({"owner":int(e.id),"pos":s.nearest_pilot_pos(Vector2(e.pos)).clamp(Vector2(65,100),Vector2(1215,620)),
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
	var near_pos: Vector2 = s.nearest_pilot_pos(Vector2(e.pos))
	var near_vel: Vector2 = s.nearest_pilot_vel(Vector2(e.pos))
	var base: float = e.pos.angle_to_point(near_pos)
	if int(e.kind) == 13:
		if int(e.core_cycle)%2 == 0:
			s.boss_teleports.append({"owner":int(e.id),"pos":near_pos.clamp(Vector2(80,120),Vector2(1200,615)),"life":0.95})
		else:
			for index in (2 if int(e.phase) >= 2 else 1):
				var at: Vector2 = near_pos+near_vel*(0.34+index*0.42)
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

## A tethered rock left standing is thrown (user request 2026-10-23): after THROW_AFTER s it aims for THROW_WARN s (a red line to where
## the ship is heading) and flies at THROW_SPEED; it hurts on contact and is gone.
const THROW_AFTER := 6.0
const THROW_WARN := 0.7
const THROW_SPEED := 1150.0
static func _throw_rocks(s: RefCounted, dt: float) -> void:
	for rock: Dictionary in s.enemies.duplicate():
		if not rock.has("throw_owner") or rock.hp <= 0: continue
		var e := owner(s,int(rock.throw_owner))
		if e.is_empty(): rock.erase("throw_owner"); continue
		if bool(rock.get("thrown",false)):
			rock.pos = Vector2(rock.pos)+Vector2(rock.throw_dir)*THROW_SPEED*dt
			if s.hurt_pilots_in_circle(rock.pos, float(rock.radius), ranged(s,e)*1.6) > 0:
				s.effect.emit("boss_phase",rock.pos,Vector2.ZERO,float(rock.radius)+30.0)
				s.enemies.erase(rock)
			elif not s.cull_rect().has_point(rock.pos):
				s.enemies.erase(rock)
			continue
		rock.throw_age = float(rock.throw_age)+dt
		if float(rock.throw_age) >= THROW_AFTER and not rock.has("throw_warn"):
			rock.throw_warn = THROW_WARN
		if rock.has("throw_warn"):
			# Aimed where the ship will be when the rock arrives: hard to dodge by drifting, a dash or a sharp turn does it.
			var r_target: Vector2 = s.nearest_pilot_pos(Vector2(rock.pos))
			var travel: float = Vector2(rock.pos).distance_to(r_target)/THROW_SPEED
			rock.throw_at = r_target+s.nearest_pilot_vel(Vector2(rock.pos))*travel
			rock.throw_warn = float(rock.throw_warn)-dt
			if float(rock.throw_warn) <= 0.0:
				rock.thrown = true
				rock.throw_dir = Vector2(rock.pos).direction_to(rock.throw_at)
				s.event.emit("boss_skill")

## The final boss's mini cutters (user request 2026-10-23): when the evolved form falls to half health it calls one mini 절단자
## It is a real scaled cutter rather than a placeholder enemy: the 85% body performs one cut, splits
## into two 60% bodies, and those disappear after their own cuts. They cannot be targeted or damaged,
## but their physical bodies still catch player shots. Their attacks use ordinary damage rules.
const MINI_CUTTER := {"mini": {"radius": 85.0, "reach": 620.0, "aim": 0.85},
	"tiny": {"radius": 60.0, "reach": 430.0, "aim": 0.65}}
const MINI_DASH_SPEED := 1300.0

static func _spawn_mini_cutter(s: RefCounted, boss: Dictionary, size: String, at: Vector2) -> void:
	var spec: Dictionary = MINI_CUTTER[size]
	var cutter := make_cutter(s, int(boss.id), at, float(spec.radius), size)
	cutter.mc_stage = "aim"; cutter.warning = float(spec.aim); cutter.aim = s.nearest_pilot_pos(at); cutter.dash = 0.0

## P4-05 [DIFF-IMP-FINAL-SUMMON]: warning-locked 차원 추격자 summoned by the Impossible Final Boss.
static func spawn_imp_cutter(s: RefCounted, boss: Dictionary, at: Vector2) -> Dictionary:
	var cutter := make_cutter(s, int(boss.id), at, float(MINI_CUTTER.mini.radius), "mini")
	cutter.mc_stage = "aim"
	cutter.warning = 1.0
	cutter.aim = s.nearest_pilot_pos(at)
	cutter.dash = 0.0
	cutter.imp_summon = true
	return cutter

## A scaled 차원 추격자 the final boss calls, `size` naming it ("mini", "tiny"; "slash" for the cuts of #23, BossMoves): made at
## `at` with one health, untargetable (its body still catches shots), a boss summon that nothing pushes, and gone with its boss
## (BossFlow). It is moved only by its own step (SpecialEnemies.step leaves every mini_cutter alone). spawn_enemy sends a new
## 차원 추격자 off to its rush entry beyond the edge; until 2026-12-12 (P2-02) the minis kept that place, so they waited and
## dashed out of sight and were gone the moment their dash began.
static func make_cutter(s: RefCounted, boss_id: int, at: Vector2, radius: float, size: String) -> Dictionary:
	var cutter: Dictionary = s.spawn_enemy(at, 26)
	cutter.pos = at; cutter.rush_entry = at; cutter.rush_trail = []
	cutter.mini_cutter = size; cutter.mini_owner = boss_id
	cutter.max_hp = 1.0; cutter.hp = 1.0; cutter.radius = radius
	cutter.speed = 0.0; cutter.velocity = Vector2.ZERO; cutter.boss_summoned = true; cutter.entered = true
	cutter.untargetable = true
	cutter.warning = 0.0; cutter.dash = 0.0
	return cutter

static func step_mini_cutters(s: RefCounted, dt: float) -> void:
	for boss: Dictionary in s.enemies:
		if int(boss.kind) == 14 and bool(boss.get("evolved", false)) and float(boss.get("evolve", 0.0)) <= 0.0 and boss.hp > 0 and not boss.get("mini_cutter_called", false) and float(boss.hp) <= float(boss.max_hp) * 0.5:
			boss.mini_cutter_called = true
			_spawn_mini_cutter(s, boss, "mini", Vector2(boss.pos) + Vector2(0, float(boss.radius) + 40.0))
			s.event.emit("boss_skill")
	for cutter: Dictionary in s.enemies.duplicate():
		if not cutter.has("mini_cutter") or cutter.hp <= 0 or String(cutter.mini_cutter) == "slash": continue
		var spec: Dictionary = MINI_CUTTER[String(cutter.mini_cutter)]
		if String(cutter.mc_stage) == "aim":
			var mc_target: Vector2 = s.nearest_pilot_pos(Vector2(cutter.pos))
			cutter.aim = mc_target
			cutter.warning = maxf(0.0, float(cutter.warning) - dt)
			if float(cutter.warning) <= 0.0:
				cutter.mc_stage = "dash"; cutter.mc_left = float(spec.reach); cutter.mc_hit = false
				cutter.velocity = Vector2(cutter.pos).direction_to(mc_target) * MINI_DASH_SPEED
				cutter.dash = 1.0
				s.event.emit("enemy_dash")
			continue
		var step: float = minf(MINI_DASH_SPEED * dt, float(cutter.mc_left))
		var old: Vector2 = cutter.pos
		cutter.pos = Vector2(cutter.pos) + Vector2(cutter.velocity).normalized() * step
		cutter.mc_left = float(cutter.mc_left) - step
		if s.is_multi_pilot():
			var hit_set: Dictionary = cutter.get("mc_hit_pilots", {})
			var owner_boss := owner(s, int(cutter.mini_owner))
			var mc_dmg: float = ranged(s, owner_boss) * 1.3 if not owner_boss.is_empty() else 40.0
			for p: RefCounted in s.pilots:
				var pi := int(p.index)
				if not bool(p.is_alive()) or hit_set.has(pi): continue
				if Geometry2D.get_closest_point_to_segment(Vector2(p.hit_center()), old, cutter.pos).distance_to(Vector2(p.hit_center())) < float(cutter.radius) + float(p.hit_radius()):
					hit_set[pi] = true
					s.hurt_pilot(p, mc_dmg)
			cutter.mc_hit_pilots = hit_set
		elif not bool(cutter.mc_hit):
			var owner_boss := owner(s, int(cutter.mini_owner))
			var mc_dmg: float = ranged(s, owner_boss) * 1.3 if not owner_boss.is_empty() else 40.0
			if s.hurt_pilots_on_segment(old, cutter.pos, float(cutter.radius), mc_dmg) > 0:
				cutter.mc_hit = true
		var out: bool = not s.field.grow(-float(cutter.radius)).has_point(cutter.pos)
		if float(cutter.mc_left) <= 0.0 or out:
			cutter.pos = Vector2(cutter.pos).clamp(s.field.position + Vector2(30, 30), s.field.end - Vector2(30, 30))
			var owner_boss := owner(s, int(cutter.mini_owner))
			if String(cutter.mini_cutter) == "mini" and not owner_boss.is_empty():
				var side: Vector2 = Vector2(cutter.velocity).normalized().orthogonal() * 56.0
				_spawn_mini_cutter(s, owner_boss, "tiny", Vector2(cutter.pos) + side)
				_spawn_mini_cutter(s, owner_boss, "tiny", Vector2(cutter.pos) - side)
			s.enemies.erase(cutter)

static func advance(s: RefCounted, dt: float) -> void:
	_throw_rocks(s,dt)
	step_mini_cutters(s,dt)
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
		if marker.delay > 0.7: marker.pos = s.nearest_pilot_pos(Vector2(e.pos)).clamp(Vector2(65,100),Vector2(1215,620))
		marker.delay -= dt
		if marker.delay > 0: continue
		# Godot safety bound: pattern summons bypass only the duel's random-spawn lock.
		if s.enemies.size() < 20:
			var child: Dictionary = s.spawn_enemy(marker.pos,0)
			child.speed = 0.0; child.velocity = Vector2.ZERO
			child.max_hp = s.SpecialEnemies.SUMMON_ROCK_HEALTH; child.hp = child.max_hp; child.boss_summoned = true
			child.throw_owner = int(e.id); child.throw_age = 0.0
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
			s.hurt_pilots_in_circle(e.pos, float(e.radius)+24.0, ranged(s,e))
			s.effect.emit("boss_phase",e.pos,Vector2.ZERO,e.radius+55)
			s.boss_teleports.erase(warp); s.event.emit("boss_skill")

static func advance_marks(s: RefCounted, dt: float) -> void:
	for mark: Dictionary in s.boss_marks.duplicate():
		if owner(s,int(mark.owner)).is_empty(): s.boss_marks.erase(mark); continue
		mark.age += dt
		if mark.age >= mark.delay and not mark.hit:
			mark.hit = true
			s.hurt_pilots_in_circle(mark.pos, float(mark.radius), float(mark.damage))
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
		var hit_any := false
		if not s.pilot0_downed:
			var closest := Geometry2D.get_closest_point_to_segment(s.player,h.from,h.to)
			# The clock laser has a gap (a stretch of its length) the player can slip through.
			var in_gap: bool = h.get("clock",false) and closest.distance_to(h.from) > float(h.gap_from) and closest.distance_to(h.from) < float(h.gap_to)
			if h.get("clock",false) and s.BossMoves.covered(s,h.from,s.player): in_gap = true
			if not in_gap and closest.distance_to(s.hit_center()) < s.hit_radius()+float(h.width)/2:
				s.Parry.laser(s, int(h.owner), h) # 빙결 반사탄: an ice lance back at the boss (the open parry blocks the hit)
				var taken: bool = s.ship_module != null and s.ship_module.on_laser(int(h.owner), h)
				if not taken: s.hurt(h.damage)
				hit_any = true
		if s.is_multi_pilot():
			for wi in range(1, s.pilots.size()):
				var wp: RefCounted = s.pilots[wi]
				if not bool(wp.is_alive()): continue
				var wp_pos := Vector2(wp.pos)
				var w_closest := Geometry2D.get_closest_point_to_segment(wp_pos, h.from, h.to)
				var w_gap: bool = h.get("clock", false) and w_closest.distance_to(h.from) > float(h.gap_from) and w_closest.distance_to(h.from) < float(h.gap_to)
				if h.get("clock", false) and s.BossMoves.covered(s, h.from, wp_pos): w_gap = true
				if not w_gap and w_closest.distance_to(Vector2(wp.hit_center())) < float(wp.hit_radius()) + float(h.width) / 2.0:
					s.hurt_pilot(wp, float(h.damage))
					hit_any = true
		if hit_any: h.hit_cooldown = 0.7 if h.get("tether",false) else 0.65
	return true

static func constrain_player(s: RefCounted) -> void:
	if s.boss_arena_radius < 700:
		# The radius is kept in screen units and scaled to the field (the evolved final boss's is 1.5x).
		s.constrain_all_pilots(CENTER, s.boss_arena_radius * s.field_k())

static func constrain_boss(s: RefCounted, e: Dictionary) -> void:
	if int(e.kind) != 14 or s.boss_arena_radius >= 700: return
	var limit: float = s.boss_arena_radius*s.field_k()-e.radius-18
	if e.pos.distance_to(CENTER) > limit:
		e.pos = CENTER+(e.pos-CENTER).limit_length(limit); e.velocity *= 0.25
