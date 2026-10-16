extends SceneTree
## 2026-10-16 (late): containment, the boss skill cue, small damage numbers, the bullet-count card stages.
const State = preload("res://scripts/core/run_state.gd")
const HitNumbers = preload("res://scripts/ui/hit_numbers.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 3)
	s.spawning = false
	return s
func verify() -> void:
	# --- A meteor that has come in cannot leave; the treasure meteor and the 절단자 are free to.
	var s := fresh()
	var rock: Dictionary = s.spawn_enemy(Vector2(-45, 300), 0)
	check(not bool(rock.get("entered", false)), "a new meteor outside is not yet held")
	rock.pos = Vector2(640, 300)
	s.tick(0.016, Vector2.ZERO, s.player, false)
	check(bool(rock.get("entered", false)), "once inside it is marked")
	rock.pos = Vector2(-80, 300); rock.velocity = Vector2(-200, 0)
	s._contain_enemies()
	check(rock.pos.x >= 0.0 and rock.velocity.x > 0.0, "pushed out, it is put back and bounces")
	var boss: Dictionary = s.BossFlow.begin(s, 13)
	boss.entered = true
	boss.pos = Vector2(640, 900)
	s._contain_enemies()
	check(boss.pos.y <= 720.0, "a boss is held in as well")
	var cutter: Dictionary = s.spawn_enemy(Vector2(640, 300), 26)
	cutter.entered = true; cutter.pos = Vector2(-300, 300)
	s._contain_enemies()
	check(cutter.pos.x == -300.0, "the 절단자 may leave the screen")
	# --- A skill cue is not an arrival.
	s = fresh()
	var seen: Array[String] = []
	s.event.connect(func(kind: String) -> void: seen.append(kind))
	var b2: Dictionary = s.BossFlow.begin(s, 14)
	seen.clear()
	s.BossSpecial.core(s, b2)
	check(seen.has("boss_skill") and not seen.has("boss"), "the core cue is boss_skill, not boss (no arrival card per skill)")
	# --- Small hits add up and show.
	var numbers := HitNumbers.new()
	var shown := 0
	for i in 40:
		if not numbers.add(Vector2(100, 100), 0.05, "burn", 7, false).is_empty(): shown += 1
	check(shown >= 1 and not numbers.numbers.is_empty(), "burn ticks of 0.05 add up into a number")
	# --- The bullet-count cards come in stages.
	s = fresh()
	s.level = 30
	var ids := func() -> Array: return s.available_cards().map(func(c: Dictionary) -> String: return String(c.id))
	check(ids.call().has("double") and not ids.call().has("scatter") and not ids.call().has("volley"), "only the first stage is offered at first")
	s.owned["double"] = 1
	check(not ids.call().has("double") and ids.call().has("scatter") and not ids.call().has("volley"), "then the second")
	s.owned["scatter"] = 1
	check(ids.call().has("volley"), "then the third")
	var tiers := {}
	for card: Dictionary in s.pool:
		if card.id in ["double", "scatter", "volley"]: tiers[card.id] = int(card.tier)
	check(tiers.double == 4 and tiers.scatter == 5 and tiers.volley == 6, "the stages are 전설, 신화, 신성")
	print("USER_BATCH_1016B checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
