extends "res://scripts/ships/ship_module.gd"
## 바이러스 (Virus — 6,000 Coin Ship, 해킹 속성 / 전염·악성코드 디버프형):
## - Fires rapid Data Pulses that apply Malware stacks (up to 5, works on Bosses too!).
## - Each stack increases enemy damage taken (+7%/stack) & slows (-7%/stack) + deals DoT every 0.4s.
## - Contagion on Kill: spreads Malware stacks to the 3 nearest enemies within 260px!
## - Right-Click (강제 실행): detonates ALL Malware stacks on screen for burst + AoE splash!
## - Ultimate (제로데이 붕괴): reverse-hacks EVERY enemy bullet on screen into allied homing data shards + max Malware on all enemies!

const FIRE_RATE := 1.95
const SHOT_DMG := 0.68
const MAX_STACKS := 5
const DOT_TICK := 0.40
const DOT_PER_STACK := 0.18
const VULN_PER_STACK := 0.07
const SPREAD_COUNT := 3
const SPREAD_RADIUS := 260.0
const DETONATE_CD := 4.0
const DETONATE_MULT := 0.78
const DETONATE_SPLASH := 95.0

const ULT_TIME := 3.0
const ULT_SHARD_DMG := 2.80
const REVIVE_RECHARGE := 120.0
const REVIVE_HEALTH := 0.5

const EXCLUDED := ["rebound"]
const KIT := {"excluded_effects": EXCLUDED, "hack_how": "데이터 펄스가 악성코드(최대 5중첩)를 심고 처치 시 주변에 전염시킵니다."}

var stacks: Dictionary = {} # enemy_id -> int (1..max)
var _strain_cd: Dictionary = {} # enemy_id -> float ICD for SU4 max-stack burst
var shards: Array[Dictionary] = [] # reverse-hacked allied homing shards from Ultimate
var _fire_cd := 0.0
var _shot_num := 0
var _dot_cd := DOT_TICK
var _detonate_cd := 0.0
var ult_time := 0.0
var _revive_ready_at := -999.0
var _revive_due := false

