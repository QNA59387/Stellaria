extends SceneTree
## Exhaustive normal-card pair audit plus every ship/start-upgrade/perk pair.
## It finds invalid values, order-sensitive application, excluded-card leaks and
## interactions that throw while sharing one state.  It is a defect audit, not
## a claim that every combination is numerically balanced.
const State = preload("res://scripts/core/run_state.gd")
const Ships = preload("res://scripts/core/ships.gd")
const Kits = preload("res://scripts/core/ship_kits.gd")
const Starts = preload("res://scripts/core/start_upgrades.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")
var failures := 0
var card_pairs := 0
var kit_cases := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, label: String) -> void:
	if not ok: failures += 1; push_error(label)
func fresh(ship: String) -> RefCounted:
	var s := State.new(); s.setup(root.get_node("App").source_catalog, 28102026); s.apply_ship(ship)
	s.spawning = false; s.treasure_next = INF
	return s
func apply(s: RefCounted, card: Dictionary) -> bool:
	s.cards.assign([card]); return s.choose_card(0)
func finite_state(s: RefCounted) -> bool:
	if not is_finite(s.attack_damage()) or not is_finite(s.max_hp) or not is_finite(s.hp) or s.max_hp <= 0.0: return false
	for key: Variant in s.stats:
		if not is_finite(float(s.stats[key])): return false
	for row: Dictionary in Ships.stat_values(s):
		if not is_finite(float(row.value)): return false
	return true
func verify() -> void:
	var normal: Array[Dictionary] = []
	for card: Dictionary in root.get_node("App").source_catalog.upgrades:
		if int(card.tier) < 7 and not bool(card.get("removed", false)): normal.append(card)
	for ship: String in Ships.ids():
		var eligible: Array[Dictionary] = normal.filter(func(c: Dictionary) -> bool: return not Kits.excluded(ship, c))
		for i in eligible.size():
			for j in range(i + 1, eligible.size()):
				var s := fresh(ship)
				if not apply(s, eligible[i]): continue
				if not s.available_cards().has(eligible[j]): continue
				check(apply(s, eligible[j]), "%s failed pair %s + %s" % [ship, eligible[i].id, eligible[j].id])
				check(finite_state(s), "%s non-finite pair %s + %s" % [ship, eligible[i].id, eligible[j].id])
				card_pairs += 1
	for ship: String in Ships.ids():
		var perks: Array[Dictionary] = [] # each ship's own set (P3-06: no ship falls back to 오리온's)
		var pairs: Dictionary = Synergy.pairs_for(ship)
		for level: int in pairs:
			for perk: Dictionary in pairs[level]: perks.append(perk)
		var starts: Array = [{}] + Starts.of(ship)
		for start: Dictionary in starts:
			for i in perks.size():
				for j in range(i, perks.size()):
					var s := fresh(ship)
					if not start.is_empty(): s.start_upgrade = String(start.id)
					for perk: Dictionary in [perks[i], perks[j]]:
						s.stats[String(perk.id)] = 1.0; s.owned[String(perk.id)] = 1; s.perks[String(perk.id)] = true
					check(finite_state(s), "%s/%s invalid perks %s + %s" % [ship, String(start.get("id", "none")), perks[i].id, perks[j].id])
					kit_cases += 1
	print("CARD_PAIR_AUDIT pairs=%d ship_start_perk=%d failures=%d" % [card_pairs, kit_cases, failures])
	quit(1 if failures else 0)
