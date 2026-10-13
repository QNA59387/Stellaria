extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Special = preload("res://scripts/combat/boss_special.gd")
func _initialize() -> void: call_deferred("snapshot")
func fresh(kind: int, phase: int = 1) -> Array:
	var s := State.new(); s.setup(root.get_node("App").source_catalog,77); s.surge_time = 300.0 # source SPIKE_TIME
	s.elapsed = 180 if kind == 13 else 320; s.spawning = false
	s.player = Vector2(900,320); s.velocity = Vector2(70,-35); s.shield = 0
	var e: Dictionary = s.BossFlow.begin(s,kind)
	e.pos = Vector2(300,320); e.speed = 0; e.phase = phase; e.special_timer = 0
	e.attack = 100; e.screen_time = 3; s.invincible = 0
	return [s,e]
func hazards(s: RefCounted) -> Array:
	return s.boss_hazards.map(func(h: Dictionary) -> Array: return [h.from.x,720-h.from.y,h.to.x,720-h.to.y,h.delay,h.damage,h.width])
func snapshot() -> void:
	var result := {}
	for kind in [13,14]:
		for phase in ([1,2] if kind == 13 else [1,2,3]):
			var pair := fresh(kind,phase); var s: RefCounted = pair[0]; var e: Dictionary = pair[1]
			var c := Special.core(s,e)
			result["core_%d_%d" % [kind,phase]] = [c.hp,c.life,c.radius,e.special_lock]
			var before: float = e.hp; Special.hit_core(s,c,c.hp)
			result["break_%d_%d" % [kind,phase]] = [before-e.hp,e.special_lock,e.phase_flash,s.total_damage]
	for phase in [1,2]:
		var pair := fresh(13,phase); var s: RefCounted = pair[0]; var e: Dictionary = pair[1]
		Special.special(s,e,0,true)
		result["marks_%d" % phase] = s.boss_marks.map(func(m: Dictionary) -> Array: return [m.pos.x,720-m.pos.y,m.radius,m.delay,m.damage])
		result["rays_%d" % phase] = hazards(s)
		result["special_timer_13_%d" % phase] = e.special_timer
		Special.summon(s,e)
		result["summons_%d" % phase] = s.boss_summons.map(func(m: Dictionary) -> Array: return [m.pos.x,720-m.pos.y,m.delay])
		Special.advance(s,0.7)
		var child: Dictionary = s.enemies[1]
		result["tether_%d" % phase] = [child.speed,child.velocity.length(),s.boss_hazards[-1].delay,s.boss_hazards[-1].damage,s.boss_hazards[-1].width]
	for variant in 3:
		var pair := fresh(14); var s: RefCounted = pair[0]; var e: Dictionary = pair[1]
		e.boss_pattern = variant; Special.special(s,e,0,true)
		result["layout_%d" % variant] = hazards(s)
	for phase in [1,2,3]:
		var pair := fresh(14,phase); var s: RefCounted = pair[0]; var e: Dictionary = pair[1]
		e.core_cycle = 1; Special.special(s,e,0,true)
		result["homing_%d" % phase] = s.hostile.map(func(b: Dictionary) -> Array: return [b.velocity.x,-b.velocity.y,b.damage,b.homing_timer])
		result["special_timer_14_%d" % phase] = e.special_timer
	for count in [1,2]:
		var pair := fresh(14); var s: RefCounted = pair[0]; var e: Dictionary = pair[1]
		Special.rotating(s,e,count); s.BossFlow.advance_attacks(s,2)
		result["rotating_%d" % count] = hazards(s)
	var pair := fresh(13); var s: RefCounted = pair[0]; var e: Dictionary = pair[1]
	e.core_cycle = 1; Special.special(s,e,0,true)
	var warp: Dictionary = s.boss_teleports[0]
	result.warp = [warp.pos.x,720-warp.pos.y,warp.life]
	Special.advance(s,0.95); result.warp_landed = [e.pos.x,720-e.pos.y,s.boss_teleports.size()]
	pair = fresh(14,3); s = pair[0]; e = pair[1]; s.boss_arena_radius = 700
	Special.advance(s,1); result.arena = [s.boss_arena_radius]
	Special.core(s,e); Special.advance(s,1); result.arena.append(s.boss_arena_radius)
	Special.advance(s,7); result.expiry = [e.overdrive_timer,e.special_timer,e.attack,e.special_lock]
	print("BOSS_SPECIAL_SNAPSHOT:"+JSON.stringify(result))
	quit()
