extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func verify() -> void:
	for fps: int in [15,60,120]:
		var s := State.new()
		s.setup(root.get_node("App").source_catalog,8102026+fps)
		s.spawning = false; s.elapsed = 240
		s.max_hp = 1000000000; s.hp = s.max_hp
		s.stats = {"shield":0,"power":2,"shots":2,"pierce":2,"slow":0.3,"homing":1,"rate":1}
		var seen := {}
		var cursor := 0
		var bounded := true
		var finite := true
		var live_patterns := {}
		var start := s.elapsed
		var iterations := 0
		var card_count := 0
		# Seed the user-requested hit reservation explicitly: an evading bot may
		# never be hit naturally, which is not a gameplay failure.
		s.queue_temporal_summon(s.player+Vector2(90,0))
		while s.elapsed < start+120 and iterations < fps*180 and not s.over:
			iterations += 1
			if not s.cards.is_empty():
				if s.chest_choices:
					if s.chest_selected < 0: s.select_chest_card(0)
					elif s.Progression.chest_ready(s): s.confirm_chest_card()
				else: s.choose_card(0); card_count += 1
			if iterations % fps == 1:
				while s.has_spawn_slot():
					var kind: int = State.IMPLEMENTED_KINDS[cursor % State.IMPLEMENTED_KINDS.size()]
					cursor += 1
					var enemy := s.spawn_enemy(Vector2(160+(cursor%6)*185,130+(cursor%4)*120),kind)
					seen[kind] = true
					enemy.screen_time = 3.1
			var target := Vector2(640,400)+Vector2.from_angle((s.elapsed-start)*0.45)*Vector2(360,210)
			s.invincible = maxf(s.invincible,1.0) # rush bodies kill on touch now; the soak is about stability
			s.tick(1.0/fps,s.player.direction_to(target),target)
			bounded = bounded and s.enemies.size()-s.minion_count() <= 20 and s.bullets.size() <= 180 and s.hostile.size() <= 240 and s.trails.size() <= 220 and s.prism_waves.size() <= 216
			for enemy: Dictionary in s.enemies:
				finite = finite and is_finite(enemy.pos.x) and is_finite(enemy.pos.y) and is_finite(enemy.hp)
			# mine_zones was deliberately removed with the travelling void-mine blast field.
			for key: String in ["hostile","prism_waves","temporal_summons","waves","trails"]:
				if not s.get(key).is_empty(): live_patterns[key] = true
		check(not s.over and s.elapsed >= start+120,"%dfps two simulated minutes complete" % fps)
		check(seen.size() == State.IMPLEMENTED_KINDS.size(),"%dfps all %d implemented kinds injected across combined encounters" % [fps, State.IMPLEMENTED_KINDS.size()])
		check(bounded and finite,"%dfps caps and finite positions stay valid" % fps)
		check(s.kills > 0 and card_count > 0,"%dfps combat and growth continue" % fps)
		check(live_patterns.size() == 5,"%dfps every retained special hazard collection becomes active" % fps)
		s.cards.clear(); s.paused = true
		var snapshot := [s.elapsed,s.player,s.enemies.duplicate(true),s.hostile.duplicate(true),s.prism_waves.duplicate(true),s.temporal_summons.duplicate(true)]
		s.tick(1,Vector2.ONE,Vector2.ZERO)
		check(snapshot == [s.elapsed,s.player,s.enemies,s.hostile,s.prism_waves,s.temporal_summons],"%dfps pause freezes combined enemy state" % fps)
		print("MIXED_SOAK fps=%d seconds=%.2f kills=%d cards=%d kinds=%d hazards=%s" % [fps,s.elapsed-start,s.kills,card_count,seen.size(),str(live_patterns.keys())])
	print("MIXED_SOAK checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
