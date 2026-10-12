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
	check(e.attack == 5.625 and e.hatch_count == 0,"source hatch timer and count")
	check(e.hp > 0 and e.radius >= 25.6 and e.radius <= 38.4,"catalog stats and size variation")
	e.speed = 0
	Special.step(s,e,5.0)
	check(e.hatch_count == 0 and is_equal_approx(e.attack,0.625),"no early hatch")
	var origin: Vector2 = e.pos
	Special.step(s,e,0.625)
	check(e.hatch_count == 1 and e.attack == 5.625,"first hatch and cooldown reset")
	var children: Array = s.enemies.filter(func(child): return child.get("hatchling",false))
	check(children.size() == 3 and children.all(func(child): return int(child.kind) == 1),"three small hatchlings")
	check(children[0].pos.x < origin.x and children[1].pos.x == origin.x and children[2].pos.x > origin.x,"source hatch offsets")
	for cycle in 2: Special.step(s,e,5.625)
	check(e.hatch_count == 3 and s.enemies.filter(func(child): return child.get("hatchling",false)).size() == 9,"three batches cap at nine hatchlings")
	Special.step(s,e,20)
	check(e.hatch_count == 3 and s.enemies.size() == 10,"no hatch after cap")
	s = fresh(); e = s.spawn_enemy(Vector2(260,220),21); e.speed = 0
	for i in 18: s.spawn_enemy(Vector2(900+i,600),0)
	Special.step(s,e,5.625)
	check(e.hatch_count == 1 and s.enemies.size() == 22,"hatchlings are outside the ordinary cap (user rule 2026-10-12)")
	s = fresh(); e = s.spawn_enemy(Vector2(250,220),21); e.hp = 0
	s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(s.gems.size() == 1 and s.gems[0].value == 12,"early kill doubles parent XP")
	check(s.enemies.filter(func(child): return child.get("hatchling",false)).size() == 2,"death creates two hatchlings")
	check(s.discovered.has(21) and s.kills == 1,"direct parent kill unlocks codex")
	s = fresh(); e = s.spawn_enemy(Vector2(250,220),21); e.speed = 0
	Special.step(s,e,5.625); e.hp = 0; s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(s.gems[0].value == 6,"post-hatch kill has normal XP")
	check(s.enemies.filter(func(child): return child.get("hatchling",false)).size() == 5,"death children add to living hatchlings")
	s = fresh(); s.elapsed = 74.9
	var early_kinds: Dictionary = {}
	for i in 1000: early_kinds[int(EnemyCombat.roll_kind(s))] = true
	check(not early_kinds.has(21),"natural pool excludes parent before 75 seconds")
	s.elapsed = 75
	var late_kinds: Dictionary = {}
	for i in 2000: late_kinds[int(EnemyCombat.roll_kind(s))] = true
	check(late_kinds.has(21),"natural pool includes parent from 75 seconds")
	s = fresh(); e = s.spawn_enemy(Vector2(200,200),21); e.speed = 100
	var before: Vector2 = e.pos
	Special.step(s,e,0.1)
	check(e.pos.distance_to(before) > 0 and e.velocity.length() < 70,"parent uses source 70-percent drift")
	s.stats.slow = 0.5; e.attack = 5.625; e.speed = 0
	s.tick(0.2,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(e.attack,5.525),"global slow scales hatch clock once")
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
