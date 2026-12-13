extends SceneTree
## 스펙터 (2026-12-12, docs/ai/MOBILE_PLAN.md + MASTER_PLAN_V2 P1-11; the hack grenade 2026-12-13): homing grenades that slow to a
## stop at 400 and burst, the virus (first hit, for good) and the hack (second hit, five at once), 백도어, 봇넷 / 과부하 / 루트 권한,
## 시스템 장악 and the perks. Headless.
const State = preload("res://scripts/core/run_state.gd")
const Spectre = preload("res://scripts/ships/spectre.gd")
var checks := 0
var failures := 0
var blast_sizes: Array = []
func _on_effect(kind: String, _at: Vector2, _to: Vector2, size: float) -> void:
	if kind == "hack_blast": blast_sizes.append(size)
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
## One hack hit, as a grenade's burst gives it.
func data_hit(s: RefCounted, enemy: Dictionary) -> void:
	s.ship_module.hack_hit(enemy)
## Two: the virus, then the hack.
func hack(s: RefCounted, enemy: Dictionary) -> void:
	for k in 2: data_hit(s, enemy)
func shells(s: RefCounted) -> Array:
	return s.bullets.filter(func(b: Dictionary) -> bool: return bool(b.get("spectre_shell", false)))

func verify() -> void:
	# --- the hack grenade -----------------------------------------------------------------------------------------------------
	var s := fresh()
	var m: RefCounted = s.ship_module
	check(m != null and not m.own_gun(), "스펙터 fires RunState's gun")
	var far := rock(s, Vector2(640, 260))
	step(s, 0.1)
	var shell: Dictionary = shells(s)[0] if not shells(s).is_empty() else {}
	check(not shell.is_empty() and float(shell.radius) >= 9.5 and bool(shell.burst), "it fires a big grenade (%.1f)" % float(shell.get("radius", 0.0)))
	var v0: float = float(shell.get("v0", 0.0))
	check(absf(v0 - 340.0 * float(s.velocity_scale())) < 1.0, "at about 340 px/s (%.0f)" % v0)
	check(is_equal_approx(float(shell.life_max) * v0 * 0.5, Spectre.SHELL_RANGE), "slowing evenly to a stop at 400")
	var speeds: Array = []
	for k in 40:
		step(s, 1.0 / 60.0, false)
		if s.bullets.has(shell): speeds.append(Vector2(shell.velocity).length())
	check(speeds.size() > 10 and float(speeds[speeds.size() - 1]) < float(speeds[0]), "it slows as it flies (%.0f -> %.0f)" % [float(speeds[0]) if speeds.size() > 0 else 0.0, float(speeds[speeds.size() - 1]) if speeds.size() > 0 else 0.0])
	step(s, 1.0, false)
	check(far.hp < far.max_hp and bool(far.get("virus", false)) and not s.Hack.is_hacked(far), "the burst hurts its target and gives it the virus, not yet the hack")
	# Range: fired at nothing it stops at 400 and bursts there.
	s = fresh()
	m = s.ship_module
	s.fire_bullet(Vector2(s.player), Vector2.UP, 100.0, 0)
	var flying: Dictionary = shells(s)[0]
	var stops_at := Vector2.ZERO
	for k in 240:
		step(s, 1.0 / 60.0, false)
		if not s.bullets.has(flying): break
		stops_at = flying.pos
	check(not s.bullets.has(flying) and absf(Vector2(s.player).distance_to(stops_at) - Spectre.SHELL_RANGE) < 12.0, "fired at nothing it stops at 400 (%.0f)" % Vector2(s.player).distance_to(stops_at))
	check(m._fx.size() == 1, "and bursts where it stops")
	var bystander := rock(s, Vector2(700, 160))
	m.shot_burst({"damage": 100.0, "crit": false}, {}, Vector2(640, 160))
	check(absf((bystander.max_hp - bystander.hp) - 100.0 * Spectre.BLAST_SHARE) < 1.0 and bool(bystander.get("virus", false)), "a burst at its stop gives the enemies round it the blast and a hack hit (%.1f)" % (bystander.max_hp - bystander.hp))
	# Homing: launched 60 degrees off, it turns onto its target.
	s = fresh()
	m = s.ship_module
	var side := rock(s, Vector2(640 + 250, 560 - 250))
	s.fire_bullet(Vector2(s.player), Vector2.from_angle(-PI * 0.25 - 0.6), 100.0, int(side.id))
	step(s, 1.6, false)
	check(side.hp < side.max_hp and absf((side.max_hp - side.hp) - 100.0 * (1.0 + Spectre.BLAST_SHARE)) < 1.0, "it turns onto its target: 100%% and the blast's 50%% (%.1f)" % (side.max_hp - side.hp))
	# The blast: everyone near the one touched takes 50% and a hack hit.
	s = fresh()
	m = s.ship_module
	var struck := rock(s, Vector2(640, 300))
	var close := rock(s, Vector2(640 + 50, 300))
	var outside := rock(s, Vector2(640 + 200, 300))
	s.fire_bullet(Vector2(640, 500), Vector2.UP, 100.0, int(struck.id))
	step(s, 1.0, false)
	check(absf((struck.max_hp - struck.hp) - 150.0) < 1.0 and absf((close.max_hp - close.hp) - 50.0) < 1.0 and is_equal_approx(outside.hp, outside.max_hp),
		"touched 150%%, beside it 50%%, outside the blast nothing (%.1f, %.1f)" % [struck.max_hp - struck.hp, close.max_hp - close.hp])
	check(bool(struck.get("virus", false)) and bool(close.get("virus", false)) and not bool(outside.get("virus", false)), "both caught take the virus")
	check(s.card_compatible({"id": "homing", "effect": "homing"}) == false and s.card_compatible({"id": "pierce", "effect": "pierce"}) == false, "no 유도탄 or 관통 cards: it homes and bursts on its own")
	# --- the virus and the hack -----------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	check(s.Hack.limit(s) == 5, "five hacked at once (%d)" % s.Hack.limit(s))
	check(s.Hack.length(s) == 3, "a hack lasts three of the ship's attacks, about 2.5 s (%d)" % s.Hack.length(s))
	var a := rock(s, Vector2(500, 300))
	data_hit(s, a)
	check(bool(a.get("virus", false)) and not s.Hack.is_hacked(a), "the first hit: the virus")
	check(is_equal_approx(s.Freeze.time_scale(s, a), 0.7), "a virus meteor moves and attacks 30%% slower (%.2f)" % s.Freeze.time_scale(s, a))
	data_hit(s, a)
	check(s.Hack.is_hacked(a) and is_equal_approx(s.Freeze.time_scale(s, a), 1.0), "the second hacks it, and hacked it is not slowed")
	s.Hack.release(s, a)
	check(bool(a.get("virus", false)) and is_equal_approx(s.Freeze.time_scale(s, a), 0.7), "let go it still has the virus: it never wears off")
	step(s, 30.0, false)
	check(bool(a.get("virus", false)), "not even after 30 s")
	data_hit(s, a)
	check(s.Hack.is_hacked(a), "one more hit hacks a virus meteor again")
	var group: Array = []
	for k in 5: group.append(rock(s, Vector2(300 + 120 * k, 200)))
	for e: Dictionary in group: hack(s, e)
	check(s.Hack.hacked_count(s) == 5 and not s.Hack.is_hacked(group[4]) and bool(group[4].get("virus", false)), "a sixth waits with the virus while five are hacked")
	s.Hack.release(s, a)
	data_hit(s, group[4])
	check(s.Hack.is_hacked(group[4]), "and the next hit takes it once a hack ends")
	var boss: Dictionary = s.spawn_enemy(Vector2(640, 150), 13)
	boss.max_hp = 1.0e8; boss.hp = 1.0e8
	for k in 4: data_hit(s, boss)
	check(not s.Hack.is_hacked(boss) and not bool(boss.get("virus", false)), "a boss is never hacked and takes no virus")
	# The virus slows a meteor's movement and its shots.
	s = fresh()
	var clean := rock(s, Vector2(300, 200))
	var sick := rock(s, Vector2(980, 200))
	for e: Dictionary in [clean, sick]: e.speed = 90.0
	data_hit(s, sick)
	step(s, 2.0, false) # both up to their own speed first
	var clean_from: Vector2 = clean.pos
	var sick_from: Vector2 = sick.pos
	step(s, 1.0, false)
	var ratio: float = Vector2(sick.pos).distance_to(sick_from) / maxf(0.001, Vector2(clean.pos).distance_to(clean_from))
	check(ratio > 0.62 and ratio < 0.78, "a virus meteor covers about 70%% of the way (%.2f)" % ratio)
	var gunner: Dictionary = s.spawn_enemy(Vector2(200, 100), 6)
	var sick_gunner: Dictionary = s.spawn_enemy(Vector2(1080, 100), 6)
	for e: Dictionary in [gunner, sick_gunner]:
		e.max_hp = 1.0e7; e.hp = 1.0e7; e.speed = 0.0; e.entered = true; e.attack = 99.0
	data_hit(s, sick_gunner)
	var plain_shot: Dictionary = s.EnemyCombat.shot(s, gunner, PI * 0.5)
	var slow_shot: Dictionary = s.EnemyCombat.shot(s, sick_gunner, PI * 0.5)
	var plain_speed: float = Vector2(plain_shot.velocity).length()
	step(s, 1.0 / 60.0, false)
	check(is_equal_approx(Vector2(slow_shot.velocity).length(), plain_speed * 0.7) and is_equal_approx(Vector2(plain_shot.velocity).length(), plain_speed),
		"its shots fly 30%% slower (%.0f vs %.0f)" % [Vector2(slow_shot.velocity).length(), Vector2(plain_shot.velocity).length()])
	step(s, 1.0 / 60.0, false)
	check(is_equal_approx(Vector2(slow_shot.velocity).length(), plain_speed * 0.7), "once, not again every tick")
	# --- cards and attribute ----------------------------------------------------------------------------------------------------
	check(s.card_compatible({"id": "hack_time", "effect": "hack_time"}), "해킹 cards work without their entry card")
	check(s.card_compatible({"id": "hack_power", "effect": "hack_power"}) and s.card_compatible({"id": "hack_max", "effect": "hack_max"}), "출력 탈취 and 다중 접속 too")
	check(not s.card_compatible({"id": "hack_need", "effect": "hack_need"}) and not s.card_compatible({"id": "hack_bounce", "effect": "hack_bounce"})
		and not s.card_compatible({"id": "hack_blast", "effect": "hack_blast"}), "but not the ones that change the hack shot it does not fire")
	s.stats["hack"] = 1.0
	check(s.card_compatible({"id": "hack_need", "effect": "hack_need"}), "with the entry card the hack-shot upgrades come as well")
	s.stats["hack"] = 0.0
	var odds: Dictionary = s.attribute_odds()
	check(s.attribute == "해킹" and is_equal_approx(float(odds["해킹"]), 25.0) and is_equal_approx(float(odds["화염"]), 2.0) and is_equal_approx(float(odds["무속성"]), 61.0),
		"해킹 is 스펙터's chosen attribute: 25%% (%.1f), the others 2%%, neutral the rest (%.1f)" % [float(odds["해킹"]), float(odds["무속성"])])
	# --- 백도어 ---------------------------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	var traitor := rock(s, Vector2(640, 300), 100.0)
	var victim := rock(s, Vector2(800, 300))
	hack(s, traitor)
	check(s.Hack.is_hacked(traitor), "fixture: hacked")
	var shots_before: int = s.ally_shots.size()
	traitor.hp = 0.0
	step(s, 1.0 / 60.0, false)
	check(s.ally_shots.size() >= shots_before + Spectre.BACKDOOR_SHOTS, "백도어: a hacked meteor's death fires its attack once more")
	step(s, 1.0, false)
	check(victim.hp < victim.max_hp, "and it lands on an enemy")
	s = fresh()
	var burster := rock(s, Vector2(640, 300), 100.0)
	rock(s, Vector2(840, 300))
	hack(s, burster)
	s.Effects.hit(s, "main", burster, 400.0, false, true, "")
	check(s.Hack.is_hacked(burster) and burster.hp > 0.0, "fixture: hacked, the hit held")
	var before_burst: int = s.ally_shots.size()
	s.Hack.release(s, burster)
	check(burster.hp <= 0.0, "fixture: its release burst kills it")
	step(s, 1.0 / 60.0, false)
	check(s.ally_shots.size() >= before_burst + Spectre.BACKDOOR_SHOTS, "백도어 also when its own release burst kills it")
	# --- start upgrades -------------------------------------------------------------------------------------------------------
	var plain := fresh()
	var bot := fresh("su_spectre_botnet")
	check(bot.Hack.limit(bot) == 8 and bot.Hack.length(bot) < plain.Hack.length(plain), "봇넷: eight at once, shorter hacks (%d < %d)" % [bot.Hack.length(bot), plain.Hack.length(plain)])
	s = fresh("su_spectre_overload")
	m = s.ship_module
	var owed := rock(s, Vector2(640, 300))
	var beside := rock(s, Vector2(700, 300))
	hack(s, owed)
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
	data_hit(s, sealed)
	check(float(sealed.get("seal_until", -1.0)) < s.elapsed, "루트 권한: one hit does not seal a boss yet")
	data_hit(s, sealed)
	check(float(sealed.get("seal_until", -1.0)) > s.elapsed and is_equal_approx(float(sealed.get("vuln", 0.0)), Spectre.ROOT_VULN), "the second seals it and it takes +20%")
	check(is_equal_approx(float(sealed.get("seal_length", 0.0)), Spectre.ROOT_SEAL), "the seal ring knows its length")
	hack(s, sealed)
	check(float(sealed.seal_until) < s.elapsed + Spectre.ROOT_SEAL + 0.01 and int(sealed.get("hack_marks", 0)) == 2, "once every 30 s")
	var telegraph: Dictionary = s.spawn_enemy(Vector2(400, 200), 13)
	telegraph.max_hp = 1.0e8; telegraph.hp = 1.0e8
	s.BossMoves.begin(s, telegraph, s.BossFlow.BossPatterns.next(s.rng, telegraph, int(telegraph.phase))) # its first telegraph
	check(int(telegraph.move) != 0 and float(telegraph.warning) > 0.05 and not telegraph.has("move_left"), "fixture: a boss in its first telegraph")
	telegraph.seal_until = s.elapsed + 3.0
	step(s, 1.0 / 60.0, false)
	check(int(telegraph.get("move", 0)) == 0, "a sealed boss drops its telegraphed move instead of firing it at once")
	var dasher: Dictionary = s.spawn_enemy(Vector2(300, 400), 4)
	dasher.max_hp = 1.0e7; dasher.hp = 1.0e7; dasher.speed = 0.0; dasher.entered = true
	var idle := rock(s, Vector2(1000, 400))
	s.Hack.apply(s, dasher); s.Hack.apply(s, idle)
	dasher.hack_dash_t = 1.0
	idle.attack = 0.6
	step(s, 0.5, false)
	check(absf(float(dasher.hack_dash_t) - (1.0 - 0.5 * (1.0 + Spectre.ROOT_RATE))) < 0.02, "루트 권한: a hacked 돌진's charge clock runs 40%% faster (%.2f)" % float(dasher.hack_dash_t))
	check(is_equal_approx(float(idle.attack), 0.6), "and a hacked rock's own attack clock is left alone (it would fire the moment it is let go)")
	# --- 시스템 장악 --------------------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	s.effect.connect(_on_effect)
	var crowd: Array = []
	for k in 5: crowd.append(rock(s, Vector2(300 + 150 * k, 250)))
	var early := rock(s, Vector2(640, 110))
	hack(s, early)
	var early_left: int = int(early.get("hacked_left", 0))
	check(s.Hack.is_hacked(early) and early_left > 0, "fixture: one hacked before the ultimate")
	s.ult_charge = s.Ultimates.MAX
	check(s.try_ultimate() and crowd.all(func(e: Dictionary) -> bool: return s.Hack.is_hacked(e)), "시스템 장악: every meteor is hacked, the limit aside")
	var late := rock(s, Vector2(640, 400))
	step(s, 0.1, false)
	check(s.Hack.is_hacked(late), "newcomers too")
	var treasure: Dictionary = s.spawn_enemy(Vector2(crowd[0].pos) + Vector2(30, 0), 24)
	var fought: Dictionary = s.Hack.ally_target(s, crowd[0].pos, int(crowd[0].id))
	check(not fought.is_empty() and int(fought.kind) != 24, "with none unhacked they fight each other, never the treasure meteor")
	s.enemies.erase(treasure)
	var hp_now: float = crowd[0].hp
	s.Effects.hit(s, "main", crowd[0], 50.0, false, true, "")
	check(absf((hp_now - crowd[0].hp) - 50.0) < 0.01 and s.Hack.outstanding_debt(crowd[0]) > 0.0, "hits land in full at once and are held as well")
	blast_sizes.clear()
	step(s, Spectre.ULT_TIME, false)
	check(crowd.all(func(e: Dictionary) -> bool: return e.hp <= 0 or not s.Hack.is_hacked(e)), "at the end they are all let go")
	check(blast_sizes.any(func(size: float) -> bool: return is_equal_approx(size, Spectre.RELEASE_RADIUS * Spectre.ULT_SPLASH)), "the ultimate's release splashes 1.5 times as wide (%s)" % str(blast_sizes))
	check(crowd.all(func(e: Dictionary) -> bool: return e.hp <= 0 or float(e.get("attack", 1.0)) > 0.65), "and they come back to their own attacks only after a moment")
	check(s.Hack.is_hacked(early) and int(early.hacked_left) == early_left, "one hacked before keeps the rest of its own hack (%d)" % int(early.get("hacked_left", 0)))
	s.effect.disconnect(_on_effect)
	# --- perks --------------------------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	s.stats["perk_spectre_virus"] = 1.0
	var carrier := rock(s, Vector2(640, 300), 50.0)
	var neighbour := rock(s, Vector2(700, 300))
	data_hit(s, carrier)
	carrier.hp = 0.0
	step(s, 1.0 / 60.0, false)
	check(bool(neighbour.get("virus", false)) and not s.Hack.is_hacked(neighbour), "바이러스 확산: a virus meteor's death gives its neighbour the virus")
	var second := rock(s, Vector2(760, 300), 50.0)
	data_hit(s, second)
	second.hp = 0.0
	step(s, 1.0 / 60.0, false)
	check(s.Hack.is_hacked(neighbour), "and one that has it already is hacked")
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
	hack(s, h1)
	hack(s, h2)
	crossing.hp = crossing.max_hp
	step(s, 0.5, false)
	check(crossing.hp < crossing.max_hp, "좀비 네트워크: the line between two hacked meteors hurts the one on it")
	s = fresh()
	m = s.ship_module
	s.stats["perk_spectre_backup"] = 1.0
	var spare := rock(s, Vector2(640, 300))
	hack(s, spare)
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0; s.shield_lock = 99.0
	s.hurt(1000.0)
	check(not s.dying and spare.hp <= 0.0 and absf(s.hp - 50.0) < 0.5, "백업 복원: a hacked meteor is spent and the ship lives at half health")
	s = fresh()
	s.stats["perk_spectre_backup"] = 1.0
	var mine: Dictionary = s.spawn_enemy(Vector2(660, 540), 16)
	mine.max_hp = 1.0e7; mine.hp = 1.0e7; mine.speed = 0.0; mine.entered = true
	var other_spare := rock(s, Vector2(400, 300))
	s.Hack.apply(s, mine); s.Hack.apply(s, other_spare)
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0; s.shield_lock = 99.0
	s.hurt(1000.0)
	check(other_spare.hp <= 0.0 and mine.hp > 0.0, "백업 복원 spends another hacked meteor before a 지뢰")
	s = fresh()
	s.stats["perk_spectre_backup"] = 1.0
	var lone_mine: Dictionary = s.spawn_enemy(Vector2(660, 540), 16)
	lone_mine.max_hp = 1.0e7; lone_mine.hp = 1.0e7; lone_mine.speed = 0.0; lone_mine.entered = true
	s.Hack.apply(s, lone_mine)
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0; s.shield_lock = 99.0
	s.hurt(1000.0)
	check(not s.dying and bool(lone_mine.get("mine_detonated", false)), "a lone hacked 지뢰 is spent too")
	step(s, 2.0, false)
	check(s.hp >= 49.5, "and spent it does not blow by the revived ship (%.1f)" % s.hp)
	print("SPECTRE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
