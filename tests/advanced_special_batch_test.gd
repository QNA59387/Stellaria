extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")
const EnemyCombat = preload("res://scripts/combat/enemy_combat.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh(seed: int = 15172326) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,seed)
	s.spawning = false; s.shield = 0; s.shield_lock = 10
	return s
func kinds_seen(s: RefCounted, count: int) -> Dictionary:
	var result := {}
	for i in count: result[int(EnemyCombat.roll_kind(s))] = true
	return result
func verify() -> void:
	var s = fresh()
	var lens: Dictionary = s.spawn_enemy(Vector2(400,300),15)
	check(Special.CONTACT_DAMAGE[15] == 18 and Special.COLORS[15] == Color("5ae597"),"gravity lens source contact and color")
	var lens_base: float = float(s.meteors[15].hp)*float(lens.radius)/float(s.meteors[15].radius)*s.difficulty(0,0.18)*0.271*0.8*1.25
	check(is_equal_approx(lens.hp,lens_base),"gravity lens receives source 1.25 health multiplier")
	s.bullets.append({"pos":Vector2(250,300),"velocity":Vector2.UP*300,"damage":10.0,"radius":4.0,"target_id":0,"launch_angle":-PI/2})
	Special.step_support(s,0.1)
	check(s.bullets[0].velocity.x > 0 and int(s.bullets[0].target_id) == int(lens.id),"clear gravity lane bends and captures player bullet")
	check(is_equal_approx(lens.lens_sound_timer,1.25),"gravity sound uses source cooldown")
	var blocker: Dictionary = s.spawn_enemy(Vector2(325,300),0)
	s.bullets[0].pos = Vector2(250,300); s.bullets[0].velocity = Vector2.UP*300; s.bullets[0].target_id = 0
	Special.step_support(s,0.1)
	check(int(s.bullets[0].target_id) == 0 and s.bullets[0].velocity.x > 0,"body-blocked gravity lane applies force without capture")

	s = fresh(); var prism: Dictionary = s.spawn_enemy(Vector2(400,300),17)
	check(Special.CONTACT_DAMAGE[17] == 18 and Special.COLORS[17] == Color("b373ff"),"prism source contact and color")
	prism.speed = 0; prism.screen_time = 3; prism.attack = 0
	Special.step(s,prism,0.01,0.01)
	check(s.prism_waves.size() == 6 and prism.attack == 10,"the first prism attack is one hexagon of six edges, ten-second cycle (2026-10-22)")
	var tiers := [0,0,0]
	for edge: Dictionary in s.prism_waves: tiers[int(edge.tier)] += 1
	check(tiers == [6,0,0],"one ring first; two on the second attack, three from the third")
	var edge: Dictionary = s.prism_waves[0]
	var old_radius: float = edge.radius; var old_a: Vector2 = edge.a
	Special.step_prisms(s,1.0)
	check(is_equal_approx(edge.radius,old_radius+19.5*2.6*exp(-0.35)) and edge.a != old_a,"prism edge expands, fast at first and slowing, and rotates")
	var middle: Vector2 = (edge.a+edge.b)*0.5; s.player = middle; s.invincible = 0; s.hp = 100
	Special.step_prisms(s,0.01)
	check(s.hp < 100,"prism edge damages touching player")
	var bullet := {"pos":edge.a,"velocity":Vector2.ZERO,"damage":999.0,"radius":4.0}
	check(Special.intercept_prism(s,bullet,edge.a) and edge.hp == 0,"prism edge is a one-hit projectile wall")
	Special.step_prisms(s,0.01)
	check(not s.prism_waves.has(edge),"destroyed prism edge is removed")
	prism.hp = 0; Special.step_prisms(s,0.01)
	check(s.prism_waves.is_empty(),"prism edges disappear with owner")

	s = fresh(); var orbit: Dictionary = s.spawn_enemy(Vector2(400,300),23)
	check(Special.CONTACT_DAMAGE[23] == 20 and Special.COLORS[23] == Color("479fff"),"orbit source contact and color")
	check(orbit.satellites.size() == 3 and orbit.satellites[0] > 0,"orbit initializes three scaled satellites")
	var satellite := Special.satellite_position(orbit,0)
	check(is_equal_approx(Vector2(satellite.x,satellite.y).distance_to(orbit.pos),orbit.radius+18),"satellite uses source orbit radius")
	bullet = {"pos":Vector2(satellite.x,satellite.y),"velocity":Vector2.ZERO,"damage":20.0,"radius":4.0}
	s.player = Vector2(satellite.x,satellite.y)
	check(Special.player_hits_satellite(orbit,s.player),"living satellite has player contact collision")
	# User rule (2026-10-15): a plate breaks on the first shot it blocks, whatever the damage, and never returns.
	bullet.damage = 1.0
	check(Special.intercept_satellite(s,bullet,bullet.pos) and orbit.satellites[0] == 0.0,"satellite breaks on the first blocked projectile")
	check(not Special.player_hits_satellite(orbit,s.player),"a broken plate no longer touches the player")
	# User rule (2026-10-14): each plate covers 100 degrees of the orbit; the 20-degree gaps between
	# plates let shots through.
	var plate_mid: Vector2 = Vector2(satellite.x,satellite.y)-orbit.pos
	var inside_edge: Vector2 = orbit.pos+plate_mid.rotated(deg_to_rad(45.0))
	var in_gap: Vector2 = orbit.pos+plate_mid.rotated(deg_to_rad(60.0))
	var any_plate := func(point: Vector2) -> bool: return range(3).any(func(i: int) -> bool: return Special.in_plate(orbit,i,point,0.0))
	check(Special.in_plate(orbit,0,inside_edge,0.0) and not any_plate.call(in_gap),"plates cover 100 degrees and leave gaps")
	var target: Dictionary = s.spawn_enemy(Vector2(480,300),0); target.hp = 100; target.max_hp = 100; orbit.support_timer = 0.1
	Special.step_support(s,0.1)
	check(target.ally_shields.size() == 1 and is_equal_approx(target.ally_shields[0].life,4),"orbit grants nearby ally one-hit four-second shield")
	var hp_before: float = target.hp; var damage_before: float = s.total_damage
	Effects.damage(s,target,999)
	check(target.hp == hp_before and target.ally_shields.is_empty(),"orbit shield absorbs exactly one attack")
	check(is_equal_approx(s.total_damage,damage_before+999),"shield absorption contributes to damage statistic")
	Effects.damage(s,target,10)
	check(is_equal_approx(target.hp,hp_before-10),"damage passes after orbit shield breaks")
	target.ally_shields = [{"life":0.05,"active":true}]; Special.step_support(s,0.1)
	check(target.ally_shields.is_empty(),"orbit shield expires after four-second lifetime")

	s = fresh(); var rush: Dictionary = s.spawn_enemy(Vector2.INF,26)
	check(Special.CONTACT_DAMAGE[26] == 75 and Special.COLORS[26] == Color("ff3c3c"),"rush source contact and color")
	check(rush.rush_stage == "approach" and not Rect2(-rush.radius,-rush.radius,1280+rush.radius*2,720+rush.radius*2).has_point(rush.pos),"rush prepares offscreen approach")
	rush.pos = rush.rush_entry-rush.velocity.normalized()*10
	Special.step(s,rush,0.01,0.01)
	check(rush.rush_stage == "warning" and is_equal_approx(rush.warning,Special.RUSH_WARNING),"rush reaches entry and locks warning")
	var locked: Vector2 = rush.aim; s.player += Vector2(100,100)
	Special.step(s,rush,Special.RUSH_WARNING+0.01,Special.RUSH_WARNING+0.01)
	check(rush.rush_stage == "dash" and rush.aim == locked and rush.dash == 1,"rush warning keeps one locked target then dashes")
	rush.pos = Vector2(1500,360); Special.step(s,rush,0.01,0.01)
	check(rush.rush_stage == "chase" and is_equal_approx(rush.rush_timer,Special.RUSH_COOLDOWN),"rush switches to five-second chase after leaving screen")
	Special.step(s,rush,Special.RUSH_COOLDOWN+0.01,Special.RUSH_COOLDOWN+0.01)
	check(rush.rush_stage == "exit","rush exits after chase cooldown")
	rush.pos = Vector2(1600,900); Special.step(s,rush,0.01,0.01)
	check(rush.rush_stage == "approach","rush repeats independent cycle after exit")

	s = fresh(); s.elapsed = 89.9
	check(not kinds_seen(s,5000).has(15),"natural pool excludes gravity lens before 90 seconds")
	s.elapsed = 90; check(kinds_seen(s,8000).has(15),"natural pool includes gravity lens from 90 seconds")
	s.elapsed = 104.9; check(not kinds_seen(s,5000).has(23),"natural pool excludes orbit before 105 seconds")
	s.elapsed = 105; check(kinds_seen(s,8000).has(23),"natural pool includes orbit from 105 seconds")
	s.elapsed = 114.9; check(not kinds_seen(s,5000).has(17),"natural pool excludes prism before 115 seconds")
	s.elapsed = 160; check(kinds_seen(s,8000).has(17),"natural pool includes prism from 160 seconds")
	s.spawn_enemy(Vector2(100,100),17); s.spawn_enemy(Vector2(200,100),17)
	check(not kinds_seen(s,12000).has(17),"natural pool caps living prisms at two")
	check(not kinds_seen(s,12000).has(26),"rush remains outside normal spawn pool")
	for kind in [15,17,23,26]:
		check(kind in State.IMPLEMENTED_KINDS,"implemented registry contains %d" % kind)
	print("ADVANCED_SPECIAL_BATCH: ","PASS" if failures == 0 else "FAIL"," (",checks," checks, ",failures," failures)")
	quit(0 if failures == 0 else 1)
