extends SceneTree
## Card families and synergy cards (2026-10-15): tags, set bonuses and the thirteen synergy cards.
const State = preload("res://scripts/core/run_state.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 15102026)
	s.spawning = false; s.player = Vector2(600, 400); s.hp = 100000; s.max_hp = 100000
	return s

func target(s: RefCounted, at: Vector2) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, 0)
	e.pos = at; e.hp = 1000000.0; e.max_hp = e.hp
	return e

func give(s: RefCounted, id: String, count: int = 1) -> void:
	for card: Dictionary in s.pool + root.get_node("App").source_catalog.upgrades.filter(func(c: Dictionary) -> bool: return c.get("removed", false)):
		if card.id == id:
			s.owned[id] = count
			s.stats[card.effect] = s.stat(card.effect) + float(card.value) * count
			return
	push_error("no card " + id)

func verify() -> void:
	var s := fresh()
	# Every family has cards, and tags read through the effect.
	for family: String in Synergy.FAMILIES:
		var cards: Array = s.pool.filter(func(c: Dictionary) -> bool: return family in Synergy.tags_of(c))
		check(cards.size() >= 3, "family %s has at least three cards (%d)" % [family, cards.size()])
	check(Synergy.tag_text({"effect": "fire_power"}) == "[화염]" and Synergy.tag_text({"effect": "damage"}) == "", "tag text for faces")
	# Set bonus levels.
	check(Synergy.level(s, "화염") == 0, "no fire cards, no set bonus")
	give(s, "fire_power", 3)
	check(Synergy.count(s, "화염") == 3 and Synergy.level(s, "화염") == 1, "three ranks switch on level one")
	give(s, "fire_weaken", 3)
	check(Synergy.level(s, "화염") == 2, "six ranks switch on level two")
	check(is_equal_approx(Synergy.burn_scale(s), 1.0 + 0.15 * 3 + 0.15 * 2) and is_equal_approx(Synergy.burn_time(s), 6.5), "fire: burn damage (15% steps, 2026-10-24) and time")
	# Burning enemies deal less.
	var foe := target(s, Vector2(900, 400))
	check(is_equal_approx(Synergy.enemy_damage_factor(s, foe), 1.0), "a cold enemy deals full damage")
	foe.burn_time = 2.0
	check(is_equal_approx(Synergy.enemy_damage_factor(s, foe), 0.3), "a burning enemy deals 30% less per rank (3 ranks, floor 30%)")
	# Frost: brittle only inside a field.
	s = fresh(); give(s, "frost_brittle", 2)
	var a := target(s, Vector2(900, 300)); var b := target(s, Vector2(100, 100))
	s.fields.append({"pos": Vector2(900, 300), "radius": 80.0, "power": 0.3, "life": 3.0})
	var before: float = a.hp; Effects.damage(s, a, 100.0)
	check(is_equal_approx(before - a.hp, 150.0), "frost brittle +25% per rank inside a field")
	before = b.hp; Effects.damage(s, b, 100.0)
	check(is_equal_approx(before - b.hp, 100.0), "no bonus outside")
	# Frost shatter on a kill inside the field.
	var near := target(s, Vector2(930, 300))
	give(s, "frost_shatter", 1)
	var dead := a; var hp_near: float = near.hp
	Synergy.on_kill(s, dead)
	check(near.hp < hp_near, "frost shatter hurts neighbours of a kill inside a field")
	# Fire spread.
	s = fresh(); give(s, "fire_spread", 1)
	var burning := target(s, Vector2(700, 300)); var other := target(s, Vector2(760, 300))
	burning.burn_time = 2.0
	Synergy.on_kill(s, burning)
	check(float(other.get("burn_time", 0.0)) > 0.0, "fire spreads from a burning kill")
	# Shock power.
	s = fresh(); give(s, "shock_power", 2)
	check(is_equal_approx(Synergy.shock_scale(s), 1.5), "shock +25% per rank")
	# Barrier power only while the shield stands; burst on a break.
	s = fresh(); give(s, "barrier_power", 2); give(s, "shield", 1) if s.pool.any(func(c: Dictionary) -> bool: return c.id == "shield") else null
	s.stats["shield"] = 50.0; s.shield = 50.0; s.shield_lock = 0.0
	var plain: float = s.base_damage * (1 + s.stat("damage"))
	check(is_equal_approx(s.attack_damage(), plain * 1.3), "barrier power +15% per rank with a shield")
	s.shield = 0.0
	check(is_equal_approx(s.attack_damage(), plain), "no bonus without the shield")
	give(s, "barrier_burst", 1)
	var victim := target(s, Vector2(700, 400)); var hp0: float = victim.hp
	s.shield = 1.0; s.shield_lock = 0.0
	s.hurt(5.0)
	check(victim.hp < hp0, "barrier burst hits enemies when the shield breaks")
	# Summon link, vital power, life kill.
	s = fresh(); give(s, "summon_link", 2); s.stats["drone"] = 2.0
	check(is_equal_approx(s.attack_damage(), s.base_damage * (1 + s.stat("damage")) * 1.24), "summon link +6% per rank per summon")
	s = fresh(); give(s, "vital_power", 2); s.max_hp = 200.0
	check(is_equal_approx(s.attack_damage(), s.base_damage * (1 + s.stat("damage")) * (1.0 + 0.072 * 2.0 * 4.0)), "vital power 7.2% per 50 max health (10% lower since d3910de)")
	s = fresh(); give(s, "life_kill", 2); s.hp = 50.0
	Synergy.on_kill(s, target(s, Vector2(800, 400)))
	check(is_equal_approx(s.hp, 51.2), "life kill heals 0.6 per rank")
	print("SYNERGY checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
