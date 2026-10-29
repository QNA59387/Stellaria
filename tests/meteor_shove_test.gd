extends SceneTree
## Meteors shoving meteors (2026-10-29): a charging 돌진 throws aside the meteors in its way, a 차원 이동 landing blasts its
## neighbours away, a thrown meteor hitting the edge bounces back and loses 30% of its maximum health (tag "wall"), once per push.
const State = preload("res://scripts/core/run_state.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")
const Shove = preload("res://scripts/combat/meteor_shove.gd")
var checks := 0
var failures := 0
func check(ok: bool, m: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(m)
func _initialize() -> void: call_deferred("run")
func fresh() -> RefCounted:
	var s := State.new(); s.setup(root.get_node("App").source_catalog, 77); s.spawning = false; s.invincible = 1e9; s.tutorial_safe = true
	return s
func run() -> void:
	var s := fresh()
	var rock: Dictionary = s.spawn_enemy(Vector2(640, 300), 0)
	rock.velocity = Vector2.ZERO
	var n := Shove.shove(s, Vector2(600, 300), 120.0, Shove.DASH_POWER, {})
	check(n == 1 and Vector2(rock.velocity).x > 200.0 and float(rock.shoved_until) > float(s.elapsed), "a shove throws a nearby meteor away and marks it")
	# Into the wall: the 30% and a bounce, once.
	s = fresh()
	rock = s.spawn_enemy(Vector2(640, 300), 0)
	rock.entered = true
	var hp0: float = rock.max_hp
	rock.pos = Vector2(s.play_rect().end.x + 5.0, 300.0); rock.velocity = Vector2(500, 0)
	Shove.mark(s, rock)
	var tags: Array = []
	s.damaged.connect(func(_a: Vector2, _amt: float, tag: String, _id: int, _l: bool) -> void: tags.append(tag))
	s._contain_enemies()
	check(absf(float(rock.hp) - hp0 * 0.7) < 1.0 and Vector2(rock.velocity).x < 0.0, "a thrown meteor hitting the edge loses 30%% and bounces (%.0f / %.0f)" % [float(rock.hp), hp0])
	check(tags.has("wall"), "its number is the dark grey wall tag")
	rock.pos = Vector2(s.play_rect().end.x + 5.0, 300.0); rock.velocity = Vector2(500, 0)
	s._contain_enemies()
	check(absf(float(rock.hp) - hp0 * 0.7) < 1.0, "only once per push")
	# An unshoved meteor drifting into the edge takes nothing.
	s = fresh()
	rock = s.spawn_enemy(Vector2(640, 300), 0); rock.entered = true
	hp0 = rock.hp
	rock.pos = Vector2(s.play_rect().end.x + 5.0, 300.0); rock.velocity = Vector2(500, 0)
	s._contain_enemies()
	check(is_equal_approx(float(rock.hp), hp0), "a meteor that was not shoved takes no wall damage")
	# A charge ploughs through: run a 돌진 dash past a neighbour.
	s = fresh()
	var ram: Dictionary = s.spawn_enemy(Vector2(400, 300), 4)
	var mate: Dictionary = s.spawn_enemy(Vector2(470, 330), 0)
	mate.velocity = Vector2.ZERO
	ram.dash = 0.3; ram.velocity = Vector2(900, 0)
	Special.step(s, ram, 1.0 / 60.0)
	check(float(mate.get("shoved_until", -1.0)) > float(s.elapsed) and Vector2(mate.velocity).length() > 100.0, "a charging 돌진 throws a meteor in its way aside")
	print("METEOR_SHOVE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
