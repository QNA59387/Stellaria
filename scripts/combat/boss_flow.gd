extends RefCounted
## Boss lifecycle. Attacks come from the pattern library (BossPatterns picks, BossMoves runs them;
## docs/ai/BOSS_DESIGN.md v2); presentation from BossFx.
const KINDS := [13,14]
## The mid boss comes at two minutes (user rule 2026-10-16) with MID_BOSS_HEALTH; the final boss's first bar has FINAL_BOSS_HEALTH.
const MID_BOSS_TIME := 120.0
const SpecialEnemies = preload("res://scripts/combat/special_enemies.gd")
const MID_BOSS_HEALTH := 10000.0 # user 2026-10-29 (was 5000)
## The final boss's phase 1-2 body has FINAL_BOSS_HEALTH.  Its phase-3 body keeps the separately tuned
## 50,000 health below; raising this value must not scale the evolved form again.
const FINAL_BOSS_HEALTH := 30000.0 # both bars together (user 2026-10-29; was 20000)
const FINAL_BOSS_BARS := 2
const TRANSFORM_TIME := 3.0
## The evolution (user request 2026-10-21): when the first bar empties the final boss bursts, the view
## closes in on it, and it rises as a bigger form with EVOLVED_HEALTH (scaled like its first bar) on a
## field 1.5x as large (RunState.WIDE_FIELD). The evolved form has one phase (3); phase 4 is gone.
const EVOLVE_TIME := 4.2
const EVOLVED_HEALTH := 50000.0 # user 2026-10-29 (was 30000)
const EVOLVED_SIZE := 1.6
## Phase 3's time limit (user request 2026-10-22): after AWAKEN_TIME the boss awakens past its evolution and can no longer be hurt,
## and a closing field (a circle shrinking to nothing over STORM_TIME) kills the ship outside it.
const AWAKEN_TIME := 300.0
const STORM_TIME := 40.0
const BossPatterns = preload("res://scripts/combat/boss_patterns.gd")
const BossMoves = preload("res://scripts/combat/boss_moves.gd")
const BossFinale = preload("res://scripts/combat/boss_finale.gd")
## At most this many 절단자 live at once (user request 2026-10-16); each gets its own bar.
const MAX_RUSHERS := 5 # 2026-10-24: up to five, each with its bar (보통; the difficulty sets it, max_rushers)

## How many 차원 추격자 may be out at once on this run's difficulty (어려움 and 불가능: 10).
static func max_rushers(s: RefCounted) -> int:
	return int(s.Difficulty.value(s, "cutters"))
const COLORS := {13:Color("ff8f5f"),14:Color("ff5a8c")}
const PHASES := {13:2,14:3}
# HP ratios (of the current bar) at which the next phase starts. The phase logic, the HUD markers
# and the codex text all read this one table. The final boss's phase 3 starts with its second bar.
const PHASE_THRESHOLDS := {13:[0.5],14:[0.5]}

## P4-04: Impossible difficulty grants +1 phase to both bosses (mid 2->3, final 3->4).
static func is_impossible(s: RefCounted) -> bool:
	return s != null and s.get("difficulty_id") != null and String(s.difficulty_id) == "impossible"

static func max_phases(s: RefCounted, kind: int) -> int:
	var base := int(PHASES.get(kind, 1))
	return base + 1 if is_impossible(s) else base

static func phase_thresholds(s: RefCounted, kind: int) -> Array:
	if is_impossible(s) and kind == 13:
		return [0.66, 0.33]
	return PHASE_THRESHOLDS.get(kind, [0.5])
