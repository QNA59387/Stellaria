extends SceneTree
## Godot side of tests/compare_arcade_enemies.py (P3-01 audit). Keys and layouts mirror that script.
## Arcade (x, 340 + dy) is Godot (x, 380 - dy); y and vy are reported with the Arcade sign.
const State = preload("res://scripts/core/run_state.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")
const EnemyCombat = preload("res://scripts/combat/enemy_combat.gd")
const PLAYER := Vector2(640,380)
const KINDS := [0,1,2,3,4,5,6,7,8,9,10,11,12,15,16,17,18,19,20,21,22,23,24,25,26]
const ALL := ["x","y","vx","vy","attack","warning","alive","hostile","trails","waves","mines","prisms","enemies","damage","hits"]
const MASK := {19:["x","y","vx","vy","attack","warning","alive"],
	21:["x","y","vx","vy","attack","warning","alive","hostile","trails","waves","mines","prisms"]}
const NO_ATTACK := [0,1,2,3,10,11,12,15,20,23,24,26]
var result := {}
var catalog: Dictionary
func _initialize() -> void: call_deferred("snapshot")

func quiet(elapsed: float = 100.0, slow: float = 0.0) -> RefCounted:
	var s := State.new(); s.setup(catalog,77); s.surge_time = 300.0 # source SPIKE_TIME
	s.spawning = false; s.treasure_next = INF; s.mid_boss_spawned = true; s.final_boss_spawned = true
	s.elapsed = elapsed; s.player = PLAYER; s.hp = 1e9; s.max_hp = 1e9; s.shield = 0.0; s.invincible = 0.0
	s.stats.shield = 0.0; s.stats.slow = slow; s.stats.buff_drop = -1.0; s.stats.crit = -0.05
	s.next_xp = 1000000000000
	return s

func at(dx: float, dy: float) -> Vector2:
	return Vector2(PLAYER.x+dx,PLAYER.y-dy)

func place(s: RefCounted, kind: int, dx: float, dy: float, attack: float = 1.0, hp: float = 1e6) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at(dx,dy),kind)
	var base: Dictionary = catalog.meteors[kind]
	e.radius = float(base.radius); e.hp = hp; e.max_hp = hp; e.attack = attack; e.velocity = Vector2.ZERO; e.screen_time = 3.0
	if kind == 11:
		e.speed = 45.0; e.speed_factor = 1.0
	else:
		e.speed = float(base.speed); e.speed_factor = 0.56
	if kind == 23: e.satellites = [55.0,55.0,55.0]
	if kind == 24:
		e.treasure_lifetime = 8.0; e.velocity = Vector2(30,0)
	if kind == 26:
		e.rush_entry = at(dx,dy)
		e.pos = e.rush_entry-Vector2(1280*0.65,0)
		e.rush_stage = "approach"; e.warning = 0.0; e.dash = 0.0; e.velocity = Vector2(Special.RUSH_SPEED,0); e.aim = s.player
	return e

func tick(s: RefCounted, dt: float = 0.0) -> void:
	s.tick(dt,Vector2.ZERO,PLAYER,false)

func sample(s: RefCounted, e: Dictionary) -> Dictionary:
	var alive: bool = s.enemies.has(e) and e.hp > 0
	return {"x":e.pos.x if alive else 0.0,"y":720-e.pos.y if alive else 0.0,"vx":e.velocity.x if alive else 0.0,"vy":-e.velocity.y if alive else 0.0,
		"attack":float(e.attack) if alive else 0.0,"warning":maxf(0,float(e.get("warning",0))) if alive else 0.0,"alive":alive,
		"hostile":s.hostile.size(),"trails":s.trails.size(),"waves":s.waves.size(),"mines":s.mine_zones.size(),
		"prisms":s.prism_waves.size(),"enemies":s.enemies.size(),"damage":s.damage_taken,"hits":s.hits_taken}

