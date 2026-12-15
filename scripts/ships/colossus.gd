extends "res://scripts/ships/ship_module.gd"
## 콜로서스 (3,000 코인, 체력 속성):
## - Permanent NO SHIELD (max shield locked to 0; shield/barrier cards excluded).
## - Base Max HP 300, no right-click skill.
## - Passive 1 (거인의 체격): Max HP above 100 increases Attack Damage (+10%/14%), Crit Chance (+4%/6%), and with SU1 Crit Damage (+12% per 100 HP).
## - Passive 2 (부동의 재생): Standing still pulses HP heal every 0.25s (5%/s base = 1.25% per 0.25s; SU2 raises to 10%/s + heals nearby allies for 30% + damages nearby enemies for atk * heal / 50).
## - Passive 3 (광폭화): At <= 30% HP (SU3: <= 75% HP) or during Ultimate, Fire Rate +50% (SU3: +75%) and Move Speed +30%.
## - Ultimate (거신의 포효, 5.0s base / SU4 3.0s / SU5 10.0s, Space cancelable):
##   * Normal passive/kill/boss ultimate charge is BLOCKED (0%). Charges ONLY from taking damage (300 dmg = 100%; SU4 +75%, Tier 10 perk +40%).
##   * Active: Incoming damage converts 100% into HP heal (excess over max HP bursts in a crimson shockwave!),
##     ship grows +30% over 1s, Damage +30%, forced Berserk, and SU5 guarantees crit on ALL attacks.
##   * On End: Permanently increases Max HP by +5% (SU5: +7.5%) for the rest of the run!

const KIT := {
	"colossus": true,
	"excluded_effects": ["shield", "shield_regen", "barrier_wait", "barrier_burst", "barrier_wave", "barrier_power", "barrier_atk", "barrier_charge", "barrier_ward", "barrier_invuln", "break_invuln", "shield_scale"],
}

const CHARGE_DAMAGE_GOAL := 300.0
const BERSERK_THRESHOLD := 0.30
const BERSERK_RATE := 1.50
const BERSERK_SPEED := 1.30
const STILL_HEAL_PCT := 0.05
const STILL_PULSE_GAP := 0.25
const STILL_AURA_RADIUS := 280.0
const ULT_DURATION := 5.0
const ULT_GROW_TIME := 1.0
const ULT_PERM_HP_GAIN := 0.05
const REVIVE_RECHARGE := 120.0
const REVIVE_HEALTH := 0.50

var ult_time := 0.0
var ult_elapsed := 0.0
var _ult_total_dur := ULT_DURATION
var _still_time := 0.0
var _still_pulse_cd := STILL_PULSE_GAP
var _revive_ready_at := -999.0
var _waves: Array[Dictionary] = [] # [{pos, radius, life, max_life, color}]