# Per phase: attack summary, then optional extra lines (source panels.py ENEMIES).
const CODEX_PHASES := {
	13:[["조준 레이저 · 돌진 · 정지·전환 링 · 표시 폭발 · 약점 노출"],
		["앞 패턴 강화 · 원형 폭발 · 안전한 원 · 소환체 연결"]],
	14:[["나선 · 예측 조준 부채꼴 · 방패 사격 · 추적 분열구 · 약점 노출"],["앞 패턴 강화 · 시계 레이저 · 레이저 격자 · 따라오는 장판"],
		["진화 (체력 30,000 · 넓어진 전장) · 조여오는 경기장 · 도형 탄막 · 중력 우물 · 모서리 쓸기 · 유성 낙하 · 탄막 커튼 · 구역 소멸 · 분신 · 구역 절단"]],
}
## Raised 2026-10-22 (user: shots too weak, no tension): mid boss 32 -> 40, final boss 9 -> 28.
const RANGED_DAMAGE := {13:40.0,14:28.0}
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
	e.special_lock = 0.0
	e.move = 0; e.bar = 1; e.weak = 0.0
	# Clocks of the source's special attacks (BossSpecial.special / core / summon). The pattern library
	# no longer calls them in play, but the helpers and the source-parity snapshots still read them.
	e.special_timer = 6.0; e.core_cycle = 0; e.overdrive_timer = 0.0; e.summon_timer = 5.0; e.mid_barrage_timer = INF
	if int(e.kind) == 14:
		var plates: Array = []
		for i in SpecialEnemies.EYE_PLATE_COUNT: plates.append(SpecialEnemies.EYE_PLATE_HEALTH)
		e.plates = plates

static func begin(s: RefCounted, kind: int) -> Dictionary:
	if kind not in KINDS or fighting(s): return {}
	if (kind == 13 and s.mid_boss_spawned) or (kind == 14 and s.final_boss_spawned): return {}
	if s.ship_module != null: s.ship_module.on_boss_spawning(kind)
	# A clean duel also cancels deferred ordinary spawns and lingering hazards.
	# Do not award kills/discovery for enemies removed by a boss entrance.
	s.enemies.clear(); s.hostile.clear(); s.temporal_summons.clear()
	s.trails.clear(); s.mine_zones.clear(); s.waves.clear(); s.prism_waves.clear()
	s.boss_hazards.clear(); s.pending_boss_volleys.clear(); s.corner_sweeps.clear()
	s.BossSpecial.clear(s)
	s.boss_waiting = 0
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
	_step_dying(s, dt)
	if not s.spawning or fighting(s): return
	# 2026-10-24: when a boss is due, no new meteors come and the boss appears once the ones on the field are destroyed.
	if s.boss_waiting != 0:
		# A meteor that will not die (one that flees, a treasure) must not hold the boss back for ever: after WAIT_LIMIT s it comes
		# anyway and the stragglers are cleared as before.
		s.boss_wait_time = float(s.boss_wait_time) + dt
		if _field_clear(s) or float(s.boss_wait_time) >= WAIT_LIMIT: begin(s, s.boss_waiting)
		return
	if not s.mid_boss_spawned and s.elapsed >= MID_BOSS_TIME:
		_call(s, 13)
	elif s.final_due >= 0 and not s.final_boss_spawned and s.elapsed >= s.final_due:
		_call(s, 14)
	elif s.final_boss_defeated_at >= 0 and s.elapsed >= s.rush_next and s.has_spawn_slot() and rusher_count(s) < max_rushers(s):
		var cutter: Dictionary = s.spawn_enemy(Vector2.INF,26)
		# Arrival gaps: 30, 25, 20, 15, 10, 5, 5... The first arrival after
		# a 5-second gap is 110k; each successful arrival thereafter adds 10k.
		# A full field does not consume a tier.
		var growth_steps := maxi(0, int(s.rush_spawned) - 4)
		var extra_health := 10000.0 * float(growth_steps)
		cutter.max_hp = (100000.0 + extra_health) * float(s.Difficulty.value(s, "cutter_hp")) # 쉬움: half (it was lost here)
		cutter.hp = cutter.max_hp
		cutter.radius = float(cutter.radius) * (1.0 + 0.01 * float(growth_steps))
		cutter.boss = true
		cutter.cutter_growth = growth_steps
		# User request 2026-10-15: the first comes 30 s after the final boss falls, then the gap shrinks by
		# 5 s each time (30, 25, 20, 15, 10, 5) and stays at 5 s.
		s.rush_spawned += 1
		s.rush_next = s.elapsed+maxf(float(s.Difficulty.value(s, "cutter_gap")),30.0-5.0*float(s.rush_spawned))
		s.event.emit("rush_arrive")

