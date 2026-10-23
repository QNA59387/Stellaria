extends RefCounted
## Card families and their synergies (user direction 2026-10-15: a single-run deck-building roguelike where
## cards link to each other). Seven families: 화염, 빙결, 전기, 방벽, 소환, 흡수, 체력.
##  - Every card belongs to zero or more families through its effect (TAGS).
##  - Owning 3 / 6 card ranks of a family switches on its set bonus (`level`).
##  - New synergy cards (fire_power, frost_brittle, ...) are plain stat cards; this module reads them.
## Pure rules; the callers are run_state.gd (damage, kills, shield break) and card_effects.gd (hits).

const FAMILIES := ["화염", "빙결", "전기", "방벽", "소환", "흡수", "체력"]
const TAGS := {
	"incendiary": ["화염"], "blast": ["화염"], "missile": ["화염"], "sun": ["화염"], "meteor": ["화염"], "cataclysm": ["화염"],
	"fire_power": ["화염"], "fire_weaken": ["화염"], "fire_spread": ["화염"],
	"frost_shot": ["빙결"], "shock_shot": ["전기"],
	"frost_slow": ["빙결"], "frost_area": ["빙결"], "frost_time": ["빙결"], "frost_rate": ["빙결"], "frost_count": ["빙결"], "frost_bullet": ["빙결"], "frost_chill": ["빙결"],
	"shock_count": ["전기"], "shock_range": ["전기"], "shock_dmg": ["전기"], "shock_stun": ["전기"], "shock_hp": ["전기"],
	"shield_scale": ["방벽"], "barrier_charge": ["방벽"], "barrier_wait": ["방벽"], "barrier_atk": ["방벽"], "barrier_invuln": ["방벽"], "barrier_wave": ["방벽"], "barrier_ward": ["방벽"],
	"crisis_atk": ["체력"], "crisis_rate": ["체력"],
	"hp_pct": ["체력"], "full_guard": ["체력"], "full_atk": ["체력"], "crisis_guard": ["체력"], "hurt_invuln": ["체력"], "giant": ["체력"],
	"seeker": ["소환"], "summon_dmg": ["소환"], "summon_rate": ["소환"], "seeker_max": ["소환"], "seeker_life": ["소환"], "seeker_speed": ["소환"], "seeker_dmg": ["소환"], "summon_cmd": ["소환"],
	"kill_heal": ["흡수"], "lifesteal": ["흡수"], "exec_pct": ["흡수"], "blood_price": ["흡수"],
	"fire_burn": ["화염"], "fire_time": ["화염"], "ignite_area": ["화염"], "fire_chain": ["화염"], "fire_blast": ["화염"], "fire_vuln": ["화염"],
	"freeze": ["빙결"], "slow": ["빙결"], "frost_brittle": ["빙결"], "frost_shatter": ["빙결"],
	"chain": ["전기"], "cascade": ["전기"], "rebound": ["전기"], "storm": ["전기"], "judgment": ["전기"],
	"shock_power": ["전기"], "arc_reach": ["전기"],
	"shield": ["방벽"], "shield_regen": ["방벽"], "gravity": ["방벽"], "aegis": ["방벽"], "nova": ["방벽"],
	"barrier_power": ["방벽"], "barrier_burst": ["방벽"],
	"drone": ["소환"], "orbit": ["소환"], "nebula": ["소환"], "summon_power": ["소환"], "summon_link": ["소환"],
	"leech": ["흡수"], "regen": ["흡수"], "execute": ["흡수"], "rage": ["흡수"], "revive": ["흡수"], "life_kill": ["흡수"],
	"hp": ["체력"], "heart": ["체력", "흡수"], "vital_power": ["체력"],
}

## An attribute is switched on by owning one of its source cards (화염탄 = 성운 소이탄, 빙결탄, 감전탄 ...). Until then its
## modifier cards and card lines are not offered. 방벽, 체력 and neutral are always on.
const SOURCES := {"화염": ["incendiary"], "빙결": ["freeze", "frost_shot"], "전기": ["chain", "shock_shot"], "소환": ["drone", "orbit", "seeker"], "흡수": ["leech", "execute"]}
## Catalog cards that only modify an attribute (offered once it is on).
const MODIFIER_CARDS := ["fire_power", "fire_weaken", "fire_spread", "frost_brittle", "frost_shatter", "shock_power", "arc_reach", "summon_power", "summon_link", "life_kill"]

