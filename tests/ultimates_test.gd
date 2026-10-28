extends SceneTree
## The six ultimates (2026-10-16).
const State = preload("res://scripts/core/run_state.gd")
const Ultimates = preload("res://scripts/core/ultimates.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func fresh(id: String) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 20261017)
	s.apply_ship(id)
	s.spawning = false; s.treasure_next = INF; s.player = Vector2(600, 400)
	return s

func target(s: RefCounted, at: Vector2, hp: float = 1000.0) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, 0)
	e.pos = at; e.hp = hp; e.max_hp = hp; e.speed = 0
	return e

func fire(s: RefCounted) -> void:
	s.add_ult(1000.0)
	s.try_ultimate()

func verify() -> void:
	# --- 오리온
	# 역행 (2026-10-22): 5 s of flying recorded, then hurt; the ultimate flies back and restores.
	var s := fresh("orion")
	s.player = Vector2(300, 500)
	var start_hp: float = s.hp
	for i in 300: s.tick(1.0 / 60.0, Vector2(1, 0), Vector2(640, 100), false) # 5 s flying right
	var five_ago: Vector2 = s.rewind_log[0].pos
	check(s.rewind_log.size() == 100 and five_ago.x < 330.0, "the last 5 s are recorded, 20 samples a second")
	var score_before: int = s.score
	s.hp = 30.0; s.shield = 0.0; s.shield_lock = 8.0; s.stamina = 0.0
	var pushed := target(s, Vector2(five_ago) + Vector2(60, 0))
	pushed.kind = 0
	s.hostile.append({"pos": Vector2(five_ago) + Vector2(0, 80), "velocity": Vector2.ZERO, "damage": 10.0, "radius": 5.0, "age": 0.0})
	fire(s)
	check(s.ult_rewind > 0.5 and s.invincible > 0.5, "it flies back, untouchable")
	var mid := Vector2(s.player)
	s.tick(0.3, Vector2(0, 1), Vector2(640, 100), false)
	check(s.player.x < mid.x and s.ult_rewind > 0.0, "the ship goes back along its path and does not take the controls")
	for i in 30: s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(640, 100), false)
	check(s.ult_rewind <= 0.0 and s.player.distance_to(five_ago) < 30.0, "it arrives where it was 5 s ago")
	check(absf(s.hp - start_hp) < 1.0 and s.shield > 0.0 and s.shield_lock <= 0.01 and s.stamina > 50.0, "health, shield, shield wait and stamina as they were then (health within regeneration: 집중 raises the ceiling)")
	check(s.invincible > 0.8 and s.hostile.is_empty() and Vector2(pushed.pos).distance_to(s.player) > 200.0 and s.score == score_before, "1 s invincible, nearby enemy pushed off, shots close by gone; score untouched")
	# --- 플레어
	s = fresh("flare")
	var reach_before: float = s.flame_reach()
	var half_before: float = s.flame_half_angle()
	fire(s)
	check(is_equal_approx(s.flame_reach(), reach_before * 1.3) and is_equal_approx(s.flame_half_angle(), half_before + PI / 12.0), "태양 폭발: the flame reaches 30% further and opens 30 degrees wider (2026-10-24)")
	s.start_upgrade = "su_flare_ring"
	var ring_dps: float = s.flame_dps()
	s.ult_fire = 0.0
	check(is_equal_approx(ring_dps, s.flame_dps() * 1.3), "with 전방위 화염 it burns 30% harder instead")
	# --- 스플리터
	s = fresh("splitter")
	var rocks: Array = []
	for i in 6: rocks.append(target(s, Vector2(500 + i * 90, 300 + (i % 2) * 80)))
	fire(s)
	s.tick(0.2, Vector2.ZERO, s.player, false)
	var struck := 0
	for r: Dictionary in rocks:
		if float(r.hp) < float(r.max_hp) or float(r.get("stun_time", 0.0)) > 0.0: struck += 1
	check(s.ult_storm > 2.0 and struck >= 1, "번개 폭풍: random enemies are struck (%d)" % struck)
	for i in 30: s.tick(0.1, Vector2.ZERO, s.player, false)
	check(s.ult_storm <= 0.0, "and it ends after three seconds")
	# --- 타이탄
	s = fresh("titan")
	var near := target(s, Vector2(700, 400))
	var hp0: float = s.hp; var sh0: float = s.shield
	fire(s)
	s.hurt(500.0)
	check(is_equal_approx(s.hp, hp0) and is_equal_approx(s.shield, sh0) and is_equal_approx(s.ult_absorbed, 1250.0), "철벽 요새: nothing gets through and blocked damage is stored at 250%")
	check(is_equal_approx(Ultimates.fortress_charge(s), minf(10.0, 1250.0 / s.max_hp)), "the amplified stored damage is measured over max health, up to 1000%")
	s.ult_absorbed = 100000.0
	check(is_equal_approx(Ultimates.fortress_charge(s), 10.0) and is_equal_approx(Ultimates.fortress_power(s), s.attack_damage() * 104.0), "and the shockwave follows attack: 50x at 100%, 104x at 1000%")
	# The shortened 3 s fortress reaches 600% through continuous ramming.
	var hug := fresh("titan")
	var wall := target(hug, hug.player, 1.0e9)
	fire(hug)
	var top := 0.0
	for i in 350:
		wall.pos = hug.player; wall.velocity = Vector2.ZERO # a wall held in place (collisions push bodies apart since 2026-10-24)
		hug.tick(1.0 / 60.0, Vector2.ZERO, hug.player, false)
		top = maxf(top, Ultimates.fortress_charge(hug))
	check(top >= 6.0 - 0.001 and top < 6.5, "ramming through the 3 s 철벽 요새 reaches about 600%% (got %d%%)" % roundi(top * 100.0))
	s.ult_absorbed = 500.0
	for i in 70: s.tick(0.1, Vector2.ZERO, s.player, false)
	check(s.ult_fortress <= 0.0 and near.hp < 1000.0 and s.ult_absorbed == 0.0, "and goes out as a shockwave when it ends")
	# --- 스위프트
	s = fresh("swift")
	var boss := target(s, Vector2(800, 400))
	boss.kind = 13
	s.BossFlow.initialize(boss)
	var runner := target(s, Vector2(700, 300)); runner.speed = 60.0
	var before: Vector2 = runner.pos
	s.hostile.append({"pos": Vector2(900, 300), "velocity": Vector2(-100, 0), "damage": 5.0, "radius": 5.0, "source": 6, "age": 0.0})
	fire(s)
	for i in 10: s.tick(0.1, Vector2.ZERO, s.player, false)
	check(runner.pos == before and s.hostile[0].pos == Vector2(900, 300), "절대영도: enemies and their shots stand still")
	for i in 45: s.tick(0.1, Vector2.ZERO, s.player, false)
	check(s.ult_freeze <= 0.0, "and it lets go after five seconds")
	s.enemies.erase(boss)
	# --- 피어서 on a boss (user decision 2026-10-23): 25% per cast, locked after two casts while the pboss lives.
	var pb := fresh("piercer")
	var pboss: Dictionary = pb.spawn_enemy(pb.player, 13)
	pboss.speed = 0.0; pboss.velocity = Vector2.ZERO; pboss.pos = pb.player
	var full: float = float(pboss.max_hp)
	var anchor: Vector2 = pb.player
	for cast in 2:
		fire(pb)
		for i in 300:
			pb.player = anchor; pboss.pos = anchor # held together (the boss's body pushes the ship away since 2026-10-24)
			pb.invincible = 99.0; pb.hp = pb.max_hp # the boss's body would kill the ship over 10 s
			pb.tick(1.0 / 60.0, Vector2.ZERO, pb.player, false)
			pboss.hp = maxf(float(pboss.hp), float(pboss.max_hp) * 0.5) # the held-together rams (2026-10-24) must not kill it here
		check(is_equal_approx(float(pboss.get("ult_cut", 0.0)), 0.25 * float(cast + 1)), "cast %d cuts the boss to -%d%% (got %.2f)" % [cast + 1, 25 * (cast + 1), float(pboss.get("ult_cut", 0.0))])
	pb.add_ult(1000.0)
	check(Ultimates.locked(pb) and not pb.try_ultimate(), "after two casts on a living boss the ultimate is locked")
	pboss.hp = 0.0
	check(not Ultimates.locked(pb), "and unlocks when that boss is gone (max %.0f)" % full)
	# --- 피어서
	s = fresh("piercer")
	s.hp = 50.0
	var inside := target(s, Vector2(700, 400), 1000.0)
	var outside := target(s, Vector2(1200, 100), 1000.0)
	fire(s)
	check(not s.ult_zone.is_empty() and s.ult_zone.pos == s.player, "절대 균열: a field opens at the ship's position")
	s.tick(0.05, Vector2.ZERO, s.player, false)
	check(is_equal_approx(float(inside.get("ult_cut", 0.0)), 0.08) and float(outside.get("ult_cut", 0.0)) == 0.0 and inside.max_hp < 1000.0 * 1.0 + 1e9, "8%% of maximum health goes at once, only inside")
	check(s.hp > 50.0, "and the ship gets one health back")
	s.player = Vector2(100, 100) # moving away does not move the field
	for i in 76: s.tick(0.05, Vector2.ZERO, s.player, false)
	check(inside.hp <= 0.0 and bool(inside.get("void_burst", false)), "a meteor is cut all the way and bursts (2026-10-22)")
	check(s.void_echoes.size() == 1, "and leaves an afterimage")
	var passer := target(s, Vector2(s.void_echoes[0].pos), 1000.0)
	s.surge_time = 0.0 # no difficulty growth during the check
	s.tick(0.05, Vector2.ZERO, s.player, false)
	var touched_max: float = float(passer.max_hp) + float(passer.get("echo_rate", 0.0)) * 0.05
	for i in 70: s.tick(0.05, Vector2.ZERO, s.player, false)
	check(bool(passer.get("echo_touched", false)) and float(passer.get("echo_drain", 1.0)) <= 0.0 and float(passer.max_hp) < touched_max * 0.75, "a meteor touching it loses about 30%% of its maximum health over 3 s (%.0f of %.0f; the last field cut also hit it)" % [float(passer.max_hp), touched_max])
	var after: float = float(passer.max_hp)
	for i in 70: s.tick(0.05, Vector2.ZERO, s.player, false)
	check(is_equal_approx(float(passer.max_hp), after), "only once")
	var big := target(s, Vector2(700, 420), 3000.0)
	big.kind = 14
	s.player = Vector2(100, 100)
	print("ULT ok")
	check(Ultimates.ZONE_CAP == 0.5 and Ultimates.ZONE_TICK == 0.25 and Ultimates.ZONE_CUT == 0.08, "zone numbers as specified")
	print("ULTIMATES checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
