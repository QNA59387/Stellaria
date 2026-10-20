extends RefCounted
## Boss lifecycle and basic rotations; advanced rules are delegated to BossSpecial.
const KINDS := [13,14]
## The mid boss comes at two minutes (user rule 2026-10-16) with exactly 3000 health; the final boss has 15000.
const MID_BOSS_TIME := 120.0
const SpecialEnemies = preload("res://scripts/combat/special_enemies.gd")
const MID_BOSS_HEALTH := 3000.0
const FINAL_BOSS_HEALTH := 30000.0
## At most this many 절단자 live at once (user request 2026-10-16); each gets its own bar.
const MAX_RUSHERS := 3
const COLORS := {13:Color("ff8f5f"),14:Color("ff5a8c")}
const PHASES := {13:2,14:3}
# User request 2026-10-15: the mid boss's second phase fired too many bullets. The source fired a
# ring of 10 (14 in overdrive) every 0.75 s (0.38 s) and rings of 17 in five volleys.
const MID_BARRAGE_COUNT := 6
const MID_BARRAGE_COUNT_OVERDRIVE := 8
const MID_BARRAGE_PERIOD := 1.2
const MID_BARRAGE_PERIOD_OVERDRIVE := 0.7
const MID_RING_VOLLEYS_PHASE2 := 3
const MID_RING_COUNT_PHASE2 := 12
# HP ratios at which the next phase starts (source engine.py Game.tick). The phase
# logic, the HUD markers and the codex text all read this one table.
const PHASE_THRESHOLDS := {13:[0.5],14:[0.67,0.34]}
# Per phase: attack summary, then optional extra lines (source panels.py ENEMIES).
const CODEX_PHASES := {
	13:[["레이저 3연사 · 돌진 · 탄막 · 플레이어 위치에 운석 소환","소환 운석과 본체가 가는 레이저로 연결됩니다."],
		["탄막 지속 발사 · 넓은 레이저 · 운석을 3초 간격으로 3개 소환"]],
	14:[["탄막 · 돌진 · 격자 레이저 · 유도탄"],["회전 레이저 1개 추가"],["회전 레이저 2개 · 공간 압축"]],
}
const CODEX_CORE := ["흡수 코어: 살아 있는 동안 본체 무적 · 파괴 시 보스 최대 체력 10% 피해",
	"8초 내 파괴 실패 시 보스가 10초 동안 공격을 더 자주 사용합니다."]
const RANGED_DAMAGE := {13:32.0,14:9.0}
const BULLET_BASE_SPEED := 330.0

static func current(s: RefCounted) -> Dictionary:
	for enemy: Dictionary in s.enemies:
		if int(enemy.kind) in KINDS and enemy.hp > 0: return enemy
	return {}

static func fighting(s: RefCounted) -> bool:
	if s.encounter_stage in ["mid_boss","final_boss"]: return true
	for enemy: Dictionary in s.enemies:
		if int(enemy.kind) in KINDS: return true
	return false

static func initialize(e: Dictionary) -> void:
	e.phase = 1; e.phase_flash = 0.0
	e.warning = 0.0; e.laser = 0.0; e.dash = 0.0
	e.aim = e.pos; e.screen_time = 0.0
	e.boss_pattern = 0
	e.mid_barrage_timer = INF
	e.special_timer = 6.0; e.special_lock = 0.0; e.core_cycle = 0
	e.overdrive_timer = 0.0; e.summon_timer = 5.0
	if int(e.kind) == 14:
		var plates: Array = []
		for i in SpecialEnemies.EYE_PLATE_COUNT: plates.append(SpecialEnemies.EYE_PLATE_HEALTH)
		e.plates = plates

