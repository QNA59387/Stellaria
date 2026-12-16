extends SceneTree
## Measurement probe (2026-12-15 balance task, not a regression test): does a weapon card do anything for each ship?
## For every ship it fires at one pinned dummy for 8 s with and without +2 "shots" (the 쌍열 포신 cards' stat) and prints the
## damage both ways, and whether the 쌍열 포신 / 관통 / 탄속 / 유도 / 튕김 / 넉백 cards can be drawn (RunState.card_compatible).
## A card that can be drawn but changes nothing is a dead pick. The dummy's health is reset every frame, so effects that scale
## with the target's maximum health show up large; only the ratio between the two runs matters.
##   godot --headless --audio-driver Dummy --path . --script res://tools/card_effect_probe.gd
const State = preload("res://scripts/core/run_state.gd")
const Ships = preload("res://scripts/core/ships.gd")
const CARDS := ["double", "pierce", "velocity_0", "seek", "rebound", "knockback"]
const DUMMY_HP := 100000.0

func _initialize() -> void: call_deferred("run")

func fresh(ship: String) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 4242)
	s.apply_ship(ship)
	s.spawning = false
	s.player = Vector2(640, 500)
	return s

func dealt(ship: String, shots: float) -> float:
	var s := fresh(ship)
	var at := Vector2(640, 260)
	var e: Dictionary = s.spawn_enemy(at, 0)
	e.max_hp = DUMMY_HP
	s.stats["shots"] = float(s.stats.get("shots", 0.0)) + shots
	var t := 0.0
	var total := 0.0
	while t < 8.0:
		e.pos = at
		e.hp = DUMMY_HP
		s.hp = s.max_hp
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, at)
		total += DUMMY_HP - float(e.hp)
		t += 1.0 / 60.0
	return total

func run() -> void:
	var catalog: Dictionary = root.get_node("App").source_catalog
	var by_id := {}
	for card: Dictionary in catalog.upgrades: by_id[String(card.id)] = card
	for sh: Dictionary in Ships.SHIPS:
		var id := String(sh.id)
		var a := dealt(id, 0.0)
		var b := dealt(id, 2.0)
		var s := fresh(id)
		var drawable: Array[String] = []
		for cid: String in CARDS:
			if by_id.has(cid) and s.card_compatible(by_id[cid]): drawable.append(cid)
		print("CARD_PROBE %s shots+2 %.0f -> %.0f (x%.2f) drawable=%s" % [id, a, b, (b / a) if a > 0.0 else 0.0, ",".join(drawable)])
	quit(0)