func timeline(kind: int, dx: float, dy: float, seconds: float = 8.0, slow: float = 0.0, field: bool = false, elapsed: float = 100.0) -> Array:
	var s := quiet(elapsed,slow)
	var e := place(s,kind,dx,dy)
	if field: s.fields.append({"pos":e.pos,"radius":2000.0,"power":0.5,"life":1000.0})
	var out: Array = []
	var fields: Array = MASK.get(kind,ALL)
	if kind in NO_ATTACK: fields = ALL.filter(func(name: String) -> bool: return name != "attack")
	for step in int(seconds*60):
		tick(s,1.0/60)
		if (step+1) % 30 == 0:
			var values := sample(s,e)
			var row: Array = []
			for name: String in fields: row.append(values[name])
			out.append(row)
	return out

func hit_steps(kind: int, dx: float, dy: float, seconds: float = 8.0) -> Array:
	var s := quiet(); place(s,kind,dx,dy)
	var steps: Array = []
	var last := 0
	for step in int(seconds*60):
		tick(s,1.0/60)
		if s.hits_taken != last:
			steps.append(step+1); last = s.hits_taken
	return steps

func roll_frequencies(elapsed: float, live: Array = []) -> Array:
	var s := quiet(elapsed)
	for kind: int in live: place(s,kind,-300,200)
	var counts := {}
	for i in 30000:
		var kind: int = EnemyCombat.roll_kind(s)
		counts[kind] = int(counts.get(kind,0))+1
	var out: Array = []
	for kind in 27: out.append([kind,float(counts.get(kind,0))/30000.0])
	return out

func kinds_of(s: RefCounted) -> Array:
	var out: Array = []
	for e: Dictionary in s.enemies: out.append(int(e.kind))
	out.sort()
	return out

func buff_case(seconds: float, ally_dx: float) -> Array:
	var s := quiet(); var e := place(s,10,-400,200)
	var ally := place(s,0,-400+ally_dx,200,1.0,1000.0); ally.speed = 0.0
	var other := place(s,10,-400+ally_dx,230,1.0,1000.0); other.speed = 0.0
	e.speed = 0.0; e.buff_timer = 5.0; other.buff_timer = 1e9
	for i in int(seconds*60): tick(s,1.0/60)
	return [ally.hp,ally.max_hp,ally.speed_factor,other.max_hp,e.max_hp]

func shield_case(seconds: float, ally_dx: float, shots: int = 0) -> Array:
	var s := quiet(); var e := place(s,23,-400,200); e.speed = 0.0; e.support_timer = 2.0
	var ally := place(s,0,-400+ally_dx,200,1.0,1000.0); ally.speed = 0.0
	for i in int(seconds*60): tick(s,1.0/60)
	for i in shots:
		s.fire_bullet(ally.pos,Vector2.RIGHT,10.0); tick(s)
	return [ally.get("ally_shields",[]).size(),e.get("ally_shields",[]).size(),1000.0-ally.hp if shots > 0 else 0.0,s.total_damage]

func satellite_case(target: String) -> Array:
	var s := quiet(); var e := place(s,23,-400,200); e.speed = 0.0
	tick(s)
	var sat := Special.satellite_position(e,0)
	if target == "satellite": s.fire_bullet(Vector2(sat.x,sat.y),Vector2.RIGHT,10.0)
	elif target == "body": s.fire_bullet(e.pos,Vector2.RIGHT,10.0)
	elif target == "player": s.player = Vector2(sat.x,sat.y)
	s.tick(0,Vector2.ZERO,s.player,false)
	return [e.satellites,1e6-e.hp,s.bullets.size(),s.damage_taken,s.hits_taken,sat.z]

