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
	var pair := on_second_bar(500.0)
	var s: RefCounted = pair[0]
	var e: Dictionary = pair[1]
	check(absf(Finale.recent_dps(s, e) - 500.0) < 1.0, "recent damage per second over the last 10 s")
	s.hostile.append({"pos": Vector2(10, 10), "velocity": Vector2.ZERO, "damage": 1.0, "radius": 4.0})
	e.hp = 0.0
	s.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
	check(s.enemies.has(e) and is_equal_approx(e.hp, 1.0) and Finale.active(e) and s.final_boss_defeated_at < 0.0, "second bar empty: held at 1, the last stand starts, not a defeat")
	check(s.hostile.is_empty() and s.boss_time_scale < 1.0 and s.boss_flash > 0.0, "shots cleared, slow motion and a flash")
	var before: float = e.hp
	CardEffects.damage(s, e, 999.0)
	check(is_equal_approx(e.hp, before), "the boss cannot be hurt during the last stand")
	tick(s, 2.4)
	check(Vector2(e.pos).distance_to(Finale.CENTER) < 1.0, "it moves to the centre")
	var crystals: Array = Finale.crystals(s, e)
	check(crystals.size() == 5, "five crystals")
	check(crystals.all(func(c: Dictionary) -> bool: return absf(float(c.max_hp) - 800.0) < 8.0), "crystal health = recent DPS x 1.6 (about 800 at 500 DPS)")
	check(is_equal_approx(Vector2(crystals[0].pos).distance_to(Finale.CENTER), Finale.RING) and Vector2(crystals[0].pos).y < Finale.CENTER.y, "on a ring of 230, the first straight up")

	# Left alone: every crystal heals 750 every 2 s for 10 s, to the cap.
	pair = on_second_bar(500.0)
	s = pair[0]; e = pair[1]
	e.hp = 0.0
	s.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
	tick(s, 1.7)
	before = e.hp
	tick(s, 2.05)
	check(is_equal_approx(e.hp - before, 5.0 * 750.0), "five crystals heal 5 x 750 every 2 s")
	tick(s, 9.0)
	check(Finale.crystals(s, e).is_empty() and not Finale.active(e) and is_equal_approx(e.hp, e.max_hp), "left alone: full health after 10 s, the crystals fade and the fight goes on")
	e.hp = 0.0
	s.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
	check(not s.enemies.has(e) and s.final_boss_defeated_at >= 0.0, "the last stand happens once: the next empty bar kills it")

	# Simulation (design 6.5): break the crystals one after another at the recent DPS; order by
	# position, nearest-first or farthest-first makes no difference to the heal count.
	for dps: float in [300.0, 800.0, 2000.0]:
		for order: String in ["clockwise", "reverse"]:
			pair = on_second_bar(dps)
			s = pair[0]; e = pair[1]
			e.hp = 0.0
			s.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
			while Finale.crystals(s, e).is_empty() and Finale.active(e): s.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
			var start: float = e.hp
			var targets: Array = Finale.crystals(s, e)
			if order == "reverse": targets.reverse()
			for crystal: Dictionary in targets:
				while crystal.hp > 0 and Finale.active(e):
					CardEffects.damage(s, crystal, dps / 60.0)
					s.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
			s.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false) # the last crystal is cleared at the end of its tick
			var healed: float = (e.hp - start) / e.max_hp
			# At low damage the crystals' 600 minimum takes longer to break, so more gets through.
			var ceiling := 0.55 if dps * 1.6 >= Finale.CRYSTAL_MIN_HEALTH else 0.85
			check(healed >= 0.40 and healed <= ceiling, "DPS %d, %s: fastest breaking lets about half through (%.0f%%)" % [int(dps), order, healed * 100.0])
			check(float(e.weak) > 0.0 and is_equal_approx(float(e.weak_mult), 1.5), "DPS %d, %s: all broken: stunned with 1.5x damage" % [int(dps), order])

	print("BOSS_FINALE: ", "PASS" if failures == 0 else "FAIL", " (", checks, " checks, ", failures, " failures)")
	quit(0 if failures == 0 else 1)
