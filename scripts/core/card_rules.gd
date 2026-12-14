extends RefCounted
## Port of reference/arcade/upgrades.py. Counts decide availability, not rarity weight.
## 전설 and above 1.4x (30/5 -> 42/7); 신성 is the rarest at about 0.5% (user request 2026-10-16); luck raises the higher tiers.
## User request 2026-10-22: 신성 from level 1 at about 0.1% (weight 1 of 1018; it was 5 from level 8); the 4 moved to 일반.
const WEIGHTS := [474.0, 250.0, 150.0, 94.0, 42.0, 7.0, 1.0]
const DIVINE_LEVEL := 1
const SPECIAL_STAGES := {
	"special_reroll": ["카드 1장 새로고침 1회", "카드 1장 새로고침 2회", "카드 1장 새로고침 3회"],
	"special_upgrade": ["강화 시도 1회", "강화 시도 2회", "강화 시도 3회"],
	"special_choice": ["카드 선택지 4장으로 증가"],
	"special_score": ["모든 점수 ×1.25", "모든 점수 ×1.4", "모든 점수 ×1.5"],
	"special_wish": ["전설 카드 1장 획득", "신화 카드 1장 획득", "신성 카드 1장 획득"],
	"special_combo": ["보호막 재충전마다 콤보 보호 1회"],
	"damage": ["공격력 +20%\n공격 속도 +20%", "공격력 +25%\n공격 속도 +25%", "공격력 +30%\n공격 속도 +30%"],
	"crit": ["치명타 확률 +10%\n치명타 피해 +30%", "치명타 확률 +15%\n치명타 피해 +50%", "치명타 확률 +20%\n치명타 피해 +75%"],
	"hp": ["최대 체력 +75 · 재생 +1", "최대 체력 +100 · 재생 +2", "최대 체력 +150 · 재생 +3"],
	"shield": ["보호막 +30 · 재생 +1", "보호막 +50 · 재생 +2", "보호막 +75 · 재생 +3"],
	"special_dash": ["대쉬 +1칸"],
	"xp": ["경험치 +30%", "경험치 +50%", "경험치 +75%"],
	"magnet": ["수집 반경 +50%", "수집 반경 +75%", "수집 반경 +100%"],
	"slow": ["모든 운석 속도 -10%", "모든 운석 속도 -15%", "모든 운석 속도 -25%"],
	"break_invuln": ["보호막이 깨지면 1초 무적"], # was a second 보호막 대기 -2초 beside the line card (plan B, 2026-10-28)
	"ult_gain": ["궁극기 충전량 +15%", "궁극기 충전량 +40%", "궁극기 충전량 +70%"],
}
const SPECIAL_TOTALS := {
	"special_reroll": [1.0, 2.0, 3.0], "special_score": [1.25, 1.4, 1.5],
	"damage": [0.20, 0.25, 0.30], "rate": [0.20, 0.25, 0.30],
	"crit": [0.10, 0.15, 0.20], "crit_dmg": [30.0, 50.0, 75.0],
	"hp": [75.0, 100.0, 150.0], "regen": [1.0, 2.0, 3.0],
	"shield": [30.0, 50.0, 75.0], "shield_regen": [1.0, 2.0, 3.0],
	"special_dash": [1.0], "xp": [0.30, 0.50, 0.75],
	"magnet": [0.50, 0.75, 1.0], "slow": [0.10, 0.15, 0.25], "break_invuln": [1.0],
	"ult_gain": [0.15, 0.40, 0.70],
}

## Stages stack (user 2026-10-29: "+30% then +50% must be +80%, not +50%"): each stage's number is added to the ones before it.
## Rerolls (a count) and the score multiplier stay totals.
const SPECIAL_STACKS_AS_TOTALS := ["special_reroll", "special_score"]

static func special_total(effect: String, stage: int) -> float:
	var values: Array = SPECIAL_TOTALS.get(effect, [])
	if stage <= 0 or values.is_empty(): return 0.0
	var upto := mini(stage, values.size())
	if effect in SPECIAL_STACKS_AS_TOTALS: return float(values[upto - 1])
	var sum := 0.0
	for k in upto: sum += float(values[k])
	return sum

static func available(pool: Array[Dictionary], owned: Dictionary, level: int, min_tier: int = 0) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for card: Dictionary in pool:
		var tier := int(card.tier)
		# A card with `requires` (the bullet-count cards 쌍열 -> 삼열 -> 사열, user request 2026-10-16) only appears once the card before it is owned.
		if card.has("requires") and int(owned.get(card.requires, 0)) <= 0: continue
		if tier >= min_tier and tier < 7 and (tier != 6 or level >= DIVINE_LEVEL) and int(owned.get(card.id, 0)) < int(card.cap):
			result.append(card)
	return result

