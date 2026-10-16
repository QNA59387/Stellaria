extends SceneTree
## Ships (2026-10-16): the data table, one-time application, start cards, the hexagon numbers, settings and records.
const State = preload("res://scripts/core/run_state.gd")
const Ships = preload("res://scripts/core/ships.gd")
const Badges = preload("res://scripts/meta/badges.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func fresh(id: String) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 16102028)
	s.apply_ship(id)
	return s

func verify() -> void:
	var catalog: Dictionary = root.get_node("App").source_catalog
	var card_ids := {}
	for card: Dictionary in catalog.upgrades: card_ids[card.id] = true
	check(Ships.ids().size() == 6 and Ships.ids()[0] == "orion", "six ships, the default first")
	for ship: Dictionary in Ships.SHIPS:
		for id: String in ship.cards: check(card_ids.has(id), "%s start card %s exists in the catalog" % [ship.id, id])
		var s := fresh(ship.id)
		var rows := Ships.metrics(s)
		var scores := []
		var total := 0.0
		for row: Dictionary in rows:
			scores.append(snappedf(float(row.score), 0.1))
			total += float(row.score)
			check(float(row.score) >= 0.0 and float(row.score) <= 10.0 and String(row.text) != "", "%s: a score and a tooltip text for every axis" % ship.id)
		print("SHIP %s %s total %.1f" % [ship.id, scores, total])
		check(s.ship_id == ship.id and s.ship_applied, "%s is recorded on the state" % ship.id)
		for card_id: String in ship.cards: check(int(s.owned.get(card_id, 0)) == 1, "%s owns its start card %s" % [ship.id, card_id])
		check(s.draw_count == 0 and s.high_cards == 0, "%s: start cards are no draws and no high-rarity cards" % ship.id)
		check(is_equal_approx(s.hp, s.max_hp) and s.shield <= s.stat("shield") + 0.001 and is_equal_approx(s.stamina, s.max_stamina()), "%s starts at full health, shield and stamina" % ship.id)
	# --- One attribute per ship, never neutral, none shared.
	var attrs := {}
	for ship: Dictionary in Ships.SHIPS:
		check(String(ship.attr) != "무속성" and String(ship.attr) in ["화염", "빙결", "전기", "방벽", "소환", "흡수", "체력"], "%s has a real attribute" % ship.id)
		attrs[ship.attr] = true
		var source := fresh(ship.id)
		check(Synergy.active(source.stats, String(ship.attr)), "%s's attribute is switched on by its start cards" % ship.id)
	check(attrs.size() == 6, "six ships, six different attributes")
	# --- Applied exactly once.
	var s := fresh("flare")
	var snapshot: Dictionary = s.stats.duplicate()
	var max_hp: float = s.max_hp
	check(not s.apply_ship("flare") and not s.apply_ship("titan"), "a second apply does nothing")
	check(s.stats == snapshot and is_equal_approx(s.max_hp, max_hp) and s.ship_id == "flare", "no stat or ship changed by a repeat")
	var plain := State.new()
	plain.setup(catalog, 5)
	check(plain.ship_id == "" and not plain.ship_applied and is_equal_approx(plain.max_hp, 100.0), "a state without a ship keeps the plain stats")
	var unknown := fresh("nonsense")
	check(unknown.ship_id == "orion", "an unknown ship falls back to the default")
	# --- Individual rules.
	s = fresh("flare")
	check(s.attribute == "화염" and s.stat("incendiary") == 2.0 and Ships.metrics(s)[0].score > Ships.metrics(fresh("orion"))[0].score, "플레어: fire, ignition cards, higher firepower than 오리온")
	s = fresh("splitter")
	check(s.stat("shots") == 1.0 and s.stat("rate") > 0.3, "스플리터: fires two bullets from the start and fast")
	s = fresh("titan")
	check(is_equal_approx(s.max_hp, 160.0) and is_equal_approx(s.max_stamina(), 40.0) and s.attribute == "방벽" and s.shield > 25.0, "타이탄: 160 health, two dash cells, barrier, a bigger shield")
	s = fresh("swift")
	check(is_equal_approx(s.max_stamina(), 80.0) and s.stat("speed") > 0.4, "스위프트: four dash cells and fast")
	s = fresh("piercer")
	check(s.stat("pierce") == 1.0 and s.attack_damage() > fresh("orion").attack_damage() * 1.4, "피어서: pierce and a strong single shot")
	# --- Start cards keep their cap (they can still be drawn up to it).
	s = fresh("orion")
	var cap := 0
	for card: Dictionary in s.pool:
		if card.id == "power_0": cap = int(card.cap)
	check(int(s.owned["power_0"]) == 1 and s.available_cards().any(func(c: Dictionary) -> bool: return c.id == "power_0") and cap == 5, "a start card can still be drawn until its cap")
	# --- Settings.
	var app: Node = root.get_node("App")
	check(app.selected_ship == "orion", "the default choice is the default ship")
	app.settings_path = "user://ship_test_settings.json"
	check(app.remember_ship("titan") and app.selected_ship == "titan", "the choice is stored")
	app.selected_ship = "orion"
	app.load_settings()
	check(app.selected_ship == "titan", "and read back")
	app.remember_ship("not-a-ship")
	check(app.selected_ship == "orion", "an unknown stored ship is the default")
	DirAccess.remove_absolute(app.settings_path)
	app.settings_path = ""
	app.selected_ship = "orion"
	# --- Records.
	s = fresh("swift")
	var meta := Badges.record_meta(s, {}, {}, {})
	check(meta.ship == "swift", "new records carry the ship id")
	var plain_meta := Badges.record_meta(plain, {}, {}, {})
	check(plain_meta.ship == "orion", "a state without a ship records the default")
	# --- The ultimate system (effects are not designed yet; the placeholder only flashes).
	s = fresh("titan")
	check(s.ult_charge == 0.0 and not s.ult_ready() and not s.try_ultimate(), "an ultimate starts empty and cannot fire")
	s.tick(10.0, Vector2.ZERO, s.player, false)
	check(s.ult_charge > 5.0 and s.ult_charge < 10.0, "it charges while flying (%.1f)" % s.ult_charge)
	var before: float = s.ult_charge
	var victim: Dictionary = s.spawn_enemy(Vector2(900, 500), 0)
	victim.hp = 0.0
	s.tick(0.0, Vector2.ZERO, s.player, false)
	check(s.ult_charge >= before + 1.3, "a kill charges it")
	s.add_ult(1000.0)
	check(s.ult_charge == 100.0 and s.ult_ready(), "it caps at full")
	var heard := []
	s.event.connect(func(kind: String) -> void: heard.append(kind))
	check(s.try_ultimate() and s.ult_charge == 0.0 and s.ult_uses == 1 and "ultimate" in heard, "firing spends the charge and announces itself")
	check(not s.try_ultimate(), "and needs a full charge again")
	check(Ships.ultimate_text("flare").begins_with("태양 폭발"), "every ship has an ultimate entry")
	# --- Gem grades.
	var Vis = load("res://scripts/ui/visuals.gd")
	check(Vis.xp_tier(6) == 0 and Vis.xp_tier(7) == 1 and Vis.xp_tier(14) == 2 and Vis.xp_tier(28) == 3 and Vis.xp_tier(60) == 4 and Vis.xp_tier(5000) == 4, "gem grades by value")
	print("SHIP checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
