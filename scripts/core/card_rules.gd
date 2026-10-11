extends RefCounted
## Port of reference/arcade/upgrades.py. Counts decide availability, not rarity weight.
const WEIGHTS := [470.0, 250.0, 150.0, 94.0, 30.0, 5.0, 1.0]
const DIVINE_LEVEL := 8

static func available(pool: Array[Dictionary], owned: Dictionary, level: int, min_tier: int = 0) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for card: Dictionary in pool:
		var tier := int(card.tier)
		if tier >= min_tier and tier < 7 and (tier != 6 or level >= DIVINE_LEVEL) and int(owned.get(card.id, 0)) < int(card.cap):
			result.append(card)
	return result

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