static func begin(s: RefCounted, kind: int) -> Dictionary:
	if kind not in KINDS or fighting(s): return {}
	if (kind == 13 and s.mid_boss_spawned) or (kind == 14 and s.final_boss_spawned): return {}
	# A clean duel also cancels deferred ordinary spawns and lingering hazards.
	# Do not award kills/discovery for enemies removed by a boss entrance.
	s.enemies.clear(); s.hostile.clear(); s.temporal_summons.clear()
	s.trails.clear(); s.mine_zones.clear(); s.waves.clear(); s.prism_waves.clear()
	s.boss_hazards.clear(); s.pending_boss_volleys.clear(); s.corner_sweeps.clear()
	s.BossSpecial.clear(s)
	s.encounter_stage = "mid_boss" if kind == 13 else "final_boss"
	if kind == 13:
		s.mid_boss_spawned = true; s.mid_boss_started_at = s.elapsed
	else:
		s.mid_boss_spawned = true
		s.final_boss_spawned = true; s.final_boss_started_at = s.elapsed
	var boss: Dictionary = s.spawn_enemy(Vector2(640,-60),kind)
	s.boss_intro = 2.2
	s.invincible = maxf(s.invincible,2.5)
	s.event.emit("boss")
	s.shake.emit(7.0, 0.9)
	return boss

static func advance(s: RefCounted, dt: float) -> void:
	s.boss_intro = maxf(0,s.boss_intro-dt)
	if not s.spawning or fighting(s): return
	if not s.mid_boss_spawned and s.elapsed >= MID_BOSS_TIME and s.has_spawn_slot():
		begin(s,13)
	elif s.final_due >= 0 and not s.final_boss_spawned and s.elapsed >= s.final_due:
		begin(s,14)
	elif s.final_boss_defeated_at >= 0 and s.elapsed >= s.rush_next and s.has_spawn_slot() and rusher_count(s) < MAX_RUSHERS:
		s.spawn_enemy(Vector2.INF,26)
		# User request 2026-10-15: the first comes 30 s after the final boss falls, then the gap shrinks by
		# 5 s each time (30, 25, 20, 15, 10, 5) and stays at 5 s.
		s.rush_spawned += 1
		s.rush_next = s.elapsed+maxf(5.0,35.0-5.0*float(s.rush_spawned))

static func step(s: RefCounted, e: Dictionary, dt: float, raw_dt: float) -> void:
	e.phase_flash = maxf(0,float(e.phase_flash)-raw_dt)
	e.special_lock = maxf(0,float(e.special_lock)-raw_dt)
	e.attack = float(e.attack)-dt
	var next: int = int(e.phase)
	if int(e.kind) == 13 and e.phase == 1 and e.hp <= e.max_hp*PHASE_THRESHOLDS[13][0]:
		next = 2; e.speed *= 1.18; e.attack = 0.45; e.phase_flash = 1.5
		e.mid_barrage_timer = 0.3; e.summon_timer = 2.0
	elif int(e.kind) == 14 and e.phase == 1 and e.hp <= e.max_hp*PHASE_THRESHOLDS[14][0]:
		next = 2; e.speed *= 1.28; e.attack = 0.65; e.phase_flash = 1.7
	elif int(e.kind) == 14 and e.phase == 2 and e.hp <= e.max_hp*PHASE_THRESHOLDS[14][1]:
		next = 3; e.speed *= 1.18; e.attack = 0.30; e.phase_flash = 2.0
	if next != int(e.phase):
		e.phase = next; s.hostile.clear()
		if int(e.kind) == 14:
			s.BossSpecial.rotating(s,e,next-1)
			if next == 3: s.boss_arena_radius = 700.0
		s.effect.emit("boss_phase",e.pos,Vector2.ZERO,float(e.radius)*2)
		s.event.emit("boss_phase")
		s.BossFx.phase_up(s,e,next)
	var inside: bool = Rect2(0,78,1280,642).has_point(e.pos)
	e.screen_time = float(e.screen_time)+dt if inside else 0.0
	var ready: bool = inside and float(e.screen_time) >= 3.0
	if float(e.dash) > 0:
		var dash_step := minf(dt,float(e.dash))
		s.shake.emit(5.0, 0.12) # the screen shakes for as long as a boss is charging
		e.pos += e.velocity* dash_step
		e.dash = maxf(0,float(e.dash)-dash_step)
		if e.dash <= 0:
			e.velocity *= 0.12
			e.attack = 1.8 if int(e.kind) == 14 and int(e.phase) == 2 else 2.5
	else:
		var desired: Vector2 = Vector2.ZERO if e.warning > 0 or e.laser > 0 or e.special_lock > 0 else Vector2(e.pos).direction_to(s.player)*float(e.speed)
		s.SpecialEnemies.drift(e,desired,dt,0.85)
	s.BossSpecial.constrain_boss(s,e)
	e.rotation += raw_dt*0.3
	e.overdrive_timer = maxf(0,float(e.overdrive_timer)-raw_dt)
	s.BossSpecial.special(s,e,raw_dt*(2.4 if e.overdrive_timer > 0 else 1.0),ready)
	# Source applies overdrive after special() may reset the attack clock.
	if e.overdrive_timer > 0: e.attack -= raw_dt*1.4
	if int(e.kind) == 13 and ready:
		e.summon_timer -= raw_dt
		if e.summon_timer <= 0:
			s.BossSpecial.summon(s,e)
			e.summon_timer = 11.0 if int(e.phase) >= 2 else 9.0
	var warning_dt := raw_dt*maxf(0.3,1.0-s.stat("slow"))
	if int(e.kind) == 13: _step_mid_attacks(s,e,ready,warning_dt,raw_dt)
	else: _step_final_attacks(s,e,ready,warning_dt)

