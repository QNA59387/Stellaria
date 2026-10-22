extends SceneTree
## Boss redesign W7 (docs/ai/BOSS_DESIGN.md v2 section 6): the final boss's last stand with five
## healing crystals. Includes the simulation the design asks for: three damage rates times two
## breaking orders; breaking them in turn as fast as possible must let about 50% through.
const State = preload("res://scripts/core/run_state.gd")
const Finale = preload("res://scripts/combat/boss_finale.gd")
const CardEffects = preload("res://scripts/combat/card_effects.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 5150)
	s.spawning = false
	return s

## A final boss on its second bar, the player having dealt `dps` for the last 10 s.
func on_second_bar(dps: float) -> Array:
	var s := fresh()
	var e: Dictionary = s.BossFlow.begin(s, 14)
	s.boss_intro = 0.0
	e.bar = 2; e.phase = 4; e.pos = Vector2(300, 250)
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.player = Vector2(640, 690) # clear of the centre the boss moves to
	for k in 41:
		s.elapsed = float(k) * 0.25
		s.total_damage = dps * s.elapsed
		Finale.sample_damage(s, e)
	return [s, e]

func tick(s: RefCounted, seconds: float) -> void:
	for i in int(round(seconds * 60.0)): s.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)

func verify() -> void:
	# Since 2026-10-22 (user request) there is no last stand: the evolved form's empty bar ends the fight.
	var pair := on_second_bar(500.0)
	var s: RefCounted = pair[0]
	var e: Dictionary = pair[1]
	e.hp = 0.0
	s.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
	check(not Finale.active(e) and Finale.crystals(s, e).is_empty(), "no last stand and no healing crystals")
	check(not s.enemies.has(e) and s.final_boss_defeated_at >= 0.0, "the second bar empty is the final boss's defeat")
	print("BOSS_FINALE: ", "PASS" if failures == 0 else "FAIL", " (", checks, " checks, ", failures, " failures)")
	quit(0 if failures == 0 else 1)
