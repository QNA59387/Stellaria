extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,8102026)
	s.spawning = false; s.shield = 0; s.shield_lock = 10
	s.player = Vector2(1100,650)
	return s
func tick(s: RefCounted, dt: float) -> void:
	s.tick(dt,Vector2.ZERO,s.player,false)
func stationary(e: Dictionary) -> void:
	e.speed = 0; e.velocity = Vector2.ZERO
func verify() -> void:
	var s = fresh()
	for i in 18: stationary(s.spawn_enemy(Vector2(200+i*20,200),0))
	s.queue_temporal_summon(Vector2(600,300)); s.queue_temporal_summon(Vector2(800,300))
	s.spawning = true
	tick(s,0.4)
	check(s.enemies.size() <= 20 and s.temporal_summons.size() == 2,"normal spawn keeps to twenty beside two reservations")
	tick(s,0.4)
	check(s.enemies.size()-s.minion_count() <= 20 and s.minion_count() == 2 and s.temporal_summons.is_empty(),"two reserved summons finish beside at most twenty ordinary meteors")
	var count := 0
	for e: Dictionary in s.enemies:
		if int(e.kind) == 19: count += 1
	check(count == 2,"both accepted temporal hits retain their summons")
	s = fresh()
	var hatcher: Dictionary = s.spawn_enemy(Vector2(400,200),21)
	for i in 17: s.spawn_enemy(Vector2(200+i*20,200),0)
	s.queue_temporal_summon(Vector2(600,300)); s.queue_temporal_summon(Vector2(800,300))
	Special.hatch(s,hatcher,[-0.5,0.0,0.5])
	check(s.enemies.size() == 21 and s.minion_count() == 3 and s.temporal_summons.size() == 2,"three hatchlings appear beside eighteen ordinary meteors and leave reservations alone")
	s = fresh()
	var splitter: Dictionary = s.spawn_enemy(Vector2(400,200),3)
	for i in 17: stationary(s.spawn_enemy(Vector2(200+i*20,200),0))
	s.queue_temporal_summon(Vector2(600,300)); s.queue_temporal_summon(Vector2(800,300))
	splitter.hp = 0; tick(s,0.01)
	check(s.enemies.size() == 17 and s.temporal_summons.size() == 2,"a dead split meteor adds no children (split removed 2026-10-15)")
	s = fresh()
	var body: Dictionary = s.spawn_enemy(Vector2(220,300),0)
	var orbit: Dictionary = s.spawn_enemy(Vector2(500,300),23)
	stationary(body); stationary(orbit); body.hp = 100; orbit.hp = 100
	var satellites: Array = orbit.satellites.duplicate()
	s.fire_bullet(Vector2(100,300),Vector2.RIGHT,10)
	s.bullets[0].velocity = Vector2(1000,0)
	tick(s,0.5)
	check(is_equal_approx(body.hp,100*State.difficulty(0.5,0.18)/0.8-10),"near body is hit before a farther satellite after source HP growth")
	check(orbit.satellites == satellites,"far satellite does not steal a stopped bullet")
	s = fresh()
	orbit = s.spawn_enemy(Vector2(500,300),23)
	stationary(orbit); orbit.hp = 100
	satellites = orbit.satellites.duplicate()
	s.fire_bullet(Vector2(350,300),Vector2.RIGHT,10)
	s.bullets[0].velocity = Vector2(6000,0)
	tick(s,0.05)
	# User rule (2026-10-14): the plates cover 100 degrees each, so a shot from outside meets a
	# plate (or a 20-degree gap) before the core; whichever it meets first takes it, never both.
	var plate_took: bool = orbit.satellites != satellites
	var core_took: bool = is_equal_approx(orbit.hp,100*State.difficulty(0.05,0.18)/0.8-10)
	check(plate_took != core_took,"orbit core and shield plates compete by contact distance after source HP growth")
	s = fresh()
	body = s.spawn_enemy(Vector2(300,200),0); stationary(body)
	body.hp = 100; body.burn = 10; body.burn_time = 1
	body.ally_shields = [{"life":0.01,"active":true}]
	tick(s,0.1)
	check(is_equal_approx(body.hp,100*State.difficulty(0.1,0.18)/0.8-1),"expired ally shield cannot absorb this frame's burn after source HP growth")
	s = fresh()
	var laser: Dictionary = s.spawn_enemy(Vector2(300,200),9)
	stationary(laser); laser.screen_time = 3; laser.attack = 0.84
	Special.step_laser(s,laser,0.01,0.01)
	check(laser.warning > 0,"laser warning starts at original 0.85 second threshold")
	laser.warning = 0.5; laser.laser = 0; laser.velocity = Vector2(100,0)
	var expected := laser.duplicate(true)
	Special.drift(expected,Vector2.ZERO,0.1)
	Special.step_laser(s,laser,0.1,0.1)
	check(laser.pos.is_equal_approx(expected.pos),"laser warning performs exactly one source drift")
	s = fresh()
	var rush: Dictionary = s.spawn_enemy(Vector2(100,300),26)
	rush.pos = Vector2(100,300); rush.velocity = Vector2(4200,0); rush.rush_stage = "dash"; rush.dash = 1
	s.player = Vector2(640,300); s.hp = 1000; s.max_hp = 1000
	Special.step_rush(s,rush,0.4)
	check(s.hp <= 0.0 or s.dying,"rush crossing player and exiting screen still hits, and now kills through anything")
	check(rush.rush_stage == "chase","rush transitions to chase after crossing")
	s = fresh()
	s.hp = 1; s.stats.regen = 100; s.player_burn_ticks = 1; s.player_burn_timer = 0
	s.spawning = true; var end_position: Vector2 = s.player
	s.tick(0.1,Vector2.LEFT,s.player,true)
	check(s.dying and not s.over and s.hp == 0,"fatal burn cannot regenerate during the death sequence")
	check(s.shots_fired == 0 and s.player == end_position,"fatal frame cannot fire or move")
	s.finish()
	var frozen_time: float = s.elapsed
	tick(s,1)
	check(s.elapsed == frozen_time,"subsequent ticks leave ended run frozen")
	s = fresh()
	var prism: Dictionary = s.spawn_enemy(Vector2(400,300),17)
	var events: Array[String] = []
	s.event.connect(func(kind: String) -> void: events.append(kind))
	Special.emit_prism(s,prism)
	check(events.count("wave") == 1,"one prism cast emits one sound event, not three")
	for kind: int in State.IMPLEMENTED_KINDS:
		s = fresh()
		var enemy: Dictionary = s.spawn_enemy(Vector2(300,200),kind)
		check(not s.discovered.has(kind),"spawning does not unlock codex %d" % kind)
		Effects.damage(s,enemy,float(enemy.hp)+1)
		tick(s,0)
		check(s.discovered.has(kind),"actual player damage unlocks codex %d" % kind)
	s = fresh()
	var explosive: Dictionary = s.spawn_enemy(Vector2(300,200),12)
	Special.explode(s,explosive); tick(s,0)
	check(not s.discovered.has(12),"self-detonation is not a direct kill")
	# P2-04 R1: the source heals leech before the kill explosion (engine.py 1333, 1352), so the
	# fixture uses the reachable maximum (leech 3, +6 HP) instead of 20; 1 + 6 < 28 stays fatal.
	s = fresh(); s.hp = 1; s.stats.leech = 3
	explosive = s.spawn_enemy(s.player,12)
	Effects.damage(s,explosive,float(explosive.hp)+1); tick(s,0)
	check(s.dying and not s.over and s.hp == 0,"leech cannot revive after a fatal on-death explosion")
	s = fresh()
	var sniper: Dictionary = s.spawn_enemy(Vector2(300,200),22)
	sniper.warning = 0.5; sniper.velocity = Vector2(100,0)
	expected = sniper.duplicate(true)
	Special.drift(expected,Vector2.ZERO,0.1)
	Special.step_sniper(s,sniper,0.1,0.1)
	check(sniper.pos.is_equal_approx(expected.pos),"sniper warning uses one original drift per tick")
	print("SPECIAL_INTEGRATION checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