func _su(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func own_gun() -> bool:
	return true

func excluded(card: Dictionary) -> bool:
	return String(card.get("effect", "")) in EXCLUDED

func has_ultimate() -> bool:
	return true

func _max_stacks() -> int:
	return (7 if _su("su_virus_strain") else MAX_STACKS) + int(s.meta_trait("mech_virus_cap"))

func _vuln_step() -> float:
	return (0.11 if _su("su_virus_corrode") else VULN_PER_STACK) + float(s.meta_trait("mech_virus_vuln"))

func _apply_malware(enemy: Dictionary, add: int = 1) -> void:
	var eid := int(enemy.id)
	if eid <= 0 or float(enemy.hp) <= 0.0: return
	var cap := _max_stacks()
	var prev := int(stacks.get(eid, 0))
	var next := mini(cap, prev + add)
	stacks[eid] = next
	var vuln := float(next) * _vuln_step()
	enemy.vuln = maxf(float(enemy.get("vuln", 0.0)), vuln)
	enemy.vuln_until = maxf(float(enemy.get("vuln_until", 0.0)), float(s.elapsed) + 4.5)
	enemy.slow_time = maxf(float(enemy.get("slow_time", 0.0)), 2.5)
	# SU4: hitting a max-stacked enemy triggers a 130px bio-shock explosion (0.6s per-enemy ICD)
	if _su("su_virus_strain") and next >= cap and float(_strain_cd.get(eid, 0.0)) <= 0.0:
		_strain_cd[eid] = 0.60
		var ep := Vector2(enemy.pos)
		var bdmg := float(s.attack_damage()) * 1.20
		s.effect.emit("enemy_explosion", ep, Vector2.ZERO, 130.0)
		for other: Dictionary in s.enemies.duplicate():
			if float(other.hp) <= 0.0 or int(other.id) == eid: continue
			if ep.distance_to(Vector2(other.pos)) <= 130.0 + float(other.radius):
				s.Effects.hit(s, "su_virus_strain", other, bdmg, true, true, "blast")

func _detonate_enemy(enemy: Dictionary, mult_scale: float = 1.0, keep_stacks: bool = false) -> bool:
	var eid := int(enemy.id)
	var st := int(stacks.get(eid, 0))
	if st <= 0 or float(enemy.hp) <= 0.0: return false
	var ep := Vector2(enemy.pos)
	var base := float(s.attack_damage()) * DETONATE_MULT * float(st) * mult_scale * (1.5 if _su("su_virus_execute") else 1.0) * (1.0 + float(s.meta_trait("mech_detonate_dmg")))
	s.Effects.hit(s, "main", enemy, base, true, true, "crit")
	s.effect.emit("blast", ep, Vector2.ZERO, DETONATE_SPLASH)
	for other: Dictionary in s.enemies.duplicate():
		if float(other.hp) <= 0.0 or int(other.id) == eid: continue
		if ep.distance_to(Vector2(other.pos)) <= DETONATE_SPLASH + float(other.radius):
			s.Effects.hit(s, "main", other, base * 0.45, true, false, "blast")
	if keep_stacks:
		stacks[eid] = mini(2, st)
	else:
		stacks.erase(eid)
	return true

## Right-Click (강제 실행): detonate ALL Malware stacks on screen simultaneously!
func ship_action(_at: Vector2) -> bool:
	if s.dying or s.over or _detonate_cd > 0.0 or stacks.is_empty(): return false
	_detonate_cd = 2.4 if _su("su_virus_execute") else DETONATE_CD
	var hit_cnt := 0
	var keep := _su("su_virus_execute")
	for e: Dictionary in s.enemies.duplicate():
		if _detonate_enemy(e, 1.0, keep):
			hit_cnt += 1
	if hit_cnt == 0:
		_detonate_cd = 0.3
		return false
	if float(s.stat("perk_virus_20b")) > 0.0:
		s.heal(minf(18.0, 1.5 * float(hit_cnt)))
		var max_sh := float(s.stat("shield"))
		if max_sh > 0.0: s.shield = minf(max_sh, float(s.shield) + minf(18.0, 2.0 * float(hit_cnt)))
	s.event.emit("explosion")
	s.shake.emit(3.0, 0.14)
	return true

func fire(target: Dictionary, dt: float) -> void:
	_fire_cd -= dt
	if _fire_cd > 0.0: return
	var rf := maxf(0.3, float(s.rate_scale()) * float(s.Synergy.crisis_rate(s)))
	_fire_cd = 1.0 / (FIRE_RATE * rf)
	_shot_num += 1
	var p := Vector2(s.player)
	var dir := p.direction_to(Vector2(target.pos))
	if dir.length_squared() < 0.001: dir = Vector2(s.aim)
	if dir.length_squared() < 0.001: dir = Vector2.UP
	dir = dir.normalized()
	s.aim = dir
	var crit: bool = s.rng.randf() < minf(1.0, 0.05 + float(s.stat("crit")))
	var dmg := float(s.attack_damage()) * SHOT_DMG * ((2.0 + 0.01 * float(s.stat("crit_dmg"))) if crit else 1.0)
	var fan := [-0.18, 0.0, 0.18] if (float(s.stat("perk_virus_20a")) > 0.0 and _shot_num % 4 == 0) else [0.0]
	for ang: float in fan:
		var sd := dir.rotated(ang)
		s.fire_bullet(p + sd * 18.0, sd, dmg, int(target.get("id", 0)), false, crit)
		if not s.bullets.is_empty():
			var b: Dictionary = s.bullets[s.bullets.size() - 1]
			b["virus_pulse"] = true
			if fan.size() > 1: b.pierce = maxi(int(b.pierce), 2)
	s.event.emit("shoot")

func on_hit(_bullet: Dictionary, enemy: Dictionary) -> void:
	_apply_malware(enemy, 1)

func on_kill(enemy: Dictionary) -> void:
	var eid := int(enemy.id)
	var st := int(stacks.get(eid, 0))
	stacks.erase(eid)
	_strain_cd.erase(eid)
	if st <= 0: return
	var ep := Vector2(enemy.pos)
	# Tier 30 A perk (연쇄 트로이목마): dying at max stacks triggers free 120% burst!
	if float(s.stat("perk_virus_30a")) > 0.0 and st >= _max_stacks():
		var bdmg := float(s.attack_damage()) * DETONATE_MULT * float(st) * 1.20
		s.effect.emit("enemy_explosion", ep, Vector2.ZERO, 125.0)
		for other: Dictionary in s.enemies.duplicate():
			if float(other.hp) <= 0.0 or int(other.id) == eid: continue
			if ep.distance_to(Vector2(other.pos)) <= 125.0 + float(other.radius):
				s.Effects.hit(s, "perk_virus_30a", other, bdmg, true, true, "blast")
	# Contagion: spread stacks to nearest enemies!
	var spread_r := 340.0 if _su("su_virus_pandemic") else SPREAD_RADIUS
	var spread_n := 5 if _su("su_virus_pandemic") else SPREAD_COUNT
	var extra := 1 if _su("su_virus_pandemic") else 0
	var cands: Array[Dictionary] = []
	for other: Dictionary in s.enemies:
		if float(other.hp) <= 0.0 or int(other.id) == eid: continue
		if ep.distance_squared_to(Vector2(other.pos)) <= spread_r * spread_r:
			cands.append(other)
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return ep.distance_squared_to(Vector2(a.pos)) < ep.distance_squared_to(Vector2(b.pos)))
	for i in mini(spread_n, cands.size()):
		_apply_malware(cands[i], mini(_max_stacks(), st + extra))
		s.effect.emit("chain", ep, Vector2(cands[i].pos), 0.0)

