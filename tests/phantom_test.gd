extends SceneTree
## 팬텀 (2026-12-12, docs/ai/MOBILE_PLAN.md + MASTER_PLAN_V2 P1-08; daggers 2026-12-13): four bouncing daggers a volley, the blink dash (line damage, 0.4 s guard,
## 4 cells), afterimages that draw fire and burst, 연속 섬광 / 암살 / 번개 잔상, 천 개의 섬광 and the perks. Headless.
const State = preload("res://scripts/core/run_state.gd")
const Phantom = preload("res://scripts/ships/phantom.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh(upgrade: String = "") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 11)
	s.apply_ship("phantom")
	s.start_upgrade = upgrade
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.stats["crit"] = -1.0
	s.player = Vector2(640, 560)
	s.stamina = s.max_stamina()
	return s
func step(s: RefCounted, seconds: float, firing: bool = true, mouse: Vector2 = Vector2(640, 300), movement: Vector2 = Vector2.ZERO) -> void:
	for f in int(round(seconds * 60.0)):
		s.advance_frame(1.0 / 60.0, movement, mouse, firing)
		if s.cards.size() > 0: s.cards.clear()
func rock(s: RefCounted, at: Vector2, hp: float = 1.0e7) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, 0)
	e.max_hp = hp; e.hp = hp; e.speed = 0.0; e.entered = true
	return e
func enemy_shot(s: RefCounted, at: Vector2, velocity: Vector2, owner: int = -1, damage: float = 1.0) -> Dictionary:
	var shot := {"pos": at, "velocity": velocity, "damage": damage, "radius": 5.0, "source": 0, "age": 0.0, "owner": owner}
	s.hostile.append(shot)
	return shot

