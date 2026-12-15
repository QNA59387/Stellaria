extends RefCounted
## One pilot inside a shared multi-pilot RunState field (MASTER_PLAN_V2 P12-01).
## Pilot 0 mirrors RunState's primary ship fields so solo UI, ShipModule hooks and single-player tests stay unchanged.
## Wingman pilots (index 1..N-1) carry their own ship, position, health, shield, stamina, cards, score, combo and input packet,
## ready for both local co-op bots (P12-02) and future host-authoritative network clients (P12-03).

const Ships = preload("res://scripts/core/ships.gd")
const Ultimates = preload("res://scripts/core/ultimates.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")

const HULL_HIT := 8.5
const HULL_DRAW := 1.18 * 1.3
const STAMINA_MAX := 60.0
const DASH_COST := 20.0
const DASH_TIME := 0.15
const DASH_SPEED := 1000.0
const DASH_TRAIL_LIFE := 0.22

var index := 0
var name := ""
var human := false
var ship_id := ""
var start_upgrade := ""

var pos := Vector2(640.0, 380.0)
var velocity := Vector2.ZERO
var aim := Vector2.UP
var destination := Vector2.INF
var dash_dir := Vector2.ZERO
var dash_time := 0.0
var dash_trail: Array[Dictionary] = []
var player_knock := Vector2.ZERO
var stamina := STAMINA_MAX
var ship_scale := 1.0
var target_id := 0

var hp := 100.0
var max_hp := 100.0
var overhealth := 0.0
var shield := 25.0
var shield_lock := 0.0
var invincible := 0.0
var phase_charges := 0
var parry_time := 0.0
var parry_cd := 0.0
var parry_landed := false
var ice_stasis := 0.0
var ult_fortress := 0.0
var ult_guard := 0.0
var ult_absorbed := 0.0

var downed := false
var revive_progress := 0.0
var auto_revive_timer := 0.0
var last_word_used := false
var hits_taken := 0
var damage_taken := 0.0
var shield_absorbed := 0.0
var healed := 0.0

var stats: Dictionary = {}
var owned: Dictionary = {}
var pool: Array = []
var active_buffs: Dictionary = {}
var score := 0
var combo := 0
var max_combo := 0
var combo_timer := 0.0
var combo_guards := 0
var ult_charge := 0.0
var ult_uses := 0
var perk_open := false

var base_damage := 10.5
var ship_rate := 0.0
var ship_damage := 0.0
var ship_speed := 0.0
var ship_velocity := 0.0
var fire_timer := 0.0
var shots_fired := 0
var burst_left := 0
var burst_timer := 0.0
var burst_target := 0
var burst_count := -1
var focus_id := 0
var focus_stacks := 0

## Per-tick pilot input (local bot or remote client packet in P12-03).
var input_move := Vector2.ZERO
var input_mouse := Vector2(640.0, 200.0)
var input_firing := true
var input_dash := false
var input_ult := false

func is_alive() -> bool:
	return not downed and hp > 0.0

func hit_center() -> Vector2:
	return pos

func hit_radius() -> float:
	return HULL_HIT * HULL_DRAW * ship_scale

func shield_up() -> bool:
	return shield > 0.0 and shield_lock <= 0.0

func stat(key: String) -> float:
	return float(stats.get(key, 0.0))

func score_multiplier() -> float:
	var m := stat("special_score")
	return m if m > 0.0 else 1.0

func max_stamina() -> float:
	return maxf(20.0, STAMINA_MAX + stat("special_dash") * 20.0)

func speed_scale() -> float:
	return minf(2.2, 1.0 + stat("speed")) * (1.0 + ship_speed)

func rate_scale() -> float:
	var score_bonus := 1.0 + 0.01 * stat("score_rate") * clampf(log(1.0 + maxf(0.0, float(score)) / Synergy.SCORE_RATE_LOG_SCALE) / log(1.0 + Synergy.SCORE_RATE_MAX_SCORE / Synergy.SCORE_RATE_LOG_SCALE), 0.0, 1.0)
	return minf(4.0, 1.0 + stat("rate")) * (1.0 + ship_rate) * score_bonus

