extends SceneTree
## P4-02 [DIFF-IMP] (MASTER_PLAN_V2): on 불가능 the meteors 포위 (chasers slide round to the empty side the ship would escape to),
## 회피 (they step off the line of a ship shot about to hit them) and 협공 (a 돌진 brings a 돌진 on the far side into its warning).
## None of it on 어려움 or below. Last, a plain bot plays both: it lives shorter on 불가능. Headless.
const State = preload("res://scripts/core/run_state.gd")
const AI = preload("res://scripts/combat/meteor_ai.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh(id: String, seed: int = 77) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, seed)
	s.difficulty_id = id
	s.apply_ship("orion")
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.player = Vector2(640, 400); s.velocity = Vector2.ZERO
	s.enemies.clear(); s.hostile.clear(); s.bullets.clear()
	AI.current = s
	AI._rng.seed = seed # the steering's own random draws, fixed so the counts below repeat
	return s
func place(s: RefCounted, kind: int, at: Vector2) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, kind)
	e.pos = at; e.screen_time = 5.0
	return e
func decide(s: RefCounted, e: Dictionary) -> Vector2:
	e.erase("ai_dir"); e.ai_t = 0.0
	return AI.steer(e, Vector2(e.pos).direction_to(s.player) * 100.0, 0.016)

