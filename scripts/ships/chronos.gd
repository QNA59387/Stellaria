extends "res://scripts/ships/ship_module.gd"
## 크로노스 (Chronos — 600★ Gem Ship, 빙결 속성 / 과거 분신 & 시간 역행형):
## - Records player's path & aim over the last 6.5s.
## - A glowing Past Clone (3.0s behind) mirrors your movements & fires synchronized chrono-ice bolts!
## - Right-Click (시간 도약): swaps positions with your 3s Past Clone (+0.3s invuln + frost burst at both spots)!
## - Ultimate (시간 역행 루프, 6.0s): activates BOTH 3s-ago & 6s-ago clones (3 ships firing!) AND every non-boss
##   enemy hit rewinds over 0.5s back to its 1.0s-ago position/state (HP stays reduced!) while pulling its fired
##   bullets back into it and erasing them!

const FIRE_RATE := 1.85
const SHOT_DMG := 0.88
const CLONE_DELAY := 3.0
const CLONE2_DELAY := 6.0
const CLONE_SHARE := 0.65
const SAMPLE_STEP := 0.05
const MAX_HISTORY := 140 # 7.0 seconds at 20Hz
const SWAP_CD := 3.5
const SWAP_NOVA_R := 115.0
const SWAP_NOVA_DMG := 1.30

const ULT_TIME := 6.0
const REWIND_LOOKBACK := 1.0
const REWIND_DURATION := 0.50
const REWIND_ICD := 1.25
const REVIVE_RECHARGE := 120.0
const REVIVE_HEALTH := 0.5

const EXCLUDED := ["rebound"]
const KIT := {"excluded_effects": EXCLUDED}

var history: Array[Dictionary] = [] # [{t, pos, aim}]
var _sample_cd := 0.0
var _fire_cd := 0.0
var _swap_cd := 0.0
var _swap_haste := 0.0
var ult_time := 0.0
var ult_total_time := ULT_TIME
var _enemy_hist: Dictionary = {} # enemy_id -> Array[{t, pos}] (last 1.2s)
var _rewinding: Dictionary = {} # enemy_id -> {from, to, left, dur}
var _rewind_icd: Dictionary = {} # enemy_id -> float cooldown
var _rewound_bullets: Array[Dictionary] = [] # visual pulled-back enemy bullets: [{pos, target, life, max_life}]
var _player_hit_at: Dictionary = {} # enemy_id -> elapsed (for perk_chronos_20a crossfire)
var _clone_hit_at: Dictionary = {} # enemy_id -> elapsed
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

func rate_factor() -> float:
	return 1.25 if _swap_haste > 0.0 else 1.0

func _clone_sample(delay: float) -> Dictionary:
	if history.is_empty():
		return {"pos": Vector2(s.player), "aim": Vector2(s.aim)}
	var wanted := float(s.elapsed) - delay
	var best: Dictionary = history[0]
	for entry: Dictionary in history:
		if float(entry.t) <= wanted:
			best = entry
		else:
			break
	return best

func clone_pos(delay: float = CLONE_DELAY) -> Vector2:
	return Vector2(_clone_sample(delay).pos)

func _active_delays() -> Array[float]:
	var out: Array[float] = [CLONE_DELAY]
	if ult_time > 0.0:
		out.append(CLONE2_DELAY)
	elif _su("su_chronos_paradox"):
		out.append(5.0)
	return out

func _frost_nova(at: Vector2, radius: float, mult: float) -> void:
	var dmg := float(s.attack_damage()) * mult
	s.effect.emit("ice_nova", at, Vector2.ZERO, radius)
	for e: Dictionary in s.enemies.duplicate():
		if float(e.hp) <= 0.0: continue
		if at.distance_to(Vector2(e.pos)) <= radius + float(e.radius):
			s.Effects.hit(s, "main", e, dmg, true, true, "")
			if int(e.kind) not in [13, 14]:
				s.Freeze.freeze(s, e, 1.5)

