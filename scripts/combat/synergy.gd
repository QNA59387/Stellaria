extends RefCounted
## Card families and their synergies (user direction 2026-10-15: a single-run deck-building roguelike where
## cards link to each other). Seven families: 화염, 빙결, 전기, 방벽, 소환, 흡수, 체력.
##  - Every card belongs to zero or more families through its effect (TAGS).
##  - Owning 3 / 6 card ranks of a family switches on its set bonus (`level`).
##  - New synergy cards (fire_power, frost_brittle, ...) are plain stat cards; this module reads them.
## Pure rules; the callers are run_state.gd (damage, kills, shield break) and card_effects.gd (hits).

const PiercerModule = preload("res://scripts/ships/piercer.gd") # 차원 창's numbers and growth (the beam lives here)
const FAMILIES := ["화염", "빙결", "전기", "방벽", "소환", "흡수", "체력", "중력", "어둠", "빛", "독"]
const TAGS := {
	"incendiary": ["화염"], "blast": ["화염"], "missile": ["화염"], "sun": ["화염"], "meteor": ["화염"], "cataclysm": ["화염"],
	"fire_power": ["화염"], "fire_weaken": ["화염"], "fire_spread": ["화염"],
	"frost_shot": ["빙결"], "shock_shot": ["전기"],
	"frost_slow": ["빙결"], "frost_area": ["빙결"], "frost_time": ["빙결"], "frost_rate": ["빙결"], "frost_count": ["빙결"], "frost_bullet": ["빙결"], "frost_chill": ["빙결"],
	"shock_count": ["전기"], "shock_range": ["전기"], "shock_dmg": ["전기"], "shock_stun": ["전기"], "shock_hp": ["전기"],
	"shield_scale": ["방벽"], "barrier_charge": ["방벽"], "barrier_wait": ["방벽"], "barrier_atk": ["방벽"], "barrier_invuln": ["방벽"], "barrier_wave": ["방벽"], "barrier_ward": ["방벽"],
	"crisis_atk": ["체력"], "crisis_rate": ["체력"],
	"hp_pct": ["체력"], "full_guard": ["체력"], "full_atk": ["체력"], "crisis_guard": ["체력"], "hurt_invuln": ["체력"], "giant": ["체력"],
	"seeker": ["소환"], "summon_dmg": ["소환"], "summon_rate": ["소환"], "seeker_life": ["소환"], "seeker_speed": ["소환"], "seeker_dmg": ["소환"], "summon_cmd": ["소환"],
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
	"hack": ["해킹"], "hack_time": ["해킹"], "hack_need": ["해킹"], "hack_power": ["해킹"], "hack_max": ["해킹"], "hack_bounce": ["해킹"], "hack_blast": ["해킹"],
	"grav_pull": ["중력"], "grav_radius": ["중력"], "grav_crush": ["중력"], "grav_slow": ["중력"], "grav_charge": ["중력"],
	"shadow_mark": ["어둠"], "shadow_combo": ["어둠"], "shadow_veil": ["어둠"], "shadow_echo": ["어둠"], "shadow_reap": ["어둠"],
	"light_beam": ["빛"], "light_ramp": ["빛"], "light_flare": ["빛"], "light_pierce": ["빛"], "light_ward": ["빛"],
	"poison_pct": ["독"], "poison_time": ["독"], "poison_speed": ["독"], "poison_vuln": ["독"], "poison_finisher": ["독"],
}

## An attribute is switched on by owning one of its source cards (화염탄 = 성운 소이탄, 빙결탄, 감전탄 ...). Until then its
## modifier cards and card lines are not offered. 방벽, 체력 and neutral are always on.
const SOURCES := {"화염": ["incendiary"], "빙결": ["freeze", "frost_shot"], "전기": ["chain", "shock_shot"], "소환": ["drone", "orbit", "seeker"], "흡수": ["leech", "execute"], "중력": ["gravity_core"], "어둠": ["shadow_core"], "빛": ["light_core"], "독": ["poison_core"]}
## Catalog cards that only modify an attribute (offered once it is on).
const MODIFIER_CARDS := ["fire_power", "fire_weaken", "fire_spread", "frost_brittle", "frost_shatter", "shock_power", "arc_reach", "summon_power", "summon_link", "life_kill"]

static func active(stats: Dictionary, group: String) -> bool:
	if not SOURCES.has(group): return true
	for effect: String in SOURCES[group]:
		if float(stats.get(effect, 0.0)) > 0.0: return true
	return false

static func card_allowed(stats: Dictionary, card: Dictionary) -> bool:
	var effect := String(card.get("effect", card.get("id", "")))
	if effect in ["seeker_life", "seeker_speed", "seeker_dmg"] and float(stats.get("seeker", 0)) <= 0: return false
	if effect == "summon_rate" and float(stats.get("drone", 0)) <= 0: return false
	if effect == "summon_link" and float(stats.get("drone", 0)) + float(stats.get("orbit", 0)) <= 0: return false
	if effect == "bullet_size" and beam_weapon(stats): return false
	if effect == "arc_reach": return float(stats.get("cascade", 0)) > 0
	# (A ship with its own execution line has its own cap: RunState.card_compatible checks it with the ship's module.)
	if effect == "exec_pct" and float(stats.get("exec_base", 0)) <= 0.0 and minf(0.5, 0.25 * float(stats.get("execute", 0))) + 0.01 * float(stats.get("exec_pct", 0)) >= 0.5: return false
	if effect == "drone" and float(stats.get("drone", 0)) >= 7: return false
	# Cards that count or strengthen summons wait until there is a summon (2026-10-30 user: 총사령관 offered with none).
	if effect in ["summon_cmd", "summon_dmg"] and float(stats.get("drone", 0)) + float(stats.get("orbit", 0)) + float(stats.get("seeker", 0)) + float(stats.get("nebula", 0)) <= 0: return false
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
## The pool walk is asked on every hit (attack, shock and burn levels), so the totals are kept for the run's current owned cards and
## pool (one entry: the state, the owned dictionary's hash and the pool size) and worked out again only when those change.
static var _count_owner := 0
static var _count_key := 0
static var _count_pool := -1
static var _counts := {}
static func count(s: RefCounted, family: String) -> int:
	var owner := s.get_instance_id()
	var key: int = s.owned.hash()
	if owner != _count_owner or key != _count_key or s.pool.size() != _count_pool:
		_count_owner = owner
		_count_key = key
		_count_pool = s.pool.size()
		_counts = {}
	if _counts.has(family): return int(_counts[family])
	var total := 0
	for card: Dictionary in s.pool:
		var owned := int(s.owned.get(card.id, 0))
		if owned > 0 and family in tags_of(card): total += owned
	_counts[family] = total
	return total

## 0 below three ranks, 1 from three, 2 from six.
static func level(s: RefCounted, family: String) -> int:
	var n := count(s, family)
	return 2 if n >= 6 else (1 if n >= 3 else 0)

# --- Gravity & Shadow (그래비톤·슈퍼노바 / 이클립스 전용) -------------------------------------------------
static func gravity_radius_scale(s: RefCounted) -> float:
	return 1.0 + 0.01 * float(s.stat("grav_radius")) + 0.08 * float(level(s, "중력"))

static func gravity_pull_scale(s: RefCounted) -> float:
	return 1.0 + 0.01 * float(s.stat("grav_pull")) + 0.10 * float(level(s, "중력"))

static func gravity_charge_scale(s: RefCounted) -> float:
	return 1.0 + 0.01 * float(s.stat("grav_charge")) + 0.10 * float(level(s, "중력"))

static func gravity_crush_mult(s: RefCounted, enemy: Dictionary) -> float:
	var val := float(s.stat("grav_crush"))
	if val <= 0.0: return 1.0
	var kind := int(enemy.get("kind", 0))
	if kind in [13, 14, 26]:
		return 1.0 + 0.005 * val # bosses always take half of crush bonus
	var pos := Vector2(enemy.get("pos", Vector2.ZERO))
	var eid := int(enemy.get("id", 0))
	for other: Dictionary in s.enemies:
		if int(other.id) == eid or float(other.hp) <= 0.0: continue
		if pos.distance_squared_to(Vector2(other.pos)) <= 150.0 * 150.0:
			return 1.0 + 0.01 * val
	return 1.0

