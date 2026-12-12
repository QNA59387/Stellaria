extends SceneTree
## Every hackable kind uses its own attack on enemies while hacked (2026-12-12 user: "해킹된 적 모두가 자신의 공격을 쓰는지").
## One sweep over every kind in play: hacked, next to an unhacked rock, it hurts the rock, never the ship, never fires a hostile
## shot and (but for the shooters, whose own shots these are) never the plain purple shot. Then the details the user named:
## 소형 / 중형 / 대형 ram with their bodies and come again; a hacked 소환's hatchlings are hacked and ram enemies; a hacked 프리즘
## cuts only enemies (its old hostile rings go, its rings never hurt the ship) and its rings break on hostile shots, lasers and
## shockwaves; 단발 / 연사 / 산탄 keep their own patterns; 증폭 amplifies the ship; a hacked 방패's plates do not hurt the ship. Headless.
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 21)
	s.apply_ship("orion")
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.player = Vector2(640, 660)
	return s
func park(s: RefCounted, kind: int, at: Vector2) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, kind)
	e.pos = at; e.hp = 1.0e7; e.max_hp = 1.0e7; e.speed = 0.0; e.velocity = Vector2.ZERO; e.entered = true; e.screen_time = 10.0
	return e
func hacked(s: RefCounted, kind: int, at: Vector2) -> Dictionary:
	var e := park(s, kind, at)
	check(s.Hack.apply(s, e), "kind %d can be hacked" % kind)
	e.hacked_left = 999
	return e
func lost(e: Dictionary) -> float:
	return float(e.max_hp) - float(e.hp)
func frame(s: RefCounted) -> void:
	s.advance_frame(1.0 / 60.0, Vector2.ZERO, s.player + Vector2(0, -300), false)
	if s.cards.size() > 0: s.cards.clear()

## What one watched run saw of the hacked meteor `e`.
var plain_shot := false
var hostile_seen := false
var own_shots := 0
var most_in_a_frame := 0
func watch(s: RefCounted, e: Dictionary, seconds: float) -> void:
	plain_shot = false; hostile_seen = false; own_shots = 0; most_in_a_frame = 0
	for f in int(seconds * 60.0):
		frame(s)
		var fresh_now := 0
		for bullet: Dictionary in s.ally_shots:
			if int(bullet.get("owner", -1)) != int(e.id) or bullet.has("test_seen"): continue
			bullet.test_seen = true
			fresh_now += 1
			if not bullet.has("style") and not bullet.has("volley"): plain_shot = true
		own_shots += fresh_now
		most_in_a_frame = maxi(most_in_a_frame, fresh_now)
		if not s.hostile.is_empty(): hostile_seen = true

const NAMES := {0: "중형", 1: "소형", 2: "대형", 4: "돌진", 5: "연속 돌진", 6: "단발", 7: "연사", 8: "산탄", 9: "레이저", 15: "블랙홀",
	16: "지뢰", 17: "프리즘", 18: "성운 포격", 19: "차원 이동", 20: "혜성", 21: "소환", 22: "저격", 23: "방패", 25: "충격파"}
## How far the rock stands from each kind and how long to watch it (its own reach and clock).
const SETUP := {0: [300, 4.0], 1: [300, 4.0], 2: [300, 4.0], 4: [400, 4.0], 5: [400, 4.0], 6: [300, 4.0], 7: [300, 4.0],
	8: [300, 4.0], 9: [600, 4.0], 15: [150, 3.0], 16: [300, 4.0], 17: [105, 3.0], 18: [120, 2.0], 19: [650, 3.0], 20: [400, 4.0],
	21: [300, 5.0], 22: [800, 3.5], 23: [300, 3.0], 25: [200, 3.0]}

func sweep() -> void:
	for kind: int in SETUP:
		var s := fresh()
		var e := hacked(s, kind, Vector2(300, 300))
		var rock := park(s, 0, Vector2(300.0 + float(SETUP[kind][0]), 300))
		watch(s, e, float(SETUP[kind][1]))
		var name: String = NAMES[kind]
		check(lost(rock) > 0.0, "%s: hurts the enemy with its own attack (%.0f)" % [name, lost(rock)])
		check(is_zero_approx(float(s.damage_taken)) and int(s.hits_taken) == 0, "%s: never the ship" % name)
		check(not hostile_seen, "%s: no hostile shot" % name)
		if kind not in [6, 7, 8]: check(not plain_shot, "%s: not the plain purple shot" % name)
	# 증폭: its own attack amplifies its side -- now the ship.
	var s := fresh()
	hacked(s, 10, Vector2(640, 400))
	park(s, 0, Vector2(300, 200))
	watch(s, s.enemies[0], 4.0)
	check(s.Hack.amp_on(s), "증폭: flies to the ship and amplifies it")
	check(is_zero_approx(float(s.damage_taken)), "증폭: never the ship")