static func active(stats: Dictionary, group: String) -> bool:
	if not SOURCES.has(group): return true
	for effect: String in SOURCES[group]:
		if float(stats.get(effect, 0.0)) > 0.0: return true
	return false

static func card_allowed(stats: Dictionary, card: Dictionary) -> bool:
	if String(card.get("effect", "")) not in MODIFIER_CARDS: return true
	var tags := tags_of(card)
	return tags.is_empty() or active(stats, String(tags[0]))

static func tags_of(card: Dictionary) -> Array:
	return TAGS.get(String(card.get("effect", "")), [])

## "〔화염〕" or "〔전기·화염〕" for the card faces; empty without a family.
static func tag_text(card: Dictionary) -> String:
	var tags := tags_of(card)
	return "" if tags.is_empty() else "[%s]" % "/".join(PackedStringArray(tags))

## Ranks owned in a family.
static func count(s: RefCounted, family: String) -> int:
	var total := 0
	for card: Dictionary in s.pool:
		var owned := int(s.owned.get(card.id, 0))
		if owned > 0 and family in tags_of(card): total += owned
	return total

## 0 below three ranks, 1 from three, 2 from six.
static func level(s: RefCounted, family: String) -> int:
	var n := count(s, family)
	return 2 if n >= 6 else (1 if n >= 3 else 0)

# --- Fire -----------------------------------------------------------------------------------------------
static func burn_scale(s: RefCounted) -> float:
	return 1.0 + 0.4 * s.stat("fire_power") + 0.4 * level(s, "화염") + 0.01 * s.stat("fire_burn")

static func burn_time(s: RefCounted) -> float:
	return 3.5 + 1.5 * level(s, "화염") + s.stat("fire_time")

## 화염 취약: a burning enemy takes this much more from a hit.
static func fire_vulnerability(s: RefCounted, enemy: Dictionary) -> float:
	if float(enemy.get("burn_time", 0.0)) <= 0.0: return 1.0
	return 1.0 + 0.01 * s.stat("fire_vuln")

## Damage an enemy that is on fire deals to the player (contact and shots): -15% per rank of 그을린 장갑.
static func enemy_damage_factor(s: RefCounted, enemy: Dictionary) -> float:
	var factor := 1.0
	if float(enemy.get("burn_time", 0.0)) > 0.0: factor *= maxf(0.3, 1.0 - 0.15 * s.stat("fire_weaken"))
	# 한파: an enemy inside a cold zone deals less.
	if s.stat("frost_chill") > 0 and in_frost(s, enemy.pos): factor *= maxf(0.3, 1.0 - 0.01 * s.stat("frost_chill"))
	return factor

# --- Frost ----------------------------------------------------------------------------------------------
static func in_frost(s: RefCounted, at: Vector2) -> bool:
	for field: Dictionary in s.fields:
		if at.distance_squared_to(field.pos) < field.radius * field.radius: return true
	return false

static func field_scale(s: RefCounted) -> float:
	return (1.0 + 0.25 * level(s, "빙결")) * (1.0 + 0.01 * s.stat("frost_area"))

## The slow of a cold zone: the card's own plus the 감속량 line, never more than 90%.
static func zone_power(s: RefCounted, base: float) -> float:
	return minf(0.9, base + 0.01 * s.stat("frost_slow"))

static func zone_life(s: RefCounted, base: float) -> float:
	return base + s.stat("frost_time")

static func zone_limit(s: RefCounted) -> int:
	return 8 + int(s.stat("frost_count"))

## 생성 간격 -%: scales how often zones appear.
static func zone_rate(s: RefCounted) -> float:
	return 1.0 - 0.01 * minf(70.0, s.stat("frost_rate"))

## 빙결탄: a hit opens a cold zone where it lands (an existing nearby shot zone is only refreshed).
static func frost_shot_zone(s: RefCounted, at: Vector2) -> void:
	var rank: float = s.stat("frost_shot")
	if rank <= 0 or s.frost_cd > 0.0: return
	s.frost_cd = 0.5 * zone_rate(s)
	var radius: float = (62.0 + 8.0 * rank) * field_scale(s)
	var life := zone_life(s, 2.0)
	for field: Dictionary in s.fields:
		if bool(field.get("shot", false)) and at.distance_to(field.pos) < 40.0:
			field.life = maxf(float(field.life), life)
			return
	if s.fields.size() >= zone_limit(s): return
	s.fields.append({"pos": at, "radius": radius, "power": zone_power(s, 0.25), "life": life, "shot": true, "age": 0.0})
	s.Effects.visual(s, "freeze", at, radius)

