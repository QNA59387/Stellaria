extends RefCounted
## Card value calculator (user request 2026-10-23): how much a card would help THIS ship right now.
## A copy of the run state takes the card through the game's own code (stats, `_apply_card_effects`, attack_damage, Synergy
## factors), and three numbers are compared before and after:
##   single  - damage a second into one big target (a boss),
##   crowd   - damage a second spread over a pack of meteors (pierce, splash, chains, burns, summons, screen-wide skills),
##   ehp     - effective health over a 30 s fight (health + shield + regeneration, damage reduction).
## Cards that do not change those numbers (luck, experience, speed, slow, revive ...) get a fixed estimate in the same units
## (UTILITY). The result is a percentage-like score; the level-up screen marks the best card ("추천") with its reason, and the
## balance report (tools) uses the same numbers to compare cards of one rarity.

const ShipKits = preload("res://scripts/core/ship_kits.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")

## A typical meteor's maximum health for burns and a typical pack size.
const REF_MAX_HP := 80.0
const BOSS_MAX_HP := 3000.0
const PACK := 6.0
const FIGHT := 30.0

## Fixed value (score points) per unit of the card's value, for effects the damage and health model does not see.
const UTILITY := {
	"xp": 45.0, "luck": 12.0, "magnet": 15.0, "speed": 40.0, "velocity": 8.0, "buff_drop": 900.0, "slow": 90.0,
	"homing": 6.0, "knockback": 4.0, "revive": 45.0, "gravity": 9.0, "special_dash": 18.0, "special_combo": 4.0,
	"special_reroll": 6.0, "special_score": 10.0, "special_wish": 20.0, "freeze": 10.0, "frost_shot": 10.0,
	"frost_slow": 0.5, "frost_area": 0.08, "frost_time": 2.0, "frost_rate": 0.25, "frost_count": 4.0, "frost_bullet": 0.15,
	"shock_stun": 12.0, "seeker": 10.0, "seeker_life": 1.5, "seeker_speed": 0.05, "seeker_dmg": 0.06,
	"barrier_ward": 6.0, "barrier_invuln": 30.0, "hurt_invuln": 12.0, "barrier_wait": 2.0, "exec_pct": 0.5,
}
## An attribute's first card opens a whole set of later cards.
const UNLOCK_BONUS := 6.0

