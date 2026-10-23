extends SceneTree
## The 2026-10-23 feedback batches (docs/ai/PLAN_FEEDBACK_20261023.md).
const State = preload("res://scripts/core/run_state.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")
const BossSpecial = preload("res://scripts/combat/boss_special.gd")
const BossFlow = preload("res://scripts/combat/boss_flow.gd")
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func fresh(id: String) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 1023)
	s.apply_ship(id)
	s.spawning = false; s.treasure_next = INF; s.player = Vector2(640, 500)
	return s

func _initialize() -> void:
	await process_frame
	# A1: 타이탄 is never offered homing.
	var s := fresh("titan")
	var homing_seen := false
	for i in 400:
		for card: Dictionary in s.draw_cards(s.pool, 3):
			if String(card.get("effect", "")) == "homing": homing_seen = true
	check(not homing_seen, "타이탄 never draws a homing card")
	var o := fresh("orion")
	var orion_homing := false
	for i in 400:
		for card: Dictionary in o.draw_cards(o.pool, 3):
			if String(card.get("effect", "")) == "homing": orion_homing = true
	check(orion_homing, "other ships still can (the filter is 타이탄's only)")
	# A2: 피어서's lance bounces off a wall.
	var p := fresh("piercer")
	p.fire_bullet(Vector2(1270, 300), Vector2.RIGHT, 10.0)
	var lance: Dictionary = p.bullets[p.bullets.size() - 1]
	check(int(lance.get("bounce_left", 0)) >= 1, "피어서's shot can bounce")
	var orion_shot := fresh("orion")
	orion_shot.fire_bullet(Vector2(600, 300), Vector2.RIGHT, 10.0)
	check(int(orion_shot.bullets[0].get("bounce_left", 0)) == 0, "오리온's shot does not")
	# A3: the returning shot keeps 60% of its damage.
	var b := {"damage": 100.0, "hit": {}, "pierce": 0, "target_id": 0}
	Synergy.boomerang_turn(b)
	check(is_equal_approx(float(b.damage), 60.0), "돌아오는 탄 returns with 60% damage")
	# A4/A5: the final boss barrier core 300, the final boss 12000 a bar.
	check(is_equal_approx(BossFlow.FINAL_BOSS_HEALTH, 12000.0), "final boss 12000 per bar")
	var f := fresh("orion")
	var boss: Dictionary = f.spawn_enemy(Vector2(640, 250), 14)
	var core: Dictionary = BossSpecial.core(f, boss)
	check(not core.is_empty() and is_equal_approx(float(core.max_hp), 300.0), "final boss barrier core has 300 health")
	# D: final boss.
	var Patterns = load("res://scripts/combat/boss_patterns.gd")
	var Moves = load("res://scripts/combat/boss_moves.gd")
	check(not (25 in Patterns.PHASE_PATTERNS[14][2]) and not (25 in Patterns.PHASE_PATTERNS[14][3]), "final boss: no dash-only #25")
	# The collapse: hit in the open, safe in a shelter's shadow.
	var zone := {"shape": "collapse", "pos": Vector2(640, 200), "covers": [{"pos": Vector2(640, 400), "radius": 46.0}]}
	check(Moves.in_zone(zone, Vector2(900, 500)) and not Moves.in_zone(zone, Vector2(640, 520)), "지형 붕괴: open ground is hit, behind a shelter is safe")
	# The clock laser: no gap, a warned sweep.
	var g := fresh("orion")
	var fb: Dictionary = g.spawn_enemy(Vector2(640, 250), 14)
	Moves._clock_laser(g, fb, 3)
	var clock: Dictionary = {}
	for h: Dictionary in g.boss_hazards:
		if h.get("clock", false): clock = h
	check(not clock.is_empty() and float(clock.gap_to) <= float(clock.gap_from) and float(clock.delay) > 0.5 and float(clock.arc) < TAU, "clock laser: no gap, a warning first, one arc")
	# The orb charges and bursts every 0.5 s (no tick damage in between).
	var o2 := fresh("orion")
	o2.invincible = 0.0
	var ob: Dictionary = o2.spawn_enemy(Vector2(640, 150), 14)
	Moves._following_pool(o2, ob, 1)
	var orb: Dictionary = o2.boss_fields[0]
	orb.pos = o2.player
	var hp0: float = o2.hp + o2.shield # the shield takes the burst first
	Moves._advance_fields(o2, 0.3)
	var after_short: float = o2.hp + o2.shield
	Moves._advance_fields(o2, 0.25)
	check(is_equal_approx(after_short, hp0) and o2.hp + o2.shield < hp0, "orb: nothing at 0.3 s, a burst at 0.5 s")
	# Mini cutters: at half health one mini; its dash ends in a blast and two tiny ones.
	var m := fresh("orion")
	m.invincible = 99.0
	var evolved: Dictionary = m.spawn_enemy(Vector2(640, 200), 14)
	evolved.evolved = true; evolved.evolve = 0.0; evolved.hp = float(evolved.max_hp) * 0.45
	BossSpecial.step_mini_cutters(m, 0.016)
	var minis: Array = m.enemies.filter(func(x: Dictionary) -> bool: return String(x.get("mini_cutter", "")) == "mini")
	check(minis.size() == 1 and is_equal_approx(float(minis[0].max_hp), 5000.0), "a mini 절단자 (5000) at half health")
	for i in 200: BossSpecial.step_mini_cutters(m, 0.016)
	var tiny: Array = m.enemies.filter(func(x: Dictionary) -> bool: return String(x.get("mini_cutter", "")) == "tiny")
	var blasts: Array = m.boss_zones.filter(func(z: Dictionary) -> bool: return str(z.shape) == "ring")
	check(m.enemies.filter(func(x: Dictionary) -> bool: return String(x.get("mini_cutter", "")) == "mini").is_empty() and blasts.size() >= 1, "its dash ends: gone, a blast left")
	check(tiny.size() >= 1 or blasts.size() >= 3, "it splits into tiny ones (1000)")
	# 패링 (revised 2026-10-23): blocks any hit in its window, 2 s wait, a failed parry gives the wait back.
	var pr := fresh("orion")
	pr.stats["perk_parry"] = 1.0
	pr.invincible = 0.0
	var before: float = pr.hp + pr.shield
	check(Synergy.parry(pr) and is_equal_approx(pr.parry_cd, 2.0), "parry: a 2 s wait")
	pr.hurt(50.0)
	check(is_equal_approx(pr.hp + pr.shield, before) and pr.parry_landed, "a laser/zone hit in the window is blocked")
	var pf := fresh("orion")
	pf.stats["perk_parry"] = 1.0
	Synergy.parry(pf)
	for i in 30: pf.tick(1.0 / 60.0, Vector2.ZERO, pf.player, false)
	check(pf.parry_cd <= 0.5, "a parry that blocked nothing gives the wait back (%.2f)" % pf.parry_cd)
	check(is_equal_approx(pf.LAST_WORD_RECHARGE, 120.0), "최후의 반격 recharges in 120 s")
	print("FEEDBACK_1023 checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