const WAIT_LIMIT := 25.0
static func _call(s: RefCounted, kind: int) -> void:
	if _field_clear(s): begin(s, kind)
	else:
		s.boss_waiting = kind
		s.boss_wait_time = 0.0

## No meteor left that counts (the treasure meteor does not).
static func _field_clear(s: RefCounted) -> bool:
	for enemy: Dictionary in s.enemies:
		if enemy.hp > 0 and int(enemy.kind) != 24: return false
	return true

## The staged death (2026-10-24): for DEATH_BODY s the body whitens and trembles while the camera closes in; then it bursts, the
## experience scatters all round and the 격파 card shows.
const DEATH_BODY := 3.2
static func _step_dying(s: RefCounted, dt: float) -> void:
	if s.boss_dying.is_empty(): return
	s.boss_dying.t = float(s.boss_dying.t) + dt
	var u: float = clampf(float(s.boss_dying.t) / DEATH_BODY, 0.0, 1.0)
	s.shake.emit(2.0 + 9.0 * u * u, 0.1)
	if float(s.boss_dying.t) < DEATH_BODY: return
	var at: Vector2 = s.boss_dying.pos
	s.drop_boss_experience(at, float(s.boss_dying.levels), 2.6)
	s.effect.emit("boss_burst", at, Vector2.ZERO, float(s.boss_dying.radius))
	s.shake.emit(16.0, 0.9)
	s.event.emit("boss_defeated")
	s.boss_dying = {}

static func step(s: RefCounted, e: Dictionary, dt: float, raw_dt: float) -> void:
	e.phase_flash = maxf(0,float(e.phase_flash)-raw_dt)
	e.special_lock = maxf(0,float(e.special_lock)-raw_dt)
	e.attack = float(e.attack)-dt
	e.weak = maxf(0.0,float(e.get("weak",0.0))-raw_dt)
	e.imp_invuln = maxf(0.0,float(e.get("imp_invuln",0.0))-raw_dt)
	e.transform = maxf(0.0,float(e.get("transform",0.0))-raw_dt)
	e.evolve = maxf(0.0,float(e.get("evolve",0.0))-raw_dt)
	if int(e.kind) == 14:
		BossFinale.sample_damage(s,e)
		if BossFinale.step(s,e,raw_dt): return
		if bool(e.get("evolved", false)) and float(e.evolve) <= 0.0: _phase_three_clock(s,e,raw_dt)
	if s.BossFx.transforming(e): return
	var next: int = int(e.phase)
	var limit := max_phases(s, int(e.kind))
	var ratio: float = float(e.hp) / maxf(1.0, float(e.max_hp))
	if is_impossible(s):
		if int(e.kind) == 13:
			if int(e.phase) == 1 and ratio <= 0.66: next = 2
			elif int(e.phase) == 2 and ratio <= 0.33: next = 3
		elif int(e.kind) == 14:
			if int(e.phase) == 1 and ratio <= 0.5: next = 2
			elif int(e.phase) == 3 and bool(e.get("evolved", false)) and ratio <= 0.5: next = 4
	elif int(e.phase) in [1,3] and int(e.phase) < limit and ratio <= float(PHASE_THRESHOLDS[int(e.kind)][0]):
		next = int(e.phase) + 1
	if next != int(e.phase):
		e.attack = 0.6
		e.speed *= 1.28 if int(e.kind) == 14 and next == 2 else 1.18
		e.phase_flash = 1.5 if int(e.kind) == 13 else 1.7
		e.phase = next; s.hostile.clear()
		_cancel_move(s,e)
		s.effect.emit("boss_phase",e.pos,Vector2.ZERO,float(e.radius)*2)
		s.event.emit("boss_phase")
		s.BossFx.phase_up(s,e,next)
	var inside: bool = s.play_rect().has_point(e.pos)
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
		var desired: Vector2 = Vector2.ZERO if e.warning > 0 or e.laser > 0 or e.special_lock > 0 else Vector2(e.pos).direction_to(s.nearest_pilot_pos(Vector2(e.pos)))*float(e.speed)
		s.SpecialEnemies.drift(e,desired,dt,0.85)
	e.rotation += raw_dt*0.3
	var warning_dt := raw_dt*maxf(0.3,1.0-s.stat("slow"))
	_step_patterns(s,e,ready,warning_dt,raw_dt)

