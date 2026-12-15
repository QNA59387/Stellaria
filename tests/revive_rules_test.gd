extends SceneTree
## The revive rules (MASTER_PLAN_V2 P1-04): every revive -- 부활 cards, 최후의 반격 and the ships' own tier 3 B perks -- pushes the
## meteors around and leaves exactly one second of invulnerability (a 피격 무적 card does not stretch it); 순간 동결 pushes too.
## Headless.
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh(ship: String) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 11)
	s.apply_ship(ship)
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.player = Vector2(640, 500)
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0; s.shield_lock = 99.0
	s.stats["hurt_invuln"] = 2.0 # would stretch the fatal hit's own invulnerability to 3 s
	return s
func rock(s: RefCounted, at: Vector2) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, 0)
	e.max_hp = 1.0e7; e.hp = 1.0e7; e.speed = 0.0; e.entered = true; e.velocity = Vector2.ZERO
	return e

## Every revive of the 14 ships (MASTER_PLAN_V2 P3-06): ship, perk, health it comes back with, seconds it waits first (순간 동결's
## ice, 일식, 유령화), seconds until it saves again (0: once a run -- 최후의 반격 and 미래 시야, plan 3-2 #2).
const REVIVES := [
	["orion", "perk_lastword", 0.5, 0.0, 0.0], ["swift", "perk_ice_revive", 0.5, 2.0, 120.0], ["flare", "perk_phoenix", 0.5, 0.0, 120.0],
	["splitter", "perk_discharge", 0.5, 0.0, 120.0], ["titan", "perk_indomitable", 0.5, 0.0, 120.0], ["piercer", "perk_life_siphon", 0.5, 0.0, 120.0],
	["lumen", "perk_lumen_eclipse", 0.4, 3.0, 120.0], ["swarm", "perk_swarm_sacrifice", 0.5, 0.0, 120.0], ["graviton", "perk_graviton_reverse", 0.5, 0.0, 120.0],
	["mirror", "perk_mirror_revive", 0.5, 0.0, 120.0], ["phantom", "perk_phantom_ghost", 0.5, 2.0, 120.0], ["spectre", "perk_spectre_backup", 0.5, 0.0, 120.0],
	["reaper", "perk_reaper_evade", 0.5, 0.0, 120.0], ["oracle", "perk_oracle_vision", 0.5, 0.0, 0.0],
	["nova_core", "perk_nova_core_30b", 0.5, 0.0, 120.0], ["valkyrie", "perk_valkyrie_30b", 0.5, 0.0, 120.0], ["eclipse", "perk_eclipse_30b", 0.5, 0.0, 120.0],
	["bastion", "perk_bastion_30b", 0.5, 0.0, 120.0], ["virus", "perk_virus_30b", 0.5, 0.0, 120.0], ["chronos", "perk_chronos_30b", 0.5, 0.0, 120.0],
	["colossus", "perk_colossus_30b", 0.5, 0.0, 120.0], ["seraphim", "perk_seraphim_30b", 0.5, 0.0, 120.0], ["venom", "perk_venom_30b", 0.5, 0.0, 120.0], ["flasker", "perk_flasker_30b", 0.5, 0.0, 120.0],
]

## What a revive needs besides the perk: 미러 its disc, 스웜 its drones, 스펙터 a hacked meteor to spend.
func ready_for(s: RefCounted, ship: String) -> void:
	match ship:
		"mirror": s.ship_module.step(1.0 / 60.0)
		"swarm": s.stats["drone"] = 3.0
		"spectre":
			var ally := rock(s, s.player + Vector2(0, -200))
			ally.hacked_left = 50

func tick(s: RefCounted, seconds: float) -> void:
	for f in int(ceil(seconds * 60.0)) + 2: s.advance_frame(1.0 / 60.0, Vector2.ZERO, s.player, false)

