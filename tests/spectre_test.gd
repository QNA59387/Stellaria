extends SceneTree
## 스펙터 (2026-12-12, docs/ai/MOBILE_PLAN.md + MASTER_PLAN_V2 P1-11): data shots and hack marks (5 = hacked, 2 at once), 백도어,
## 봇넷 / 과부하 / 루트 권한, 시스템 장악 and the perks. Headless.
const State = preload("res://scripts/core/run_state.gd")
const Spectre = preload("res://scripts/ships/spectre.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh(upgrade: String = "") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 11)
	s.apply_ship("spectre")
	s.start_upgrade = upgrade
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.stats["crit"] = -1.0
	s.player = Vector2(640, 560)
	return s
func step(s: RefCounted, seconds: float, firing: bool = true, mouse: Vector2 = Vector2(640, 300)) -> void:
	for f in int(round(seconds * 60.0)):
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, mouse, firing)
		if s.cards.size() > 0: s.cards.clear()
func rock(s: RefCounted, at: Vector2, hp: float = 1.0e7) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, 0)
	e.max_hp = hp; e.hp = hp; e.speed = 0.0; e.entered = true
	return e
func data_hit(s: RefCounted, enemy: Dictionary) -> void:
	s.Effects.impact(s, {"pos": Vector2(enemy.pos), "velocity": Vector2.UP * 500.0, "damage": 1.0, "radius": 4.0, "hit": {}, "pierce": 0, "age": 0.0, "crit": false, "drone": false}, enemy)

