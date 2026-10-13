extends SceneTree
## Godot side of tests/compare_arcade_cards.py (P2-02 audit). Keys and layouts mirror that script.
## Arcade (x, 340 + dy) is Godot (x, 380 - dy); velocities report vy with the Arcade sign.
const State = preload("res://scripts/core/run_state.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
const PLAYER := Vector2(640,380)
const LAYOUT := [Vector2(0,0),Vector2(40,0),Vector2(0,100),Vector2(160,0),Vector2(0,-260)]
var result := {}
func _initialize() -> void: call_deferred("snapshot")

func quiet(elapsed: float = 0.0) -> RefCounted:
	var s := State.new(); s.setup(root.get_node("App").source_catalog,77); s.surge_time = 300.0 # source SPIKE_TIME
	s.spawning = false; s.treasure_next = INF; s.mid_boss_spawned = true; s.final_boss_spawned = true
	s.elapsed = elapsed; s.player = PLAYER; s.invincible = 1000.0
	s.stats.crit = -0.05; s.drone_timer = 0.0
	return s

func at(dx: float, dy: float) -> Vector2:
	return Vector2(PLAYER.x+dx,PLAYER.y-dy)

func enemy(s: RefCounted, dx: float, dy: float, hp: float = 1000.0, kind: int = 0, radius: float = 20.0) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at(dx,dy),kind)
	e.hp = hp; e.max_hp = hp; e.radius = radius; e.speed = 0; e.velocity = Vector2.ZERO
	return e

func tick(s: RefCounted, dt: float, movement: Vector2 = Vector2.ZERO, firing: bool = false, mouse: Vector2 = PLAYER) -> void:
	s.tick(dt,movement,mouse,firing)

func card(s: RefCounted, id: String) -> Dictionary:
	for c: Dictionary in s.pool:
		if String(c.id) == id: return c
	return {}

func stats_of(s: RefCounted) -> Array:
	# Keys are a mix of String and StringName; sort the string forms.
	var out: Array = []
	for key: Variant in s.stats.keys():
		if String(key) != "crit" and float(s.stats[key]) != 0.0: out.append([String(key),float(s.stats[key])])
	out.sort_custom(func(a: Array,b: Array) -> bool: return String(a[0]) < String(b[0]))
	return out

func hostile(s: RefCounted, pos: Vector2, velocity: Vector2 = Vector2.ZERO) -> void:
	s.hostile.append({"pos":pos,"velocity":velocity,"age":0.0,"radius":4.0,"damage":10.0,"source":0})

func rounded(value: float, digits: int) -> float:
	return snappedf(value,pow(10,-digits))

func apply_stats(s: RefCounted, values: Dictionary) -> void:
	for key: String in values: s.stats[key] = values[key]

func fire_case(stats: Dictionary = {}, buffs: Dictionary = {}, hp: float = -1.0) -> Array:
	var s := quiet(); apply_stats(s,stats)
	for key: String in buffs: s.active_buffs[key] = buffs[key]
	if hp >= 0: s.hp = hp
	enemy(s,300,0)
	s.fire_timer = 0.0
	tick(s,0,Vector2.ZERO,true,at(300,0))
	var shots: Array = []
	for b: Dictionary in s.bullets: shots.append([rounded(b.velocity.x,4),rounded(-b.velocity.y,4),b.damage,b.radius,b.pierce])
	shots.sort()
	return [s.bullets.size(),s.fire_timer,shots]

func impact_case(stats: Dictionary = {}, target_hp: float = 1000.0, target_max: float = 1000.0, ticks: Array = [0.0], damage: float = 10.0, burning: bool = false) -> Array:
	var s := quiet(); apply_stats(s,stats)
	var foes: Array[Dictionary] = []
	for offset: Vector2 in LAYOUT: foes.append(enemy(s,-240+offset.x,60+offset.y))
	foes[0].hp = target_hp; foes[0].max_hp = target_max
	if burning:
		foes[0].burn = 0.0; foes[0].burn_time = 2.0
	s.fire_bullet(foes[0].pos,Vector2.RIGHT,damage)
	for dt: float in ticks: tick(s,dt)
	var t: Dictionary = foes[0]
	var shots: Array = []
	for b: Dictionary in s.bullets: shots.append([rounded(b.velocity.x,3),rounded(-b.velocity.y,3),b.damage,b.radius,b.pierce,int(b.get("rebound",0))])
	shots.sort()
	var hps: Array = []
	for e: Dictionary in foes: hps.append(e.hp)
	return [hps,s.total_damage,s.bullets.size(),[t.velocity.x,-t.velocity.y],[float(t.get("burn",0)),float(t.get("burn_time",0))],shots]

