extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Boss = preload("res://scripts/combat/boss_flow.gd")
func _initialize() -> void: call_deferred("snapshot")
func fresh(kind: int, phase: int = 1) -> Array:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,77); s.surge_time = 300.0 # source SPIKE_TIME
	s.elapsed = 180 if kind == 13 else 320; s.spawning = false
	s.player = Vector2(900,320)
	var e: Dictionary = Boss.begin(s,kind)
	e.pos = Vector2(300,320); e.velocity = Vector2.ZERO; e.speed = 0
	e.phase = phase; e.screen_time = 3; e.attack = 0; e.warning = 0; e.dash = 0
	e.mid_barrage_timer = INF
	e.special_timer = INF; e.summon_timer = INF
	return [s,e]
func release(s: RefCounted, e: Dictionary, warning: float) -> void:
	Boss.step(s,e,0,0)
	s.elapsed += warning+0.001
	Boss.step(s,e,0,warning+0.001)
func queue_shape(s: RefCounted) -> Array:
	var delays: Array = []; var counts: Array = []
	for volley: Dictionary in s.pending_boss_volleys:
		delays.append(volley.delay); counts.append(volley.angles.size())
	return [delays,counts]
func snapshot() -> void:
	var result := {}
	for pattern in 3:
		var pair := fresh(13); var s: RefCounted = pair[0]; var e: Dictionary = pair[1]
		e.boss_pattern = pattern; release(s,e,0.95)
		result["mid_%d" % pattern] = [e.dash,e.velocity.length(),s.boss_hazards.size(),queue_shape(s),e.attack,e.boss_pattern]
		if pattern == 0:
			result.mid_lasers = s.boss_hazards.map(func(h: Dictionary) -> Array: return [h.delay,h.width,h.damage])
	for pattern in 5:
		var pair := fresh(14); var s: RefCounted = pair[0]; var e: Dictionary = pair[1]
		e.boss_pattern = pattern; release(s,e,0.8)
		result["final_%d" % pattern] = [e.dash,e.velocity.length(),queue_shape(s),e.attack,e.boss_pattern]
	for phase in [1,2,3]:
		var pair := fresh(14,phase); var s: RefCounted = pair[0]; var e: Dictionary = pair[1]
		release(s,e,0.8)
		# Boss redesign v2 replaced the per-phase volley with the pattern library; 0 when none is queued.
		result["final_phase_%d" % phase] = [s.pending_boss_volleys[0].angles.size() if not s.pending_boss_volleys.is_empty() else 0,e.attack]
	print("BOSS_ATTACK_SNAPSHOT:"+JSON.stringify(result))
	quit()
