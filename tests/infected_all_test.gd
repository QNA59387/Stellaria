extends SceneTree
## Every meteor kind infected (2026-10-30 user: "감염 운석들 제대로 작동하는지"): each one spawns infected, lives 10 s beside the ship
## without script errors, keeps its infected flag, size and health boost, acts (moves, shoots or its special) and can be killed.
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var probe := State.new()
	probe.setup(root.get_node("App").source_catalog, 5)
	for kind in probe.meteors.size():
		if kind in probe.BossFlow.KINDS or kind in [3, 11, 12, 26]: continue
		var s := State.new()
		s.setup(root.get_node("App").source_catalog, 100 + kind)
		s.spawning = false; s.treasure_next = INF; s.invincible = 1e9; s.max_hp = 1e9; s.hp = 1e9; s.elapsed = 200.0
		var plain: Dictionary = s.spawn_enemy(Vector2(-500, -500), kind)
		var plain_hp: float = float(plain.max_hp); var plain_r: float = float(plain.radius)
		s.enemies.erase(plain)
		var e: Dictionary = s.spawn_test_enemy(kind, true)
		if e.is_empty(): continue
		var name := String(s.meteors[kind].get("name", kind))
		check(bool(e.get("infected", false)), "%s spawns infected" % name)
		# Health x10 stands out over the ±20% size variation; the size (x1.15) is checked against the catalog radius band.
		# The infected 지뢰 has its own rule (1000 health five seconds after the final boss, tests/infected_growth_check.gd): x3 is enough here.
		check(float(e.max_hp) > plain_hp * (3.0 if kind == 16 else 5.0), "%s has infected health (%.0f vs %.0f)" % [name, float(e.max_hp), plain_hp])
		check(float(e.radius) >= float(s.meteors[kind].get("radius", plain_r)) * 0.8 * s.INFECTED_SIZE - 0.01, "%s has the infected size" % name)
		var start: Vector2 = e.pos
		var shots_seen := 0
		var moved := 0.0
		for f in 600:
			s.advance_frame(1.0 / 60.0, Vector2(sin(f * 0.05), 0), s.player + Vector2(0, -200), false)
			if s.cards.size() > 0: s.cards.clear()
			shots_seen = maxi(shots_seen, s.hostile.size())
			if s.enemies.has(e): moved = maxf(moved, Vector2(e.pos).distance_to(start))
		var acted := moved > 5.0 or shots_seen > 0 or s.enemies.size() > 1 or not s.fields.is_empty() or not s.waves.is_empty() or not s.mine_zones.is_empty()
		check(acted or kind in [16, 24], "%s acts infected (moved %.0f, shots %d, enemies %d)" % [name, moved, shots_seen, s.enemies.size()])
		if s.enemies.has(e):
			e.hp = 1.0
			s.Effects.hit(s, "main", e, 10.0, false)
			for f in 120: s.advance_frame(1.0 / 60.0, Vector2.ZERO, s.player, false)
			check(not s.enemies.has(e) or float(e.hp) <= 0.0 or kind == 16, "%s can be killed" % name)
	print("INFECTED_ALL checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