func verify() -> void:
	# --- daggers (2026-12-13 user: four daggers "따다다당", 0.5 s, attack speed shortens both) -------------------------------
	var s := fresh()
	var m: RefCounted = s.ship_module
	check(m != null and m.own_gun(), "팬텀 throws its own daggers")
	check(is_equal_approx(s.max_stamina() / s.CELL, 4.0), "four dash cells")
	var mark := rock(s, Vector2(640, 380))
	var fired_at: Array = []
	var shots_before: int = s.shots_fired
	for f in int(0.78 * 60.0):
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(mark.pos), true)
		for k in s.shots_fired - shots_before: fired_at.append(float(f) / 60.0)
		shots_before = s.shots_fired
	check(fired_at.size() == 5, "a volley of four daggers, then the next volley (%d in 0.78 s)" % fired_at.size())
	if fired_at.size() >= 5:
		check(absf(float(fired_at[3]) - float(fired_at[0]) - 3.0 * Phantom.THROW_GAP) < 0.04, "0.07 s apart (%.2f s for the four)" % (float(fired_at[3]) - float(fired_at[0])))
		check(absf(float(fired_at[4]) - float(fired_at[3]) - Phantom.COOLDOWN) < 0.04, "0.5 s before the next volley (%.2f)" % (float(fired_at[4]) - float(fired_at[3])))
	var reach: float = 304.75 * s.velocity_scale() * float(s.ShipKits.weapon("phantom").speed) * float(s.ShipKits.weapon("phantom").life)
	check(absf(reach - 300.0) < 1.0, "reach 300 (%.0f)" % reach)
	s = fresh()
	m = s.ship_module
	s.stats["rate"] = 1.0 # attack speed x2
	mark = rock(s, Vector2(640, 380))
	step(s, 0.2, true, Vector2(mark.pos))
	check(s.shots_fired == 4 and absf(m.cooldown - Phantom.COOLDOWN / 2.0) < 0.15, "attack speed shortens the gap and the cooldown (%d thrown, cooldown %.2f)" % [s.shots_fired, m.cooldown])
	# Each dagger bounces between enemies three times, 75% each.
	s = fresh()
	m = s.ship_module
	var chain: Array = []
	for k in 5: chain.append(rock(s, Vector2(640 + 120 * k, 380)))
	s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(chain[0].pos), true)
	m.throws.clear() # just the one dagger
	step(s, 2.0, false)
	var plain_dagger: float = s.attack_damage() * float(s.ShipKits.weapon("phantom").damage)
	check(absf((chain[0].max_hp - chain[0].hp) - plain_dagger) < 0.05, "the dagger hits its target (%.2f)" % (chain[0].max_hp - chain[0].hp))
	check(range(1, 4).all(func(k: int) -> bool: return absf((chain[k].max_hp - chain[k].hp) - plain_dagger * Phantom.BOUNCE_SHARE) < 0.05), "then bounces to three more enemies for 75% each")
	check(chain[4].hp == chain[4].max_hp, "and no further")
	s = fresh()
	m = s.ship_module
	var lone := rock(s, Vector2(640, 380))
	s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(lone.pos), true)
	m.throws.clear()
	step(s, 1.0, false)
	check(absf((lone.max_hp - lone.hp) - plain_dagger) < 0.05, "alone, it does not bounce back to the same enemy")
	# --- the blink --------------------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	var on_line := rock(s, Vector2(640, 480))
	var off_line := rock(s, Vector2(800, 480))
	var cells_before: float = s.stamina
	check(s.try_dash(Vector2(0, -1), Vector2(640, 300)), "a dash")
	check(s.dashes == 1, "counted (the tutorial waits for it)")
	step(s, 1.0 / 60.0, false)
	check(absf(s.player.y - (560.0 - Phantom.BLINK)) < 1.0 and is_equal_approx(s.dash_time, 0.0), "is a blink: at once %.0f px further (%.0f)" % [Phantom.BLINK, 560.0 - s.player.y])
	check(absf((on_line.max_hp - on_line.hp) - s.attack_damage() * Phantom.BLINK_DAMAGE) < 1.0 and off_line.hp == off_line.max_hp, "what is on the line takes 250%")
	check(s.invincible >= Phantom.BLINK_GUARD - 0.001, "0.4 s untouchable")
	check(absf((cells_before - s.stamina) - s.DASH_COST) < 0.5, "one cell (a tick of regen aside)")
	check(m.images.size() == 1 and Vector2(m.images[0].pos).distance_to(Vector2(640, 560)) < 1.0, "an afterimage where it was")
	# --- afterimages burst by default; decoy lure + absorb are unlocked on SU4 (su_phantom_cross) for nearby shots only ---
	s.invincible = 0.0
	var image_at := Vector2(m.images[0].pos)
	var not_lured := enemy_shot(s, image_at + Vector2(0, 60), Vector2(0, 0))
	not_lured.velocity = Vector2(not_lured.pos).direction_to(s.player) * 300.0
	step(s, 1.0 / 60.0, false)
	check(s.hostile.has(not_lured), "without SU4 afterimage does not lure/eat shots")
	var near_image := rock(s, image_at + Vector2(50, 0))
	step(s, Phantom.IMAGE_TIME, false)
	check(m.images.is_empty() and near_image.hp < near_image.max_hp, "it bursts at the end")
	# SU4 decoy lure: lures shots closer to the afterimage than the ship, ignores far/player-closer shots!
	var s4 := fresh("su_phantom_cross")
	var m4: RefCounted = s4.ship_module
	s4.try_dash(Vector2(0, -1), Vector2(640, 300))
	step(s4, 1.0 / 60.0, false) # player now at (640, 400), afterimage at (640, 560)
	var img4 := Vector2(m4.images[0].pos)
	var close_shot := enemy_shot(s4, img4 + Vector2(0, 90), Vector2(0, 0)) # 90px from image vs 250px from ship
	close_shot.velocity = Vector2(close_shot.pos).direction_to(s4.player) * 300.0
	var far_shot := enemy_shot(s4, Vector2(640, 220), Vector2(0, 0)) # 180px from ship vs 340px from image (closer to ship!)
	far_shot.velocity = Vector2(far_shot.pos).direction_to(s4.player) * 300.0
	step(s4, 1.0 / 60.0, false)
	check(Vector2(close_shot.velocity).normalized().dot(Vector2(close_shot.pos).direction_to(img4)) > 0.99, "SU4 lures shots closer to the afterimage")
	check(Vector2(far_shot.velocity).normalized().dot(Vector2(far_shot.pos).direction_to(s4.player)) > 0.99, "SU4 does NOT lure shots closer to the ship")
	var eaten := enemy_shot(s4, img4 + Vector2(0, -12), Vector2(0, 200))
	step(s4, 0.1, false)
	check(not s4.hostile.has(eaten), "SU4 afterimage absorbs shots that touch it")
	# --- 연속 섬광 (SU1: +1 cell, +30% distance, +40% blink dmg, kill refund) ---------------------------------------------
	s = fresh("su_phantom_chain")
	m = s.ship_module
	check(is_equal_approx(s.max_stamina() / s.CELL, 5.0), "연속 섬광: five cells")
	check(absf(m.blink_reach() - Phantom.BLINK * Phantom.CHAIN_REACH_BONUS) < 0.5, "연속 섬광: blink distance +30%")
	var weak := rock(s, Vector2(640, 480), 1.0)
	var tough := rock(s, Vector2(640, 420), 5000.0)
	s.stamina = s.max_stamina()
	s.try_dash(Vector2(0, -1), Vector2(640, 300))
	step(s, 1.0 / 60.0, false)
	check(weak.hp <= 0.0 and s.stamina >= s.max_stamina() - 0.5, "a blink that kills gives its cell back")
	check(absf((tough.max_hp - tough.hp) - s.attack_damage() * Phantom.BLINK_DAMAGE * Phantom.CHAIN_DMG_BONUS) < 1.5, "연속 섬광: blink slash damage +40%")
	# --- 암살 (SU2: ALL attacks within 1.0s after blink are sure crit +100% dmg) -------------------------------------------
	s = fresh("su_phantom_assassin")
	m = s.ship_module
	var far := rock(s, Vector2(640, 60)) # out of the daggers' reach: they stay in flight to be looked at
	s.try_dash(Vector2(1, 0), Vector2(640, 300))
	step(s, 0.25, true, Vector2(far.pos))
	var sure: Array = s.bullets.filter(func(b: Dictionary) -> bool: return String(b.get("style", "")) == "phantom")
	var plain: float = s.attack_damage() * float(s.ShipKits.weapon("phantom").damage)
	check(sure.size() == 4 and sure.all(func(b: Dictionary) -> bool: return bool(b.crit) and absf(float(b.damage) - plain * 2.0 * 2.0) < 0.05), "암살: first volley after blink is all sure crits at +100%% (%d)" % sure.size())
	s.bullets.clear()
	step(s, 0.55, true, Vector2(far.pos)) # t=0.80s (still within 1.0s window -> second volley also sure crit +100%!)
	var sure2: Array = s.bullets.filter(func(b: Dictionary) -> bool: return String(b.get("style", "")) == "phantom")
	check(not sure2.is_empty() and sure2.all(func(b: Dictionary) -> bool: return bool(b.crit) and absf(float(b.damage) - plain * 2.0 * 2.0) < 0.05), "암살: ALL attacks within 1.0s after blink stay sure crit +100%")
	s.bullets.clear()
	step(s, 0.85, true, Vector2(far.pos)) # past 1.0s -> back to normal
	check(not s.bullets.is_empty() and s.bullets.all(func(b: Dictionary) -> bool: return not bool(b.get("crit", false))), "암살: after 1.0s attacks return to normal")
	# --- 번개 잔상 ----------------------------------------------------------------------------------------------------------
	s = fresh("su_phantom_storm")
	m = s.ship_module
	step(s, Phantom.WALK_IMAGE + 0.1, false, Vector2(640, 300), Vector2(-1, 0))
	check(m.images.size() >= 1, "번개 잔상: moving leaves an afterimage")
	var zapped := rock(s, Vector2(m.images[0].pos) + Vector2(0, -90))
	step(s, Phantom.ZAP_EVERY + 0.1, false)
	check(zapped.hp < zapped.max_hp, "and it zaps the nearest enemy")
	# --- 천 개의 섬광 ----------------------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	var crowd: Array = []
	for k in 4: crowd.append(rock(s, Vector2(300 + 220 * k, 250)))
	var boss: Dictionary = s.spawn_enemy(Vector2(640, 150), 13)
	boss.max_hp = 1.0e8; boss.hp = 1.0e8
	var ult_cast_pos := Vector2(s.player)
	s.stamina = 0.0
	s.ult_charge = s.Ultimates.MAX
	check(s.try_ultimate() and s.invincible >= Phantom.ULT_TIME and is_equal_approx(float(s.stamina), float(s.max_stamina())), "천 개의 섬광: untouchable for 3 s and refills stamina to full")
	step(s, 0.5, false)
	check(absi(m.ult_left_blinks - (Phantom.ULT_BLINKS - 7)) <= 1, "a blink every 0.075 s (%d left after 0.5 s)" % m.ult_left_blinks)
	check(is_equal_approx(Phantom.ULT_TIME / float(Phantom.ULT_BLINKS), 0.075) and is_equal_approx(Phantom.ULT_DAMAGE * Phantom.ULT_BLINKS, 36.0), "40 blinks of 90%: the old 3600% in all")
	step(s, Phantom.ULT_TIME - 0.4, false)
	check(m.ult_left_blinks == 0 and crowd.all(func(e: Dictionary) -> bool: return e.hp < e.max_hp), "forty blinks through the enemies")
	check(Vector2(s.player).distance_to(ult_cast_pos) < 1.0, "zephyr returns to exact cast origin when ultimate finishes")
	check(int(m.ult_boss_hits.get(int(boss.id), 0)) <= Phantom.ULT_BOSS, "a boss is the target of at most ten")
	check(m.ult_marks.size() == Phantom.ULT_MARK_COUNT and not m.ult_path_lines.is_empty(), "zephyr ult leaves 10 marks and glowing path lines (%d marks, %d lines)" % [m.ult_marks.size(), m.ult_path_lines.size()])
	# An enemy standing inside the polygon enclosed by Zephyr's ult path lines takes guaranteed crit ticks even with crit=-1!
	var inside_e := rock(s, Vector2(640, 210))
	var saw_crit := [false]
	s.damaged.connect(func(_pos: Vector2, _amt: float, kind: String, eid: int, _k: bool) -> void:
		if eid == int(inside_e.id) and kind == "crit": saw_crit[0] = true)
	step(s, 0.45, false)
	check(float(inside_e.hp) < float(inside_e.max_hp) and bool(saw_crit[0]), "enemy inside Zephyr ult path lines takes guaranteed crit damage")
	# --- perks ----------------------------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	var tiers: Dictionary = s.Synergy.pairs_for("phantom")
	check(String(tiers[10][0].id) == "perk_phantom_reach" and String(tiers[10][1].id) == "perk_parry", "tier 1: 대시 거리 +40% instead of 섬광 대쉬")
	s.stats["perk_phantom_reach"] = 1.0
	s.try_dash(Vector2(0, -1), Vector2(640, 300))
	step(s, 1.0 / 60.0, false)
	check(absf(560.0 - s.player.y - Phantom.BLINK * 1.4) < 1.0, "and the blink goes 40% further")
	s = fresh()
	m = s.ship_module
	s.stats["perk_phantom_shadow"] = 1.0
	rock(s, Vector2(640, 380))
	s.try_dash(Vector2(1, 0), Vector2(640, 300))
	s.bullets.clear()
	s.fire_timer = 0.0
	step(s, 1.0 / 60.0)
	check(s.bullets.size() == 2, "그림자 분신: the afterimage throws each dagger with the ship (%d shots on the first throw)" % s.bullets.size())
	s = fresh()
	m = s.ship_module
	s.stats["perk_phantom_trail"] = 1.0
	s.try_dash(Vector2(0, -1), Vector2(640, 300))
	var walker := rock(s, Vector2(640, 480))
	step(s, 0.3, false)
	check(walker.hp < walker.max_hp, "번개 발자국: the blink line stays charged")
	s = fresh()
	m = s.ship_module
	s.stats["perk_phantom_split"] = 1.0
	s.max_hp = 100.0; s.hp = 100.0; s.shield = 0.0; s.shield_lock = 99.0
	s.try_dash(Vector2(1, 0), Vector2(640, 300))
	s.invincible = 0.0
	enemy_shot(s, Vector2(s.player) + Vector2(0, -20), Vector2(0, 300), -1, 10.0)
	step(s, 0.2, false)
	check(s.hp >= 99.9 and m.unseen > 0.0, "영혼 분리: unseen for a while, shots pass")
	s = fresh()
	m = s.ship_module
	s.stats["perk_phantom_ghost"] = 1.0
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0; s.shield_lock = 99.0
	s.hurt(1000.0)
	check(not s.dying and m.ghost_time > 0.0, "유령화: a fatal hit makes it a ghost")
	step(s, Phantom.GHOST_TIME + 0.1, false)
	check(absf(s.hp - 50.0) < 1.0, "and it comes back at half health (%.1f)" % s.hp)
	# --- review fixes (2026-12-12) ----------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	s.boss_intro = 0.5
	var held_at := Vector2(s.player)
	s.try_dash(Vector2(1, 0), Vector2(640, 300))
	step(s, 0.2, false)
	check(s.player.distance_to(held_at) < 1.0, "no blink while the world stands still (the boss intro)")
	step(s, 0.5, false)
	check(s.player.distance_to(held_at) > Phantom.BLINK - 30.0, "it comes once the world moves again")
	s = fresh()
	m = s.ship_module
	var guarded: Dictionary = s.spawn_enemy(Vector2(640, 250), 13)
	guarded.max_hp = 1.0e8; guarded.hp = 1.0e8
	for k in 6: rock(s, Vector2(640, 250) + Vector2.from_angle(float(k) * TAU / 6.0) * 120.0)
	s.ult_charge = s.Ultimates.MAX
	s.try_ultimate()
	step(s, Phantom.ULT_TIME + 0.1, false)
	check(int(m.ult_boss_struck.get(int(guarded.id), 0)) <= Phantom.ULT_BOSS and guarded.max_hp - guarded.hp <= s.attack_damage() * Phantom.ULT_DAMAGE * 2.0 * float(Phantom.ULT_BOSS) + 1.0, "the ultimate hits a boss at most ten times, aimed at it or not (%d)" % int(m.ult_boss_struck.get(int(guarded.id), 0)))
	s = fresh()
	m = s.ship_module
	var inside := rock(s, Vector2(640, 300))
	rock(s, Vector2(-45, 400)) # waiting outside the field
	check(int(m._ult_target().get("id", 0)) == int(inside.id), "the ultimate only goes for enemies on the field")
	s.ult_charge = s.Ultimates.MAX
	s.try_ultimate()
	step(s, 0.3, false)
	s.start_death()
	var wreck_at := Vector2(s.player)
	step(s, 1.0, false)
	check(m.ult_left() == 0.0 and s.player.distance_to(wreck_at) < 1.0, "a wreck does not blink on")
	s = fresh()
	m = s.ship_module
	s.stats["perk_phantom_ghost"] = 1.0
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0; s.shield_lock = 99.0
	s.hurt(1000.0)
	var passing := {"owner": -1}
	check(m.shot_misses(passing), "a shot passes the ghost")
	s.hp = 81.0
	step(s, Phantom.GHOST_TIME + 0.1, false)
	check(s.hp >= 80.9 and s.hp < 90.0, "health healed during the ghost stays (%.1f)" % s.hp)
	check(not m.shot_misses(passing), "and the passed shot counts again afterwards")
	print("PHANTOM checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