func verify() -> void:
	# The 부활 card (full health) and every ship's own revive.
	var card := fresh("orion")
	card.stats["revive"] = 1.0
	var card_near := rock(card, card.player + Vector2(120, 0))
	var card_bursts: Array = []
	card.effect.connect(func(kind: String, _at: Vector2, _dir: Vector2, _size: float) -> void:
		if kind == "revive_burst": card_bursts.append([float(card.invincible), float(card.hp), Vector2(card_near.velocity)]))
	card.hurt(1000.0)
	check(not card.dying and is_equal_approx(card.hp, card.max_hp) and card.stat("revive") == 0.0, "부활 card: full health, the card spent")
	check(is_equal_approx(card.invincible, card.REVIVE_INVULN) and card_bursts.size() == 1 and Vector2(card_bursts[0][2]).x > 0.0, "부활 card: 1 s, burst, pushed")
	for row: Array in REVIVES:
		var ship := String(row[0]); var perk := String(row[1]); var health := float(row[2]); var wait := float(row[3]); var again := float(row[4])
		var name := "%s %s" % [ship, perk]
		var s := fresh(ship)
		s.stats[perk] = 1.0
		s.stats["revive"] = 1.0 # a 부활 card stays for later: the perk goes first
		ready_for(s, ship)
		var near := rock(s, s.player + Vector2(120, 0))
		var bursts: Array = []
		var seen := func(kind: String, _at: Vector2, _dir: Vector2, _size: float) -> void:
			if kind == "revive_burst": bursts.append([float(s.invincible), float(s.hp), Vector2(near.velocity), bool(near.get("held_until", -1.0) > s.elapsed)])
		s.effect.connect(seen)
		s.hurt(1000.0)
		check(not s.dying, "%s: the fatal hit is held off" % name)
		check(s.stat("revive") == 1.0, "%s: the 부활 card is kept" % name)
		var given := float(s.hp) # 순간 동결 gives its health at the hit (then regains a little inside the ice); 일식 and 유령화 at the end
		if wait > 0.0:
			check(s.invincible >= wait, "%s: untouchable for the whole wait (%.2f)" % [name, s.invincible])
			s.hurt(1000.0)
			check(not s.dying and s.stat("revive") == 1.0, "%s: a hit during the wait does nothing" % name)
			tick(s, wait)
			check(not s.dying, "%s: alive after the wait" % name)
		else:
			check(is_equal_approx(s.invincible, s.REVIVE_INVULN), "%s: exactly 1 s untouchable (%.2f)" % [name, s.invincible])
		s.effect.disconnect(seen)
		# The burst of light when it comes back, with exactly 1 s of invulnerability, its health and the meteor beside it thrown.
		check(not bursts.is_empty(), "%s: the revive burst" % name)
		if not bursts.is_empty():
			var last: Array = bursts.back()
			check(is_equal_approx(float(last[0]), s.REVIVE_INVULN), "%s: exactly 1 s untouchable once back (%.2f)" % [name, float(last[0])])
			check(is_equal_approx(float(last[1]), s.max_hp * health) or (wait > 0.0 and is_equal_approx(given, s.max_hp * health)), "%s: back with %d%% health (%.1f)" % [name, int(health * 100.0), float(last[1])])
			check(Vector2(last[2]).x > 0.0 or bool(last[3]) or near.hp <= 0.0, "%s: the meteor beside it is pushed away" % name)
		# Not ready again 2 s before its recharge is over (or ever, once a run), ready again after it.
		for late: bool in [false, true]:
			var t := fresh(ship)
			t.stats[perk] = 1.0
			ready_for(t, ship)
			t.hurt(1000.0)
			tick(t, wait + 1.1 + (3.2 if ship == "titan" else 0.0)) # 불굴's 3 s fortress is waited out (nothing hurts the ship in it)
			t.elapsed = float(t.elapsed) + (again + 1.0 if late else maxf(1.0, again - 2.0 - wait - 1.1 - (3.2 if ship == "titan" else 0.0)))
			ready_for(t, ship) # 스웜's drones and 스펙터's hacked meteor are there again: only the recharge decides
			t.invincible = 0.0; t.shield = 0.0; t.hp = 5.0
			t.hurt(1000.0)
			if not late: check(t.dying, "%s: no second save before it is ready again" % name)
			elif again > 0.0: check(not t.dying, "%s: saves again after %d s" % [name, int(again)])
			else: check(t.dying, "%s: once a run" % name)
	# 순간 동결 freezes the meteors it pushed.
	var sw := fresh("swift")
	sw.stats["perk_ice_revive"] = 1.0
	var iced := rock(sw, sw.player + Vector2(120, 0))
	sw.hurt(1000.0)
	tick(sw, sw.SwiftKit.STASIS_TIME + 0.1)
	check(not sw.dying and (Vector2(iced.get("ice_velocity", Vector2.ZERO)).x > 0.0 or Vector2(iced.velocity).x > 0.0), "순간 동결: the meteors around are pushed (and frozen)")
	print("REVIVE_RULES checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
