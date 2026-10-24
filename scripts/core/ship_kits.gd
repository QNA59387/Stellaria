extends RefCounted
const StartUpgrades = preload("res://scripts/core/start_upgrades.gd")
## Each ship's own gun and trait (user request 2026-10-22: different attack styles and a trait per ship, the examples were not meant
## literally). RunState asks this table when it fires, moves shots, takes a hit or kills; the world draws each ship's shots its own way.
##
##   오리온   standard twin shots            trait 집중: 3 s without being hit -> attack +30%, max health +30%, speed +15% (until the next hit)
##   플레어   fireballs                       trait 불씨: hitting a burning enemy adds 0.3 s to its burn (up to 8 s)
##   스플리터 wide spread                     trait 분열: every 5th volley has 2 more shots
##   타이탄   shotgun: 5 heavy pellets       trait 장갑: contact damage taken x0.4, ramming deals 6x attack once per contact; hit -> +30% speed for 2 s
##            (2026-10-23: a narrower fan, no range limit; each pellet does 10 at the base attack up close, falling to 5 by 245 px and staying 5)
##   스위프트 rapid taps: twice as fast, light trait 질주: a kill gives 4 stamina
##   피어서   a lance that starts slow and     trait 관통 가속: each enemy a shot has passed through adds +12% to it
##            accelerates (Brawl Stars mage)

## rate: fire rate factor; damage: per shot; pellets: extra shots per volley; spread: fan factor; speed: start speed factor;
## radius: hitbox radius (drawn to match); life: seconds before it fades (0 = normal); accel: speed gained per second (px/s^2);
## max_speed: the cap for an accelerating shot.
const WEAPONS := {
	# 오리온 raised 2026-10-23 (the user: plain, the lowest damage, a weak ultimate): +35% damage, +10% rate.
	"orion": {"rate": 1.1, "damage": 1.35, "pellets": 0, "spread": 1.0, "speed": 1.0, "radius": 4.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0},
	# 플레어 as Brawl Stars' Ember (user request 2026-10-23): a short cone of flame, five tongues that pass through every enemy and set it
	# alight; short reach, so it has to come close.
	"flare": {"rate": 1.1, "damage": 0.6, "pellets": 4, "spread": 2.2, "speed": 1.5, "radius": 10.0, "life": 0.6, "accel": 0.0, "max_speed": 0.0, "pierce": 99, "ignite": 2.5},
	"splitter": {"rate": 1.0, "damage": 0.9, "pellets": 0, "spread": 1.8, "speed": 1.0, "radius": 4.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0},
	"titan": {"rate": 0.6, "damage": 10.0 / 10.5, # the user's 10 -> 5 per pellet stays at the new base attack 10.5
		 "pellets": 4, "spread": 1.1, "speed": 1.45, "radius": 7.5, "life": 0.0, "accel": 0.0, "max_speed": 0.0, "falloff": [110.0, 245.0, 0.5]},
	"swift": {"rate": 2.0, "damage": 0.55, "pellets": 0, "spread": 0.7, "speed": 1.3, "radius": 3.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0},
	"piercer": {"rate": 0.8, "damage": 1.3, "pellets": 0, "spread": 0.8, "speed": 0.35, "radius": 5.0, "life": 0.0, "accel": 1500.0, "max_speed": 1100.0, "bounce": 1},
}

