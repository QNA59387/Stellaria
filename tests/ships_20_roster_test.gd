extends SceneTree
## Functional combat verification for the 3 newest ships (Roster 17 -> 20):
## 1) Castler / bastion (캐슬러, 10,000C): 8+4 multi-tower build mode, 60s grant, delete+refund,
##    Solo 30% slowmo vs MP 100%, ESC cancel without spending ult charge, Inferno ramp, EMP Zap interrupt,
##    Bunker non-stacking 0.5x shield lock & 2.5x shield regen + bullet destroy, Ult-only electric fences.
## 2) Virus (바이러스, 3,000C): Malware stacks (works on bosses), kill contagion, Right-Click detonate, Ultimate bullet hijack.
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
	# --- 1. CASTLER / BASTION (캐슬러 8+4 Multi-Tower + Dual Ult + Build Mode) ---
	var b := _fresh("bastion", "su_bastion_aegis")
	var bm: Object = b.ship_module
	check(int(bm.regular_stock) == 1 and bm.turrets.is_empty(), "castler starts with 1 regular tower ready")
	check(bm.build_time_scale(false) == 1.0, "normal speed outside build mode")
	# Right-click enters Build Mode (Solo 30% slowmo, MP 100%)
	check(bm.ship_action(Vector2(540, 360)) and bm.is_build_mode(), "right-click enters regular build mode")
	check(is_equal_approx(bm.build_time_scale(false), 0.30) and is_equal_approx(bm.build_time_scale(true), 1.0),
		"build mode applies 30% slowmo in Solo and 100% normal speed in Multiplayer")
	# Right-click empty space cycles tower type (gun -> frost -> zone)
	bm.ship_action(Vector2(540, 360))
	bm.ship_action(Vector2(540, 360))
	check(int(bm.reg_idx) == 2, "right-click empty space cycles regular tower type")
	# Left-click places tower & consumes stock & blocks click-move (returns true)
	check(bm.field_click(Vector2(540, 360)) and bm.turrets.size() == 1 and int(bm.regular_stock) == 0,
		"left-click places tower and consumes stock")
	check(not bm.is_build_mode(), "build mode closes automatically when regular stock reaches 0")
	check(bm._active_links().is_empty(), "electric fence links stay OFF outside 궤도 요새화 ult")

	# Right-click tower in build mode DELETES & REFUNDS stock 100%
	bm.ship_action(Vector2(540, 360)) # enter build mode
	bm.ship_action(Vector2(540, 360)) # hover existing tower -> delete!
	check(bm.turrets.is_empty() and int(bm.regular_stock) == 1, "right-click hovered tower deletes it and refunds stock 100%")
	check(bm.cancel_build_mode() and not bm.is_build_mode(), "ESC cancel exits build mode cleanly")

	# 60s grants +1 regular tower up to cap 8 (advance_frame clamps dt <= 0.05s, so step 1205 frames of 0.05s = 60.25s!)
	for _i in 1205: b.advance_frame(0.05, Vector2.ZERO, Vector2(640, 360), false)
	check(int(bm.regular_stock) == 2 and int(bm.regular_earned) == 2, "60 seconds elapsed grants +1 regular tower (stock=%d earned=%d)" % [int(bm.regular_stock), int(bm.regular_earned)])
	# Place 2 gun turrets for electric fence test
	bm.reg_idx = 0
	bm.ship_action(Vector2(540, 360))
	bm.field_click(Vector2(540, 360))
	bm.field_click(Vector2(740, 360))
	check(bm.turrets.size() == 2 and bm.on_damage_taken_scale() < 0.8, "2 towers placed + SU3 Aegis DR active")

	# Dual Ultimate: Wheel toggles to Ult Tower Construction (ult_mode = 1)
	b.ult_charge = 100.0
	bm.on_mouse_wheel(1)
	check(int(bm.ult_mode) == 1, "mouse wheel switches to Ult Tower mode")
	check(b.try_ultimate() and int(bm.build_mode) == 2 and is_equal_approx(float(b.ult_charge), 100.0),
		"SPACE enters Ult Build Mode WITHOUT spending ult charge yet")
	bm.cancel_build_mode()
	check(is_equal_approx(float(b.ult_charge), 100.0), "canceling Ult Build Mode preserves 100% ult charge")

	# Place Bunker Ult Tower (index 2) & verify non-stacking 0.5x lock + 2.5x shield regen + bullet destroy!
	b.try_ultimate()
	bm.ult_idx = 2 # bunker
	bm.field_click(Vector2(640, 360))
	check(bm.ult_turrets.size() == 1 and is_equal_approx(float(b.ult_charge), 0.0),
		"confirming Ult Tower placement spends ult charge and creates permanent Ult Tower")
	check(is_equal_approx(bm.shield_lock_factor(), 0.5) and is_equal_approx(bm.shield_regen_factor(), 2.5),
		"inside Bunker grants 0.5x shield recovery wait (2x faster) and 2.5x shield regen")
	# Stack a 2nd bunker at the same spot -> verify shield buffs do NOT stack!
	bm.ult_turrets.append({"pos": Vector2(640, 360), "kind": "bunker", "cd": 0.0, "angle": 0.0, "target_id": 0, "ramp": 0.0, "tick_cd": 0.0})
	check(is_equal_approx(bm.shield_lock_factor(), 0.5) and is_equal_approx(bm.shield_regen_factor(), 2.5),
		"multiple Bunkers do NOT stack shield recovery/regen buffs")
	b.hostile.append({"pos": Vector2(680, 360), "velocity": Vector2(-100, 0), "radius": 5.0, "damage": 10.0})
	b.advance_frame(0.1, Vector2.ZERO, Vector2(640, 360), false)
	check(b.hostile.is_empty(), "Bunker automatically destroys nearby hostile bullets")

	# EMP Zap interrupts active enemy windup/dash & Inferno ramps damage!
	bm.ult_turrets.append({"pos": Vector2(640, 360), "kind": "emp", "cd": 0.0, "angle": 0.0, "target_id": 0, "ramp": 0.0, "tick_cd": 0.0})
	bm.ult_turrets.append({"pos": Vector2(640, 360), "kind": "inferno", "cd": 0.0, "angle": 0.0, "target_id": 0, "ramp": 0.0, "tick_cd": 0.0})
	var zap_e := _rock(b, Vector2(720, 360), 5000.0)
	zap_e.warning = 1.0
	zap_e.dash = 1.0
	for _i in 3: b.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 360), false)
	check(float(zap_e.warning) == 0.0 and float(zap_e.get("stun_time", 0.0)) > 0.0,
		"EMP tower Zap cancels enemy attack windup and applies brief stun")
	for _i in 27: b.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 360), false)
	var inferno_t: Dictionary = bm.ult_turrets[bm.ult_turrets.size() - 1]
	check(float(inferno_t.get("ramp", 0.0)) > 0.1 and float(zap_e.hp) < 5000.0,
		"Inferno tower locks target and ramps continuous beam damage")

	# Switch back to Orbital Fortress (ult_mode = 0) -> activates nearest-neighbor Electric Fences!
	bm.on_mouse_wheel(-1)
	b.ult_charge = 100.0
	check(int(bm.ult_mode) == 0 and b.try_ultimate() and bm.ult_left() > 5.0,
		"Orbital Fortress ult activates cleanly")
	check(not bm._active_links().is_empty(), "nearest-neighbor Electric Fences turn ON during 궤도 요새화 ult")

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

	var ce := _rock(c, Vector2(400, 200), 1000.0, 0)
	var cboss := _rock(c, Vector2(900, 200), 5000.0, 13)
	for step_i in 75:
		ce.pos = Vector2(400.0 + float(step_i) * 3.0, 200.0)
		c.advance_frame(1.0 / 60.0, Vector2.ZERO, ce.pos, false)
	var pos_now := Vector2(ce.pos)
	var past_expected: Vector2 = c.ship_module._enemy_past_pos(int(ce.id), pos_now)
	check(pos_now.x - past_expected.x > 100.0, "chronos tracks 1.0s enemy position history (dx=%.1f)" % (pos_now.x - past_expected.x))
	ce.hp = 600.0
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