func homing_case(rank: float) -> Array:
	var s := quiet(); s.stats.homing = rank
	var t := enemy(s,-200,160)
	s.fire_bullet(at(-400,0),Vector2.RIGHT,10.0,int(t.id))
	for i in 6: tick(s,0.05)
	var b: Dictionary = s.bullets[0]
	return [b.velocity.x,-b.velocity.y,b.velocity.length()]

func losses(foes: Array, full: float = 1000.0, digits: int = -1) -> Array:
	var out: Array = []
	for e: Dictionary in foes: out.append(full-e.hp if digits < 0 else rounded(full-e.hp,digits))
	return out

func special_case(effect: String, rank: float, damage: float = 0.0) -> Array:
	var s := quiet(); s.stats[effect] = rank; s.stats.damage = damage
	var foes := [enemy(s,30,0),enemy(s,200,0),enemy(s,400,0),enemy(s,0,300)]
	for dx: float in [100.0,249.0,251.0,400.0]: hostile(s,at(-dx,0))
	s.special_timer = float(Effects.PERIODS[effect])-0.01
	tick(s,0.02)
	var first: Array = [losses(foes,1000.0,4),s.hostile.size(),s.special_timer]
	tick(s,0.02)
	return first+[losses(foes,1000.0,4)]

func kill_case(stats: Dictionary = {}, hp: float = 50.0, combo: int = 0, kind: int = 0, neighbours: bool = true) -> Array:
	var s := quiet(); s.hp = hp; apply_stats(s,stats)
	s.stats.buff_drop = -1.0
	s.combo = combo; s.combo_timer = 2.0 if combo > 0 else 0.0
	var t := enemy(s,-240,60,1.0,kind)
	var others: Array = []
	if neighbours: others = [enemy(s,-190,60),enemy(s,-240,159),enemy(s,-139,60)]
	s.fire_bullet(t.pos,Vector2.RIGHT,10.0)
	tick(s,0)
	return [s.hp,s.kills,s.score,s.combo,s.combo_timer,losses(others),s.gems.size(),s.chests.size(),s.total_damage]

func gem_case(magnet: float, xp_bonus: float, dx: float, steps: int) -> Array:
	var s := quiet(); s.stats.magnet = magnet; s.stats.xp = xp_bonus
	s.gems.append({"pos":at(dx,0),"value":10,"velocity":Vector2.ZERO,"attract":0.0})
	for i in steps: tick(s,0.05)
	var gem: Variant = null
	if not s.gems.is_empty(): gem = [s.gems[0].pos.x-PLAYER.x,s.gems[0].velocity.x,s.gems[0].attract]
	return [s.xp,s.orbs_collected,gem]

func merge_case(count: int, magnet: float, near_player: bool) -> Array:
	var s := quiet(); s.stats.magnet = magnet; s.gem_merge_timer = 0.0
	var base: float = 60.0 if near_player else 400.0
	for i in count: s.gems.append({"pos":at(base+i,3*i),"value":7,"velocity":Vector2.ZERO,"attract":0.0})
	tick(s,0)
	var queued: Array = [s.gems.size(),s.gem_merges.size(),s.gem_merges[0].value if not s.gem_merges.is_empty() else 0]
	for i in 30: tick(s,0.05)
	var values: Array = []
	for gem: Dictionary in s.gems: values.append(gem.value)
	values.sort()
	return queued+[s.gems.size(),s.gem_merges.size(),values]

func move_case(speed: float, buff: bool = false) -> Array:
	var s := quiet(); s.stats.speed = speed
	if buff: s.active_buffs["rapid"] = 9.0
	for i in 30: tick(s,1.0/60,Vector2.RIGHT)
	return [s.player.x-PLAYER.x,s.velocity.x]

func hurt_case(shield: float, lock: float, amount: float, phase: int = 0) -> Array:
	var s := quiet(); s.invincible = 0.0; s.hp = 80.0; s.shield = shield; s.stats.shield = maxf(shield,25.0)
	s.shield_lock = lock; s.phase_charges = phase; s.combo = 5
	s.hurt(amount)
	return [s.hp,s.shield,s.shield_lock,s.invincible,s.phase_charges,s.combo]

