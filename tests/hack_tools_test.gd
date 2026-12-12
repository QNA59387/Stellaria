extends SceneTree
## Hacked meteors use their own attack on enemies (2026-12-11 user): a hacked 레이저 charges and fires a beam that hurts enemies on it,
## a hacked 돌진 charges through an enemy; a hacked meteor's shots scale with the ship's attack and carry the time between shots, so a
## slow heavy shooter's single hit outweighs a rapid one's; infected meteors cannot be hacked. P1-10: the last seven kinds (블랙홀,
## 프리즘, 성운 포격, 차원 이동, 저격, 방패, 충격파) turn their own attack on unhacked enemies instead of the plain purple shot, never
## on the ship, and an attack that reaches many enemies is one volley (first target the whole share, each further one 25%). Headless.
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh(ship: String = "orion") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 21)
	s.apply_ship(ship)
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.player = Vector2(640, 650)
	return s
func park(s: RefCounted, kind: int, at: Vector2) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, kind)
	e.hp = 1.0e7; e.max_hp = 1.0e7; e.speed = 0.0; e.velocity = Vector2.ZERO; e.entered = true; e.screen_time = 10.0
	return e
func run(s: RefCounted, seconds: float) -> void:
	for f in int(seconds * 60.0):
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, s.player + Vector2(0, -300), false)
		if s.cards.size() > 0: s.cards.clear()
func hacked(s: RefCounted, kind: int, at: Vector2) -> Dictionary:
	var e := park(s, kind, at)
	s.Hack.apply(s, e)
	e.hacked_left = 999
	return e
## Runs and notes whether the hacked meteor `e` ever fired the plain purple shot (no style, no volley) or any hostile shot showed.
var plain_shot := false
var hostile_seen := false
func watch(s: RefCounted, e: Dictionary, seconds: float) -> void:
	plain_shot = false
	hostile_seen = false
	for f in int(seconds * 60.0):
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, s.player + Vector2(0, -300), false)
		if s.cards.size() > 0: s.cards.clear()
		for bullet: Dictionary in s.ally_shots:
			if int(bullet.get("owner", -1)) == int(e.id) and not bullet.has("style") and not bullet.has("volley"): plain_shot = true
		if not s.hostile.is_empty(): hostile_seen = true
func lost(e: Dictionary) -> float:
	return float(e.max_hp) - float(e.hp)
func own_attack(s: RefCounted, e: Dictionary, name: String) -> void:
	check(is_zero_approx(float(s.damage_taken)) and int(s.hits_taken) == 0, "%s: never the ship" % name)
	check(not plain_shot, "%s: no plain purple shot any more" % name)
	check(not hostile_seen, "%s: no hostile shot" % name)