## The text shown on the selection screen.
const TRAITS := {
	"orion": ["집중", "3초 동안 맞지 않으면 공격력 +30%, 최대 체력 +30%, 이동 속도 +15% (맞을 때까지)"],
	"flare": ["불씨", "불꽃이 닿으면 2.5초 불붙임, 불타는 적을 맞히면 화상 시간 +0.3초 (최대 8초)"],
	"splitter": ["분열", "5번째 사격마다 탄 2발 추가"],
	"titan": ["장갑", "충돌 피해 60% 감소, 들이받으면 공격력 6배 피해 (닿을 때 한 번), 맞으면 2초간 이동 속도 +30%"],
	"swift": ["질주", "처치 시 스테미나 +4, 얼어 있는 적에게 피해 +30%"],
	"piercer": ["관통 가속", "탄이 적을 하나 뚫을 때마다 그 탄의 피해 +12%"],
}
const WEAPON_TEXT := {
	"orion": "쌍열 기본탄", "flare": "화염 방사 (근거리 부채꼴, 적을 꿰뚫고 불붙임)", "splitter": "넓은 산개탄", "titan": "산탄 (5발, 사거리 무제한, 가까울수록 강함: 발당 10 -> 5)",
	"swift": "연사 (두 배 빠르고 가벼운 탄)", "piercer": "가속 창 (점점 빨라지고 벽에 한 번 튕김)",
}

static func weapon(ship_id: String) -> Dictionary:
	return WEAPONS.get(ship_id, WEAPONS.orion)

## Cards a ship is never offered (2026-10-23: they do nothing for it); the codex lists them under 사용 불가능 for that ship.
const EXCLUDED := {
	"flare": ["seek", "rebound", "arc", "pierce", "plasma", "knockback"],
	"titan": ["seek"],
	"piercer": ["pierce"],
}

static func excluded(ship_id: String, card: Dictionary) -> bool:
	return String(card.get("id", "")) in EXCLUDED.get(ship_id, [])

## Moves an accelerating shot's speed on (the piercer's lance).
static func accelerate(bullet: Dictionary, dt: float) -> void:
	var accel := float(bullet.get("accel", 0.0))
	if accel <= 0.0: return
	var speed: float = Vector2(bullet.velocity).length()
	var faster := minf(float(bullet.get("max_speed", 900.0)), speed + accel * dt)
	if speed > 0.001: bullet.velocity = Vector2(bullet.velocity) / speed * faster

## The attack factor from the ship's trait at this moment (오리온's 집중).
static func focused(s: RefCounted) -> bool:
	return String(s.ship_id) == "orion" and float(s.elapsed) - float(s.last_hit_at) >= 3.0

static func attack_factor(s: RefCounted) -> float:
	# 완벽주의자 makes the focus +50% in all (not +30% and +50% on top).
	return StartUpgrades.value(s, "su_orion_perfect", "focus_attack", 1.3) if focused(s) else 1.0

## The fire-rate factor of the trait and the starting upgrade (완벽주의자 in focus, 광속 콤보 by the combo).
static func rate_factor(s: RefCounted) -> float:
	var factor := 1.0
	if focused(s): factor *= StartUpgrades.value(s, "su_orion_perfect", "focus_rate", 1.0)
	if StartUpgrades.active(s, "su_swift_combo"):
		var up: Dictionary = StartUpgrades.find("su_swift_combo")
		var steps := mini(int(up.combo_max), int(s.combo) / int(up.combo_step))
		factor *= 1.0 + float(up.combo_rate) * float(steps)
	return factor

## 완벽주의자: the first hit taken in focus is halved (the hit then ends the focus as usual).
static func focus_guard(s: RefCounted, amount: float) -> float:
	if focused(s): return amount * StartUpgrades.value(s, "su_orion_perfect", "focus_guard", 1.0)
	return amount

static func speed_factor(s: RefCounted) -> float:
	if float(s.ult_fortress) > 0.0: return 1.3 # 철벽 요새: +30% speed to ram with (2026-10-23)
	if focused(s): return 1.15
	if StartUpgrades.active(s, "su_swift_cruise"):
		var up: Dictionary = StartUpgrades.find("su_swift_cruise")
		return 1.0 + float(up.ramp_speed) * clampf(float(s.cruise_time) / float(up.ramp_time), 0.0, 1.0)
	return 1.3 if String(s.ship_id) == "titan" and float(s.trait_speed_until) > float(s.elapsed) else 1.0

