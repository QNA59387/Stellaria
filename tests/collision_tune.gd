extends SceneTree
## Tuning the collision gap (2026-10-24): the ship keeps flying into one meteor for 3 s; per gap, how many exchanges happen and
## how often the ship is actually touching. Prints one line per gap.
##   godot --headless --path . -s tests/collision_tune.gd
const State = preload("res://scripts/core/run_state.gd")

func _initialize() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/source_catalog.json"))
	for gap: float in [0.1, 0.15, 0.2, 0.3, 0.4]:
		for kind: int in [0, 2, 10]:
			var s: RefCounted = State.new()
			s.setup(catalog, 3)
			s.spawning = false
			s.collide_gap = gap
			s.player = Vector2(400, 400)
			var e: Dictionary = s.spawn_enemy(Vector2(520, 400), kind)
			e.hp = 1.0e9; e.max_hp = 1.0e9
			var counter := [0]
			s.damaged.connect(func(_at: Vector2, amount: float, _tag: String, id: int, _l: bool) -> void: if id == int(e.id) and amount > 0.0: counter[0] += 1)
			var rams := 0
			var touching := 0
			var frames := 180
			var last_hp: float = e.hp
			for f in frames:
				s.invincible = 99.0 # count the exchanges, not the ship's health
				s.advance_frame(1.0 / 60.0, Vector2(e.pos - s.player).normalized(), e.pos, false)
				last_hp = e.hp
				if s.player.distance_to(e.pos) < float(e.radius) + 9.0: touching += 1
			rams = counter[0]
			print("GAP %.2f kind %d: %d exchanges in 3 s, touching %d%% of frames" % [gap, kind, rams, roundi(100.0 * touching / frames)])
	quit()
