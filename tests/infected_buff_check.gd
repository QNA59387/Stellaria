extends SceneTree
## The infected 단발 / 연사 / 산탄 patterns (2026-10-30 user): 단발's big shot bursts into eight near the ship, every third 연사 shot
## leads the ship, 산탄's lanes stop after 0.6 s and come back at the ship. Headless.
const State = preload("res://scripts/core/run_state.gd")
var failures := 0
func _initialize() -> void: call_deferred("go")
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: failures += 1
func arena(kind: int) -> Array:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 5)
	s.spawning = false; s.treasure_next = INF; s.elapsed = 300.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.player = Vector2(640, 560)
	var e: Dictionary = s.spawn_test_enemy(kind, true)
	e.pos = Vector2(640, 200); e.entered = true
	return [s, e]
func go() -> void:
	# 단발
	var a := arena(6)
	var s: RefCounted = a[0]
	var burst := 0
	for f in 900:
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, s.player + Vector2(0, -300), false)
		if s.cards.size() > 0: s.cards.clear()
		var small := 0
		for b: Dictionary in s.hostile:
			if int(b.get("source", -1)) == 6 and float(b.radius) <= 6.01: small += 1
		burst = maxi(burst, small)
	check(burst >= 8, "infected 단발 bursts into eight (%d small shots seen)" % burst)
	# 연사
	a = arena(7)
	s = a[0]
	for f in 600:
		s.advance_frame(1.0 / 60.0, Vector2(1, 0) if (f / 90) % 2 == 0 else Vector2(-1, 0), s.player + Vector2(0, -300), false)
		if s.cards.size() > 0: s.cards.clear()
	check(int(a[1].get("rapid_count", 0)) >= 3, "infected 연사 counts its shots (%d)" % int(a[1].get("rapid_count", 0)))
	# 산탄
	a = arena(8)
	s = a[0]
	var stopped := false
	var back := false
	for f in 900:
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, s.player + Vector2(0, -300), false)
		if s.cards.size() > 0: s.cards.clear()
		for b: Dictionary in s.hostile:
			if not b.has("regroup"): continue
			if b.has("regroup_speed") and not bool(b.get("regrouped", false)) and Vector2(b.velocity).length() < 0.01: stopped = true
			if bool(b.get("regrouped", false)):
				var to_ship: Vector2 = Vector2(b.pos).direction_to(s.player)
				if Vector2(b.velocity).normalized().dot(to_ship) > 0.9: back = true
	check(stopped, "infected 산탄 lanes stop after 0.6 s")
	check(back, "infected 산탄 lanes fly back at the ship")
	print("INFECTED_BUFF failures=%d" % failures)
	quit(1 if failures > 0 else 0)
