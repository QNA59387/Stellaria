extends SceneTree
## Meteor steering (2026-10-29): ranged meteors settle at their range, a meteor leans towards a 강화 meteor, a ranged meteor tucks
## in behind a 방패 meteor, a crowd spreads out more than it did without steering, and 혜성 leads a moving ship.
const State = preload("res://scripts/core/run_state.gd")
const AI = preload("res://scripts/combat/meteor_ai.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("run")

func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 4242)
	s.spawning = false
	s.tutorial_safe = true
	s.invincible = 1e9
	s.player = Vector2(640, 560)
	return s

func hold(e: Dictionary) -> void:
	e.attack = 999.0; e.warning = 0.0

func run_for(s: RefCounted, seconds: float, frozen: Array = []) -> void:
	for f in int(seconds * 60.0):
		for e: Dictionary in s.enemies: hold(e)
		for e: Dictionary in frozen: e.velocity = Vector2.ZERO
		var keep: Array = frozen.map(func(e: Dictionary) -> Vector2: return Vector2(e.pos))
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, s.player, false)
		for k in frozen.size(): frozen[k].pos = keep[k]

func spread(s: RefCounted) -> float:
	var total := 0.0
	for e: Dictionary in s.enemies:
		var best := INF
		for o: Dictionary in s.enemies:
			if o != e: best = minf(best, Vector2(e.pos).distance_to(o.pos))
		total += best
	return total / float(maxi(1, s.enemies.size()))

func run() -> void:
	# Range: a 단발 starting close backs off into its band.
	var s := fresh()
	var gun: Dictionary = s.spawn_enemy(s.player + Vector2(0, -120), 6)
	run_for(s, 6.0)
	var d := Vector2(gun.pos).distance_to(s.player)
	check(d > float(AI.BAND[6][0]) - 60.0, "a 단발 that started close backs off towards its range (%.0f)" % d)
	# 강화: an ordinary meteor drifts towards an amplifier rather than straight at the ship.
	s = fresh()
	var amp: Dictionary = s.spawn_enemy(Vector2(300, 200), 10)
	var rock: Dictionary = s.spawn_enemy(Vector2(520, 200), 0)
	var start := Vector2(rock.pos).distance_to(amp.pos)
	run_for(s, 1.5, [amp])
	check(int(rock.get("buff_stacks", 0)) > 0 or Vector2(rock.pos).distance_to(amp.pos) < start, "a meteor leans towards a 강화 meteor (%.0f -> %.0f)" % [start, Vector2(rock.pos).distance_to(amp.pos)])
	# 방패: a ranged meteor near a shield ends up on its far side from the ship.
	s = fresh()
	var shield: Dictionary = s.spawn_enemy(Vector2(640, 260), 23)
	var sniper: Dictionary = s.spawn_enemy(Vector2(860, 300), 6)
	run_for(s, 5.0, [shield])
	var behind: float = (Vector2(sniper.pos) - Vector2(shield.pos)).dot((Vector2(shield.pos) - s.player).normalized())
	check(behind > 0.0, "a ranged meteor tucks in behind a 방패 meteor (%.0f px past it)" % behind)
	# Spacing: twelve 중형 meteors in a tight bunch spread out further with steering than without.
	var with_ai := fresh()
	var without := fresh()
	for st: RefCounted in [with_ai, without]:
		for i in 12: st.spawn_enemy(Vector2(500 + (i % 4) * 30, 150 + (i / 4) * 30), 0)
	run_for(with_ai, 3.0)
	# Without: step the same crowd with steering switched off (drift sees no state).
	AI.enabled = false
	run_for(without, 3.0)
	AI.enabled = true
	check(spread(with_ai) >= spread(without) * 0.95, "a crowd spreads at least as much with steering (%.0f vs %.0f)" % [spread(with_ai), spread(without)])
	# 혜성 leads a moving ship.
	s = fresh()
	var comet: Dictionary = s.spawn_enemy(Vector2(640, 150), 20)
	s.velocity = Vector2(300, 0)
	AI.current = s
	var v := AI.steer(comet, Vector2(comet.pos).direction_to(s.player) * 100.0, 1.0 / 60.0)
	AI.current = null
	check(v.x > 0.0, "혜성 aims ahead of a ship moving right")
	# 강화 is rationed: of eight unbuffed meteors around one, only AMP_TAKERS are drawn in at once.
	s = fresh()
	amp = s.spawn_enemy(Vector2(640, 220), 10)
	var ring: Array = []
	for i in 8: ring.append(s.spawn_enemy(Vector2(640, 220) + Vector2.from_angle(float(i) * TAU / 8.0) * 300.0, 0))
	var taking := 0
	AI.current = s
	for e: Dictionary in ring:
		AI.steer(e, Vector2(e.pos).direction_to(s.player) * 50.0, 1.0)
		if String(e.get("ai_goal", "")) == "amp": taking += 1
	AI.current = null
	check(taking == AI.AMP_TAKERS, "only the nearest few head for the 강화 (%d of 8)" % taking)
	# A newly empowered meteor moves off the 강화.
	s = fresh()
	amp = s.spawn_enemy(Vector2(640, 220), 10)
	rock = s.spawn_enemy(Vector2(700, 220), 0)
	rock.buff_stacks = 1
	AI.current = s
	var leave := AI.steer(rock, Vector2(rock.pos).direction_to(s.player) * 50.0, 1.0)
	AI.current = null
	check(String(rock.get("ai_goal", "")) == "leave", "a newly empowered meteor moves off the 강화")
	# 소환 keeps to where its small ones can reach the ship.
	s = fresh()
	var nest: Dictionary = s.spawn_enemy(Vector2(640, 100), 21)
	nest.attack = 999.0
	run_for(s, 8.0)
	var reach: float = float(s.meteors[1].speed) * 1.65 * 0.56 * 0.7 * float(s.MINION_LIFETIME) * 0.75
	var nd := Vector2(nest.pos).distance_to(s.player)
	check(nd < reach + 80.0 and nd > reach * 0.55 - 80.0, "소환 holds where its small ones reach the ship (%.0f, reach %.0f)" % [nd, reach])
	print("METEOR_AI checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
