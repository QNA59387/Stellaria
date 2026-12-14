extends SceneTree
## Difficulty (2026-12-11 user): 보통 is the game as it was; 쉬움 has weaker bosses and 차원 추격자, fewer strong meteors and no infected;
## 어려움 has stronger, faster meteors, 10 차원 추격자 two seconds apart and stronger bosses; 불가능 has no plain meteors and infected
## ones from the start. 쉬움/보통 are open at first; the 보통 final boss opens 어려움, 1,000,000 points on 어려움 open 불가능. Headless.
const State = preload("res://scripts/core/run_state.gd")
const Difficulty = preload("res://scripts/core/difficulty.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh(id: String, seed: int = 31) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, seed)
	s.difficulty_id = id
	s.apply_ship("orion")
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	return s
func spawn_hp(id: String, kind: int) -> float:
	var total := 0.0
	for i in 20:
		var s := fresh(id, 40 + i)
		total += float(s.spawn_enemy(Vector2(640, 300), kind).max_hp)
	return total / 20.0
func verify() -> void:
	check(fresh("normal").difficulty_id == "normal" and Difficulty.value(null, "boss_hp") == 1.0, "보통 by default and in old states")
	var normal_hp := spawn_hp("normal", 6)
	check(absf(spawn_hp("hard", 6) / normal_hp - 1.3) < 0.08, "어려움: meteors have 30% more health")
	check(absf(spawn_hp("easy", 6) / normal_hp - 1.0) < 0.08, "쉬움: ordinary meteors as on 보통")
	var mid := func(id: String) -> float:
		var s := fresh(id)
		return float(s.BossFlow.begin(s, 13).max_hp)
	check(is_equal_approx(mid.call("easy"), 6000.0) and is_equal_approx(mid.call("normal"), 10000.0) and is_equal_approx(mid.call("hard"), 15000.0) and is_equal_approx(mid.call("nightmare"), 28000.0) and is_equal_approx(mid.call("impossible"), 48000.0), "the mid boss: 6000 / 10000 / 15000 / 28000 / 48000")
	# Anti-facetank floors on 악몽 (8%) & 불가능 (14%).
	var nm_tank := fresh("nightmare")
	nm_tank.max_hp = 500.0; nm_tank.hp = 500.0; nm_tank.shield = 0.0; nm_tank.invincible = 0.0
	nm_tank.hurt(5.0)
	check(500.0 - nm_tank.hp >= (500.0 + nm_tank.stat("shield")) * 0.079, "악몽 anti-facetank floor >= 8%% (took %.1f)" % (500.0 - nm_tank.hp))
	var tank := fresh("impossible")
	tank.max_hp = 500.0; tank.hp = 500.0; tank.shield = 0.0; tank.invincible = 0.0
	tank.hurt(5.0)
	check(500.0 - tank.hp >= (500.0 + tank.stat("shield")) * 0.139, "불가능 anti-facetank floor >= 14%% (took %.1f)" % (500.0 - tank.hp))
	var cutter := func(id: String) -> float:
		var s := fresh(id)
		return float(s.spawn_enemy(Vector2(-300, 300), 26).max_hp)
	check(is_equal_approx(cutter.call("easy"), 50000.0) and is_equal_approx(cutter.call("normal"), 100000.0), "쉬움: 차원 추격자 with half health")
	# The way they really come: after the final boss, through BossFlow.advance (it set the health again and lost the 쉬움 half).
	var arrived := func(id: String) -> float:
		var s := fresh(id)
		s.spawning = true
		s.final_boss_defeated_at = 0.0; s.final_boss_spawned = true; s.mid_boss_spawned = true; s.elapsed = 1000.0; s.rush_next = 0.0
		s.BossFlow.advance(s, 1.0 / 60.0)
		for e: Dictionary in s.enemies:
			if int(e.kind) == 26: return float(e.max_hp)
		return -1.0
	check(is_equal_approx(arrived.call("easy"), 50000.0) and is_equal_approx(arrived.call("normal"), 100000.0), "and as they arrive after the final boss (%.0f / %.0f)" % [arrived.call("easy"), arrived.call("normal")])
	check(fresh("hard").BossFlow.max_rushers(fresh("hard")) == 10 and fresh("normal").BossFlow.max_rushers(fresh("normal")) == 5, "어려움: up to 10 차원 추격자 (보통 5)")
	var hard_dash: Dictionary = fresh("hard").spawn_enemy(Vector2(640, 300), 4)
	var plain_dash: Dictionary = fresh("normal").spawn_enemy(Vector2(640, 300), 4)
	# The same seed rolls the same speed; since P4-01 the length is x1.3 outright (the movement speed no longer adds on, 3-2 #43).
	var ratio: float = fresh("hard").SpecialEnemies.dash_length(hard_dash) / fresh("normal").SpecialEnemies.dash_length(plain_dash) * float(plain_dash.speed_factor) * 1.15 / float(hard_dash.speed_factor)
	check(absf(ratio - 1.3) < 0.02, "어려움: a 돌진 charges 30%% further (%.2f)" % ratio)
	# Infection.
	var easy := fresh("easy")
	easy.final_boss_defeated_at = 0.0; easy.elapsed = 100.0
	var infected_easy := 0
	for i in 400:
		if easy._roll_infected_spawn(): infected_easy += 1
	check(infected_easy == 0, "쉬움: no infected meteors")
	var hell := fresh("impossible")
	hell.elapsed = 60.0
	var infected_hell := 0
	for i in 400:
		if hell._roll_infected_spawn(): infected_hell += 1
		hell.enemies.clear()
	check(infected_hell > 0, "불가능: infected meteors before the final boss (%d of 400)" % infected_hell)
	# 불가능: no plain meteors.
	var plain := 0
	for i in 600:
		if int(hell.EnemyCombat.roll_kind(hell)) in [0, 1, 2]: plain += 1
	check(plain == 0, "불가능: no 소형 / 중형 / 대형")
	# Unlocks: 보통 최종보스 -> 어려움, 어려움 100만점 -> 악몽, 악몽 100만점 -> 불가능.
	check(Difficulty.unlocks_after("normal") == "hard" and Difficulty.unlocks_after("hard") == "" and Difficulty.unlocks_after("nightmare") == "" and Difficulty.unlocks_after("easy") == "", "final boss unlocks only 보통->어려움")
	check(Difficulty.unlocks_by_score("hard", 1000000) == "nightmare" and Difficulty.unlocks_by_score("hard", 999999) == "" and Difficulty.unlocks_by_score("nightmare", 1000000) == "impossible" and Difficulty.unlocks_by_score("normal", 5000000) == "", "1,000,000 points unlock 어려움->악몽 and 악몽->불가능")
	var app := root.get_node("App")
	app.unlocked_difficulties = ["easy", "normal"]
	check(not app.remember_difficulty("hard"), "a closed difficulty cannot be chosen")
	check(app.unlock_difficulty("hard") and app.remember_difficulty("hard") and app.difficulty == "hard", "once open it can")
	app.unlocked_difficulties = ["easy", "normal"]; app.difficulty = "normal"
	print("DIFFICULTY checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
