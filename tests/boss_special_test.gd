extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Boss = preload("res://scripts/combat/boss_flow.gd")
const Special = preload("res://scripts/combat/boss_special.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh(kind: int = 13, phase: int = 1) -> Array:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,10112026)
	s.elapsed = 180 if kind == 13 else 320; s.spawning = false
	s.player = Vector2(1000,550); s.hp = 10000; s.max_hp = s.hp; s.shield = 0
	var e := Boss.begin(s,kind)
	e.pos = Vector2(400,250); e.speed = 0; e.screen_time = 3
	e.phase = phase; e.attack = 100; e.special_timer = INF; e.summon_timer = INF
	e.mid_barrage_timer = INF; s.invincible = 0
	return [s,e]
func verify() -> void:
	var pair := fresh(); var s: RefCounted = pair[0]; var e: Dictionary = pair[1]
	var c := Special.core(s,e); var hp: float = e.hp
	check(c.id < 0 and c.life == 8 and c.radius == 36 and e.special_lock == 8,"core identity timer and radius")
	check(is_equal_approx(c.hp,maxf(50,e.max_hp*0.035)),"mid core HP")
	check(Special.core(s,e).is_empty() and s.boss_cores.size() == 1,"no duplicate owner core")
	Effects.damage(s,e,1000); check(e.hp == hp and s.total_damage == 0,"core blocks direct damage")
	e.burn = 1000; e.burn_time = 3; Effects.advance_status(s,1)
	check(e.hp == hp,"core blocks burn")
	s.stats.storm = 100; s.stats.judgment = 1; s.special_timer = 4.99
	Effects.skills(s,0.02,e,e.pos); check(e.hp == hp,"core blocks storm and periodic judgment")
	s.player = e.pos; s._resolve_enemy_contacts()
	check(e.hp == hp,"core blocks contact recoil")
	s.player = Vector2(1000,550); c.pos = Vector2(700,500); s.stats = {"shield":0.0,"boss":100.0}
	s.fire_bullet(c.pos,Vector2.RIGHT,10)
	s.bullets[0].missile = 5; s.bullets[0].shrapnel = 5; s.bullets[0].incendiary = 5
	var core_hp: float = c.hp
	s.tick(0,Vector2.ZERO,c.pos,false)
	check(c.hp == core_hp-10 and s.bullets.is_empty(),"core hit uses raw bullet damage without boss bonus or procs")
	Special.hit_core(s,c,100000)
	check(s.boss_cores.is_empty() and is_equal_approx(e.hp,hp-e.max_hp*0.1),"core break damages boss maxHP ten percent")
	check(e.special_lock == 0 and s.kills == 0 and s.gems.is_empty(),"core break releases lock without enemy kill reward")
	Effects.damage(s,e,10,false); check(is_equal_approx(e.hp,hp-e.max_hp*0.1-10),"shield lifts after break")
	pair = fresh(14); s = pair[0]; e = pair[1]; c = Special.core(s,e)
	check(is_equal_approx(c.hp,maxf(50,e.max_hp*0.015)),"final core HP")
	Special.advance(s,7.99); check(s.boss_cores.size() == 1,"core survives before eight seconds")
	Special.advance(s,0.011)
	check(s.boss_cores.is_empty() and e.overdrive_timer == 10 and e.special_lock == 0,"expiry triggers ten-second overdrive")
	check(e.special_timer == 0.55 and e.attack == 0.45,"expiry accelerates next attacks")
	pair = fresh(13,2); s = pair[0]; e = pair[1]
	e.overdrive_timer = 10; e.mid_barrage_timer = 0
	Boss.step(s,e,0,0)
	check(s.hostile.size() == Boss.MID_BARRAGE_COUNT_OVERDRIVE and e.mid_barrage_timer == Boss.MID_BARRAGE_PERIOD_OVERDRIVE,"overdrive eight-shot barrage cadence (source: fourteen shots every 0.38 s)")
	e.overdrive_timer = 0.1; e.mid_barrage_timer = 0; s.hostile.clear()
	Boss.step(s,e,0,0.11)
	check(s.hostile.size() == Boss.MID_BARRAGE_COUNT and e.mid_barrage_timer == Boss.MID_BARRAGE_PERIOD,"overdrive ends at normal cadence")
	pair = fresh(); s = pair[0]; e = pair[1]; c = Special.core(s,e); c.pos = Vector2(900,400)
	s.stats.homing = 1; s.tick(0,Vector2.ZERO,c.pos,true)
	check(s.bullets.size() == 1 and s.bullets[0].target_id == c.id,"autofire selects core")
	s.bullets.clear(); s.fire_bullet(Vector2(800,450),Vector2.RIGHT,1,int(c.id))
	Effects.steer(s,s.bullets[0],0.1)
	check(s.bullets[0].velocity.y < 0,"player homing locates negative core ID")
	s.bullets.clear(); s.stats.drone = 1; s.drone_timer = 0
	Effects.skills(s,0,e,e.pos)
	var drone_shot: Dictionary = s.bullets[0]
	check(s.bullets.size() == 1 and drone_shot.drone and absf(angle_difference(drone_shot.velocity.angle(),drone_shot.pos.angle_to_point(c.pos))) < 0.0001,"drone prioritizes core")
	check(drone_shot.target_id == e.id,"a homing drone round follows the player's aim target (source shot)")
	s.paused = true; s.tick(20,Vector2.ZERO,s.player,false)
	check(c.life == 8,"pause freezes core expiry")
	s.paused = false; s.cards.append({"id":"fixture"})
	s.tick(20,Vector2.ZERO,s.player,false); check(c.life == 8,"card selection freezes core expiry")
	pair = fresh(13,2); s = pair[0]; e = pair[1]; Special.summon(s,e)
	check(s.boss_summons.size() == 3 and s.boss_summons[2].delay == 6.7,"phase2 queues three summons")
	var locked: Vector2 = s.boss_summons[0].pos; s.player = Vector2(850,500)
	Special.advance(s,0.7)
	check(s.enemies.size() == 2 and s.boss_summons.size() == 2,"first summon resolves independently")
	var child: Dictionary = s.enemies[1]
	check(child.pos == locked and child.speed == 0 and child.boss_summoned,"summon locked position and stationary movement")
	check(not s.has_spawn_slot(),"pattern summon does not unlock random spawning")
	check(s.boss_hazards.size() == 1 and s.boss_hazards[0].tether,"summoned child has owner tether")
	s.player = e.pos.lerp(child.pos,0.5); hp = s.hp
	Boss.advance_attacks(s,0.39); check(s.hp == hp,"tether is harmless before point4 seconds")
	Boss.advance_attacks(s,0.011); check(s.hp < hp,"tether activates")
	hp = s.hp; s.invincible = 0; Boss.advance_attacks(s,0.2)
	check(s.hp == hp,"tether cooldown blocks rapid hits")
	s.invincible = 0; Boss.advance_attacks(s,0.51); check(s.hp < hp,"tether repeats after point7 seconds")
	child.hp = 0; Boss.advance_attacks(s,0); check(s.boss_hazards.is_empty(),"child death breaks tether")
	pair = fresh(); s = pair[0]; e = pair[1]
	for i in 19: s.spawn_enemy(Vector2(50,50),0)
	Special.summon(s,e); Special.advance(s,1)
	check(s.enemies.size() == 20 and s.boss_summons.is_empty(),"pattern respects twenty-enemy cap")
	for phase in [1,2]:
		pair = fresh(13,phase); s = pair[0]; e = pair[1]
		e.special_timer = 0; Special.special(s,e,0,true)
		check(s.boss_marks.size() == phase and s.boss_hazards.size() == (9 if phase == 1 else 15),"shatter marks and radial beams phase%d" % phase)
		s.player = s.boss_marks[0].pos; hp = s.hp
		Special.advance_marks(s,0.92); check(s.hp == hp,"mark warning is harmless phase%d" % phase)
		Special.advance_marks(s,0.14); check(s.hp < hp,"mark resolves phase%d" % phase)
		hp = s.hp; s.invincible = 0; Special.advance_marks(s,0.1)
		check(s.hp == hp,"mark hits once phase%d" % phase)
	pair = fresh(); s = pair[0]; e = pair[1]; e.special_timer = 0; e.core_cycle = 1
	Special.special(s,e,0,true); var warp_at: Vector2 = s.boss_teleports[0].pos; hp = s.hp
	Special.advance(s,0.94); check(e.pos != warp_at and s.hp == hp,"warp warning")
	Special.advance(s,0.011); check(e.pos == warp_at and s.hp < hp and s.boss_teleports.is_empty(),"warp lands once and damages")
	pair = fresh(14); s = pair[0]; e = pair[1]
	e.hp = e.max_hp*0.66; Boss.step(s,e,0,0)
	check(e.phase == 2 and s.boss_hazards.size() == 1 and s.boss_hazards[0].rotating,"phase2 installs one rotating beam")
	e.hp = e.max_hp*0.33; Boss.step(s,e,0,0)
	check(e.phase == 3 and s.boss_hazards.size() == 2 and s.boss_arena_radius == 700,"phase3 replaces set with two beams and arena")
	Special.advance(s,1); check(s.boss_arena_radius == 673,"arena contracts27 per second")
	c = Special.core(s,e); Special.advance(s,1); check(s.boss_arena_radius == 673,"core pauses arena contraction")
	Special.hit_core(s,c,c.hp); Special.advance(s,100); check(s.boss_arena_radius == 285,"arena minimum")
	s.player = Vector2(1200,680); hp = s.hp; Special.constrain_player(s)
	check(is_equal_approx(s.player.distance_to(Special.CENTER),276.5) and s.hp == hp,"arena constrains player without damage")
	e.pos = Vector2(1200,680); Special.constrain_boss(s,e)
	check(is_equal_approx(e.pos.distance_to(Special.CENTER),285-e.radius-18),"arena constrains boss body")
	Boss.advance_attacks(s,4)
	check(s.boss_hazards.size() == 2,"rotating beams persist beyond ordinary beam lifetime")
	for variant in 3:
		pair = fresh(14); s = pair[0]; e = pair[1]; e.boss_pattern = variant; e.special_timer = 0
		Special.special(s,e,0,true)
		check(s.boss_hazards.size() == [7,6,10][variant],"final special laser variant%d" % variant)
	for phase in [1,3]:
		pair = fresh(14,phase); s = pair[0]; e = pair[1]; e.special_timer = 0; e.core_cycle = 1
		Special.special(s,e,0,true)
		check(s.hostile.size() == 5 and s.hostile[0].homing_timer == (1.6 if phase == 1 else 2.2),"five timed homing shots phase%d" % phase)
		var b: Dictionary = s.hostile[0]; var angle: float = b.velocity.angle(); var speed: float = b.velocity.length()
		s.player = b.pos+Vector2.UP*200; Effects.hostile_step(s,0.1)
		check(absf(wrapf(b.velocity.angle()-angle,-PI,PI)) <= 0.14001 and is_equal_approx(b.velocity.length(),speed),"bounded homing turn and preserved speed")
		b.homing_timer = 0; var direction: Vector2 = b.velocity
		s.player = Vector2(1100,680); Effects.hostile_step(s,0.1)
		check(b.velocity == direction,"homing stops after timer")
	pair = fresh(14); s = pair[0]; e = pair[1]
	for i in 240: Boss._shot(s,e,0)
	e.core_cycle = 1; e.special_timer = 0; Special.special(s,e,0,true)
	check(s.hostile.size() == 240 and not s.hostile[-1].has("homing_timer"),"full projectile pool cannot retag old bullet")
	pair = fresh(); s = pair[0]; e = pair[1]
	Special.core(s,e); Special.summon(s,e)
	s.boss_marks.append({"owner":e.id}); s.boss_teleports.append({"owner":e.id})
	e.hp = 0; Special.advance(s,0); Special.advance_marks(s,0)
	check(s.boss_cores.is_empty() and s.boss_summons.is_empty() and s.boss_marks.is_empty() and s.boss_teleports.is_empty(),"dead owner cancels all deferred specials")
	# Production cadence, all mechanics enabled, across low/high frame rates.
	pair = fresh(14); s = pair[0]; e = pair[1]
	Special.rotating(s,e,1); s.player = e.pos+Vector2.RIGHT*200
	var h: Dictionary = s.boss_hazards[0]; h.start = 0; h.speed = 0
	hp = s.hp; Boss.advance_attacks(s,1.24)
	check(s.hp == hp,"rotating warning has no damage")
	Boss.advance_attacks(s,0.011); check(s.hp < hp,"rotating activation damages")
	hp = s.hp; s.invincible = 0; Boss.advance_attacks(s,0.2)
	check(s.hp == hp,"rotating own cooldown prevents rapid hits")
	s.invincible = 0; Boss.advance_attacks(s,0.46)
	check(s.hp < hp,"rotating repeats after point65 seconds")
	e.hp = 0; Boss.advance_attacks(s,0)
	check(s.boss_hazards.is_empty(),"dead boss removes rotating beam")
	pair = fresh(); s = pair[0]; e = pair[1]
	e.pos = Vector2(600,400); c = Special.core(s,e); c.pos = Vector2(450,400); c.hp = 10
	hp = e.hp; s.stats.pierce = 1
	s.fire_bullet(Vector2(350,400),Vector2.RIGHT,10)
	s.bullets[0].velocity = Vector2(300,0)
	s.tick(1,Vector2.ZERO,s.player,false)
	check(s.boss_cores.is_empty() and s.bullets.is_empty(),"piercing bullet resolves core then boss in distance order")
	# User decision 2026-10-13: a boss does not gain health with time, so one second changes nothing.
	var expected_hp: float = hp-e.max_hp*0.1-10
	check(is_equal_approx(e.hp,expected_hp),"same bullet damages newly unshielded boss after core break")
	var steady := fresh(); var steady_boss: Dictionary = steady[1]; var entered: float = steady_boss.max_hp
	steady_boss.attack = 1000.0; steady[0].hp = 1e9; steady[0].max_hp = 1e9
	for i in 300: steady[0].tick(0.2,Vector2.ZERO,steady[0].player,false)
	check(steady[0].elapsed > 230 and steady_boss.max_hp == entered and steady_boss.hp <= entered,"a boss keeps its entrance health for a whole minute of fighting")
	pair = fresh(); s = pair[0]; e = pair[1]; c = Special.core(s,e); e.hp = e.max_hp*0.05
	Special.hit_core(s,c,c.hp); s.tick(0,Vector2.ZERO,s.player,false)
	check(s.mid_boss_defeated_at == s.elapsed and s.pending_special_rewards.size() == 1,"core lethal damage uses standard boss settlement")
	check(s.discovered.has(13) and s.kills == 1,"core lethal damage unlocks boss only, not a separate core kill")
	pair = fresh(); s = pair[0]; e = pair[1]; e.special_timer = 0
	Special.special(s,e,0,false)
	check(e.core_cycle == 0 and s.boss_marks.is_empty(),"special waits for on-screen combat readiness")
	e.warning = 0.5; Special.special(s,e,0,true)
	check(e.core_cycle == 0,"special does not interrupt basic warning")
	e.warning = 0; e.core_cycle = 2; Special.special(s,e,0,true)
	check(s.boss_cores.size() == 1 and e.core_cycle == 3,"every third special cycle is a core")
	# Production cadence, all mechanics enabled, across low/high frame rates.
	for kind in [13,14]:
		for fps in [15,60,120]:
			pair = fresh(kind,2 if kind == 13 else 3); s = pair[0]; e = pair[1]
			e.special_timer = 0; e.summon_timer = 0; e.mid_barrage_timer = 0; e.attack = 0
			e.speed = 80; e.hp = 100000000; e.max_hp = e.hp; s.hp = 100000000; s.max_hp = s.hp
			if kind == 14: Special.rotating(s,e,2); s.boss_arena_radius = 700
			var peaks := [0,0,0,0]; var cores_seen := false; var overdrive_seen := false
			for frame in 90*fps:
				s.tick(1.0/fps,Vector2(cos(frame*0.013),sin(frame*0.013)),s.player,false)
				cores_seen = cores_seen or not s.boss_cores.is_empty()
				overdrive_seen = overdrive_seen or e.overdrive_timer > 0
				peaks[0] = maxi(peaks[0],s.hostile.size()); peaks[1] = maxi(peaks[1],s.enemies.size())
				peaks[2] = maxi(peaks[2],s.boss_hazards.size()); peaks[3] = maxi(peaks[3],s.boss_summons.size())
			check(cores_seen and overdrive_seen,"core lifecycle reached during boss%d soak%d" % [kind,fps])
			check(peaks[0] <= 240 and peaks[1] <= 20 and peaks[2] <= 40 and peaks[3] <= 3,"bounded combined arrays boss%d soak%d" % [kind,fps])
			check(not s.over and s.enemies.all(func(enemy: Dictionary) -> bool: return int(enemy.kind) in [13,14] or enemy.get("boss_summoned",false)),"only pattern enemies during combined duel")
			e.hp = 0; Boss.defeated(s,e)
			check(s.boss_hazards.is_empty() and s.boss_cores.is_empty() and s.boss_marks.is_empty() and s.boss_summons.is_empty() and s.boss_arena_radius == 730,"defeat clears advanced state")
	print("BOSS_SPECIAL checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
