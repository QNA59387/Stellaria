extends SceneTree
## 스위프트 rework (2026-12-11 user): frozen enemies take +100% but three hits break the ice (a 150% burst, then 40% slower for 3 s),
## 절대영도 freezes every enemy that way, the 빙결 반사탄 perk is a right-click parry that sends shots and lasers back as homing
## ice that freezes for 1 s, and 스위프트 has its own tier 2/3 perks (냉기 궤적, 얼음 광선, 순간 동결). Headless.
const State = preload("res://scripts/core/run_state.gd")
const Freeze = preload("res://scripts/combat/freeze.gd")
const Parry = preload("res://scripts/combat/parry.gd")
const SwiftKit = preload("res://scripts/ships/swift.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh(ship: String = "swift") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 7)
	s.apply_ship(ship)
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.player = Vector2(640, 560)
	return s
func step(s: RefCounted, seconds: float, firing: bool = false) -> void:
	for f in int(round(seconds * 60.0)):
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, s.player + Vector2(0, -300), firing)
		if s.cards.size() > 0: s.cards.clear()
## A still rock with a lot of health at `at`.
func rock(s: RefCounted, at: Vector2, kind: int = 0) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, kind)
	e.max_hp = 1.0e7; e.hp = 1.0e7; e.speed = 0.0; e.entered = true
	return e
func shot_on(s: RefCounted, e: Dictionary, damage: float, extra: Dictionary = {}) -> float:
	var before: float = float(e.hp)
	var bullet := {"pos": Vector2(e.pos), "velocity": Vector2(0, -300), "damage": damage, "radius": 4.0, "hit": {}, "pierce": 0, "age": 0.0}
	bullet.merge(extra, true)
	s.Effects.impact(s, bullet, e)
	return before - float(e.hp)