## Each tick: 오리온's 집중 adds 30% maximum health while it holds (regeneration fills it) and takes it back when hit.
static func step(s: RefCounted) -> void:
	var want := 0.0
	if focused(s): want = (float(s.max_hp) - float(s.focus_hp_bonus)) * 0.3
	var change := want - float(s.focus_hp_bonus)
	if absf(change) < 0.001: return
	s.max_hp = float(s.max_hp) + change
	s.focus_hp_bonus = want
	s.hp = minf(float(s.hp), float(s.max_hp)) # the room only, no heal (a free 30% heal after every quiet spell would be farmed)

## A shotgun pellet's damage by how far it has flown (타이탄): full up to falloff[0] px, then down to falloff[2] of it at falloff[1].
static func range_factor(bullet: Dictionary) -> float:
	var falloff: Array = bullet.get("falloff", [])
	if falloff.is_empty(): return 1.0
	var travelled := float(bullet.get("travel", 0.0))
	var u := clampf((travelled - float(falloff[0])) / maxf(1.0, float(falloff[1]) - float(falloff[0])), 0.0, 1.0)
	return lerpf(1.0, float(falloff[2]), u)

static func contact_taken_factor(s: RefCounted) -> float:
	return StartUpgrades.value(s, "su_titan_heavy", "contact_taken", 0.4) if String(s.ship_id) == "titan" else 1.0

static func ram_damage(s: RefCounted) -> float:
	if String(s.ship_id) != "titan": return 25.0
	# 초중 장갑: x2 while the shield holds at least 1.
	var bonus: float = StartUpgrades.value(s, "su_titan_heavy", "ram_bonus", 1.0) if float(s.shield) >= 1.0 else 1.0
	return s.attack_damage() * 6.0 * bonus

static func on_hurt(s: RefCounted) -> void:
	s.last_hit_at = s.elapsed
	if String(s.ship_id) == "titan": s.trait_speed_until = s.elapsed + 2.0

static func on_kill(s: RefCounted, enemy: Dictionary) -> void:
	if String(s.ship_id) == "swift" and not bool(enemy.get("hatchling", false)):
		s.stamina = minf(s.max_stamina(), s.stamina + 4.0 + StartUpgrades.value(s, "su_swift_cruise", "kill_stamina", 0.0))
	# 전투 충전: a kill while the shield holds refills 5 (never past the maximum, not while broken).
	if StartUpgrades.active(s, "su_titan_charge") and float(s.shield) >= 1.0 and float(s.shield_lock) <= 0.0:
		s.shield = minf(s.stat("shield"), float(s.shield) + StartUpgrades.value(s, "su_titan_charge", "kill_shield", 0.0))
	# 연쇄 발화: a burning enemy that dies bursts; enemies it kills burst again (each death is its own call).
	if StartUpgrades.active(s, "su_flare_chain") and float(enemy.get("burn_time", 0.0)) > 0.0: _chain_blast(s, enemy)

static func _chain_blast(s: RefCounted, dead: Dictionary) -> void:
	var up: Dictionary = StartUpgrades.find("su_flare_chain")
	var radius: float = float(up.chain_radius)
	s.Effects.visual(s, "chain_blast", dead.pos, radius)
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or int(enemy.id) == int(dead.id): continue
		if Vector2(enemy.pos).distance_to(dead.pos) > radius + float(enemy.radius): continue
		var boss: bool = int(enemy.kind) in [13, 14]
		var amount: float = s.attack_damage() * float(up.chain_boss_attack) if boss else float(enemy.max_hp) * float(up.chain_share)
		s.Effects.hit(s, "chain", enemy, amount, false, true, "blast")
		enemy.burn_time = maxf(float(enemy.get("burn_time", 0.0)), float(up.chain_burn))
		enemy.burn = maxf(float(enemy.get("burn", 0.0)), s.attack_damage() * 0.25)

