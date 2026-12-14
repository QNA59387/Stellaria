extends SceneTree

const DailyShop = preload("res://scripts/meta/daily_shop.gd")
const MetaProfile = preload("res://scripts/meta/meta_profile.gd")
const Workshop = preload("res://scripts/meta/workshop.gd")
const State = preload("res://scripts/core/run_state.gd")

var fails := 0

func check(ok: bool, msg: String) -> void:
	if not ok:
		fails += 1
		printerr("FAIL: " + msg)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var app := root.get_node_or_null("App")
	check(app != null, "App autoload exists")

	# 1. Keybind conflict detection without auto-swap
	var saved_keys: Dictionary = app.key_overrides.duplicate(true)
	app.key_overrides.clear()
	app._apply_keys()
	var dash_keys: Array = app.keys_of("dash")
	var dash_k: int = int(dash_keys[0])
	app.set_key("ultimate", dash_k, 0)
	var after_dash: Array = app.keys_of("dash")
	check(after_dash.has(dash_k), "Setting duplicate key on ultimate does NOT swap dash's key")
	var conflicts: Dictionary = app.key_conflicts()
	check(conflicts.has(dash_k), "key_conflicts reports duplicated key")
	if conflicts.has(dash_k):
		var titles: Array = conflicts[dash_k]
		check(titles.size() >= 2, "key_conflicts lists 2+ conflicting actions")
	app.key_overrides = saved_keys
	app._save_keys()
	app._apply_keys()

	# 2. Mobile tiered gem shop packs (higher price = strictly higher bonus ratio)
	check(DailyShop.MOBILE_GEM_PACKS.size() >= 6, "At least 6 mobile gem tiers exist")
	var prev_price := 0
	var prev_ratio := -1.0
	for p: Dictionary in DailyShop.MOBILE_GEM_PACKS:
		check(int(p.krw) > prev_price, "Mobile gem pack prices strictly increase")
		var ratio := float(p.bonus_gems) / maxf(1.0, float(p.base_gems))
		check(ratio > prev_ratio, "Mobile gem pack bonus ratio strictly increases with price")
		check(DailyShop.mobile_gem_pack_total(p) == int(p.base_gems) + int(p.bonus_gems), "mobile_gem_pack_total sums base + bonus")
		prev_price = int(p.krw)
		prev_ratio = ratio
	var prof: Dictionary = {}
	MetaProfile.ensure(prof)
	var pc_res := DailyShop.grant_mobile_gem_pack(prof, "gem_pack_2", true)
	check(not bool(pc_res.ok), "PC cannot purchase mobile-only IAP gem pack")
	var mob_res := DailyShop.grant_mobile_gem_pack(prof, "gem_pack_2", false)
	check(bool(mob_res.ok) and int(mob_res.gems) == 320, "Mobile grant_mobile_gem_pack grants 290+30=320 gems")
	check(int(DailyShop.MOBILE_GEM_PACKS[0].krw) == 990 and int(DailyShop.MOBILE_GEM_PACKS[3].krw) == 9900,
		"Cheapest gem pack is ₩990 and Galaxy Vault is ₩9,900")

	# 3. Workshop code export / import & rule execution
	var tpl: Dictionary = Workshop.templates()[0]
	var code := Workshop.export_code(tpl)
	check(code.begins_with(Workshop.CODE_PREFIX), "Workshop export_code starts with STW1:")
	var imp := Workshop.import_code(code)
	check(bool(imp.ok), "Workshop import_code succeeds on exported code")
	check(String(imp.preset.name) == String(tpl.name), "Workshop import preserves preset name")
	check(String(imp.preset.base_mode) == String(tpl.base_mode), "Workshop import preserves base_mode")
	check((imp.preset.buttons as Array).size() == (tpl.buttons as Array).size(), "Workshop import preserves custom buttons")
	check((imp.preset.rules as Array).size() == (tpl.rules as Array).size(), "Workshop import preserves ECA rules")
	var bad := Workshop.import_code("INVALID_CODE_123")
	check(not bool(bad.ok), "Workshop import rejects invalid code")

	var st := State.new()
	st.setup(app.source_catalog, 42)
	st.apply_ship("orion")
	var base_hp := float(st.max_hp)
	Workshop.apply_to_state(st, tpl)
	check(absf(float(st.max_hp) - base_hp * 1.5) < 0.1, "Workshop apply_to_state scales max_hp by 1.5x")
	st.hp = float(st.max_hp) * 0.5
	var heal_msg := Workshop.execute_action(st, {"action": "heal_pct", "action_value": 30.0})
	check(float(st.hp) > float(st.max_hp) * 0.75 and heal_msg != "", "Workshop heal_pct restores HP")
	st.ult_charge = 0.0
	Workshop.execute_action(st, {"action": "add_ult", "action_value": 40.0})
	check(float(st.ult_charge) >= 39.9, "Workshop add_ult charges ultimate")
	st.hostile.append({"pos": Vector2(100, 100)})
	Workshop.execute_action(st, {"action": "clear_hostile", "action_value": 1.0})
	check(st.hostile.is_empty(), "Workshop clear_hostile clears hostile bullets")
	check(Workshop.check_condition(st, {"condition": "hp_below", "cond_value": 90.0}), "Workshop hp_below condition works")

	# 4. ModalWorkshop & ModalRoomBrowser instantiate cleanly
	var mw_cls: GDScript = load("res://scripts/ui/modal_workshop.gd")
	var mw: Control = mw_cls.new()
	root.add_child(mw)
	check(mw.is_inside_tree(), "ModalWorkshop mounts cleanly")
	mw.queue_free()

	var mr_cls: GDScript = load("res://scripts/ui/modal_room_browser.gd")
	var mr: Control = mr_cls.new()
	mr.setup("coop")
	root.add_child(mr)
	check(mr.is_inside_tree(), "ModalRoomBrowser mounts cleanly")
	mr.queue_free()

	if fails == 0:
		print("WORKSHOP_AND_QOL_TEST: ALL PASS")
	else:
		printerr("WORKSHOP_AND_QOL_TEST: %d FAILURES" % fails)
	quit(fails)