## 소형 / 중형 / 대형 ram with their bodies, bounce off and come again; the smaller rams more often and lighter.
func rams() -> void:
	var per_hit := {}
	for kind: int in [1, 0, 2]:
		var s := fresh()
		var e := hacked(s, kind, Vector2(300, 300))
		var rock := park(s, 0, Vector2(560, 300))
		var rock_start: Vector2 = rock.pos
		watch(s, e, 6.0)
		var rams := int(e.get("hack_rams", 0))
		var name: String = NAMES[kind]
		check(rams >= 2, "%s: rams the enemy and comes again (%d rams in 6 s)" % [name, rams])
		check(own_shots == 0, "%s: fires nothing (%d shots)" % [name, own_shots])
		var one: float = s.Hack.ram_damage(s, e)
		check(rams > 0 and absf(lost(rock) - one * float(rams)) <= one * 0.02 * float(rams), "%s: each ram is one hit of its share (%.1f vs %d x %.1f)" % [name, lost(rock), rams, one])
		check(Vector2(rock.pos).distance_to(rock_start) > 5.0, "%s: the ram throws the enemy (moved %.0f)" % [name, Vector2(rock.pos).distance_to(rock_start)])
		check(is_zero_approx(float(s.damage_taken)), "%s: never the ship" % name)
		per_hit[kind] = one
	check(float(per_hit[1]) < float(per_hit[0]) and float(per_hit[0]) < float(per_hit[2]), "the large rock hits hardest, the small one lightest (%s)" % str(per_hit))
	# It does not ram a hacked meteor or the ship: with only hacked company it waits.
	var s := fresh()
	var lone := hacked(s, 0, Vector2(400, 300))
	var friend := hacked(s, 1, Vector2(600, 300))
	s.player = Vector2(450, 330)
	watch(s, lone, 2.0)
	check(int(lone.get("hack_rams", 0)) == 0 and is_zero_approx(lost(friend)), "a hacked rock never rams a hacked meteor")
	check(is_zero_approx(float(s.damage_taken)), "a hacked rock never hurts the ship, even touching it")

## A hacked 소환's hatchlings are hacked too and ram enemies; they never hurt the ship.
func hatchlings() -> void:
	var s := fresh()
	var nest := hacked(s, 21, Vector2(300, 300))
	var rock := park(s, 0, Vector2(650, 300))
	var seen := 0
	var all_hacked := true
	for f in 300:
		frame(s)
		for other: Dictionary in s.enemies:
			if not bool(other.get("hatchling", false)) or other.has("test_seen"): continue
			other.test_seen = true
			seen += 1
			if not s.Hack.is_hacked(other) or not bool(other.get("hack_rammer", false)): all_hacked = false
	check(seen >= 2, "소환: hatches while hacked (%d hatchlings in 5 s)" % seen)
	check(all_hacked, "소환: every hatchling it hatches is hacked")
	check(lost(rock) > 0.0, "소환: its hatchlings ram the enemy (%.0f)" % lost(rock))
	check(is_zero_approx(float(s.damage_taken)), "소환: neither it nor its hatchlings hurt the ship")
	for bullet: Dictionary in s.ally_shots: check(int(bullet.get("owner", -1)) == int(nest.id), "소환: its hatchlings fire nothing")

