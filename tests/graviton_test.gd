extends SceneTree
## 그래비톤 (2026-12-12, docs/ai/MOBILE_PLAN.md + MASTER_PLAN_V2 P1-09): shells, singularities (pull, ticks, merging, the 붕괴
## collapse), 사건의 지평선 / 중력 렌즈 / 중력 증폭, the black hole and the perks. Headless.
const State = preload("res://scripts/core/run_state.gd")
const Graviton = preload("res://scripts/ships/graviton.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh(upgrade: String = "") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 11)
	s.apply_ship("graviton")
	s.start_upgrade = upgrade
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.stats["crit"] = -1.0
	s.player = Vector2(640, 560)
	return s
func step(s: RefCounted, seconds: float, firing: bool = true, mouse: Vector2 = Vector2(640, 300), movement: Vector2 = Vector2.ZERO) -> void:
	for f in int(round(seconds * 60.0)):
		s.advance_frame(1.0 / 60.0, movement, mouse, firing)
		if s.cards.size() > 0: s.cards.clear()
func rock(s: RefCounted, at: Vector2, hp: float = 1.0e7) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, 0)
	e.max_hp = hp; e.hp = hp; e.speed = 0.0; e.entered = true
	return e

func verify() -> void:
	# --- a shell becomes a singularity -------------------------------------------------------------------------------------
	var s := fresh()
	var m: RefCounted = s.ship_module
	check(m != null and m.own_gun(), "그래비톤 fires its own shells")
	var target := rock(s, Vector2(640, 300))
	step(s, 1.0 / 60.0)
	m.throw_timer = 99.0
	check(m.shells.size() == 1, "a shell")
	step(s, 0.7, false)
	check(m.singularities.size() == 1 and Vector2(m.singularities[0].pos).distance_to(target.pos) < 40.0, "it opens a singularity where it meets the enemy")
	# 2026-12-13 user: very slow, a strong single shot.
	s = fresh()
	m = s.ship_module
	var heavy := rock(s, Vector2(640, 300))
	var fired := 0
	var seen := 0
	var first_hit := -1.0
	for f in int(4.9 * 60.0):
		var hp_before: float = heavy.hp
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 300), true)
		if m.shells.size() > seen: fired += m.shells.size() - seen
		seen = m.shells.size()
		if first_hit < 0.0 and heavy.hp < hp_before: first_hit = hp_before - heavy.hp
	check(fired == 2 and absf(m.shell_interval() - 2.5) < 0.01, "one shell every 2.5 s before cards (%d in 4.9 s, %.2f s)" % [fired, m.shell_interval()])
	check(absf(first_hit - s.attack_damage() * (Graviton.IMPACT_DAMAGE + Graviton.SING_DAMAGE)) < 1.0, "the shell hits what it touches for 300%%, its well ticks at once (%.1f)" % first_hit)
	check(is_equal_approx(float(s.ShipKits.weapon("graviton").rate), Graviton.SHELL_RATE), "the selection screen reads the same rate")
	# --- the pull and the ticks ----------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	var middle := Vector2(640, 300)
	var pulled := rock(s, middle + Vector2(80, 0))
	var boss: Dictionary = s.spawn_enemy(middle + Vector2(-60, 0), 13)
	boss.max_hp = 1.0e8; boss.hp = 1.0e8
	var boss_at := Vector2(boss.pos)
	m.open(middle, 1.0)
	pulled.hp = pulled.max_hp
	step(s, 1.0, false)
	check(Vector2(pulled.pos).distance_to(middle) < 60.0, "an ordinary meteor is pulled in (%.0f px from the middle)" % Vector2(pulled.pos).distance_to(middle))
	check(not m.singularities.is_empty() and (m.singularities[0].pulled as Dictionary).has(int(pulled.id)) and not (m.singularities[0].pulled as Dictionary).has(int(boss.id)), "a boss is not pulled")
	var ticked: float = pulled.max_hp - pulled.hp
	check(absf(ticked - s.attack_damage() * Graviton.SING_DAMAGE * 4.0) < s.attack_damage() * Graviton.SING_DAMAGE * 0.6, "40%% a tick, four ticks a second (%.1f)" % ticked)
	pulled.hp = pulled.max_hp
	step(s, 0.6, false)
	var blast: float = pulled.max_hp - pulled.hp
	var expected: float = s.attack_damage() * Graviton.COLLAPSE * (1.0 + Graviton.COLLAPSE_PER * 1.0)
	check(m.singularities.is_empty() and blast >= expected * 0.98, "it collapses: 135%% +15%% for the meteor it pulled (%.1f >= %.1f)" % [blast, expected])
	# --- merging -----------------------------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	m.open(Vector2(640, 300), 1.0)
	m.open(Vector2(700, 300), 1.0)
	m.open(Vector2(600, 330), 1.0)
	check(m.singularities.size() == 1 and is_equal_approx(m.stack_of(m.singularities[0]), 3.0), "singularities that touch merge (three into one)")
	check(is_equal_approx(m.radius_of(m.singularities[0]), Graviton.SING_RADIUS * sqrt(3.0)), "radius r0 x sqrt(3)")
	var inner := rock(s, Vector2(640, 300))
	step(s, 1.0 / 60.0, false) # the first tick comes at once
	check(absf((inner.max_hp - inner.hp) - s.attack_damage() * Graviton.SING_DAMAGE * 3.0) < 1.0, "and the damage adds: 300%")
	m.open(Vector2(200, 600), 1.0)
	check(m.singularities.size() == 2, "one that touches nothing stays its own")
	for k in 60: m.open(Vector2(60 + 45 * (k % 25), 80 + 300 * (k / 25)), 0.0)
	check(m.singularities.size() <= Graviton.SING_CAP, "a hidden cap of %d" % Graviton.SING_CAP)
	# --- start upgrades -----------------------------------------------------------------------------------------------------
	s = fresh("su_graviton_horizon")
	m = s.ship_module
	m.open(Vector2(640, 300), 1.0)
	check(is_equal_approx(m.radius_of(m.singularities[0]), Graviton.SING_RADIUS * 1.4) and is_equal_approx(m.time_of(m.singularities[0]), Graviton.SING_TIME + 1.0), "사건의 지평선: radius +40%, +1 s")
	s = fresh("su_graviton_lens")
	m = s.ship_module
	var lensed := rock(s, Vector2(660, 300))
	m.open(Vector2(640, 300), 1.0)
	step(s, 0.1, false)
	check(is_equal_approx(float(lensed.get("vuln", 0.0)), Graviton.LENS_VULN) and float(lensed.vuln_until) > s.elapsed, "중력 렌즈: +25% damage taken inside")
	s = fresh("su_graviton_amp")
	m = s.ship_module
	for k in 4: rock(s, Vector2(600 + 25 * k, 300))
	m.open(Vector2(640, 300), 1.0)
	var time_before: float = m.time_of(m.singularities[0])
	step(s, 0.05, false)
	check(int(m.singularities[0].inside) == 4 and m.time_of(m.singularities[0]) > time_before - 0.05 + 4.0 * Graviton.AMP_TIME - 0.01, "중력 증폭: four inside, +0.15 s each")
	check(is_equal_approx(m.radius_of(m.singularities[0]), Graviton.SING_RADIUS * 1.2) and is_equal_approx(m._amp(m.singularities[0]), 1.32), "and +5% radius, +8% damage each")
	# --- the black hole -----------------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	var caught := rock(s, Vector2(640, 250))
	var outside := rock(s, Vector2(100, 100))
	var big: Dictionary = s.spawn_enemy(Vector2(800, 400), 13)
	big.max_hp = 1.0e8; big.hp = 1.0e8
	s.ult_charge = s.Ultimates.MAX
	check(s.try_ultimate(), "블랙홀")
	step(s, 1.0, false)
	check(float(caught.get("held_until", -1.0)) > s.elapsed and Vector2(caught.pos).distance_to(s.player) < 310.0 - 40.0, "a meteor within 450 is held and drawn in")
	check(float(outside.get("held_until", -1.0)) < s.elapsed, "one outside is not")
	check(is_equal_approx(s.Freeze.time_scale(s, big), 1.0 - Graviton.ULT_BOSS_SLOW) and float(big.get("held_until", -1.0)) < s.elapsed, "a boss is only slowed 40%")
	s.max_hp = 100.0; s.hp = 100.0; s.shield = 0.0; s.shield_lock = 99.0; s.invincible = 0.0
	caught.pos = s.player + Vector2(10, 0)
	step(s, 0.2, false)
	check(s.hp >= 99.9, "a held meteor does not hurt the ship")
	caught.hp = caught.max_hp
	step(s, Graviton.ULT_TIME, false)
	check(caught.max_hp - caught.hp > s.attack_damage() * 2.0 and float(caught.get("held_until", 0.0)) < 0.0, "at the end a heavy blow and it is let go")
	# --- perks ----------------------------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	s.stats["perk_graviton_chain"] = 1.0
	m.open(Vector2(640, 300), 1.0)
	m.singularities[0].left = 0.01
	m.open(Vector2(640 + Graviton.SING_RADIUS * 2.2, 300), 1.0)
	m.singularities[1].left = 1.4
	step(s, 0.05, false)
	check(m.singularities.is_empty(), "연쇄 붕괴: a collapse sets off the singularity it reaches")
	s.stats["perk_graviton_armor"] = 1.0
	check(m.shot_zone() == Vector2(Graviton.ARMOR_RADIUS, 1.0 - Graviton.ARMOR_SLOW), "중력 장갑: shots near the ship 20% slower")
	s = fresh()
	m = s.ship_module
	s.stats["perk_graviton_twin"] = 1.0
	var orbit_rock := rock(s, Vector2(s.player) + Vector2(Graviton.TWIN_ORBIT, 0))
	step(s, 3.0, false)
	check(orbit_rock.hp < orbit_rock.max_hp, "쌍성: two singularities circle the ship and hurt what they pass")
	s = fresh()
	m = s.ship_module
	s.stats["perk_graviton_reverse"] = 1.0
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0; s.shield_lock = 99.0
	s.hurt(1000.0)
	check(not s.dying and m.ult_time > 0.0 and absf(s.hp - 50.0) < 0.5, "사건 역전: a fatal hit opens the black hole and the ship lives at half health")
	check(not s.card_compatible({"id": "pierce", "effect": "pierce"}), "shells do not pierce")
	# --- review fixes (2026-12-12) ----------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	var fed := rock(s, Vector2(640, 300))
	var most := 0.0
	for k in 22:
		m.open(Vector2(640, 300), 1.0)
		step(s, 0.45, false)
		if not m.singularities.is_empty(): most = maxf(most, m.stack_of(m.singularities[0]))
	check(is_equal_approx(most, Graviton.MERGE_CAP), "fed without pause, unified stack caps simultaneously with size at MERGE_CAP (%.1f)" % most)
	check(not m.singularities.is_empty() and is_equal_approx(m.radius_of(m.singularities[0]), Graviton.SING_RADIUS * Graviton.MERGE_MAX), "radius hits exact MERGE_MAX cap at MERGE_CAP")
	step(s, Graviton.SING_TIME + 0.2, false)
	check(m.singularities.is_empty(), "and it collapses once the feeding stops")
	s = fresh()
	m = s.ship_module
	s.stats["crit"] = 1.0
	var critted := rock(s, Vector2(640, 300))
	m.open(Vector2(640, 300), 1.0)
	step(s, 1.0 / 60.0, false)
	check(absf((critted.max_hp - critted.hp) - s.attack_damage() * Graviton.SING_DAMAGE * (2.0 + 0.01 * s.stat("crit_dmg"))) < 0.5, "ticks can crit")
	s = fresh()
	m = s.ship_module
	var prism: Dictionary = s.spawn_enemy(Vector2(640, 300), 17)
	prism.entered = true
	var rock_of_boss := rock(s, Vector2(500, 350))
	rock_of_boss.boss_summoned = true
	var laser: Dictionary = s.spawn_enemy(Vector2(780, 350), 9)
	laser.entered = true
	laser.laser = 1.0; laser.warning = 0.5
	var turned := rock(s, Vector2(640, 420))
	s.ult_charge = s.Ultimates.MAX
	s.try_ultimate()
	step(s, 0.2, false)
	check(float(prism.get("held_until", -1.0)) < s.elapsed and float(rock_of_boss.get("held_until", -1.0)) < s.elapsed, "the black hole holds no prism and no boss rock")
	check(float(laser.get("held_until", -1.0)) > s.elapsed and float(laser.laser) == 0.0 and float(laser.warning) == 0.0, "what a held meteor was about to do is called off")
	turned.hacked_left = 50
	step(s, 0.2, false)
	check(float(turned.get("held_until", -1.0)) < s.elapsed, "one hacked meanwhile is let go")
	var turned_hp: float = turned.hp
	step(s, Graviton.ULT_TIME, false)
	check(turned.hp == turned_hp and s.Hack.outstanding_debt(turned) == 0.0, "and the end blow spares it")
	check(float(laser.get("attack", 0.0)) > 0.0, "a released meteor waits before it attacks")
	s = fresh()
	m = s.ship_module
	s.stats["perk_graviton_reverse"] = 1.0
	s.ult_charge = s.Ultimates.MAX
	s.try_ultimate()
	step(s, 4.0, false)
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0; s.shield_lock = 99.0
	s.hurt(1000.0)
	check(m.ult_time > Graviton.ULT_TIME - 0.1, "사건 역전 starts an open black hole over")
	print("GRAVITON checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
