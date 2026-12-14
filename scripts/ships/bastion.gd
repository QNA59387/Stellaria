extends "res://scripts/ships/ship_module.gd"
## 캐슬러 (id: bastion — Luxury 10,000 Coin Ship, 소환 속성 / 포탑 진지·시즈형):
## - Light main gun + deploys up to 4 fixed combat turrets (auto-deploy every 4.5s or Right-Click at cursor).
## - Turrets within LINK_RANGE connect with crackling Electric Fence Beams that continuously damage crossing enemies!
## - Ultimate (궤도 요새화, 6.0s): Turrets transform into piercing Super Railgun Batteries & electric fences superheat 2.5x!

const MAIN_RATE := 1.35
const MAIN_DMG := 0.55
const TURRET_MAX := 4
const TURRET_AUTO_CD := 4.5
const TURRET_PLACE_CD := 2.8
const TURRET_FIRE_CD := 0.42
const TURRET_RANGE := 390.0
const TURRET_DMG := 0.62
const LINK_RANGE := 340.0
const LINK_TICK := 0.20
const LINK_DMG := 0.45
const AEGIS_RANGE := 165.0

const ULT_TIME := 6.0
const ULT_RAIL_CD := 0.55
const ULT_RAIL_DMG := 2.60
const REVIVE_RECHARGE := 120.0
const REVIVE_HEALTH := 0.5

const EXCLUDED := ["rebound"]
const KIT := {"excluded_effects": EXCLUDED}

var turrets: Array[Dictionary] = [] # [{pos, fire_cd, rail_cd, life, angle}]
var rail_fx: Array[Dictionary] = [] # [{from, to, life, max_life}]
var _main_cd := 0.0
var _auto_cd := 1.2
var _place_cd := 0.0
var _link_tick := 0.0
var ult_time := 0.0
var ult_total_time := ULT_TIME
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

func _turret_cap() -> int:
	return TURRET_MAX + (2 if _su("su_bastion_network") else 0) + int(s.meta_trait("mech_turret_cap"))

func _link_range() -> float:
	return (450.0 if _su("su_bastion_network") else LINK_RANGE) * (1.0 + float(s.meta_trait("mech_link_range")))

func _summon_mult() -> float:
	return (1.0 + 0.01 * float(s.stat("summon_dmg")) + 0.15 * float(s.stat("summon_power")) + float(s.meta_trait("summon_dmg")))

func _active_links() -> Array[Array]:
	var links: Array[Array] = []
	var lr := _link_range()
	var lr2 := lr * lr
	for i in turrets.size():
		for j in range(i + 1, turrets.size()):
			var a := Vector2(turrets[i].pos)
			var b := Vector2(turrets[j].pos)
			if a.distance_squared_to(b) <= lr2:
				links.append([a, b])
	return links

func _place_turret(at: Vector2) -> void:
	var bounds: Rect2 = s.player_bounds()
	var p := at.clamp(bounds.position + Vector2(20, 20), bounds.end - Vector2(20, 20))
	var cap := _turret_cap()
	if turrets.size() >= cap:
		turrets.pop_front()
	turrets.append({"pos": p, "fire_cd": 0.12, "rail_cd": 0.15, "angle": -PI * 0.5})
	s.effect.emit("gravity", p, Vector2.ZERO, 36.0)
	if float(s.stat("perk_bastion_20b")) > 0.0:
		var max_sh := float(s.stat("shield"))
		if max_sh > 0.0: s.shield = minf(max_sh, float(s.shield) + 6.0)
		var wdmg := float(s.attack_damage()) * 1.40
		s.effect.emit("blast", p, Vector2.ZERO, 120.0)
		for e: Dictionary in s.enemies.duplicate():
			if float(e.hp) <= 0.0: continue
			if p.distance_to(Vector2(e.pos)) <= 120.0 + float(e.radius):
				s.Effects.hit(s, "perk_bastion_20b", e, wdmg, true, true, "blast")

## Right-Click: deploy a fixed turret directly at cursor position!
func ship_action(at: Vector2) -> bool:
	if s.dying or s.over or _place_cd > 0.0: return false
	_place_cd = TURRET_PLACE_CD * (0.65 if _su("su_bastion_rapid") else 1.0)
	var pos := at if at.length_squared() > 1.0 else Vector2(s.player)
	_place_turret(pos)
	s.event.emit("drone")
	return true