func velocity_scale() -> float:
	return (1.0 + stat("velocity")) * (1.0 + ship_velocity)

func attack_damage() -> float:
	var combo_bonus := 1.0 + 0.01 * stat("combo_atk") * clampf(float(combo) / Synergy.COMBO_ATK_MAX_COMBO, 0.0, 1.0)
	var missing := clampf((1.0 - hp / maxf(1.0, max_hp)) / 0.7, 0.0, 1.0)
	var crisis_bonus := 1.0 + 0.01 * stat("crisis_atk") * missing
	var full_bonus := 1.0 + (0.01 * stat("full_atk") if hp >= max_hp - 0.001 else 0.0)
	var rage_bonus := 1.8 if stat("rage") > 0.0 and hp < max_hp * 0.4 else 1.0
	var overcharge_bonus := 2.0 if active_buffs.has("overcharge") else 1.0
	return (base_damage + stat("flat_damage")) * (1.0 + stat("damage")) * (1.0 + ship_damage) * rage_bonus * overcharge_bonus * combo_bonus * crisis_bonus * full_bonus

func hp_regen_rate() -> float:
	return stat("regen") * 1.2 + stat("hp_regen")

func shield_regen_rate() -> float:
	return (0.5 + stat("shield_regen") + Synergy.shield_regen_bonus(self)) * (1.0 + 0.01 * stat("barrier_charge"))

func ult_ready() -> bool:
	return ult_charge >= Ultimates.MAX - 0.001 and is_alive()

func add_ult(amount: float) -> void:
	if amount <= 0.0 or not is_alive(): return
	var rate: float = Ultimates.charge_rate(ship_id) if ship_id != "" else 1.0
	ult_charge = minf(Ultimates.MAX, ult_charge + amount * rate * (1.0 + stat("ult_gain")))

func heal(amount: float) -> void:
	if amount <= 0.0 or not is_alive(): return
	var before := hp
	hp = minf(max_hp, hp + amount)
	healed += hp - before

func add_overhealth(amount: float, max_ratio: float = 0.5) -> float:
	if amount <= 0.0 or not is_alive(): return 0.0
	var cap := maxf(0.0, max_hp * max_ratio)
	var before := overhealth
	overhealth = minf(cap, overhealth + amount)
	return overhealth - before

func add_score(points: int) -> void:
	if points <= 0: return
	score += points

func apply_ship(id: String, base_dmg: float = 10.5, card_pool: Array = []) -> void:
	var ship: Dictionary = Ships.by_id(id)
	ship_id = String(ship.id)
	base_damage = base_dmg
	max_hp = 100.0
	hp = max_hp
	stats["shield"] = 25.0
	shield = 25.0
	shield_lock = 0.0
	ship_rate = 0.0
	ship_damage = 0.0
	ship_speed = 0.0
	ship_velocity = 0.0
	for key: String in ship.mods:
		var value := float(ship.mods[key])
		match key:
			"hp":
				max_hp += value
				hp = max_hp
			"shield":
				stats["shield"] = stat("shield") + value
				shield = stat("shield")
			"rate": ship_rate += value
			"damage": ship_damage += value
			"speed": ship_speed += value
			"velocity": ship_velocity += value
			_: stats[key] = stat(key) + value
	for card_id: String in ship.cards:
		for card: Dictionary in card_pool:
			if String(card.get("id", "")) != card_id: continue
			apply_card(card)
			break
	stamina = max_stamina()