static func shadow_mark_mult(s: RefCounted, enemy: Dictionary) -> float:
	if not bool(enemy.get("shadow_marked", false)): return 1.0
	var bonus := 0.01 * float(s.stat("shadow_mark")) + 0.08 * float(level(s, "어둠"))
	return 1.0 + bonus

static func light_beam_mult(s: RefCounted) -> float:
	return 1.0 + 0.01 * float(s.stat("light_beam")) + 0.08 * float(level(s, "빛"))

# --- Poison (베놈 · 플라시커 전용 독 속성) ------------------------------------------------------------------
static func poison_dmg_scale(s: RefCounted) -> float:
	return 1.0 + 0.01 * float(s.stat("poison_pct")) + 0.12 * float(level(s, "독"))

static func poison_time(s: RefCounted) -> float:
	return 4.0 + 1.0 * float(level(s, "독")) + float(s.stat("poison_time"))

static func poison_speed_scale(s: RefCounted) -> float:
	return 1.0 + 0.01 * float(s.stat("poison_speed")) + 0.10 * float(level(s, "독"))

static func poison_vuln_mult(s: RefCounted, enemy: Dictionary) -> float:
	if float(enemy.get("poison_time", 0.0)) <= 0.0: return 1.0
	return 1.0 + 0.01 * float(s.stat("poison_vuln"))

static func poison_finisher_mult(s: RefCounted, enemy: Dictionary) -> float:
	if float(enemy.get("poison_time", 0.0)) <= 0.0: return 1.0
	var val := float(s.stat("poison_finisher"))
	if val <= 0.0 or float(enemy.hp) > float(enemy.max_hp) * 0.40: return 1.0
	return 1.0 + 0.01 * val

# --- Fire -----------------------------------------------------------------------------------------------
static func burn_scale(s: RefCounted) -> float:
	# 2026-10-24: these scale the whole burn, the max-health base included, so each step is small (was 40% / 40% per card / level).
	return 1.0 + 0.15 * s.stat("fire_power") + 0.15 * level(s, "화염") + 0.01 * s.stat("fire_burn")

static func burn_time(s: RefCounted) -> float:
	return 3.5 + 1.5 * level(s, "화염") + s.stat("fire_time")

## 화염 취약: a burning enemy takes this much more from a hit.
static func fire_vulnerability(s: RefCounted, enemy: Dictionary) -> float:
	if float(enemy.get("burn_time", 0.0)) <= 0.0: return 1.0
	return 1.0 + 0.01 * s.stat("fire_vuln")

## Damage an enemy that is on fire deals to the player (contact and shots): -15% per rank of 그을린 장갑.
static func enemy_damage_factor(s: RefCounted, enemy: Dictionary) -> float:
	var factor := float(enemy.get("damage_scale", 1.0))
	if float(enemy.get("burn_time", 0.0)) > 0.0: factor *= maxf(0.3, 1.0 - 0.30 * s.stat("fire_weaken")) # 2026-10-23: 15% -> 30%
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
	# The base frost source starts with one field.  More simultaneous fields are
	# earned explicitly through 다중 결빙 instead of being granted eight for free.
	return 1 + int(s.stat("frost_count"))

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
	factor *= 1.0 + 0.08 * level(s, "체력")
	if s.stat("barrier_atk") > 0 and s.shield > 0 and s.shield_lock <= 0: factor *= 1.0 + 0.01 * s.stat("barrier_atk")
	if s.stat("summon_cmd") > 0: factor *= 1.0 + 0.01 * s.stat("summon_cmd") * float(summons + s.seekers.size())
	if s.stat("crisis_atk") > 0: factor *= 1.0 + 0.01 * s.stat("crisis_atk") * missing_part(s)
	if s.stat("combo_atk") > 0: factor *= 1.0 + 0.01 * s.stat("combo_atk") * combo_part(s)
	if s.stat("blood_price") > 0: factor *= 1.0 + 0.01 * s.stat("blood_price") * missing_part(s)
	if s.stat("full_atk") > 0 and s.hp >= s.max_hp - 0.001: factor *= 1.0 + 0.01 * s.stat("full_atk")
	factor *= 1.0 + size_bonus(s)
	return factor

## The attack the ship draws from health/shield size:
## - 강건한 몸, 거목, shield_scale remain capped together at SIZE_BONUS_CAP (+100%).
## - 강철 환산 (`body_scale`, 2026-12-15 user) has NO 100% cap, with much smaller per-10 increments.
const SIZE_BONUS_CAP := 1.0
static func body_scale_bonus(s: RefCounted) -> float:
	if s.stat("body_scale") <= 0: return 0.0
	return 0.01 * s.stat("body_scale") * (maxf(0.0, s.max_hp) + maxf(0.0, s.stat("shield"))) / 10.0

static func size_bonus(s: RefCounted) -> float:
	var capped := 0.0
	if s.stat("vital_power") > 0: capped += 0.072 * s.stat("vital_power") * maxf(0.0, s.max_hp) / 50.0
	if s.stat("giant") > 0: capped += 0.01 * s.stat("giant") * maxf(0.0, s.max_hp) / 25.0
	if s.stat("shield_scale") > 0: capped += 0.01 * s.stat("shield_scale") * maxf(0.0, s.stat("shield")) / 10.0
	return minf(SIZE_BONUS_CAP, capped) + body_scale_bonus(s)

## How much of the low-health bonus applies: 0 at full health, rising evenly to 1 at 30% health and below
## (2026-10-23: it used to reach the full bonus only at 0% health, so it hardly ever did anything).
const CRISIS_FULL_AT := 0.3
static func missing_part(s: RefCounted) -> float:
	var part := clampf(s.hp / maxf(1.0, s.max_hp), 0.0, 1.0)
	return clampf((1.0 - part) / (1.0 - CRISIS_FULL_AT), 0.0, 1.0)

## 위기의 속도: the fire rate factor at the current health (1.0 at full health).
static func crisis_rate(s: RefCounted) -> float:
	return 1.0 + 0.01 * s.stat("crisis_rate") * missing_part(s)

## Score-linked card scaling (P5-02, defaults for owner confirmation):
## - combo_atk: linear 0..1 up to COMBO_ATK_MAX_COMBO (100).
## - score_rate: log-shaped 0..1 up to SCORE_RATE_MAX_SCORE (300,000), knee at SCORE_RATE_LOG_SCALE (15,000).
const COMBO_ATK_MAX_COMBO := 100.0
const SCORE_RATE_MAX_SCORE := 300000.0
const SCORE_RATE_LOG_SCALE := 15000.0

static func combo_part(s: RefCounted) -> float:
	return clampf(float(s.combo) / COMBO_ATK_MAX_COMBO, 0.0, 1.0)

static func score_part(s: RefCounted) -> float:
	var pts := maxf(0.0, float(s.score))
	return clampf(log(1.0 + pts / SCORE_RATE_LOG_SCALE) / log(1.0 + SCORE_RATE_MAX_SCORE / SCORE_RATE_LOG_SCALE), 0.0, 1.0)

## 점수 가속: the fire rate factor at the current score (1.0 at 0 score).
static func score_rate(s: RefCounted) -> float:
	return 1.0 + 0.01 * s.stat("score_rate") * score_part(s)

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
	if s.stat("full_guard") > 0 and s.hp >= s.max_hp - 0.001: factor *= 1.0 - 0.01 * minf(90.0, s.stat("full_guard"))
	if s.stat("crisis_guard") > 0 and s.hp < s.max_hp * 0.3: factor *= 1.0 - 0.01 * minf(50.0, s.stat("crisis_guard"))
	return factor

## Seconds a broken shield takes to come back (10, shortened by 재생성 대기 단축, never under 3).
static func shield_lock_time(s: RefCounted) -> float:
	return maxf(5.0, 10.0 - s.stat("barrier_wait")) # a broken shield takes at least 5 s to return (2026-10-29 user; was 3)

static func summon_scale(s: RefCounted) -> float:
	return 1.0 + 0.35 * s.stat("summon_power") + 0.01 * s.stat("summon_dmg") + float(s.meta_trait("mech_summon_dmg"))

static func drone_interval(s: RefCounted) -> float:
	var ship_rate: float = s.ship_module.drone_rate() if s.get("ship_module") != null else 1.0
	return 0.55 * (1.0 - 0.15 * level(s, "소환")) / (1.0 + 0.01 * s.stat("summon_rate")) / ship_rate