## A hacked 프리즘 cuts only enemies, and its rings break on the enemies' shots, lasers and shockwaves.
func prism() -> void:
	# Its hostile rings from before the hack go at once.
	var s := fresh()
	var p := park(s, 17, Vector2(640, 300))
	s.SpecialEnemies.emit_prism(s, p)
	var hostile_rings := 0
	for edge: Dictionary in s.prism_waves: if not bool(edge.get("ally", false)): hostile_rings += 1
	check(hostile_rings > 0, "프리즘: an unhacked one casts hostile rings (%d sides)" % hostile_rings)
	s.Hack.apply(s, p)
	p.hacked_left = 999
	frame(s)
	var left := 0
	for edge: Dictionary in s.prism_waves: if not bool(edge.get("ally", false)) and int(edge.owner) == int(p.id): left += 1
	check(left == 0, "프리즘: hacked, its hostile rings go at once (%d sides left)" % left)
	# Its rings never hurt the ship, even standing in them; they cut an unhacked enemy, not a hacked one.
	s = fresh()
	p = hacked(s, 17, Vector2(640, 400))
	var foe := park(s, 0, Vector2(745, 400))
	var friend := hacked(s, 23, Vector2(535, 400))
	friend.satellites = []
	s.player = Vector2(640, 480)
	for f in 180:
		s.player = Vector2(640, 480)
		frame(s)
	check(is_zero_approx(float(s.damage_taken)) and int(s.hits_taken) == 0, "프리즘: its rings never hurt the ship in them")
	check(lost(foe) > 0.0, "프리즘: its rings cut an unhacked enemy (%.0f)" % lost(foe))
	check(is_zero_approx(lost(friend)), "프리즘: they leave a hacked meteor alone (%.0f)" % lost(friend))
	# A hostile shot that crosses a violet ring breaks it and stops; one that misses flies on.
	s = fresh()
	p = hacked(s, 17, Vector2(640, 300))
	s.SpecialEnemies.emit_prism(s, p, s.Hack.volley(10.0))
	var edge: Dictionary = {}
	for one: Dictionary in s.prism_waves: if bool(one.get("ally", false)): edge = one
	var middle: Vector2 = (Vector2(edge.a) + Vector2(edge.b)) * 0.5
	var across: Vector2 = (Vector2(edge.b) - Vector2(edge.a)).orthogonal().normalized()
	var stopped := {"pos": middle - across * 8.0, "velocity": across * 600.0, "damage": 5.0, "radius": 4.0, "source": 6, "age": 0.0}
	var wide := {"pos": Vector2(100, 100), "velocity": Vector2(0, 600), "damage": 5.0, "radius": 4.0, "source": 6, "age": 0.0}
	s.hostile.append(stopped)
	s.hostile.append(wide)
	s.Effects.hostile_step(s, 1.0 / 60.0)
	var shot_broke := 0
	for one: Dictionary in s.prism_waves: if bool(one.get("ally", false)) and float(one.hp) <= 0.0: shot_broke += 1
	check(shot_broke == 1, "프리즘: a hostile shot breaks one side of its rings (%d)" % shot_broke)
	check(not s.hostile.has(stopped), "프리즘: and stops there")
	check(s.hostile.has(wide), "프리즘: a hostile shot that misses flies on")
	# A hostile laser breaks every ring side it crosses, not the others.
	s = fresh()
	p = hacked(s, 17, Vector2(640, 300))
	s.SpecialEnemies.emit_prism(s, p, s.Hack.volley(10.0))
	var laser := park(s, 9, Vector2(200, 300))
	laser.aim = Vector2(1200, 300); laser.warning = 0.0; laser.laser = 0.5; laser.attack = 3.0
	s.SpecialEnemies.step_laser(s, laser, 1.0 / 60.0)
	var broken := 0
	var total := 0
	for one: Dictionary in s.prism_waves:
		if not bool(one.get("ally", false)): continue
		total += 1
		if float(one.hp) <= 0.0: broken += 1
	check(broken >= 2 and broken < total, "프리즘: a hostile laser breaks the ring sides it crosses (%d of %d)" % [broken, total])
	# A hostile shockwave ring breaks the sides it passes.
	s = fresh()
	p = hacked(s, 17, Vector2(640, 300))
	s.SpecialEnemies.emit_prism(s, p, s.Hack.volley(10.0))
	s.waves.append({"pos": Vector2(760, 300), "radius": 5.0, "limit": s.SpecialEnemies.WAVE_RADIUS, "hit": false, "damage": 1.0})
	for f in 70: s.SpecialEnemies.step_waves(s, 1.0 / 60.0)
	broken = 0
	for one: Dictionary in s.prism_waves: if bool(one.get("ally", false)) and float(one.hp) <= 0.0: broken += 1
	check(broken > 0, "프리즘: a hostile shockwave breaks the ring sides it passes (%d)" % broken)

## 단발 / 연사 / 산탄 fire their own patterns at enemies: 산탄 several pellets at once, 연사 more often than 단발.
func shooters() -> void:
	var fired := {}
	var widest := {}
	for kind: int in [6, 7, 8]:
		var s := fresh()
		var e := hacked(s, kind, Vector2(300, 300))
		park(s, 0, Vector2(600, 300))
		watch(s, e, 5.0)
		fired[kind] = own_shots
		widest[kind] = most_in_a_frame
	check(int(widest[8]) >= 3, "산탄: several pellets at once (%d)" % int(widest[8]))
	check(int(widest[6]) == 1, "단발: one shot at a time (%d)" % int(widest[6]))
	check(int(fired[7]) > int(fired[6]), "연사: fires more often than 단발 (%d vs %d)" % [int(fired[7]), int(fired[6])])

## A hacked 방패's plates do not hurt the ship (an unhacked one's do).
func shield_plates() -> void:
	for turned: bool in [false, true]:
		var s := fresh()
		var e := park(s, 23, Vector2(640, 600))
		if turned:
			s.Hack.apply(s, e)
			e.hacked_left = 999
		var ring: float = float(e.radius) + 18.0
		for f in 120:
			e.pos = Vector2(640, 600); e.velocity = Vector2.ZERO
			s.player = Vector2(640.0 + ring, 600.0)
			frame(s)
		if turned: check(is_zero_approx(float(s.damage_taken)) and int(s.hits_taken) == 0, "방패: a hacked one's plates do not hurt the ship")
		else: check(float(s.damage_taken) > 0.0, "방패: an unhacked one's plates do (the setup reaches them)")

func verify() -> void:
	sweep()
	rams()
	hatchlings()
	prism()
	shooters()
	shield_plates()
	print("HACK_EVERY_KIND checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
