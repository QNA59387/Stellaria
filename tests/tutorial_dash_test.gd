extends SceneTree
## The tutorial's dash step counts dashes (RunState.dashes), so it moves on for every ship -- also 팬텀, whose blink has no
## dash_time (2026-12-12 review: it stayed on 4/9). Headless.
const State = preload("res://scripts/core/run_state.gd")
const Tutorial = preload("res://scripts/ui/tutorial.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")

func verify() -> void:
	for ship: String in ["orion", "phantom", "swift"]:
		var s := State.new()
		s.setup(root.get_node("App").source_catalog, 11)
		s.apply_ship(ship)
		s.spawning = false; s.treasure_next = INF
		s.player = Vector2(640, 560)
		var tutorial := Tutorial.new()
		tutorial.start(s)
		tutorial._enter(Tutorial.DASH)
		tutorial.update(1.0 / 60.0)
		check(tutorial.step == Tutorial.DASH, "%s: waits on the dash step" % ship)
		check(s.try_dash(Vector2(1, 0), Vector2(640, 300)), "%s: a dash" % ship)
		for f in 3:
			s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 300), false)
			tutorial.update(1.0 / 60.0)
		check(tutorial.step == Tutorial.DODGE, "%s: the dash moves the tutorial on (step %d)" % [ship, tutorial.step])
	print("TUTORIAL_DASH checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