# --- Barrier --------------------------------------------------------------------------------------------
static func shield_regen_bonus(s: RefCounted) -> float:
	return 0.4 * level(s, "방벽")

static func shield_regen_scale(s: RefCounted) -> float:
	return 1.0 + 0.01 * s.stat("barrier_charge")

## The shield has just broken: 방벽 폭발 hits everything close.
static func on_shield_break(s: RefCounted) -> void:
	if s.stat("break_invuln") > 0: s.invincible = maxf(float(s.invincible), s.stat("break_invuln")) # 긴급 재구축 (2026-10-28)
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
	# Summons share a small sustain identity: only the source that actually dealt
	# the killing blow counts.  CardEffects.damage persists this value until the
	# death loop consumes it, so an earlier summon hit cannot claim a later kill.
	if String(enemy.get("last_damage_source", "")) in ["drone", "orbit", "seeker"]:
		s.heal(1.0)
	if s.stat("kill_heal") > 0: s.heal(s.stat("kill_heal") * (1.0 + level(s, "흡수")))
	var rank: float = s.stat("life_kill")
	if rank > 0: s.heal(0.6 * rank * (1.0 + level(s, "흡수")))
	var burning := float(enemy.get("burn_time", 0.0)) > 0.0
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
## A kill opens a seeker where the enemy fell; a seeker's own kill may open the next one, up to three links.
static func spawn_seeker(s: RefCounted, at: Vector2, gen: int) -> void:
	# No simultaneous-count cap: lifetime and the three-generation chain are the
	# natural bounds.  The old seeker_max card was removed with this rule.
	if s.stat("seeker") <= 0 or gen >= 3: return
	s.seekers.append({"pos": at, "velocity": Vector2.from_angle(s.rng.randf() * TAU) * 240.0, "life": 4.0 + s.stat("seeker_life"), "gen": gen})

static func step_seekers(s: RefCounted, dt: float) -> void:
	for seeker: Dictionary in s.seekers.duplicate():
		seeker.life = float(seeker.life) - dt
		if seeker.life <= 0.0:
			s.seekers.erase(seeker)
			continue
		var speed: float = 380.0 * (1.0 + 0.01 * s.stat("seeker_speed"))
		var target: Dictionary = {}
		var tid := int(seeker.get("target_id", 0))
		if not bool(seeker.get("lost", false)):
			if tid != 0:
				for enemy: Dictionary in s.enemies:
					if int(enemy.id) == tid and enemy.hp > 0 and int(enemy.kind) != 24:
						target = enemy
						break
				if target.is_empty():
					# Target died: fly straight on along current heading instead of retargeting (2026-12-14 user).
					seeker.lost = true
					if Vector2(seeker.velocity).length_squared() < 1.0:
						seeker.velocity = Vector2.UP * speed
					else:
						seeker.velocity = Vector2(seeker.velocity).normalized() * speed
			else:
				var best := INF
				for enemy: Dictionary in s.enemies:
					if enemy.hp <= 0 or int(enemy.kind) == 24: continue
					var distance: float = seeker.pos.distance_squared_to(enemy.pos)
					if distance < best:
						best = distance
						target = enemy
				target = s.Hack.prefer(s, target) # 해킹: skip a hacked meteor when an unhacked one is close to it (hidden)
				if not target.is_empty():
					seeker.target_id = int(target.id)
		if bool(seeker.get("lost", false)):
			seeker.pos += seeker.velocity * dt
			if not Rect2(s.field).grow(40.0).has_point(seeker.pos):
				s.seekers.erase(seeker)
				continue
			for enemy: Dictionary in s.enemies:
				if enemy.hp <= 0 or int(enemy.kind) == 24 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
				if seeker.pos.distance_to(enemy.pos) < float(enemy.radius) + 10.0:
					enemy.seeker_gen = int(seeker.gen) + 1
					var smult: float = 1.0 + (s.ship_module.seeker_power_bonus() if s.ship_module != null else 0.0)
					s.Effects.hit(s, "seeker", enemy, s.attack_damage() * 1.5 * summon_scale(s) * (1.0 + 0.01 * s.stat("seeker_dmg")) * smult, true, true, "seeker")
					s.Effects.visual(s, "blast", enemy.pos, 46)
					s.seekers.erase(seeker)
					break
			continue
		if target.is_empty():
			seeker.velocity = seeker.velocity.lerp(Vector2.ZERO, minf(1.0, dt * 2.0))
			seeker.pos += seeker.velocity * dt
			continue
		seeker.velocity = seeker.velocity.lerp(seeker.pos.direction_to(target.pos) * speed, minf(1.0, dt * 7.0))
		seeker.pos += seeker.velocity * dt
		if seeker.pos.distance_to(target.pos) < float(target.radius) + 10.0:
			target.seeker_gen = int(seeker.gen) + 1
			var smult2: float = 1.0 + (s.ship_module.seeker_power_bonus() if s.ship_module != null else 0.0)
			s.Effects.hit(s, "seeker", target, s.attack_damage() * 1.5 * summon_scale(s) * (1.0 + 0.01 * s.stat("seeker_dmg")) * smult2, true, true, "seeker")
			s.Effects.visual(s, "blast", target.pos, 46)
			s.seekers.erase(seeker)

# --- Absorb ---------------------------------------------------------------------------------------------
## Health fraction at or under which a hit executes (0 = none). `rank` is the 처형 stage; `boss`: the line for a boss.
static func execute_threshold(s: RefCounted, rank: float, boss: bool = false) -> float:
	# Only two copies are offered: the first establishes a useful 25% identity and the second
	# is the deliberate 50% cap.  Other execute-threshold bonuses still contribute but can
	# never break that cap. A ship may start with its own line (`exec_base`, 리퍼 10%) and raise the caps (ShipModule.execute_cap:
	# 리퍼 60%, bosses 10%; no other ship executes a boss).
	var base := minf(0.5, 0.25 * rank) if rank > 0 else 0.0
	return minf(execute_cap(s, boss), s.stat("exec_base") + base + 0.01 * s.stat("exec_pct"))

## The highest execution line the cards can reach for this ship (`boss`: on a boss).
static func execute_cap(s: RefCounted, boss: bool = false) -> float:
	if s.ship_module != null: return float(s.ship_module.execute_cap(boss))
	return 0.0 if boss else 0.5

## The line for `enemy` in particular: bosses (and what the ship counts as one) use the boss line.
static func execute_line(s: RefCounted, rank: float, enemy: Dictionary) -> float:
	var boss: bool = int(enemy.kind) in [13, 14] or (s.ship_module != null and bool(s.ship_module.bosslike(enemy)))
	return execute_threshold(s, rank, boss)

# --- Perks (specialties chosen at level 10, 20, 30) ---------------------------------------------------------
## The first pair is the same for every ship (팬텀 has its own, P1-08); the second and third differ per ship (2026-12-11 user:
## "각 기체마다 특전 다 다르게", table in docs/ai/MOBILE_PLAN.md). Every one of the 14 ships has its own tiers 20 and 30 in
## SHIP_PERKS, 오리온 included -- 오리온's set (돌아오는 탄, 벽 반사탄, 레이저, 최후의 반격) is 오리온's alone (P3-06). Read a
## ship's set with pairs_for().
const SHARED_PERKS: Array = [
	{"id": "perk_dash", "name": "섬광 대쉬", "description": "대쉬 중 무적"},
	{"id": "perk_parry", "name": "궁극 가속", "description": "궁극기 자동 충전 속도 +150%"},
]
## The ship pairs_for() reads for the empty id (no ship applied: plain stats in headless tests) -- the starting ship.
const DEFAULT_PERK_SHIP := "orion"