func on_damage_taken_scale() -> float:
	if _su("su_bastion_aegis"):
		var p := Vector2(s.player)
		for t: Dictionary in turrets:
			if p.distance_squared_to(Vector2(t.pos)) <= AEGIS_RANGE * AEGIS_RANGE:
				return 0.75
	return 1.0

func fire(target: Dictionary, dt: float) -> void:
	_main_cd -= dt
	if _main_cd > 0.0: return
	var rf := maxf(0.3, float(s.rate_scale()) * float(s.Synergy.crisis_rate(s)))
	_main_cd = 1.0 / (MAIN_RATE * rf)
	var p := Vector2(s.player)
	var dir := p.direction_to(Vector2(target.pos))
	if dir.length_squared() < 0.001: dir = Vector2(s.aim)
	if dir.length_squared() < 0.001: dir = Vector2.UP
	dir = dir.normalized()
	s.aim = dir
	var crit: bool = s.rng.randf() < minf(1.0, 0.05 + float(s.stat("crit")))
	var dmg := float(s.attack_damage()) * MAIN_DMG * ((2.0 + 0.01 * float(s.stat("crit_dmg"))) if crit else 1.0)
	s.fire_bullet(p + dir * 18.0, dir, dmg, int(target.get("id", 0)), false, crit)
	s.event.emit("shoot")

func _nearest_enemy(from: Vector2, max_r: float) -> Dictionary:
	var best: Dictionary = {}
	var best_d := max_r * max_r
	for e: Dictionary in s.enemies:
		if float(e.hp) <= 0.0 or bool(e.get("untargetable", false)) or s.Hack.is_hacked(e): continue
		var d := from.distance_squared_to(Vector2(e.pos))
		if d < best_d:
			best_d = d
			best = e
	return best

func _strongest_enemy() -> Dictionary:
	var best: Dictionary = {}
	var best_hp := -1.0
	for e: Dictionary in s.enemies:
		if float(e.hp) <= 0.0 or bool(e.get("untargetable", false)) or s.Hack.is_hacked(e): continue
		if float(e.hp) > best_hp:
			best_hp = float(e.hp)
			best = e
	return best