## A hit by one of the ship's own shots: the flare's ember and the piercer's growing lance.
static func on_bullet_hit(s: RefCounted, bullet: Dictionary, enemy: Dictionary) -> void:
	match String(s.ship_id):
		"flare":
			# The flame sets what it touches alight (최대 체력 비례 base burn, card_effects BURN_MAX_HP).
			enemy.burn_time = maxf(float(enemy.get("burn_time", 0.0)), float(weapon("flare").get("ignite", 0.0)))
			enemy.burn = maxf(float(enemy.get("burn", 0.0)), s.attack_damage() * 0.25)
			if float(enemy.get("burn_time", 0.0)) > 0.0: enemy.burn_time = minf(8.0, float(enemy.burn_time) + 0.3)
		"piercer":
			if StartUpgrades.active(s, "su_piercer_infinite"):
				# 무한 관통: +30% of the shot's first damage per enemy passed, up to +300%; the shot grows 5% a pierce, up to +50%.
				var up: Dictionary = StartUpgrades.find("su_piercer_infinite")
				if not bullet.has("base_damage"): bullet.base_damage = float(bullet.damage); bullet.base_radius = float(bullet.radius)
				bullet.pierced = int(bullet.get("pierced", 0)) + 1
				bullet.damage = float(bullet.base_damage) * (1.0 + minf(float(up.pierce_damage_max), float(up.pierce_damage) * float(bullet.pierced)))
				bullet.radius = float(bullet.base_radius) * (1.0 + minf(float(up.pierce_size_max), float(up.pierce_size) * float(bullet.pierced)))
			else:
				bullet.damage = float(bullet.damage) * PIERCE_GROWTH
	# 쌍성 포격: a shot that hits sends a half-damage shot at the nearest other enemy (never from such a shot).
	if StartUpgrades.active(s, "su_orion_twin") and String(bullet.get("src", "main")) != "twin":
		var near: Dictionary = {}
		var best := INF
		for other: Dictionary in s.enemies:
			if other.hp <= 0 or int(other.id) == int(enemy.id): continue
			var d: float = Vector2(other.pos).distance_squared_to(enemy.pos)
			if d < best: best = d; near = other
		if near.is_empty(): near = enemy
		var toward: Vector2 = Vector2(enemy.pos).direction_to(near.pos) if near != enemy else Vector2(bullet.velocity).normalized()
		s.Effects.secondary(s, Vector2(enemy.pos) + toward * (float(enemy.radius) + 6.0), toward * 520.0, float(bullet.damage) * StartUpgrades.value(s, "su_orion_twin", "twin_share", 0.0), 0, "twin")
	# 집중 연소: the same enemy burned again and again takes up to +80% (a gap or another target starts over).
	if StartUpgrades.active(s, "su_flare_focus"):
		var up: Dictionary = StartUpgrades.find("su_flare_focus")
		if float(s.elapsed) - float(enemy.get("flare_focus_at", -9.0)) > float(up.focus_window): enemy.flare_focus = 0
		enemy.flare_focus_at = s.elapsed
		var bonus: float = minf(float(up.focus_max), float(up.focus_step) * float(enemy.get("flare_focus", 0)))
		enemy.flare_focus = int(enemy.get("flare_focus", 0)) + 1
		if bonus > 0.0: s.Effects.hit(s, "main", enemy, float(bullet.damage) * bonus, false, true, "burn")

## 스위프트 (2026-10-23): frozen or chilled enemies (in a cold zone, frozen, or under 절대영도) take FROZEN_BONUS more from its hits.
const FROZEN_BONUS := 1.3
static func frozen_factor(s: RefCounted, enemy: Dictionary) -> float:
	if String(s.ship_id) != "swift": return 1.0
	var cold: bool = float(enemy.get("frozen", 0.0)) > 0.0 or float(s.ult_freeze) > 0.0 or s.Synergy.in_frost(s, enemy.pos)
	return FROZEN_BONUS if cold else 1.0

