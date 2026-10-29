extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")
const EnemyCombat = preload("res://scripts/combat/enemy_combat.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,21075)
	s.spawning = false
	return s
func verify() -> void:
	var s = fresh()
	var e: Dictionary = s.spawn_enemy(Vector2(300,240),21)
	# User rule (2026-10-14): five small meteors circle the parent; one drops every two seconds.
	check(e.attack == Special.HATCH_INTERVAL and Special.HATCH_INTERVAL == 2.0 and Special.HATCH_TOTAL == 5 and e.hatch_count == 0,"hatch timer and count")
	check(e.hp > 0 and e.radius >= 17.6 and e.radius <= 26.4,"catalog stats and size variation (radius 22 since 2026-10-15)")
	e.speed = 0
	Special.step(s,e,1.5)
	check(e.hatch_count == 0 and is_equal_approx(e.attack,0.5),"no early hatch")
	var expected: Vector2 = Special.hatch_orbit_position(e,0)
	Special.step(s,e,0.5)
	check(e.hatch_count == 1 and e.attack == Special.HATCH_INTERVAL,"first drop and cooldown reset")
	var children: Array = s.enemies.filter(func(child): return child.get("hatchling",false))
	check(children.size() == 1 and int(children[0].kind) == 1,"one small hatchling per drop")
	check(children[0].pos.distance_to(expected) < 40.0 and children[0].pos.distance_to(e.pos) > float(e.radius),"dropped from its place on the orbit")
	for cycle in 4: Special.step(s,e,Special.HATCH_INTERVAL)
	check(e.hatch_count == 5 and s.enemies.filter(func(child): return child.get("hatchling",false)).size() == 5,"five drops in all")
	Special.step(s,e,0.3)
	check(e.hatch_count == 5 and s.enemies.size() == 6 and bool(e.get("focusing", false)),"no drop after the fifth: it focuses to take its satellites back (2026-10-29)")
	s = fresh(); e = s.spawn_enemy(Vector2(260,220),21); e.speed = 0
	for i in 18: s.spawn_enemy(Vector2(900+i,600),0)
	Special.step(s,e,Special.HATCH_INTERVAL)
	check(e.hatch_count == 1 and s.enemies.size() == 20,"hatchlings are outside the ordinary cap (user rule 2026-10-12)")
	s = fresh(); e = s.spawn_enemy(Vector2(250,220),21); e.hp = 0
	s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(s.gems.size() == 1 and is_equal_approx(float(s.gems[0].value), 12.0 * s.ORDINARY_XP_BONUS),"early kill doubles parent XP (12 x the ordinary XP bonus)")
	check(s.enemies.filter(func(child): return child.get("hatchling",false)).size() == 2,"death creates two hatchlings")
	check(s.discovered.has(21) and s.kills == 1,"direct parent kill unlocks codex")
	s = fresh(); e = s.spawn_enemy(Vector2(250,220),21); e.speed = 0
	Special.step(s,e,Special.HATCH_INTERVAL); e.hp = 0; s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(float(s.gems[0].value), 6.0 * s.ORDINARY_XP_BONUS),"post-hatch kill has normal XP (6 x the bonus)")
	check(s.enemies.filter(func(child): return child.get("hatchling",false)).size() == 3,"death children add to living hatchlings")
	s = fresh(); s.elapsed = 54.9
	var early_kinds: Dictionary = {}
	for i in 1000: early_kinds[int(EnemyCombat.roll_kind(s))] = true
	check(not early_kinds.has(21),"natural pool excludes parent before 55 seconds")
	s.elapsed = 75
	var late_kinds: Dictionary = {}
	for i in 2000: late_kinds[int(EnemyCombat.roll_kind(s))] = true
	check(late_kinds.has(21),"natural pool includes parent from 75 seconds")
	s = fresh(); e = s.spawn_enemy(Vector2(200,200),21); e.speed = 100
	var before: Vector2 = e.pos
	Special.step(s,e,0.1)
	check(e.pos.distance_to(before) > 0 and e.velocity.length() < 70,"parent uses source 70-percent drift")
	s.stats.slow = 0.5; e.attack = Special.HATCH_INTERVAL; e.speed = 0
	s.tick(0.2,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(e.attack,Special.HATCH_INTERVAL-0.1),"global slow scales hatch clock once")
	s.paused = true; var paused_attack: float = e.attack
	s.tick(10,Vector2.ZERO,Vector2.ZERO,false)
	check(e.attack == paused_attack,"pause freezes hatch clock")
	s.paused = false; s.cards.append(s.pool[0]); s.tick(10,Vector2.ZERO,Vector2.ZERO,false)
	check(e.attack == paused_attack,"card modal freezes hatch clock")
	s = fresh(); e = s.spawn_enemy(s.player,21); s.shield = 0; s.shield_lock = 10
	s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(s.hp,80),"source contact damage is 20")
	check(Special.COLORS[21] == Color("8be573"),"source representative color")
	print("HATCHING_ENEMY: ","PASS" if failures == 0 else "FAIL"," (",checks," checks, ",failures," failures)")
	quit(0 if failures == 0 else 1)