static func sample(pool: Array[Dictionary], count: int, rng: RandomNumberGenerator) -> Array[Dictionary]:
	# Python rng.sample(pool, min(count, len(pool))): distinct cards in random order.
	var choices := pool.duplicate()
	var result: Array[Dictionary] = []
	while result.size() < count and not choices.is_empty():
		result.append(choices.pop_at(rng.randi_range(0, choices.size() - 1)))
	return result

static func special_choices(special_pool: Array[Dictionary], owned: Dictionary, rng: RandomNumberGenerator, count: int = 3) -> Array[Dictionary]:
	# upgrades.py special_choices: tier-7 cards below their stage cap, at most `count` (3 default, 4 with skill tree).
	var open: Array[Dictionary] = []
	for card: Dictionary in special_pool:
		if bool(card.get("removed", false)): continue
		if int(owned.get(card.id, 0)) < int(card.cap): open.append(card)
	# 2026-10-28 (user): one of the three core specials -- 선택 재구성, 등급 상승, 선택지 확장 -- is always offered while any of
	# them can still be taken; the rest come from the whole open pool and the order is shuffled.
	var core := open.filter(func(card: Dictionary) -> bool: return String(card.id) in CORE_SPECIALS)
	if core.is_empty(): return sample(open, count, rng)
	# 2026-10-29 (user): 선택지 확장 is offered in every draw until it is taken, and one of the other two core specials (선택 재구성,
	# 등급 상승) beside it while either can still be taken; the rest come from the whole open pool.
	var result: Array[Dictionary] = []
	var choice := core.filter(func(card: Dictionary) -> bool: return String(card.id) == "special_choice")
	var others := core.filter(func(card: Dictionary) -> bool: return String(card.id) != "special_choice")
	if not choice.is_empty(): result.append(choice[0])
	if not others.is_empty(): result.append(others[rng.randi_range(0, others.size() - 1)])
	var rest := open.filter(func(card: Dictionary) -> bool: return not result.has(card))
	result.append_array(sample(rest, maxi(0, count - result.size()), rng))
	for i in range(result.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: Dictionary = result[i]; result[i] = result[j]; result[j] = swap
	return result

const CORE_SPECIALS := ["special_reroll", "special_upgrade", "special_choice"]

static func special_stage_text(card: Dictionary, stage: int) -> String:
	# upgrades.py special_stage_text.
	var cap := int(card.cap)
	stage = clampi(stage, 0, cap)
	var values: Array = SPECIAL_STAGES.get(String(card.effect), ["1단계", "2단계", "3단계"])
	var current: String = "미보유" if stage == 0 else values[stage - 1]
	var next_value: String = "최대 단계" if stage >= cap else values[stage]
	return "%d단계: %s  →  %d단계: %s" % [stage, current, mini(cap, stage + 1), next_value]

static func special_effect_at(card: Dictionary, stage: int) -> String:
	var values: Array = SPECIAL_STAGES.get(String(card.effect), ["1단계", "2단계", "3단계"])
	if values.is_empty(): return ""
	return String(values[clampi(stage, 1, mini(int(card.cap), values.size())) - 1])

static func special_current_after_text(state, card: Dictionary) -> String:
	var effect := String(card.effect)
	var stage := int(state.owned.get(card.id, 0))
	var next_stage := mini(int(card.cap), stage + 1)
	var delta := special_total(effect, next_stage) - special_total(effect, stage)
	match effect:
		"special_reroll":
			return "현재 새로고침 %d회 → %d회" % [roundi(state.stat("special_reroll")), roundi(special_total(effect, next_stage))]
		"special_upgrade":
			return "현재 강화 %d회 → %d회" % [roundi(state.stat("special_upgrade")), next_stage]
		"special_choice":
			return "현재 선택지 %d장 → 4장" % state.offer_size()
		"special_score":
			var current_score: float = float(state.stat("special_score"))
			if current_score <= 0.0: current_score = 1.0
			return "현재 점수 ×%s → ×%s" % [_compact_multiplier(current_score), _compact_multiplier(special_total(effect, next_stage))]
		"special_wish":
			var tiers := ["없음", "전설 카드 1장", "신화 카드 1장", "신성 카드 1장"]
			var line := "현재 %s → %s 획득" % [tiers[clampi(stage, 0, 3)], tiers[clampi(next_stage, 1, 3)]]
			if not state.last_wish_reward.is_empty(): line += "\n최근 획득: %s" % String(state.last_wish_reward.get("name", state.last_wish_reward.get("id", "카드")))
			return line
		"special_combo":
			return "현재 없음 → 보호막 재충전마다 콤보 보호 1회"
		"shield":
			var regen_delta := special_total("shield_regen", next_stage) - special_total("shield_regen", stage)
			return "현재 보호막 %.0f → %.0f\n보호막 재생 %.1f → %.1f" % [state.stat("shield"), state.stat("shield") + delta, state.stat("shield_regen"), state.stat("shield_regen") + regen_delta]
		"hp":
			var regen_delta := special_total("regen", next_stage) - special_total("regen", stage)
			return "현재 최대 체력 %.0f → %.0f\n체력 재생 %.1f → %.1f" % [state.max_hp, state.max_hp + delta, state.stat("regen"), state.stat("regen") + regen_delta]
		"damage":
			var rate_delta := special_total("rate", next_stage) - special_total("rate", stage)
			return "현재 공격력 +%.0f%% → +%.0f%%\n공격 속도 +%.0f%% → +%.0f%%" % [state.stat("damage") * 100.0, (state.stat("damage") + delta) * 100.0, state.stat("rate") * 100.0, (state.stat("rate") + rate_delta) * 100.0]
		"crit":
			var crit_dmg_delta := special_total("crit_dmg", next_stage) - special_total("crit_dmg", stage)
			return "현재 치명타 확률 %.0f%% → %.0f%%\n치명타 피해 %.0f%% → %.0f%%" % [minf(1.0, 0.05 + state.stat("crit")) * 100.0, minf(1.0, 0.05 + state.stat("crit") + delta) * 100.0, 200.0 + state.stat("crit_dmg"), 200.0 + state.stat("crit_dmg") + crit_dmg_delta]
		"special_dash":
			var current_dashes := roundi(state.max_stamina() / state.CELL)
			return "현재 대쉬 %d회 → %d회" % [current_dashes, current_dashes + roundi(delta)]
		"xp", "magnet", "ult_gain":
			return "현재 %.0f%% → %.0f%%" % [(1.0 + state.stat(effect)) * 100.0, (1.0 + state.stat(effect) + delta) * 100.0]
		"slow":
			return "현재 운석 속도 %.0f%% → %.0f%%" % [(1.0 - state.stat("slow")) * 100.0, (1.0 - state.stat("slow") - delta) * 100.0]
		"break_invuln":
			return "현재 없음 → 보호막 파괴 시 1초 무적"
		_:
			return "현재 %d단계 → 선택 후 %d단계" % [stage, next_stage]

static func _compact_multiplier(value: float) -> String:
	var rounded := snappedf(value, 0.01)
	return "%.0f" % rounded if is_equal_approx(rounded, roundf(rounded)) else ("%.2f" % rounded).trim_suffix("0")

static func counts_for(pool: Array[Dictionary]) -> Array[int]:
	var counts: Array[int] = [0, 0, 0, 0, 0, 0, 0]
	for card: Dictionary in pool: counts[int(card.tier)] += 1
	return counts

static func distribution(counts: Array[int], lucky: float) -> Array[float]:
	var weights: Array[float] = []
	var total := 0.0
	for tier in 7:
		var weight: float = WEIGHTS[tier] * (1.0 + maxf(0, lucky - 1) * tier * 0.75) if counts[tier] > 0 else 0.0
		weights.append(weight)
		total += weight
	if total > 0:
		for tier in 7: weights[tier] /= total
	return weights

static func draw(pool: Array[Dictionary], count: int, rng: RandomNumberGenerator, lucky: float = 1.0, fixed_tier: int = -1) -> Array[Dictionary]:
	var choices := pool.duplicate()
	var result: Array[Dictionary] = []
	while result.size() < count and not choices.is_empty():
		var tier := fixed_tier
		if tier < 0:
			var weights := distribution(counts_for(choices), lucky)
			var roll := rng.randf()
			for i in 7:
				if weights[i] <= 0: continue
				tier = i
				roll -= weights[i]
				if roll <= 0: break
		var candidates: Array[Dictionary] = []
		for card: Dictionary in choices:
			if int(card.tier) == tier: candidates.append(card)
		if candidates.is_empty(): break
		var chosen: Dictionary = candidates[rng.randi_range(0, candidates.size() - 1)]
		result.append(chosen)
		choices.erase(chosen)
	# Shuffle with the run RNG so deterministic tests remain reproducible.
	for i in range(result.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var card: Dictionary = result[i]
		result[i] = result[j]
		result[j] = card
	return result

static func probabilities(pool: Array[Dictionary], lucky: float = 1.0) -> Array[float]:
	var count := mini(3, pool.size())
	var result := _expected(counts_for(pool), count, lucky, {})
	if count > 0:
		for tier in 7: result[tier] /= count
	return result

static func _expected(counts: Array[int], left: int, lucky: float, memo: Dictionary) -> Array[float]:
	var key := str(counts) + ":" + str(left)
	if memo.has(key): return memo[key].duplicate()
	var result: Array[float] = [0, 0, 0, 0, 0, 0, 0]
	if left == 0: return result
	var weights := distribution(counts, lucky)
	for tier in 7:
		if weights[tier] <= 0: continue
		var remaining := counts.duplicate()
		remaining[tier] -= 1
		var tail := _expected(remaining, left - 1, lucky, memo)
		for i in 7: result[i] += weights[tier] * (tail[i] + (1.0 if i == tier else 0.0))
	memo[key] = result.duplicate()
	return result