static func _shot(s: RefCounted, e: Dictionary, angle: float, origin: Vector2 = Vector2.INF) -> Dictionary:
	if s.hostile.size() >= 240: return {}
	var speed := BULLET_BASE_SPEED*(1.0+minf(1.0,s.elapsed/600.0))*0.30
	var shot := {"pos":e.pos if origin == Vector2.INF else origin,
		"velocity":Vector2.from_angle(angle)*speed,
		"damage":RANGED_DAMAGE[int(e.kind)]*s.threat(0.12),
		"radius":5.0,"source":int(e.kind),"age":0.0}
	s.hostile.append(shot)
	s.event.emit("enemy_shoot")
	return shot

static func _queue_volley(s: RefCounted, e: Dictionary, delay: float, angles: Array) -> void:
	s.pending_boss_volleys.append({"delay":delay,"owner":int(e.id),"angles":angles})

static func _ring_angles(base: float, count: int) -> Array:
	var angles: Array = []
	# base is an Arcade age-derived angle; reflect the entire angle into y-down.
	for index in count: angles.append(-base-index*TAU/count)
	return angles

static func _triple_laser(s: RefCounted, e: Dictionary) -> void:
	var angle: float = e.pos.angle_to_point(e.aim)
	var width := 38.0 if int(e.phase) >= 2 else 26.0
	for index in 3:
		var direction := Vector2.from_angle(angle-[-0.16,0.0,0.16][index])
		s.boss_hazards.append({"owner":int(e.id),"from":e.pos,"to":e.pos+direction*1600,
			"delay":0.08+index*0.48,"age":0.0,"hit":false,"width":width,
			"source":13,"damage":RANGED_DAMAGE[13]*s.threat(0.12)})

static func _step_mid_attacks(s: RefCounted, e: Dictionary, ready: bool, warning_dt: float, raw_dt: float) -> void:
	if int(e.phase) >= 2 and ready:
		e.mid_barrage_timer = float(e.mid_barrage_timer)-raw_dt
		if e.mid_barrage_timer <= 0:
			for angle: float in _ring_angles(float(e.age)*0.8,MID_BARRAGE_COUNT_OVERDRIVE if e.overdrive_timer > 0 else MID_BARRAGE_COUNT): _shot(s,e,angle)
			e.mid_barrage_timer = MID_BARRAGE_PERIOD_OVERDRIVE if e.overdrive_timer > 0 else MID_BARRAGE_PERIOD
	if e.dash > 0: return
	var pattern := int(e.boss_pattern)%3
	var warning_time := 0.60 if int(e.phase) >= 2 and pattern == 1 else 0.95
	if e.attack <= warning_time and e.warning <= 0 and ready:
		e.aim = s.player; e.warning = warning_time
	if e.warning <= 0: return
	e.warning = maxf(0,float(e.warning)-warning_dt)
	if e.warning > 0: return
	if pattern == 0:
		_triple_laser(s,e)
		e.attack = 2.35 if int(e.phase) >= 2 else 2.7
		s.event.emit("boss_laser")
	elif pattern == 1:
		e.velocity = e.pos.direction_to(e.aim)*(1300.0 if int(e.phase) >= 2 else 880.0)
		e.dash = 0.62; e.attack = 2.35 if int(e.phase) >= 2 else 3.0
		s.event.emit("dash")
		s.shake.emit(10.0, 0.4)
	else:
		var volleys := MID_RING_VOLLEYS_PHASE2 if int(e.phase) >= 2 else 4
		var count := MID_RING_COUNT_PHASE2 if int(e.phase) >= 2 else 14
		for volley in volleys:
			_queue_volley(s,e,volley*(0.78 if int(e.phase) >= 2 else 1.0),
				_ring_angles(float(e.age)+volley*0.11,count))
		e.attack = 2.4
		s.effect.emit("boss_barrage",e.pos,Vector2.ZERO,60)
	e.boss_pattern = int(e.boss_pattern)+1

