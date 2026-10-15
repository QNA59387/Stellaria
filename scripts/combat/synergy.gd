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

## Any fire line makes the shots ignite on their own (the old 소이탄 cards still do it too).
static func ignites(s: RefCounted) -> bool:
	for key: String in ["fire_burn", "fire_time", "ignite_area", "fire_chain", "fire_blast", "fire_vuln"]:
		if s.stat(key) > 0: return true
	return false

## 화염 취약: a burning enemy takes this much more from a hit.
static func fire_vulnerability(s: RefCounted, enemy: Dictionary) -> float:
	if float(enemy.get("burn_time", 0.0)) <= 0.0: return 1.0
	return 1.0 + 0.01 * s.stat("fire_vuln")

## Damage an enemy that is on fire deals to the player (contact and shots): -15% per rank of 그을린 장갑.
static func enemy_damage_factor(s: RefCounted, enemy: Dictionary) -> float:
	if float(enemy.get("burn_time", 0.0)) <= 0.0: return 1.0
	return maxf(0.3, 1.0 - 0.15 * s.stat("fire_weaken"))

# --- Frost ----------------------------------------------------------------------------------------------
static func in_frost(s: RefCounted, at: Vector2) -> bool:
	for field: Dictionary in s.fields:
		if at.distance_squared_to(field.pos) < field.radius * field.radius: return true
	return false

static func field_scale(s: RefCounted) -> float:
	return 1.0 + 0.25 * level(s, "빙결")

# --- Lightning ------------------------------------------------------------------------------------------
static func shock_scale(s: RefCounted) -> float:
	return 1.0 + 0.25 * s.stat("shock_power") + 0.25 * level(s, "전기")

# --- Damage dealt by the ship (a factor on `attack_damage`) ---------------------------------------------
static func attack_factor(s: RefCounted) -> float:
	var factor := 1.0
	if s.stat("barrier_power") > 0 and s.shield > 0 and s.shield_lock <= 0: factor *= 1.0 + 0.15 * s.stat("barrier_power")
	var summons := mini(7, int(s.stat("drone"))) + int(s.stat("orbit"))
	if s.stat("summon_link") > 0 and summons > 0: factor *= 1.0 + 0.06 * s.stat("summon_link") * summons
	if s.stat("vital_power") > 0: factor *= 1.0 + 0.04 * s.stat("vital_power") * maxf(0.0, s.max_hp - 100.0) / 50.0
	factor *= 1.0 + 0.08 * level(s, "체력")
	return factor

static func summon_scale(s: RefCounted) -> float:
	return 1.0 + 0.35 * s.stat("summon_power")

static func drone_interval(s: RefCounted) -> float:
	return 0.55 * (1.0 - 0.15 * level(s, "소환"))

# --- Barrier --------------------------------------------------------------------------------------------
static func shield_regen_bonus(s: RefCounted) -> float:
	return 0.4 * level(s, "방벽")

## The shield has just broken: 방벽 폭발 hits everything close.
static func on_shield_break(s: RefCounted) -> void:
	var rank: float = s.stat("barrier_burst")
	if rank <= 0: return
	for enemy: Dictionary in s.enemies:
		if enemy.hp > 0 and s.player.distance_to(enemy.pos) < 260.0 + enemy.radius:
			s.Effects.damage(s, enemy, s.attack_damage() * 8.0 * rank)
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