## The state numbers. `s` is a RunState (or a copy of one).
static func metrics(s: RefCounted) -> Dictionary:
	var kit: Dictionary = ShipKits.weapon(String(s.ship_id))
	var shot: float = s.attack_damage() * float(kit.damage) * ShipKits.attack_factor(s) * (1.0 + 0.35 * s.stat("plasma"))
	var p: float = minf(1.0, 0.05 + s.stat("crit"))
	var crit: float = 1.0 + p * (1.0 + 0.01 * s.stat("crit_dmg"))
	var rate: float = 2.0 * s.rate_scale() * float(kit.rate) * Synergy.crisis_rate(s) * Synergy.focus_rate_factor(s) * ShipKits.rate_factor(s)
	var shots: float = float(mini(7, 1 + int(s.stat("shots")))) + float(kit.pellets)
	var barrel_bonus := float(s.barrel_bonus_shots())
	var weighted_shots: float = shots - barrel_bonus + barrel_bonus * float(s.barrel_damage_factor())
	var follow_shots: float = weighted_shots
	var traits: Dictionary = ShipKits.traits(s)
	if bool(traits.get("double_pull", false)):
		# 스플리터: two taps per trigger; every fourth trigger adds three projectiles to both taps.
		weighted_shots = 6.0 if String(s.start_upgrade) == "su_splitter_triple" else 2.0 * weighted_shots + 1.5
		follow_shots += 0.75
	# 타이탄 pellets lose damage with range (full to 110 px, half by 245 px): about 60% on average.
	if kit.has("falloff"): shot *= 0.6
	var shot_weight: float = weighted_shots + follow_shots * s.stat("double_tap") * float(s.double_tap_damage_factor())
	var hit_bonus: float = (1.0 + 0.12 * s.stat("weakpoint")) * (1.0 + 0.09 * s.stat("closeshot")) * (1.0 + 0.01 * s.stat("focus_fire") * 3.0)
	var gun: float = shot * crit * rate * shot_weight * hit_bonus
	if bool(traits.get("flame_gun", false)): gun = s.flame_dps() * hit_bonus
	var shock: float = Synergy.shock_scale(s)
	var atk: float = s.attack_damage()
	var summon: float = Synergy.summon_scale(s)
	# One target.
	var single: Variant = gun * (1.0 + s.stat("boss"))
	single += minf(atk * 3.0, BOSS_MAX_HP * 0.01 * s.stat("target_hp")) * rate * shot_weight * 0.5
	single += BOSS_MAX_HP * 0.001 * s.stat("incendiary") * Synergy.burn_scale(s) if s.stat("incendiary") > 0 else 0.0
	single += atk * 0.6 * summon * float(mini(7, int(s.stat("drone")))) / maxf(0.2, Synergy.drone_interval(s))
	single += atk * 2.5 * summon * s.stat("orbit") * 0.25
	single += atk * Effects_storm() * s.stat("storm")
	single += atk * 5.0 * s.stat("sun") / 3.0 * 0.5 + atk * 4.0 * s.stat("judgment") / 8.0 + atk * 12.0 * s.stat("singularity") / 12.0
	single += atk * 8.0 * s.stat("meteor") / 7.0
	# A pack: pierce and splash multiply the gun, the rest adds per enemy.
	var pierce_hits: float = minf(1.0 + s.stat("pierce"), 2.5)
	var splash: float = 0.0
	if s.stat("missile") > 0: splash += (0.45 + 0.1 * s.stat("missile")) * 1.5
	if s.stat("blast") > 0: splash += 0.35 * minf(3.0, s.stat("blast") / 30.0)
	splash += 0.35 * float(Synergy.chain_targets(s)) * shock
	splash += 0.55 * minf(4.0, s.stat("cascade") + (s.stat("arc_reach") if s.stat("cascade") > 0 else 0.0)) * shock
	if s.stat("rebound") > 0: splash += 0.45 * shock
	if s.stat("shrapnel") > 0: splash += 0.24 * minf(8.0, 4.0 * s.stat("shrapnel")) * 0.3
	var crowd: float = gun * (pierce_hits + splash)
	crowd += REF_MAX_HP * 0.01 * s.stat("incendiary") * Synergy.burn_scale(s) * minf(PACK, 1.0 + s.stat("ignite_area") / 40.0) if s.stat("incendiary") > 0 else 0.0
	crowd += atk * 0.6 * summon * float(mini(7, int(s.stat("drone")))) / maxf(0.2, Synergy.drone_interval(s))
	crowd += atk * 2.5 * summon * s.stat("orbit") * 0.6
	crowd += atk * Effects_storm() * s.stat("storm") * PACK
	crowd += atk * 5.0 * s.stat("sun") / 3.0 * 2.0 + atk * 2.0 * s.stat("nova") / 8.0 * 3.0
	crowd += atk * 12.0 * s.stat("judgment") / 8.0 * PACK + atk * 12.0 * s.stat("singularity") / 12.0 * PACK
	crowd += atk * 8.0 * minf(6.0, 6.0 * s.stat("meteor")) / 7.0
	crowd += atk * 3.0 * s.stat("frost_shatter") * 0.5 + atk * 1.5 * s.stat("creation") * 1.5
	crowd += atk * 0.01 * s.stat("fire_blast") * 0.5
	# Health over a fight.
	var regen: float = s.hp_regen_rate() + 0.6 * s.stat("life_kill") + 2.0 * s.stat("leech") * 0.5 + s.stat("kill_heal") * 0.5
	var guard: float = 1.0 / maxf(0.1, 1.0 - 0.15 * s.stat("fire_weaken") * 0.3 - 0.01 * s.stat("crisis_guard") * 0.3 - 0.01 * s.stat("full_guard") * 0.4)
	var ehp: float = (float(s.max_hp) + s.stat("shield") + regen * FIGHT + s.shield_regen_rate() * FIGHT * 0.5) * guard
	return {"single": single, "crowd": crowd, "ehp": ehp}