static func _step_final_attacks(s: RefCounted, e: Dictionary, ready: bool, warning_dt: float) -> void:
	if e.dash > 0: return
	if e.attack <= 0.8 and e.warning <= 0 and ready:
		e.aim = s.player; e.warning = 0.8
	if e.warning <= 0: return
	e.warning = maxf(0,float(e.warning)-warning_dt)
	if e.warning > 0: return
	var pattern := int(e.boss_pattern)%6
	if pattern == 5:
		# Rush bodies wipe the screen corners (bottom ones first, more of them in later phases).
		start_corner_sweeps(s, mini(4, int(e.phase) + 1))
		s.effect.emit("boss_barrage",e.pos,Vector2.ZERO,95)
	elif pattern == 2:
		e.velocity = e.pos.direction_to(e.aim)*1050.0; e.dash = 0.58
		s.event.emit("dash")
		s.shake.emit(10.0, 0.4)
	elif pattern == 3:
		var aimed: float = Vector2(e.pos).angle_to_point(s.player)
		for volley in 4:
			var angles: Array = []
			for index in range(-4,5): angles.append(aimed-index*0.12)
			_queue_volley(s,e,volley*0.82,angles)
		s.effect.emit("boss_barrage",e.pos,Vector2.ZERO,85)
	elif pattern == 4:
		for ring_index in 3:
			var base := float(e.age)*(-1.0 if ring_index%2 else 1.0)+ring_index*PI/20
			_queue_volley(s,e,ring_index*1.1,_ring_angles(base,20))
		s.effect.emit("boss_barrage",e.pos,Vector2.ZERO,110)
	else:
		var count := 20 if int(e.phase) == 3 else (18 if int(e.phase) == 2 else 16)
		var base := float(e.age)*(1.8 if pattern else -1.35)
		for volley in 4:
			_queue_volley(s,e,volley,_ring_angles(base+volley*0.09,count))
		s.effect.emit("boss_barrage",e.pos,Vector2.ZERO,70)
	e.boss_pattern = int(e.boss_pattern)+1
	e.attack = 1.1 if int(e.phase) == 3 else (1.45 if int(e.phase) == 2 else 2.1)

## ---- Corner sweeps (final boss, user request 2026-10-16): a rush body wipes a screen corner and the corner stays deadly for a while.
const SWEEP_WARNING := 1.4
const SWEEP_SPEED := 4200.0
const SWEEP_SIZE := 330.0
const SWEEP_VOID := 3.2

## [corner point, point on the vertical edge, point on the horizontal edge] of corner 0 top-left, 1 top-right, 2 bottom-left, 3 bottom-right.
static func corner_points(corner: int) -> Array[Vector2]:
	var x := 0.0 if corner % 2 == 0 else 1280.0
	var y := 78.0 if corner < 2 else 720.0
	var dx := SWEEP_SIZE if corner % 2 == 0 else -SWEEP_SIZE
	var dy := SWEEP_SIZE * 0.8 if corner < 2 else -SWEEP_SIZE * 0.8
	return [Vector2(x, y), Vector2(x, y + dy), Vector2(x + dx, y)]

## Starts `count` sweeps, bottom corners first, 0.45 s apart.
static func start_corner_sweeps(s: RefCounted, count: int) -> void:
	var order := [2, 3, 0, 1]
	for i in mini(count, 4):
		var points := corner_points(order[i])
		var a: Vector2 = points[1]
		var b: Vector2 = points[2]
		var direction := (b - a).normalized()
		s.corner_sweeps.append({"corner": order[i], "stage": "warn", "age": -float(i) * 0.45, "from": a - direction * 160.0, "to": b + direction * 160.0, "t": 0.0, "void": 0.0, "tick": 0.0, "points": points})