func _su(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func _perk(id: String) -> bool:
	return float(s.stat(id)) > 0.0

func no_shield() -> bool:
	return true

func _is_still() -> bool:
	return Vector2(s.velocity).length() < 18.0 and float(s.dash_time) <= 0.0

func _is_berserk() -> bool:
	if ult_time > 0.0: return true
	var cut := 0.75 if _su("su_colossus_bloodlust") else BERSERK_THRESHOLD
	return float(s.hp) <= float(s.max_hp) * cut + 0.001

func attack_factor() -> float:
	var hp_steps := maxf(0.0, float(s.max_hp) - 100.0) / 100.0
	var hp_bonus := hp_steps * ((0.14 if _su("su_colossus_titan_blood") else 0.10) + float(s.meta_trait("mech_hp_scale")))
	var m := 1.0 + hp_bonus
	if ult_time > 0.0:
		m *= 1.30 + float(s.meta_trait("ult_power")) * 0.30
	return m

func bonus_crit() -> float:
	var per_100 := 0.06 if _su("su_colossus_titan_blood") else 0.04
	return minf(0.60, maxf(0.0, float(s.max_hp) - 100.0) / 100.0 * per_100)

func bonus_crit_dmg() -> float:
	if not _su("su_colossus_titan_blood"): return 0.0
	return maxf(0.0, float(s.max_hp) - 100.0) / 100.0 * 12.0

func force_crit() -> bool:
	return ult_time > 0.0 and _su("su_colossus_eternal_roar")

## SU5 불멸의 포효 (2026-12-15 user: "모든 공격에 치명타"): during the ultimate the ship's own attacks crit too, its crimson
## shockwaves and stand-still pulses as well as the gun (the gun reads force_crit in RunState). 1.0 otherwise.
func _crit_scale() -> float:
	if not force_crit(): return 1.0
	return 2.0 + 0.01 * (float(s.stat("crit_dmg")) + bonus_crit_dmg())

func rate_factor() -> float:
	if _is_berserk():
		var base_b := 1.75 if _su("su_colossus_bloodlust") else BERSERK_RATE
		return base_b + float(s.meta_trait("mech_berserk_rate"))
	return 1.0

func speed_factor() -> float:
	return BERSERK_SPEED if _is_berserk() else 1.0

func ship_size_scale() -> float:
	if ult_time <= 0.0: return 1.0
	var grow := clampf(ult_elapsed / ULT_GROW_TIME, 0.0, 1.0)
	return 1.0 + 0.30 * grow

func on_damage_taken_scale() -> float:
	if _perk("perk_colossus_20a") and _is_berserk():
		return 0.80
	return 1.0

func ult_charge_factor() -> float:
	return 0.0

func on_player_hit(amount: float) -> void:
	if amount <= 0.0 or ult_time > 0.0: return
	var mult := 1.0 + float(s.stat("ult_gain")) + float(s.meta_trait("ult_gain"))
	if _perk("perk_colossus_10a"): mult *= 1.40
	if _su("su_colossus_vengeance"): mult *= 1.75
	var gain := (amount / CHARGE_DAMAGE_GOAL) * 100.0 * mult
	s.ult_charge = minf(100.0, float(s.ult_charge) + gain)
	if _perk("perk_colossus_20a") and _is_berserk():
		_crimson_wave(Vector2(s.player), 210.0, float(s.attack_damage()) * 2.4)

func absorb_hit(amount: float) -> bool:
	if ult_time <= 0.0 or amount <= 0.0: return false
	var healed := float(s.heal(amount))
	var overflow := maxf(0.0, amount - healed)
	s.feedback.emit("heal", s.player)
	if overflow > 0.5:
		var blast_dmg := maxf(float(s.attack_damage()) * 2.2, overflow * 3.5)
		_crimson_wave(Vector2(s.player), 250.0, blast_dmg)
	return true

func _crimson_wave(at: Vector2, radius: float, dmg: float, col: Color = Color("ff4b5c")) -> void:
	_waves.append({"pos": at, "radius": radius, "life": 0.38, "max_life": 0.38, "color": col})
	var crit_k := _crit_scale()
	for enemy: Dictionary in s.enemies.duplicate():
		if float(enemy.hp) <= 0.0: continue
		if at.distance_to(Vector2(enemy.pos)) <= radius + float(enemy.radius):
			s.Effects.hit(s, "ult", enemy, dmg * crit_k, true, true, "crit" if crit_k > 1.0 else "blast")
	s.shake.emit(3.5, 0.14)

func has_ultimate() -> bool:
	return true

func ultimate() -> void:
	var base_dur := ULT_DURATION
	if _su("su_colossus_vengeance"): base_dur = 3.0
	elif _su("su_colossus_eternal_roar"): base_dur = 10.0
	var dur := base_dur + float(s.meta_trait("ult_dur"))
	_ult_total_dur = dur
	ult_time = dur
	ult_elapsed = 0.0
	_crimson_wave(Vector2(s.player), 220.0, float(s.attack_damage()) * 3.0)

func step_ultimate(dt: float) -> void:
	if ult_time <= 0.0: return
	ult_time = maxf(0.0, ult_time - dt)
	ult_elapsed += dt
	if ult_time <= 0.0:
		_finish_ultimate()

func _finish_ultimate() -> void:
	var pct := ULT_PERM_HP_GAIN
	if _su("su_colossus_eternal_roar"): pct = 0.075
	if _perk("perk_colossus_30a"): pct += 0.02
	pct += float(s.meta_trait("mech_perm_hp"))
	var bonus_hp := maxf(5.0, float(s.max_hp) * pct)
	s.max_hp = float(s.max_hp) + bonus_hp
	s.heal(bonus_hp)
	if _perk("perk_colossus_30a"):
		_crimson_wave(Vector2(s.player), 380.0, float(s.attack_damage()) * 6.0)
	s.feedback.emit("heal", s.player)

func ult_left() -> float:
	return ult_time

func ult_total() -> float:
	return _ult_total_dur

func step(dt: float) -> void:
	for i in range(_waves.size() - 1, -1, -1):
		_waves[i].life = float(_waves[i].life) - dt
		if float(_waves[i].life) <= 0.0: _waves.remove_at(i)
	if s.dying or s.over or s.pilot0_downed: return
	if _is_still():
		_still_time += dt
		_still_pulse_cd -= dt
		while _still_pulse_cd <= 0.0001:
			_still_pulse_cd += STILL_PULSE_GAP
			_do_still_pulse()
	else:
		_still_time = 0.0
		_still_pulse_cd = STILL_PULSE_GAP

func _do_still_pulse() -> void:
	var rate := (0.10 if _su("su_colossus_bastion_stance") else STILL_HEAL_PCT) + float(s.meta_trait("mech_still_heal"))
	var pulse_heal := float(s.max_hp) * rate * STILL_PULSE_GAP
	var healed := float(s.heal(pulse_heal))
	var excess := maxf(0.0, pulse_heal - healed)
	if excess > 0.0 and _perk("perk_colossus_20b"):
		s.add_overhealth(excess, 0.25)
	if _su("su_colossus_bastion_stance") and pulse_heal > 0.0:
		var p := Vector2(s.player)
		# Heal nearby co-op allies for 30% of heal amount
		if s.is_multi_pilot():
			var ally_heal := pulse_heal * 0.30
			for i in range(1, s.pilots.size()):
				var wing: RefCounted = s.pilots[i]
				if wing != null and bool(wing.is_alive()) and p.distance_to(Vector2(wing.pos)) <= STILL_AURA_RADIUS:
					wing.heal(ally_heal)
					s.feedback.emit("heal", Vector2(wing.pos))
		# Damage nearby enemies for attack_damage * (heal_amount / 50). The heal amount is the pulse's own regen (10%/s of max HP
		# a quarter second), so the aura keeps working at full health.
		var dmg := float(s.attack_damage()) * (pulse_heal / 50.0)
		if dmg > 0.01:
			var crit_k := _crit_scale()
			_waves.append({"pos": p, "radius": STILL_AURA_RADIUS, "life": 0.24, "max_life": 0.24, "color": Color("58f28c")})
			for enemy: Dictionary in s.enemies.duplicate():
				if float(enemy.hp) <= 0.0: continue
				if p.distance_to(Vector2(enemy.pos)) <= STILL_AURA_RADIUS + float(enemy.radius):
					s.Effects.hit(s, "main", enemy, dmg * crit_k, true, true, "crit" if crit_k > 1.0 else "")

func save_from_death() -> bool:
	if not _perk("perk_colossus_30b") or float(s.elapsed) < _revive_ready_at: return false
	_revive_ready_at = float(s.elapsed) + REVIVE_RECHARGE
	s.hp = maxf(1.0, float(s.max_hp) * REVIVE_HEALTH)
	s._revived()
	_crimson_wave(Vector2(s.player), 360.0, float(s.attack_damage()) * 5.0)
	return true

func draw_ground(canvas: Node2D) -> void:
	var p := Vector2(s.player)
	if _still_time > 0.15:
		var pulse := 0.35 + 0.2 * sin(float(s.elapsed) * 5.0)
		canvas.draw_arc(p, 38.0, 0.0, TAU, 36, Color(0.32, 0.95, 0.50, pulse), 2.5, true)
		if _su("su_colossus_bastion_stance"):
			canvas.draw_arc(p, STILL_AURA_RADIUS, 0.0, TAU, 56, Color(0.35, 0.95, 0.55, 0.22), 1.6, true)
	if _is_berserk():
		var col := Color(1.0, 0.24, 0.30, 0.55 if ult_time > 0.0 else 0.35)
		canvas.draw_arc(p, 48.0 if ult_time > 0.0 else 42.0, 0.0, TAU, 40, col, 3.5 if ult_time > 0.0 else 2.2, true)
	for w: Dictionary in _waves:
		var u := 1.0 - float(w.life) / maxf(0.01, float(w.max_life))
		var r := float(w.radius) * (0.25 + 0.75 * u)
		var c := Color(w.color)
		canvas.draw_arc(Vector2(w.pos), r, 0.0, TAU, 48, Color(c, (1.0 - u) * 0.85), 4.5 * (1.0 - u) + 1.5, true)
		canvas.draw_circle(Vector2(w.pos), r, Color(c, (1.0 - u) * 0.12))