const SHIP_PERKS := {
	"orion": {
		20: [
			{"id": "perk_boomerang", "name": "돌아오는 탄", "description": "탄이 되돌아오며 모든 적을 무한 관통 (피해 100%)"},
			{"id": "perk_bounce", "name": "벽 반사탄", "description": "벽에서 1번 반사 (반사 후 피해 +50%)"},
		],
		30: [
			{"id": "perk_laser", "name": "레이저", "description": "탄 대신 레이저 (피해 130%, 무한 관통, 0.5초 잔광), 벽 반사 시 피해 +50%"},
			{"id": "perk_lastword", "name": "최후의 반격", "description": "치명 피해를 막고 체력 50%로 한 번 부활합니다. 적 탄 제거 + 공격력 40배 폭발"},
		],
	},
	"splitter": {
		20: [
			{"id": "perk_chain_bolt", "name": "연쇄 번개탄", "description": "탄이 처음 맞힌 적에게서 240 안의 가장 가까운 다른 적에게 번개로 튀어 탄 피해의 70% (명중 효과 포함, 탄마다 한 번)"},
			{"id": "perk_overcharge", "name": "과충전", "description": "분열이 4번째 대신 3번째 공격마다 나감 (삼중 분열이어도 4발씩 두 번). 이 탄은 퍼지지 않고 조준점으로 모이며 피해 130%"},
		],
		30: [
			{"id": "perk_railgun", "name": "레일건", "description": "탄 대신 레일: 한 번에 쏠 탄을 레일 한 발로 모음 (피해 = 탄 수 × 140%). 레일은 4배 빠르게 날아가 모든 적을 관통"},
			{"id": "perk_discharge", "name": "비상 방전", "description": "치명 피해를 막고 체력 50%로 부활: 반경 450 안의 적 탄이 사라지고, 적은 공격력 600% 피해와 2초 기절 (보스는 하던 공격이 끊기고 2초 공격 불가). 120초마다 다시 충전"},
		],
	},
	"titan": {
		20: [
			{"id": "perk_spall", "name": "파편 산탄", "description": "산탄이 적에 막히면 파편 2개가 그 적 뒤쪽 200 안의 가장 가까운 적에게 튐 (각각 그 산탄 피해의 50%)", "note": "관통한 산탄은 마지막 적 뒤에서"},
			{"id": "perk_ram_armor", "name": "돌격 장갑", "description": "대쉬로 들이받는 피해 2배. 대쉬로 들이받은 적은 옆으로 튕겨 나가, 1.2초 안에 벽에 부딪히면 최대 체력 30% 피해", "note": "보스는 튕겨 나가지 않음"},
		],
		30: [
			{"id": "perk_siege_shell", "name": "요새 포격", "description": "산탄 대신 포탄 한 발: 처음 닿은 적에게 산탄 전부의 피해 (기본 7발 = 공격력 667%), 반경 120 안의 다른 적에게 그 60%. 거리 감쇠 없음", "note": "명중 효과 카드는 직접 맞은 적에게만"},
			{"id": "perk_indomitable", "name": "불굴", "description": "치명 피해를 막고 체력 50%, 보호막 가득으로 부활: 곧바로 철벽 요새 3초 (궁극기 게이지는 그대로). 120초마다 다시 충전"},
		],
	},
	"piercer": {
		20: [
			{"id": "perk_multi_bounce", "name": "다중 반사", "description": "창이 벽에서 1번이 아니라 2번 튕깁니다. 튕길 때마다 피해 ×1.5 (두 번 튕기면 225%)"},
			{"id": "perk_vampire_lance", "name": "흡혈 창", "description": "창이 적을 맞힐 때마다 체력 1 회복 (초당 최대 6). 체력이 가득 차 있으면 그만큼 보호막을 채웁니다"},
		],
		30: [
			{"id": "perk_rift_lance", "name": "차원 창", "description": "탄 대신 화면 끝까지 즉시 뻗는 창 (피해 130%, 모든 적 관통, 관통 가속 최대 3배, 벽 반사 유지). 지나간 자리는 1초 동안 찢어져 뒤늦게 닿은 적도 한 번 맞습니다"},
			{"id": "perk_life_siphon", "name": "생명 착취", "description": "치명 피해를 막고 체력 50%로 부활: 반경 450 안의 적 탄이 사라지고, 적은 최대 체력 25%를 빼앗깁니다 (공격력 6~40배, 보스 4%). 120초마다 다시 충전"},
		],
	},
	"flare": {
		20: [
			{"id": "perk_fire_field", "name": "불길 지대", "description": "화염이 닿은 바닥이 1.5초 동안 불탐. 불길 위의 적은 초당 화염 피해의 40%를 더 받고 불이 붙음"},
			{"id": "perk_wildfire", "name": "들불", "description": "불타는 적이 0.5초마다 240 안의 다른 적에게 불을 옮김. 옮은 불은 3초 동안 초당 화염 피해의 35%, 다시 번지며 최대 3번"},
		],
		30: [
			{"id": "perk_dragon_breath", "name": "용의 숨결", "description": "화염 대신 사거리 2배의 화염 줄기 (피해 150%). 전방위 화염이면 줄기 8개, 태양 폭발 중에는 2배 굵어짐"},
			{"id": "perk_phoenix", "name": "불사조", "description": "치명 피해를 막고 체력 50%로 부활: 적 탄이 모두 사라지고 모든 적이 5초 동안 초당 공격력 400%로 불탐. 120초마다 다시 충전"},
		],
	},
	"spectre": {
		20: [
			{"id": "perk_spectre_virus", "name": "바이러스 확산", "description": "바이러스나 해킹이 걸린 운석이 죽으면 가장 가까운 적에게 바이러스 (이미 걸렸으면 해킹)"},
			{"id": "perk_spectre_remote", "name": "원격 제어", "description": "해킹 지속 +50%"},
		],
		30: [
			{"id": "perk_spectre_network", "name": "좀비 네트워크", "description": "해킹된 운석끼리 선으로 이어지고, 선에 닿은 적은 0.25초마다 피해"},
			{"id": "perk_spectre_backup", "name": "백업 복원", "description": "치명 피해를 받으면 해킹된 운석 하나를 희생해 체력 50%로 부활. 120초마다 다시 충전"},
		],
	},
	"graviton": {
		20: [
			{"id": "perk_graviton_chain", "name": "연쇄 붕괴", "description": "붕괴 폭발이 닿은 다른 특이점도 곧바로 붕괴, 이어질 때마다 피해 +20%"},
			{"id": "perk_graviton_armor", "name": "중력 장갑", "description": "기체 반경 150 안의 적 탄 속도 -20%"},
		],
		30: [
			{"id": "perk_graviton_twin", "name": "쌍성", "description": "기체 둘레를 도는 특이점 2개가 늘 따라다님 (반경 70, 0.25초마다 25%)"},
			{"id": "perk_graviton_reverse", "name": "사건 역전", "description": "치명 피해를 막고 곧바로 블랙홀을 열며 체력 50%로 부활. 120초마다 다시 충전"},
		],
	},
	"phantom": {
		10: [
			{"id": "perk_phantom_reach", "name": "대시 거리", "description": "순간이동 거리 +40%"},
			{"id": "perk_parry", "name": "궁극 가속", "description": "궁극기 자동 충전 속도 +150%"},
		],
		20: [
			{"id": "perk_phantom_shadow", "name": "그림자 분신", "description": "생긴 지 1초 안의 잔상이 기체와 함께 공격함"},
			{"id": "perk_phantom_trail", "name": "번개 발자국", "description": "순간이동한 길이 1초 동안 전기를 띠어 지나는 적에게 피해"},
		],
		30: [
			{"id": "perk_phantom_split", "name": "영혼 분리", "description": "순간이동하면 떠난 자리에 영혼이 남아 3초 동안 모든 적 탄을 끌어들이고, 그동안 적 탄이 기체를 지나감. 12초마다"},
			{"id": "perk_phantom_ghost", "name": "유령화", "description": "치명 피해를 막고 2초 동안 유령이 되어 무적, 그 뒤 체력 50%로 부활. 120초마다 다시 충전"},
		],
	},
	"oracle": {
		20: [
			{"id": "perk_oracle_dodge", "name": "예지 회피", "description": "나를 죽일 탄이 몸을 스쳐 지나감 (60초마다, 탄만)"},
			{"id": "perk_oracle_guide", "name": "별의 인도", "description": "영역 안의 적에게 주는 피해 증가: 기체 가까이 +50%, 가장자리 +10%"},
		],
		30: [
			{"id": "perk_oracle_fate", "name": "운명 개변", "description": "영역 반경 150 → 300, 영역 안 적 탄 감속 50% → 75%"},
			{"id": "perk_oracle_vision", "name": "미래 시야", "description": "한 판에 한 번, 치명 피해를 받으면 3초 전 자리로 돌아가 체력 50%로 부활"},
		],
	},
	"reaper": {
		20: [
			{"id": "perk_reaper_spin", "name": "회전 낫", "description": "떨어진 낫의 범위 +30%"},
			{"id": "perk_reaper_blood", "name": "피의 계약", "description": "처형 회복 1% → 3%, 최대 체력 -10%"},
		],
		30: [
			{"id": "perk_reaper_storm", "name": "낫 폭풍", "description": "필드에 낫 최대 15개, 돌아오는 낫의 즉시 피해 2배"},
			{"id": "perk_reaper_evade", "name": "죽음 회피", "description": "치명 피해를 막고 처형 기준 이하인 적을 모두 처형(처형마다 회복)한 뒤 체력 50%로 부활. 120초마다 다시 충전"},
		],
	},
	"mirror": {
		20: [
			{"id": "perk_mirror_spectrum", "name": "분광 반사", "description": "원반이 벽에 튕길 때 빛 조각 3개가 퍼져 나감 (각 40%)"},
			{"id": "perk_mirror_spin", "name": "가속 회전", "description": "원반이 맞힐 때마다 속도 +4% (최대 +40%), 2초 동안 못 맞히면 원래대로"},
		],
		30: [
			{"id": "perk_mirror_giant", "name": "거대 원반", "description": "원반 크기 +50%, 원반 피해 +60%"},
			{"id": "perk_mirror_revive", "name": "거울 부활", "description": "치명 피해를 막고 원반이 있는 곳으로 순간 이동해 체력 50%로 부활. 120초마다 다시 충전"},
		],
	},
	"lumen": {
		20: [
			{"id": "perk_lumen_branch", "name": "광선 분기", "description": "광선이 대상에서 가장 가까운 다른 적(220 안)으로 갈라져 50% 피해"},
			{"id": "perk_lumen_mirror", "name": "반사 렌즈", "description": "사거리 +40% · 광선이 대상을 지나 벽에서 한 번 꺾이고, 그 길의 적에게 50% 피해"},
		],
		30: [
			{"id": "perk_lumen_nova", "name": "초신성", "description": "최대 위력일 때 대상이 1초마다 폭발 (반경 90, 공격력 150%)"},
			{"id": "perk_lumen_eclipse", "name": "일식", "description": "치명 피해를 막고 3초 동안 무적 · 광선 피해 2배, 끝나면 체력 40%로 부활. 120초마다 다시 충전"},
		],
	},
	"swarm": {
		20: [
			{"id": "perk_swarm_focus", "name": "집중 사격", "description": "드론이 1초 안에 같은 적을 연달아 맞히면 피해 +50%"},
			{"id": "perk_swarm_rate", "name": "군집 가속", "description": "드론 한 대마다 기체와 드론의 공격 속도 +5%"},
		],
		30: [
			{"id": "perk_swarm_lasers", "name": "레이저 드론", "description": "레이저 드론 2대 추가: 1초마다 사거리 무한의 관통 레이저 (공격력 120%), 지나간 자리는 1초 동안 남음"},
			{"id": "perk_swarm_sacrifice", "name": "군단 희생", "description": "치명 피해를 막고 체력 50%로 부활: 드론이 모두 주변에서 폭발 (드론마다 공격력 300%), 4초마다 한 대씩 돌아옴. 120초마다 다시 충전"},
		],
	},
	"swift": {
		20: [
			{"id": "perk_frost_parry", "name": "빙결 반사탄", "description": "우클릭 패링: 0.5초 동안 모든 피해를 막고, 막은 적 탄과 레이저를 빙결탄으로 바꿔 쏜 적에게 유도해 돌려보냅니다 (탄 300%, 레이저 600%, 보스는 절반, 한 번에 최대 12발). 맞은 적은 1초 빙결. 대기 2초, 아무것도 막지 못하면 0.5초"},
			{"id": "perk_cold_trail", "name": "냉기 궤적", "description": "지나간 자리에 1.5초 동안 냉기 궤적이 남습니다. 궤적 위 적은 35% 느려지고 냉기 피해 +30%를 받으며, 1초 동안 머문 적은 1초 빙결"},
		],
		30: [
			{"id": "perk_ice_beam", "name": "얼음 광선", "description": "탄 대신 관통하는 얼음 광선 (피해 110%). 맞은 적은 1초 동안 40% 느려지고, 광선이 지나간 자리는 0.5초 동안 남습니다. 빙결된 적에게는 광선 한 번이 한 발입니다"},
			{"id": "perk_ice_revive", "name": "순간 동결", "description": "치명 피해를 막고 체력 50%로 얼음 속에서 2초 동안 무적 (이동·사격 불가). 얼음이 깨지며 주위 모든 적을 2초 빙결시킵니다. 120초마다 다시 충전"},
		],
	},
	"nova_core": {
		20: [
			{"id": "perk_nova_core_20a", "name": "광자 방벽", "description": "풀차징 레이저로 적 탄환을 격추할 때마다 보호막 +3 회복 · 3초간 차징 속도 +25%"},
			{"id": "perk_nova_core_20b", "name": "항성 붕괴", "description": "풀차징 레이저로 적을 처치하면 그 자리에 반경 115 초신성 소폭발 (공격력 140%)"},
		],
		30: [
			{"id": "perk_nova_core_30a", "name": "삼중 플라즈마", "description": "풀차징 레이저가 양옆 ±12° 보조 광선 2줄기(각 55% 피해 · 탄환 격추 포함)와 함께 3갈래로 발사"},
			{"id": "perk_nova_core_30b", "name": "항성 재점화", "description": "치명 피해를 막고 화면 적 탄환을 모두 소거하며 반경 300 초신성 반발파(공격력 350%)를 터뜨린 뒤 체력 50%로 부활. 120초마다 다시 충전"},
		],
	},
	"valkyrie": {
		20: [
			{"id": "perk_valkyrie_20a", "name": "혈풍 회전", "description": "보유 회전 도끼가 4개 이상이면 모든 회전 도끼의 회전 속도 +40% · 피해 +30%"},
			{"id": "perk_valkyrie_20b", "name": "처형 투척", "description": "표식이 최대치(4중첩)인 적에게 투척 도끼가 명중하면 피해 ×1.8 및 표식 폭발 (반경 110, 공격력 150%)"},
		],
		30: [
			{"id": "perk_valkyrie_30a", "name": "전장의 폭풍", "description": "근접 도끼 베기가 전방위 360° 회오리 베기(피해 +20%)로 확장되고, 3번째 베기마다 자동 투척 도끼 1개 추가 발사"},
			{"id": "perk_valkyrie_30b", "name": "발할라의 서약", "description": "치명 피해를 막고 보호막을 100% 복구하며 즉시 궁극기 상태(도끼 최대치·회전 가속)를 3초간 발동한 뒤 체력 50%로 부활. 120초마다 다시 충전"},
		],
	},
	"eclipse": {
		20: [
			{"id": "perk_eclipse_20a", "name": "태양 플레어", "description": "빛 모드로 어둠 표식 적을 적중해 연쇄탄을 소환할 때 반경 120 화염 폭발(공격력 110%) + 주변 적에게 빛 표식 부여"},
			{"id": "perk_eclipse_20b", "name": "월식 회귀", "description": "강화된 어둠 유턴 탄환이 기체로 복귀할 때마다 보호막 +4 회복 및 궁극기 게이지 +2% 충전"},
		],
		30: [
			{"id": "perk_eclipse_30a", "name": "쌍극 과부하", "description": "빛↔어둠 전환 후 3초간 빛 레이저와 어둠 곡선탄을 동시에(보조 쪽 70% 위력) 발사 · 전환 시 대쉬 스태미나 0.5칸 회복"},
			{"id": "perk_eclipse_30b", "name": "황혼의 장막", "description": "치명 피해를 막고 주변에 3초간 지속되는 이클립스 장판(강력한 지속 피해 + 이클립스 표식)을 펼친 뒤 체력 50%로 부활. 120초마다 다시 충전"},
		],
	},
	"bastion": {
		20: [
			{"id": "perk_bastion_20a", "name": "과전압 울타리", "description": "전기 울타리에 닿은 적에게 2초간 받는 피해 +20% 취약 부여"},
			{"id": "perk_bastion_20b", "name": "충격파 배치", "description": "포탑을 새로 설치할 때마다 보호막 +6 회복 및 반경 120 충격파 (공격력 140%)"},
		],
		30: [
			{"id": "perk_bastion_30a", "name": "쌍열 레이저 포대", "description": "모든 고정 포탑의 사격이 적을 관통하는 쌍열 레이저 빔(각 65% 피해)으로 진화"},
			{"id": "perk_bastion_30b", "name": "긴급 방어 프로토콜", "description": "치명 피해를 막고 화면 적 탄환 소거 + 보호막 100% 복구 + 주변에 포탑 3대 즉시 전개 후 체력 50%로 부활. 120초마다 다시 충전"},
		],
	},
	"virus": {
		20: [
			{"id": "perk_virus_20a", "name": "멀티스레드 패킷", "description": "4번째 사격마다 3갈래 관통 데이터 펄스 발사 (모두 악성코드 부여)"},
			{"id": "perk_virus_20b", "name": "데이터 흡수", "description": "우클릭 [강제 실행]으로 폭파한 적 1명당 체력 +1.5 · 보호막 +2 회복 (최대 18)"},
		],
		30: [
			{"id": "perk_virus_30a", "name": "연쇄 트로이목마", "description": "악성코드 최대 중첩 적이 처치되면 별도 쿨타임 없이 120% 위력으로 즉시 자동 폭파 (반경 125)"},
			{"id": "perk_virus_30b", "name": "시스템 복구 백업", "description": "치명 피해를 막고 반경 360 내 적 탄환을 아군 파편으로 역해킹하며 주변 적에게 악성코드 최대 중첩을 주입한 뒤 체력 50%로 부활. 120초마다 다시 충전"},
		],
	},
	"chronos": {
		20: [
			{"id": "perk_chronos_20a", "name": "시간 교차 사격", "description": "본체와 과거 분신이 1초 이내에 같은 적을 적중하면 시간 파열 추가 피해 (공격력 140%)"},
			{"id": "perk_chronos_20b", "name": "위상 충전", "description": "우클릭 [시간 도약] 사용 시 보호막 +18 회복 및 대쉬 스태미나 0.5칸 충전"},
		],
		30: [
			{"id": "perk_chronos_30a", "name": "시공의 창", "description": "모든 과거 분신의 탄환이 관통 3회 크로노 랜스로 진화하며 분신 피해 +35%"},
			{"id": "perk_chronos_30b", "name": "시간 되감기 부활", "description": "치명 피해를 막고 3초 전 과거 분신 위치로 즉시 도약하며 1.5초 무적 + 반경 220 대형 빙결 폭발 후 체력 50%로 부활. 120초마다 다시 충전"},
		],
	},
	"colossus": {
		10: [
			{"id": "perk_dash", "name": "섬광 대쉬", "description": "대쉬 중 무적"},
			{"id": "perk_colossus_10a", "name": "고통의 분노", "description": "피격 시 궁극기 충전량 +40% 증가"},
		],
		20: [
			{"id": "perk_colossus_20a", "name": "광전사의 반격", "description": "광폭화 중 받는 피해 -20% · 피격 시 주변 210에 공격력 240% 붉은 충격파 방출"},
			{"id": "perk_colossus_20b", "name": "부동의 생명 갑옷", "description": "정지 재생 중 최대 체력을 초과한 회복량이 최대 체력의 25%까지 추가 생명력으로 축적"},
		],
		30: [
			{"id": "perk_colossus_30a", "name": "대지 분쇄 포효", "description": "궁극기 종료 시 주변 380에 공격력 600% 강타 · 영구 최대 체력 증가량 +2% 추가"},
			{"id": "perk_colossus_30b", "name": "불멸의 거신", "description": "치명 피해를 막고 반경 360에 공격력 500% 붉은 충격파를 터뜨린 뒤 체력 50%로 부활. 120초마다 다시 충전"},
		],
	},
	"seraphim": {
		20: [
			{"id": "perk_seraphim_20a", "name": "쌍둥이 자비", "description": "적 적중 시 치유 곡사탄이 가까운 팀원 2명에게 동시 발사 · 곡사 치유량 +35%"},
			{"id": "perk_seraphim_20b", "name": "성스러운 결계", "description": "궁극기 [성역의 고동] 반경 +100 · 영역 내 일반 적 이동 속도 30% 감속"},
		],
		30: [
			{"id": "perk_seraphim_30a", "name": "천상의 심판광", "description": "성광 빔이 적을 뚫다 완전히 약해져 사라지면 마지막 적 위치에 반경 135 성광 폭발 (피해 140%)"},
			{"id": "perk_seraphim_30b", "name": "천사의 부활", "description": "치명 피해를 막고 체력 50% + 추가 생명력 50%로 부활하며 모든 팀원의 체력 50%를 즉시 치유. 120초마다 다시 충전"},
		],
	},
	"venom": {
		20: [
			{"id": "perk_venom_20a", "name": "이중 굴절 독침", "description": "2단계 굴절탄이 적중 후 가장 가까운 다른 적에게 1회 더 연쇄 굴절 폭발"},
			{"id": "perk_venom_20b", "name": "독안개의 지배자", "description": "독안개 안에 있을 때 베놈 이동 속도 +25% · 안개 안 폭발 피해 +30%"},
		],
		30: [
			{"id": "perk_venom_30a", "name": "역병 폭발", "description": "표식이 붙은 적이 처치되면 반경 200 독성 폭발(공격력 140%)로 주변 적에게 표식·독 재전파"},
			{"id": "perk_venom_30b", "name": "독성 허물 벗기", "description": "치명 피해를 막고 현재 위치에 10초간 지속되는 방어용 독안개를 살포한 뒤 체력 50%로 부활. 120초마다 다시 충전"},
		],
	},
	"flasker": {
		20: [
			{"id": "perk_flasker_20a", "name": "점성 촉매", "description": "우클릭 [촉매 기폭] 시 독 지속시간 +2초 · 폭발에 맞은 적 2.5초 감속"},
			{"id": "perk_flasker_20b", "name": "삼중 농축", "description": "일반 장판 반경 +25% · 3개 이상 겹친 장판 위 적에게 확정 치명타"},
		],
		30: [
			{"id": "perk_flasker_30a", "name": "대범람 잔류 반응", "description": "궁극기 초대형 웅덩이 종료 기폭 피해 +60% · 폭발 자리에 일반 장판 3개 잔류 생성"},
			{"id": "perk_flasker_30b", "name": "불사의 영약", "description": "치명 피해를 막고 주변에 맹독 장판 3개를 즉시 깨뜨려 살포한 뒤 체력 50%로 부활. 120초마다 다시 충전"},
		],
	},
}