func verify() -> void:
	gate()
	encircle()
	dodge()
	pincer()
	bot()
	AI.current = null
	print("METEOR_AI_TACTICS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)

func gate() -> void:
	check(not AI.tactics_on(fresh("hard")) and not AI.tactics_on(fresh("normal")) and AI.tactics_on(fresh("impossible")), "tactics only on 불가능")
	var s := fresh("impossible")
	AI.enabled = false
	check(not AI.tactics_on(s), "and not with steering off")
	AI.enabled = true

func encircle() -> void:
	var width := TAU / float(AI.SECTORS)
	# Four meteors east of the ship: a fifth there slides round to an empty side.
	var s := fresh("impossible")
	for y: float in [330.0, 370.0, 410.0, 450.0]: place(s, 0, Vector2(1000, y))
	var e := place(s, 0, Vector2(1050, 400))
	var bearing := AI.encircle_bearing(s, e)
	check(absf(angle_difference(bearing, 0.0)) >= width * 0.9, "crowded east: it goes round to the next side (%.0f deg)" % rad_to_deg(bearing))
	# Alone: it keeps its own bearing.
	s = fresh("impossible")
	var lone := place(s, 0, Vector2(1000, 520))
	check(is_equal_approx(AI.encircle_bearing(s, lone), (Vector2(lone.pos) - s.player).angle()), "alone it keeps its own line")
	# The side the ship is running to wins a tie.
	s = fresh("impossible")
	s.velocity = Vector2(0, -200) # heading up: sector 6 (-90 deg)
	var up_left := place(s, 0, Vector2(640 - 300, 400 - 300)) # sector 5 (-135 deg)
	var to := AI.encircle_bearing(s, up_left)
	check(is_equal_approx(to, 6.0 * width), "it cuts off the way the ship is heading (%.0f deg)" % rad_to_deg(to))
	# Through steer: the crowded one is marked as encircling, on 불가능 only.
	for id: String in ["impossible", "hard"]:
		s = fresh(id)
		for y: float in [330.0, 370.0, 410.0, 450.0]: place(s, 0, Vector2(1000, y))
		e = place(s, 0, Vector2(1050, 400))
		decide(s, e)
		check((String(e.get("ai_goal", "")) == "encircle") == (id == "impossible"), "%s: steering %s (%s)" % [id, "encircles" if id == "impossible" else "does not encircle", e.get("ai_goal", "")])
	# A close chaser goes straight in.
	s = fresh("impossible")
	for y: float in [330.0, 370.0, 410.0]: place(s, 0, Vector2(800, y))
	e = place(s, 0, Vector2(780, 400))
	decide(s, e)
	check(String(e.get("ai_goal", "")) == "chase", "inside 230 px it just chases (%s)" % e.get("ai_goal", ""))

func dodge() -> void:
	var s := fresh("impossible")
	var e := place(s, 0, Vector2(640, 200))
	s.bullets.append({"pos": Vector2(640, 330), "velocity": Vector2(0, -400), "radius": 4.0})
	var away := AI.dodge(s, e)
	check(away.length() > 0.1 and absf(away.normalized().y) < 0.2, "a shot coming straight in: step to the side (%s)" % away)
	s.bullets[0].velocity = Vector2(0, 400)
	check(AI.dodge(s, e) == Vector2.ZERO, "a shot going away: nothing")
	s.bullets[0].velocity = Vector2(0, -60)
	check(AI.dodge(s, e) == Vector2.ZERO, "a shot that arrives after 0.6 s: not yet")
	s.bullets[0].pos = Vector2(760, 330)
	s.bullets[0].velocity = Vector2(0, -400)
	check(AI.dodge(s, e) == Vector2.ZERO, "a shot that passes wide: nothing")
	# Through steer: most decisions move off the line; on 어려움 none is marked.
	for id: String in ["impossible", "hard"]:
		s = fresh(id)
		e = place(s, 0, Vector2(640, 200))
		var sideways := 0
		var marked := 0
		for i in 60:
			s.bullets.clear()
			s.bullets.append({"pos": Vector2(640, 330), "velocity": Vector2(0, -400), "radius": 4.0})
			var v := decide(s, e)
			if absf(v.normalized().x) > 0.5: sideways += 1
			if String(e.get("ai_goal", "")) == "dodge": marked += 1
		# Expected about 46 of 60 on 불가능 and 16 on 어려움 (the softmax over the scored headings).
		if id == "impossible": check(marked == 60 and sideways >= 32, "불가능: it sidesteps the shot (%d of 60)" % sideways)
		else: check(marked == 0 and sideways <= 28, "어려움: it does not (%d of 60, %d marked)" % [sideways, marked])

func pincer() -> void:
	for id: String in ["impossible", "hard"]:
		var s := fresh(id)
		var a := place(s, 4, Vector2(300, 400))
		var b := place(s, 4, Vector2(980, 400))
		var near := place(s, 4, Vector2(330, 250))
		for e: Dictionary in [a, b, near]: e.attack = 1.0; e.warning = 0.0; e.dash = 0.0; e.dash_left = 0
		a.attack = 0.5
		Special.step(s, a, 0.016)
		check(float(a.warning) > 0.0, "%s: the first 돌진 starts its warning" % id)
		if id == "impossible":
			check(is_equal_approx(float(b.warning), 0.85) and Vector2(b.aim) == s.player, "불가능: the one across the ship warns with it")
			check(float(near.warning) == 0.0, "불가능: the one on the same side does not")
		else:
			check(float(b.warning) == 0.0 and float(near.warning) == 0.0, "어려움: no 협공")
	# Not a 돌진 that is far from ready.
	var s := fresh("impossible")
	var c := place(s, 4, Vector2(300, 400))
	var d := place(s, 4, Vector2(980, 400))
	c.attack = 0.5; c.dash_left = 0; d.attack = 2.0; d.warning = 0.0; d.dash_left = 0
	Special.step(s, c, 0.016)
	check(float(d.warning) == 0.0, "a 돌진 whose charge is not due soon is left alone")

## A plain bot: it runs from the nearest meteors and shots towards the middle, aims at the nearest meteor and always fires, picks the
## first card. How long it lives with 150 health (capped at 120 s).
func survive(id: String, seed: int) -> float:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, seed)
	s.difficulty_id = id
	s.apply_ship("orion")
	s.treasure_next = INF
	s.max_hp = 150.0; s.hp = 150.0
	var dt := 1.0 / 30.0
	var t := 0.0
	while t < 120.0 and not s.over:
		if not s.cards.is_empty(): s.choose_card(0)
		var push := (Vector2(640, 400) - s.player) / 300.0
		var aim := s.player + Vector2.RIGHT
		var best := INF
		for e: Dictionary in s.enemies:
			if e.hp <= 0: continue
			var gap: Vector2 = s.player - Vector2(e.pos)
			var d := gap.length()
			if d < best: best = d; aim = e.pos
			if d < 260.0 and d > 0.1: push += gap / d * (1.0 - d / 260.0) * 2.0
		for b: Dictionary in s.hostile:
			var gap: Vector2 = s.player - Vector2(b.pos)
			var d := gap.length()
			if d < 140.0 and d > 0.1: push += gap / d * (1.0 - d / 140.0) * 1.5
		s.advance_frame(dt, push.limit_length(1.0), aim, true)
		t += dt
	return t

func bot() -> void:
	var hard := 0.0
	var hell := 0.0
	for seed in [11, 12, 13]:
		hard += survive("hard", seed)
		hell += survive("impossible", seed)
	# For the record only (the steering draws its own random numbers, so single runs vary): 불가능 without the new tactics.
	AI.tactics_allowed = false
	var plain := 0.0
	for seed in [11, 12, 13]: plain += survive("impossible", seed)
	AI.tactics_allowed = true
	print("bot survival (3 runs, 150 hp): 어려움 %.1f s, 불가능 %.1f s, 불가능 without tactics %.1f s" % [hard / 3.0, hell / 3.0, plain / 3.0])
	check(hell < hard, "the bot lives shorter on 불가능 (%.1f s) than on 어려움 (%.1f s)" % [hell / 3.0, hard / 3.0])