func step(dt: float) -> void:
	if _revive_due and not s.dying and not s.over:
		_revive_due = false
		s.hostile.clear()
		var max_sh := float(s.stat("shield"))
		if max_sh > 0.0: s.shield = max_sh
		for k in 3:
			var ang := float(k) * TAU / 3.0
			_place_turret(Vector2(s.player) + Vector2.from_angle(ang) * 95.0)
		s.effect.emit("ultimate", s.player, Vector2.ZERO, 180.0)

	_place_cd = maxf(0.0, _place_cd - dt)
	_auto_cd -= dt
	if _auto_cd <= 0.0 and turrets.size() < _turret_cap() and not s.dying:
		_auto_cd = TURRET_AUTO_CD * (0.65 if _su("su_bastion_rapid") else 1.0)
		_place_turret(Vector2(s.player) + Vector2(s.rng.randf_range(-24.0, 24.0), s.rng.randf_range(-24.0, 24.0)))

	# SU3 Aegis shield regen near turrets
	if _su("su_bastion_aegis") and not s.dying:
		var p := Vector2(s.player)
		for t: Dictionary in turrets:
			if p.distance_squared_to(Vector2(t.pos)) <= AEGIS_RANGE * AEGIS_RANGE:
				var max_sh := float(s.stat("shield"))
				if max_sh > 0.0 and float(s.shield_lock) <= 0.0:
					s.shield = minf(max_sh, float(s.shield) + 2.5 * dt)
				break

	# SU5: Turrets intercept nearby hostile projectiles
	if _su("su_bastion_siege") and not turrets.is_empty() and not s.hostile.is_empty():
		for i in range(s.hostile.size() - 1, -1, -1):
			var hp_pos := Vector2(s.hostile[i].pos)
			for t: Dictionary in turrets:
				if hp_pos.distance_squared_to(Vector2(t.pos)) <= 36.0 * 36.0:
					s.effect.emit("spark", hp_pos, Vector2.ZERO, 10.0)
					s.hostile.remove_at(i)
					break

	var links := _active_links()
	var net_bonus := (1.0 + 0.10 * float(links.size())) if _su("su_bastion_network") else 1.0
	var rate_m := maxf(0.4, float(s.rate_scale()) * (1.0 + 0.01 * float(s.stat("summon_rate"))) * (1.35 if _su("su_bastion_rapid") else 1.0) * (1.0 + float(s.meta_trait("mech_turret_rate"))))
	var dmg_m := float(s.attack_damage()) * _summon_mult() * net_bonus

	# Step turrets (normal fire or Ultimate Super Railgun Batteries!)
	for t: Dictionary in turrets:
		var tp := Vector2(t.pos)
		if ult_time > 0.0:
			t.rail_cd = float(t.rail_cd) - dt
			if float(t.rail_cd) <= 0.0:
				t.rail_cd = ULT_RAIL_CD / maxf(0.8, rate_m * 0.75)
				var tgt := _strongest_enemy()
				if not tgt.is_empty():
					var dir := tp.direction_to(Vector2(tgt.pos))
					t.angle = dir.angle()
					var to := tp + dir * 1100.0
					rail_fx.append({"from": tp, "to": to, "life": 0.20, "max_life": 0.20})
					var crit: bool = _su("su_bastion_siege") or s.rng.randf() < minf(1.0, 0.05 + float(s.stat("crit")))
					var rdmg := dmg_m * ULT_RAIL_DMG * (1.0 + float(s.meta_trait("ult_power"))) * ((2.0 + 0.01 * float(s.stat("crit_dmg"))) if crit else 1.0)
					for e: Dictionary in (s.enemies + s.boss_cores).duplicate():
						if float(e.hp) <= 0.0: continue
						if s.segment_hits(tp, to, Vector2(e.pos), float(e.radius) + 12.0):
							if int(e.id) < 0: s.BossSpecial.hit_core(s, e, rdmg)
							else: s.Effects.hit(s, "ult", e, rdmg, true, true, "crit" if crit else "shock")
					s.event.emit("laser")
		else:
			t.fire_cd = float(t.fire_cd) - dt
			if float(t.fire_cd) <= 0.0:
				var tgt := _nearest_enemy(tp, TURRET_RANGE)
				if not tgt.is_empty():
					t.fire_cd = TURRET_FIRE_CD / rate_m
					var dir := tp.direction_to(Vector2(tgt.pos))
					t.angle = dir.angle()
					var crit: bool = s.rng.randf() < minf(1.0, 0.05 + float(s.stat("crit")))
					if float(s.stat("perk_bastion_30a")) > 0.0:
						# Twin piercing laser beams from each turret!
						for ang: float in [-0.07, 0.07]:
							var bdir := dir.rotated(ang)
							var bto := tp + bdir * TURRET_RANGE
							rail_fx.append({"from": tp, "to": bto, "life": 0.12, "max_life": 0.12})
							var bdmg := dmg_m * TURRET_DMG * 0.65 * ((2.0 + 0.01 * float(s.stat("crit_dmg"))) if crit else 1.0)
							for e: Dictionary in s.enemies.duplicate():
								if float(e.hp) <= 0.0: continue
								if s.segment_hits(tp, bto, Vector2(e.pos), float(e.radius) + 8.0):
									s.Effects.hit(s, "drone", e, bdmg, true, true, "crit" if crit else "")
					else:
						var tdmg := dmg_m * TURRET_DMG * ((2.0 + 0.01 * float(s.stat("crit_dmg"))) if crit else 1.0)
						s.fire_bullet(tp + dir * 12.0, dir, tdmg, int(tgt.id), true, crit)

	# Electric Fence Link Beams between nearby turrets!
	_link_tick -= dt
	if _link_tick <= 0.0 and not links.is_empty():
		_link_tick = LINK_TICK
		var fence_m := (1.75 if _su("su_bastion_fence") else 1.0) * (2.5 if ult_time > 0.0 else 1.0) * (1.0 + float(s.meta_trait("mech_fence_dmg")))
		var fdmg := dmg_m * LINK_DMG * fence_m
		var w := 14.0 if ult_time > 0.0 else 8.0
		for seg: Array in links:
			var a := Vector2(seg[0])
			var b := Vector2(seg[1])
			for e: Dictionary in s.enemies.duplicate():
				if float(e.hp) <= 0.0 or bool(e.get("untargetable", false)): continue
				if s.segment_hits(a, b, Vector2(e.pos), float(e.radius) + w):
					s.Effects.hit(s, "ult" if ult_time > 0.0 else "drone", e, fdmg, true, true, "shock")
					if _su("su_bastion_fence"):
						e.slow_time = maxf(float(e.get("slow_time", 0.0)), 1.5)
					if float(s.stat("perk_bastion_20a")) > 0.0:
						e.vuln = maxf(float(e.get("vuln", 0.0)), 0.20)
						e.vuln_until = maxf(float(e.get("vuln_until", 0.0)), float(s.elapsed) + 2.0)

	for i in range(rail_fx.size() - 1, -1, -1):
		rail_fx[i].life = float(rail_fx[i].life) - dt
		if float(rail_fx[i].life) <= 0.0: rail_fx.remove_at(i)

