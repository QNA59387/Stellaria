extends SceneTree
## A bot flies every ship through a run (cards, perks and special draws picked at once) and checks nothing breaks:
## no script error, kills happen, perks and special draws appear at their levels and the run can end.
const State = preload("res://scripts/core/run_state.gd")
const Ships = preload("res://scripts/core/ships.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func play(id: String, seconds: float) -> Dictionary:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 20261016)
	s.apply_ship(id)
	s.auto_perk_draw = true # perks are an ALT picker for players since 2026-10-23; the bot takes them as draws
	var perks_seen := 0
	var first_perk := -1.0
	var special_seen := 0
	var steps := int(seconds * 30.0)
	for i in steps:
		if s.over: break
		if not s.cards.is_empty():
			if s.perk_draw:
				perks_seen += 1
				if first_perk < 0.0: first_perk = s.elapsed
			if s.special_draw: special_seen += 1
			s.choose_card(0)
			continue
		var movement := Vector2.from_angle(float(i) * 0.013) * 0.7
		s.tick(1.0 / 30.0, movement, s.player + Vector2(300, 0).rotated(float(i) * 0.02), true)
	return {"state": s, "perks": perks_seen, "special": special_seen, "first_perk": first_perk}

func verify() -> void:
	for ship: Dictionary in Ships.SHIPS:
		var result := play(ship.id, 330.0)
		var s: RefCounted = result.state
		print("SIM %s: t=%.0f level=%d kills=%d perks=%d special=%d over=%s hp=%.0f" % [ship.id, s.elapsed, s.level, s.kills, result.perks, result.special, s.over, s.hp])
		check(s.kills > 20, "%s: the run produces kills (%d)" % [ship.id, s.kills])
		check(s.elapsed > 20.0, "%s: the bot survives the opening (%.0f s)" % [ship.id, s.elapsed])
		# Perks come from the perk gauge (2026-10-22): at most three, the first not before about 1.5 minutes.
		check(result.perks <= 3 and (result.perks == 0 or float(result.first_perk) >= 90.0), "%s: perks from the gauge (%d, first at %.0f s)" % [ship.id, result.perks, float(result.first_perk)])
	# A strong state to reach the later levels: all perks and a boss draw show up.
	var strong := State.new()
	strong.setup(root.get_node("App").source_catalog, 7)
	strong.apply_ship("flare")
	strong.hp = 1e9; strong.max_hp = 1e9
	strong.auto_perk_draw = true # the bot takes perks as draws (players use the ALT picker)
	# Strong in fact, not by the luck of the draws (the draws shift whenever card lines are added).
	strong.stats.damage = strong.stat("damage") + 2.0; strong.stats.rate = strong.stat("rate") + 1.0
	var seen := {"perk": 0, "special": 0}
	for i in 330 * 30:
		if strong.over: break
		if not strong.cards.is_empty():
			if strong.perk_draw: seen.perk += 1
			if strong.special_draw: seen.special += 1
			strong.choose_card(0)
			continue
		strong.tick(1.0 / 30.0, Vector2.from_angle(float(i) * 0.013) * 0.7, strong.player + Vector2(300, 0).rotated(float(i) * 0.02), true)
	print("SIM strong: level=%d perks=%d special=%d kills=%d" % [strong.level, seen.perk, seen.special, strong.kills])
	check(seen.perk >= 2, "an invulnerable run fills the perk gauge more than once (%d perk choices, level %d)" % [seen.perk, strong.level])
	check(seen.special >= 1, "a boss opens a special draw in the run (%d)" % seen.special)
	print("SHIP_SIM checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