## The pattern loop (design section 1): when the boss is ready and rested, BossPatterns picks the
## next pattern; BossMoves telegraphs it, fires it and lets it play out, then the boss rests.
static func _step_patterns(s: RefCounted, e: Dictionary, ready: bool, warning_dt: float, raw_dt: float) -> void:
	if float(e.dash) > 0: return
	if int(e.get("move",0)) != 0:
		if float(e.warning) > 0:
			e.warning = maxf(0,float(e.warning)-warning_dt)
			BossMoves.windup(s,e,warning_dt)
			if float(e.warning) <= 0: BossMoves.fire(s,e)
			return
		# A pattern restored at its first active frame can have `move` but not yet
		# `move_left` (and zero-length telegraphs reach here immediately). Start it
		# once instead of indexing a missing Dictionary key.
		if not e.has("move_left"): BossMoves.fire(s,e)
		e["move_left"] = float(e.get("move_left", 0.0)) - raw_dt
		BossMoves.during(s,e,raw_dt)
		if float(e.get("move_left", 0.0)) <= 0: BossMoves.finish(s,e)
		return
	if e.attack <= 0 and ready:
		BossMoves.begin(s,e,BossPatterns.next(s.rng,e,int(e.phase),is_impossible(s)))

## The evolved form's clock: at AWAKEN_TIME it awakens (no damage gets through any more) and the closing field starts to shrink
## round the middle of the field; outside it the ship loses a quarter of its health a second, through the shield.
static func _phase_three_clock(s: RefCounted, e: Dictionary, dt: float) -> void:
	e.p3_time = float(e.get("p3_time", 0.0)) + dt
	if float(e.p3_time) >= AWAKEN_TIME and not bool(e.get("awakened", false)):
		e.awakened = true
		s.effect.emit("boss_phase", e.pos, Vector2.ZERO, float(e.radius) * 3.0)
		s.event.emit("boss_roar")
		s.shake.emit(10.0, 0.6)
	# 2026-10-24: like a closing ring, from the start of phase 3 the usable field shrinks toward the middle and is gone when the
	# clock reaches 0 (the clock itself kills nobody; the field does).
	var left: float = clampf(1.0 - float(e.p3_time) / AWAKEN_TIME, 0.0, 1.0)
	var field: Rect2 = s.field
	s.storm = {"pos": field.get_center(), "radius": field.size.length() * 0.5 * left}
	if not s.dying and not s.over:
		if s.is_multi_pilot():
			for p: RefCounted in s.pilots:
				if not bool(p.is_alive()) or float(p.ice_stasis) > 0.0: continue
				if Vector2(p.pos).distance_to(field.get_center()) > float(s.storm.radius):
					var p_drain: float = float(p.max_hp) * 0.25 * dt
					if int(p.index) == 0:
						if float(s.hp) > p_drain: s.hp = float(s.hp) - p_drain
						else:
							s.invincible = 0.0; s.ult_fortress = 0.0; s.phase_charges = 0
							s.hurt(float(s.hp) + 1.0, true)
					else:
						if float(p.hp) > p_drain: p.hp = float(p.hp) - p_drain
						else:
							p.invincible = 0.0; p.ult_fortress = 0.0; p.phase_charges = 0
							s.hurt_pilot(p, float(p.hp) + 1.0, true)
		elif float(s.ice_stasis) <= 0.0 and Vector2(s.player).distance_to(field.get_center()) > float(s.storm.radius):
			# A steady drain, not a hit: no invincibility frames, and the last of it kills.
			var drain: float = float(s.max_hp) * 0.25 * dt
			if float(s.hp) > drain: s.hp = float(s.hp) - drain
			else:
				s.invincible = 0.0; s.ult_fortress = 0.0; s.phase_charges = 0
				s.hurt(float(s.hp) + 1.0, true)

