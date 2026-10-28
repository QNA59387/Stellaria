extends SceneTree
## Diagnostic probe (2026-10-28 review, no assertions): Piercer's direct lance damage vs its built-in seekers, next to Orion.
## No cards; single stationary target DPS over 20 s and time to clear 10/30/60 stationary enemies. Damage is split by source.
const State = preload("res://scripts/core/run_state.gd")

func _initialize() -> void: call_deferred("run")

func fresh(ship: String, seeker: bool, lance_scale: float) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 28102028)
	s.apply_ship(ship)
	if not seeker: s.stats["seeker"] = 0.0
	s.spawning = false; s.treasure_next = INF
	s.player = Vector2(640, 620); s.hp = 1e9; s.max_hp = 1e9
	s.set_meta("lance_scale", lance_scale)
	return s

func place(s: RefCounted, count: int, hp: float) -> Array:
	var layout := []
	for i in count:
		var at := Vector2(240 + (i % 10) * 80, 140 + int(i / 10) * 55)
		var e: Dictionary = s.spawn_enemy(at, 0)
		e.hp = hp; e.max_hp = hp
		layout.append([e, at])
	return layout

func step(s: RefCounted, layout: Array, dt: float) -> void:
	for pair: Array in layout: pair[0].pos = pair[1] # stationary targets
	s.hostile.clear()
	s.tick(dt, Vector2.ZERO, Vector2(640, 100), true)

func split(s: RefCounted) -> String:
	var lance := 0.0
	var summon := 0.0
	for key: String in s.damage_book:
		if key == "seeker": summon += float(s.damage_book[key])
		else: lance += float(s.damage_book[key])
	return "direct %.0f / seeker %.0f (%.0f%%)" % [lance, summon, 100.0 * summon / maxf(1.0, lance + summon)]

func run() -> void:
	var cases := [["orion", false], ["piercer", true], ["piercer", false]]
	for c: Array in cases:
		var label := "%s%s" % [c[0], "" if c[1] or c[0] != "piercer" else " (no seekers)"]
		var s := fresh(c[0], c[1], 1.0)
		var layout := place(s, 1, 1e9)
		for f in 1200: step(s, layout, 1.0 / 60.0)
		print("%s single DPS %.1f  %s" % [label, s.total_damage / 20.0, split(s)])
		for n: int in [10, 30, 60]:
			s = fresh(c[0], c[1], 1.0)
			layout = place(s, n, 220.0)
			var t := 0.0
			while t < 90.0 and s.enemies.any(func(e: Dictionary) -> bool: return e.hp > 0):
				step(s, layout.filter(func(p: Array) -> bool: return p[0].hp > 0), 1.0 / 60.0)
				t += 1.0 / 60.0
			print("%s crowd %d: %.1f s  %s" % [label, n, t, split(s)])
	quit(0)