func verify() -> void:
	# --- The ice rules, on their own (any ship: the ice is a state of the enemy) ---------------------------------------------
	var s := fresh("orion")
	var plain := rock(s, Vector2(300, 200))
	var cold := rock(s, Vector2(900, 200))
	var base := shot_on(s, plain, 100.0)
	check(base > 0.0, "fixture: a plain hit lands (%.1f)" % base)
	Freeze.freeze(s, cold, 5.0)
	check(Freeze.frozen(cold) and Freeze.stage(cold) == 0, "frozen with fresh ice (0 hits)")
	var first := shot_on(s, cold, 100.0)
	check(absf(first - base * 2.0) < base * 0.02, "a frozen enemy takes +100%% (%.1f vs %.1f)" % [first, base])
	check(Freeze.stage(cold) == 1, "one hit cracks the ice (stage 1)")
	shot_on(s, cold, 100.0)
	check(Freeze.stage(cold) == 2, "two hits (stage 2)")
	var third := shot_on(s, cold, 100.0)
	var burst: float = s.attack_damage() * Freeze.SHATTER_DAMAGE
	check(absf(third - (base * 2.0 + burst)) < base * 0.03, "the breaking hit lands frozen and the ice bursts for 150%% of the attack (%.1f = %.1f + %.1f)" % [third, base * 2.0, burst])
	check(not Freeze.frozen(cold) and Freeze.thawing(s, cold), "the third hit breaks the ice: thawing")
	var thawed := shot_on(s, cold, 100.0)
	check(absf(thawed - base) < base * 0.02, "after the burst hits are plain again (%.1f)" % thawed)
	check(is_equal_approx(Freeze.time_scale(s, cold), 0.6), "and it moves 40% slower")
	s.elapsed += Freeze.THAW_TIME + 0.01
	check(not Freeze.thawing(s, cold) and is_equal_approx(Freeze.time_scale(s, cold), 1.0), "the thaw ends after 3 s")
	# A freeze that runs out by itself leaves no thaw.
	var melt := rock(s, Vector2(640, 300))
	Freeze.freeze(s, melt, 1.0)
	step(s, 1.1)
	check(not Freeze.frozen(melt) and not Freeze.thawing(s, melt), "ice that melts leaves the enemy as it was")
	# A frozen enemy stands still.
	var runner: Dictionary = s.spawn_enemy(Vector2(640, 250), 0)
	runner.entered = true; runner.speed = 120.0
	Freeze.freeze(s, runner, 1.0)
	var held_at: Vector2 = runner.pos
	step(s, 0.5)
	check(Vector2(runner.pos) == held_at, "a frozen enemy does not move")

	# --- 절대영도 -----------------------------------------------------------------------------------------------------
	s = fresh("swift")
	var a := rock(s, Vector2(400, 200))
	var b := rock(s, Vector2(800, 200))
	s.ult_charge = s.Ultimates.MAX
	check(s.try_ultimate(), "fixture: 절대영도 fires")
	check(Freeze.frozen(a) and Freeze.frozen(b) and bool(a.freeze_ult), "every enemy freezes")
	var late := rock(s, Vector2(640, 260))
	step(s, 0.2)
	check(Freeze.frozen(late), "an enemy that arrives during it freezes too")
	for i in 3: shot_on(s, a, 10.0)
	check(not Freeze.frozen(a) and Freeze.thawing(s, a), "three hits break the ultimate's ice too")
	step(s, 0.5)
	check(not Freeze.frozen(a), "a broken enemy is not frozen again by the same cast")
	s.hostile.append({"pos": Vector2(640, 400), "velocity": Vector2(0, 200), "damage": 5.0, "radius": 5.0, "source": 6, "age": 0.0})
	step(s, 0.5)
	check(Vector2(s.hostile[0].pos) == Vector2(640, 400), "enemy shots stand still while it lasts")
	step(s, s.Ultimates.FREEZE_TIME)
	check(s.ult_freeze <= 0.0 and not Freeze.frozen(b) and not Freeze.frozen(late), "its ice melts when it ends")

	# --- 빙결 반사탄: the parry ------------------------------------------------------------------------------------------
	s = fresh("swift")
	check(not s.try_parry(), "no parry without the perk")
	s.stats["perk_frost_parry"] = 1.0
	var shooter := rock(s, Vector2(640, 200), 6)
	s.hostile.append({"pos": s.player + Vector2(0, -90), "velocity": Vector2(0, 150), "damage": 9.0, "radius": 5.0, "source": 6, "age": 0.0, "owner": int(shooter.id)})
	check(s.try_parry(), "right click opens the parry")
	check(s.hostile.is_empty(), "the shot near the ship is caught at once")
	var ice: Array = s.bullets.filter(func(x: Dictionary) -> bool: return x.has("home_id"))
	check(ice.size() == 1 and int(ice[0].home_id) == int(shooter.id), "it goes back as an ice shot aimed at its shooter")
	var hp_before: float = float(s.hp)
	s.hurt(50.0)
	check(float(s.hp) == hp_before, "nothing hurts the ship while the parry is open")
	var shooter_hp: float = float(shooter.hp)
	var hit_seen := false
	for f in 120:
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, s.player + Vector2(0, -300), false)
		if Freeze.frozen(shooter):
			hit_seen = true
			break
	check(hit_seen, "the ice shot reaches its shooter and freezes it")
	check(shooter_hp - float(shooter.hp) >= s.attack_damage() * Parry.SHOT_DAMAGE * 0.95, "for 300%% of the attack (%.1f)" % (shooter_hp - float(shooter.hp)))
	check(Freeze.stage(shooter) == 0, "the returned shot does not crack the ice it made")
	check(float(shooter.freeze_time) <= Parry.FREEZE_TIME + 0.001, "for a second")
	step(s, 0.6)
	check(s.parry_cd > 1.0, "a parry that caught something keeps its 2 s wait")
	# A shot that reaches the ship while the window is open is caught too; a parry that caught nothing waits 0.5 s.
	s = fresh("swift")
	s.stats["perk_frost_parry"] = 1.0
	check(s.try_parry(), "parry with nothing near")
	step(s, 0.6)
	check(s.parry_cd <= Parry.FAIL_GAP + 0.001, "an empty parry waits only 0.5 s (%.2f)" % s.parry_cd)
	step(s, 0.6)
	var gunner := rock(s, Vector2(640, 260), 6)
	s.hostile.append({"pos": s.player + Vector2(0, -260), "velocity": Vector2(0, 700), "damage": 9.0, "radius": 5.0, "source": 6, "age": 0.0, "owner": int(gunner.id)})
	check(s.try_parry(), "parry again")
	var caught := false
	for f in 30:
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, s.player + Vector2(0, -300), false)
		if s.bullets.any(func(x: Dictionary) -> bool: return x.has("home_id")):
			caught = true
			break
	check(caught, "a shot arriving during the window is sent back")
	# The shooter is dead: the ice goes to the living enemy nearest the spot it died on.
	s = fresh("swift")
	s.stats["perk_frost_parry"] = 1.0
	var gone := rock(s, Vector2(300, 200), 6)
	var near_spot := rock(s, Vector2(340, 230))
	var near_ship := rock(s, Vector2(700, 480))
	gone.hp = 0.0
	step(s, 1.0 / 60.0)
	check(s.fallen.has(int(gone.id)), "fixture: the death spot is remembered")
	s.hostile.append({"pos": s.player + Vector2(0, -60), "velocity": Vector2(0, 100), "damage": 9.0, "radius": 5.0, "source": 6, "age": 0.0, "owner": int(gone.id)})
	s.try_parry()
	var orphan: Array = s.bullets.filter(func(x: Dictionary) -> bool: return x.has("home_id"))
	check(orphan.size() == 1 and int(orphan[0].home_id) == int(near_spot.id), "a dead shooter's shot goes to the enemy nearest where it died, not the nearest to the ship")
	check(int(near_ship.id) != int(near_spot.id), "fixture: two candidates")
	# A laser meteor's beam meeting the parry goes back as a lance and stops.
	s = fresh("swift")
	s.stats["perk_frost_parry"] = 1.0
	var beamer := rock(s, Vector2(640, 220), 9)
	s.try_parry()
	beamer.aim = s.player
	beamer.laser = 0.5
	beamer.warning = 0.0
	beamer.screen_time = 5.0
	s.SpecialEnemies.step(s, beamer, 1.0 / 60.0, 1.0 / 60.0)
	var lances: Array = s.bullets.filter(func(x: Dictionary) -> bool: return bool(x.get("lance", false)))
	check(lances.size() == 1 and int(lances[0].home_id) == int(beamer.id), "the laser comes back as an ice lance at its meteor")
	check(float(beamer.laser) == 0.0, "and the beam stops")
	# A boss takes half of a returned shot.
	s = fresh("orion")
	var boss: Dictionary = s.spawn_enemy(Vector2(640, 220), 13)
	boss.max_hp = 1.0e8; boss.hp = 1.0e8
	var meteor := rock(s, Vector2(300, 220))
	var on_meteor := shot_on(s, meteor, 100.0, {"boss_share": 0.5})
	var on_boss := shot_on(s, boss, 100.0, {"boss_share": 0.5})
	check(absf(on_boss - on_meteor * 0.5) < on_meteor * 0.05, "a boss takes half of a returned shot (%.1f vs %.1f)" % [on_boss, on_meteor])

	# --- Per-ship perks ----------------------------------------------------------------------------------------------
	s = fresh("swift")
	s.perk_tier = 1; s.perk_gauge = 1000.0
	var swift_pair: Array = s.perk_choices().map(func(p: Dictionary) -> String: return String(p.id))
	check(swift_pair == ["perk_frost_parry", "perk_cold_trail"], "스위프트's second pair is its own (%s)" % str(swift_pair))
	s.perk_tier = 2
	var swift_third: Array = s.perk_choices().map(func(p: Dictionary) -> String: return String(p.id))
	check(swift_third == ["perk_ice_beam", "perk_ice_revive"], "and its third (%s)" % str(swift_third))
	var o := fresh("orion")
	o.perk_tier = 1; o.perk_gauge = 1000.0
	check(o.perk_choices().map(func(p: Dictionary) -> String: return String(p.id)) == ["perk_boomerang", "perk_bounce"], "오리온 keeps its pairs")
	s.perk_tier = 0
	check(s.perk_choices().map(func(p: Dictionary) -> String: return String(p.id)) == ["perk_dash", "perk_parry"], "the first pair is shared")

	# --- 냉기 궤적 --------------------------------------------------------------------------------------------------
	s = fresh("swift")
	s.stats["perk_cold_trail"] = 1.0
	var sitter := rock(s, Vector2(640, 520))
	s.player = Vector2(520, 560)
	for f in 48:
		s.advance_frame(1.0 / 60.0, Vector2(1, 0), s.player + Vector2(0, -300), false)
	check(not s.cold_trail.is_empty(), "flying leaves a cold trail")
	check(SwiftKit.in_trail(s, sitter.pos, float(sitter.radius)), "the trail passes the rock")
	check(s.Effects.motion_scale(s, sitter.pos, false, float(sitter.radius)) < 0.7, "an enemy on the trail is slowed")
	var trail_frozen := false
	for f in 90:
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, s.player + Vector2(0, -300), false)
		if Freeze.frozen(sitter): trail_frozen = true
	check(trail_frozen, "an enemy that stays on the trail for a second freezes")

	# --- 얼음 광선 --------------------------------------------------------------------------------------------------
	s = fresh("swift")
	s.stats["perk_ice_beam"] = 1.0
	var line_rock := rock(s, Vector2(640, 300))
	s._fire_main(s.player, Vector2.UP, 100.0, 0)
	var ice_beams: Array = s.beams.filter(func(x: Dictionary) -> bool: return bool(x.get("ice", false)))
	check(not ice_beams.is_empty(), "the shots become an ice beam")
	check(absf(float(ice_beams[0].damage) - 100.0 * SwiftKit.ICE_BEAM_DAMAGE) < 0.01 if not ice_beams.is_empty() else false, "of 110%")
	check(float(line_rock.get("chill_until", -1.0)) > float(s.elapsed), "what it touches is slowed")
	check(not s.card_compatible({"id": "x", "effect": "pierce"}), "beam rules: no pierce cards with it")

	# --- 순간 동결 --------------------------------------------------------------------------------------------------
	s = fresh("swift")
	s.stats["perk_ice_revive"] = 1.0
	s.max_hp = 100.0; s.hp = 10.0; s.shield = 0.0; s.invincible = 0.0
	var neighbour := rock(s, Vector2(700, 480))
	s.hurt(1000.0)
	check(not s.dying and is_equal_approx(s.hp, 50.0), "a fatal hit is held off at half health")
	check(is_equal_approx(s.ice_stasis, SwiftKit.STASIS_TIME), "inside the ice for 2 s")
	var frozen_at: Vector2 = s.player
	for f in 30: s.advance_frame(1.0 / 60.0, Vector2(1, 0), s.player + Vector2(0, -300), false)
	check(Vector2(s.player) == frozen_at, "the ship cannot move inside the ice")
	step(s, SwiftKit.STASIS_TIME)
	check(s.ice_stasis <= 0.0 and Freeze.frozen(neighbour), "the ice bursts and freezes the enemies around")
	s.invincible = 0.0; s.shield = 0.0; s.hp = 5.0
	s.hurt(1000.0)
	check(s.dying, "it holds off one fatal hit per 120 s")

	# --- Review fixes (2026-12-12) ------------------------------------------------------------------------------------
	# An ordinary boss beam (not rotating, clock or tether) is sent back too.
	s = fresh("swift")
	s.stats["perk_frost_parry"] = 1.0
	var mid: Dictionary = s.spawn_enemy(Vector2(640, 200), 13)
	mid.max_hp = 1.0e8; mid.hp = 1.0e8; mid.speed = 0.0
	s.boss_intro = 0.0
	var grid: Dictionary = s.BossSpecial.beam(s, mid, Vector2(640, 100), Vector2(640, 700), 0.0, 20.0, 30.0)
	check(not s.BossSpecial.persistent(s, grid, 0.0), "fixture: a plain boss beam")
	s.try_parry()
	s.BossFlow.advance_attacks(s, 1.0 / 60.0)
	check(s.bullets.filter(func(x: Dictionary) -> bool: return bool(x.get("lance", false)) and int(x.home_id) == int(mid.id)).size() == 1, "a plain boss beam comes back as a lance")
	# A 차원 추격자 frozen mid-dash (and a treasure meteor) moves on when the ice goes.
	s = fresh("swift")
	var cutter: Dictionary = s.spawn_enemy(Vector2(300, 300), 26)
	cutter.velocity = Vector2(900, 0)
	var treasure: Dictionary = s.spawn_enemy(Vector2(900, 300), 24)
	treasure.velocity = Vector2(0, 120)
	s.ult_charge = s.Ultimates.MAX
	s.try_ultimate()
	step(s, 0.5)
	check(Freeze.frozen(cutter) and Vector2(cutter.velocity) == Vector2(900, 0), "frozen, it keeps the velocity it had")
	step(s, s.Ultimates.FREEZE_TIME)
	check(not Freeze.frozen(treasure) and Vector2(treasure.velocity) == Vector2(0, 120), "when the ice goes the treasure meteor flies on")
	# A returned shot on ice it did not make: +100% and a crack; one that breaks the ice does not freeze again.
	s = fresh("swift")
	var iced := rock(s, Vector2(640, 200))
	var unfrozen := rock(s, Vector2(400, 200))
	var plain_hit := shot_on(s, unfrozen, 100.0)
	Freeze.freeze(s, iced, 5.0)
	var on_ice := shot_on(s, iced, 100.0, {"freezes": Parry.FREEZE_TIME})
	check(absf(on_ice - plain_hit * 2.0) < plain_hit * 0.03 and Freeze.stage(iced) == 1, "a returned shot on other ice gets +100%% and cracks it (%.1f)" % on_ice)
	shot_on(s, iced, 100.0)
	shot_on(s, iced, 100.0, {"freezes": Parry.FREEZE_TIME})
	check(not Freeze.frozen(iced) and Freeze.thawing(s, iced), "a returned shot that breaks the ice does not freeze it again")
	# One 얼음 광선 firing cracks the ice once, even when its bounce crosses the same enemy.
	s = fresh("swift")
	s.stats["perk_ice_beam"] = 1.0
	var high := rock(s, Vector2(640, 60))
	Freeze.freeze(s, high, 5.0)
	s._fire_main(s.player, Vector2.UP, 50.0, 0)
	check(Freeze.stage(high) == 1, "one firing, one crack (stage %d)" % Freeze.stage(high))
	# Death spots are kept by time, not by count.
	s = fresh("swift")
	s.stats["perk_frost_parry"] = 1.0
	var first_dead := rock(s, Vector2(200, 150), 6)
	var near_first := rock(s, Vector2(230, 170))
	first_dead.hp = 0.0
	step(s, 1.0 / 60.0)
	for k in 70:
		var filler := rock(s, Vector2(900 + (k % 10) * 10, 150))
		filler.hp = 0.0
		step(s, 1.0 / 60.0)
	s.hostile.append({"pos": s.player + Vector2(0, -60), "velocity": Vector2(0, 100), "damage": 9.0, "radius": 5.0, "source": 6, "age": 0.0, "owner": int(first_dead.id)})
	s.try_parry()
	var late_shot: Array = s.bullets.filter(func(x: Dictionary) -> bool: return x.has("home_id"))
	check(late_shot.size() == 1 and int(late_shot[0].home_id) == int(near_first.id), "70 deaths later the shooter's death spot is still known")
	# Hacked meteors fight for the ship: no returned ice, no trail freeze.
	s = fresh("swift")
	s.stats["perk_frost_parry"] = 1.0
	s.stats["perk_cold_trail"] = 1.0
	var gone_shooter := rock(s, Vector2(300, 200), 6)
	var ally := rock(s, Vector2(320, 210))
	ally.hacked_left = 50
	var foe := rock(s, Vector2(900, 200))
	gone_shooter.hp = 0.0
	step(s, 1.0 / 60.0)
	s.hostile.append({"pos": s.player + Vector2(0, -60), "velocity": Vector2(0, 100), "damage": 9.0, "radius": 5.0, "source": 6, "age": 0.0, "owner": int(gone_shooter.id)})
	s.try_parry()
	var to_foe: Array = s.bullets.filter(func(x: Dictionary) -> bool: return x.has("home_id"))
	check(to_foe.size() == 1 and int(to_foe[0].home_id) == int(foe.id), "a returned shot skips a hacked ally")
	# A killed 지뢰 on its fuse stands still under 절대영도 (it takes no ice, it is untargetable).
	s = fresh("swift")
	var mine: Dictionary = s.spawn_enemy(Vector2(640, 420), 16)
	mine.entered = true
	mine.hp = 0.0
	s.SpecialEnemies.arm_void_mine(mine)
	s.ult_charge = s.Ultimates.MAX
	s.try_ultimate()
	check(Freeze.held(s, mine, 1.0 / 60.0), "a dead mine is held by 절대영도")
	# 순간 동결: nothing reaches the ship in the ice, not even a lethal hit; death clears the ice.
	s = fresh("swift")
	s.stats["perk_ice_revive"] = 1.0
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0
	s.hurt(1000.0)
	check(is_equal_approx(s.ice_stasis, SwiftKit.STASIS_TIME), "fixture: in the ice")
	s.invincible = 0.0
	s.hurt(1000.0, true)
	check(not s.dying and is_equal_approx(s.hp, 50.0), "a lethal hit does nothing inside the ice")
	s.start_death()
	check(s.ice_stasis == 0.0, "dying ends the ice")
	# A frozen boss holds its queued volleys; a boss whose ult ice broke starts no pattern during the ult.
	s = fresh("swift")
	var holder: Dictionary = s.spawn_enemy(Vector2(640, 200), 13)
	holder.max_hp = 1.0e8; holder.hp = 1.0e8; holder.speed = 0.0
	s.boss_intro = 0.0
	s.pending_boss_volleys.append({"delay": 0.1, "owner": int(holder.id), "angles": [PI * 0.5]})
	Freeze.freeze(s, holder, 1.0)
	step(s, 0.5)
	check(s.pending_boss_volleys.size() == 1, "a frozen boss's volley waits")
	step(s, 1.0)
	check(s.pending_boss_volleys.is_empty(), "and goes once the ice is gone")
	print("SWIFT_FREEZE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