## Seconds left before the awakening (-1 when it does not apply).
static func time_left(e: Dictionary) -> float:
	if int(e.get("kind", 0)) != 14 or not bool(e.get("evolved", false)): return -1.0
	return maxf(0.0, AWAKEN_TIME - float(e.get("p3_time", 0.0)))

## Stops the running pattern (phase change, transformation).
static func _cancel_move(s: RefCounted, e: Dictionary) -> void:
	e.move = 0; e.warning = 0.0; e.dash = 0.0; e.special_lock = 0.0
	s.BossFx.end_charge(s)

## Called when a boss's health reaches 0, before it is removed. True keeps it alive: the final
## boss's first bar ends in its transformation (the second bar starts full, phase 3), and its second
## bar the first time in the last stand with the healing crystals (BossFinale).
static func intercept_death(s: RefCounted, e: Dictionary) -> bool:
	if int(e.kind) != 14: return false
	# The evolved form's bar empty: the fight ends (user request 2026-10-22: no healing-crystal last stand any more).
	if int(e.get("bar",1)) >= FINAL_BOSS_BARS: return false
	e.bar = int(e.get("bar",1))+1
	e.max_hp = float(e.max_hp) * EVOLVED_HEALTH / FINAL_BOSS_HEALTH
	e.hp = e.max_hp; e.ghost = e.max_hp
	e.erase("ult_origin"); e.erase("ult_cut") # a new body: earlier cuts of its maximum do not carry over
	e.radius = float(e.radius) * EVOLVED_SIZE
	e.evolved = true; e.evolve = EVOLVE_TIME; e.evolve_at = e.pos
	e.execution_break = true # a false execution begins, freezes, then becomes the awakening
	e.evolve_from = 1.0 / EVOLVED_SIZE # the body grows into its new size during the evolution (BossFx._transform_pose)
	e.phase = 3; e.attack = EVOLVE_TIME+0.8
	_cancel_move(s,e)
	s.field = s.WIDE_FIELD
	s.BossFx.start_transform(s,e,EVOLVE_TIME)
	s.BossFx.play(e,"transform",EVOLVE_TIME)
	s.effect.emit("boss_phase",e.pos,Vector2.ZERO,float(e.radius)*3)
	s.event.emit("boss_phase")
	s.event.emit("boss_roar")
	return true

static func _shot(s: RefCounted, e: Dictionary, angle: float, origin: Vector2 = Vector2.INF) -> Dictionary:
	if s.hostile.size() >= 240: return {}
	var speed := BULLET_BASE_SPEED*(1.0+minf(1.0,s.elapsed/600.0))*0.30
	var shot := {"pos":e.pos if origin == Vector2.INF else origin,
		"velocity":Vector2.from_angle(angle)*speed,
		"damage":RANGED_DAMAGE[int(e.kind)]*s.threat(0.12),
		"radius":5.0,"source":int(e.kind),"age":0.0,"owner":int(e.id)}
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

## ---- Corner sweeps (final boss, user request 2026-10-16): a rush body wipes a screen corner and the corner stays deadly for a while.
const SWEEP_WARNING := 1.4
const SWEEP_SPEED := 4200.0
const SWEEP_SIZE := 330.0
const SWEEP_VOID := 3.2

