extends SceneTree
## Infected vs plain, kind by kind (2026-10-30 user: find the infected meteors that are too strong or too weak): one meteor 300 px from a
## ship that strafes and does not shoot, 20 s at 5 min in; damage dealt to the ship per second (health + shield), the meteor's health,
## and extra meteors it brought. Three seeds averaged (not in the suite).
const State = preload("res://scripts/core/run_state.gd")
func _initialize() -> void: call_deferred("go")
func fight(kind: int, infected: bool, seed: int) -> Array:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, seed)
	s.spawning = false; s.treasure_next = INF; s.elapsed = 300.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.player = Vector2(640, 520)
	var e: Dictionary = s.spawn_test_enemy(kind, infected)
	if e.is_empty(): return []
	e.pos = Vector2(640, 220); e.entered = true
	var hp := float(e.max_hp)
	var before := float(s.damage_taken) + float(s.shield_absorbed)
	var most := 1
	for f in 1200:
		s.advance_frame(1.0 / 60.0, Vector2(sin(f * 0.02), 0), s.player + Vector2(0, -300), false)
		if s.cards.size() > 0: s.cards.clear()
		most = maxi(most, s.enemies.size())
	return [(float(s.damage_taken) + float(s.shield_absorbed) - before) / 20.0, hp, most - 1]
func go() -> void:
	var probe := State.new()
	probe.setup(root.get_node("App").source_catalog, 1)
	var rows: Array = []
	for kind: int in probe.INFECTED_KINDS:
		var acc := {true: [0.0, 0.0, 0], false: [0.0, 0.0, 0]}
		for inf: bool in [false, true]:
			for seed in [11, 22, 33]:
				var r := fight(kind, inf, seed)
				if r.is_empty(): continue
				acc[inf][0] += float(r[0]) / 3.0; acc[inf][1] += float(r[1]) / 3.0; acc[inf][2] = maxi(int(acc[inf][2]), int(r[2]))
		var name := String(probe.meteors[kind].get("name", kind))
		print("BAL %-6s plain dps=%6.1f hp=%7.0f adds=%d | infected dps=%6.1f hp=%8.0f adds=%d | dps x%.1f" % [name, acc[false][0], acc[false][1], acc[false][2], acc[true][0], acc[true][1], acc[true][2], acc[true][0] / maxf(0.1, acc[false][0])])
	quit()
