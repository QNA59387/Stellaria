extends SceneTree
## Godot side of tests/compare_arcade_boss_codex.py. Keys and layouts mirror that script.
const State = preload("res://scripts/core/run_state.gd")
const Boss = preload("res://scripts/combat/boss_flow.gd")
const Music = preload("res://scripts/core/music_director.gd")
func _initialize() -> void: call_deferred("snapshot")

func quiet(kind: int) -> Array:
	var s := State.new(); s.setup(root.get_node("App").source_catalog,77); s.surge_time = 300.0 # source SPIKE_TIME
	s.elapsed = 320; s.spawning = false; s.treasure_next = INF; s.player = Vector2(900,320)
	s.hp = 1000000; s.max_hp = s.hp; s.shield = 0; s.invincible = 100
	var e: Dictionary = Boss.begin(s,kind)
	e.pos = Vector2(300,320); e.speed = 0; e.velocity = Vector2.ZERO
	e.screen_time = 3; e.age = 2.7; e.attack = 100
	e.special_timer = INF; e.summon_timer = INF; e.mid_barrage_timer = INF
	s.boss_intro = 0
	return [s,e]

func snapshot() -> void:
	var result := {}
	var catalog: Dictionary = root.get_node("App").source_catalog
	for kind in [13,14]:
		result["codex_%d" % kind] = Boss.codex_text(kind,String(catalog.meteors[kind].name))
	for kind in [13,14]:
		var pair := quiet(kind)
		var s: RefCounted = pair[0]; var e: Dictionary = pair[1]
		var starts: Array = []
		for percent in range(100,0,-1):
			var before := int(e.phase)
			e.hp = float(e.max_hp)*percent/100
			e.attack = 100; e.special_timer = INF; e.summon_timer = INF; e.mid_barrage_timer = INF
			s.tick(0,Vector2.ZERO,s.player,false)
			if int(e.phase) != before: starts.append(percent)
		result["phase_starts_%d" % kind] = starts
	var times := [0,59.99,60,89.99,90,119.99,120,179.99,180,239.99,240,299.99,300,359.99,360,600,660]
	var cases := {"none":[],"mid":[0,13],"final":[14,2],"both":[13,14]}
	for name: String in cases:
		var keys: Array = []
		for time: float in times:
			var s := State.new(); s.setup(catalog,77); s.surge_time = 300.0 # source SPIKE_TIME
			s.elapsed = time
			for kind: int in cases[name]: s.enemies.append({"kind":kind,"hp":1.0})
			keys.append(Music.key_for_state(s))
		result["music_"+name] = keys
	print("BOSS_CODEX_SNAPSHOT:"+JSON.stringify(result))
	quit()
