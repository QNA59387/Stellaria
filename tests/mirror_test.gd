extends SceneTree
## 미러 (2026-12-12, docs/ai/MOBILE_PLAN.md): the ricochet disc, 반사 장갑 (shield returns x3, the parry after a dash), the three
## start upgrades, 거울 결계 and the four perks. Headless.
const State = preload("res://scripts/core/run_state.gd")
const Mirror = preload("res://scripts/ships/mirror.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh(upgrade: String = "") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 13)
	s.apply_ship("mirror")
	s.start_upgrade = upgrade
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.player = Vector2(640, 560)
	return s
func step(s: RefCounted, seconds: float, firing: bool = true, mouse: Vector2 = Vector2(640, 300)) -> void:
	for f in int(round(seconds * 60.0)):
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, mouse, firing)
		if s.cards.size() > 0: s.cards.clear()
func rock(s: RefCounted, at: Vector2, hp: float = 1.0e7, kind: int = 0) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, kind)
	e.max_hp = hp; e.hp = hp; e.speed = 0.0; e.entered = true
	return e
func shot_at_ship(s: RefCounted, owner: Dictionary, from: Vector2, speed: float = 500.0) -> Dictionary:
	var shot := {"pos": from, "velocity": from.direction_to(s.player) * speed, "damage": 10.0, "radius": 5.0, "source": 6, "age": 0.0, "owner": int(owner.id)}
	s.hostile.append(shot)
	return shot