func _hijack_bullets(radius: float = INF) -> int:
	var p := Vector2(s.player)
	var count := 0
	var zd_mult := (2.2 if _su("su_virus_zeroday") else 1.0) * (1.0 + float(s.meta_trait("ult_power")))
	for i in range(s.hostile.size() - 1, -1, -1):
		var h: Dictionary = s.hostile[i]
		var hp_pos := Vector2(h.pos)
		if radius < INF and p.distance_to(hp_pos) > radius: continue
		shards.append({"pos": hp_pos, "vel": -Vector2(h.get("velocity", Vector2.UP)).normalized() * 640.0, "life": 3.0, "dmg_mult": zd_mult})
		s.hostile.remove_at(i)
		count += 1
	return count

func step(dt: float) -> void:
	if _revive_due and not s.dying and not s.over:
		_revive_due = false
		_hijack_bullets(360.0)
		var p := Vector2(s.player)
		for e: Dictionary in s.enemies:
			if float(e.hp) > 0.0 and p.distance_to(Vector2(e.pos)) <= 360.0:
				_apply_malware(e, _max_stacks())
		s.effect.emit("ultimate", p, Vector2.ZERO, 260.0)

	_detonate_cd = maxf(0.0, _detonate_cd - dt)
	for eid: Variant in _strain_cd.keys():
		var left := float(_strain_cd[eid]) - dt
		if left <= 0.0: _strain_cd.erase(eid)
		else: _strain_cd[eid] = left

	# Malware DoT tick
	_dot_cd -= dt * (1.40 if _su("su_virus_corrode") else 1.0)
	if _dot_cd <= 0.0:
		_dot_cd += DOT_TICK
		var dot_base := float(s.attack_damage()) * DOT_PER_STACK * (1.0 + float(s.meta_trait("mech_virus_dot")))
		for e: Dictionary in s.enemies.duplicate():
			var eid := int(e.id)
			var st := int(stacks.get(eid, 0))
			if st <= 0 or float(e.hp) <= 0.0: continue
			s.Effects.hit(s, "main", e, dot_base * float(st), true, false, "")

	# Step reverse-hacked allied homing data shards
	for i in range(shards.size() - 1, -1, -1):
		var sh: Dictionary = shards[i]
		sh.life = float(sh.life) - dt
		var sp := Vector2(sh.pos)
		var tgt: Dictionary = {}
		var best_d := INF
		for e: Dictionary in s.enemies:
			if float(e.hp) <= 0.0 or bool(e.get("untargetable", false)): continue
			var d := sp.distance_squared_to(Vector2(e.pos))
			if d < best_d:
				best_d = d
				tgt = e
		if not tgt.is_empty():
			var desired := sp.direction_to(Vector2(tgt.pos)) * 720.0
			sh.vel = Vector2(sh.vel).lerp(desired, minf(1.0, dt * 11.0))
		sp += Vector2(sh.vel) * dt
		sh.pos = sp
		var hit_done := false
		for e: Dictionary in s.enemies.duplicate():
			if float(e.hp) <= 0.0: continue
			if sp.distance_to(Vector2(e.pos)) <= float(e.radius) + 12.0:
				var dmg := float(s.attack_damage()) * ULT_SHARD_DMG * float(sh.dmg_mult)
				s.Effects.hit(s, "ult", e, dmg, true, true, "crit")
				_apply_malware(e, 2)
				if _su("su_virus_zeroday"):
					_detonate_enemy(e, 0.55, true)
				hit_done = true
				break
		if hit_done or float(sh.life) <= 0.0:
			shards.remove_at(i)

