extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
var failures := 0
var checks := 0
var catalog: Dictionary

func _initialize() -> void: call_deferred("verify")

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)

func fresh() -> RefCounted:
	var s := State.new()
	s.setup(catalog,1707)
	s.spawning = false
	s.base_damage = 10.0 # the arithmetic below is written for an attack of 10 (the game's base is 10.5 since 2026-10-23)
	return s

func enemy(s: RefCounted, at: Vector2, health: float = 1000) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at)
	e.hp = health
	e.max_hp = health
	e.speed = 0
	e.radius = 10
	return e

func take(s: RefCounted, id: String) -> void:
	s.cards.clear()
	for card: Dictionary in s.pool + catalog.upgrades.filter(func(c: Dictionary) -> bool: return c.get("removed", false)): # cut cards keep their effects
		if String(card.id) == id:
			s.cards.append(card)
			check(s.choose_card(0), "select " + id)
			return
	check(false,"missing " + id)

func hit(s: RefCounted, e: Dictionary, amount: float = 100) -> Dictionary:
	s.fire_bullet(e.pos,Vector2.RIGHT,amount,int(e.id))
	var bullet: Dictionary = s.bullets.back()
	bullet.hit[e.id] = true
	Effects.impact(s,bullet,e)
	return bullet

func verify() -> void:
	State.default_base_damage = 10.0   # the source's base shot; the game itself now starts at 7
	catalog = root.get_node("App").source_catalog
	var s = fresh()
	take(s,"missile")
	var e := enemy(s,Vector2(400,200))
	var near := enemy(s,Vector2(470,200))
	var far := enemy(s,Vector2(476,200))
	hit(s,e)
	check(e.hp == 900 and near.hp == 945 and far.hp == 1000,"missile rank-one radius 75, splash 55%, excludes primary")
	s = fresh()
	take(s,"cascade")
	e = enemy(s,Vector2(400,200))
	near = enemy(s,Vector2(540,200))
	far = enemy(s,Vector2(550,200))
	hit(s,e)
	check(near.hp == 945 and far.hp == 1000,"cascade one nearest jump within 145")
	s = fresh()
	take(s,"incendiary")
	e = enemy(s,Vector2(400,200))
	hit(s,e)
	var first_hit: float = 1000.0 - float(e.hp)
	# Fixed 0.5s pure Max-HP burn (reworked 2026-12-15: zero attack scaling, fixed 0.5s tick).
	check(is_equal_approx(float(e.burn), 10.0) and e.burn_time == 3.5,"burn uses max HP and source rank coefficient")
	var tick_dmg: float = float(e.max_hp) * Effects.BURN_MAX_HP * (1.0 + 0.5 * float(s.stat("incendiary"))) * s.Synergy.burn_scale(s)
	var before: float = e.hp
	Effects.advance_status(s,1)
	check(is_equal_approx(e.hp, before - tick_dmg * 2.0) and e.burn_time == 2.5,"burn DPS and duration")
	before = e.hp
	hit(s,e)
	check(e.burn_time == 3.5 and before - float(e.hp) > first_hit * 1.07,"burn rehit refreshes and boosts incoming damage 8%")
	before = e.hp
	Effects.advance_status(s,4)
	check(e.burn_time == 0 and is_equal_approx(e.hp, before - tick_dmg * 7.0),"burn stops at expiry")
	s = fresh()
	take(s,"burst")
	take(s,"chain")
	e = enemy(s,Vector2(400,200))
	near = enemy(s,Vector2(420,200))
	far = enemy(s,Vector2(500,200))
	hit(s,e)
	check(near.hp == 965 and far.hp == 1000,"blast and chain do not double-count shared target")
	s = fresh()
	take(s,"execute")
	e = enemy(s,Vector2(400,200),100)
	e.hp = 24
	hit(s,e,10)
	check(e.hp == 0,"execute kills below fifteen percent")
	e = enemy(s,Vector2(500,200),100)
	e.kind = 13
	e.hp = 24
	hit(s,e,10)
	check(e.hp == 14,"execution excludes boss")
	take(s,"boss")
	hit(s,e,5)
	check(e.hp == 4,"boss bonus doubles direct damage (synthetic boss)")
	s = fresh()
	take(s,"knockback")
	e = enemy(s,Vector2(800,380))
	hit(s,e,1)
	check(is_equal_approx(e.velocity.x,68.75*260.0/55.0) and e.velocity.y == 0,"knockback (260 since 2026-10-29) respects normal meteor mass 0.8")
	e.kind = 13
	e.velocity = Vector2.ZERO
	hit(s,e,1)
	check(e.velocity == Vector2.ZERO,"infinite-mass boss ignores knockback")
	s = fresh()
	take(s,"rebound")
	e = enemy(s,Vector2(400,200))
	near = enemy(s,Vector2(500,200))
	hit(s,e)
	check(s.bullets.size() == 2 and s.bullets[1].damage == 45 and s.bullets[1].rebound == 0 and s.bullets[1].velocity.x >= 420.0 and is_zero_approx(s.bullets[1].velocity.y),"rebound has reduced damage and bounces, and flies fast (420 px/s or more, 2026-10-24)")
	s = fresh()
	take(s,"shrapnel")
	e = enemy(s,Vector2(400,200))
	hit(s,e)
	check(s.bullets.size() == 5 and s.bullets[1].damage == 24 and not s.bullets[1].has("shrapnel"),"four fragments cannot recursively generate fragments")
	s = fresh()
	take(s,"seek")
	e = enemy(s,Vector2(500,400))
	s.fire_bullet(Vector2(500,200),Vector2.RIGHT,1,e.id)
	Effects.steer(s,s.bullets[0],1)
	check(is_equal_approx(s.bullets[0].velocity.angle(),deg_to_rad(30)),"homing capped at thirty degrees from launch")
	take(s,"hunter")
	Effects.steer(s,s.bullets[0],1)
	check(is_equal_approx(s.bullets[0].velocity.angle(),deg_to_rad(30)),"유도탄 stays at a fixed thirty degrees (2026-10-23)")
	e.hp = 0
	near = enemy(s,Vector2(600,100))
	var velocity: Vector2 = s.bullets[0].velocity
	Effects.steer(s,s.bullets[0],1)
	check(s.bullets[0].velocity == velocity,"dead launch target never retargets")
	s = fresh()
	take(s,"freeze")
	e = enemy(s,Vector2(400,200))
	Effects.skills(s,0,e,Vector2.ZERO)
	check(s.fields.size() == 1 and s.fields[0].radius == 105 and is_equal_approx(s.fields[0].power,0.546) and s.freeze_timer == 3,"freeze rank-one radius slow and cooldown")
	take(s,"time")
	check(is_equal_approx(Effects.motion_scale(s,e.pos),0.70*(1-0.546)),"global slow combines with field slow")
	for i in 100: Effects.skills(s,0.1,e,Vector2.ZERO)
	check(s.fields.size() <= 8,"freeze field count bounded")
	s = fresh()
	take(s,"drone")
	e = enemy(s,Vector2(500,150))
	Effects.skills(s,0,e,e.pos)
	check(s.bullets.size() == 1 and s.bullets[0].damage == 6 and s.bullets[0].drone,"drone fires sixty-percent damage")
	s.bullets[0].age = 2.39
	s.bullets[0].pos = Vector2(100,100)
	s.bullets[0].velocity = Vector2.ZERO
	s.tick(0.02,Vector2.ZERO,Vector2.ZERO,false)
	check(s.bullets.is_empty(),"drone bullet expires at 2.4 seconds")
	s = fresh()
	take(s,"orbit")
	e = enemy(s,s.player+Vector2(90,0))
	Effects.skills(s,0.016,{},Vector2.ZERO)
	Effects.skills(s,0.016,{},Vector2.ZERO)
	check(is_equal_approx(e.hp,1000.0-10.0*Effects.ORBIT_HIT),"a satellite hits once on contact for ORBIT_HIT x attack, not again at once")
	s = fresh()
	take(s,"storm")
	e = enemy(s,Vector2(200,200))
	Effects.skills(s,1,{},Vector2.ZERO)
	check(is_equal_approx(e.hp,1000.0-10.0*Effects.STORM_RATE),"storm deals 25% attack per second (handoff nerf)")
	for skill: String in ["nova","sun","meteor","judgment","singularity"]:
		s = fresh()
		take(s,skill)
		e = enemy(s,s.player+Vector2(0,-100),10000)
		far = enemy(s,s.player+Vector2(300,0),10000)
		s.special_timer = float(Effects.PERIODS[skill])-0.01
		Effects.skills(s,0.02,{},Vector2.ZERO)
		for k in 20: Effects.step_falling_stars(s,0.05) # the stars land after their fall (2026-10-24)
		var expected := {"nova":20.0,"sun":50.0,"meteor":10.0*Effects.METEOR_HIT,"judgment":10.0*Effects.JUDGMENT_HIT,"singularity":10.0*Effects.SINGULARITY_HIT}
		check(is_equal_approx(10000-e.hp,expected[skill]),"periodic damage " + skill)
		if skill in ["nova","sun"]: check(far.hp == 10000,"skill range excludes distant enemy " + skill)
	s = fresh()
	e = enemy(s,Vector2(500,200),10000)
	take(s,"judgment")
	check(is_equal_approx(e.hp,10000.0-10.0*Effects.JUDGMENT_HIT),"judgment deals its hit at once on selection")
	s = fresh()
	take(s,"creation")
	s.hp = 50
	e = enemy(s,Vector2(400,200))
	near = enemy(s,Vector2(450,200))
	e.hp = 0
	Effects.on_kill(s,e)
	check(s.stat("xp") == 0.5 and s.hp == 52 and near.hp == 985,"creation XP, death splash and heal")
	take(s,"ruler")
	check(s.stat("drone") == 3 and is_equal_approx(s.stat("damage"),1.2) and s.shield == 125 and s.stat("revive") == 1,"ruler four-part bonus")
	s = fresh()
	e = enemy(s,Vector2(500,200))
	take(s,"cataclysm")
	for k in 20: Effects.step_falling_stars(s,0.05) # the barrage lands after its fall (2026-10-24)
	check(s.max_hp == 220 and s.hp == 220 and e.hp <= 1000.0-22.0*Effects.METEOR_HIT + 0.01,"cataclysm HP, damage bonus then a barrage onto the crowd (stars may stack on a lone target since 2026-10-24)")
	s = fresh()
	take(s,"gravity")
	s.hostile.append({"pos":s.player+Vector2(84,0),"velocity":Vector2.ZERO,"damage":10,"radius":5})
	Effects.hostile_step(s,0)
	check(s.hostile.is_empty(),"orbiting gravity absorbs synthetic hostile projectile")
	s.hostile.append({"pos":s.player+Vector2(120,0),"velocity":Vector2.ZERO,"damage":10})
	Effects.hostile_step(s,0.01)
	check(s.hostile[0].velocity.x < 0,"gravity attracts hostile projectile, not enemy")
	s = fresh()
	Effects.collect(s,"repair")
	check(s.hp == s.max_hp,"repair is capped at maximum HP")
	for i in 5: Effects.collect(s,"phase")
	check(s.phase_charges == 3,"phase charge cap")
	s.hurt(1000)
	check(s.phase_charges == 2 and s.hp == 100 and s.shield == 25,"phase consumes before shield or HP")
	Effects.collect(s,"overcharge")
	check(s.attack_damage() == 20,"overcharge damage multiplier")
	Effects.collect(s,"overcharge")
	check(s.active_buffs.overcharge == 13.5,"repeated buff extends by thirty-five percent")
	Effects.advance_status(s,20)
	check(s.active_buffs.is_empty() and s.attack_damage() == 10,"timed buff expires")
	Effects.collect(s,"pierce")
	s.fire_bullet(Vector2.ZERO,Vector2.RIGHT,10)
	check(s.bullets.back().pierce == 3,"temporary pierce adds three")
	s.gems.append({"pos":Vector2.ZERO,"attract":0.0})
	Effects.collect(s,"absorb")
	check(s.gems[0].attract == 1.2,"absorb starts distant XP attraction")
	s = fresh()
	s.stats.buff_drop = 100
	e = enemy(s,Vector2(400,200))
	for i in 1000: Effects.on_kill(s,e)
	check(s.buff_pickups.size() == 8,"supply drop pool has eight-pickup cap")
	Effects.pickups(s,13)
	check(s.buff_pickups.is_empty(),"uncollected buff expires")
	s.buff_pickups.append({"pos":s.player,"kind":"triple","age":0.0})
	Effects.pickups(s,0)
	check(s.buff_pickups.is_empty() and s.active_buffs.has("triple"),"pickup collects and applies buff")
	e = enemy(s,Vector2(500,150))
	s.tick(0,Vector2.ZERO,e.pos)
	check(s.shots_fired == 3,"triple pickup adds two actual shots")
	s = fresh()
	e = enemy(s,Vector2(400,200))
	Effects.collect(s,"explosion")
	check(e.hp == 950,"explosion pickup damages the entire field")
	s.hp = 30
	Effects.collect(s,"repair")
	check(s.hp == 80,"repair pickup heals fifty percent")
	Effects.collect(s,"rapid")
	s.tick(1,Vector2.RIGHT,Vector2.ZERO,false)
	check(s.velocity.x > 285,"rapid pickup multiplies movement speed by 1.4")
	s = fresh()
	take(s,"nova")
	s.special_timer = 7.99
	s.hostile.append({"pos":s.player+Vector2(250,0),"velocity":Vector2.ZERO,"damage":1})
	s.hostile.append({"pos":s.player+Vector2(251,0),"velocity":Vector2.ZERO,"damage":1})
	Effects.skills(s,0.02,{},Vector2.ZERO)
	check(s.hostile.size() == 1,"nova clears hostile shots only inside radius")
	take(s,"singularity")
	s.special_timer = float(Effects.PERIODS["singularity"])-0.01
	Effects.skills(s,0.02,{},Vector2.ZERO)
	check(s.hostile.is_empty(),"singularity clears all hostile shots")
	s = fresh()
	take(s,"freeze")
	s.paused = true
	s.tick(10,Vector2.ZERO,Vector2.ZERO,false)
	check(s.fields.is_empty() and s.special_timer == 0,"pause freezes all new skill timers")
	# Worst-case combination: caps, finite state, death dispatch and XP collection remain bounded.
	s = fresh()
	for card: Dictionary in s.pool:
		s.cards.clear()
		s.cards.append(card)
		s.choose_card(0)
	s.spawning = true
	for i in 7200:
		if not s.cards.is_empty(): s.choose_card(0)
		s.invincible = 1
		s.tick(1.0/60,Vector2.ZERO,Vector2(640,200))
	check(s.kills > 0 and is_finite(s.total_damage) and s.elapsed > 119,"all-card two-minute soak progresses")
	check(s.bullets.size() <= 180 and s.fields.size() <= 8 and s.buff_pickups.size() <= 8 and s.hostile.size() <= 240,"all-card resource limits")
	print("CARD_EFFECTS: ", "PASS" if failures == 0 else "FAIL", " (", checks," checks, ",failures," failures)")
	quit(0 if failures == 0 else 1)
