extends SceneTree
## 해킹 (2026-10-28): attribute odds, basic-attack clocks, boss immunity, the limit, ally shots, friendly fire, waiting when all are
## hacked, the hidden target preference, bounce/blast spreading past the limit, no contact damage from a hacked meteor.
const State = preload("res://scripts/core/run_state.gd")
const Hack = preload("res://scripts/combat/hack.gd")
const CardLines = preload("res://scripts/core/card_lines.gd")
const EnemyCombat = preload("res://scripts/combat/enemy_combat.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 2810)
	s.apply_ship("orion")
	s.spawning = false; s.treasure_next = INF
	s.player = Vector2(640, 620); s.hp = 1e6; s.max_hp = 1e6
	s.stats["hack"] = 1.0
	return s

func meteor(s: RefCounted, at: Vector2, kind: int = 6) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, kind)
	e.pos = at; e.hp = 1e6; e.max_hp = 1e6; e.velocity = Vector2.ZERO
	return e

func verify() -> void:
	var odds := CardLines.odds("화염")
	var plain := CardLines.odds("무속성")
	check(is_equal_approx(float(odds["해킹"]), 5.0) and is_equal_approx(float(plain["해킹"]), 5.0), "해킹 is drawn at a fixed 5%")
	var sum := 0.0
	for g: String in odds: sum += float(odds[g])
	check(absf(sum - 100.0) < 0.001, "the odds still add up to 100")
	var s := fresh()
	check(CardLines.group_of({"effect": "hack_time"}) == "해킹", "hack cards belong to the 해킹 group")
	# Clock: every 5th basic attack fires one hack shot.
	var a := meteor(s, Vector2(640, 300))
	for i in 4: Hack.on_attack(s, a)
	check(s.hack_shots.is_empty() and s.hack_charge == 4, "four attacks charge but do not fire")
	Hack.on_attack(s, a)
	check(s.hack_shots.size() == 1 and s.hack_charge == 0, "the fifth attack fires one hack shot")
	for i in 60: Hack.step(s, 1.0 / 60.0)
	check(Hack.is_hacked(a) and int(a.hacked_left) == 5, "the shot hacks the meteor for five attacks")
	# Limit 1: charge waits, nothing fires, nothing consumed.
	var b := meteor(s, Vector2(500, 300))
	for i in 4: Hack.on_attack(s, b)
	check(s.hack_shots.is_empty() and s.hack_charge == 4 and int(a.hacked_left) == 1, "at the limit the charge waits and nothing fires; the hack ran down 4 attacks")
	Hack.on_attack(s, b)
	check(not Hack.is_hacked(a), "the hack ends after five attacks")
	# Boss immunity.
	s = fresh()
	var boss := meteor(s, Vector2(640, 300), 13)
	check(not Hack.apply(s, boss), "a boss is never hacked")
	# Hacked shooter aims at the nearest unhacked enemy, shots become ally shots that skip the ship and hurt enemies.
	s = fresh()
	var shooter := meteor(s, Vector2(400, 300), 6)
	var victim := meteor(s, Vector2(520, 300), 0)
	Hack.apply(s, shooter)
	EnemyCombat.fire(s, shooter)
	check(s.hostile.is_empty() and s.ally_shots.size() == 1, "a hacked shooter fires ally shots, none hostile")
	var hp_before: float = victim.hp
	var player_hp: float = s.hp
	for i in 300: Hack.step_ally_shots(s, 1.0 / 60.0)
	check(victim.hp < hp_before and is_equal_approx(s.hp, player_hp), "the ally shot hurts the enemy, never the ship")
	# Friendly fire is real: an ally shot that meets another hacked meteor still hurts it.
	Hack.apply(s, victim)
	hp_before = victim.hp
	s.ally_shots.append({"pos": Vector2(500, 300), "velocity": Vector2(300, 0), "damage": 50.0, "radius": 5.0, "owner": int(shooter.id), "age": 0.0})
	for i in 30: Hack.step_ally_shots(s, 1.0 / 60.0)
	Hack.step_debts(s, 0.25) # a hacked meteor pays a hit over 10 s (2026-10-29)
	check(victim.hp < hp_before or not Array(victim.get("hack_debt", [])).is_empty(), "an ally shot hurts a hacked meteor it happens to hit (held, paid over time)")
	# All hacked: it waits, no shot at all; an unhacked newcomer makes it fire again.
	s.ally_shots.clear()
	EnemyCombat.fire(s, shooter)
	check(s.ally_shots.is_empty() and s.hostile.is_empty() and float(shooter.attack) > 0.0, "with every enemy hacked it holds fire")
	meteor(s, Vector2(400, 150), 0)
	EnemyCombat.fire(s, shooter)
	check(s.ally_shots.size() > 0, "a new unhacked enemy brings its fire back")
	# Ally shots keep their side after the hack ends.
	Hack.release(s, shooter)
	var kept: int = s.ally_shots.size()
	Hack.step_ally_shots(s, 1.0 / 60.0)
	check(s.ally_shots.size() == kept or s.ally_shots.size() == kept - 1, "ally shots stay ally shots after the hack ends")
	# Non-shooting and special meteors use a generic purple ally shot at the closest unhacked enemy too.
	s = fresh()
	var melee := meteor(s, Vector2(300, 300), 0)
	meteor(s, Vector2(430, 300), 0)
	meteor(s, Vector2(300, 100), 0)
	Hack.apply(s, melee)
	Hack.step_ally_attack(s, melee, 0.1)
	check(s.ally_shots.size() == 1 and Vector2(s.ally_shots[0].velocity).x > 0.0 and absf(Vector2(s.ally_shots[0].velocity).y) < 0.01,
		"a hacked non-shooter attacks its nearest unhacked enemy")
	# Hidden preference: nearest hacked, an unhacked one within the radius -> the unhacked one; none near -> keep.
	s = fresh()
	var near_hacked := meteor(s, Vector2(640, 400))
	var close_free := meteor(s, Vector2(640 + Hack.HACKED_ALLY_AVOID_RADIUS * 0.7, 400))
	Hack.apply(s, near_hacked)
	check(Hack.prefer(s, near_hacked) == close_free, "an automatic attack takes the unhacked enemy beside a hacked one")
	close_free.pos = Vector2(640 + Hack.HACKED_ALLY_AVOID_RADIUS * 3.0, 400)
	check(Hack.prefer(s, near_hacked) == near_hacked, "with none close it keeps its course")
	# A hacked target already guaranteed to die from its remaining debt is last priority, but still valid if alone.
	s = fresh()
	var doomed := meteor(s, Vector2(640, 400))
	doomed.hp = 50.0
	Hack.apply(s, doomed)
	doomed.hack_debt = [[2.0, 30]] # 60 damage still owed.
	var healthy := meteor(s, Vector2(900, 400))
	check(Hack.doomed_by_debt(doomed) and Hack.prefer(s, doomed) == healthy, "automatic attacks skip a debt-doomed hacked target")
	s.enemies.erase(healthy)
	check(Hack.prefer(s, doomed) == doomed, "a debt-doomed target is still used when nothing else exists")
	# A hacked meteor does not hurt on contact.
	s = fresh()
	var rammer := meteor(s, s.player, 0)
	Hack.apply(s, rammer)
	var before_hp: float = s.hp
	s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(640, 100), false)
	check(is_equal_approx(s.hp, before_hp) or s.hp >= before_hp, "a hacked meteor does not hurt the ship on contact")
	# 연쇄 침투 + 논리 폭탄 spread past the limit, finitely.
	s = fresh(); s.stats["hack_bounce"] = 1.0; s.stats["hack_blast"] = 1.0
	var row: Array = []
	for i in 8: row.append(meteor(s, Vector2(200 + i * 120, 300)))
	s.hack_charge = 4
	Hack.on_attack(s, row[0])
	for i in 400: Hack.step(s, 1.0 / 60.0)
	check(Hack.hacked_count(s) > Hack.limit(s) and s.hack_shots.is_empty(), "bounce and blast spread past the limit and the shot ends")
	s.hack_charge = 4
	Hack.on_attack(s, row[0]) # charged, but still over the limit
	check(s.hack_shots.is_empty(), "over the limit the direct hack shot stays blocked")
	# Hack cards wait for the entry card; the entry card only once.
	s = fresh(); s.stats["hack"] = 0.0
	check(not s.available_cards().any(func(c: Dictionary) -> bool: return String(c.id) == "hack_time"), "upgrades wait for 해킹 회로")
	s.stats["hack"] = 1.0
	check(not s.available_cards().any(func(c: Dictionary) -> bool: return String(c.id) == "hack_core"), "no second 해킹 회로")
	print("HACK checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