func save_from_death() -> bool:
	if float(s.stat("perk_virus_30b")) <= 0.0 or float(s.elapsed) < _revive_ready_at: return false
	_revive_ready_at = float(s.elapsed) + REVIVE_RECHARGE
	s.hp = maxf(1.0, float(s.max_hp) * REVIVE_HEALTH)
	s._revived()
	_revive_due = true
	return true

func ultimate() -> void:
	ult_time = ULT_TIME
	var hijacked := _hijack_bullets(INF)
	# Also spawn at least 6 baseline zero-day shards if screen had few bullets so ult always hits hard!
	var min_shards := 6
	for k in maxi(0, min_shards - hijacked):
		var ang := float(k) * TAU / float(min_shards)
		shards.append({"pos": Vector2(s.player) + Vector2.from_angle(ang) * 28.0, "vel": Vector2.from_angle(ang) * 640.0, "life": 3.0, "dmg_mult": 1.0 + float(s.meta_trait("ult_power"))})
	for e: Dictionary in s.enemies:
		if float(e.hp) > 0.0:
			_apply_malware(e, _max_stacks())
	if _su("su_virus_zeroday") and hijacked >= 10:
		s.add_ult(20.0)
	s.effect.emit("ultimate", s.player, Vector2.ZERO, 420.0)

func step_ultimate(dt: float) -> void:
	if ult_time > 0.0:
		ult_time = maxf(0.0, ult_time - dt)

func ult_left() -> float:
	return ult_time

func ult_total() -> float:
	return ULT_TIME

func draw_ground(canvas: Node2D) -> void:
	var cap := _max_stacks()
	for e: Dictionary in s.enemies:
		var st := int(stacks.get(int(e.id), 0))
		if st <= 0 or float(e.hp) <= 0.0: continue
		var ep := Vector2(e.pos)
		var r := float(e.radius) + 7.0
		var frac := clampf(float(st) / float(cap), 0.2, 1.0)
		canvas.draw_arc(ep, r, -PI * 0.5, -PI * 0.5 + TAU * frac, 24, Color(0.28, 1.0, 0.58, 0.85), 2.5, true)

func draw(canvas: Node2D, _glows: Array) -> void:
	for sh: Dictionary in shards:
		var p := Vector2(sh.pos)
		var d := Vector2(sh.vel).normalized()
		canvas.draw_line(p - d * 12.0, p + d * 6.0, Color("4dffa8"), 3.5, true)
		canvas.draw_circle(p, 4.5, Color.WHITE)
