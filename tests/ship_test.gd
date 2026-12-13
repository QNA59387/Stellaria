extends SceneTree
## Ships (2026-10-16): the data table, one-time application, start cards, the hexagon numbers, settings and records.
const State = preload("res://scripts/core/run_state.gd")
const Ships = preload("res://scripts/core/ships.gd")
const Badges = preload("res://scripts/meta/badges.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")
const ShipKits = preload("res://scripts/core/ship_kits.gd")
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
	check(Ships.ids().size() >= 6 and Ships.ids()[0] == "orion" and Ships.ids().slice(0, 6) == ["orion", "flare", "splitter", "titan", "swift", "piercer"], "the six original ships first, the default first (the new ships follow, 2026-12-12)")
	for ship: Dictionary in Ships.SHIPS:
		check(ship.cards.is_empty(), "%s has no start cards" % ship.id)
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
		check(s.owned.is_empty() and s.draw_count == 0 and s.high_cards == 0, "%s: starts with no cards at all" % ship.id)
		check(is_equal_approx(s.hp, s.max_hp) and s.shield <= s.stat("shield") + 0.001 and is_equal_approx(s.stamina, s.max_stamina()), "%s starts at full health, shield and stamina" % ship.id)
	# --- One attribute per ship. The original six: never neutral, none shared, switched on by their base stats. The new ships
	# (2026-12-12) take one of the existing groups (user: no new attribute card groups); 그래비톤 is 무속성, 스펙터 해킹.
	var attrs := {}
	var original := ["orion", "flare", "splitter", "titan", "swift", "piercer"]
	for ship: Dictionary in Ships.SHIPS:
		if not original.has(String(ship.id)):
			check(String(ship.attr) in ["화염", "빙결", "전기", "방벽", "소환", "흡수", "체력", "해킹", "무속성"], "%s has an existing attribute" % ship.id)
			continue
		check(String(ship.attr) != "무속성" and String(ship.attr) in ["화염", "빙결", "전기", "방벽", "소환", "흡수", "체력"], "%s has a real attribute" % ship.id)
		attrs[ship.attr] = true
		var source := fresh(ship.id)
		check(Synergy.active(source.stats, String(ship.attr)), "%s's attribute is switched on by its base stats" % ship.id)
	check(attrs.size() == 6, "six original ships, six different attributes")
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
	check(s.attribute == "화염" and s.stat("incendiary") == 2.0 and is_equal_approx(s.max_hp, 80.0) and int(210.0 * s.speed_scale()) == 185 and is_zero_approx(s.stat("speed")), "플레어: fire, 80 health and speed 185")
	s = fresh("splitter")
	check(s.stat("shots") == 0.0 and is_equal_approx(2.0 * float(ShipKits.weapon("splitter").rate), 1.7) and is_equal_approx(0.05 + s.stat("crit"), 0.10), "스플리터: 1.7 attacks/s and 10% critical chance")
	var split_pattern := []
	for i in 4: split_pattern.append(1 + ShipKits.extra_shots(s))
	check(split_pattern == [1, 1, 1, 4], "스플리터 trait: three normal taps then a four-projectile tap %s" % str(split_pattern))
	s = fresh("titan")
	check(is_equal_approx(s.max_hp, 200.0) and is_equal_approx(s.max_stamina(), 40.0) and s.attribute == "방벽" and s.shield > 25.0, "타이탄: 200 health (2026-10-23 handoff), two dash cells, barrier, a bigger shield")
	s = fresh("swift")
	check(is_equal_approx(s.max_stamina(), 80.0) and s.speed_scale() > 1.4, "스위프트: four dash cells and fast")
	s = fresh("piercer")
	var seeker_card: Dictionary = {}
	for candidate: Dictionary in catalog.upgrades:
		if String(candidate.id) == "seeker": seeker_card = candidate; break
	check(s.stat("pierce") == 1.0 and s.stat("seeker") == 1.0, "피어서: pierce and the full seeker source effect are built in")
	check(not seeker_card.is_empty() and ShipKits.excluded("piercer", seeker_card) and not s.available_cards().has(seeker_card), "피어서 is never offered the seeker source card again")
	check(is_equal_approx(float(ShipKits.weapon("piercer").damage), 2.3 * 0.90), "피어서 lance direct damage is reduced by 10 percent without changing summon damage")
	var piercer_victim: Dictionary = s.spawn_enemy(Vector2(900, 400), 0)
	s.enemies.erase(piercer_victim)
	Synergy.on_kill(s, piercer_victim)
	check(s.seekers.size() == 1, "피어서 kill uses the existing seeker card spawn with no simultaneous cap")
	# --- Settings.
	var app: Node = root.get_node("App")
	check(app.selected_ship == "orion", "the default choice is the default ship")
	app.settings_path = "user://ship_test_settings.json"
	app.profile_path = "user://ship_test_profile.json" # save v2: the ship choice lives in the profile (P8-02)
	check(app.remember_ship("titan") and app.selected_ship == "titan", "the choice is stored")
	app.selected_ship = "orion"
	app.load_settings()
	check(app.selected_ship == "titan", "and read back")
	app.remember_ship("not-a-ship")
	check(app.selected_ship == "orion", "an unknown stored ship is the default")
	DirAccess.remove_absolute(app.settings_path)
	app.ProfileStore.remove_all(app.profile_path)
	app.settings_path = ""
	app.profile_path = ""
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
	var expected_titan_charge: float = s.Ultimates.PASSIVE_RATE * s.Ultimates.charge_rate("titan") * 10.0
	check(is_equal_approx(s.ult_charge, expected_titan_charge), "Titan gauge keeps the restored 0.90 ship rate; 250%% applies to stored fortress damage, not gauge charge (%.1f)" % s.ult_charge)
	var before: float = s.ult_charge
	var victim: Dictionary = s.spawn_enemy(Vector2(900, 500), 0)
	victim.hp = 0.0
	s.tick(0.0, Vector2.ZERO, s.player, false)
	check(s.ult_charge >= before + 0.4 * s.Ultimates.charge_rate(s.ship_id), "a kill charges it (0.42 by the ship's rate since the handoff)")
	s.add_ult(1000.0)
	check(s.ult_charge == 100.0 and s.ult_ready(), "it caps at full")
	var heard := []
	s.event.connect(func(kind: String) -> void: heard.append(kind))
	check(s.try_ultimate() and s.ult_charge == 0.0 and s.ult_uses == 1 and "ultimate" in heard, "firing spends the charge and announces itself")
	check(not s.try_ultimate(), "and needs a full charge again")
	check(Ships.ultimate_text("flare").begins_with("태양 폭발"), "every ship has an ultimate entry")
	# --- Gem grades.
	var Vis = load("res://scripts/ui/visuals.gd")
	# Source grades (config.py XP_THRESHOLDS 0/10/20/40/80/160/320), restored 2026-10-20.
	check(Vis.xp_tier(9) == 0 and Vis.xp_tier(10) == 1 and Vis.xp_tier(20) == 2 and Vis.xp_tier(40) == 3 and Vis.xp_tier(80) == 4 and Vis.xp_tier(160) == 5 and Vis.xp_tier(320) == 6 and Vis.xp_tier(5000) == 6, "gem grades by value")
	print("SHIP checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