func verify() -> void:
	# --- marks and hacking ----------------------------------------------------------------------------------------------------
	var s := fresh()
	var m: RefCounted = s.ship_module
	check(m != null and not m.own_gun(), "스펙터 fires RunState's gun")
	check(s.Hack.limit(s) == 2, "two hacked at once (%d)" % s.Hack.limit(s))
	var a := rock(s, Vector2(500, 300))
	for k in 4: data_hit(s, a)
	check(int(a.get("hack_marks", 0)) == 4 and not s.Hack.is_hacked(a), "four marks: not yet")
	data_hit(s, a)
	check(s.Hack.is_hacked(a) and int(a.get("hack_marks", 0)) == 0, "the fifth mark hacks it")
	var b := rock(s, Vector2(640, 300))
	var c := rock(s, Vector2(780, 300))
	for k in 5: data_hit(s, b)
	for k in 5: data_hit(s, c)
	check(s.Hack.is_hacked(b) and not s.Hack.is_hacked(c) and int(c.get("hack_marks", 0)) == 5, "a third waits at five marks while two are hacked")
	var boss: Dictionary = s.spawn_enemy(Vector2(640, 150), 13)
	boss.max_hp = 1.0e8; boss.hp = 1.0e8
	for k in 6: data_hit(s, boss)
	check(not s.Hack.is_hacked(boss), "a boss is never hacked")
	check(s.card_compatible({"id": "hack_time", "effect": "hack_time"}), "해킹 cards work without their entry card")
	# --- 백도어 ---------------------------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	var traitor := rock(s, Vector2(640, 300), 100.0)
	var victim := rock(s, Vector2(800, 300))
	for k in 5: data_hit(s, traitor)
	check(s.Hack.is_hacked(traitor), "fixture: hacked")
	var shots_before: int = s.ally_shots.size()
	traitor.hp = 0.0
	step(s, 1.0 / 60.0, false)
	check(s.ally_shots.size() >= shots_before + Spectre.BACKDOOR_SHOTS, "백도어: a hacked meteor's death fires its attack once more")
	step(s, 1.0, false)
	check(victim.hp < victim.max_hp, "and it lands on an enemy")
	# --- start upgrades -------------------------------------------------------------------------------------------------------
	var plain := fresh()
	var bot := fresh("su_spectre_botnet")
	check(bot.Hack.limit(bot) == 4 and bot.Hack.length(bot) < plain.Hack.length(plain), "봇넷: four at once, shorter hacks (%d < %d)" % [bot.Hack.length(bot), plain.Hack.length(plain)])
	s = fresh("su_spectre_overload")
	m = s.ship_module
	var owed := rock(s, Vector2(640, 300))
	var beside := rock(s, Vector2(700, 300))
	for k in 5: data_hit(s, owed)
	s.Effects.hit(s, "main", owed, 100.0, false, true, "")
	beside.hp = beside.max_hp
	var hp_before: float = owed.hp
	s.Hack.release(s, owed)
	check(absf((hp_before - owed.hp) - 100.0 * 2.5) < 1.0, "과부하: the release burst is 250%% of what it owed (%.1f)" % (hp_before - owed.hp))
	check(beside.hp < beside.max_hp, "and it splashes on the enemy beside it")
	s = fresh("su_spectre_root")
	m = s.ship_module
	var sealed: Dictionary = s.spawn_enemy(Vector2(640, 200), 13)
	sealed.max_hp = 1.0e8; sealed.hp = 1.0e8
	for k in 5: data_hit(s, sealed)
	check(float(sealed.get("seal_until", -1.0)) > s.elapsed and is_equal_approx(float(sealed.get("vuln", 0.0)), Spectre.ROOT_VULN), "루트 권한: five marks seal a boss and it takes +20%")
	for k in 5: data_hit(s, sealed)
	check(float(sealed.seal_until) < s.elapsed + Spectre.ROOT_SEAL + 0.01 and int(sealed.get("hack_marks", 0)) == 5, "once every 30 s")
	# --- 시스템 장악 --------------------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	var crowd: Array = []
	for k in 5: crowd.append(rock(s, Vector2(300 + 150 * k, 250)))
	s.ult_charge = s.Ultimates.MAX
	check(s.try_ultimate() and crowd.all(func(e: Dictionary) -> bool: return s.Hack.is_hacked(e)), "시스템 장악: every meteor is hacked, the limit aside")
	var late := rock(s, Vector2(640, 400))
	step(s, 0.1, false)
	check(s.Hack.is_hacked(late), "newcomers too")
	var hp_now: float = crowd[0].hp
	s.Effects.hit(s, "main", crowd[0], 50.0, false, true, "")
	check(absf((hp_now - crowd[0].hp) - 50.0) < 0.01 and s.Hack.outstanding_debt(crowd[0]) > 0.0, "hits land in full at once and are held as well")
	step(s, Spectre.ULT_TIME, false)
	check(crowd.all(func(e: Dictionary) -> bool: return e.hp <= 0 or not s.Hack.is_hacked(e)), "at the end they are all let go")
	# --- perks --------------------------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	s.stats["perk_spectre_virus"] = 1.0
	var carrier := rock(s, Vector2(640, 300), 50.0)
	var neighbour := rock(s, Vector2(700, 300))
	data_hit(s, carrier)
	carrier.hp = 0.0
	step(s, 1.0 / 60.0, false)
	check(int(neighbour.get("hack_marks", 0)) >= Spectre.VIRUS_MARKS, "바이러스 확산: a marked meteor's death marks its neighbour")
	var p := fresh()
	var remote := fresh()
	remote.stats["perk_spectre_remote"] = 1.0
	check(remote.Hack.length(remote) > p.Hack.length(p), "원격 제어: longer hacks")
	s = fresh()
	m = s.ship_module
	s.stats["perk_spectre_network"] = 1.0
	var h1 := rock(s, Vector2(500, 300))
	var h2 := rock(s, Vector2(780, 300))
	var crossing := rock(s, Vector2(640, 300))
	for k in 5: data_hit(s, h1)
	for k in 5: data_hit(s, h2)
	crossing.hp = crossing.max_hp
	step(s, 0.5, false)
	check(crossing.hp < crossing.max_hp, "좀비 네트워크: the line between two hacked meteors hurts the one on it")
	s = fresh()
	m = s.ship_module
	s.stats["perk_spectre_backup"] = 1.0
	var spare := rock(s, Vector2(640, 300))
	for k in 5: data_hit(s, spare)
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0; s.shield_lock = 99.0
	s.hurt(1000.0)
	check(not s.dying and spare.hp <= 0.0 and absf(s.hp - 50.0) < 0.5, "백업 복원: a hacked meteor is spent and the ship lives at half health")
	print("SPECTRE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