# --- Lightning lines ------------------------------------------------------------------------------------
## Targets the chain reaches beyond the hit enemy: 연쇄 번개 cards, 감전탄 (2, +1 per rank beyond the first) and the 연쇄 적 수 line.
static func chain_targets(s: RefCounted) -> int:
	var base := int(s.stat("chain")) + (int(s.stat("arc_reach")) if s.stat("chain") > 0 else 0)
	if s.stat("shock_shot") > 0: base += 1 + int(s.stat("shock_shot"))
	if base > 0: base += int(s.stat("shock_count"))
	return base

static func chain_reach(s: RefCounted, base: float) -> float:
	return base * (1.0 + 0.01 * s.stat("shock_range"))

## Extra effects on an enemy the chain reached: stun, and a share of its current health.
static func shock_hit(s: RefCounted, enemy: Dictionary) -> void:
	var boss := int(enemy.kind) in [13, 14]
	if s.stat("shock_stun") > 0 and not boss and enemy.hp > 0:
		enemy.stun_time = maxf(float(enemy.get("stun_time", 0.0)), s.stat("shock_stun"))
	if s.stat("shock_hp") > 0 and enemy.hp > 0:
		var cap: float = s.attack_damage() * (3.0 if boss else 30.0)
		s.Effects.hit(s, "shock_hp", enemy, minf(float(enemy.hp) * 0.01 * s.stat("shock_hp"), cap), true, true, "shock")

# --- Lightning ------------------------------------------------------------------------------------------
static func shock_scale(s: RefCounted) -> float:
	return (1.0 + 0.25 * s.stat("shock_power") + 0.25 * level(s, "전기")) * (1.0 + 0.01 * s.stat("shock_dmg"))

# --- Damage dealt by the ship (a factor on `attack_damage`) ---------------------------------------------
static func attack_factor(s: RefCounted) -> float:
	var factor := 1.0
	if s.stat("barrier_power") > 0 and s.shield > 0 and s.shield_lock <= 0: factor *= 1.0 + 0.15 * s.stat("barrier_power")
	var summons := mini(7, int(s.stat("drone"))) + int(s.stat("orbit"))
	if s.stat("summon_link") > 0 and summons > 0: factor *= 1.0 + 0.06 * s.stat("summon_link") * summons
	if s.stat("vital_power") > 0: factor *= 1.0 + 0.08 * s.stat("vital_power") * maxf(0.0, s.max_hp - 100.0) / 50.0 # 2026-10-23: 8% (was 4%)
	factor *= 1.0 + 0.08 * level(s, "체력")
	if s.stat("barrier_atk") > 0 and s.shield > 0 and s.shield_lock <= 0: factor *= 1.0 + 0.01 * s.stat("barrier_atk")
	if s.stat("summon_cmd") > 0: factor *= 1.0 + 0.01 * s.stat("summon_cmd") * float(summons + s.seekers.size())
	if s.stat("body_scale") > 0: factor *= 1.0 + 0.01 * s.stat("body_scale") * (s.max_hp + s.stat("shield")) / 100.0
	if s.stat("shield_scale") > 0: factor *= 1.0 + 0.01 * s.stat("shield_scale") * maxf(0.0, s.stat("shield") - 25.0) / 25.0
	if s.stat("crisis_atk") > 0: factor *= 1.0 + 0.01 * s.stat("crisis_atk") * missing_part(s)
	if s.stat("blood_price") > 0: factor *= 1.0 + 0.01 * s.stat("blood_price") * missing_part(s)
	if s.stat("full_atk") > 0 and s.hp >= s.max_hp - 0.001: factor *= 1.0 + 0.01 * s.stat("full_atk")
	if s.stat("giant") > 0: factor *= 1.0 + 0.01 * s.stat("giant") * maxf(0.0, s.max_hp - 100.0) / 50.0
	return factor

## How much of the low-health bonus applies: 0 at full health, rising evenly to 1 at 30% health and below
## (2026-10-23: it used to reach the full bonus only at 0% health, so it hardly ever did anything).
const CRISIS_FULL_AT := 0.3
static func missing_part(s: RefCounted) -> float:
	var part := clampf(s.hp / maxf(1.0, s.max_hp), 0.0, 1.0)
	return clampf((1.0 - part) / (1.0 - CRISIS_FULL_AT), 0.0, 1.0)