func snapshot() -> void:
	var catalog: Dictionary = root.get_node("App").source_catalog
	# A. apply
	for c: Dictionary in quiet().pool:
		var s := quiet(); s.level = 30; s.elapsed = 130.0; s.hp = 40.0; s.invincible = 0.0
		for i in int(c.cap):
			s.cards.assign([c]); s._apply_card(0)
		result["apply_"+String(c.id)] = [stats_of(s),s.max_hp,s.hp,s.shield,s.invincible,int(s.owned.get(c.id,0)),s.luck_multiplier(),rounded(s.stat("crit")+0.05,9)]
	var locked := quiet(); locked.level = 30; locked.shield_lock = 5.0; locked.shield = 3.0
	for id: String in ["shield_0","aegis","ruler"]:
		var c := card(locked,id)
		if not c.is_empty():
			locked.cards.assign([c]); locked._apply_card(0)
	result.apply_shield_cards_while_locked = [locked.shield,locked.stat("shield")]
	for id: String in ["judgment","cataclysm"]:
		var s := quiet(); s.level = 30
		var foes: Array = []
		for i in 12: foes.append(enemy(s,-300+60*i,100,5000.0))
		s.cards.assign([card(s,id)]); s._apply_card(0)
		var hit := 0
		var amounts: Array = []
		for e: Dictionary in foes:
			if e.hp < 5000.0: hit += 1
			var loss := rounded(5000.0-e.hp,4)
			if not amounts.has(loss): amounts.append(loss)
		amounts.sort()
		result["apply_%s_on_enemies" % id] = [hit,amounts]
	# B. firing
	result.fire_base = fire_case()
	for rate: float in [0.12,1.0,3.0,5.0]: result["fire_rate_%s" % str(rate)] = fire_case({"rate":rate}).slice(0,2)
	for shots: int in [1,2,6,9]: result["fire_shots_%d" % shots] = fire_case({"shots":shots})
	result.fire_triple_buff = fire_case({},{"triple":5.0})
	result.fire_triple_buff_capped = fire_case({"shots":6},{"triple":5.0}).slice(0,1)
	for value: float in [0.12,0.54,2.7]: result["fire_velocity_%s" % str(value)] = fire_case({"velocity":value})
	for value: int in [1,3]: result["fire_plasma_%d" % value] = fire_case({"plasma":value})
	for value: int in [1,3,7]: result["fire_pierce_%d" % value] = fire_case({"pierce":value})
	result.fire_pierce_buff = fire_case({"pierce":1},{"pierce":5.0})
	for value: float in [0.1,0.9,2.5]: result["fire_damage_%s" % str(value)] = fire_case({"damage":value})
	result.fire_overcharge = fire_case({},{"overcharge":5.0})
	result.fire_rage_low_hp = fire_case({"rage":1},{},39.0)
	result.fire_rage_at_threshold = fire_case({"rage":1},{},40.0)
	result.fire_rage_overcharge_damage = fire_case({"rage":1,"damage":1.0},{"overcharge":5.0},10.0)
	# C. bullet impact
	result.impact_plain = impact_case()
	result.impact_overkill_total_damage = impact_case({},3.0)
	result.impact_burning_target = impact_case({},1000.0,1000.0,[0.0],10.0,true)
	for rank: int in [1,2,3]: result["impact_missile_%d" % rank] = impact_case({"missile":rank})
	for rank: int in [1,3,6]: result["impact_cascade_%d" % rank] = impact_case({"cascade":rank})
	for rank: int in [1,2,6]: result["impact_incendiary_%d" % rank] = impact_case({"incendiary":rank})
	result.impact_incendiary_dot_1s = impact_case({"incendiary":2},1000.0,1000.0,[0.0,0.5,0.5])
	result.impact_incendiary_dot_expires = impact_case({"incendiary":2},1000.0,1000.0,[0.0,1.0,1.0,1.0,1.0])
	for pair: Array in [[1,0.14],[1,0.16],[2,0.19],[2,0.21],[3,0.24],[5,0.29],[5,0.31]]:
		result["impact_execute_%d_%s" % [pair[0],str(pair[1])]] = impact_case({"execute":pair[0]},1000*float(pair[1])+10,1000.0)
	for rank: int in [1,2,3]: result["impact_knockback_%d" % rank] = impact_case({"knockback":rank})
	for rank: int in [1,2,6]: result["impact_rebound_%d" % rank] = impact_case({"rebound":rank})
	for rank: int in [1,2,3,4]: result["impact_shrapnel_%d" % rank] = impact_case({"shrapnel":rank})
	for blast: int in [30,60,105,205]: result["impact_blast_%d" % blast] = impact_case({"blast":blast})
	for chain: int in [1,2,3]: result["impact_chain_%d" % chain] = impact_case({"chain":chain})
	result.impact_blast_and_chain = impact_case({"blast":60,"chain":2})
	result.impact_plasma_missile = impact_case({"plasma":2,"missile":1})
	for bonus: int in [0,1,2]:
		var s := quiet(320.0); s.stats.boss = bonus
		var b: Dictionary = s.spawn_enemy(at(-300,100),13)
		b.speed = 0; b.velocity = Vector2.ZERO; b.attack = 100
		b.special_timer = INF; b.summon_timer = INF; b.mid_barrage_timer = INF
		var before: float = b.hp
		s.fire_bullet(b.pos,Vector2.RIGHT,10.0); tick(s,0)
		result["impact_boss_bonus_%d" % bonus] = [before-b.hp,s.total_damage]
	for pierce: int in [0,1,2,3]:
		var s := quiet(); s.stats.pierce = pierce
		var foes := [enemy(s,-240,60),enemy(s,-240,60),enemy(s,-240,60)]
		s.fire_bullet(foes[0].pos,Vector2.RIGHT,10.0); tick(s,0)
		var hit := 0
		var hps: Array = []
		for e: Dictionary in foes:
			if e.hp < 1250.0: hit += 1 # the first tick rescales 1000 HP to 1250 (P2-04 R2)
			hps.append(e.hp)
		hps.sort()
		result["impact_pierce_%d" % pierce] = [hit,hps,s.bullets.size()]
	for rank: int in [0,1,2,3,5]: result["homing_%d" % rank] = homing_case(rank)
	# D. skills
	for rank: int in [1,2]:
		var s := quiet(); s.stats.storm = rank
		var foes := [enemy(s,300,0),enemy(s,-500,200)]
		tick(s,0.5)
		result["skill_storm_%d" % rank] = [losses(foes),s.total_damage]
	for count: int in [1,3,6,10]:
		var s := quiet(); s.stats.orbit = count
		var foes := [enemy(s,90,0,1000.0,0,30.0),enemy(s,-90,0,1000.0,0,30.0),enemy(s,300,0,1000.0,0,30.0)]
		tick(s,0.05)
		result["skill_orbit_%d" % count] = losses(foes)
	for count: int in [1,3,9]:
		var s := quiet(); s.stats.drone = count; s.stats.damage = 1.0
		enemy(s,300,0)
		tick(s,0,Vector2.ZERO,false,at(300,0))
		var damages: Array = []
		var flags: Array = []
		for b: Dictionary in s.bullets:
			if not damages.has(b.damage): damages.append(b.damage)
			if not flags.has(bool(b.drone)): flags.append(bool(b.drone))
		damages.sort(); flags.sort()
		result["skill_drone_%d" % count] = [s.bullets.size(),s.drone_timer,damages,flags]
	var lone := quiet(); lone.stats.drone = 2
	tick(lone,0)
	result.skill_drone_no_enemy = [lone.bullets.size(),lone.drone_timer]
	var cadence := quiet(); cadence.stats.drone = 1; enemy(cadence,300,0)
	for i in 12: tick(cadence,0.1)
	result.skill_drone_cadence_1_2s = [cadence.shots_fired]
	for rank: int in [1,2,3,6]:
		var s := quiet(); s.stats.freeze = rank; s.freeze_timer = 0.0
		enemy(s,300,0)
		tick(s,0,Vector2.ZERO,false,at(300,0))
		var f: Dictionary = s.fields[0]
		result["skill_freeze_%d" % rank] = [s.fields.size(),f.pos.x,f.radius,f.power,f.life,s.freeze_timer]
	var no_target := quiet(); no_target.stats.freeze = 1; no_target.freeze_timer = 0.0
	tick(no_target,0)
	result.skill_freeze_no_target = [no_target.fields.size(),no_target.fields[0].pos.x,-(no_target.fields[0].pos.y-PLAYER.y)]
	var many := quiet(); many.stats.freeze = 3; many.freeze_timer = 0.0; enemy(many,300,0)
	for i in 100: tick(many,0.1,Vector2.ZERO,false,at(300,0))
	result.skill_freeze_field_cap_and_expiry = [many.fields.size()]
	for pair: Array in [["nova",[1,3]],["sun",[1,2]],["judgment",[1]],["meteor",[1]],["singularity",[1]]]:
		for rank: int in pair[1]: result["skill_%s_%d" % [pair[0],rank]] = special_case(pair[0],rank)
	result.skill_sun_with_damage_bonus = special_case("sun",2,1.0)
	for count: int in [1,2,4,6]:
		var s := quiet(); s.stats.gravity = count
		hostile(s,at(84,0)); hostile(s,at(144,0)); hostile(s,at(-500,0))
		tick(s,0)
		var absorbed: int = s.hostile.size()
		tick(s,0.02)
		var speeds: Array = []
		for b: Dictionary in s.hostile: speeds.append(rounded(b.velocity.length(),3))
		speeds.sort()
		result["skill_gravity_%d" % count] = [absorbed,s.hostile.size(),speeds]
	# E. buffs
	var kinds: Array = []
	for kind: String in Effects.BUFFS: kinds.append([kind,float(Effects.BUFFS[kind])])
	kinds.sort()
	result.buff_kinds = kinds
	for kind: String in Effects.BUFFS:
		var s := quiet(); s.hp = 10.0; s.stats.damage = 0.0
		var foes := [enemy(s,300,0,500.0),enemy(s,-600,300,500.0)]
		s.gems.append({"pos":Vector2(100,620),"value":5,"velocity":Vector2.ZERO,"attract":0.0})
		s.gem_merges.append({"pos":Vector2(50,670),"age":0.2,"value":30,"orbs":[]})
		Effects.collect(s,kind)
		var first := float(s.active_buffs.get(kind,0.0))
		for i in 3: Effects.collect(s,kind)
		result["buff_"+kind] = [first,float(s.active_buffs.get(kind,0.0)),s.hp,losses(foes,500.0),s.phase_charges,s.gems[0].attract,s.gem_merges[0].age,s.powers_collected]
	var repair := quiet(); repair.hp = 10.0; repair.max_hp = 400.0
	Effects.collect(repair,"repair")
	result.buff_repair_quarter_of_max = [repair.hp]
	var boom := quiet(); boom.stats.damage = 2.0
	var victim := enemy(boom,300,0,500.0)
	Effects.collect(boom,"explosion")
	result.buff_explosion_scales_with_damage = [500.0-victim.hp]
	var rapid := quiet(); rapid.active_buffs["rapid"] = 5.0
	tick(rapid,0.5,Vector2.RIGHT)
	result.buff_rapid_moves_faster = [rapid.player.x-PLAYER.x,rapid.velocity.x]
	var timers := quiet(); timers.active_buffs["rapid"] = 0.3; timers.active_buffs["triple"] = 2.0
	tick(timers,0.5)
	var left: Array = []
	for key: String in timers.active_buffs: left.append([key,float(timers.active_buffs[key])])
	left.sort()
	result.buff_timers_expire = [left]
	for pair: Array in [[200,0.1],[140,0.1],[60,0.1],[20,0.0]]:
		var s := quiet(); s.buff_pickups.append({"pos":at(pair[0],0),"kind":"phase","age":0.0})
		tick(s,pair[1])
		result["buff_pickup_at_%d" % pair[0]] = [s.buff_pickups.size(),s.buff_pickups[0].pos.x-PLAYER.x if not s.buff_pickups.is_empty() else null,s.phase_charges]
	var old_pickup := quiet(); old_pickup.buff_pickups.append({"pos":at(400,0),"kind":"phase","age":11.95})
	tick(old_pickup,0.1)
	result.buff_pickup_expires_after_12s = [old_pickup.buff_pickups.size()]
	# F. kills, XP, combo, score
	result.kill_plain = kill_case()
	for rank: int in [1,2,3]: result["kill_leech_%d" % rank] = kill_case({"leech":rank})
	result.kill_leech_capped_at_max_hp = kill_case({"leech":3},99.0)
	result.kill_creation = kill_case({"creation":1,"damage":1.0})
	result.kill_creation_and_leech = kill_case({"creation":1,"leech":1})
	result.kill_treasure = kill_case({},50.0,0,24,false)
	for combo: int in [0,3,4,13,14,29,49,79,119,499,2999,5000]:
		result["kill_combo_%d" % combo] = kill_case({},50.0,combo,0,false).slice(1,5)
	var table: Array = []
	for n: int in [0,4,5,14,15,29,30,49,50,79,80,119,120,174,175,249,250,349,350,499,500,699,700,949,950,1249,1250,1649,1650,2199,2200,2999,3000,99999]:
		table.append(State.combo_multiplier(n))
	result.combo_table = table
	var fading := quiet(); fading.combo = 9; fading.combo_timer = 0.3
	tick(fading,0.2)
	var mid: Array = [fading.combo,fading.combo_timer]
	tick(fading,0.2)
	result.combo_timeout = [mid,[fading.combo,fading.combo_timer]]
	var needs: Array = [quiet().next_xp]
	for level in range(2,61):
		var s := quiet(); s.level = level-1; s.xp = s.next_xp
		s._check_level()
		needs.append(s.next_xp)
	result.xp_requirements = needs
	result.gem_outside_radius_stays = gem_case(0,0,101,4)
	result.gem_inside_radius_attracted = gem_case(0,0,99,4)
	result.gem_magnet_extends_radius = gem_case(0.5,0,149,4)
	result.gem_magnet_boundary = gem_case(0.5,0,151,4)
	result.gem_collected_with_xp_bonus = gem_case(0,0.45,15,1)
	result.gem_collected_fast_orb = gem_case(0,0,99,40)
	var drift := quiet(); drift.gems.append({"pos":at(300,0),"value":10,"velocity":Vector2(200,0),"attract":0.0})
	tick(drift,0.25)
	result.gem_free_drift_drag = [drift.gems[0].pos.x-PLAYER.x,drift.gems[0].velocity.x]
	result.merge_five_orbs_no_merge = merge_case(5,0,false)
	result.merge_six_orbs = merge_case(6,0,false)
	result.merge_near_player_skipped = merge_case(6,0,true)
	result.merge_magnet_widens_exclusion = merge_case(6,2.0,false)
	# G. player stats
	for speed: float in [0.0,0.07,0.6,1.2,3.0]: result["move_speed_%s" % (str(speed) if speed != 0.0 else "0")] = move_case(speed)
	result.move_speed_cap_with_rapid = move_case(3.0,true)
	for regen: float in [0.3,2.0]:
		var s := quiet(); s.hp = 50.0; s.stats.regen = regen
		for i in 60: tick(s,1.0/60)
		result["regen_%s" % str(regen)] = [s.hp]
	var capped := quiet(); capped.hp = 99.9; capped.stats.regen = 5.0
	tick(capped,1.0)
	result.regen_capped = [capped.hp]
	for pair: Array in [[0.0,0.0],[0.27,0.0],[1.35,0.0],[0.27,3.0]]:
		var s := quiet(); s.shield = 0.0; s.stats.shield = 60.0; s.stats.shield_regen = pair[0]; s.shield_lock = pair[1]
		for i in 120: tick(s,1.0/60)
		result["shield_regen_%s_%s" % [str(pair[0]) if pair[0] != 0.0 else "0",str(pair[1]) if pair[1] != 0.0 else "0"]] = [s.shield,s.shield_lock]
	result.hurt_shield_partial = hurt_case(25.0,0,10.0)
	result.hurt_shield_overflow_blocked = hurt_case(25.0,0,90.0)
	result.hurt_shield_exact = hurt_case(25.0,0,25.0)
	result.hurt_while_locked = hurt_case(25.0,4.0,10.0)
	result.hurt_no_shield = hurt_case(0.0,0,10.0)
	result.hurt_phase_charge = hurt_case(25.0,0,10.0,2)
	for slow: float in [0.0,0.35,0.9]:
		var s := quiet(300.0); s.stats.slow = slow
		var e: Dictionary = s.spawn_enemy(at(-400,0),0)
		e.speed = 100; e.velocity = Vector2(20,0)
		for i in 30: tick(s,1.0/30)
		result["slow_enemy_motion_%s" % (str(slow) if slow != 0.0 else "0")] = [e.pos.x-(PLAYER.x-400),e.velocity.x]
	for slow: float in [0.0,0.35]:
		var s := quiet(); s.stats.slow = slow
		hostile(s,at(-500,200),Vector2(100,0))
		tick(s,0.5)
		result["slow_hostile_shot_%s" % (str(slow) if slow != 0.0 else "0")] = [s.hostile[0].pos.x-(PLAYER.x-500)]
	var field := quiet(); field.stats.freeze = 0
	field.fields.append({"pos":at(-400,0),"radius":100.0,"power":0.6,"life":3.0})
	var slowed: Dictionary = field.spawn_enemy(at(-400,0),0)
	slowed.speed = 100; slowed.velocity = Vector2(50,0)
	hostile(field,at(-400,10),Vector2(100,0))
	field.fire_bullet(at(-400,-50),Vector2.RIGHT,10.0)
	tick(field,0.1)
	result.field_slows_enemy_and_hostile_not_player_shot = [slowed.pos.x-(PLAYER.x-400),field.hostile[0].pos.x-(PLAYER.x-400),field.bullets[0].pos.x-(PLAYER.x-400),field.fields[0].life]
	# H. draws, chests, luck
	for row: Array in [["lv1",1,0,0.0,false,[]],["lv7",7,0,0.0,false,[]],["lv8",8,0,0.0,false,[]],["lv30_late",30,600,0.0,false,[]],
			["lv12_luck",12,200,1.05,false,[]],["lv20_roulette",20,130,0.0,true,[]],["lv9_no_common",9,0,0.0,false,[0]],
			["lv9_only_high",9,0,0.0,false,[0,1,2,3]],["lv5_only_divine_locked",5,0,0.0,false,[0,1,2,3,4,5]]]:
		var s := quiet(float(row[2])); s.level = row[1]; s.stats.luck = row[3]; s.luck_roulette = row[4]
		for c: Dictionary in s.pool:
			if int(c.tier) in row[5]: s.owned[c.id] = int(c.cap)
		result["draw_probabilities_"+String(row[0])] = s.tier_probabilities()
	for row: Array in [["early",0,0.0],["sector1",100,0.0],["sector2",200,0.1],["late",400,0.5],["late_big_luck",400,2.0]]:
		var s := quiet(float(row[1])); s.stats.chest_luck = row[2]
		var weights: Array[float] = s.chest_weights()
		var total := 0.0
		for w: float in weights: total += w
		var probs: Array = []
		for w: float in weights: probs.append(w/total*(1.0-State.SPECIAL_CHEST_CHANCE))
		probs.append(State.SPECIAL_CHEST_CHANCE)
		result["chest_probabilities_"+String(row[0])] = probs
	for tier in 7:
		var s := quiet(); s.level = 30
		var opened: bool = s.open_chest(tier)
		var tiers: Array = []
		for c: Dictionary in s.cards:
			if not tiers.has(int(c.tier)): tiers.append(int(c.tier))
		tiers.sort()
		result["chest_open_tier_%d" % tier] = [opened,s.cards.size(),tiers,s.chest_choices,s.chest_selected,s.chests_opened]
	var early_divine := quiet(); early_divine.level = 5
	result.chest_divine_before_level_8 = [early_divine.open_chest(6),early_divine.cards.size(),early_divine.chests_opened]
	var chest := quiet(); chest.level = 30; chest.open_chest(3)
	var first_card: Dictionary = chest.cards[0]
	chest.select_chest_card(0)
	var early: bool = chest.confirm_chest_card()
	for i in 92: chest.advance_frame(1.0/60,Vector2.ZERO,PLAYER,false)
	var still: bool = chest.confirm_chest_card()
	for i in 2: chest.advance_frame(1.0/60,Vector2.ZERO,PLAYER,false)
	var done: bool = chest.confirm_chest_card()
	result.chest_confirm_needs_1_55s = [early,still,done,int(chest.owned.get(first_card.id,0)),chest.cards.size(),chest.chest_choices]
	var long_frame := quiet(); long_frame.level = 30; long_frame.open_chest(3); long_frame.select_chest_card(0)
	long_frame.advance_frame(1.0,Vector2.ZERO,PLAYER,false)
	result.chest_reveal_long_frame = [long_frame.chest_reveal_timer]
	var tenth := quiet(); tenth.level = 9; tenth.next_xp = 100; tenth.xp = 100
	tenth._check_level()
	var lowest := 9
	for c: Dictionary in tenth.cards: lowest = mini(lowest,int(c.tier))
	result.level_10_is_luck_roulette = [tenth.level,tenth.luck_roulette,tenth.cards.size(),lowest >= 2]
	var surplus := quiet(); surplus.level = 3; surplus.next_xp = 100; surplus.xp = 350.0
	surplus._check_level()
	result.one_level_per_draw = [surplus.level,surplus.xp,surplus.cards.size()]
	# I. P2-03 findings F2, F5, F6, F7
	for shields: int in [1,2,3]:
		var s := quiet(); s.stats.execute = 1
		var t := enemy(s,-240,60); t.hp = 100.0; t.max_hp = 1000.0
		var guards: Array = []
		for i in shields: guards.append({"life":4.0,"active":true})
		t.ally_shields = guards
		s.fire_bullet(t.pos,Vector2.RIGHT,10.0); tick(s,0)
		result["execute_through_%d_shields" % shields] = [t.hp,t.ally_shields.size(),s.total_damage]
	for count: int in [19,20]:
		var s := quiet(100.0); s.spawning = true; s.spawn_timer = INF; s.final_boss_spawned = false
		for i in count: enemy(s,-500+40*i,250)
		s.treasure_next = 50.0
		tick(s,0)
		var treasures := 0
		for e: Dictionary in s.enemies:
			if int(e.kind) == 24: treasures += 1
		result["treasure_with_%d_enemies" % count] = [treasures,s.treasure_next-s.elapsed >= 35 and s.treasure_next-s.elapsed <= 50]
	var hunter := quiet(); hunter.stats.homing = 1; hunter.stats.drone = 1
	var on_screen := enemy(hunter,460,0)
	var off_screen := enemy(hunter,660,0)
	tick(hunter,0,Vector2.ZERO,false,Vector2(1270,PLAYER.y))
	var shot: Dictionary = hunter.bullets[0]
	result.drone_homing_target_is_player_target = [int(shot.target_id) == int(on_screen.id),int(shot.target_id) == int(off_screen.id),shot.velocity.x > 0]
	var plain := quiet(); plain.stats.drone = 1
	enemy(plain,460,0)
	tick(plain,0,Vector2.ZERO,false,Vector2(1270,PLAYER.y))
	result.drone_without_homing_has_no_target = [int(plain.bullets[0].target_id)]
	for row: Array in [["left_out",-45,340],["left_in",-35,340],["right_out",1325,340],["right_in",1315,340],
			["top_out",640,775],["top_in",640,765],["bottom_out",640,-45],["bottom_in",640,-35]]:
		var s := quiet()
		s.fire_bullet(Vector2(row[1],720-float(row[2])),Vector2.RIGHT,10.0); tick(s,0)
		result["shot_bounds_"+String(row[0])] = [s.bullets.size()]
	# J. P2-04 review additions
	var miner := quiet(); miner.stats.leech = 3; miner.stats.shield = 0.0; miner.stats.buff_drop = -1.0
	miner.invincible = 0.0; miner.shield = 0.0; miner.hp = 25.0
	var mine := enemy(miner,-100,0,1.0,12)
	miner.fire_bullet(mine.pos,Vector2.RIGHT,10.0); tick(miner,0)
	result.leech_heals_before_kill_explosion = [miner.hp,miner.dying,miner.kills]
	result.impact_shrapnel_3_followup = impact_case({"shrapnel":3},1000.0,1000.0,[0.0,0.02])
	result.impact_rebound_3_followup = impact_case({"rebound":3},1000.0,1000.0,[0.0,0.02,0.02,0.02])
	for rank: int in [1,2,3,5]:
		var s := quiet(); s.stats.homing = rank
		var t := enemy(s,-365,200)
		s.fire_bullet(at(-400,0),Vector2.RIGHT,10.0,int(t.id))
		for i in 4: tick(s,0.05)
		result["homing_steep_%d" % rank] = [s.bullets[0].velocity.x,-s.bullets[0].velocity.y]
	var escort := quiet(); escort.stats.drone = 1; escort.stats.pierce = 2; escort.stats.plasma = 1
	escort.stats.missile = 2; escort.stats.rebound = 1; escort.stats.damage = 1.0; escort.active_buffs["pierce"] = 5.0
	enemy(escort,300,0)
	tick(escort,0,Vector2.ZERO,false,at(300,0))
	var round_shot: Dictionary = escort.bullets[0]
	result.drone_shot_inherits_procs = [round_shot.damage,round_shot.radius,round_shot.pierce,round_shot.missile,int(round_shot.rebound),bool(round_shot.drone)]
	for count: int in [1,2,4,6]:
		var s := quiet(); s.stats.gravity = count
		hostile(s,at(-84,0)); hostile(s,at(0,84))
		tick(s,0)
		result["skill_gravity_orbs_%d" % count] = [s.hostile.size()]
	print("CARD_AUDIT_SNAPSHOT:"+JSON.stringify(result))
	quit()