static func step_corner_sweeps(s: RefCounted, dt: float) -> void:
	for sweep: Dictionary in s.corner_sweeps.duplicate():
		if sweep.stage == "warn":
			sweep.age = float(sweep.age) + dt
			if sweep.age >= SWEEP_WARNING:
				sweep.stage = "dash"; sweep.t = 0.0
				s.event.emit("rush")
				s.shake.emit(14.0, 0.5)
		elif sweep.stage == "dash":
			var length: float = Vector2(sweep.from).distance_to(sweep.to)
			var previous: Vector2 = Vector2(sweep.from).lerp(sweep.to, float(sweep.t))
			sweep.t = minf(1.0, float(sweep.t) + SWEEP_SPEED * dt / length)
			var head: Vector2 = Vector2(sweep.from).lerp(sweep.to, float(sweep.t))
			s.shake.emit(8.0, 0.1)
			# The rush body kills on touch, like every 절단자: only invincibility saves you.
			if Geometry2D.get_closest_point_to_segment(s.player, previous, head).distance_to(s.player) < 34.0: s.hurt(9999.0, true)
			if sweep.t >= 1.0:
				sweep.stage = "void"; sweep.void = SWEEP_VOID
		else:
			sweep.void = float(sweep.void) - dt
			sweep.tick = float(sweep.tick) - dt
			if sweep.tick <= 0.0 and Geometry2D.is_point_in_polygon(s.player, PackedVector2Array(sweep.points)):
				sweep.tick = 0.5
				s.hurt(14.0 * s.threat(0.12))
			if sweep.void <= 0.0: s.corner_sweeps.erase(sweep)

static func advance_attacks(s: RefCounted, dt: float) -> void:
	step_corner_sweeps(s, dt)
	for volley: Dictionary in s.pending_boss_volleys.duplicate():
		volley.delay = float(volley.delay)-dt
		if volley.delay > 0: continue
		var owner: Dictionary = {}
		for e: Dictionary in s.enemies:
			if int(e.id) == int(volley.owner) and e.hp > 0: owner = e; break
		if not owner.is_empty():
			for angle: float in volley.angles:
				var offset: Vector2 = Vector2.from_angle(s.rng.randf()*TAU)*s.rng.randf_range(0,float(owner.radius)*0.34)
				_shot(s,owner,angle+s.rng.randf_range(-0.025,0.025),owner.pos+offset)
			s.effect.emit("boss_barrage",owner.pos,Vector2.ZERO,float(owner.radius)+24)
		s.pending_boss_volleys.erase(volley)
	for hazard: Dictionary in s.boss_hazards.duplicate():
		if s.BossSpecial.persistent(s,hazard,dt): continue
		var owner_alive := false
		for e: Dictionary in s.enemies:
			if int(e.id) == int(hazard.owner) and e.hp > 0: owner_alive = true; break
		if not owner_alive:
			s.boss_hazards.erase(hazard); continue
		var previous := float(hazard.age)
		hazard.age = previous+dt
		if previous < float(hazard.delay) and hazard.age >= hazard.delay: s.event.emit("boss_laser")
		if hazard.age >= hazard.delay and hazard.age < float(hazard.delay)+0.65 and not bool(hazard.hit):
			if s.segment_hits(hazard.from,hazard.to,s.player,8.5+float(hazard.width)/2):
				s.hurt(hazard.damage); hazard.hit = true
		if hazard.age >= float(hazard.delay)+0.65: s.boss_hazards.erase(hazard)
	s.BossSpecial.advance_marks(s,dt)

