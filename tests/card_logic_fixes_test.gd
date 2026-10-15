extends SceneTree
## P2-03: regression cases for the P2-02 audit findings F1-F7 (docs/ai/P2-02_CARD_AUDIT.md).
## Source values are compared in compare_arcade_cards.py; this suite covers flow and the pick lock UI.
const State = preload("res://scripts/core/run_state.gd")
const Boss = preload("res://scripts/combat/boss_flow.gd")
const BossSpecial = preload("res://scripts/combat/boss_special.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
const Progression = preload("res://scripts/core/progression_flow.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func fresh(time: float = 0) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,12102026)
	s.elapsed = time; s.spawning = false; s.treasure_next = INF
	s.mid_boss_spawned = true; s.final_boss_spawned = true
	s.player = Vector2(640,380); s.invincible = 1000; s.stats.crit = -0.05
	return s

func foe(s: RefCounted, at: Vector2, hp: float = 1000.0) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at,0)
	e.hp = hp; e.max_hp = hp; e.radius = 20.0; e.speed = 0; e.velocity = Vector2.ZERO
	return e

func tick(s: RefCounted, dt: float = 0, mouse: Vector2 = Vector2(640,380)) -> void:
	s.tick(dt,Vector2.ZERO,mouse,false)

func key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code; event.physical_keycode = code; event.pressed = true
	return event

func verify() -> void:
	# --- F1: the damage statistic follows the source.
	var s := fresh()
	var e := foe(s,Vector2(300,300),4.0)
	s.fire_bullet(e.pos,Vector2.RIGHT,10.0); tick(s)
	check(e.hp < 0 and s.total_damage == 10.0,"a killing shot adds its full damage, overkill included")
	s = fresh(); e = foe(s,Vector2(300,300))
	e.burn = 50.0; e.burn_time = 2.0
	tick(s,1.0)
	check(is_equal_approx(e.max_hp-e.hp,50.0) and s.total_damage == 0.0,"burn ticks hurt the enemy but are not in the damage statistic")
	s = fresh(); s.stats.execute = 1; e = foe(s,Vector2(300,300)); e.hp = 100.0
	s.fire_bullet(e.pos,Vector2.RIGHT,10.0); tick(s)
	check(s.kills == 1 and s.total_damage == 10.0,"an execute kills without adding the remaining HP to the statistic")
	s = fresh(); s.stats.storm = 1; e = foe(s,Vector2(300,300),1.0)
	tick(s,0.5)
	check(e.hp <= 0 and is_equal_approx(s.total_damage,10.0*0.8*0.5),"skill damage is counted in full as well")
	s = fresh(320); s.mid_boss_spawned = false; s.final_boss_spawned = false
	var boss: Dictionary = Boss.begin(s,13)
	var core: Dictionary = BossSpecial.core(s,boss)
	var core_hp: float = core.hp
	var before: float = boss.hp
	BossSpecial.hit_core(s,core,core_hp+500.0)
	check(s.boss_cores.is_empty() and is_equal_approx(s.total_damage,core_hp+500.0+(before-boss.hp)),"a core-breaking shot counts in full plus the 10% break damage")

	# --- F2: an execute ignores ally shields.
	s = fresh(); s.stats.execute = 1; e = foe(s,Vector2(300,300)); e.hp = 100.0
	e.ally_shields = [{"life":4.0,"active":true},{"life":4.0,"active":true}]
	s.fire_bullet(e.pos,Vector2.RIGHT,10.0); tick(s)
	check(s.kills == 1 and s.enemies.is_empty(),"execute kills through a remaining ally shield")
	s = fresh(); s.stats.execute = 1; e = foe(s,Vector2(300,300)); e.hp = 400.0
	e.ally_shields = [{"life":4.0,"active":true}]
	s.fire_bullet(e.pos,Vector2.RIGHT,10.0); tick(s)
	check(is_equal_approx(e.hp,e.max_hp*0.4) and e.ally_shields.is_empty() and s.kills == 0,"above the threshold a shielded enemy only loses the shield")
	s = fresh(320); s.mid_boss_spawned = false; s.final_boss_spawned = false; s.stats.execute = 3
	boss = Boss.begin(s,13); boss.hp = boss.max_hp*0.05; s.boss_intro = 0
	boss.attack = 100; boss.special_timer = INF; boss.summon_timer = INF; boss.mid_barrage_timer = INF
	s.fire_bullet(boss.pos,Vector2.RIGHT,1.0); tick(s)
	check(boss.hp > 0,"bosses are never executed")

	# --- F3: a long frame cannot shorten the chest confirm wait.
	s = fresh(); s.level = 30; s.open_chest(3); s.select_chest_card(0)
	s.advance_frame(5.0,Vector2.ZERO,s.player,false)
	check(is_equal_approx(s.chest_reveal_timer,0.25) and not s.confirm_chest_card(),"one long frame adds at most 0.25 s to the chest reveal")
	for i in 5: s.advance_frame(0.25,Vector2.ZERO,s.player,false)
	check(not s.confirm_chest_card(),"1.5 s of reveal is still short of the 1.55 s wait")
	s.advance_frame(0.25,Vector2.ZERO,s.player,false)
	check(s.confirm_chest_card(),"the chest confirms once 1.55 s have really passed")

	# --- F5: a treasure meteor is skipped, not postponed, when the enemy list is full.
	s = fresh(100); s.spawning = true; s.spawn_timer = INF; s.treasure_next = 50; s.final_boss_spawned = false
	for i in 20: foe(s,Vector2(100+40*i,150))
	tick(s)
	var treasures := 0
	for enemy: Dictionary in s.enemies:
		if int(enemy.kind) == 24: treasures += 1
	check(treasures == 0 and s.treasure_next >= 135 and s.treasure_next <= 150,"full enemy list: treasure skipped and rescheduled 35-50 s later")
	s.enemies.clear(); tick(s)
	check(s.enemies.is_empty(),"the skipped treasure does not appear when a slot frees")
	s = fresh(100); s.spawning = true; s.spawn_timer = INF; s.treasure_next = 50; s.final_boss_spawned = false
	tick(s)
	check(s.enemies.size() == 1 and int(s.enemies[0].kind) == 24 and s.treasure_next >= 135,"with room the treasure spawns on schedule")
	s = fresh(200); s.spawning = true; s.spawn_timer = INF; s.mid_boss_spawned = false; s.final_boss_spawned = false; s.treasure_next = 50
	boss = Boss.begin(s,13); s.boss_intro = 0
	tick(s)
	check(s.enemies.size() == 1 and s.treasure_next == 50,"a boss fight neither spawns nor reschedules the treasure")

	# --- F6: homing drone rounds follow the player's aim target.
	s = fresh(); s.stats.homing = 1; s.stats.drone = 1; s.drone_timer = 0
	var near := foe(s,Vector2(1100,380))
	var outside := foe(s,Vector2(1300,380))
	tick(s,0,Vector2(1270,380))
	check(s.bullets.size() == 1 and s.bullets[0].drone and int(s.bullets[0].target_id) == int(near.id),"drone round homes on the on-screen aim target")
	check(absf(angle_difference(s.bullets[0].velocity.angle(),s.bullets[0].pos.angle_to_point(outside.pos))) < 0.0001,"the drone still fires toward the enemy nearest to the pointer")
	s = fresh(); s.stats.homing = 1; s.stats.drone = 1; s.drone_timer = 0
	foe(s,Vector2(1300,380))
	tick(s,0,Vector2(1270,380))
	check(s.bullets.size() == 1 and int(s.bullets[0].target_id) == 0,"no on-screen aim target: the drone round flies straight")

	# --- F7: player shots are removed at the source bounds.
	for row: Array in [[Vector2(-45,380),0],[Vector2(-35,380),1],[Vector2(1325,380),0],[Vector2(1315,380),1],[Vector2(640,-55),0],[Vector2(640,-45),1],[Vector2(640,765),0],[Vector2(640,755),1]]:
		s = fresh()
		s.fire_bullet(row[0],Vector2.RIGHT,10.0); tick(s)
		check(s.bullets.size() == row[1],"shot at %s is %s" % [row[0],"kept" if row[1] == 1 else "removed"])
	s = fresh()
	var far := foe(s,Vector2(1350,380)) # contact would need the shot at x >= 1326
	s.fire_bullet(Vector2(1200,380),Vector2.RIGHT,10.0)
	for i in 40: tick(s,1.0/60)
	check(far.hp == far.max_hp and s.bullets.is_empty(),"a shot leaving the screen cannot reach an enemy 60 px outside")

	# --- P2-04 R1: leech heals before the kill explosion of a kind-12 meteor (engine.py 1333, 1352).
	s = fresh(); s.stats.leech = 3; s.stats.shield = 0.0; s.stats.buff_drop = -1.0
	s.invincible = 0; s.shield = 0; s.hp = 25.0
	var mine: Dictionary = s.spawn_enemy(Vector2(540,380),12)
	mine.hp = 1.0; mine.max_hp = 1.0; mine.speed = 0; mine.velocity = Vector2.ZERO
	s.fire_bullet(mine.pos,Vector2.RIGHT,10.0); tick(s)
	check(s.kills == 1 and not s.dying and is_equal_approx(s.hp,3.0),"leech heal (+6) lands before the 28 damage kill explosion: 25 -> 31 -> 3")
	s = fresh(); s.stats.leech = 3; s.stats.shield = 0.0; s.stats.buff_drop = -1.0
	s.invincible = 0; s.shield = 0; s.hp = 21.0
	mine = s.spawn_enemy(Vector2(540,380),12)
	mine.hp = 1.0; mine.max_hp = 1.0; mine.speed = 0; mine.velocity = Vector2.ZERO
	s.fire_bullet(mine.pos,Vector2.RIGHT,10.0); tick(s)
	check(s.dying and s.hp == 0.0,"a kill explosion larger than HP plus the leech heal is still lethal")

	# --- F4: level-up pick lock in the run scene.
	var run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run); await process_frame
	run.set_physics_process(false); run.state.spawning = false; run.state.treasure_next = INF
	run.state.level = 3; run.state.xp = run.state.next_xp; run.state._check_level(); run._update_hud()
	# User request 2026-10-15: the basic draw shows three face-down cards; each turns over when the mouse
	# (or a click, or its number key) reaches it and can be chosen once its own flip is done.
	check(run.modal_kind == "cards" and run.state.cards.size() == 3 and not run.state.luck_roulette and run.card_age == 0.0,"level-up modal opens with a fresh reveal clock")
	check(run.card_buttons.size() == 3 and run.manual_reveals == [-1.0,-1.0,-1.0] and run.card_buttons.all(func(b: Button) -> bool: return not b.disabled) and run.card_hint.text.contains("뒤집"),"level-up cards start face down and can be turned over")
	check(run.card_buttons.all(func(b: Button) -> bool: return not b.text.contains("???")) and run.overlay.find_children("*", "Control", true, false).any(func(n: Node) -> bool: return n.get_script() == run.CardView),"the basic draw is drawn by CardView")
	var flip: float = run.CardView.FLIP_TIME
	run._select_card(0)
	check(run.state.cards.size() == 3 and run.state.owned.is_empty() and run.manual_reveals[0] == 0.0,"a click on a face-down card only turns it over")
	run._select_card(0)
	run._unhandled_input(key(KEY_1))
	check(run.state.cards.size() == 3,"no pick while a card is still turning")
	run.card_age = flip - 0.01; run._update_hud(); run._select_card(0)
	check(run.state.cards.size() == 3 and run.card_buttons[0].disabled,"a card stays locked until its flip is done")
	run.card_age = flip; run._update_hud()
	check(not run.card_buttons[0].disabled and not run.card_buttons[1].disabled and run.card_hint.text.contains("선택하세요"),"a turned card unlocks and the others can still be turned")
	run._unhandled_input(key(KEY_2))
	check(run.manual_reveals == [0.0,flip,-1.0] and run.state.cards.size() == 3,"a number key turns its card over")
	run.card_age = 1.3; run._update_hud()
	var picked := String(run.state.cards[1].id)
	run._select_card(1)
	check(run.state.cards.is_empty() and int(run.state.owned.get(picked,0)) == 1 and not run.overlay.visible,"the pick after the flip is applied and closes the modal")
	# Reroll turns every card face down again.
	run.state.card_rerolls = 1; run.state.xp = run.state.next_xp; run.state._check_level()
	run.card_age = 5.0; run._update_hud()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT; click.pressed = true
	run._card_gui_input(click,2); run._update_hud()
	check(run.state.card_rerolls == 0 and run.card_age == 0.0 and run.manual_reveals == [-1.0,-1.0,-1.0],"a reroll turns every card face down again")
	run._select_card(0)
	check(run.state.cards.size() == 3,"no pick right after a reroll")
	run.card_age = 3.0; run._select_card(0)
	check(run.state.cards.is_empty(),"pick allowed again after the new flip")
	# Two queued level-ups: the second draw has its own face-down cards.
	run.state.xp = run.state.next_xp*40.0; run.state._check_level()
	run.card_age = 3.0; run._select_card(0); run.card_age = 4.0; run._select_card(0); run._update_hud()
	check(run.state.cards.size() == 3 and run.overlay.visible and run.card_age == 0.0 and run.manual_reveals == [-1.0,-1.0,-1.0],"a queued level-up opens with its own face-down cards")
	run._select_card(0)
	check(run.state.cards.size() == 3,"the queued draw cannot be picked through by a double click")
	run.state.xp = 0; run.card_age = 3.0; run._select_card(0)
	check(run.state.cards.is_empty() and not run.overlay.visible,"queued draw resolved after its flip")
	# Luck roulette: each card must be revealed by a click or key first.
	run.state.level = 9; run.state.xp = run.state.next_xp; run.state._check_level(); run._update_hud()
	check(run.state.level == 10 and run.state.luck_roulette and run.card_buttons.all(func(b: Button) -> bool: return b.text.contains("???") and not b.disabled),"roulette cards start face down and clickable")
	check(run.card_hint.text.contains("모두 공개"),"roulette asks to reveal all cards")
	run.card_age = 10.0; run._select_card(0); run._update_hud()
	check(run.state.cards.size() == 3 and not run.card_buttons[0].text.contains("???") and run.card_buttons[1].text.contains("???") and run.manual_reveals[0] == 10.0,"the first click only reveals that card")
	check(run.card_buttons[0].disabled and not run.card_buttons[1].disabled,"a revealed card waits; hidden cards stay clickable")
	run.card_age = 20.0; run._select_card(0)
	check(run.state.cards.size() == 3,"a revealed card cannot be picked while others are hidden")
	run._unhandled_input(key(KEY_2)); run.card_age = 20.5; run._unhandled_input(key(KEY_3)); run._update_hud()
	check(run.manual_reveals == [10.0,20.0,20.5] and run.card_hint.text.contains("공개 중"),"keys reveal the remaining cards")
	run.card_age = 21.84; run._select_card(1)
	check(run.state.cards.size() == 3,"pick refused until 1.35 s after the last reveal")
	run.card_age = 21.85; run._update_hud(); run._select_card(1)
	check(run.state.cards.is_empty() and not run.overlay.visible and not run.state.luck_roulette,"roulette pick works 1.35 s after the last reveal")
	# P2-04: a roulette with fewer than three cards and a reroll of a face-down card cannot lock the modal.
	run.state.level = 19; run.state.xp = run.state.next_xp
	var kept := 0
	for c: Dictionary in run.state.pool:
		if int(c.tier) >= 2 and int(c.tier) < 7 and int(run.state.owned.get(c.id,0)) < int(c.cap):
			kept += 1
			if kept > 2: run.state.owned[c.id] = int(c.cap)
	run.state._check_level(); run._update_hud()
	check(run.state.level == 20 and run.state.luck_roulette and run.state.cards.size() == 2 and run.manual_reveals.size() == 2 and run.card_buttons.size() == 2,"a roulette can offer two cards")
	run._unhandled_input(key(KEY_3))
	check(run.state.cards.size() == 2 and run.manual_reveals == [-1.0,-1.0],"the 3 key does nothing when only two cards are offered")
	run.card_age = 1.0; run._select_card(0); run._select_card(1); run.card_age = 2.34; run._select_card(0)
	check(run.state.cards.size() == 2,"two-card roulette still waits 1.35 s after the last reveal")
	run.card_age = 2.35; run._update_hud(); run._select_card(0)
	check(run.state.cards.is_empty() and not run.overlay.visible,"two-card roulette resolves")
	for c: Dictionary in run.state.pool:
		if int(c.tier) < 7 and String(c.id) != "power_0": run.state.owned.erase(c.id)
	run.state.card_rerolls = 1; run.state.level = 29; run.state.xp = run.state.next_xp; run.state._check_level()
	run.card_age = 4.0; run._select_card(0); run._update_hud()
	check(run.state.luck_roulette and run.manual_reveals[0] == 4.0,"roulette card 1 revealed before the reroll")
	run._card_gui_input(click,1); run._update_hud()
	check(run.state.card_rerolls == 0 and run.card_age == 0.0 and run.manual_reveals == [-1.0,-1.0,-1.0] and run.card_buttons.all(func(b: Button) -> bool: return b.text.contains("???") and not b.disabled),"rerolling a face-down roulette card turns every card face down again (source reroll branch)")
	for i in 3: run._select_card(i)
	run.card_age = 1.35; run._update_hud(); run._select_card(2)
	check(run.state.cards.is_empty() and not run.overlay.visible,"the rerolled roulette resolves after a new reveal")
	run.state.xp = 0
	# Chest draws keep their own select/confirm flow.
	run.state.level = 12
	run.state.chests.append({"pos":run.state.player,"tier":2,"source":"treasure"})
	run.state.tick(0,Vector2.ZERO,run.state.player,false); run._update_hud()
	check(run.state.chest_choices and run._cards_ready() and run.card_buttons.all(func(b: Button) -> bool: return not b.disabled),"chest cards can be selected at once")
	run._select_card(2)
	check(run.state.chest_selected == 2,"chest selection is not delayed by the level-up lock")
	run.state.chest_reveal_timer = Progression.CHEST_CONFIRM_TIME; run._confirm_chest_card()
	check(run.state.cards.is_empty() and not run.overlay.visible,"chest confirm closes the modal")
	# The real loop advances the clock.
	run.state.xp = run.state.next_xp; run.state._check_level()
	run._select_card(0)
	run.set_physics_process(true)
	var frames := 0
	while not run._cards_ready() and frames < 600:
		await physics_frame
		frames += 1
	run.set_physics_process(false)
	check(run._cards_ready() and frames >= 18 and frames <= 24,"the physics loop finishes a card's flip after about 0.32 s (%d frames)" % frames)
	run._select_card(0)
	check(run.state.cards.is_empty(),"pick accepted after the real-time reveal")
	run.queue_free(); await process_frame
	print("CARD_LOGIC_FIXES checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
