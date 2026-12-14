extends SceneTree
## Verifies BGM Upgrade (4 new WAV tracks + MusicDirector routing),
## Updated Versus Rules (no time limit, escalation, elimination win, continue solo),
## Updated Co-op Rules (12s auto-revive, multi-human pause gating, host migration),
## and NativeAccel C++/GDScript bridge parity.

const MusicDirector = preload("res://scripts/core/music_director.gd")
const VersusRules = preload("res://scripts/mp/versus_rules.gd")
const VersusMatch = preload("res://scripts/mp/versus_match.gd")
const CoopRules = preload("res://scripts/mp/coop_rules.gd")
const NativeAccel = preload("res://scripts/core/native_accel.gd")
const State = preload("res://scripts/core/run_state.gd")

var checks := 0
var failures := 0

func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + msg)

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var catalog: Dictionary = root.get_node("App").source_catalog

	# 1. BGM Upgrade: 4 new WAV tracks & MusicDirector routing
	for key: String in ["lobby", "christmas", "versus", "boss_impossible"]:
		check(key in MusicDirector.KEYS, "MusicDirector has key '%s'" % key)
		var p := MusicDirector.stream_path(key)
		check(FileAccess.file_exists(p), "BGM track exists on disk: %s" % p)
	check(MusicDirector.key_for_lobby({"active_theme": "default"}) == "lobby", "default lobby selects 'lobby' track")
	check(MusicDirector.key_for_lobby({"active_theme": "christmas_eve"}) == "christmas", "christmas_eve theme selects 'christmas' track")
	var ms := State.new()
	ms.setup(catalog, 1)
	ms.match_mode = "versus"
	check(MusicDirector.key_for_state(ms) == "versus", "versus run selects 'versus' track")
	ms.difficulty_id = "impossible"
	ms.enemies.append({"kind": 14, "phase": 3, "evolved": true, "awakened": false})
	check(MusicDirector.key_for_state(ms) == "boss_impossible", "impossible evolved final boss selects 'boss_impossible' track")

	# 2. Versus Rules: no time limit, enemy escalation, elimination victory, continue solo
	check(float(VersusRules.DEFAULTS.time_limit) == 0.0, "versus default time_limit is 0.0 (no time limit)")
	check(absf(VersusRules.escalation_hp_scale(30.0) - 1.0) < 0.001, "versus escalation is 1.0x before 60s")
	check(VersusRules.escalation_hp_scale(240.0) > 2.5 and VersusRules.escalation_damage_scale(240.0) > 1.5 and VersusRules.escalation_spawn_gap_scale(240.0) < 0.6,
		"versus escalation sharply intensifies enemy HP, damage, and spawn rate over time")
	var hs := State.new()
	hs.setup(catalog, 77)
	hs.apply_ship("orion")
	hs.spawning = false
	var vm := VersusMatch.create(catalog, "1v1", "orion", "normal", 77, "normal", hs)
	vm.players[1].state.over = true
	vm.advance(0.016)
	check(vm.over and String(vm.end_reason) == "elimination" and vm.human_outcome() == "win",
		"versus ends immediately by elimination victory when opponent dies")
	check(vm.continue_after_win() and vm.continued_solo and String(hs.match_mode) == "" and not hs.paused,
		"winner can continue playing solo after winning versus")

	# 3. Co-op Rules: 12s auto-revive, pause gating, host migration
	check(absf(CoopRules.AUTO_REVIVE_TIME - 12.0) < 0.01, "coop AUTO_REVIVE_TIME is 12.0s")
	check(CoopRules.can_pause([true], true), "bot-only co-op pauses immediately on ESC")
	check(not CoopRules.can_pause([true, false], false) and CoopRules.can_pause([true, true], false),
		"multi-human co-op pauses ONLY when ALL humans open pause")
	check(CoopRules.migrate_host([0, 1, 2], 0) == 1 and CoopRules.migrate_host([0], 0) == -1,
		"coop host migration transfers authority without ending game when other humans remain")
	var cs := State.new()
	cs.setup(catalog, 55)
	cs.spawning = false
	cs.setup_coop(["orion", "titan"], ["나", "아군 봇 1"], 0)
	cs.pilots[0].pos = Vector2(200, 200)
	cs.pilots[1].pos = Vector2(900, 600) # far away (outside 75px proximity revive!)
	cs.pilots[1].downed = true
	cs.pilots[1].hp = 0.0
	for _i in 740: cs._step_coop_revives(1.0 / 60.0) # ~12.3s
	check(not bool(cs.pilots[1].downed) and float(cs.pilots[1].hp) > 0.0,
		"downed co-op pilot auto-revives after 12s even with no ally nearby")

	# 4. NativeAccel C++/GDScript bridge parity
	var pos := PackedVector2Array([Vector2(100, 0), Vector2(250, 10), Vector2(400, 90)])
	var rad := PackedFloat32Array([15.0, 15.0, 15.0])
	var sh := NativeAccel.segment_hits_batch(Vector2(0, 0), Vector2(300, 0), pos, rad, 10.0)
	check(sh.size() == 2 and sh[0] == 0 and sh[1] == 1, "NativeAccel segment_hits_batch returns exact hit indices")
	var rq := NativeAccel.radius_query_batch(pos, rad, Vector2(100, 0), 30.0)
	check(rq.size() == 1 and rq[0] == 0, "NativeAccel radius_query_batch returns exact nearby indices")
	var moved := NativeAccel.step_positions_batch(PackedVector2Array([Vector2(10, 20)]), PackedVector2Array([Vector2(100, -50)]), 0.5)
	check(moved.size() == 1 and moved[0].is_equal_approx(Vector2(60, -5)), "NativeAccel step_positions_batch advances positions")

	print("BGM_MP_NATIVE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
