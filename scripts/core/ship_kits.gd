extends RefCounted
## Each ship's own gun and trait (user request 2026-10-22: different attack styles and a trait per ship, the examples were not meant
## literally). RunState asks this table when it fires, moves shots, takes a hit or kills; the world draws each ship's shots its own way.
##
##   오리온   standard twin shots            trait 집중: 3 s without being hit -> attack +15% (until the next hit)
##   플레어   fireballs                       trait 불씨: hitting a burning enemy adds 0.3 s to its burn (up to 8 s)
##   스플리터 wide spread                     trait 분열: every 5th volley has 2 more shots
##   타이탄   shotgun: 5 heavy pellets, short trait 장갑: contact damage taken x0.4, ramming deals 6x attack; hit -> +30% speed for 2 s
##   스위프트 rapid taps: twice as fast, light trait 질주: a kill gives 4 stamina
##   피어서   a lance that starts slow and     trait 관통 가속: each enemy a shot has passed through adds +12% to it
##            accelerates (Brawl Stars mage)

## rate: fire rate factor; damage: per shot; pellets: extra shots per volley; spread: fan factor; speed: start speed factor;
## radius: hitbox radius (drawn to match); life: seconds before it fades (0 = normal); accel: speed gained per second (px/s^2);
## max_speed: the cap for an accelerating shot.
const WEAPONS := {
	"orion": {"rate": 1.0, "damage": 1.0, "pellets": 0, "spread": 1.0, "speed": 1.0, "radius": 4.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0},
	"flare": {"rate": 0.9, "damage": 1.15, "pellets": 0, "spread": 1.0, "speed": 0.9, "radius": 5.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0},
	"splitter": {"rate": 1.0, "damage": 0.9, "pellets": 0, "spread": 1.8, "speed": 1.0, "radius": 4.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0},
	"titan": {"rate": 0.6, "damage": 0.5, "pellets": 4, "spread": 2.2, "speed": 1.45, "radius": 7.5, "life": 0.55, "accel": 0.0, "max_speed": 0.0},
	"swift": {"rate": 2.0, "damage": 0.55, "pellets": 0, "spread": 0.7, "speed": 1.3, "radius": 3.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0},
	"piercer": {"rate": 0.8, "damage": 1.3, "pellets": 0, "spread": 0.8, "speed": 0.35, "radius": 5.0, "life": 0.0, "accel": 1500.0, "max_speed": 1100.0},
}

## The text shown on the selection screen.
const TRAITS := {
	"orion": ["집중", "3초 동안 맞지 않으면 공격력 +15% (맞을 때까지)"],
	"flare": ["불씨", "불타는 적을 맞히면 화상 시간 +0.3초 (최대 8초)"],
	"splitter": ["분열", "5번째 사격마다 탄 2발 추가"],
	"titan": ["장갑", "충돌 피해 60% 감소, 들이받으면 공격력 6배 피해, 맞으면 2초간 이동 속도 +30%"],
	"swift": ["질주", "적 처치 시 스테미나 +4"],
	"piercer": ["관통 가속", "탄이 적을 하나 뚫을 때마다 그 탄의 피해 +12%"],
}
const WEAPON_TEXT := {
	"orion": "쌍열 기본탄", "flare": "화염구", "splitter": "넓은 산개탄", "titan": "산탄 (근거리 5발, 큰 탄)",
	"swift": "연사 (두 배 빠르고 가벼운 탄)", "piercer": "가속 창 (느리게 나가 점점 빨라짐)",
}

static func weapon(ship_id: String) -> Dictionary:
	return WEAPONS.get(ship_id, WEAPONS.orion)

## Moves an accelerating shot's speed on (the piercer's lance).
static func accelerate(bullet: Dictionary, dt: float) -> void:
	var accel := float(bullet.get("accel", 0.0))
	if accel <= 0.0: return
	var speed: float = Vector2(bullet.velocity).length()
	var faster := minf(float(bullet.get("max_speed", 900.0)), speed + accel * dt)
	if speed > 0.001: bullet.velocity = Vector2(bullet.velocity) / speed * faster

## The attack factor from the ship's trait at this moment (오리온's 집중).
static func attack_factor(s: RefCounted) -> float:
	if String(s.ship_id) == "orion" and float(s.elapsed) - float(s.last_hit_at) >= 3.0: return 1.15
	return 1.0

static func speed_factor(s: RefCounted) -> float:
	return 1.3 if String(s.ship_id) == "titan" and float(s.trait_speed_until) > float(s.elapsed) else 1.0

static func contact_taken_factor(s: RefCounted) -> float:
	return 0.4 if String(s.ship_id) == "titan" else 1.0

static func ram_damage(s: RefCounted) -> float:
	return s.attack_damage() * 6.0 if String(s.ship_id) == "titan" else 25.0

static func on_hurt(s: RefCounted) -> void:
	s.last_hit_at = s.elapsed
	if String(s.ship_id) == "titan": s.trait_speed_until = s.elapsed + 2.0

static func on_kill(s: RefCounted, enemy: Dictionary) -> void:
	if String(s.ship_id) == "swift" and not bool(enemy.get("hatchling", false)): s.stamina = minf(s.max_stamina(), s.stamina + 4.0)

## A hit by one of the ship's own shots: the flare's ember and the piercer's growing lance.
static func on_bullet_hit(s: RefCounted, bullet: Dictionary, enemy: Dictionary) -> void:
	match String(s.ship_id):
		"flare":
			if float(enemy.get("burn_time", 0.0)) > 0.0: enemy.burn_time = minf(8.0, float(enemy.burn_time) + 0.3)
		"piercer":
			bullet.damage = float(bullet.damage) * 1.12

## Extra shots this volley (스플리터's every fifth).
static func extra_shots(s: RefCounted) -> int:
	if String(s.ship_id) != "splitter": return 0
	s.volleys = int(s.volleys) + 1
	return 2 if int(s.volleys) % 5 == 0 else 0