## 위기의 속도: the fire rate factor at the current health (1.0 at full health).
static func crisis_rate(s: RefCounted) -> float:
	return 1.0 + 0.01 * s.stat("crisis_rate") * missing_part(s)

## Extra damage a hit does to `enemy`: 거물 사냥 scales the hit up with the target's maximum health, 체력 비례 타격 adds a share of its
## current health (capped: 25 shots on ordinary enemies, 3 on bosses).
static func target_bonus(s: RefCounted, enemy: Dictionary, amount: float) -> float:
	var total := amount
	if s.stat("big_hunter") > 0: total *= 1.0 + 0.01 * s.stat("big_hunter") * clampf(float(enemy.max_hp) / 300.0, 0.0, 3.0)
	if s.stat("target_hp") > 0:
		var cap: float = s.attack_damage() * (3.0 if int(enemy.kind) in [13, 14] else 25.0)
		total += minf(float(enemy.hp) * 0.01 * s.stat("target_hp"), cap)
	if s.stat("focus_fire") > 0 and int(enemy.id) == int(s.focus_id):
		total *= 1.0 + 0.01 * s.stat("focus_fire") * float(s.focus_stacks)
	return total

## Same-target stacks (집중 사격 damage, 연속 타격 가속 fire rate). Rule (2026-10-20, reported to the
## user): only the FIRST enemy a main-gun shot hits counts -- drone shots, fragments, the later victims
## of a piercing shot, chain lightning and burns never change the mark. A counting hit on the marked
## enemy adds a stack (up to FOCUS_MAX); on another enemy it moves the mark there with no stack.
const FOCUS_MAX := 5

static func focus_active(s: RefCounted) -> bool:
	return s.stat("focus_fire") > 0 or s.stat("focus_rate") > 0

static func focus_hit(s: RefCounted, bullet: Dictionary, enemy: Dictionary) -> void:
	if not focus_active(s) or bool(bullet.get("drone", false)) or not bullet.has("launch_angle") or bool(bullet.get("focus_counted", false)): return
	bullet.focus_counted = true
	if int(enemy.id) == int(s.focus_id): s.focus_stacks = mini(FOCUS_MAX, int(s.focus_stacks) + 1)
	else: s.focus_id = int(enemy.id); s.focus_stacks = 0

## The mark leaves an enemy that is dead or gone.
static func focus_cleanup(s: RefCounted) -> void:
	if int(s.focus_id) == 0: return
	for enemy: Dictionary in s.enemies:
		if int(enemy.id) == int(s.focus_id) and enemy.hp > 0: return
	s.focus_id = 0; s.focus_stacks = 0

## 연속 타격 가속: fire rate factor from the stacks on the marked enemy.
static func focus_rate_factor(s: RefCounted) -> float:
	return 1.0 + 0.01 * s.stat("focus_rate") * float(s.focus_stacks) if s.stat("focus_rate") > 0 and int(s.focus_id) != 0 else 1.0

## 상태 이상 차단: while the shield holds, burns and burning ground do no damage.
static func status_warded(s: RefCounted) -> bool:
	return s.stat("barrier_ward") > 0 and s.shield > 0 and s.shield_lock <= 0

## Damage taken on health: 풀피 방어 at full health, 위기 방어 below 30%.
static func hp_hit_factor(s: RefCounted) -> float:
	var factor := 1.0
	if s.stat("full_guard") > 0 and s.hp >= s.max_hp - 0.001: factor *= 1.0 - 0.01 * minf(50.0, s.stat("full_guard"))
	if s.stat("crisis_guard") > 0 and s.hp < s.max_hp * 0.3: factor *= 1.0 - 0.01 * minf(50.0, s.stat("crisis_guard"))
	return factor

## Seconds a broken shield takes to come back (10, shortened by 재생성 대기 단축, never under 3).
static func shield_lock_time(s: RefCounted) -> float:
	return maxf(3.0, 10.0 - s.stat("barrier_wait"))

static func summon_scale(s: RefCounted) -> float:
	return 1.0 + 0.35 * s.stat("summon_power") + 0.01 * s.stat("summon_dmg")