func save_from_death() -> bool:
	if float(s.stat("perk_bastion_30b")) <= 0.0 or float(s.elapsed) < _revive_ready_at: return false
	_revive_ready_at = float(s.elapsed) + REVIVE_RECHARGE
	s.hp = maxf(1.0, float(s.max_hp) * REVIVE_HEALTH)
	s._revived()
	_revive_due = true
	return true

func ultimate() -> void:
	ult_total_time = 8.0 if _su("su_bastion_siege") else ULT_TIME
	ult_time = ult_total_time
	# Ensure at least 3 turrets exist in a triangle around the ship for instant fortress payoff!
	while turrets.size() < mini(3, _turret_cap()):
		var ang := float(turrets.size()) * TAU / 3.0 - PI * 0.5
		_place_turret(Vector2(s.player) + Vector2.from_angle(ang) * 115.0)
	s.effect.emit("ultimate", s.player, Vector2.ZERO, 220.0)

func step_ultimate(dt: float) -> void:
	if ult_time > 0.0:
		ult_time = maxf(0.0, ult_time - dt)

func ult_left() -> float:
	return ult_time

func ult_total() -> float:
	return ult_total_time

func draw_ground(canvas: Node2D) -> void:
	var links := _active_links()
	var is_ult := ult_time > 0.0
	var col := Color(1.0, 0.78, 0.30, 0.90) if is_ult else Color(0.38, 0.92, 1.0, 0.75)
	for seg: Array in links:
		var a := Vector2(seg[0])
		var b := Vector2(seg[1])
		canvas.draw_line(a, b, Color(col, 0.28), 14.0 if is_ult else 8.0, true)
		canvas.draw_line(a, b, col, 4.0 if is_ult else 2.2, true)
		canvas.draw_line(a, b, Color(1.0, 1.0, 1.0, 0.75), 1.4, true)
	if _su("su_bastion_aegis"):
		for t: Dictionary in turrets:
			canvas.draw_arc(Vector2(t.pos), AEGIS_RANGE, 0.0, TAU, 36, Color(0.35, 0.85, 1.0, 0.14), 1.5, true)

func draw(canvas: Node2D, _glows: Array) -> void:
	var is_ult := ult_time > 0.0
	for t: Dictionary in turrets:
		var tp := Vector2(t.pos)
		var ang := float(t.angle)
		var c := Color("ffbe47") if is_ult else Color("40dfe8")
		canvas.draw_circle(tp, 14.0, Color(0.06, 0.10, 0.18, 0.94))
		canvas.draw_arc(tp, 14.0, 0.0, TAU, 24, c, 2.4, true)
		var dir := Vector2.from_angle(ang)
		canvas.draw_line(tp, tp + dir * (22.0 if is_ult else 16.0), Color.WHITE, 4.2 if is_ult else 3.0, true)
		canvas.draw_circle(tp, 5.0, c)
	for rf: Dictionary in rail_fx:
		var a := clampf(float(rf.life) / maxf(0.01, float(rf.max_life)), 0.0, 1.0)
		canvas.draw_line(Vector2(rf.from), Vector2(rf.to), Color(1.0, 0.85, 0.38, a * 0.45), 10.0 * a, true)
		canvas.draw_line(Vector2(rf.from), Vector2(rf.to), Color(1.0, 1.0, 1.0, a * 0.9), 3.0 * a, true)