func own_attacks() -> void:
	# 블랙홀: pulls the enemies near it in and crushes them; it leaves the ship and the experience alone.
	var s := fresh()
	s.player = Vector2(800, 420) # 200 from the lens: inside its old pull on the ship
	var lens := hacked(s, 15, Vector2(640, 300))
	var near := park(s, 0, Vector2(790, 300))
	var gem_at := Vector2(560, 300)
	s.gems.append({"pos": gem_at, "value": 1.0, "units": 1.0, "age": 0.0, "velocity": Vector2.ZERO, "attract": 0.0})
	var ship_at: Vector2 = s.player
	var gap_before: float = Vector2(near.pos).distance_to(lens.pos)
	watch(s, lens, 2.5)
	check(lost(near) > 0.0, "블랙홀: crushes an enemy in its reach (%.0f)" % lost(near))
	check(Vector2(near.pos).distance_to(lens.pos) < gap_before - 20.0, "블랙홀: pulls the enemy in (%.0f -> %.0f)" % [gap_before, Vector2(near.pos).distance_to(lens.pos)])
	check(Vector2(s.player).distance_to(ship_at) < 0.5, "블랙홀: does not pull the ship (moved %.1f)" % Vector2(s.player).distance_to(ship_at))
	check(is_zero_approx(float(lens.get("lens_absorbed_xp", 0.0))), "블랙홀: does not swallow experience")
	own_attack(s, lens, "블랙홀")
	# 프리즘: violet rings that cut enemies; the ship's shots pass through them.
	s = fresh()
	var prism := hacked(s, 17, Vector2(640, 250))
	var cut := park(s, 0, Vector2(745, 250))
	watch(s, prism, 3.0)
	var ally_edges := 0
	for edge: Dictionary in s.prism_waves: if bool(edge.get("ally", false)): ally_edges += 1
	check(ally_edges > 0, "프리즘: casts its own rings (%d edges)" % ally_edges)
	check(lost(cut) > 0.0, "프리즘: its rings cut an enemy (%.0f)" % lost(cut))
	if ally_edges > 0:
		var edge: Dictionary = {}
		for one: Dictionary in s.prism_waves: if bool(one.get("ally", false)): edge = one
		var middle: Vector2 = (Vector2(edge.a) + Vector2(edge.b)) * 0.5
		var shot := {"pos": middle + Vector2(0, 8), "damage": 10.0, "radius": 4.0}
		check(not s.SpecialEnemies.intercept_prism(s, shot, middle - Vector2(0, 8)), "프리즘: a ship shot crossing its ring flies on")
	own_attack(s, prism, "프리즘")
	# 성운 포격: its pulse and a ring of shots, one volley.
	s = fresh()
	var pulse := hacked(s, 18, Vector2(640, 300))
	var close := park(s, 0, Vector2(760, 300))
	watch(s, pulse, 1.3)
	check(lost(close) > 0.0, "성운 포격: its pulse hurts an enemy in reach (%.0f)" % lost(close))
	var ring := 0
	for bullet: Dictionary in s.ally_shots: if int(bullet.get("owner", -1)) == int(pulse.id) and bullet.has("volley"): ring += 1
	check(ring >= 6, "성운 포격: and fires a ring of shots (%d in flight)" % ring)
	own_attack(s, pulse, "성운 포격")
	# 차원 이동: leaps beside the nearest enemy and fires a ring there.
	s = fresh()
	var warp := hacked(s, 19, Vector2(300, 300))
	var far := park(s, 0, Vector2(950, 300))
	watch(s, warp, 2.5)
	check(Vector2(warp.pos).distance_to(far.pos) < 260.0, "차원 이동: leaps beside the enemy (%.0f away)" % Vector2(warp.pos).distance_to(far.pos))
	check(lost(far) > 0.0, "차원 이동: and hurts it (%.0f)" % lost(far))
	own_attack(s, warp, "차원 이동")
	# 저격: aims, locks and fires one fast shot.
	s = fresh()
	var sniper := hacked(s, 22, Vector2(250, 300))
	var mark := park(s, 0, Vector2(1050, 320))
	watch(s, sniper, 3.2)
	check(lost(mark) > 0.0, "저격: its shot hits an enemy across the field (%.0f)" % lost(mark))
	check(lost(mark) >= s.Hack.ally_hit(s, s.Hack.SNIPE_PERIOD) * 0.99, "저격: one shot carries its 2.52 s share")
	own_attack(s, sniper, "저격")
	# 방패: throws a plate at an enemy; it shields its own side only, and an unhacked one never shields a hacked meteor.
	s = fresh()
	var shield := hacked(s, 23, Vector2(640, 300))
	var beside := park(s, 0, Vector2(700, 300))
	var friend := hacked(s, 0, Vector2(580, 300))
	var plain_shield := park(s, 23, Vector2(300, 500))
	var turned := hacked(s, 0, Vector2(350, 500))
	var guarded := park(s, 0, Vector2(250, 500))
	watch(s, shield, 2.6)
	check(lost(beside) > 0.0, "방패: its plate hurts an enemy (%.0f)" % lost(beside))
	# The shields, read straight after one cast of each (a hit takes a shield away again).
	for one: Dictionary in [beside, friend, turned, guarded]: one.ally_shields = []
	shield.pos = Vector2(640, 300); beside.pos = Vector2(700, 300); friend.pos = Vector2(580, 300)
	plain_shield.pos = Vector2(300, 500); turned.pos = Vector2(350, 500); guarded.pos = Vector2(250, 500)
	shield.support_timer = 0.0; plain_shield.support_timer = 0.0
	s.SpecialEnemies.step_support(s, 0.0)
	check((beside.get("ally_shields", []) as Array).is_empty(), "방패: a hacked one does not shield an unhacked enemy")
	check(not (friend.get("ally_shields", []) as Array).is_empty(), "방패: a hacked one shields a hacked meteor beside it")
	check((turned.get("ally_shields", []) as Array).is_empty(), "방패: an unhacked one does not shield a hacked meteor")
	check(not (guarded.get("ally_shields", []) as Array).is_empty(), "방패: an unhacked one still shields its own side")
	own_attack(s, shield, "방패")
	# 충격파: a violet ring that hits each unhacked enemy it passes once, never the ship.
	s = fresh()
	s.player = Vector2(640, 420) # inside its reach
	var quake := hacked(s, 25, Vector2(640, 300))
	var ringed := park(s, 0, Vector2(840, 300))
	watch(s, quake, 2.8)
	var ally_waves := 0
	for wave: Dictionary in s.waves: if bool(wave.get("ally", false)): ally_waves += 1
	check(lost(ringed) > 0.0, "충격파: its ring hurts an enemy (%.0f)" % lost(ringed))
	check(absf(lost(ringed) - s.Hack.ally_hit(s, s.Hack.WAVE_PERIOD)) <= s.Hack.ally_hit(s, s.Hack.WAVE_PERIOD) * 0.01, "충격파: once per ring (%.1f vs %.1f)" % [lost(ringed), s.Hack.ally_hit(s, s.Hack.WAVE_PERIOD)])
	own_attack(s, quake, "충격파")
	# The volley rule: the first enemy takes the whole share, each further one 25%, each once.
	s = fresh()
	var v: Dictionary = s.Hack.volley(100.0)
	var a := {"id": 1}; var b := {"id": 2}; var c := {"id": 3}
	var shares := [s.Hack.volley_hit(v, a), s.Hack.volley_hit(v, b), s.Hack.volley_hit(v, c), s.Hack.volley_hit(v, a)]
	check(shares == [100.0, 25.0, 25.0, 0.0], "volley: 100, 25, 25 and nothing twice (%s)" % str(shares))
	s = fresh()
	var burst := hacked(s, 18, Vector2(640, 300))
	var three := [park(s, 0, Vector2(740, 300)), park(s, 0, Vector2(540, 300)), park(s, 0, Vector2(640, 420))]
	watch(s, burst, 1.2)
	var total := 0.0
	for foe: Dictionary in three: total += lost(foe)
	var budget: float = s.Hack.ally_hit(s, s.Hack.PULSE_PERIOD)
	check(absf(total - budget * 1.5) <= budget * 0.02, "volley: a pulse over 3 enemies deals 1.5 shares, not 3 (%.1f vs %.1f)" % [total, budget * 1.5])
	# The laser goes by the same rule now.
	s = fresh()
	var beam_owner := hacked(s, 9, Vector2(200, 300))
	var line := [park(s, 0, Vector2(600, 300)), park(s, 0, Vector2(800, 300)), park(s, 0, Vector2(1000, 300))]
	watch(s, beam_owner, 1.7)
	var beam_total := 0.0
	for foe: Dictionary in line: beam_total += lost(foe)
	var beam_budget: float = s.Hack.ally_hit(s, s.Hack.ALLY_LASER_PERIOD)
	check(absf(beam_total - beam_budget * 1.5) <= beam_budget * 0.02 and lost(line[0]) > lost(line[2]), "volley: one beam over 3 enemies deals 1.5 shares, the nearest the most (%.1f vs %.1f)" % [beam_total, beam_budget * 1.5])
	# 스펙터's 백도어 reuses it: a hacked 성운 포격 that dies fires its pulse once more, not the plain shots.
	s = fresh("spectre")
	var dying := hacked(s, 18, Vector2(640, 300))
	var next_to := park(s, 0, Vector2(760, 300))
	var shots_before: int = s.ally_shots.size()
	s.ship_module.on_kill(dying)
	check(absf(lost(next_to) - s.Hack.ally_hit(s, s.Hack.PULSE_PERIOD)) <= s.Hack.ally_hit(s, s.Hack.PULSE_PERIOD) * 0.01, "백도어: a dying hacked 성운 포격 pulses once (%.1f)" % lost(next_to))
	var plain_backdoor := false
	for bullet: Dictionary in s.ally_shots: if not bullet.has("volley") and not bullet.has("style"): plain_backdoor = true
	check(s.ally_shots.size() > shots_before and not plain_backdoor, "백도어: with its own ring, not the plain shots")
	check(not s.Hack.final_attack(s, park(s, 0, Vector2(200, 200))), "백도어: a kind with no own attack keeps the plain shots")