static func drone_interval(s: RefCounted) -> float:
	return 0.55 * (1.0 - 0.15 * level(s, "소환")) / (1.0 + 0.01 * s.stat("summon_rate"))

# --- Barrier --------------------------------------------------------------------------------------------
static func shield_regen_bonus(s: RefCounted) -> float:
	return 0.4 * level(s, "방벽")

static func shield_regen_scale(s: RefCounted) -> float:
	return 1.0 + 0.01 * s.stat("barrier_charge")

## The shield has just broken: 방벽 폭발 hits everything close.
static func on_shield_break(s: RefCounted) -> void:
	var power: float = 8.0 * s.stat("barrier_burst") + s.stat("barrier_wave")
	if power <= 0: return
	for enemy: Dictionary in s.enemies:
		if enemy.hp > 0 and s.player.distance_to(enemy.pos) < 260.0 + enemy.radius:
			s.Effects.hit(s, "barrier_burst" if s.stat("barrier_burst") > 0 else "barrier_wave", enemy, s.attack_damage() * power, true, true, "blast")
	s.Effects.visual(s, "nova", s.player, 260)

# --- Life and health ------------------------------------------------------------------------------------
static func regen_bonus(s: RefCounted) -> float:
	return 0.5 * level(s, "체력")

## One enemy has just died. `was_burning` and `was_frozen` are read before the kill cleared anything.
static func on_kill(s: RefCounted, enemy: Dictionary) -> void:
	spawn_seeker(s, enemy.pos, int(enemy.get("seeker_gen", 0)))
	if s.stat("kill_heal") > 0: s.heal(s.stat("kill_heal") * (1.0 + level(s, "흡수")))
	var rank: float = s.stat("life_kill")
	if rank > 0: s.heal(0.6 * rank * (1.0 + level(s, "흡수")))
	var burning := float(enemy.get("burn_time", 0.0)) > 0.0
	if burning and s.ult_fire > 0.0:
		for other: Dictionary in s.Effects.nearby(s, enemy.pos, 150.0, enemy.id):
			other.burn = maxf(float(other.get("burn", 0.0)), float(other.max_hp) * 0.03)
			other.burn_time = 6.0
	if burning and s.stat("fire_blast") > 0:
		for other: Dictionary in s.Effects.nearby(s, enemy.pos, 110.0, enemy.id):
			s.Effects.hit(s, "fire_blast", other, s.attack_damage() * 0.01 * s.stat("fire_blast"), true, true, "burn")
		s.Effects.visual(s, "blast", enemy.pos, 110)
	if burning and (s.stat("fire_spread") > 0 or s.stat("fire_chain") > 0):
		var reach: float = (90.0 + 40.0 * s.stat("fire_spread") if s.stat("fire_spread") > 0 else 40.0) + s.stat("fire_chain")
		for other: Dictionary in s.Effects.nearby(s, enemy.pos, reach, enemy.id):
			other.burn = maxf(float(other.get("burn", 0.0)), float(other.max_hp) * 0.005 * burn_scale(s))
			other.burn_time = burn_time(s)
		s.Effects.visual(s, "blast", enemy.pos, reach)
	if s.stat("frost_shatter") > 0 and in_frost(s, enemy.pos):
		for other: Dictionary in s.Effects.nearby(s, enemy.pos, 110.0, enemy.id):
			s.Effects.hit(s, "frost_shatter", other, s.attack_damage() * 3.0 * s.stat("frost_shatter"), true, true, "frost")
		s.Effects.visual(s, "freeze", enemy.pos, 110)

# --- 추적 소환수 (seekers) --------------------------------------------------------------------------------
static func seeker_cap(s: RefCounted) -> int:
	return 4 + 2 * int(s.stat("seeker")) + int(s.stat("seeker_max"))

## A kill opens a seeker where the enemy fell; a seeker's own kill may open the next one, up to three links.
static func spawn_seeker(s: RefCounted, at: Vector2, gen: int) -> void:
	if s.stat("seeker") <= 0 or gen >= 3 or s.seekers.size() >= seeker_cap(s): return
	s.seekers.append({"pos": at, "velocity": Vector2.from_angle(s.rng.randf() * TAU) * 240.0, "life": 4.0 + s.stat("seeker_life"), "gen": gen})