## Right-Click (시간 도약): swap positions with 3s Past Clone!
func ship_action(_at: Vector2) -> bool:
	if s.dying or s.over or _swap_cd > 0.0 or history.size() < 4: return false
	_swap_cd = 2.0 if _su("su_chronos_swap") else SWAP_CD
	var old_pos := Vector2(s.player)
	var dest := clone_pos(CLONE_DELAY)
	var bounds: Rect2 = s.player_bounds()
	s.player = dest.clamp(bounds.position, bounds.end)
	s.invincible = maxf(float(s.invincible), 0.50 if _su("su_chronos_swap") else 0.30)
	if _su("su_chronos_swap"): _swap_haste = 2.5
	if float(s.stat("perk_chronos_20b")) > 0.0:
		var max_sh := float(s.stat("shield"))
		if max_sh > 0.0: s.shield = minf(max_sh, float(s.shield) + 18.0)
		s.stamina = minf(float(s.max_stamina()), float(s.stamina) + float(s.CELL) * 0.5)
	_frost_nova(old_pos, SWAP_NOVA_R, SWAP_NOVA_DMG)
	_frost_nova(Vector2(s.player), SWAP_NOVA_R, SWAP_NOVA_DMG)
	s.event.emit("teleport")
	s.feedback.emit("phase", s.player)
	return true

func _fire_from(origin: Vector2, target: Dictionary, share: float, is_clone: bool) -> void:
	var dir := origin.direction_to(Vector2(target.pos))
	if dir.length_squared() < 0.001: dir = Vector2(s.aim)
	if dir.length_squared() < 0.001: dir = Vector2.UP
	dir = dir.normalized()
	if not is_clone: s.aim = dir
	var crit: bool = s.rng.randf() < minf(1.0, 0.05 + float(s.stat("crit")))
	var lance := is_clone and float(s.stat("perk_chronos_30a")) > 0.0
	var dmg := float(s.attack_damage()) * SHOT_DMG * share * (1.35 if lance else 1.0) * ((2.0 + 0.01 * float(s.stat("crit_dmg"))) if crit else 1.0)
	var angles := [-0.10, 0.10] if (is_clone and _su("su_chronos_echo")) else [0.0]
	for ang: float in angles:
		var sd := dir.rotated(ang)
		s.fire_bullet(origin + sd * 14.0, sd, dmg, int(target.get("id", 0)), is_clone, crit)
		if not s.bullets.is_empty():
			var b: Dictionary = s.bullets[s.bullets.size() - 1]
			b["chronos_clone"] = is_clone
			if lance: b.pierce = maxi(int(b.pierce), 3)

func fire(target: Dictionary, dt: float) -> void:
	_fire_cd -= dt
	if _fire_cd > 0.0: return
	var rf := maxf(0.3, float(s.rate_scale()) * rate_factor() * float(s.Synergy.crisis_rate(s)))
	_fire_cd = 1.0 / (FIRE_RATE * rf)
	_fire_from(Vector2(s.player), target, 1.0, false)
	var base_clone_share := (0.95 if _su("su_chronos_echo") else CLONE_SHARE) + float(s.meta_trait("mech_clone_dmg"))
	if ult_time > 0.0: base_clone_share = maxf(1.0, base_clone_share)
	var delays := _active_delays()
	for idx in delays.size():
		var sh := base_clone_share if idx == 0 else (1.0 if ult_time > 0.0 else 0.55)
		_fire_from(clone_pos(delays[idx]), target, sh, true)
	s.event.emit("shoot")

func damage_factor(_bullet: Dictionary, enemy: Dictionary) -> float:
	var m := 1.0
	if _su("su_chronos_frost") and (float(enemy.get("slow_time", 0.0)) > 0.0 or float(enemy.get("freeze_time", 0.0)) > 0.0):
		m *= 1.30
	if _su("su_chronos_singularity") and float(enemy.get("chronos_rewound_until", -1.0)) > float(s.elapsed):
		m *= 1.45
	return m

