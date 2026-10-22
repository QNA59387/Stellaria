extends SceneTree
## P3-03: protected temporal contacts and lifecycle boundaries, without cap-policy assumptions.
const State = preload("res://scripts/core/run_state.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("verify")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,303)
	s.spawning = false
	s.shield = 0
	s.stats.shield = 0
	return s

func contacts(s: RefCounted, count: int) -> void:
	for i in count:
		s.hostile.append({"pos":s.player,"velocity":Vector2.ZERO,"damage":10.0,
			"radius":7.0,"source":19,"age":0.0,"temporal":true,
			"retarget_at":1.0,"target_locked":false,"turn_left":0.0,"target_pos":Vector2.ZERO})

func verify() -> void:
	for protection: String in ["shield","phase","invincible"]:
		var s = fresh()
		match protection:
			"shield": s.shield = 50; s.stats.shield = 50
			"phase": s.phase_charges = 1
			"invincible": s.invincible = 1
		contacts(s,5)
		Effects.hostile_step(s,0)
		check(s.temporal_summons.size() == 5,"%s contacts each reserve despite prevented HP damage" % protection)
		check(s.hp == s.max_hp and s.hostile.is_empty(),"%s blocks HP damage and all five contacts consume shots" % protection)
		if protection == "shield": check(is_equal_approx(s.shield, 50.0 - 10.0 * Effects.HOSTILE_SCALE) and is_equal_approx(s.shield_absorbed, 10.0 * Effects.HOSTILE_SCALE),"only first shield contact damages shield (meteor shots x1.4 since 2026-10-22)")
		if protection == "phase": check(s.phase_charges == 0 and s.phase_blocks == 1,"only first phase contact consumes one charge")
		if protection == "invincible": check(s.hits_taken == 0,"invincibility prevents counted damage, not contact summons")

	for fps: int in [15,60,120]:
		var s = fresh()
		var summoned: Array[Vector2] = []
		s.effect.connect(func(kind: String, at: Vector2, _to: Vector2, _radius: float) -> void:
			if kind == "temporal_summon": summoned.append(at))
		contacts(s,5)
		# No direct Effects call: the ordinary frame loop must process all five contacts.
		s.advance_frame(1.0/fps,Vector2.ZERO,s.player,false)
		check(s.temporal_summons.size() == 5,"%dfps frame loop preserves five reservations" % fps)
		var before: Array = s.temporal_summons.duplicate(true)
		var time_before: float = s.elapsed
		s.paused = true
		s.advance_frame(1,Vector2.ONE,Vector2.ZERO)
		check(s.temporal_summons == before and s.elapsed == time_before,"%dfps pause freezes reservations and world" % fps)
		s.paused = false
		s.cards.append(s.pool[0])
		s.advance_frame(1,Vector2.ONE,Vector2.ZERO)
		check(s.temporal_summons == before and s.elapsed == time_before,"%dfps modal freezes reservations and world" % fps)
		s.cards.clear()
		for i in fps:
			s.advance_frame(1.0/fps,Vector2.ZERO,s.player,false)
		# A meteor materializes at the player and may die on contact in that same
		# frame. Count actual summon emissions, not the surviving enemy list.
		check(s.temporal_summons.is_empty() and summoned.size() == 5,"%dfps resume matures all five reservations once" % fps)

	var dying = fresh()
	dying.start_death()
	contacts(dying,5)
	Effects.hostile_step(dying,0)
	check(dying.temporal_summons.is_empty() and dying.hostile.size() == 5,"wreck is not a new temporal contact target")
	for i in 27: dying.advance_frame(0.1,Vector2.ONE,Vector2.ZERO)
	check(dying.over and dying.temporal_summons.is_empty(),"death finishes without delayed draws or new summons")
	var terminal: Array = [dying.elapsed,dying.enemies.duplicate(true),dying.hostile.duplicate(true)]
	dying.advance_frame(1,Vector2.ONE,Vector2.ZERO)
	check(terminal == [dying.elapsed,dying.enemies,dying.hostile],"settled result freezes world")

	for kind: int in [13,14]:
		var s = fresh()
		contacts(s,5)
		Effects.hostile_step(s,0)
		var boss: Dictionary = s.BossFlow.begin(s,kind)
		check(not boss.is_empty() and s.temporal_summons.is_empty(),"boss %d entrance cancels ordinary pending summons" % kind)
		s.queue_temporal_summon(s.player)
		check(s.temporal_summons.is_empty(),"boss %d rejects new ordinary temporal reservations" % kind)
		for i in 70: s.advance_frame(1.0/60,Vector2.ZERO,s.player,false)
		check(s.enemies.size() == 1 and s.enemies[0].kind == kind,"boss %d intro has no leaked temporal summon" % kind)

	print("COMBAT_GATE checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
