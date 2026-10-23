extends RefCounted
## Port of reference/arcade/upgrades.py. Counts decide availability, not rarity weight.
## 전설 and above 1.4x (30/5 -> 42/7); 신성 is the rarest at about 0.5% (user request 2026-10-16); luck raises the higher tiers.
## User request 2026-10-22: 신성 from level 1 at about 0.1% (weight 1 of 1018; it was 5 from level 8); the 4 moved to 일반.
const WEIGHTS := [474.0, 250.0, 150.0, 94.0, 42.0, 7.0, 1.0]
const DIVINE_LEVEL := 1
const SPECIAL_STAGES := {
	"special_reroll": ["선택 재추첨 1회", "선택 재추첨 2회", "선택 재추첨 3회"],
	"special_score": ["현재 점수 ×1.5", "현재 점수 ×2.25", "현재 점수 ×3.38"],
	"special_wish": ["다음 뽑기 전설 선택", "다음 뽑기 신화 선택", "다음 뽑기 신성 선택"],
	"special_combo": ["콤보 보호 1회", "콤보 보호 2회", "콤보 보호 3회"],
	"damage": ["공격력 +40%", "공격력 +80%", "공격력 +120%"],
	"rate": ["공격 속도 +35%", "공격 속도 +70%", "공격 속도 +105%"],
	"crit": ["치명타 +12%p", "치명타 +24%p", "치명타 +36%p"],
	"hp": ["최대 체력 +80", "최대 체력 +160", "최대 체력 +240"],
	"shield": ["보호막 +70", "보호막 +140", "보호막 +210"],
	"special_dash": ["대쉬 +1칸", "대쉬 +2칸"],
	"xp": ["경험치 +21%", "경험치 +42%", "경험치 +63%"],
	"magnet": ["수집 반경 +60%", "수집 반경 +120%"],
	"slow": ["적 속도 -8%", "적 속도 -16%", "적 속도 -24%"],
	"shield_regen": ["보호막 충전 초당 +0.5", "보호막 충전 초당 +1", "보호막 충전 초당 +1.5"],
}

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

static func special_choices(special_pool: Array[Dictionary], owned: Dictionary, rng: RandomNumberGenerator) -> Array[Dictionary]:
	# upgrades.py special_choices: tier-7 cards below their stage cap, at most three.
	var open: Array[Dictionary] = []
	for card: Dictionary in special_pool:
		if int(owned.get(card.id, 0)) < int(card.cap): open.append(card)
	return sample(open, 3, rng)

static func special_stage_text(card: Dictionary, stage: int) -> String:
	# upgrades.py special_stage_text.
	var cap := int(card.cap)
	stage = clampi(stage, 0, cap)
	var values: Array = SPECIAL_STAGES.get(String(card.effect), ["1단계", "2단계", "3단계"])
	var current: String = "미보유" if stage == 0 else values[stage - 1]
	var next_value: String = "최대 단계" if stage >= cap else values[stage]
	return "%d단계: %s  →  %d단계: %s" % [stage, current, mini(cap, stage + 1), next_value]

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
