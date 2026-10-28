extends SceneTree
## Application/finite-state coverage, not proof of every effect's combat usefulness.
const State = preload("res://scripts/core/run_state.gd")
const Ships = preload("res://scripts/core/ships.gd")
const Kits = preload("res://scripts/core/ship_kits.gd")
const Lines = preload("res://scripts/core/card_lines.gd")
var failures := 0
var combinations := 0

func _initialize() -> void:
	call_deferred("verify")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func fresh(ship: String) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 1025)
	s.apply_ship(ship)
	s.spawning = false
	s.treasure_next = INF
	return s

func verify() -> void:
	for ship: String in Ships.ids():
		var source := fresh(ship)
		var candidates: Array = source.pool.duplicate()
		for line: Dictionary in Lines.LINES:
			for index in line.values.size(): candidates.append(Lines.make_card(line, index, 0.0))
		for card: Dictionary in candidates:
			if int(card.tier) >= 7 or bool(card.get("removed", false)): continue
			var s := fresh(ship)
			if Kits.excluded(ship, card):
				check(not s.available_cards().has(card), "%s must exclude %s" % [ship, card.id])
				continue
			s.cards.assign([card])
			combinations += 1
			check(s.choose_card(0), "%s can apply %s" % [ship, card.id])
			check(int(s.owned.get(card.id, 0)) >= 1, "Card ownership survives selection")
			for row: Dictionary in Ships.stat_values(s):
				check(is_finite(float(row.value)), "%s/%s: finite %s" % [ship, card.id, row.name])
			check(s.hp <= s.max_hp, "Card application does not exceed maximum HP")
	var orion := fresh("orion")
	orion.elapsed = 10.0
	orion.last_hit_at = 0.0
	var base := Ships.preview_weapon(orion)
	orion.start_upgrade = "su_orion_perfect"
	var focused := Ships.preview_weapon(orion)
	check(float(focused.damage) > float(base.damage) and float(focused.rate) > float(base.rate), "Orion focus upgrade changes displayed attack and rate")
	var splitter := fresh("splitter")
	var before := Ships.preview_weapon(splitter)
	splitter.start_upgrade = "su_splitter_triple"
	check(is_equal_approx(float(Ships.preview_weapon(splitter).shots), float(before.shots) + 1.0), "Splitter preview matches extra_shots without advancing volley counter")
	print("SHIP_CARD_COMPATIBILITY combinations=%d failures=%d" % [combinations, failures])
	quit(1 if failures else 0)