func on_hit(bullet: Dictionary, enemy: Dictionary) -> void:
	var eid := int(enemy.id)
	if eid <= 0 or float(enemy.hp) <= 0.0: return
	if _su("su_chronos_frost"):
		enemy.slow_time = maxf(float(enemy.get("slow_time", 0.0)), 2.0)
	# Tier 20 A perk (시간 교차 사격): player + clone hitting same enemy within 1.0s triggers 140% shatter hit!
	if float(s.stat("perk_chronos_20a")) > 0.0:
		var now := float(s.elapsed)
		if bool(bullet.get("chronos_clone", false)):
			_clone_hit_at[eid] = now
			if now - float(_player_hit_at.get(eid, -99.0)) <= 1.0:
				_player_hit_at.erase(eid)
				s.Effects.hit(s, "perk_chronos_20a", enemy, float(s.attack_damage()) * 1.40, true, false, "crit")
		else:
			_player_hit_at[eid] = now
			if now - float(_clone_hit_at.get(eid, -99.0)) <= 1.0:
				_clone_hit_at.erase(eid)
				s.Effects.hit(s, "perk_chronos_20a", enemy, float(s.attack_damage()) * 1.40, true, false, "crit")
	# Ultimate Rewind: non-boss enemies hit during ult rewind over 0.5s back to their 1.0s-ago position (HP NOT restored!)
	# and pull their nearby fired bullets back into them!
	if ult_time > 0.0 and int(enemy.kind) not in [13, 14, 26]:
		if not _rewinding.has(eid) and float(_rewind_icd.get(eid, 0.0)) <= 0.0:
			var target_pos := _enemy_past_pos(eid, Vector2(enemy.pos))
			_rewinding[eid] = {"from": Vector2(enemy.pos), "to": target_pos, "left": REWIND_DURATION, "dur": REWIND_DURATION}
			_rewind_icd[eid] = REWIND_ICD
			enemy["chronos_rewound_until"] = float(s.elapsed) + REWIND_DURATION + 2.0
			# Cancel enemy attack windup & pull its nearby fired bullets back into the enemy!
			if enemy.has("warning"): enemy.warning = 0.0
			if enemy.has("dash"): enemy.dash = 0.0
			var epos := Vector2(enemy.pos)
			for i in range(s.hostile.size() - 1, -1, -1):
				var h: Dictionary = s.hostile[i]
				var same_owner := int(h.get("owner_id", -1)) == eid
				var near_fired := Vector2(h.pos).distance_squared_to(epos) <= 170.0 * 170.0
				if same_owner or near_fired:
					_rewound_bullets.append({"pos": Vector2(h.pos), "target": target_pos, "life": REWIND_DURATION, "max_life": REWIND_DURATION, "eid": eid})
					s.hostile.remove_at(i)

func _enemy_past_pos(eid: int, fallback: Vector2) -> Vector2:
	var arr: Variant = _enemy_hist.get(eid)
	if arr is not Array or (arr as Array).is_empty(): return fallback
	var wanted := float(s.elapsed) - REWIND_LOOKBACK
	var best: Vector2 = Vector2((arr as Array)[0].pos)
	for entry: Dictionary in (arr as Array):
		if float(entry.t) <= wanted:
			best = Vector2(entry.pos)
		else:
			break
	return best

func step(dt: float) -> void:
	if _revive_due and not s.dying and not s.over:
		_revive_due = false
		var dest := clone_pos(CLONE_DELAY)
		var bounds: Rect2 = s.player_bounds()
		s.player = dest.clamp(bounds.position, bounds.end)
		s.invincible = maxf(float(s.invincible), 1.5)
		_frost_nova(Vector2(s.player), 220.0, 2.2)

	_swap_cd = maxf(0.0, _swap_cd - dt)
	_swap_haste = maxf(0.0, _swap_haste - dt)

	# Record player history at 20Hz + lightweight 1.0s position history for non-boss enemies
	_sample_cd -= dt
	if _sample_cd <= 0.0:
		_sample_cd += SAMPLE_STEP
		history.append({"t": float(s.elapsed), "pos": Vector2(s.player), "aim": Vector2(s.aim)})
		while history.size() > MAX_HISTORY:
			history.pop_front()
		var live_ids := {}
		for e: Dictionary in s.enemies:
			if float(e.hp) <= 0.0 or int(e.kind) in [13, 14, 26]: continue
			var eid := int(e.id)
			live_ids[eid] = true
			if not _rewinding.has(eid):
				var arr: Array = _enemy_hist.get(eid, [])
				arr.append({"t": float(s.elapsed), "pos": Vector2(e.pos)})
				while arr.size() > 26: arr.pop_front()
				_enemy_hist[eid] = arr
		for eid: Variant in _enemy_hist.keys():
			if not live_ids.has(eid): _enemy_hist.erase(eid)

	# Step active enemy rewinds (0.5s smooth rollback to 1.0s-ago position, HP untouched!)
	for eid: Variant in _rewind_icd.keys():
		var left := float(_rewind_icd[eid]) - dt
		if left <= 0.0: _rewind_icd.erase(eid)
		else: _rewind_icd[eid] = left
	for eid: Variant in _rewinding.keys():
		var rw: Dictionary = _rewinding[eid]
		rw.left = float(rw.left) - dt
		var ratio := clampf(1.0 - float(rw.left) / maxf(0.01, float(rw.dur)), 0.0, 1.0)
		for e: Dictionary in s.enemies:
			if int(e.id) == int(eid) and float(e.hp) > 0.0:
				e.pos = Vector2(rw.from).lerp(Vector2(rw.to), ratio)
				e.velocity = Vector2.ZERO
				break
		if float(rw.left) <= 0.0:
			_rewinding.erase(eid)

	# Step rewound bullet visuals (SU5 explodes on arrival!)
	for i in range(_rewound_bullets.size() - 1, -1, -1):
		var rb: Dictionary = _rewound_bullets[i]
		rb.life = float(rb.life) - dt
		var t := clampf(1.0 - float(rb.life) / maxf(0.01, float(rb.max_life)), 0.0, 1.0)
		rb.cur = Vector2(rb.pos).lerp(Vector2(rb.target), t)
		if float(rb.life) <= 0.0:
			if _su("su_chronos_singularity"):
				var tp := Vector2(rb.target)
				var bdmg := float(s.attack_damage()) * 1.10
				s.effect.emit("spark", tp, Vector2.ZERO, 60.0)
				for e: Dictionary in s.enemies.duplicate():
					if float(e.hp) > 0.0 and tp.distance_to(Vector2(e.pos)) <= 65.0 + float(e.radius):
						s.Effects.hit(s, "su_chronos_singularity", e, bdmg, true, false, "blast")
			_rewound_bullets.remove_at(i)

