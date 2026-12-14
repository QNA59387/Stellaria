extends SceneTree
## Functional combat verification for the 3 newest ships (Roster 17 -> 20):
## 1) Castler / bastion (캐슬러, 10,000C): turret deployment, electric fence links, SU3 Aegis DR, Ultimate railguns.
## 2) Virus (바이러스, 6,000C): Malware stacks (works on bosses), kill contagion, Right-Click detonate, Ultimate bullet hijack.
## 3) Chronos (크로노스, 600★): 3s Past Clone sync fire, Right-Click time swap + frost novas, Ultimate 0.5s enemy rewind
##    (HP NOT restored!) + fired bullet rewind/erasure (bosses immune).

const State = preload("res://scripts/core/run_state.gd")

var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("verify")

func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + msg)

func _fresh(ship: String, su: String = "") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 20261215)
	s.apply_ship(ship)
	s.start_upgrade = su
	s.spawning = false
	s.treasure_next = INF
	s.player = Vector2(640, 360)
	return s

func _rock(s: RefCounted, at: Vector2, hp: float = 1000.0, kind: int = 0) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, kind)
	e.max_hp = hp
	e.hp = hp
	e.speed = 0.0
	e.entered = true
	e.velocity = Vector2.ZERO
	return e

func verify() -> void:
	# --- 1. CASTLER / BASTION (캐슬러) ---
	var b := _fresh("bastion", "su_bastion_aegis")
	check(b.ship_module.ship_action(Vector2(540, 360)), "bastion right-click deploys turret #1")
	b.ship_module._place_cd = 0.0
	check(b.ship_module.ship_action(Vector2(740, 360)), "bastion right-click deploys turret #2")
	check(b.ship_module.turrets.size() == 2, "bastion tracks 2 deployed turrets")
	check(b.ship_module.on_damage_taken_scale() < 0.8, "bastion SU3 Aegis grants -25% damage taken near turret")
	var mid_e := _rock(b, Vector2(640, 360), 2000.0)
	for _i in 30: b.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 360), false)
	check(float(mid_e.hp) < 2000.0, "bastion electric fence + turrets damage enemy standing on fence link")
	b.ship_module.ultimate()
	check(b.ship_module.ult_left() > 5.0 and b.ship_module.turrets.size() >= 3, "bastion ultimate activates and ensures >= 3 turrets")
	var hp_pre_ult := float(mid_e.hp)
	for _i in 45: b.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 360), false)
	check(float(mid_e.hp) < hp_pre_ult, "bastion ultimate railgun & superheated fence deal heavy damage")

	# --- 2. VIRUS (바이러스) ---
	var v := _fresh("virus")
	var boss := _rock(v, Vector2(740, 360), 5000.0, 13)
	v.ship_module.on_hit({}, boss)
	v.ship_module.on_hit({}, boss)
	check(int(v.ship_module.stacks.get(int(boss.id), 0)) == 2 and float(boss.get("vuln", 0.0)) > 0.1,
		"virus applies Malware stacks + vulnerability even to Bosses")
	var victim := _rock(v, Vector2(500, 360), 50.0)
	var neighbor := _rock(v, Vector2(560, 360), 1000.0)
	v.ship_module.on_hit({}, victim)
	v.ship_module.on_hit({}, victim)
	v.ship_module.on_kill(victim)
	check(int(v.ship_module.stacks.get(int(neighbor.id), 0)) >= 2, "virus kill contagion spreads Malware to nearby enemies")
	var hp_before_det := float(neighbor.hp)
	check(v.ship_module.ship_action(Vector2.ZERO), "virus right-click 강제 실행 detonates stacks")
	check(float(neighbor.hp) < hp_before_det and not v.ship_module.stacks.has(int(neighbor.id)),
		"virus detonate damages & consumes stacks")
	v.hostile.append({"pos": Vector2(580, 360), "velocity": Vector2(180, 0), "radius": 5.0, "damage": 10.0})
	v.hostile.append({"pos": Vector2(700, 360), "velocity": Vector2(-180, 0), "radius": 5.0, "damage": 10.0})
	v.ship_module.ultimate()
	check(v.hostile.is_empty() and v.ship_module.shards.size() >= 6,
		"virus ultimate reverse-hacks all hostile bullets into allied homing shards")
	check(int(v.ship_module.stacks.get(int(boss.id), 0)) == 5, "virus ultimate applies max Malware to all enemies")

	# --- 3. CHRONOS (크로노스) ---
	var c := _fresh("chronos")
	var start_pos := Vector2(400, 360)
	c.player = start_pos
	# Record 3.2s of movement rightward so 3s Past Clone trails behind!
	for i in 192:
		c.player = start_pos + Vector2(float(i) * 1.2, 0.0)
		c.advance_frame(1.0 / 60.0, Vector2.ZERO, c.player + Vector2(100, 0), false)
	var clone_p: Vector2 = c.ship_module.clone_pos(3.0)
	check(clone_p.distance_to(start_pos) < 55.0 and c.player.distance_to(clone_p) > 150.0,
		"chronos 3s Past Clone trails 3 seconds behind player (dist=%.1f)" % c.player.distance_to(clone_p))
	var pre_swap := Vector2(c.player)
	check(c.ship_module.ship_action(Vector2.ZERO), "chronos right-click 시간 도약 swaps with Past Clone")
	check(c.player.distance_to(clone_p) < 5.0 and c.player.distance_to(pre_swap) > 150.0 and float(c.invincible) >= 0.25,
		"chronos swap moves player to clone pos with invulnerability")

	# Ultimate Enemy & Bullet Rewind (0.5s smooth rollback to 1.0s-ago position, HP NEVER healed!)
	var ce := _rock(c, Vector2(400, 200), 1000.0, 0)
	var cboss := _rock(c, Vector2(900, 200), 5000.0, 13)
	for step_i in 75: # 1.25s elapsed
		ce.pos = Vector2(400.0 + float(step_i) * 3.0, 200.0)
		c.advance_frame(1.0 / 60.0, Vector2.ZERO, ce.pos, false)
	var pos_now := Vector2(ce.pos) # ~622
	var past_expected: Vector2 = c.ship_module._enemy_past_pos(int(ce.id), pos_now)
	check(pos_now.x - past_expected.x > 100.0, "chronos tracks 1.0s enemy position history (dx=%.1f)" % (pos_now.x - past_expected.x))
	ce.hp = 600.0 # damaged before rewind
	c.hostile.append({"pos": pos_now + Vector2(30, 0), "velocity": Vector2(0, 200), "radius": 5.0, "damage": 10.0, "owner_id": int(ce.id)})
	c.ship_module.ultimate()
	c.ship_module.on_hit({}, ce)
	c.ship_module.on_hit({}, cboss)
	check(c.hostile.is_empty() and c.ship_module._rewound_bullets.size() == 1,
		"chronos ult pulls hit enemy's fired bullets back and erases them from hostile")
	check(c.ship_module._rewinding.has(int(ce.id)) and not c.ship_module._rewinding.has(int(cboss.id)),
		"chronos ult rewinds non-boss enemy while boss stays immune")
	for _k in 35: c.advance_frame(1.0 / 60.0, Vector2.ZERO, c.player, false)
	check(Vector2(ce.pos).distance_to(past_expected) < 20.0, "chronos enemy smoothly rewound to 1.0s-ago pos")
	check(float(ce.hp) <= 600.0, "chronos enemy rewind NEVER restores enemy HP (hp=%.1f)" % float(ce.hp))

	print("SHIPS_20_ROSTER checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