static func step_seekers(s: RefCounted, dt: float) -> void:
	for seeker: Dictionary in s.seekers.duplicate():
		seeker.life = float(seeker.life) - dt
		if seeker.life <= 0.0:
			s.seekers.erase(seeker)
			continue
		var target: Dictionary = {}
		var best := INF
		for enemy: Dictionary in s.enemies:
			if enemy.hp <= 0 or int(enemy.kind) == 24: continue
			var distance: float = seeker.pos.distance_squared_to(enemy.pos)
			if distance < best:
				best = distance
				target = enemy
		var speed: float = 380.0 * (1.0 + 0.01 * s.stat("seeker_speed"))
		if target.is_empty():
			seeker.velocity = seeker.velocity.lerp(Vector2.ZERO, minf(1.0, dt * 2.0))
			seeker.pos += seeker.velocity * dt
			continue
		seeker.velocity = seeker.velocity.lerp(seeker.pos.direction_to(target.pos) * speed, minf(1.0, dt * 7.0))
		seeker.pos += seeker.velocity * dt
		if seeker.pos.distance_to(target.pos) < float(target.radius) + 10.0:
			target.seeker_gen = int(seeker.gen) + 1
			s.Effects.hit(s, "seeker", target, s.attack_damage() * 1.5 * summon_scale(s) * (1.0 + 0.01 * s.stat("seeker_dmg")), true, true, "seeker")
			s.Effects.visual(s, "blast", target.pos, 46)
			s.seekers.erase(seeker)

# --- Absorb ---------------------------------------------------------------------------------------------
## Health fraction at or under which a hit executes (0 = none). `rank` is the 공허 처형탄 stage.
static func execute_threshold(s: RefCounted, rank: float) -> float:
	var base := minf(0.3, 0.10 + 0.05 * rank) if rank > 0 else 0.0
	return minf(0.4, base + 0.01 * s.stat("exec_pct"))

# --- Perks (specialties chosen at level 10, 20, 30; the same for every ship) -------------------------------
const PERK_PAIRS := {
	10: [
		{"id": "perk_dash", "name": "섬광 대쉬", "description": "대쉬하는 동안 무적이 됩니다."},
		{"id": "perk_parry", "name": "패링", "description": "우클릭으로 패링: 0.3초 동안 탄·레이저·장판 등 거의 모든 공격을 막고, 가까운 적 탄은 공격력 5배로 되받아칩니다. 막으면 3초간 공격력 +30%. 재사용 2초, 아무것도 못 막으면 대기 없음."},
	],
	20: [
		{"id": "perk_boomerang", "name": "돌아오는 탄", "description": "탄이 화면 끝에 닿거나 관통 횟수를 다 쓰면 우주선으로 되돌아오며, 오는 길의 적을 모두 꿰뚫습니다. (돌아올 때 피해 60%)"},
		{"id": "perk_bounce", "name": "벽 반사탄", "description": "탄이 화면 가장자리에서 한 번 튕기고, 튕긴 뒤에는 피해가 50% 늘어납니다. 관통이 +3 됩니다."},
	],
	30: [
		{"id": "perk_laser", "name": "레이저", "description": "탄 대신 레이저를 쏩니다. 사거리·관통 무한, 벽에 한 번 튕기면 피해 +50%. 레이저 피해 130%. (돌아오는 탄·벽 반사탄은 적용되지 않음)"},
		{"id": "perk_lastword", "name": "최후의 반격", "description": "죽을 만큼의 피해를 막고 체력 50%로 일어섭니다. 적 탄이 모두 사라지고 공격력 40배 폭발. 120초마다 다시 충전됩니다."},
	],
}

static func perk_pair(level: int, owned: Dictionary) -> Array[Dictionary]:
	var pair: Array[Dictionary] = []
	if not PERK_PAIRS.has(level): return pair
	for perk: Dictionary in PERK_PAIRS[level]:
		if int(owned.get(perk.id, 0)) > 0: return []
		pair.append({"id": perk.id, "name": perk.name, "tier": 7, "effect": perk.id, "value": 1.0, "description": perk.description, "cap": 1, "perk": true})
	return pair

## Per-tick perk upkeep: the laser flashes fade.
static func step_perks(s: RefCounted, dt: float) -> void:
	for beam: Dictionary in s.beams.duplicate():
		beam.life = float(beam.life) - dt
		if beam.life <= 0.0: s.beams.erase(beam)

