extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
var failures := 0
var checks := 0
var catalog: Dictionary

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func fresh(seed := 123) -> RefCounted:
	var state := State.new()
	state.setup(catalog, seed)
	state.spawning = false
	return state

func run_checks() -> void:
	catalog = root.get_node("App").source_catalog
	var state = fresh()
	check(state.pool.size() == 135, "all active non-special catalog cards are available (135 with glitch and hack, 2026-10-29)")
	var by_tier := [0,0,0,0,0,0,0]
	for card: Dictionary in state.pool: by_tier[int(card.tier)] += 1
	check(by_tier == [12,15,19,33,28,15,13], "active catalog tier counts (2026-10-29)")
	var probabilities: Array[float] = state.tier_probabilities()
	var total := 0.0
	for value: float in probabilities: total += value
	check(absf(total - 1.0) < 0.0001 and probabilities[0] > probabilities[1] and probabilities[6] < probabilities[5], "weighted rarity distribution")
	for kind in [0,1,2,3,24]:
		state = fresh()
		var enemy: Dictionary = state.spawn_enemy(Vector2(500,300), kind)
		check(int(enemy.kind) == kind and enemy.hp > 0 and enemy.speed > 0 and enemy.radius > 0, "meteor definition %d" % kind)
	state = fresh()
	var splitter: Dictionary = state.spawn_enemy(Vector2(500,300), 3)
	splitter.hp = 0
	state.tick(1.0/60, Vector2.ZERO, Vector2.ZERO, false)
	# User decision 2026-10-15: the split meteor is gone from the game and no longer splits.
	check(state.enemies.is_empty(), "dead split meteor leaves nothing behind")
	state = fresh()
	var treasure: Dictionary = state.spawn_enemy(Vector2(500,300), 24)
	treasure.hp = 0
	state.tick(1.0/60, Vector2.ZERO, Vector2.ZERO, false)
	check(state.chests.is_empty() and not state.gems.is_empty(), "treasure meteor drops a shower of experience, no chest (user request 2026-10-16)")
	state.gems.clear()
	state.chests.append({"pos": Vector2(500,300), "tier": state.roll_chest_tier(), "source": "treasure"})
	state.player = state.chests[0].pos
	state.tick(1.0/60, Vector2.ZERO, Vector2.ZERO, false)
	check(state.chests.is_empty() and state.chest_choices and state.cards.size() > 0 and state.chests_opened == 1, "chest opens fixed-tier choices")
	var tier := int(state.cards[0].tier)
	for card: Dictionary in state.cards: check(int(card.tier) == tier, "chest choices share tier")
	check(state.select_chest_card(0), "chest card enters reveal state")
	check(not state.confirm_chest_card(), "chest cannot confirm before reveal")
	state.tick(1.55,Vector2.ZERO,Vector2.ZERO,false)
	check(state.confirm_chest_card(), "chest confirms after reveal")
	check(not state.chest_choices and state.cards.is_empty(), "chest confirmation resumes run")
	state = fresh()
	state.elapsed = 60
	var kinds: Dictionary = {}
	for i in 200:
		var enemy: Dictionary = state.spawn_enemy()
		kinds[int(enemy.kind)] = true
		state.enemies.clear()
	check(kinds.has(0) and kinds.has(1) and kinds.has(2) and not kinds.has(3), "basic meteor pool spawns three kinds (no split meteor)")
	state = fresh(77)
	state.spawning = true
	# This soak verifies combat/growth stability, not player survival balance. Source hazards
	# such as void mines intentionally bypass ordinary invincibility, so isolate that concern.
	state.max_hp = 1000000000.0
	state.hp = state.max_hp
	var picks := 0
	var soak_frames := 0
	while state.elapsed < 300 and soak_frames < 20000:
		soak_frames += 1
		if not state.cards.is_empty():
			if state.choose_card(0): picks += 1
		state.invincible = 1
		var goal: Vector2 = state.gems[0].pos if not state.gems.is_empty() else Vector2(640,380)
		state.tick(1.0/60, state.player.direction_to(goal) if state.player.distance_to(goal) > 8 else Vector2.ZERO, goal)
	check(state.elapsed > 299 and state.kills > 0 and picks > 0 and not state.over, "five-minute combat/growth soak")
	# Minions (hatchlings, weakened summons) live outside the ordinary ceiling of 20 (user rules 2026-10-12/14).
	var ordinary_count: int = state.enemies.size() - state.minion_count()
	check(ordinary_count <= 20 and state.bullets.size() <= 180, "entity caps after five minutes (ordinary %d, minions %d, bullets %d)" % [ordinary_count, state.minion_count(), state.bullets.size()])
	for path in ["ambient", "shot", "enemy-shot", "hit", "kill", "xp"]:
		check(ResourceLoader.exists("res://assets/audio/%s.wav" % path), "audio asset " + path)
	print("PHASE2_SOAK: time=", state.elapsed, " kills=", state.kills, " cards=", picks, " chests=", state.chests_opened)
	print("PHASE2_CHECKS: ", "PASS" if failures == 0 else "FAIL", " (", checks, " checks, ", failures, " failures)")
	quit(0 if failures == 0 else 1)

func _initialize() -> void:
	call_deferred("run_checks")