func save_from_death() -> bool:
	if float(s.stat("perk_chronos_30b")) <= 0.0 or float(s.elapsed) < _revive_ready_at: return false
	_revive_ready_at = float(s.elapsed) + REVIVE_RECHARGE
	s.hp = maxf(1.0, float(s.max_hp) * REVIVE_HEALTH)
	s._revived()
	_revive_due = true
	return true

func ultimate() -> void:
	ult_total_time = 8.0 if _su("su_chronos_singularity") else ULT_TIME
	ult_time = ult_total_time
	s.effect.emit("ultimate", s.player, Vector2.ZERO, 240.0)

func step_ultimate(dt: float) -> void:
	if ult_time <= 0.0: return
	ult_time = maxf(0.0, ult_time - dt)
	if ult_time <= 0.0:
		# Detonate all active clones on ult finish!
		var upow := 1.0 + float(s.meta_trait("ult_power"))
		for d: float in [CLONE_DELAY, CLONE2_DELAY]:
			_frost_nova(clone_pos(d), 155.0, 2.40 * upow)

func ult_left() -> float:
	return ult_time

func ult_total() -> float:
	return ult_total_time

func draw_ground(canvas: Node2D) -> void:
	# Draw faint chrono tether lines to active past clones
	var p := Vector2(s.player)
	for d: float in _active_delays():
		var cp := clone_pos(d)
		canvas.draw_line(p, cp, Color(0.45, 0.88, 1.0, 0.22), 2.0, true)
		canvas.draw_arc(cp, 22.0, 0.0, TAU, 28, Color(0.55, 0.92, 1.0, 0.55), 2.0, true)
	# Draw enemy rewind rings
	for eid: Variant in _rewinding.keys():
		var rw: Dictionary = _rewinding[eid]
		canvas.draw_line(Vector2(rw.from), Vector2(rw.to), Color(0.65, 0.94, 1.0, 0.60), 2.5, true)
		canvas.draw_arc(Vector2(rw.to), 16.0, 0.0, TAU, 20, Color("7fe0ff"), 2.0, true)

func draw(canvas: Node2D, _glows: Array) -> void:
	# Render past clones as translucent chrono-ships
	for idx in _active_delays().size():
		var d: float = _active_delays()[idx]
		var sample := _clone_sample(d)
		var cp := Vector2(sample.pos)
		var f := Vector2(sample.aim).normalized()
		if f.length_squared() < 0.01: f = Vector2.UP
		var side := Vector2(-f.y, f.x)
		var col := Color(0.45, 0.90, 1.0, 0.72 if idx == 0 else 0.55)
		var tri := PackedVector2Array([cp + f * 18.0, cp - f * 12.0 + side * 13.0, cp - f * 7.0, cp - f * 12.0 - side * 13.0])
		canvas.draw_colored_polygon(tri, Color(col, 0.35))
		canvas.draw_polyline(tri + PackedVector2Array([tri[0]]), col, 2.2, true)
	for rb: Dictionary in _rewound_bullets:
		var cur := Vector2(rb.get("cur", rb.pos))
		canvas.draw_circle(cur, 5.0, Color("7fe0ff"))
		canvas.draw_line(cur, Vector2(rb.target), Color(0.5, 0.9, 1.0, 0.45), 1.5, true)
