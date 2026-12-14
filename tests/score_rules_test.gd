extends SceneTree
## P5-01 처치 점수 [SCORE-KILL-STRENGTH, SCORE-KILL-INFECTED, SCORE-COMBO]: a kill is worth base score × the meteor's real
## strength (health and attack: time growth, difficulty, 증폭 buff) × infected × combo (scripts/core/score_rules.gd). Same seed,
## same spawn, so the only difference between two states is the one rule under test. Headless.
const State = preload("res://scripts/core/run_state.gd")
const ScoreRules = preload("res://scripts/core/score_rules.gd")
const Difficulty = preload("res://scripts/core/difficulty.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func near(a: float, b: float, rel: float = 1.0e-6) -> bool:
	return absf(a - b) <= rel * maxf(1.0, absf(b))
func _initialize() -> void: call_deferred("verify")
func fresh(difficulty: String = "normal", elapsed: float = 0.0) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 31)
	s.difficulty_id = difficulty
	s.apply_ship("orion")
	s.spawning = false; s.treasure_next = INF; s.elapsed = elapsed
	s.player = Vector2(640, 660)
	return s
func rock(s: RefCounted, kind: int = 0) -> Dictionary:
	return s.spawn_enemy(Vector2(640, 200), kind)
func base(s: RefCounted, kind: int) -> float:
	return float(s.meteors[kind].score)

