extends RefCounted
## P3-01 (MASTER_PLAN_V2): the numbers and behaviour of every ship, taken before the six original ships moved into
## scripts/ships modules, so the move can be checked to change nothing. tests/ship_snapshot_test.gd compares the live
## game with tests/fixtures/ship_snapshot_p3_01.json; `-- write` there rewrites the file (only on purpose).
##
## Per ship: the selection-screen numbers (Ships.stat_values, Ships.metrics), the ultimate text, the starting upgrades,
## the perk pairs, the cards it cannot take, and short autopilot runs (scripts/sim/autopilot.gd, seeded) with no starting
## upgrade, with each one, and with every tier's first or second perk, so the guns, traits, rams, perks and ultimates run.

const Ships = preload("res://scripts/core/ships.gd")
const StartUpgrades = preload("res://scripts/core/start_upgrades.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")
const Autopilot = preload("res://scripts/sim/autopilot.gd")

const SIM_SECONDS := 100.0
const SIM_SEED := 3
const SIM_DIFFICULTY := "normal"
const PERK_SECONDS := 60.0
## Measurements that are not the game's (wall-clock time).
## "start_upgrade", "mech" and "owned" are the balance matrix's extra measure() fields (2026-12-15), not in the P3-01 fixture.
const SKIP_KEYS := ["wall", "start_upgrade", "mech", "owned"]

static func static_part(catalog: Dictionary, id: String) -> Dictionary:
	var s: RefCounted = Ships.preview(id, catalog)
	var excluded := []
	for card: Dictionary in catalog.upgrades:
		if not s.card_compatible(card): excluded.append(String(card.id))
	excluded.sort()
	var ups := []
	for entry: Dictionary in StartUpgrades.of(id): ups.append(entry)
	return {
		"stats": Ships.stat_values(s),
		"metrics": Ships.metrics(s),
		"ult_text": Ships.ultimate_text(id),
		"start_upgrades": ups,
		"perks": Synergy.pairs_for(id),
		"excluded": excluded,
		"max_stamina": s.max_stamina(),
		"drones": s.drone_count() if s.has_method("drone_count") else -1,
	}

## `perk_side` -1: no perks; 0 / 1: every tier's first / second perk given at the start (as RunState.take_perk does).
static func sim_part(catalog: Dictionary, id: String, upgrade: String, perk_side: int = -1, seconds: float = SIM_SECONDS) -> Dictionary:
	var s: RefCounted = Autopilot.new_run(catalog, id, SIM_DIFFICULTY, SIM_SEED)
	if upgrade != "":
		s.start_upgrade = upgrade
		s.stamina = s.max_stamina() # same order as run.gd _ready
	if perk_side >= 0:
		var pairs: Dictionary = Synergy.pairs_for(id)
		var keys: Array = pairs.keys()
		keys.sort()
		for key: Variant in keys:
			var pair: Array = pairs[key]
			if perk_side >= pair.size(): continue
			var perk: Dictionary = pair[perk_side]
			s.owned[perk.id] = 1
			s.perks[perk.id] = true
			s.stats[perk.id] = 1.0 # Synergy.perk_pair: a perk card's effect is its id
		s.stamina = s.max_stamina()
	var pilot = load("res://scripts/sim/autopilot.gd").new(SIM_SEED, "value")
	var frames := 0
	var limit := int(seconds / Autopilot.DT) * 4
	while s.elapsed < seconds and not s.over and frames < limit:
		pilot.step(s)
		frames += 1
	var m: Dictionary = pilot.measure(s, 0.0)
	for key: String in SKIP_KEYS: m.erase(key)
	m["perk_ids"] = _perk_ids(s)
	m["hp_end"] = float(s.hp)
	m["shield_end"] = float(s.shield)
	m["ult_charge"] = float(s.ult_charge)
	return m

static func _perk_ids(s: RefCounted) -> Array:
	var ids := []
	for key: String in s.stats.keys():
		if key.begins_with("perk_") and float(s.stats[key]) > 0.0: ids.append(key)
	ids.sort()
	return ids

## Every entry, keyed "<ship>/static" and "<ship>/sim/<upgrade or none>".
static func take(catalog: Dictionary, ships: Array = []) -> Dictionary:
	var out := {}
	var list: Array = ships if not ships.is_empty() else Ships.ids()
	for id: String in list:
		out[id + "/static"] = static_part(catalog, id)
		out[id + "/sim/none"] = sim_part(catalog, id, "")
		for entry: Dictionary in StartUpgrades.of(id):
			out[id + "/sim/" + String(entry.id)] = sim_part(catalog, id, String(entry.id))
		out[id + "/sim/perks_a"] = sim_part(catalog, id, "", 0, PERK_SECONDS)
		out[id + "/sim/perks_b"] = sim_part(catalog, id, "", 1, PERK_SECONDS)
	return out

## The same JSON text for the same values (sorted keys, full float precision).
static func text(value: Variant) -> String:
	return JSON.stringify(value, "", true, true)