## A ship's perk pairs by level key (10, 20, 30): tier 10 shared unless the ship has its own, tiers 20 and 30 the ship's own.
## No ship falls back to another's set; only the empty id (no ship applied) reads the starting ship's.
static func pairs_for(ship_id: String) -> Dictionary:
	var key := DEFAULT_PERK_SHIP if ship_id == "" else ship_id
	if not SHIP_PERKS.has(key):
		push_error("Synergy.pairs_for: no perks for ship '%s'" % ship_id)
		return {}
	var own: Dictionary = SHIP_PERKS[key]
	return {10: own.get(10, SHARED_PERKS), 20: own[20], 30: own[30]}

## Every perk of every ship once (name lookups: damage book, report, codex).
static func all_perks() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var seen := {}
	var sets: Array = [{10: SHARED_PERKS}]
	for ship: String in SHIP_PERKS: sets.append(SHIP_PERKS[ship])
	for pairs: Dictionary in sets:
		for level: int in pairs:
			for perk: Dictionary in pairs[level]:
				if seen.has(perk.id): continue
				seen[perk.id] = true
				found.append(perk)
	return found

## A perk's entry by id (empty when unknown).
static func perk_by_id(id: String) -> Dictionary:
	for perk: Dictionary in all_perks():
		if String(perk.id) == id: return perk
	return {}