## 피어서's growth per enemy passed (+15% since 2026-10-23, was +12%).
const PIERCE_GROWTH := 1.15

## Extra shots this volley (스플리터's every fifth; 삼중 분열 makes every volley one more and drops the fifth's bonus).
static func extra_shots(s: RefCounted) -> int:
	if String(s.ship_id) != "splitter": return 0
	s.volleys = int(s.volleys) + 1
	if StartUpgrades.active(s, "su_splitter_triple"): return int(StartUpgrades.find("su_splitter_triple").shots) - 2
	return 2 if int(s.volleys) % 5 == 0 else 0

## 녹뢰 광선: every fifth attack (volley, not bullet) a green beam through every enemy on the aim line. It is a sure critical whose
## final damage is 250% of the shot with the base critical multiplier; critical-damage cards raise it further (the base multiplier is
## divided out once, never counted twice).
static func splitter_beam(s: RefCounted, shot_damage: float) -> void:
	if not StartUpgrades.active(s, "su_splitter_beam"): return
	var up: Dictionary = StartUpgrades.find("su_splitter_beam")
	if int(s.volleys) % int(up.beam_every) != 0: return
	var amount: float = beam_damage(s, shot_damage)
	var from: Vector2 = s.player
	var direction: Vector2 = Vector2(s.aim).normalized() if Vector2(s.aim).length_squared() > 0.0 else Vector2.UP
	var reach := 2200.0
	for enemy: Dictionary in s.enemies + s.boss_cores:
		if enemy.hp <= 0: continue
		var offset: Vector2 = Vector2(enemy.pos) - from
		var along: float = offset.dot(direction)
		if along <= 0.0 or absf(offset.cross(direction)) >= float(enemy.radius) + 10.0: continue
		s.Effects.hit(s, "main", enemy, amount, true, true, "crit")
	s.beams.append({"from": from, "to": from + direction * reach, "life": 0.22, "max": 0.22, "colour": Color(0.35, 1.0, 0.45)})
	# The echo (2026-10-24): the line glows on for ECHO_TIME s and hurts what crosses it every ECHO_TICK s.
	s.beam_echoes.append({"from": from, "to": from + direction * reach, "life": ECHO_TIME, "tick": 0.0, "damage": amount * ECHO_SHARE})

const ECHO_TIME := 1.0
const ECHO_TICK := 0.2
const ECHO_SHARE := 0.12 # of the beam per tick: five ticks make 60%

## Whether this volley is 녹뢰 광선's (it then fires the beam instead of its shots).
static func beam_volley(s: RefCounted) -> bool:
	return StartUpgrades.active(s, "su_splitter_beam") and int(s.volleys) % int(StartUpgrades.find("su_splitter_beam").beam_every) == 0

static func step_echoes(s: RefCounted, dt: float) -> void:
	for echo: Dictionary in s.beam_echoes.duplicate():
		echo.life = float(echo.life) - dt
		if float(echo.life) <= 0.0:
			s.beam_echoes.erase(echo)
			continue
		echo.tick = float(echo.tick) - dt
		if float(echo.tick) > 0.0: continue
		echo.tick = ECHO_TICK
		var direction: Vector2 = Vector2(echo.from).direction_to(echo.to)
		for enemy: Dictionary in s.enemies:
			if enemy.hp <= 0: continue
			var offset: Vector2 = Vector2(enemy.pos) - Vector2(echo.from)
			if offset.dot(direction) <= 0.0 or absf(offset.cross(direction)) >= float(enemy.radius) + 8.0: continue
			s.Effects.hit(s, "main", enemy, float(echo.damage), true, true, "shock")

static func beam_damage(s: RefCounted, shot_damage: float) -> float:
	var up: Dictionary = StartUpgrades.find("su_splitter_beam")
	const BASE_CRIT := 2.0
	return shot_damage * (float(up.beam_final) / BASE_CRIT) * (BASE_CRIT + 0.01 * s.stat("crit_dmg"))
