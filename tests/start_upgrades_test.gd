extends SceneTree
## The 18 per-ship starting upgrades (docs/ai/START_UPGRADES_20261023.md), headless.
const State = preload("res://scripts/core/run_state.gd")
const StartUpgrades = preload("res://scripts/core/start_upgrades.gd")
const ShipKits = preload("res://scripts/core/ship_kits.gd")
const Ultimates = preload("res://scripts/core/ultimates.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func fresh(ship: String, upgrade: String = "") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 1023)
	s.apply_ship(ship)
	s.start_upgrade = upgrade
	s.spawning = false; s.treasure_next = INF; s.player = Vector2(640, 500)
	return s

func foe(s: RefCounted, at: Vector2, hp: float = 1.0e6, kind: int = 0) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, kind)
	e.pos = at; e.hp = hp; e.max_hp = hp; e.speed = 0.0; e.velocity = Vector2.ZERO
	return e

func step(s: RefCounted, seconds: float, move: Vector2 = Vector2.ZERO, firing: bool = false, mouse: Vector2 = Vector2(640, 100)) -> void:
	var n := int(seconds * 60.0)
	for i in n: s.tick(1.0 / 60.0, move, mouse, firing)

func _initialize() -> void:
	await process_frame
	# --- The data: exactly three per ship, ids apart from the cards, never offered as level-up cards.
	for ship: String in ["orion", "flare", "splitter", "titan", "swift", "piercer"]:
		check(StartUpgrades.of(ship).size() == 3, "%s has exactly three starting upgrades" % ship)
	var any := fresh("orion")
	var ids := {}
	for card: Dictionary in any.pool: ids[String(card.id)] = true
	var clash := false
	for ship: String in StartUpgrades.UPGRADES:
		for up: Dictionary in StartUpgrades.UPGRADES[ship]:
			if ids.has(String(up.id)): clash = true
	check(not clash, "no starting upgrade id is a card id (never drawn at a level-up)")
	check(String(fresh("orion").start_upgrade) == "", "a run starts with no upgrade unless one is chosen")

	# --- 오리온
	var o := fresh("orion", "su_orion_perfect")
	o.last_hit_at = o.elapsed
	step(o, 2.9)
	check(not ShipKits.focused(o), "focus not yet at 2.9 s")
	step(o, 0.2)
	check(ShipKits.focused(o), "focus at 3 s")
	check(is_equal_approx(ShipKits.attack_factor(o), 1.5) and is_equal_approx(ShipKits.rate_factor(o), 1.3), "완벽주의자: attack +50% in all, rate +30%")
	o.shield = 0.0; o.invincible = 0.0
	var hp_before: float = o.hp
	o.hurt(40.0)
	check(is_equal_approx(hp_before - o.hp, 20.0 * Synergy.hp_hit_factor(o)), "the first hit in focus is halved (%.1f of 40)" % (hp_before - o.hp))
	check(not ShipKits.focused(o), "and it ends the focus")
	var plain := fresh("orion")
	plain.last_hit_at = -99.0
	check(is_equal_approx(ShipKits.attack_factor(plain), 1.3), "plain 오리온 keeps +30%")
	# 집중 교란: every third main-shot hit is a guaranteed critical (200% final) and seals attacks for one second in radius 75.
	var t := fresh("orion", "su_orion_twin")
	var a := foe(t, Vector2(640, 300)); var b := foe(t, Vector2(680, 300)); var far_enemy := foe(t, Vector2(800, 300))
	var disrupt_shot := {"damage": 1.0, "hit": {}, "src": "main", "velocity": Vector2.UP * 300.0, "radius": 4.0, "disrupt": false}
	var third_shot: Dictionary = disrupt_shot.duplicate(true); third_shot.disrupt = true
	t.Effects.impact(t, disrupt_shot.duplicate(true), a)
	t.Effects.impact(t, disrupt_shot.duplicate(true), a)
	check(float(a.get("seal_until", 0.0)) <= t.elapsed, "집중 교란: first two hits do not seal")
	t.Effects.impact(t, third_shot, a)
	check(float(a.seal_until) - t.elapsed >= 0.99 and float(b.seal_until) - t.elapsed >= 0.99, "집중 교란: third hit seals enemies within 75 for one second")
	check(float(far_enemy.get("seal_until", 0.0)) <= t.elapsed, "집중 교란: enemies outside radius 75 are untouched")
	var gun_target := {"id": 0, "pos": t.player + Vector2.UP * 300.0}
	t.stats["crit"] = -0.05
	for i in 3: t._volley(gun_target, 1.0)
	check(t.bullets.size() == 3 and bool(t.bullets[2].crit) and is_equal_approx(float(t.bullets[2].damage), float(t.bullets[0].damage) * 2.0), "집중 교란: third shot is 200% final including its guaranteed critical")
	# 이중 격발은 피해 후속탄을 내지만 세 번째 집중 교란 특수탄은 한 번만 발사한다.
	var repeat := fresh("orion", "su_orion_twin")
	repeat.shots_fired = 2
	repeat._volley(gun_target, 1.0)
	repeat._volley(gun_target, 0.3, 1, false, false)
	check(repeat.bullets.size() == 2 and bool(repeat.bullets[0].disrupt) and not bool(repeat.bullets[1].disrupt), "집중 교란: 이중 격발 후속탄은 특수 탄을 복제하지 않음")
	var accelerated := fresh("swift", "su_swift_twin")
	accelerated.swift_attacks = 1
	accelerated._volley(gun_target, 1.0)
	accelerated._volley(gun_target, 0.3, 1, false, false)
	check(accelerated.bullets.size() == 4 and accelerated.bullets.filter(func(x: Dictionary) -> bool: return bool(x.get("accel_shot", false))).size() == 2, "후속 발사는 스위프트 가속 특수탄을 다시 만들지 않음")
	var barrel := fresh("orion")
	barrel.stats["crit"] = -0.05; barrel.stats["shots"] = 1.0; barrel.owned["double"] = 1
	barrel._volley(gun_target, 1.0)
	check(barrel.bullets.size() == 2 and is_equal_approx(float(barrel.bullets[1].damage), float(barrel.bullets[0].damage) * 0.3), "전설 쌍열 포신의 추가 탄은 원탄 30% 피해")
	barrel.bullets.clear(); barrel.stats["shots"] = 2.0; barrel.owned["scatter"] = 1
	barrel._volley(gun_target, 1.0)
	check(barrel.bullets.size() == 3 and is_equal_approx(float(barrel.bullets[1].damage), float(barrel.bullets[0].damage) * 0.5) and is_equal_approx(float(barrel.bullets[2].damage), float(barrel.bullets[0].damage) * 0.5), "신화 승급은 기존·신규 추가 탄 모두 50% 피해")
	# 보스는 이동할 수 있지만 현재 공격은 즉시 끊기고 정확히 0.5초만 봉쇄된다.
	var stopped := fresh("orion", "su_orion_twin")
	var stopped_boss := foe(stopped, Vector2(640, 300), 1.0e6, 13)
	stopped_boss.warning = 1.0; stopped_boss.dash = 1.0; stopped_boss.laser = 1.0; stopped_boss.speed = 90.0
	stopped.boss_hazards.append({"owner": stopped_boss.id, "life": 5.0})
	ShipKits.on_bullet_hit(stopped, {"disrupt": true}, stopped_boss)
	check(is_equal_approx(float(stopped_boss.seal_until) - stopped.elapsed, 0.5), "집중 교란: boss attack seal is 0.5 s")
	check(float(stopped_boss.warning) == 0.0 and float(stopped_boss.dash) == 0.0 and float(stopped_boss.laser) == 0.0 and stopped.boss_hazards.is_empty(), "집중 교란: an active boss pattern is interrupted and owned hazards are removed")
	check(float(stopped_boss.speed) == 90.0, "집중 교란: boss movement itself remains available")
	# 시간 붕괴: wider, twice as strong, sealing (5 s, a boss 2.5 s), the sealed still move.
	var c := fresh("orion", "su_orion_collapse")
	var near := foe(c, c.player + Vector2(300, 0), 1.0e6, 6)
	var boss := foe(c, c.player + Vector2(-300, 0), 1.0e6, 13)
	Ultimates._rewind_wave(c, c.player)
	check(float(near.get("seal_until", 0.0)) - c.elapsed > 4.9 and float(boss.get("seal_until", 0.0)) - c.elapsed > 2.4 and float(boss.get("seal_until", 0.0)) - c.elapsed < 2.6, "시간 붕괴 reaches 338 px (260 x 1.3) and seals: 5 s, a boss 2.5 s")
	var far := foe(fresh("orion"), Vector2(0, 0))
	var plain_wave := fresh("orion")
	var target := foe(plain_wave, plain_wave.player + Vector2(300, 0))
	Ultimates._rewind_wave(plain_wave, plain_wave.player)
	check(is_equal_approx(target.hp, target.max_hp), "without it 300 px is out of reach")
	var dmg_plain := fresh("orion"); var dmg_up := fresh("orion", "su_orion_collapse")
	var p1 := foe(dmg_plain, dmg_plain.player + Vector2(100, 0)); var p2 := foe(dmg_up, dmg_up.player + Vector2(100, 0))
	Ultimates._rewind_wave(dmg_plain, dmg_plain.player); Ultimates._rewind_wave(dmg_up, dmg_up.player)
	check(is_equal_approx(p2.max_hp - p2.hp, 2.25 * (p1.max_hp - p1.hp)), "the wave hits 2.25 times as hard")
	var sealed := fresh("orion", "su_orion_collapse")
	var gunner := foe(sealed, Vector2(640, 200), 1.0e6, 6)
	gunner.speed = 80.0
	gunner.seal_until = sealed.elapsed + 5.0
	var shots_before: int = sealed.hostile.size()
	var start_pos: Vector2 = gunner.pos
	sealed.invincible = 99.0
	step(sealed, 3.0)
	check(sealed.hostile.size() == shots_before, "a sealed shooter fires nothing")

	# --- 플레어
	var fl := fresh("flare")
	var kit: Dictionary = ShipKits.weapon("flare")
	var cone: float = rad_to_deg(State.FLAME_HALF_ANGLE * 2.0)
	check(absf(cone - 60.0) < 0.5, "the flame cone is 60 degrees (%.1f)" % cone)
	fl.aim = Vector2.UP
	var ahead := foe(fl, fl.player + Vector2(0, -150)); var aside := foe(fl, fl.player + Vector2(150, 0)); var past := foe(fl, fl.player + Vector2(0, -fl.flame_reach() - 60.0))
	fl.flame_on = true
	for i in 30: fl._flamethrower(1.0 / 60.0)
	check(ahead.hp < ahead.max_hp and is_equal_approx(aside.hp, aside.max_hp) and is_equal_approx(past.hp, past.max_hp), "the flamethrower burns what is in the cone and reach, nothing beside or beyond")
	check(not fl.flame_puffs.is_empty() and fl.flame_puffs.size() <= 36 and fl.bullets.is_empty(), "it is a stream of flame (a small pool of puffs), no bullets")
	var rg := fresh("flare")
	var reach0: float = rg.flame_reach()
	var v0: float = rg.stat("velocity")
	rg.stats["velocity"] = v0 + 0.24
	rg.aim = Vector2.UP
	var plain_flame := fresh("flare"); plain_flame.aim = Vector2.UP
	check(is_equal_approx(rg.flame_reach(), reach0 * (1.0 + v0 + 0.24) / (1.0 + v0)) and rg.flame_covers(rg.player + Vector2(0, -reach0 * 1.15), 0.0) and not plain_flame.flame_covers(plain_flame.player + Vector2(0, -reach0 * 1.15), 0.0), "탄속 cards lengthen the flame's reach, and its hit area with it")
	var ring := fresh("flare", "su_flare_ring")
	var hits := []
	for d: Vector2 in [Vector2(150, 0), Vector2(-150, 0), Vector2(0, 150), Vector2(0, -150)]: hits.append(foe(ring, ring.player + d))
	ring.aim = Vector2.UP
	ring.flame_on = true
	for i in 30: ring._flamethrower(1.0 / 60.0)
	check(hits.all(func(e: Dictionary) -> bool: return e.hp < e.max_hp), "전방위 화염 burns front, back and sides (critical rolls differ)")
	check(is_equal_approx(StartUpgrades.value(ring, "su_flare_ring", "enemy_damage", 0.0), 0.05), "전방위 화염 gains 5% damage per enemy currently attacked")
	var focus := fresh("flare", "su_flare_focus")
	var burner := foe(focus, Vector2(640, 300))
	for i in 20:
		var before: float = burner.hp
		focus.Effects.impact(focus, {"damage": 10.0, "hit": {}, "velocity": Vector2.UP, "radius": 10.0}, burner)
	check(int(burner.flare_focus) >= 11, "집중 연소 stacks on the same target")
	var top_hit: float
	var b0: float = burner.hp
	focus.Effects.impact(focus, {"damage": 10.0, "hit": {}, "velocity": Vector2.UP, "radius": 10.0}, burner)
	top_hit = b0 - burner.hp
	check(top_hit > 10.0 * 1.99 and top_hit < 10.0 * 2.01 + 1.0, "집중 연소 tops out at +100%% (%.1f of 10)" % top_hit)
	var chain := fresh("flare", "su_flare_chain")
	var dying := foe(chain, Vector2(640, 300), 100.0)
	var side := foe(chain, Vector2(700, 300), 1000.0)
	var big := foe(chain, Vector2(600, 300), 1.0e5, 13)
	dying.burn_time = 2.0
	ShipKits.on_kill(chain, dying)
	check(is_equal_approx(side.max_hp - side.hp, 100.0) and float(side.burn_time) >= 3.0, "연쇄 발화: 10% of maximum health and a 3 s burn")
	check(is_equal_approx(big.max_hp - big.hp, chain.attack_damage() * 5.0), "a boss takes 500% attack, not a share of its health")

	# --- 스플리터
	var tr := fresh("splitter", "su_splitter_triple")
	var counts := []
	for i in 6:
		tr.bullets.clear()
		tr._volley({"id": 0, "pos": tr.player + Vector2.UP * 300.0}, 1.0)
		counts.append(tr.bullets.size())
	check(counts.all(func(n: int) -> bool: return n == 3), "삼중 분열: every attack exactly 3 shots, no fifth bonus %s" % str(counts))
	var bm := fresh("splitter", "su_splitter_beam")
	bm.aim = Vector2.UP
	var line := [foe(bm, bm.player + Vector2(0, -150)), foe(bm, bm.player + Vector2(0, -300))]
	var beams_at := []
	for i in 10:
		var hp0: float = line[1].hp
		bm.beams.clear()
		bm._volley({"id": 0, "pos": bm.player + Vector2.UP * 300.0}, 1.0)
		if not bm.beams.is_empty(): beams_at.append(i + 1)
	check(beams_at == [5, 10], "녹뢰 광선 on exactly every fifth attack %s" % str(beams_at))
	var storm := fresh("splitter")
	storm.stats["crit"] = -0.05
	storm.ult_storm = 1.0
	storm._volley({"id": 0, "pos": storm.player + Vector2.UP * 300.0}, 1.0)
	check(not storm.bullets.is_empty() and storm.bullets.all(func(x: Dictionary) -> bool: return bool(x.crit)), "번개 폭풍 makes every main-gun shot a critical hit")
	check(is_equal_approx(ShipKits.beam_damage(bm, 100.0), 250.0), "the beam is 250% of the shot at the base critical")
	bm.stats["crit_dmg"] = 100.0
	check(is_equal_approx(ShipKits.beam_damage(bm, 100.0), 375.0), "critical damage +100%p raises it to 375% (base multiplier counted once)")
	var rf := fresh("splitter", "su_splitter_refund")
	rf.storm_kills = {}
	for k in 11: rf.storm_kills[k] = true
	rf.ult_charge = 0.0
	Ultimates._storm_refund(rf)
	check(is_equal_approx(rf.ult_charge, 60.0), "폭풍 회수: 11 kills give back 60%")
	rf.ult_charge = 0.0
	rf.storm_kills = {1: true, 2: true, 3: true}
	Ultimates._storm_refund(rf)
	check(is_equal_approx(rf.ult_charge, 18.0), "3 kills give back 18%")

	# --- 타이탄
	var hv := fresh("titan", "su_titan_heavy")
	check(is_equal_approx(ShipKits.contact_taken_factor(hv), 0.25), "초중 장갑: contact damage 75% off in all")
	hv.shield = 50.0
	var ram_up: float = ShipKits.ram_damage(hv)
	hv.shield = 0.0
	check(is_equal_approx(ram_up, 2.25 * ShipKits.ram_damage(hv)), "rams x2.25 while the shield holds")
	var em := fresh("titan", "su_titan_emergency")
	em.shield = 5.0; em.shield_lock = 0.0; em.invincible = 0.0
	em.hurt(10.0)
	check(is_equal_approx(em.ult_fortress, 1.0) and em.fortress_half, "비상 요새: a broken shield starts 1 s of fortress")
	var near_e := foe(em, em.player + Vector2(100, 0))
	em.ult_absorbed = 0.0
	var half_power: float = Ultimates.fortress_power(em) * 0.35
	step(em, 1.1)
	check(absf((near_e.max_hp - near_e.hp) - half_power) < 1.0 and em.shield < 1.0, "it ends in a half burst and the shield stays broken")
	em.invincible = 0.0; em.ult_fortress = 0.0
	em.hurt(10.0)
	check(em.ult_fortress <= 0.0, "no second fortress while the shield is still 0")
	var ch := fresh("titan", "su_titan_charge")
	ch.shield = 50.0; ch.shield_lock = 0.0
	var kill := foe(ch, Vector2(640, 300), 1.0)
	ShipKits.on_kill(ch, kill)
	check(is_equal_approx(ch.shield, 56.0), "전투 충전: a kill gives 6 shield")
	ch.shield = 0.0
	ShipKits.on_kill(ch, kill)
	check(is_equal_approx(ch.shield, 0.0), "not while the shield is broken")

	# --- 스위프트
	var cr := fresh("swift", "su_swift_cruise")
	cr.invincible = 99.0
	step(cr, 5.1, Vector2.RIGHT)
	check(is_equal_approx(ShipKits.speed_factor(cr), 1.3), "가속 항행: +30% after 5 s of flight")
	step(cr, 0.5)
	check(is_equal_approx(ShipKits.speed_factor(cr), 1.0), "a stop resets it")
	check(is_equal_approx(StartUpgrades.value(cr, "su_swift_cruise", "stamina_regen", 1.0), 1.3), "stamina regenerates 30% faster")
	cr.stamina = 0.0
	ShipKits.on_kill(cr, foe(cr, Vector2(0, 0), 1.0))
	check(is_equal_approx(cr.stamina, 5.0), "a kill gives 1 more stamina (4 + 1)")
	cr.stamina = 100.0
	cr.try_dash(Vector2.RIGHT, Vector2.ZERO)
	check(cr.dash_time > State.DASH_TIME * 1.3, "the dash reaches further")
	var tw := fresh("swift", "su_swift_twin")
	var pattern := []
	for i in 4:
		tw.bullets.clear()
		tw._volley({"id": 0, "pos": tw.player + Vector2.UP * 300.0}, 1.0)
		pattern.append(tw.bullets.filter(func(x: Dictionary) -> bool: return x.get("accel_shot", false)).size())
	check(pattern == [0, 2, 0, 2], "쌍열 가속탄: odd plain, even two accelerating shots %s" % str(pattern))
	var co := fresh("swift", "su_swift_combo")
	co.combo = 100
	check(is_equal_approx(ShipKits.rate_factor(co), 2.0) and is_equal_approx(ShipKits.attack_factor(co), 0.9), "광속 콤보: -10% damage and +100% rate at 100")
	co.combo = 400
	check(is_equal_approx(ShipKits.rate_factor(co), 2.0), "and no more beyond")
	co.combo = 24
	check(is_equal_approx(ShipKits.rate_factor(co), 1.2), "+5% each 5 combo")

	# --- 피어서
	check(is_equal_approx(ShipKits.PIERCE_GROWTH, 1.15), "피어서's pierce growth +15%")
	var pr := fresh("piercer", "su_piercer_refract")
	pr.fire_bullet(Vector2(1275, 400), Vector2.RIGHT, 100.0)
	var lance: Dictionary = pr.bullets[0]
	lance.pos = Vector2(1290, 400)
	var removed: bool = Synergy.bounce_step(pr, lance)
	var pieces: Array = pr.bullets.filter(func(x: Dictionary) -> bool: return x.get("split", false))
	check(removed and pieces.size() == 2 and pieces.all(func(x: Dictionary) -> bool: return is_equal_approx(float(x.damage), float(lance.damage) * 1.5)), "굴절 분열: the shot becomes two of 150%")
	check(Vector2(pieces[0].velocity).normalized().dot(Vector2(pieces[1].velocity).normalized()) < 0.95, "they split apart")
	check(is_equal_approx(float(pieces[0].max_speed), float(ShipKits.weapon("piercer").max_speed) * (1.0 + pr.stat("velocity")) * 0.18), "they speed up to 18% of the lance's top speed with speed cards (2026-10-24)")
	check(pieces.all(func(x: Dictionary) -> bool: return int(x.pierce) == 0), "split shots do not pierce")
	pieces[0].pos = Vector2(-20, 400)
	check(not Synergy.bounce_step(pr, pieces[0]), "a split shot bounces but does not split again")
	var inf := fresh("piercer", "su_piercer_infinite")
	var shot := {"damage": 100.0, "radius": 5.0, "hit": {}}
	for i in 20: ShipKits.on_bullet_hit(inf, shot, foe(inf, Vector2(0, 0)))
	check(is_equal_approx(float(shot.damage), 450.0) and is_equal_approx(float(shot.radius), 8.0), "무한 관통: up to +350% damage and +60% size")
	var rt := fresh("piercer", "su_piercer_rift")
	rt.add_ult(10.0)
	var plain_rate := fresh("piercer"); plain_rate.add_ult(10.0)
	check(is_equal_approx(rt.ult_charge, plain_rate.ult_charge * 2.0), "이동 균열: half the charge needed")
	rt.ult_zone = {"pos": rt.player, "radius": Ultimates.ZONE_RADIUS, "life": Ultimates.ZONE_TIME, "tick": 1.0}
	rt.player = Vector2(300, 300)
	Ultimates.step(rt, 0.016)
	check(Vector2(rt.ult_zone.pos) == rt.player and is_equal_approx(float(rt.ult_zone.radius), Ultimates.ZONE_RADIUS), "the rift follows the ship, same size")

	# --- The picker: nothing is chosen by hovering; 2 then Enter picks the second; a click on a card picks it.
	var picker: Control = load("res://scripts/ui/start_upgrade_picker.gd").new()
	root.add_child(picker)
	picker.size = Vector2(1280, 720)
	var got := [""]
	picker.chosen.connect(func(id: String) -> void: got[0] = id)
	picker.open("titan", "타이탄")
	picker.hovered = 1
	picker._process(0.016)
	check(got[0] == "" and picker.visible, "hovering picks nothing")
	var press := func(code: int) -> void:
		var ev := InputEventKey.new(); ev.keycode = code; ev.pressed = true
		picker._unhandled_input(ev)
	press.call(KEY_2)
	check(got[0] == "" and picker.marked == 1, "2 marks the second card without picking it")
	press.call(KEY_ENTER)
	check(got[0] == "su_titan_emergency" and not picker.visible, "Enter picks the marked card")
	picker.open("swift", "스위프트")
	var click := InputEventMouseButton.new(); click.button_index = MOUSE_BUTTON_LEFT; click.pressed = true; click.position = picker._rect(2).get_center()
	picker._t = 5.0 # the cards have risen (clicks before that are ignored)
	picker._gui_input(click)
	check(got[0] == "su_swift_combo", "a click on a card picks it")
	picker.queue_free()
	print("START_UPGRADES checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
