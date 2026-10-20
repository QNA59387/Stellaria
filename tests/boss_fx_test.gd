extends SceneTree
## Boss redesign W2 (docs/ai/BOSS_DESIGN.md): shared presentation — time control, flash, charge
## darkening and music duck, transformation frame, body animation slots.
const State = preload("res://scripts/core/run_state.gd")
const BossFx = preload("res://scripts/combat/boss_fx.gd")
const CardEffects = preload("res://scripts/combat/card_effects.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 4242)
	s.spawning = false
	return s

func verify() -> void:
	# --- Time control ---
	var s := fresh()
	check(is_equal_approx(BossFx.scale_frame(s, 0.1), 0.1), "no effect: full time")
	BossFx.set_time(s, 0.6, 0.25)
	check(is_equal_approx(BossFx.scale_frame(s, 0.1), 0.025) and is_equal_approx(s.boss_time_left, 0.5), "slow motion plays a quarter of real time and counts down in real time")
	BossFx.set_time(s, 0.3, 0.5)
	check(is_equal_approx(s.boss_time_scale, 0.25), "a weaker time effect does not replace a stronger one")
	BossFx.set_time(s, 0.2, 0.0)
	check(is_equal_approx(BossFx.scale_frame(s, 0.1), 0.0), "a freeze replaces slow motion")
	check(is_equal_approx(BossFx.scale_frame(s, 0.25), 0.15), "the frame part after the effect ends runs at full speed")
	check(s.boss_time_left == 0.0 and is_equal_approx(BossFx.scale_frame(s, 0.1), 0.1), "effect over")

	# --- Flash and charge ---
	BossFx.flash(s, 0.4)
	check(is_equal_approx(BossFx.flash_strength(s), 1.0), "flash starts full")
	BossFx.advance(s, 0.2)
	check(is_equal_approx(BossFx.flash_strength(s), 0.5), "flash fades in real time")
	BossFx.charge(s, 1.0)
	for i in 3: BossFx.advance(s, 0.1)
	check(BossFx.edge_alpha(s) > 0.3 * BossFx.CHARGE_EDGE_ALPHA and BossFx.music_duck_db(s) < 0.0, "charge darkens the edges and lowers the music, fading in")
	for i in 5: BossFx.advance(s, 0.1)
	check(is_equal_approx(BossFx.edge_alpha(s), BossFx.CHARGE_EDGE_ALPHA) and is_equal_approx(BossFx.music_duck_db(s), -6.0), "full charge: edge alpha 0.35, music -6 dB")
	for i in 6: BossFx.advance(s, 0.1)
	check(is_equal_approx(s.boss_charge_level, 0.0) and BossFx.music_duck_db(s) == 0.0, "after the telegraph the screen and music return")

	# --- Phase change: freeze, flash, body animation, roar ---
	s = fresh()
	var events: Array = []
	s.event.connect(func(kind: String) -> void: events.append(kind))
	var boss: Dictionary = s.BossFlow.begin(s, 13)
	s.boss_intro = 0.0
	boss.screen_time = 0.0
	boss.hp = boss.max_hp * 0.49
	s.BossFlow.step(s, boss, 0.016, 0.016)
	check(int(boss.phase) == 2 and is_equal_approx(s.boss_time_left, 0.8) and s.boss_time_scale == 0.0, "mid boss phase 2 freezes the world for 0.8 s")
	check(BossFx.playing(boss) == "phase_up" and s.boss_flash > 0.0 and events.has("boss_roar"), "phase change plays its body animation, a flash and a roar")
	var before: float = s.elapsed
	s.advance_frame(0.5, Vector2.ZERO, Vector2.ZERO, false)
	check(is_equal_approx(s.elapsed, before), "nothing moves during the freeze")
	var swollen: float = BossFx.pose(boss).scale
	check(swollen > 1.0 and float(BossFx.pose(boss).crack) > 0.0, "the body swells and its shell cracks during the phase change")
	s.advance_frame(0.5, Vector2.ZERO, Vector2.ZERO, false)
	check(s.elapsed > before, "the world runs again after the freeze")
	s.advance_frame(0.5, Vector2.ZERO, Vector2.ZERO, false)
	check(BossFx.playing(boss) == "" and is_equal_approx(BossFx.pose(boss).scale, 1.0), "the animation ends and the pose returns to rest")

	# --- Transformation frame ---
	s = fresh()
	boss = s.BossFlow.begin(s, 14)
	s.boss_intro = 0.0
	s.hostile.append({"pos": Vector2(100, 100), "velocity": Vector2.ZERO, "damage": 5.0, "radius": 4.0})
	BossFx.start_transform(s, boss, 3.0)
	var hp_before: float = boss.hp
	CardEffects.damage(s, boss, 500.0)
	check(BossFx.transforming(boss) and is_equal_approx(boss.hp, hp_before) and s.hostile.is_empty(), "transforming: no damage, every hostile shot cleared")
	check(float(BossFx.pose(boss).glow) >= 0.0 and float(BossFx.pose(boss).crack) >= 0.0, "transform pose present")
	for i in 31: s.BossFlow.step(s, boss, 0.1, 0.1) # the transformation counts in game time
	CardEffects.damage(s, boss, 500.0)
	check(not BossFx.transforming(boss) and boss.hp < hp_before, "after the transformation the boss takes damage again")

	# --- Death: slow motion and flash ---
	s = fresh()
	boss = s.BossFlow.begin(s, 13)
	s.BossFlow.defeated(s, boss)
	check(is_equal_approx(s.boss_time_scale, 0.25) and is_equal_approx(s.boss_time_left, 0.6) and s.boss_flash > 0.0, "killing blow: 0.6 s slow motion at 0.25 and a flash")

	# --- Animation slots ---
	var e := {"kind": 13, "radius": 40.0}
	BossFx.play(e, "phase_up", 1.0)
	check(BossFx.playing(e) == "phase_up" and is_equal_approx(BossFx.progress(e), 0.0), "play starts an animation")
	BossFx.play(e, "unknown_pattern", 1.0)
	check(BossFx.pose(e).scale == 1.0, "an animation without a pose curve leaves the body at rest")

	print("BOSS_FX: ", "PASS" if failures == 0 else "FAIL", " (", checks, " checks, ", failures, " failures)")
	quit(0 if failures == 0 else 1)