## The ship shoots beams instead of bullets: 레이저 (오리온's set), 얼음 광선 (스위프트) or 차원 창 (피어서).
static func beam_weapon(stats: Dictionary) -> bool:
	return float(stats.get("perk_laser", 0.0)) > 0.0 or float(stats.get("perk_ice_beam", 0.0)) > 0.0 or float(stats.get("perk_rift_lance", 0.0)) > 0.0

static func perk_pair(ship_id: String, level: int, owned: Dictionary) -> Array[Dictionary]:
	var pair: Array[Dictionary] = []
	var pairs := pairs_for(ship_id)
	if not pairs.has(level): return pair
	for perk: Dictionary in pairs[level]:
		if int(owned.get(perk.id, 0)) > 0: return []
		pair.append({"id": perk.id, "name": perk.name, "tier": 7, "effect": perk.id, "value": 1.0, "description": perk.description, "note": perk.get("note", ""), "cap": 1, "perk": true})
	return pair

## Per-tick perk upkeep: the laser flashes fade and their afterglow catches what crosses it.
static func step_perks(s: RefCounted, dt: float) -> void:
	for beam: Dictionary in s.beams.duplicate():
		beam.life = float(beam.life) - dt
		if beam.has("linger"):
			beam.linger = float(beam.linger) - dt
			if float(beam.linger) > 0.0: _afterglow(s, beam)
		if beam.life <= 0.0 and float(beam.get("linger", 0.0)) <= 0.0: s.beams.erase(beam)