static func defeated(s: RefCounted, e: Dictionary) -> void:
	if int(e.kind) == 13 and s.mid_boss_defeated_at < 0:
		s.mid_boss_spawned = true
		s.mid_boss_defeated_at = s.elapsed
		s.final_due = s.elapsed+120
		s.encounter_stage = "intermission"
	elif int(e.kind) == 14 and s.final_boss_defeated_at < 0:
		s.final_boss_spawned = true
		s.final_boss_defeated_at = s.elapsed
		if s.surge_time < 0: s.surge_time = s.elapsed
		s.rush_next = s.elapsed+30
		s.encounter_stage = "survival"
	else: return
	s.boss_intro = 0.0
	s.hostile.clear()
	s.boss_hazards.clear(); s.pending_boss_volleys.clear(); s.corner_sweeps.clear()
	s.BossSpecial.clear(s)
	# User request 2026-10-15: the treasure/special chest is gone. A fallen boss showers experience instead:
	# the mid boss is worth 1.5 level-ups, the final boss 3.
	s.drop_boss_experience(e.pos, 2.5 if int(e.kind) == 13 else 5.0)
	# One record per boss, kept for the result screen and so a defeat can never pay out twice.
	s.pending_special_rewards.append({"boss_kind":int(e.kind),"tier":-1,"pos":e.pos,"earned_at":s.elapsed,"claimed":true,"reward":"experience"})
	s.last_boss_kind = int(e.kind)
	s.effect.emit("boss_death", e.pos, Vector2.ZERO, float(e.radius))
	s.shake.emit(14.0, 1.3)
	s.BossFx.death(s)
	s.event.emit("boss_defeated")
	# User request 2026-10-16: the special cards come from the bosses now.
	s.queue_special_draw(3.3) # after the death sequence and the felled card

static func codex_lines(kind: int) -> Array[String]:
	# Boss pattern description without the name line; percentages come from PHASE_THRESHOLDS.
	var lines: Array[String] = []
	var thresholds: Array = PHASE_THRESHOLDS[kind]
	var phases: Array = CODEX_PHASES[kind]
	for i in phases.size():
		var span := "100~%d%%" % roundi(float(thresholds[0])*100) if i == 0 else "%d%% 이하" % roundi(float(thresholds[i-1])*100)
		lines.append("%d단계 (%s): %s" % [i+1,span,phases[i][0]])
		for extra in range(1,phases[i].size()): lines.append(String(phases[i][extra]))
	for line: String in CODEX_CORE: lines.append(line)
	return lines

static func codex_text(kind: int, boss_name: String) -> String:
	# Same string as source panels.py ENEMIES[kind].
	return boss_name+"\n"+"\n".join(codex_lines(kind))

## The alive 절단자 with the least health left (the one shown on the boss bar), or {}.
static func current_rusher(s: RefCounted) -> Dictionary:
	var best: Dictionary = {}
	for enemy: Dictionary in s.enemies:
		if int(enemy.kind) == 26 and enemy.hp > 0 and (best.is_empty() or float(enemy.hp) < float(best.hp)): best = enemy
	return best

## Every living 절단자 in the order they came, for their bars.
static func rushers(s: RefCounted) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for enemy: Dictionary in s.enemies:
		if int(enemy.kind) == 26 and enemy.hp > 0: result.append(enemy)
	return result

static func rusher_count(s: RefCounted) -> int:
	var count := 0
	for enemy: Dictionary in s.enemies:
		if int(enemy.kind) == 26 and enemy.hp > 0: count += 1
	return count

static func status_text(s: RefCounted) -> String:
	var boss := current(s)
	if not boss.is_empty():
		var text := "%s · %d/%d 페이즈 · %d / %d" % [s.meteors[int(boss.kind)].name,int(boss.phase),PHASES[int(boss.kind)],ceili(maxf(0,boss.hp)),ceili(boss.max_hp)]
		if s.BossSpecial.shielded(s,boss): text += " · 코어를 파괴하세요"
		elif boss.overdrive_timer > 0: text += " · 과부하 %d초" % ceili(boss.overdrive_timer)
		return text
	var rusher := current_rusher(s)
	if not rusher.is_empty():
		return "절단자 ×%d · %d / %d · 다음까지 %d초" % [rusher_count(s), ceili(maxf(0,rusher.hp)), ceili(rusher.max_hp), ceili(maxf(0,s.rush_next-s.elapsed))]
	if s.final_boss_defeated_at >= 0:
		return "최종 보스 격파 · 절단자까지 %d초" % ceili(maxf(0,s.rush_next-s.elapsed))
	if s.final_due >= 0: return "최종 보스까지 %d초" % ceili(maxf(0,s.final_due-s.elapsed))
	return "중간 보스까지 %d초" % ceili(maxf(0,MID_BOSS_TIME-s.elapsed))
