extends SceneTree
## The ship roster contract (MASTER_PLAN_V2 P1-12): every ship is in every table the game reads -- the ship list, colours, chart
## rating, weapon, trait, weapon text, start upgrades, perks, the ship screen's short texts, the ultimate icon colour, its sound,
## its engine flames -- the eight new ships have a module with their own ultimate and perks, and the dash cells match the plan.
const State = preload("res://scripts/core/run_state.gd")
const Ships = preload("res://scripts/core/ships.gd")
const ShipKits = preload("res://scripts/core/ship_kits.gd")
const StartUpgrades = preload("res://scripts/core/start_upgrades.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")
const ShipModules = preload("res://scripts/ships/modules.gd")
const CardLines = preload("res://scripts/core/card_lines.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")

const NEW_SHIPS := ["swarm", "lumen", "mirror", "reaper", "oracle", "phantom", "graviton", "spectre", "nova_core", "valkyrie", "eclipse", "bastion", "virus", "chronos", "colossus", "seraphim", "venom", "flasker"]
const DEFERRED_UPGRADES := []
## Dash cells by ship (docs/ai/MOBILE_PLAN.md "Agreed ship designs"; 스위프트 5 with 가속 항행, 팬텀 5 with 연속 섬광).
const CELLS := {"orion": 3, "flare": 3, "splitter": 3, "titan": 2, "swift": 4, "piercer": 3, "lumen": 3, "swarm": 3, "graviton": 3,
	"mirror": 3, "phantom": 4, "spectre": 3, "reaper": 3, "oracle": 3, "nova_core": 3, "valkyrie": 3, "eclipse": 3, "bastion": 3, "virus": 3, "chronos": 4,
	"colossus": 2, "seraphim": 3, "venom": 3, "flasker": 3}

func verify() -> void:
	var short: Dictionary = load("res://scripts/ui/ship_select.gd").SHORT
	var ult_colours: Dictionary = load("res://scripts/ui/icons.gd").ULT_COLORS
	var sounds: Dictionary = load("res://assets/audio/sfx/director.gd").EVENT_MAP
	var flames: Dictionary = load("res://scripts/ui/ship_art.gd").FLAMES
	check(Ships.ids().size() == 24, "twenty-four ships (%d)" % Ships.ids().size())
	for id: String in Ships.ids():
		var ship: Dictionary = Ships.by_id(id)
		for key: String in ["name", "role", "attr", "desc", "pros", "cons", "mods", "ultimate", "style"]: check(ship.has(key), "%s: %s" % [id, key])
		check(String(ship.attr) in CardLines.GROUPS or CardLines.DUAL_ATTR.has(String(ship.attr)), "%s: its attribute %s is a card group" % [id, ship.attr])
		check(Ships.ultimate_text(id).begins_with(String(ship.ultimate.name)), "%s: its ultimate text" % id)
		check(Ships.OUTLINE.has(id) and Ships.ULT_RATING.has(id), "%s: outline colour and chart rating" % id)
		check(ShipKits.WEAPONS.has(id) and ShipKits.TRAITS.has(id) and ShipKits.WEAPON_TEXT.has(id), "%s: weapon, trait, weapon text" % id)
		if id not in DEFERRED_UPGRADES:
			check(StartUpgrades.of(id).size() == 5, "%s: five start upgrades (%d)" % [id, StartUpgrades.of(id).size()])
		var pairs: Dictionary = Synergy.pairs_for(id)
		check(pairs.has(10) and pairs.has(20) and pairs.has(30) and (pairs[10] as Array).size() == 2 and (pairs[20] as Array).size() == 2 and (pairs[30] as Array).size() == 2, "%s: three perk pairs" % id)
		check(short.has(id), "%s: the ship screen's short texts" % id)
		check(ult_colours.has(id), "%s: its ultimate icon colour" % id)
		check(sounds.has("ultimate_" + id), "%s: its ultimate sound" % id)
		var s := State.new()
		s.setup(root.get_node("App").source_catalog, 11)
		s.apply_ship(id)
		check(is_equal_approx(s.max_stamina() / s.CELL, float(CELLS[id])), "%s: %d dash cells (%.0f)" % [id, CELLS[id], s.max_stamina() / s.CELL])
		if id in NEW_SHIPS:
			check(ShipModules.SCRIPTS.has(id) and s.ship_module != null and s.ship_module.has_ultimate(), "%s: its module and its own ultimate" % id)
			check(flames.has(id), "%s: its engine flames" % id)
			for tier: int in [20, 30]:
				for perk: Dictionary in pairs[tier]: check(String(perk.id).begins_with("perk_" + id), "%s: its own tier %d perk (%s)" % [id, tier, perk.id])
			for upgrade: Dictionary in StartUpgrades.of(id): check(String(upgrade.id).begins_with("su_" + id), "%s: its own start upgrade (%s)" % [id, upgrade.id])
	print("SHIP_ROSTER checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
