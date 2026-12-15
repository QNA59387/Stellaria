extends SceneTree
## The perk sets after P3-06 (MASTER_PLAN_V2 `[PERK-ORION, PERK-T23-UNIQUE, PERK-T1-SHARED]`): every one of the 14 ships has its own
## tiers 20 and 30 and no perk id is shared between two ships; tier 10 is the shared pair (팬텀 alone has its own); tier 30 is a
## weapon variant and the ship's revive; 오리온's set (돌아오는 탄, 벽 반사탄, 레이저, 최후의 반격) is 오리온's alone -- no ship falls
## back to it (tier 30 A is checked as "not a revive"; what makes it a weapon variant is each ship's own suite). The readers -- the
## ALT picker's pairs, the result report, the damage record, perk_by_id -- use each ship's set; the codex is in codex_book_test, the
## revives themselves in revive_rules_test. Headless.
const State = preload("res://scripts/core/run_state.gd")
const Ships = preload("res://scripts/core/ships.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")
const Report = preload("res://scripts/meta/report.gd")
const DamageBook = preload("res://scripts/ui/damage_book.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")

## Each ship's revive (tier 30 B), as MASTER_PLAN_V2 P3-06 lists them.
const REVIVE_OF := {"orion": "perk_lastword", "swift": "perk_ice_revive", "flare": "perk_phoenix", "splitter": "perk_discharge",
	"titan": "perk_indomitable", "piercer": "perk_life_siphon", "lumen": "perk_lumen_eclipse", "swarm": "perk_swarm_sacrifice",
	"graviton": "perk_graviton_reverse", "mirror": "perk_mirror_revive", "phantom": "perk_phantom_ghost", "spectre": "perk_spectre_backup",
	"reaper": "perk_reaper_evade", "oracle": "perk_oracle_vision", "nova_core": "perk_nova_core_30b", "valkyrie": "perk_valkyrie_30b", "eclipse": "perk_eclipse_30b",
	"bastion": "perk_bastion_30b", "virus": "perk_virus_30b", "chronos": "perk_chronos_30b",
	"colossus": "perk_colossus_30b", "seraphim": "perk_seraphim_30b", "venom": "perk_venom_30b", "flasker": "perk_flasker_30b"}
const ORION_ONLY := ["perk_boomerang", "perk_bounce", "perk_laser", "perk_lastword"]

func ids(pair: Array) -> Array[String]:
	var out: Array[String] = []
	for perk: Dictionary in pair: out.append(String(perk.id))
	return out

func verify() -> void:
	var shared := ids(Synergy.SHARED_PERKS)
	check(shared == ["perk_dash", "perk_parry"], "the shared tier 10 pair: 섬광 대쉬, 궁극 가속 (%s)" % [shared])
	check(Synergy.SHIP_PERKS.size() == 24 and Ships.ids().size() == 24, "24 ships with their own perks (%d)" % Synergy.SHIP_PERKS.size())
	var owner := {} # perk id of tier 20/30 -> ship
	for ship: String in Ships.ids():
		check(Synergy.SHIP_PERKS.has(ship), "%s: its own entry in SHIP_PERKS" % ship)
		var pairs: Dictionary = Synergy.pairs_for(ship)
		var keys: Array = pairs.keys(); keys.sort()
		check(keys == [10, 20, 30], "%s: tiers 10, 20, 30" % ship)
		for tier: int in [10, 20, 30]: check((pairs[tier] as Array).size() == 2, "%s: two perks at tier %d" % [ship, tier])
		var ten := ids(pairs[10])
		if ship == "phantom": check(ten.has("perk_phantom_reach") and ten != shared, "팬텀: its own tier 10 (%s)" % [ten])
		elif ship == "colossus": check(ten.has("perk_colossus_10a") and ten != shared, "콜로서스: its own hit-taken ult charge tier 10 (%s)" % [ten])
		else: check(ten == shared, "%s: the shared tier 10 (%s)" % [ship, ten])
		for tier: int in [20, 30]:
			for id: String in ids(pairs[tier]):
				check(not owner.has(id), "%s: tier %d perk %s is its own (also %s's)" % [ship, tier, id, owner.get(id, "")])
				owner[id] = ship
				check(not shared.has(id), "%s: %s is not a tier 10 perk" % [ship, id])
				if ship != "orion": check(not ORION_ONLY.has(id), "%s: 오리온's %s is not offered" % [ship, id])
				var entry: Dictionary = Synergy.perk_by_id(id)
				check(not entry.is_empty() and String(entry.get("name", "")) != "" and String(entry.get("description", "")) != "", "%s: %s has a name and a text" % [ship, id])
		var thirty := ids(pairs[30])
		check(thirty[1] == REVIVE_OF[ship], "%s: tier 30 B is its revive %s (%s)" % [ship, REVIVE_OF[ship], thirty[1]])
		check(not REVIVE_OF.values().has(thirty[0]), "%s: tier 30 A is a weapon variant, not a revive (%s)" % [ship, thirty[0]])
	for id: String in ORION_ONLY: check(String(owner.get(id, "")) == "orion", "%s is 오리온's" % id)
	check(ids(Synergy.pairs_for("")[20]) == ids(Synergy.pairs_for("orion")[20]), "no ship applied: the starting ship's set")
	# all_perks: every perk of every ship, each once.
	var listed := {}
	for perk: Dictionary in Synergy.all_perks():
		check(not listed.has(perk.id), "all_perks lists %s once" % perk.id)
		listed[perk.id] = true
	for id: String in owner: check(listed.has(id), "all_perks has %s" % id)
	for id: String in shared: check(listed.has(id), "all_perks has %s" % id)
	# The readers, ship by ship: the ALT picker offers the ship's own pairs in order, the report and the damage record name them.
	var catalog: Dictionary = root.get_node("App").source_catalog
	for ship: String in Ships.ids():
		var s := State.new()
		s.setup(catalog, 7)
		s.apply_ship(ship)
		s.spawning = false; s.treasure_next = INF
		var pairs: Dictionary = Synergy.pairs_for(ship)
		var taken: Array[String] = []
		for tier: int in [10, 20, 30]:
			s.perk_gauge = float(s.PERK_COSTS[s.perk_tier])
			var offered := ids(s.perk_choices())
			check(offered == ids(pairs[tier]), "%s: the tier %d choice is its own pair (%s)" % [ship, tier, offered])
			check(s.take_perk(1 if tier == 30 else 0), "%s: takes a tier %d perk" % [ship, tier])
			taken.append(offered[1] if tier == 30 else offered[0])
		for id: String in taken: check(s.stat(id) > 0.0 and s.perks.has(id), "%s: %s is on" % [ship, id])
		var text := Report.perk_text(s)
		for id: String in taken: check(text.contains(String(Synergy.perk_by_id(id).name)), "%s: the report names %s (%s)" % [ship, id, text])
		for id: String in ids(pairs[20]) + ids(pairs[30]):
			var named: Array = DamageBook.describe(s, id)
			check(String(named[1]).contains(String(Synergy.perk_by_id(id).name)), "%s: the damage record names %s (%s)" % [ship, id, named[1]])
	print("PERK_SETS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