## 벽 반사탄: the bullet bounces off the edge of the field once, +50% damage afterwards and free to hit again.
static func bounce_step(s: RefCounted, bullet: Dictionary) -> bool:
	var edge := Rect2(0.0, 78.0, 1280.0, 642.0)
	var bounced := false
	if bullet.pos.x < edge.position.x: bullet.pos.x = edge.position.x; bullet.velocity.x = absf(bullet.velocity.x); bounced = true
	elif bullet.pos.x > edge.end.x: bullet.pos.x = edge.end.x; bullet.velocity.x = -absf(bullet.velocity.x); bounced = true
	if bullet.pos.y < edge.position.y: bullet.pos.y = edge.position.y; bullet.velocity.y = absf(bullet.velocity.y); bounced = true
	elif bullet.pos.y > edge.end.y: bullet.pos.y = edge.end.y; bullet.velocity.y = -absf(bullet.velocity.y); bounced = true
	if not bounced: return false
	bullet.bounce_left = int(bullet.bounce_left) - 1
	# 굴절 분열 (피어서): the shot that bounces is replaced by two shots of 75% each, splitting apart, starting at half speed and
	# speeding up to twice the lance's top speed; they may bounce again but never split again (true = remove the original).
	if s.StartUpgrades.active(s, "su_piercer_refract") and not bool(bullet.get("split", false)):
		var up: Dictionary = s.StartUpgrades.find("su_piercer_refract")
		# 2026-10-23: slower at first (25%), and the top speed is the lance's own top speed with every speed card counted;
		# the pieces do not pierce, and the split flashes.
		var speed: float = Vector2(bullet.velocity).length()
		var top: float = float(s.ShipKits.weapon("piercer").max_speed) * (1.0 + s.stat("velocity"))
		s.effect.emit("refract_split", bullet.pos, Vector2(bullet.velocity).normalized(), 46.0)
		for side in [-1.0, 1.0]:
			var piece: Dictionary = bullet.duplicate(true)
			piece.split = true
			piece.damage = float(bullet.damage) * float(up.split_share)
			piece.velocity = Vector2(bullet.velocity).rotated(float(up.split_angle) * side).normalized() * speed * float(up.start_speed)
			piece.accel = maxf(600.0, float(bullet.get("accel", 0.0)))
			piece.max_speed = top
			piece.bounce_left = 1
			piece.pierce = 0
			piece.boomerang = false
			piece.hit = {}
			s.bullets.append(piece)
		return true
	bullet.damage = float(bullet.damage) * 1.5
	bullet.hit = {}
	bullet.target_id = 0
	return false

## The field the beams and bouncing bullets live in.
const FIELD := Rect2(0.0, 78.0, 1280.0, 642.0)

## Distance along `direction` from `from` to the edge of the field, and whether the edge hit is a side wall.
static func ray_exit(from: Vector2, direction: Vector2) -> Array:
	var tx := INF
	var ty := INF
	if direction.x > 0.0001: tx = (FIELD.end.x - from.x) / direction.x
	elif direction.x < -0.0001: tx = (FIELD.position.x - from.x) / direction.x
	if direction.y > 0.0001: ty = (FIELD.end.y - from.y) / direction.y
	elif direction.y < -0.0001: ty = (FIELD.position.y - from.y) / direction.y
	return [maxf(0.0, minf(tx, ty)), tx <= ty]

## 레이저: one hit-scan beam from `from` along `direction`. It pierces everything, has unlimited reach and bounces off the
## wall once; each segment does 70% of the shot's damage to every enemy on it, the reflected one +50% on top. The shot's card
## effects apply to the first twelve targets of the whole beam.
static func fire_beam(s: RefCounted, from: Vector2, direction: Vector2, amount: float, crit: bool = false) -> void:
	var shot := {"crit": crit, "damage": 0.0, "radius": 4.0, "hit": {}, "pierce": 999, "age": 0.0, "velocity": direction * 300.0}
	for key: String in ["missile", "cascade", "incendiary", "execute", "knockback", "rebound", "shrapnel"]: shot[key] = s.stat(key)
	var base: float = amount * 1.3 * (1.0 + 0.35 * s.stat("plasma")) # 70% -> 130% (2026-10-23: it could be worse than plain shots)
	var procs := [0]
	var first := ray_exit(from, direction)
	var length: float = first[0]
	_beam_segment(s, from, direction, length, base, shot, procs)
	var corner: Vector2 = from + direction * length
	var bounced := direction
	if bool(first[1]): bounced.x = -bounced.x
	else: bounced.y = -bounced.y
	var second := ray_exit(corner, bounced)
	_beam_segment(s, corner, bounced, second[0], base * 1.5, shot, procs)
	s.beams.append({"from": from, "to": corner, "life": 0.16, "max": 0.16})
	s.beams.append({"from": corner, "to": corner + bounced * float(second[0]), "life": 0.16, "max": 0.16})
	s.shots_fired += 1

