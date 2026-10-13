extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
func _initialize() -> void: call_deferred("snapshot")
func fresh(kind: int, phase: int = 1) -> Array:
	var s := State.new(); s.setup(root.get_node("App").source_catalog,77); s.surge_time = 300.0 # source SPIKE_TIME
	s.elapsed = 320; s.spawning = false; s.player = Vector2(900,320)
	s.hp = 1000000; s.max_hp = s.hp; s.shield = 0; s.invincible = 100
	var e: Dictionary = s.BossFlow.begin(s,kind)
	e.pos = Vector2(300,320); e.speed = 0; e.velocity = Vector2.ZERO
	e.phase = phase; e.screen_time = 3; e.age = 2.7
	e.attack = 100; e.special_timer = INF; e.summon_timer = INF; e.mid_barrage_timer = INF
	return [s,e]
func snapshot() -> void:
	var result := {}
	for kind in [13,14]:
		for pattern in ([0,2] if kind == 13 else [0,1,3,4]):
			var pair := fresh(kind); var s: RefCounted = pair[0]; var e: Dictionary = pair[1]
			e.boss_pattern = pattern; e.warning = 0.001; e.aim = s.player
			s.tick(0.01,Vector2.ZERO,s.player,false)
			var queues: Array = []
			for v: Dictionary in s.pending_boss_volleys:
				queues.append([v.delay,v.angles.map(func(a: float) -> Array: return [cos(a),-sin(a)])])
			var beams: Array = []
			for h: Dictionary in s.boss_hazards: beams.append([h.from.x,720-h.from.y,h.to.x,720-h.to.y,h.delay])
			result["geometry_%d_%d" % [kind,pattern]] = [queues,beams]
	for kind in [13,14]:
		for cycle in [0,1,2]:
			var pair := fresh(kind); var s: RefCounted = pair[0]; var e: Dictionary = pair[1]
			e.core_cycle = cycle; e.special_timer = 0; e.overdrive_timer = 5
			s.tick(0.1,Vector2.ZERO,s.player,false)
			result["overdrive_%d_%d" % [kind,cycle]] = [e.attack,e.special_timer,e.core_cycle,e.overdrive_timer]
	for slow in [0.0,0.7]:
		var pair := fresh(13,2); var s: RefCounted = pair[0]; var e: Dictionary = pair[1]
		s.stats.slow = slow; e.mid_barrage_timer = 0
		s.tick(0.01,Vector2.ZERO,s.player,false)
		result["continuous_%.1f" % slow] = s.hostile.map(func(b: Dictionary) -> Array: return [b.velocity.x,-b.velocity.y])
	for kind in [13,14]:
		for slow in [0.0,0.7]:
			var pair := fresh(kind); var s: RefCounted = pair[0]; var e: Dictionary = pair[1]
			e.special_timer = 6; e.summon_timer = 5; e.screen_time = 3; s.stats.slow = slow
			for frame in 180: s.tick(1.0/60,Vector2.ZERO,s.player,false)
			result["clocks_%d_%.1f" % [kind,slow]] = [e.special_timer,e.attack,e.summon_timer,e.age,e.screen_time]
	var intro_pair := fresh(13)
	var intro_state: RefCounted = intro_pair[0]; var intro_boss: Dictionary = intro_pair[1]
	intro_state.boss_intro = 2.2; intro_state.invincible = 2.5; intro_boss.special_timer = 6
	for index in 3:
		intro_state.advance_frame([0.5,2.0,1.0/60][index],Vector2.LEFT,intro_boss.pos,false)
		result["intro_%d" % index] = [intro_state.boss_intro,intro_state.elapsed,
			intro_state.player.x,720-intro_state.player.y,intro_state.invincible,intro_boss.age,intro_boss.attack,intro_boss.special_timer]
	for kind in [13,14]:
		for revive in [0,1]:
			var pair := fresh(kind,2 if kind == 13 else 3)
			var s: RefCounted = pair[0]; var e: Dictionary = pair[1]
			e.hp = 1; s.hp = 1; s.shield = 0; s.stats.shield = 0; s.invincible = 0; s.stats.revive = revive
			s.fire_bullet(e.pos,Vector2.RIGHT,10)
			s.hostile.append({"pos":s.player,"velocity":Vector2.ZERO,"age":0.0,"radius":5.0,"damage":100.0,"source":kind})
			s.tick(0,Vector2.ZERO,s.player,false)
			if s.dying: s.finish() # Same as the Python side: compare the final record.
			result["mutual_%d_%d" % [kind,revive]] = [s.kills,s.score,s.discovered.has(kind),s.over]
	print("BOSS_INTEGRATION_SNAPSHOT:"+JSON.stringify(result))
	quit()