## [corner point, point on the vertical edge, point on the horizontal edge] of corner 0 top-left, 1 top-right, 2 bottom-left, 3 bottom-right.
static func corner_points(corner: int, area: Rect2 = Rect2(0, 78, 1280, 642)) -> Array[Vector2]:
	var k := area.size.x / 1280.0
	var x := area.position.x if corner % 2 == 0 else area.end.x
	var y := area.position.y if corner < 2 else area.end.y
	var dx := SWEEP_SIZE * k if corner % 2 == 0 else -SWEEP_SIZE * k
	var dy := SWEEP_SIZE * 0.8 * k if corner < 2 else -SWEEP_SIZE * 0.8 * k
	return [Vector2(x, y), Vector2(x, y + dy), Vector2(x + dx, y)]

## Starts `count` sweeps, bottom corners first, 0.45 s apart.
static func start_corner_sweeps(s: RefCounted, count: int) -> void:
	var order := [2, 3, 0, 1]
	for i in mini(count, 4):
		var points := corner_points(order[i], s.attack_rect())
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
			s.hurt_pilots_on_segment(previous, head, maxf(0.0, 34.0 - s.hit_radius()), 9999.0, true)
			if sweep.t >= 1.0:
				sweep.stage = "void"; sweep.void = SWEEP_VOID
		else:
			sweep.void = float(sweep.void) - dt
			sweep.tick = float(sweep.tick) - dt
			if sweep.tick <= 0.0 and s.hurt_pilots_in_polygon(PackedVector2Array(sweep.points), 14.0 * s.threat(0.12)) > 0:
				sweep.tick = 0.5
			if sweep.void <= 0.0: s.corner_sweeps.erase(sweep)

static func advance_attacks(s: RefCounted, dt: float) -> void:
	step_corner_sweeps(s, dt)
	BossMoves.advance(s, dt)
	BossMoves.trace_marks(s)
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
		BossMoves.follow_laser(s,hazard,s.BossSpecial.owner(s,int(hazard.owner)))
		var previous := float(hazard.age)
		hazard.age = previous+dt
		if previous < float(hazard.delay) and hazard.age >= hazard.delay: s.event.emit("boss_laser")
		if hazard.age >= hazard.delay and hazard.age < float(hazard.delay)+0.65:
			if s.is_multi_pilot():
				var h_set: Dictionary = hazard.get("hit_pilots", {})
				if not s.pilot0_downed and not h_set.has(0) and s.segment_hits(hazard.from,hazard.to,s.hit_center(),s.hit_radius()+float(hazard.width)/2):
					s.Parry.laser(s, int(hazard.owner), hazard)
					var taken: bool = s.ship_module != null and s.ship_module.on_laser(int(hazard.owner), hazard)
					if not taken: s.hurt(hazard.damage)
					h_set[0] = true
				for wi in range(1, s.pilots.size()):
					if h_set.has(wi): continue
					var wp: RefCounted = s.pilots[wi]
					if bool(wp.is_alive()) and s.segment_hits(hazard.from, hazard.to, Vector2(wp.hit_center()), float(wp.hit_radius()) + float(hazard.width) / 2.0):
						s.hurt_pilot(wp, float(hazard.damage))
						h_set[wi] = true
				hazard.hit_pilots = h_set
			elif not bool(hazard.hit) and s.segment_hits(hazard.from,hazard.to,s.hit_center(),s.hit_radius()+float(hazard.width)/2):
				s.Parry.laser(s, int(hazard.owner), hazard) # 빙결 반사탄: an ice lance back at the boss (the open parry blocks the hit)
				var taken: bool = s.ship_module != null and s.ship_module.on_laser(int(hazard.owner), hazard)
				if not taken: s.hurt(hazard.damage)
				hazard.hit = true
		if hazard.age >= float(hazard.delay)+0.65: s.boss_hazards.erase(hazard)
	s.BossSpecial.advance_marks(s,dt)