static func _beam_segment(s: RefCounted, from: Vector2, direction: Vector2, length: float, damage: float, shot: Dictionary, procs: Array) -> void:
	var hits: Array[Dictionary] = []
	for enemy: Dictionary in s.enemies + s.boss_cores:
		if enemy.hp <= 0: continue
		var offset: Vector2 = enemy.pos - from
		var along: float = offset.dot(direction)
		if along <= 0.0 or along > length + float(enemy.radius) or absf(offset.cross(direction)) >= float(enemy.radius) + 5.0: continue
		hits.append({"enemy": enemy, "along": along})
	hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.along) < float(b.along))
	for hit: Dictionary in hits:
		var enemy: Dictionary = hit.enemy
		if int(enemy.id) < 0:
			s.BossSpecial.hit_core(s, enemy, damage)
		elif int(procs[0]) < 12:
			procs[0] = int(procs[0]) + 1
			shot["damage"] = damage
			shot["hit"] = {}
			s.Effects.impact(s, shot, enemy)
		else:
			s.Effects.damage(s, enemy, damage)

## 돌아오는 탄: the bullet flies on to the edge of the field (or until its pierce runs out, see RunState) and then turns round,
## piercing everything on the way back for 40% damage (2026-10-23: it used to turn after only 0.65 s).
## Returns true when the bullet reached the ship and was removed.
static func boomerang_turn(bullet: Dictionary) -> void:
	if bool(bullet.get("returning", false)): return
	bullet.returning = true
	bullet.hit = {}
	bullet.damage = float(bullet.damage) * 0.6 # 40% -> 60% on the way back (user request 2026-10-23)
	bullet.pierce = 99
	bullet.target_id = 0

static func boomerang_step(s: RefCounted, bullet: Dictionary, dt: float) -> bool:
	if not bool(bullet.get("returning", false)) and (not s.field.grow(-4.0).has_point(bullet.pos) or float(bullet.age) >= 5.0):
		boomerang_turn(bullet)
	if not bool(bullet.get("returning", false)): return false
	var speed: float = maxf(bullet.velocity.length(), 300.0) * 1.15
	bullet.velocity = bullet.velocity.lerp(bullet.pos.direction_to(s.player) * speed, minf(1.0, dt * 7.0))
	if bullet.pos.distance_to(s.player) < 24.0:
		s.bullets.erase(bullet)
		return true
	return false

## 패링: reflects every enemy shot near the ship back at the nearest enemy and gives a moment of invulnerability.
const PARRY_WINDOW := 0.3
const PARRY_COOLDOWN := 2.0
const PARRY_FAIL_GAP := 0.5 # after a failed parry: a short gap instead of the wait, so it cannot be held down
static func parry(s: RefCounted) -> bool:
	if s.stat("perk_parry") <= 0 or s.parry_cd > 0.0 or s.over or s.dying or s.paused: return false
	# Raised 2026-10-23 (nobody took it), revised the same day: a PARRY_WINDOW s window that blocks almost any hit (shots, lasers, zones,
	# bodies; only shots are returned), a 2 s wait, and a failed parry (nothing blocked or returned) gives the wait back.
	s.parry_cd = PARRY_COOLDOWN
	s.parry_time = PARRY_WINDOW
	s.parry_landed = false
	var reflected := 0
	for shot: Dictionary in s.hostile.duplicate():
		if s.player.distance_to(shot.pos) > 200.0: continue
		s.hostile.erase(shot)
		var target: Array[Dictionary] = s.Effects.nearby(s, shot.pos, INF)
		var direction: Vector2 = shot.pos.direction_to(target[0].pos) if not target.is_empty() else shot.velocity.normalized() * -1.0
		s.fire_bullet(shot.pos, direction, s.attack_damage() * 5.0)
		reflected += 1
	if reflected > 0:
		s.parry_power_until = float(s.elapsed) + 3.0
		s.parry_landed = true
	s.event.emit("parry")
	s.feedback.emit("phase", s.player)
	return true