static func _afterglow(s: RefCounted, beam: Dictionary) -> void:
	var from: Vector2 = beam.from
	var to: Vector2 = beam.to
	var hit_ids: Dictionary = beam.hit_ids
	var rift := bool(beam.get("rift", false))
	var low := Vector2(minf(from.x, to.x), minf(from.y, to.y))
	var high := Vector2(maxf(from.x, to.x), maxf(from.y, to.y))
	for enemy: Dictionary in s.enemies:
		# The stretch's box first (차원 창 keeps up to 24 rifts for 1 s: most enemies are rejected here, before the lookups and the
		# segment math).
		var reach := float(enemy.radius) + 5.0
		var at: Vector2 = enemy.pos
		if at.x < low.x - reach or at.x > high.x + reach or at.y < low.y - reach or at.y > high.y + reach: continue
		if enemy.hp <= 0 or hit_ids.has(int(enemy.id)) or bool(enemy.get("untargetable", false)): continue
		if Geometry2D.get_closest_point_to_segment(at, from, to).distance_to(at) >= reach: continue
		hit_ids[int(enemy.id)] = true
		if rift and s.ship_module != null: s.ship_module.lance_hit(enemy)
		if bool(beam.get("ice", false)): s.SwiftKit.beam_touch(s, enemy)
		# The afterglow is this firing's hit on an enemy the beam itself missed: the ice rules apply to it too.
		s.Effects.damage(s, enemy, s.Freeze.on_hit(s, enemy, float(beam.damage)))
		s.Freeze.after_hit(s, enemy)

## 벽 반사탄: the bullet bounces off the edge of the field once, +50% damage afterwards and free to hit again.
static func bounce_step(s: RefCounted, bullet: Dictionary) -> bool:
	var edge: Rect2 = s.bounce_box if s.bounce_box.has_area() else Rect2(s.field)
	var bounced := false
	if bullet.pos.x < edge.position.x: bullet.pos.x = edge.position.x; bullet.velocity.x = absf(bullet.velocity.x); bounced = true
	elif bullet.pos.x > edge.end.x: bullet.pos.x = edge.end.x; bullet.velocity.x = -absf(bullet.velocity.x); bounced = true
	if bullet.pos.y < edge.position.y: bullet.pos.y = edge.position.y; bullet.velocity.y = absf(bullet.velocity.y); bounced = true
	elif bullet.pos.y > edge.end.y: bullet.pos.y = edge.end.y; bullet.velocity.y = -absf(bullet.velocity.y); bounced = true
	if not bounced: return false
	bullet.bounce_left = int(bullet.bounce_left) - 1
	bullet.bounced = int(bullet.get("bounced", 0)) + 1 # walls this shot has hit (피어서's lance glows hotter)
	if s.ship_module != null:
		var normal := Vector2(signf(edge.get_center().x - bullet.pos.x) if bullet.pos.x <= edge.position.x or bullet.pos.x >= edge.end.x else 0.0,
			signf(edge.get_center().y - bullet.pos.y) if bullet.pos.y <= edge.position.y or bullet.pos.y >= edge.end.y else 0.0)
		s.ship_module.on_bounce(bullet, bullet.pos, normal.normalized() if normal.length_squared() > 0.0 else -Vector2(bullet.velocity).normalized())
	# 굴절 분열 (피어서): the shot that bounces is replaced by two shots of 75% each, splitting apart, starting at half speed and
	# speeding up to twice the lance's top speed; they may bounce again but never split again (true = remove the original).
	if s.StartUpgrades.active(s, "su_piercer_refract") and not bool(bullet.get("split", false)) and not bool(bullet.get("refracted", false)):
		refract_pieces(s, bullet, bullet.pos, bullet.velocity)
		# 2026-10-28 (user): the lance itself lives on when it still has work -- a returning shot comes back, a shot with another
		# wall bounce (반사탄) bounces on -- and it splits only at its first wall.
		if bool(bullet.get("boomerang", false)) or int(bullet.bounce_left) > 0:
			bullet.refracted = true # splits no more, but stays the lance (`split` would draw it as a piece)
			bullet.hit = {}
			bullet.target_id = 0
			return false
		return true
	bullet.damage = float(bullet.damage) * 1.5
	bullet.bounce_gain = float(bullet.get("bounce_gain", 1.0)) * 1.5 # 무한 관통 rebuilds from it (ShipKits.on_bullet_hit)
	bullet.hit = {}
	bullet.target_id = 0
	return false

## 굴절 분열's two pieces leaving a wall at `at` (a shot's bounce or a laser's corner): 150% each, slow at first, no pierce.
static func refract_pieces(s: RefCounted, bullet: Dictionary, at: Vector2, velocity: Vector2) -> void:
	var up: Dictionary = s.StartUpgrades.find("su_piercer_refract")
	# 2026-10-23: slower at first (10%), topping out at 60% of the lance's own top speed with every speed card counted;
	# the pieces do not pierce, and the split flashes.
	var speed: float = maxf(Vector2(velocity).length(), 300.0)
	var top: float = float(s.ShipKits.weapon("piercer").max_speed) * s.velocity_scale() * float(up.top_share)
	for side in [-1.0, 1.0]:
		if s.bullets.size() >= 180: return # the cap fire_bullet and Effects.secondary keep (a full list would stop the main gun)
		var piece: Dictionary = bullet.duplicate(true)
		piece.pos = at
		piece.split = true
		piece.boomerang = false # the pieces fly on; only the lance comes back
		piece.returning = false
		piece.damage = float(bullet.damage) * float(up.split_share)
		piece.velocity = Vector2(velocity).rotated(float(up.split_angle) * side).normalized() * speed * float(up.start_speed)
		piece.accel = maxf(600.0, float(bullet.get("accel", 0.0)))
		piece.max_speed = top
		piece.bounce_left = 1
		piece.radius = float(bullet.get("radius", 5.0)) * 0.55 # small (2026-10-24)
		piece.pierce = 0
		piece.hit = {}
		piece.launch_damage = float(piece.damage)
		piece.bounce_gain = 1.0
		piece.bounced = 0
		s.bullets.append(piece)

## Distance along `direction` from `from` to the edge of the field, and whether the edge hit is a side wall.
static func ray_exit(field: Rect2, from: Vector2, direction: Vector2) -> Array:
	var tx := INF
	var ty := INF
	if direction.x > 0.0001: tx = (field.end.x - from.x) / direction.x
	elif direction.x < -0.0001: tx = (field.position.x - from.x) / direction.x
	if direction.y > 0.0001: ty = (field.end.y - from.y) / direction.y
	elif direction.y < -0.0001: ty = (field.position.y - from.y) / direction.y
	return [maxf(0.0, minf(tx, ty)), tx <= ty]