static func Effects_storm() -> float:
	return 0.25 # CardEffects.STORM_RATE (kept here to avoid a cycle)

## A copy of the run state with the parts the model reads.
static func probe(s: RefCounted) -> RefCounted:
	var copy: RefCounted = s.get_script().new()
	copy.ship_id = s.ship_id
	copy.stats = s.stats.duplicate(true)
	copy.owned = s.owned.duplicate(true)
	copy.pool = s.pool
	copy.max_hp = s.max_hp
	copy.hp = s.hp
	copy.shield = s.shield
	copy.shield_lock = s.shield_lock
	copy.level = s.level
	copy.elapsed = s.elapsed
	copy.base_damage = s.base_damage
	copy.attribute = s.attribute
	copy.start_upgrade = s.start_upgrade
	copy.last_hit_at = s.last_hit_at
	copy.combo = s.combo
	copy.score = s.score
	copy.ult_storm = s.ult_storm
	copy.ult_fire = s.ult_fire
	# The ship's own multipliers (2026-12-13: without them every card scored below the live state, so ships with a
	# damage or rate mod never got a recommendation).
	copy.ship_rate = s.ship_rate
	copy.ship_damage = s.ship_damage
	copy.ship_speed = s.ship_speed
	copy.ship_velocity = s.ship_velocity
	return copy

## Score of `card` for state `s`: {score, single, crowd, ehp (percent gains), reason}.
static func evaluate(s: RefCounted, card: Dictionary) -> Dictionary:
	var before := metrics(probe(s)) # the same copy as `after`, so only the card differs
	var after_state := probe(s)
	var effect := String(card.get("effect", ""))
	var was_active := {}
	for group: String in Synergy.SOURCES: was_active[group] = Synergy.active(after_state.stats, group)
	after_state.owned[card.id] = int(after_state.owned.get(card.id, 0)) + 1
	after_state.stats[effect] = after_state.stat(effect) + float(card.get("value", 0.0))
	after_state._apply_card_effects(card)
	var after := metrics(after_state)
	var gain := func(key: String) -> float: return (float(after[key]) / maxf(0.001, float(before[key])) - 1.0) * 100.0
	var single: float = gain.call("single")
	var crowd: float = gain.call("crowd")
	var ehp: float = gain.call("ehp")
	# Low health makes survival worth more.
	var hurt: float = 1.0 - clampf(float(s.hp) / maxf(1.0, float(s.max_hp)), 0.0, 1.0)
	var score: float = 0.45 * crowd + 0.25 * single + (0.30 + 0.5 * hurt) * ehp
	var utility: float = float(UTILITY.get(effect, 0.0)) * float(card.get("value", 0.0))
	score += utility
	for group: String in Synergy.SOURCES:
		if not bool(was_active[group]) and Synergy.active(after_state.stats, group): score += UNLOCK_BONUS
	var reason := ""
	var top: float = maxf(maxf(crowd, single), ehp)
	if utility > top and utility > 0.5: reason = "편의 효과"
	elif top == crowd and crowd > 0.5: reason = "DPS +%d%%" % roundi(crowd)
	elif top == single and single > 0.5: reason = "보스 DPS +%d%%" % roundi(single)
	elif ehp > 0.5: reason = "생존력 +%d%%" % roundi(ehp)
	return {"score": score, "single": single, "crowd": crowd, "ehp": ehp, "reason": reason}

## Index of the best card among `cards` (-1 when there is no clear pick) and every card's evaluation.
static func recommend(s: RefCounted, cards: Array) -> Dictionary:
	var results: Array = []
	var best: int = -1
	var best_score := -INF
	for i in cards.size():
		var card: Dictionary = cards[i]
		if bool(card.get("perk", false)) or int(card.get("tier", 0)) >= 7 and String(card.get("effect", "")).begins_with("special_") and not UTILITY.has(String(card.effect)):
			results.append({"score": 0.0, "reason": ""})
			continue
		var r := evaluate(s, card)
		results.append(r)
		if float(r.score) > best_score:
			best_score = float(r.score)
			best = i
	return {"best": best if best_score > 0.5 else -1, "results": results}