func apply_card(card: Dictionary) -> void:
	var id := String(card.get("id", ""))
	var effect := String(card.get("effect", ""))
	var value := float(card.get("value", 0.0))
	if id != "": owned[id] = int(owned.get(id, 0)) + 1
	if effect != "": stats[effect] = stat(effect) + value
	if bool(card.get("line", false)):
		match effect:
			"shield":
				if shield_lock <= 0.0: shield = stat("shield")
			"hp_pct":
				var gain := max_hp * 0.01 * value
				max_hp += gain
				hp = minf(max_hp, hp + gain)
		return
	match effect:
		"hp":
			max_hp += value
			hp = minf(max_hp, hp + value)
		"hp_pct":
			var gain := max_hp * 0.01 * value
			max_hp += gain
			hp = minf(max_hp, hp + gain)
		"shield":
			if shield_lock <= 0.0: shield = stat("shield")
		"heart":
			max_hp += 100.0
			hp = minf(max_hp, hp + 100.0)
			stats["damage"] = stat("damage") + 0.8
			stats["regen"] = stat("regen") + 2.0
		"nebula":
			stats["rate"] = stat("rate") + 1.2
			stats["speed"] = stat("speed") + 0.5
		"aegis":
			stats["shield"] = stat("shield") + 80.0
			if shield_lock <= 0.0: shield = stat("shield")
			stats["regen"] = stat("regen") + 1.5
			invincible = maxf(invincible, 1.4)
		"creation":
			stats["xp"] = stat("xp") + 0.5
		"ruler":
			stats["damage"] = stat("damage") + 1.2
			stats["drone"] = stat("drone") + 3.0
			stats["shield"] = stat("shield") + 100.0
			if shield_lock <= 0.0: shield = stat("shield")
			stats["revive"] = stat("revive") + 1.0
		"cataclysm":
			stats["damage"] = stat("damage") + 1.2
			max_hp += 120.0
			hp = minf(max_hp, hp + 120.0)
		"special_dash":
			stamina = minf(max_stamina(), stamina + 20.0 * value)

func try_dash(move: Vector2, mouse: Vector2) -> bool:
	if not is_alive() or dash_time > 0.0 or stamina < DASH_COST - 0.001: return false
	var dir := move.normalized() if move.length_squared() > 0.01 else pos.direction_to(mouse)
	if dir.length_squared() < 0.01: dir = aim if aim.length_squared() > 0.01 else Vector2.UP
	stamina = maxf(0.0, stamina - DASH_COST)
	dash_dir = dir
	dash_time = DASH_TIME
	invincible = maxf(invincible, DASH_TIME + 0.05)
	return true

## Mirrors RunState's primary ship fields into Pilot 0.
func sync_from_run(s: RefCounted) -> void:
	ship_id = String(s.ship_id)
	start_upgrade = String(s.start_upgrade)
	pos = Vector2(s.player)
	velocity = Vector2(s.velocity)
	aim = Vector2(s.aim)
	destination = Vector2(s.destination)
	dash_dir = Vector2(s.dash_dir)
	dash_time = float(s.dash_time)
	player_knock = Vector2(s.player_knock)
	stamina = float(s.stamina)
	ship_scale = float(s.ship_scale)
	target_id = int(s.target_id)
	hp = float(s.hp)
	max_hp = float(s.max_hp)
	shield = float(s.shield)
	shield_lock = float(s.shield_lock)
	invincible = float(s.invincible)
	phase_charges = int(s.phase_charges)
	parry_time = float(s.parry_time)
	parry_cd = float(s.parry_cd)
	parry_landed = bool(s.parry_landed)
	ice_stasis = float(s.ice_stasis)
	ult_fortress = float(s.ult_fortress)
	ult_guard = float(s.ult_guard)
	ult_absorbed = float(s.ult_absorbed)
	downed = bool(s.pilot0_downed) or bool(s.dying) or bool(s.over)
	hits_taken = int(s.hits_taken)
	damage_taken = float(s.damage_taken)
	shield_absorbed = float(s.shield_absorbed)
	healed = float(s.healed)
	stats = s.stats
	owned = s.owned
	pool = s.pool
	active_buffs = s.active_buffs
	score = int(s.score)
	combo = int(s.combo)
	max_combo = int(s.max_combo)
	combo_timer = float(s.combo_timer)
	combo_guards = int(s.combo_guards)
	ult_charge = float(s.ult_charge)
	ult_uses = int(s.ult_uses)
	base_damage = float(s.base_damage)
	ship_rate = float(s.ship_rate)
	ship_damage = float(s.ship_damage)
	ship_speed = float(s.ship_speed)
	ship_velocity = float(s.ship_velocity)

## Mirrors Pilot 0 revive/position updates back to RunState.
func sync_to_run(s: RefCounted) -> void:
	s.player = pos
	s.velocity = velocity
	s.hp = hp
	s.shield = shield
	s.invincible = invincible
	s.pilot0_downed = downed