## 레이저: one hit-scan beam from `from` along `direction`. It pierces everything, has unlimited reach and bounces off the
## wall once; each segment does 70% of the shot's damage to every enemy on it, the reflected one +50% on top. The shot's card
## effects apply to the first twelve targets of the whole beam.
static func fire_beam(s: RefCounted, from: Vector2, direction: Vector2, amount: float, crit: bool = false, disrupt: bool = false) -> void:
	var shot := {"crit": crit, "damage": 0.0, "radius": 4.0, "hit": {}, "pierce": 999, "age": 0.0, "velocity": direction * 300.0}
	shot.disrupt = disrupt
	shot.beam_hit = {} # every enemy this firing hit, on any segment: the afterglow skips them
	# 얼음 광선 (스위프트): the same beam, weaker, slowing what it touches (SwiftKit.beam_touch).
	shot.ice = s.SwiftKit.ice_beam(s)
	# 차원 창 (피어서): the beam lance -- it grows with every enemy the firing passes and leaves a rift that hurts for 1 s.
	shot.rift = not bool(shot.ice) and s.stat("perk_rift_lance") > 0.0
	shot.passed = 0
	for key: String in ["missile", "cascade", "incendiary", "execute", "knockback", "rebound", "shrapnel"]: shot[key] = s.stat(key)
	var strength: float = s.SwiftKit.ICE_BEAM_DAMAGE if bool(shot.ice) else (PiercerModule.RIFT_LANCE_DAMAGE if bool(shot.rift) else 1.3)
	var linger: float = PiercerModule.RIFT_TIME if bool(shot.rift) else LASER_LINGER
	var base: float = amount * strength * (1.0 + 0.35 * s.stat("plasma")) # 70% -> 130% (2026-10-23: it could be worse than plain shots)
	var procs := [0]
	var beam_field: Rect2 = s.bounce_box if s.bounce_box.has_area() else Rect2(s.field)
	var first := ray_exit(beam_field, from, direction)
	var length: float = first[0]
	_beam_segment(s, from, direction, length, base, shot, procs)
	_add_beam(s, from, from + direction * length, base, shot, linger)
	# 2026-10-28 (user): 반사탄 adds a second wall bounce to the beam too, and 굴절 분열 splits two pieces off at its first wall.
	# 다중 반사 (피어서) one more.
	var bounces := 1 + (1 if s.stat("perk_bounce") > 0 else 0) + (int(s.ship_module.extra_bounces()) if s.ship_module != null else 0)
	var start: Vector2 = from
	var heading := direction
	var exit: Array = first
	var segment_damage := base
	for k in bounces:
		var corner: Vector2 = start + heading * float(exit[0])
		if k == 0 and s.StartUpgrades.active(s, "su_piercer_refract"):
			refract_pieces(s, {"damage": amount, "radius": 5.0, "crit": crit, "age": 0.0, "hit": {}, "style": String(s.ship_id)}, corner, heading * 600.0)
		if bool(exit[1]): heading.x = -heading.x
		else: heading.y = -heading.y
		if s.ship_module != null: s.ship_module.on_bounce(shot, corner, Vector2(signf(heading.x), 0.0) if bool(exit[1]) else Vector2(0.0, signf(heading.y)))
		exit = ray_exit(beam_field, corner, heading)
		segment_damage *= 1.5
		_beam_segment(s, corner, heading, exit[0], segment_damage, shot, procs)
		_add_beam(s, corner, corner + heading * float(exit[0]), segment_damage, shot, linger)
		start = corner
	# 돌아오는 탄 (2026-10-28 user): after its bounces the beam turns at the next wall back toward the ship and stops on reaching it.
	if s.stat("perk_boomerang") > 0:
		var turn_at: Vector2 = start + heading * float(exit[0])
		var home: Vector2 = s.player
		var back: Vector2 = turn_at.direction_to(home)
		var reach: float = turn_at.distance_to(home)
		if reach > 1.0:
			_beam_segment(s, turn_at, back, reach, segment_damage, shot, procs)
			_add_beam(s, turn_at, home, segment_damage, shot, linger)
	s.shots_fired += 1

## The laser's afterglow (2026-12-11 user): the beam is drawn for 0.16 s, but its path keeps hurting for LASER_LINGER s. An enemy that
## crosses it in that time -- a 차원 추격자 dashing through, which an instant beam always missed -- takes the segment's damage once;
## the enemies the firing already hit are skipped, so the usual damage does not grow.
const LASER_LINGER := 0.5
static func _add_beam(s: RefCounted, from: Vector2, to: Vector2, damage: float, shot: Dictionary, linger: float = LASER_LINGER) -> void:
	s.beams.append({"from": from, "to": to, "life": 0.16, "max": 0.16, "linger": linger, "damage": damage, "hit_ids": shot.beam_hit,
		"ice": bool(shot.get("ice", false)), "rift": bool(shot.get("rift", false))})
	if bool(shot.get("rift", false)): PiercerModule.limit_rifts(s) # at most 24 rifts hurt at once (the oldest stops)

static func _beam_segment(s: RefCounted, from: Vector2, direction: Vector2, length: float, damage: float, shot: Dictionary, procs: Array) -> void:
	var hits: Array[Dictionary] = []
	for enemy: Dictionary in s.enemies + s.boss_cores:
		if enemy.hp <= 0: continue
		var offset: Vector2 = enemy.pos - from
		var along: float = offset.dot(direction)
		if along <= 0.0 or along > length + float(enemy.radius) or absf(offset.cross(direction)) >= float(enemy.radius) + 5.0: continue
		hits.append({"enemy": enemy, "along": along})
	hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.along) < float(b.along))
	var rift := bool(shot.get("rift", false))
	var segment_damage := damage
	for hit: Dictionary in hits:
		var enemy: Dictionary = hit.enemy
		# 차원 창's 관통 가속: every enemy this firing passed (any stretch; boss cores not counted) raises the next ones.
		if rift: damage = segment_damage * PiercerModule.growth(s, shot)
		# One firing is one hit on ice ("광선 한 번이 한 발"): a later segment (after the wall bounce) still gets the frozen bonus but
		# does not crack the ice again.
		var again: bool = shot.has("beam_hit") and (shot.beam_hit as Dictionary).has(int(enemy.id))
		if shot.has("beam_hit"): (shot.beam_hit as Dictionary)[int(enemy.id)] = true
		if bool(shot.get("ice", false)) and int(enemy.id) >= 0: s.SwiftKit.beam_touch(s, enemy)
		if int(enemy.id) < 0:
			s.BossSpecial.hit_core(s, enemy, damage)
		elif int(procs[0]) < 12:
			procs[0] = int(procs[0]) + 1
			shot["damage"] = damage
			shot["hit"] = {}
			shot["no_crack"] = again
			s.Effects.impact(s, shot, enemy)
		else:
			s.Effects.damage(s, enemy, s.Freeze.on_hit(s, enemy, damage, not again))
			s.Freeze.after_hit(s, enemy)
			if rift and s.ship_module != null: s.ship_module.lance_hit(enemy) # 흡혈 창 past the first twelve
		if rift and int(enemy.id) >= 0: shot.passed = int(shot.get("passed", 0)) + 1

## 돌아오는 탄: the bullet flies on to the edge of the field (or until its pierce runs out, see RunState) and then turns round,
## piercing everything on the way back for the shot's full original damage.
## Returns true when the bullet reached the ship and was removed.
static func boomerang_turn(bullet: Dictionary) -> void:
	if bool(bullet.get("returning", false)): return
	bullet.returning = true
	bullet.hit = {}
	bullet.damage = float(bullet.get("return_damage", bullet.damage))
	bullet.pierce = 1_000_000 # explicit unlimited penetration on the return path
	bullet.target_id = 0

static func boomerang_step(s: RefCounted, bullet: Dictionary, dt: float) -> bool:
	# A shot that still has a wall bounce bounces first (굴절 분열 splits there), then returns (2026-10-24: both apply together).
	# 2026-10-28 fix: a shot that has just bounced sits on the wall; it only turns at a wall it is flying into, so the bounce shows
	# and the next wall (or the end of its pierce) sends it back.
	var box: Rect2 = s.bounce_box if s.bounce_box.has_area() else Rect2(s.field)
	var at_wall: bool = not box.grow(-4.0).has_point(bullet.pos) and Vector2(bullet.velocity).dot(box.get_center() - Vector2(bullet.pos)) < 0.0
	if not bool(bullet.get("returning", false)) and ((at_wall and int(bullet.get("bounce_left", 0)) <= 0) or float(bullet.age) >= 5.0):
		boomerang_turn(bullet)
	if not bool(bullet.get("returning", false)): return false
	var speed: float = maxf(bullet.velocity.length(), 300.0) * 1.15
	bullet.velocity = bullet.velocity.lerp(bullet.pos.direction_to(s.player) * speed, minf(1.0, dt * 7.0))
	if bullet.pos.distance_to(s.player) < 24.0:
		s.bullets.erase(bullet)
		return true
	return false