func lens_case(blocker: bool) -> Array:
	var s := quiet(); var e := place(s,15,-300,200); e.speed = 0.0
	if blocker:
		var b := place(s,0,-300,100,1.0,1e6); b.speed = 0.0
	s.fire_bullet(e.pos+Vector2(0,180),Vector2.RIGHT,10.0)
	var out: Array = []
	for step in 30:
		tick(s,1.0/60)
		if step in [9,19,29]:
			out.append([s.bullets[0].velocity.x,-s.bullets[0].velocity.y] if not s.bullets.is_empty() else null)
	return out

func death_case(kind: int, by_player: bool = true, near_player: bool = false) -> Array:
	var s := quiet()
	var e := place(s,kind,60.0 if near_player else -400.0,0.0 if near_player else 200.0,1.0,1.0)
	e.speed = 0.0
	if by_player: s.fire_bullet(e.pos,Vector2.RIGHT,10.0)
	else: e.hp = 0
	tick(s)
	return [s.kills,s.discovered.has(kind),s.enemies.size(),kinds_of(s),s.gems.size(),s.chests.size(),s.damage_taken]

func snapshot() -> void:
	catalog = root.get_node("App").source_catalog
	for kind: int in KINDS:
		result["far_%d" % kind] = timeline(kind,-400,120)
		result["near_%d" % kind] = timeline(kind,120,-40)
		result["slow_%d" % kind] = timeline(kind,-400,120,8.0,0.35)
		result["field_%d" % kind] = timeline(kind,-400,120,8.0,0.0,true)
	for kind: int in [0,6,9,12,16,18,22,25]: result["late_%d" % kind] = timeline(kind,120,-40,8.0,0.0,false,400.0)
	for kind: int in [0,4,6,9,12,16,17,18,20,22,23,25,26]:
		result["hit_steps_far_%d" % kind] = hit_steps(kind,-400,120)
		result["hit_steps_near_%d" % kind] = hit_steps(kind,120,-40)
	for row: Array in [["left_out",0,-160,340],["left_in",0,-140,340],["right_out",0,1440,340],["right_in",0,1420,340],
			["below_out",0,640,-110],["below_in",0,640,-90],["above_far",0,640,1000],
			["echo_exempt",11,-160,340],["rush_exempt",26,-160,340],["dash_left_out",4,-160,340],["treasure_left_out",24,-160,340]]:
		var s := quiet(); var e := place(s,int(row[1]),float(row[2])-640,float(row[3])-340)
		if int(row[1]) == 26:
			e.rush_stage = "chase"; e.rush_timer = 5.0; e.pos = Vector2(float(row[2]),720-float(row[3])); e.velocity = Vector2.ZERO
		tick(s)
		result["offscreen_"+String(row[0])] = [s.enemies.has(e),s.kills]
	for row: Array in [["below_out",640,-45],["below_in",640,-35],["above_out",640,775],["above_in",640,765],["left_out",-45,340],["right_out",1325,340]]:
		var s := quiet()
		s.hostile.append({"pos":Vector2(float(row[1]),720-float(row[2])),"velocity":Vector2.ZERO,"age":0.0,"radius":4.0,"damage":10.0,"source":0})
		tick(s)
		result["hostile_bounds_"+String(row[0])] = [s.hostile.size()]
	var echo_state := quiet(); var echo := place(echo_state,11,-580,0); echo.velocity = Vector2(-30,0)
	var echo_trail: Array = []
	for step in 480:
		tick(echo_state,1.0/60)
		if (step+1) % 30 == 0: echo_trail.append([echo.pos.x,720-echo.pos.y,echo.velocity.x,-echo.velocity.y,echo.echo_boost,echo.echo_boost_active])
	result.echo_wall_bounce = echo_trail
	for elapsed: int in [30,50,70,100,140,190,250,400]: result["spawn_roll_%d" % elapsed] = roll_frequencies(elapsed)
	result.spawn_roll_30_two_shooters = roll_frequencies(30,[6,7])
	result.spawn_roll_190_two_prisms = roll_frequencies(190,[17,17])
	for elapsed: int in [0,59,61,200,301,420]:
		var rows: Array = []
		for kind in 27:
			if kind in [13,14]: continue
			var s := quiet(elapsed)
			var e: Dictionary = s.spawn_enemy(Vector2(300,420),kind)
			var base: Dictionary = catalog.meteors[kind]
			var row: Array = [kind,e.hp/(float(e.radius)/float(base.radius)),e.max_hp == e.hp]
			if kind in [4,5]: row.append(float(e.speed)/float(e.speed_factor))
			if kind == 23: row.append(e.satellites)
			if kind == 21: row.append(e.attack)
			if kind == 11: row.append_array([e.speed,e.speed_factor])
			rows.append(row)
		result["spawn_stats_%d" % elapsed] = rows
	result.amplifier_before_5s = buff_case(4.9,100)
	result.amplifier_after_5s = buff_case(5.1,100)
	result.amplifier_no_restack_11s = buff_case(11.0,100)
	result.amplifier_out_of_range = buff_case(5.1,190)
	result.orbit_shield_before_2s = shield_case(1.9,80)
	result.orbit_shield_after_2s = shield_case(2.1,80)
	result.orbit_shield_out_of_range = shield_case(2.1,110)
	result.orbit_shield_absorbs_one_shot = shield_case(2.1,80,1)
	result.orbit_shield_second_shot_hits = shield_case(2.1,80,2)
	result.orbit_shield_expires = shield_case(6.5,80)
	for target: String in ["satellite","body","player","none"]: result["orbit_satellite_"+target] = satellite_case(target)
	var broken := quiet(); var orbit := place(broken,23,-400,200); orbit.speed = 0.0; orbit.satellites = [5.0,55.0,55.0]
	tick(broken)
	var sat := Special.satellite_position(orbit,0)
	broken.fire_bullet(Vector2(sat.x,sat.y),Vector2.RIGHT,10.0); tick(broken)
	broken.fire_bullet(Vector2(sat.x,sat.y),Vector2.RIGHT,10.0); tick(broken)
	result.orbit_broken_satellite_lets_shots_pass = [orbit.satellites,broken.bullets.size()]
	result.lens_pulls_shot = lens_case(false)
	result.lens_with_blocker = lens_case(true)
	var far_lens := quiet(); var lens := place(far_lens,15,-300,200); lens.speed = 0.0
	far_lens.fire_bullet(lens.pos+Vector2(250,0),Vector2.RIGHT,10.0); tick(far_lens,1.0/60)
	result.lens_out_of_range = [far_lens.bullets[0].velocity.x,-far_lens.bullets[0].velocity.y]
	for kind: int in KINDS:
		if kind == 26: continue
		result["death_%d" % kind] = death_case(kind)
	result.death_12_near_player_hurts = death_case(12,true,true)
	var crowded := quiet()
	for i in 19: place(crowded,0,-500+40*i,250)
	var splitter := place(crowded,3,-400,100,1.0,1.0)
	crowded.fire_bullet(splitter.pos,Vector2.RIGHT,10.0); tick(crowded)
	result.death_3_near_cap = [crowded.enemies.size(),kinds_of(crowded).count(1)]
	var nest := quiet()
	for i in 18: place(nest,0,-500+40*i,250)
	var hatcher := place(nest,21,-400,100); hatcher.attack = 0.0; hatcher.speed = 0.0
	tick(nest,1.0/60)
	result.hatch_respects_enemy_cap = [nest.enemies.size(),hatcher.hatch_count,hatcher.attack]
	var thrice := quiet(); hatcher = place(thrice,21,-400,100); hatcher.speed = 0.0
	var counts: Array = []
	for i in 4:
		hatcher.attack = 0.0; tick(thrice,1.0/60); counts.append([thrice.enemies.size(),hatcher.hatch_count])
	result.hatch_three_times_only = counts
	print("ENEMY_AUDIT_SNAPSHOT:"+JSON.stringify(result))
	quit()
