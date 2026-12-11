extends SceneTree
## 팬텀 (2026-12-12, docs/ai/MOBILE_PLAN.md + MASTER_PLAN_V2 P1-08): two short blades, the blink dash (line damage, 0.4 s guard,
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
	# --- blades ---------------------------------------------------------------------------------------------------------
	var s := fresh()
	var m: RefCounted = s.ship_module
	check(m != null and not m.own_gun(), "팬텀 fires RunState's gun")
	check(is_equal_approx(s.max_stamina() / s.CELL, 4.0), "four dash cells")
	rock(s, Vector2(640, 380))
	step(s, 0.1)
	var blades: Array = s.bullets.filter(func(b: Dictionary) -> bool: return String(b.get("style", "")) == "phantom")
	check(blades.size() == 2, "two blades a volley (%d)" % blades.size())
	var reach: float = 304.75 * s.velocity_scale() * float(s.ShipKits.weapon("phantom").speed) * float(s.ShipKits.weapon("phantom").life)
	check(absf(reach - 300.0) < 1.0, "reach 300 (%.0f)" % reach)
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
	# --- afterimages draw fire, take shots and burst ------------------------------------------------------------------------
	s.invincible = 0.0
	var lured := enemy_shot(s, Vector2(640, 200), Vector2(0, 0)) # placed, then aimed below
	lured.velocity = Vector2(lured.pos).direction_to(s.player) * 300.0
	step(s, 1.0 / 60.0, false)
	var image_at := Vector2(m.images[0].pos)
	check(Vector2(lured.velocity).normalized().dot(Vector2(lured.pos).direction_to(image_at)) > 0.99, "a shot aimed at the ship turns to the afterimage")
	var eaten := enemy_shot(s, image_at + Vector2(0, -12), Vector2(0, 200))
	step(s, 0.1, false)
	check(not s.hostile.has(eaten), "a shot that touches it is gone")
	var near_image := rock(s, image_at + Vector2(50, 0))
	step(s, Phantom.IMAGE_TIME, false)
	check(m.images.is_empty() and near_image.hp < near_image.max_hp, "it bursts at the end")
	# --- 연속 섬광 ---------------------------------------------------------------------------------------------------------
	s = fresh("su_phantom_chain")
	m = s.ship_module
	check(is_equal_approx(s.max_stamina() / s.CELL, 5.0), "연속 섬광: five cells")
	var weak := rock(s, Vector2(640, 480), 1.0)
	s.stamina = s.max_stamina()
	s.try_dash(Vector2(0, -1), Vector2(640, 300))
	step(s, 1.0 / 60.0, false)
	check(weak.hp <= 0.0 and s.stamina >= s.max_stamina() - 0.5, "a blink that kills gives its cell back")
	# --- 암살 ------------------------------------------------------------------------------------------------------------------
	s = fresh("su_phantom_assassin")
	m = s.ship_module
	rock(s, Vector2(640, 300))
	s.try_dash(Vector2(1, 0), Vector2(640, 300))
	s.fire_timer = 0.0
	step(s, 1.0 / 60.0)
	var sure: Array = s.bullets.filter(func(b: Dictionary) -> bool: return String(b.get("style", "")) == "phantom")
	var plain: float = s.attack_damage() * float(s.ShipKits.weapon("phantom").damage)
	check(not sure.is_empty() and sure.all(func(b: Dictionary) -> bool: return bool(b.crit) and absf(float(b.damage) - plain * 2.0 * 2.0) < 0.05), "암살: the attack after a blink is a sure crit at +100%")
	s.bullets.clear()
	s.fire_timer = 0.0
	step(s, 1.0 / 60.0)
	check(s.bullets.all(func(b: Dictionary) -> bool: return not bool(b.get("crit", false))), "only the first attack")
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
	s.ult_charge = s.Ultimates.MAX
	check(s.try_ultimate() and s.invincible >= Phantom.ULT_TIME, "천 개의 섬광: untouchable for 3 s")
	step(s, Phantom.ULT_TIME + 0.1, false)
	check(m.ult_left_blinks == 0 and crowd.all(func(e: Dictionary) -> bool: return e.hp < e.max_hp), "twelve blinks through the enemies")
	check(int(m.ult_boss_hits.get(int(boss.id), 0)) <= Phantom.ULT_BOSS, "a boss is the target of at most three")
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
	check(s.bullets.size() == 4, "그림자 분신: the afterimage fires with the ship (%d shots)" % s.bullets.size())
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
	check(int(m.ult_boss_struck.get(int(guarded.id), 0)) <= Phantom.ULT_BOSS and guarded.max_hp - guarded.hp <= s.attack_damage() * Phantom.ULT_DAMAGE * 2.0 * 3.0 + 1.0, "the ultimate hits a boss at most three times, aimed at it or not (%d)" % int(m.ult_boss_struck.get(int(guarded.id), 0)))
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
