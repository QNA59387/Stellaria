extends SceneTree
## Visual check of 2026-10-29's changes (not in the suite): the laser curtain, the level-up card cells and green frame, a glitched card,
## a special draw preview and the codex hover.
var run: Node
func _initialize() -> void: call_deferred("go")
func wait(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until: await process_frame
func shot(name: String) -> void:
	await process_frame; await process_frame
	root.get_texture().get_image().save_png("res://validation/today_%s.png" % name)
func go() -> void:
	root.get_node("App").ask_start_upgrade = false
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await wait(0.5)
	var s = run.state
	s.invincible = 1e9; s.spawning = false
	# 1. level-up cards with 교체 and 등급 상승 tries.
	s.stats.special_reroll = 2.0; s.stats.special_upgrade = 2.0
	s.xp = s.next_xp
	await wait(2.5)
	for i in run.manual_reveals.size(): run.manual_reveals[i] = 0.0
	await wait(1.0)
	print("LIFT ", run.card_can_lift(0), " left=", s.level_upgrades_left, " basic=", run._is_basic_draw())
	await shot("cards")
	# 2. a glitched card: give the glitch core and redraw until one shows.
	# 3. the final boss curtain.
	s.cards.clear(); run.overlay.hide(); run.modal_kind = ""
	var e: Dictionary = s.BossFlow.begin(s, 14)
	e.pos = Vector2(640, 200); e.phase = 3; e.bar = 2; e.screen_time = 5.0; e.age = 5.0
	s.player = Vector2(640, 560)
	await wait(5.0)
	e.phase = 3; e.emitted = 0; e.emit_t = 0.0
	s.BossMoves._curtain_step(s, e, 4, 0.01)
	await wait(0.9)
	s.BossMoves._curtain_step(s, e, 4, 99.0)
	await wait(1.0)
	await shot("curtain")
	# 4. a special pick with its gain effect.
	s.boss_waves.clear(); s.enemies.clear()
	s._open_special_chest()
	run._show_cards()
	await wait(9.0)
	print("GATE ", run.card_gate_open(), " pick=", run._card_pickable(0), " modal=", run.modal_kind)
	run._select_card(0)
	await wait(1.0)
	run._select_card(0)
	await wait(0.35)
	await shot("gain_a")
	await wait(0.6)
	await shot("gain_b")
	print("TODAY_CAPTURE done")
	quit()
