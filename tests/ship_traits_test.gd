extends SceneTree
## P8-09: Verifies all 84 Ship Level Traits (14 ships x 6 milestones at Lv.5/10/15/20/25/30),
## unique IDs & names, Lv.1..4 empty parity, progressive stat unlocking, and MetaProfile wiring.

const Ships = preload("res://scripts/core/ships.gd")
const ShipTraits = preload("res://scripts/meta/ship_traits.gd")
const MetaProfile = preload("res://scripts/meta/meta_profile.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")

var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("verify")

func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + msg)

func verify() -> void:
	check(ShipTraits.total_count() == 84, "total ship level traits == 84 (got %d)" % ShipTraits.total_count())
	var seen_ids := {}
	var seen_names := {}
	for sid: String in Ships.ids():
		var list := ShipTraits.of(sid)
		check(list.size() == 6, "%s has 6 level traits" % sid)
		check(ShipTraits.active_mods(sid, 1).is_empty() and ShipTraits.active_mods(sid, 4).is_empty(),
			"%s Lv.1..4 has empty trait mods (baseline parity)" % sid)
		var prev_sum := 0.0
		for i in list.size():
			var entry: Dictionary = list[i]
			var lv := int(entry.lv)
			check(lv == ShipTraits.MILESTONES[i], "%s trait %d unlocks at Lv.%d" % [sid, i, ShipTraits.MILESTONES[i]])
			var tid := String(entry.id)
			var tname := String(entry.name)
			check(not seen_ids.has(tid), "unique trait id %s" % tid)
			check(not seen_names.has(tname), "unique trait name %s" % tname)
			seen_ids[tid] = true
			seen_names[tname] = true
			var m := ShipTraits.active_mods(sid, lv)
			var cur_sum := 0.0
			for v: Variant in m.values(): cur_sum += float(v)
			check(cur_sum > prev_sum, "%s Lv.%d adds positive trait stats" % [sid, lv])
			prev_sum = cur_sum

	# Verify MetaProfile.run_mods includes ShipTraits once ship reaches Lv.5+
	var p := MetaProfile.ensure({})
	check(MetaProfile.run_mods(p, "orion").is_empty(), "fresh Lv.1 profile still yields empty run_mods")
	p.ship_levels["orion"] = 5
	var mods5 := MetaProfile.run_mods(p, "orion")
	var base5 := MetaProgression.ship_level_mods(5)
	check(float(mods5.get("damage", 0.0)) > float(base5.get("damage", 0.0)),
		"MetaProfile.run_mods stacks Lv.5 ship trait on top of per-level passive stats")

	print("SHIP_TRAITS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