static func defeated(s: RefCounted, e: Dictionary) -> void:
	if int(e.kind) == 13 and s.mid_boss_defeated_at < 0:
		s.mid_boss_spawned = true
		s.mid_boss_defeated_at = s.elapsed
		s.final_due = s.elapsed+120
		s.encounter_stage = "intermission"
	elif int(e.kind) == 14 and s.final_boss_defeated_at < 0:
		s.field = s.SCREEN # the wide field ends with the evolved boss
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
	# The boss's mini 절단자 go with it (they are its summons, not the survival 절단자).
	s.enemies = s.enemies.filter(func(other: Dictionary) -> bool: return not other.has("mini_cutter"))
	# User request 2026-10-15: the treasure/special chest is gone. A fallen boss showers experience instead:
	# the mid boss is worth 1.5 level-ups, the final boss 3.
	# The defeated body is presented at the screen centre, independent of where the killing shot landed.
	var death_centre: Vector2 = s.SCREEN.get_center()
	s.boss_dying = {"pos": death_centre, "from": Vector2(e.pos), "radius": float(e.radius), "levels": 2.5 if int(e.kind) == 13 else 5.0, "t": 0.0}
	# One record per boss, kept for the result screen and so a defeat can never pay out twice.
	s.pending_special_rewards.append({"boss_kind":int(e.kind),"tier":-1,"pos":e.pos,"earned_at":s.elapsed,"claimed":true,"reward":"experience"})
	s.last_boss_kind = int(e.kind)
	s.last_dead_boss = e.duplicate(true)
	s.last_dead_boss.pos = death_centre
	s.effect.emit("boss_death", death_centre, Vector2.ZERO, float(e.radius))
	s.shake.emit(14.0, 1.3)
	s.BossFx.death(s)
	# User request 2026-10-16: the special cards come from the bosses now.
	s.queue_special_draw(DEATH_BODY + 3.0) # after the death sequence and the felled card

static func codex_lines(kind: int) -> Array[String]:
	# Boss pattern description without the name line; percentages come from PHASE_THRESHOLDS.
	var lines: Array[String] = []
	var half := roundi(float(PHASE_THRESHOLDS[kind][0])*100)
	var phases: Array = CODEX_PHASES[kind]
	for i in phases.size():
		# Two phases per bar: the first from full to the threshold, the second below it.
		var span := "100~%d%%" % half if i % 2 == 0 else "%d%% 이하" % half
		if kind == 14: span = "막대 %d · %s" % [i / 2 + 1, span] if i < 2 else "막대 2 · 진화형"
		lines.append("%d단계 (%s): %s" % [i+1,span,phases[i][0]])
		for extra in range(1,phases[i].size()): lines.append(String(phases[i][extra]))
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
		if int(boss.kind) == 14: text += " · 막대 %d/%d" % [int(boss.get("bar",1)),FINAL_BOSS_BARS]
		return text
	var rusher := current_rusher(s)
	if not rusher.is_empty():
		return "다음 차원 추격자까지 %d초" % ceili(maxf(0,s.rush_next-s.elapsed))
	if s.final_boss_defeated_at >= 0:
		return "차원 추격자까지 %d초" % ceili(maxf(0,s.rush_next-s.elapsed))
	if s.boss_waiting != 0:
		# Past 0 the boss waits for the field to clear (at most WAIT_LIMIT s): say so instead of a stuck 0 (2026-10-30 GPT patch).
		var wait_left := maxi(0, ceili(WAIT_LIMIT - float(s.boss_wait_time)))
		return "%s 등장 대기 · 전장 정리 (최대 %d초)" % ["중간 보스" if int(s.boss_waiting) == 13 else "최종 보스", wait_left]
	if s.final_due >= 0:
		var final_left := ceili(s.final_due - s.elapsed)
		return "최종 보스 접근 중" if final_left <= 0 else "최종 보스까지 %d초" % final_left
	var mid_left := ceili(MID_BOSS_TIME - s.elapsed)
	return "중간 보스 접근 중" if mid_left <= 0 else "중간 보스까지 %d초" % mid_left