func verify() -> void:
	ScoreRules.enabled = true
	# --- strength: health is the spawn health against the catalog value, attack the time growth × difficulty -----------------
	var s0 := fresh("normal", 0.0)
	var e0 := rock(s0)
	var catalog_hp := float(s0.meteors[0].hp)
	check(near(ScoreRules.health_strength(s0, e0), float(e0.max_hp) / catalog_hp), "health strength = spawn health / catalog health (size × growth × difficulty)")
	check(near(ScoreRules.attack_strength(s0, e0), 1.0), "a 보통 meteor at 0:00 attacks at x1.0")
	var size := float(e0.max_hp) / catalog_hp
	check(size >= 0.79 and size <= 1.21, "at 0:00 on 보통 the health ratio is only the size wobble (%.3f)" % size)
	check(near(ScoreRules.strength(s0, e0), sqrt(size)), "strength is the geometric mean of health and attack")

	# Time growth: the same meteor at 3:30 has x2 health and x1.35 attack.
	var s1 := fresh("normal", 210.0)
	var e1 := rock(s1)
	check(near(ScoreRules.strength(s1, e1) / ScoreRules.strength(s0, e0), sqrt(2.0 * 1.35), 1.0e-5), "3:30 on 보통: strength x%.3f (time growth)" % (ScoreRules.strength(s1, e1) / ScoreRules.strength(s0, e0)))
	# Difficulty at 3:30: 어려움 health x1.3 attack x1.3; 불가능 health x1.6 attack x1.5; 쉬움 the same as 보통.
	var rows := {"easy": 1.0, "hard": sqrt(1.3 * 1.3), "impossible": sqrt(float(Difficulty.of("impossible", "enemy_hp")) * float(Difficulty.of("impossible", "enemy_damage")))}
	for id: String in rows:
		var sd := fresh(id, 210.0)
		var ed := rock(sd)
		check(near(ScoreRules.strength(sd, ed) / ScoreRules.strength(s1, e1), float(rows[id]), 1.0e-5), "%s at 3:30: strength x%.3f against 보통" % [id, float(rows[id])])
	# After the final boss: both keep growing 3% a second.
	var s2 := fresh("normal", 300.0)
	s2.surge_time = 240.0
	var e2 := rock(s2)
	check(near(ScoreRules.strength(s2, e2) / ScoreRules.strength(s1, e1), 1.0 + 60.0 * 0.03, 1.0e-5), "a minute after the final boss: strength grows with the surge (x2.8)")
	# Attack is read when it dies: a meteor that lived from 0:00 to 3:30 dies with the 3:30 attack growth.
	s0.elapsed = 210.0
	check(near(ScoreRules.attack_strength(s0, e0), 1.35), "attack strength is the growth when it dies")
	s0.elapsed = 0.0
	# Bosses: fixed health, so only the difficulty's boss_hp moves it.
	var sb := fresh("hard", 200.0)
	var boss: Dictionary = sb.spawn_enemy(Vector2(640, -60), 13)
	check(near(ScoreRules.health_strength(sb, boss), 1.5), "어려움 mid boss: health strength = boss_hp 1.5")
	var cutter: Dictionary = fresh("easy", 200.0).spawn_enemy(Vector2(640, -60), 26)
	check(near(float(cutter.score_health), 0.5), "쉬움 차원 추격자: health strength = cutter_hp 0.5")
	# 증폭 buff: +30% health counts when it dies.
	var plain := ScoreRules.health_strength(s1, e1)
	e1.buff_stacks = 1
	check(near(ScoreRules.health_strength(s1, e1), plain * 1.3), "an amplified (증폭) meteor counts its +30% health")
	e1.buff_stacks = 0
	# Made without spawn_enemy: the time growth stands in for its health.
	check(near(ScoreRules.health_strength(s1, {"kind": 0}), 2.0), "a meteor made outside spawn_enemy reads the time growth")
	# Clamps.
	check(near(ScoreRules.strength(s0, {"kind": 0, "score_health": 0.01}), ScoreRules.STRENGTH_MIN), "strength never below the minimum")
	check(near(ScoreRules.strength(s0, {"kind": 0, "score_health": 1.0e9}), ScoreRules.STRENGTH_MAX), "strength never above the maximum")

	# --- infected: same strength without the infection's own x10 / x2, then x3 ----------------------------------------------
	var si := fresh("normal", 210.0)
	var sn := fresh("normal", 210.0)
	var infected: Dictionary = si.spawn_test_enemy(4, true)
	var ordinary: Dictionary = sn.spawn_test_enemy(4, false)
	check(bool(infected.infected) and not bool(ordinary.get("infected", false)), "one infected and one ordinary 돌진 from the same seed")
	check(near(ScoreRules.strength(si, infected), ScoreRules.strength(sn, ordinary)), "the infection's own health and attack stay out of the strength")
	var score_infected := ScoreRules.kill_score(si, infected, base(si, 4), 1)
	var score_ordinary := ScoreRules.kill_score(sn, ordinary, base(sn, 4), 1)
	check(absi(score_infected - 3 * score_ordinary) <= 3, "an infected kill is worth x3 (%d vs %d)" % [score_infected, score_ordinary])
	check(ScoreRules.INFECTED_MULTIPLIER > 2.0, "the infected score multiplier is higher than the infected experience x2")
	# A natural infected spawn on 어려움 adds the difficulty's infected_hp (x1.5).
	var sh := fresh("hard", 210.0)
	var natural := {"kind": 4, "infected": true}
	ScoreRules.note_spawn(sh, natural, 2.0)
	check(near(float(natural.score_health), 3.0), "어려움 infected: infected_hp x1.5 is part of its strength")

	# --- combo: unchanged ---------------------------------------------------------------------------------------------------
	check(State.combo_multiplier(4) == 1.0 and State.combo_multiplier(5) == 1.1 and State.combo_multiplier(500) == 2.0 and State.combo_multiplier(3000) == 5.0, "combo multipliers unchanged")
	var at1 := ScoreRules.kill_score(s1, e1, base(s1, 0), 1)
	var at5 := ScoreRules.kill_score(s1, e1, base(s1, 0), 5)
	check(near(float(at1), base(s1, 0) * ScoreRules.strength(s1, e1), 1.0e-2) and absi(at5 - int(base(s1, 0) * ScoreRules.strength(s1, e1) * 1.1)) <= 1, "combo still multiplies the kill (x1.1 at 5)")

	# --- the old rule stays reachable for probes ----------------------------------------------------------------------------
	ScoreRules.enabled = false
	check(ScoreRules.kill_score(s1, e1, 100.0, 5) == 110 and ScoreRules.kill_score(si, infected, 100.0, 1) == 100, "off: base x combo only, as before P5-01")
	ScoreRules.enabled = true

	# --- a real kill in play adds exactly the kill score (x the 점수 배율 special) --------------------------------------------
	var sk := fresh("hard", 120.0)
	var target := rock(sk, 2)
	target.hp = 0.0
	sk.combo = 0; sk.combo_timer = 0.0
	var expected := ScoreRules.kill_score(sk, target, base(sk, 2), 1)
	var before: int = sk.score
	sk.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 100), false)
	check(not sk.enemies.has(target) and sk.kills == 1, "the meteor dies in play")
	check(sk.score - before == expected and expected > int(base(sk, 2)), "a 어려움 kill at 2:00 adds %d (base %d)" % [expected, int(base(sk, 2))])

	print("score_rules_test: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
