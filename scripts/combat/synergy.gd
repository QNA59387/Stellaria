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
	"barrier_charge": ["방벽"], "barrier_wait": ["방벽"], "barrier_atk": ["방벽"], "barrier_invuln": ["방벽"], "barrier_wave": ["방벽"],
	"hp_pct": ["체력"], "full_guard": ["체력"], "full_atk": ["체력"], "crisis_guard": ["체력"], "hurt_invuln": ["체력"], "giant": ["체력"],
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
const SOURCES := {"화염": ["incendiary"], "빙결": ["freeze", "frost_shot"], "전기": ["chain", "shock_shot"], "소환": ["drone", "orbit"], "흡수": ["leech"]}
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
	return "" if tags.is_empty() else "〔%s〕" % "·".join(PackedStringArray(tags))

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
	s.fields.append({"pos": at, "radius": radius, "power": zone_power(s, 0.25), "life": life, "shot": true})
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
		s.Effects.damage(s, enemy, minf(float(enemy.hp) * 0.01 * s.stat("shock_hp"), cap))

# --- Lightning ------------------------------------------------------------------------------------------
static func shock_scale(s: RefCounted) -> float:
	return (1.0 + 0.25 * s.stat("shock_power") + 0.25 * level(s, "전기")) * (1.0 + 0.01 * s.stat("shock_dmg"))

# --- Damage dealt by the ship (a factor on `attack_damage`) ---------------------------------------------
static func attack_factor(s: RefCounted) -> float:
	var factor := 1.0
	if s.stat("barrier_power") > 0 and s.shield > 0 and s.shield_lock <= 0: factor *= 1.0 + 0.15 * s.stat("barrier_power")
	var summons := mini(7, int(s.stat("drone"))) + int(s.stat("orbit"))
	if s.stat("summon_link") > 0 and summons > 0: factor *= 1.0 + 0.06 * s.stat("summon_link") * summons
	if s.stat("vital_power") > 0: factor *= 1.0 + 0.04 * s.stat("vital_power") * maxf(0.0, s.max_hp - 100.0) / 50.0
	factor *= 1.0 + 0.08 * level(s, "체력")
	if s.stat("barrier_atk") > 0 and s.shield > 0 and s.shield_lock <= 0: factor *= 1.0 + 0.01 * s.stat("barrier_atk")
	if s.stat("full_atk") > 0 and s.hp >= s.max_hp - 0.001: factor *= 1.0 + 0.01 * s.stat("full_atk")
	if s.stat("giant") > 0: factor *= 1.0 + 0.01 * s.stat("giant") * maxf(0.0, s.max_hp - 100.0) / 50.0
	return factor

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
	return 1.0 + 0.35 * s.stat("summon_power")

static func drone_interval(s: RefCounted) -> float:
	return 0.55 * (1.0 - 0.15 * level(s, "소환"))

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
			s.Effects.damage(s, enemy, s.attack_damage() * power)
	s.Effects.visual(s, "nova", s.player, 260)

# --- Life and health ------------------------------------------------------------------------------------
static func regen_bonus(s: RefCounted) -> float:
	return 0.5 * level(s, "체력")

## One enemy has just died. `was_burning` and `was_frozen` are read before the kill cleared anything.
static func on_kill(s: RefCounted, enemy: Dictionary) -> void:
	var rank: float = s.stat("life_kill")
	if rank > 0: s.heal(0.6 * rank * (1.0 + level(s, "흡수")))
	var burning := float(enemy.get("burn_time", 0.0)) > 0.0
	if burning and s.stat("fire_blast") > 0:
		for other: Dictionary in s.Effects.nearby(s, enemy.pos, 110.0, enemy.id):
			s.Effects.damage(s, other, s.attack_damage() * 0.01 * s.stat("fire_blast"))
		s.Effects.visual(s, "blast", enemy.pos, 110)
	if burning and (s.stat("fire_spread") > 0 or s.stat("fire_chain") > 0):
		var reach: float = (90.0 + 40.0 * s.stat("fire_spread") if s.stat("fire_spread") > 0 else 40.0) + s.stat("fire_chain")
		for other: Dictionary in s.Effects.nearby(s, enemy.pos, reach, enemy.id):
			other.burn = maxf(float(other.get("burn", 0.0)), float(other.max_hp) * 0.005 * burn_scale(s))
			other.burn_time = burn_time(s)
		s.Effects.visual(s, "blast", enemy.pos, reach)
	if s.stat("frost_shatter") > 0 and in_frost(s, enemy.pos):
		for other: Dictionary in s.Effects.nearby(s, enemy.pos, 110.0, enemy.id):
			s.Effects.damage(s, other, s.attack_damage() * 3.0 * s.stat("frost_shatter"))
		s.Effects.visual(s, "freeze", enemy.pos, 110)