func verify() -> void:
	own_attacks()
	# 레이저
	var s := fresh()
	var laser := park(s, 9, Vector2(300, 300))
	var foe := park(s, 0, Vector2(900, 300))
	s.Hack.apply(s, laser)
	laser.hacked_left = 999
	run(s, 3.5)
	check(foe.hp < foe.max_hp, "a hacked 레이저 fires a beam that hurts an enemy (%.0f)" % (float(foe.max_hp) - float(foe.hp)))
	check(is_zero_approx(float(s.damage_taken)) and int(s.hits_taken) == 0, "and never the ship")
	# 돌진
	s = fresh()
	var dasher := park(s, 4, Vector2(300, 300))
	var victim := park(s, 0, Vector2(700, 300))
	s.Hack.apply(s, dasher)
	dasher.hacked_left = 999
	var start: Vector2 = dasher.pos
	run(s, 3.5)
	check(victim.hp < victim.max_hp, "a hacked 돌진 charges through an enemy and hurts it (%.0f)" % (float(victim.max_hp) - float(victim.hp)))
	check(Vector2(dasher.pos).distance_to(start) > 100.0, "it moved toward the enemy")
	# Damage scale: the ship's attack and the time between shots.
	s = fresh()
	var one: float = s.Hack.ally_hit(s, 1.0)
	s.stats.damage = 1.0
	check(is_equal_approx(s.Hack.ally_hit(s, 1.0), one * 2.0), "a hacked meteor's hit grows with the ship's attack")
	check(is_equal_approx(s.Hack.ally_hit(s, 2.0), s.Hack.ally_hit(s, 1.0) * 2.0), "and with the time between its shots")
	# Infected cannot be hacked.
	s = fresh()
	var sick: Dictionary = s.spawn_test_enemy(6, true)
	check(not s.Hack.apply(s, sick), "an infected meteor cannot be hacked")
	print("HACK_TOOLS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
