extends SceneTree
## P7-01: the autopilot plays whole runs (cards, perks, special chests), repeats a run for the same seed, uses the card
## advice, and the balance matrix's averages and power ratios come out as documented.
const Autopilot = preload("res://scripts/sim/autopilot.gd")
const CardValue = preload("res://scripts/core/card_value.gd")
const Matrix = preload("res://tests/balance_matrix.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")

func verify() -> void:
	var catalog: Dictionary = root.get_node("App").source_catalog
	# The same seed flies the same run (the meteor steering generator is seeded by the autopilot).
	var a: Dictionary = Autopilot.play(catalog, "orion", "normal", 5, 70.0)
	var b: Dictionary = Autopilot.play(catalog, "orion", "normal", 5, 70.0)
	check(a.score == b.score and a.kills == b.kills and is_equal_approx(float(a.damage_taken), float(b.damage_taken)), "same seed, same run (%d/%d, %d/%d)" % [a.score, b.score, a.kills, b.kills])
	check(a.difficulty == "normal" and a.ship == "orion" and float(a.time) >= 69.9, "the run lasts the asked time (%.1f)" % float(a.time))
	# A longer run goes through level cards, a perk and the mid boss's special chest without a stuck draw.
	var long: Dictionary = Autopilot.play(catalog, "titan", "normal", 2, 260.0)
	check(int(long.cards) >= 5, "level-up cards are taken (%d)" % int(long.cards))
	check(int(long.perks) >= 1, "a perk is taken (%d)" % int(long.perks))
	check(bool(long.mid_killed) and int(long.specials) >= 3, "the mid boss falls and its special chest is picked three times (%s, %d)" % [str(long.mid_killed), int(long.specials)])
	check(not bool(long.stuck), "no draw got stuck")
	check(float(long.dps) > 0.0 and int(long.kills) > 50, "it fights (dps %.0f, kills %d)" % [float(long.dps), int(long.kills)])
	# Difficulty reaches the run (same order as run.gd).
	var s := Autopilot.new_run(catalog, "orion", "hard", 1)
	check(s.difficulty_id == "hard" and s.ship_id == "orion" and s.auto_perk_draw, "new_run sets ship, difficulty and the perk draw")
	# Card advice: the probe now carries the ship's own multipliers, so a ship with a damage mod scores its cards fairly.
	var q := Autopilot.new_run(catalog, "orion", "normal", 3)
	check(q.ship_damage > 0.0, "orion has a ship damage mod (the case that broke the advice)")
	var live: Dictionary = CardValue.metrics(q)
	var copy: Dictionary = CardValue.metrics(CardValue.probe(q))
	check(is_equal_approx(float(live.single), float(copy.single)) and is_equal_approx(float(live.ehp), float(copy.ehp)), "the probe matches the live state (%.1f / %.1f)" % [float(live.single), float(copy.single)])
	var damage_card: Dictionary = {}
	for card: Dictionary in q.pool:
		if String(card.get("effect", "")) == "damage" and not bool(card.get("line", false)): damage_card = card; break
	if damage_card.is_empty():
		for card: Dictionary in q.pool:
			if String(card.get("effect", "")) == "damage": damage_card = card; break
	check(not damage_card.is_empty() and float(CardValue.evaluate(q, damage_card).score) > 0.5, "a damage card scores above zero for orion")
	var pilot = Autopilot.new(3)
	q.cards.assign([damage_card, damage_card, damage_card])
	var advice: Dictionary = CardValue.recommend(q, q.cards)
	check(int(advice.best) >= 0 and pilot._card_index(q) == int(advice.best), "the value policy takes the advised card")
	pilot.card_policy = "first"
	check(pilot._card_index(q) == 0, "the first policy takes the first card")
	q.cards.clear()
	# Matrix maths on hand-made runs: the power ratio is measured against the non-gem ships' mean.
	var runs := []
	for ship: String in ["orion", "flare", "spectre"]:
		for i in 2:
			runs.append({"ship": ship, "difficulty": "normal", "time": 300.0 if ship != "flare" else 200.0, "final_killed": ship == "spectre",
				"final_reached": true, "mid_killed": true, "final_time": 90.0, "dps": 100.0 if ship != "spectre" else 120.0, "score": 1000.0,
				"damage_taken": 50.0, "level": 10, "kills": 100})
	var summary: Dictionary = Matrix.summarise(runs, ["orion", "flare", "spectre"], ["normal"])
	var cell: Dictionary = summary.cells["orion|normal"]
	check(cell.runs == 2 and is_equal_approx(float(cell.survival), 300.0) and is_equal_approx(float(cell.final_kill), 0.0), "cell averages")
	var mean_survival := 250.0
	var expect_orion := 0.35 * 300.0 / mean_survival + 0.30 + 0.20 * (0.0 + 0.1) / 0.1 + 0.15
	check(is_equal_approx(float(summary.power.orion), expect_orion), "orion power %.3f = %.3f" % [float(summary.power.orion), expect_orion])
	var expect_spectre := 0.35 * 300.0 / mean_survival + 0.30 * 1.2 + 0.20 * 1.1 / 0.1 + 0.15
	check(is_equal_approx(float(summary.power.spectre), expect_spectre), "spectre power uses the non-gem mean (%.3f)" % float(summary.power.spectre))
	var table: String = Matrix.table_text(summary, ["orion", "flare", "spectre"], ["normal"])
	check(table.contains("| spectre |") and table.contains("1.05-1.10"), "the table lists the gem target")
	print("AUTOPILOT_TEST checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