func verify() -> void:
	var s := fresh()
	var a := rock(s, Vector2(500, 300))
	var b := rock(s, Vector2(780, 300))
	step(s, 3.0)
	check(s.ship_module.discs.size() == 1, "one disc")
	check(s.bullets.filter(func(x: Dictionary) -> bool: return not x.has("home_id")).is_empty(), "the ship fires no bullets")
	check(a.hp < a.max_hp and b.hp < b.max_hp, "the disc goes from enemy to enemy")
	var single := fresh()
	var lone := rock(single, Vector2(640, 300))
	step(single, 3.0)
	var lone_damage: float = lone.max_hp - lone.hp
	check(lone_damage > single.attack_damage() * 3.0, "with one enemy it keeps striking it (%.0f in 3 s)" % lone_damage)
	# Shot-count cards add discs.
	s.stats["shots"] = 2.0
	step(s, 0.1)
	check(s.ship_module.discs.size() == 3, "shot-count cards add discs")
	# 반사 장갑: the shield takes the hit and the shot goes back at 3x.
	s = fresh()
	var shooter := rock(s, Vector2(640, 200), 1.0e7, 6)
	s.shield = 50.0; s.shield_lock = 0.0
	var shield_before: float = s.shield
	shot_at_ship(s, shooter, s.player + Vector2(0, -120))
	step(s, 0.4, false)
	var sent: Array = s.bullets.filter(func(x: Dictionary) -> bool: return String(x.get("style", "")) == "mirror_return")
	check(s.shield < shield_before and sent.size() == 1, "the shield takes the shot and sends it back")
	check(absf(float(sent[0].damage) - 10.0 * s.Effects.HOSTILE_SCALE * 3.0) < 0.01 if not sent.is_empty() else false, "at 3x its damage")
	# The parry right after a dash: nothing lost, the shot goes back.
	s = fresh()
	shooter = rock(s, Vector2(640, 200), 1.0e7, 6)
	s.shield = 0.0
	s.max_hp = 100.0; s.hp = 100.0
	shot_at_ship(s, shooter, s.player + Vector2(0, -80), 600.0)
	s.try_dash(Vector2(0, -1), s.player + Vector2(0, -100)) # into the shot
	step(s, 0.15, false)
	check(s.hp == 100.0 and s.bullets.any(func(x: Dictionary) -> bool: return String(x.get("style", "")) == "mirror_return"), "a shot right after a dash is parried")
	# (1) a parry gives the dash cell back.
	s = fresh("su_mirror_parry")
	shooter = rock(s, Vector2(640, 200), 1.0e7, 6)
	s.shield = 0.0
	shot_at_ship(s, shooter, s.player + Vector2(0, -90), 500.0)
	s.try_dash(Vector2(0, -1), s.player + Vector2(0, -100))
	var after_dash: float = s.stamina
	step(s, 0.3, false)
	check(s.stamina >= after_dash + s.DASH_COST - 1.0, "완벽한 받아치기: the dash cell comes back")
	# (2) 프리즘 원반: hits split two small discs.
	s = fresh("su_mirror_prism")
	rock(s, Vector2(640, 320))
	var saw_prisms := false
	for f in 120:
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 320), true)
		saw_prisms = saw_prisms or s.ship_module.prisms.size() > 0
	check(saw_prisms, "프리즘 원반: small discs split off")
	# (3) the disc stops one shot every 10 s.
	s = fresh("su_mirror_guard")
	check(s.ship_module.disc_radius() > Mirror.DISC_RADIUS * 1.25, "방패 원반: the disc is 30% larger")
	step(s, 0.1, false)
	var disc: Dictionary = s.ship_module.discs[0]
	s.hostile.append({"pos": Vector2(disc.pos), "velocity": Vector2(0, 1), "damage": 5.0, "radius": 5.0, "source": 6, "age": 0.0})
	step(s, 1.0 / 60.0, false)
	check(s.hostile.is_empty(), "and stops a shot")
	# 거울 결계: everything goes back homing, nothing hurts, a ghost disc mirrors the disc.
	s = fresh()
	shooter = rock(s, Vector2(640, 200), 1.0e7, 6)
	s.max_hp = 100.0; s.hp = 100.0; s.shield = 0.0
	s.ult_charge = s.Ultimates.MAX
	check(s.try_ultimate(), "fixture: 거울 결계")
	shot_at_ship(s, shooter, s.player + Vector2(0, -60), 500.0)
	step(s, 0.3)
	check(s.hp >= 99.9 and s.bullets.any(func(x: Dictionary) -> bool: return x.has("home_id")), "거울 결계 sends the shot back homing")
	check(s.invincible < 1.0, "no full invulnerability (bodies still hurt)")
	var beamer := rock(s, Vector2(640, 200), 1.0e7, 9)
	check(s.ship_module.on_laser(int(beamer.id), {"from": Vector2.ZERO}), "a laser during it goes back and does no harm")
	check(s.ship_module.ghost_position(s.ship_module.discs[0]).distance_to(s.player * 2.0 - Vector2(s.ship_module.discs[0].pos)) < 0.01, "the ghost disc is point-symmetric about the ship")
	# Perks.
	s = fresh()
	s.stats["perk_mirror_giant"] = 1.0
	check(is_equal_approx(s.ship_module.disc_radius(), Mirror.DISC_RADIUS * Mirror.GIANT_SIZE) and is_equal_approx(s.ship_module.disc_damage(), s.attack_damage() * Mirror.GIANT_DAMAGE), "거대 원반: +50% size, +60% damage")
	s = fresh()
	s.stats["perk_mirror_spin"] = 1.0
	rock(s, Vector2(560, 300)); rock(s, Vector2(720, 300))
	step(s, 2.0)
	check(s.ship_module.spin > 0.0, "가속 회전: hits speed the disc up (+%.0f%%)" % (s.ship_module.spin * 100.0))
	s = fresh()
	s.stats["perk_mirror_revive"] = 1.0
	step(s, 0.2, false)
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0
	var disc_at: Vector2 = s.ship_module.discs[0].pos
	s.hurt(1000.0)
	check(not s.dying and is_equal_approx(s.hp, 50.0) and s.player.distance_to(disc_at) < 40.0, "거울 부활: the ship blinks to the disc and lives")
	print("MIRROR checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
