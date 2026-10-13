extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
var failures := 0
var checks := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func verify() -> void:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,20261007)
	s.spawning = true
	s.max_hp = 1000000000.0
	s.hp = s.max_hp
	# Guaranteed merge and chest fixtures make the whole progression path observable.
	var seeded_xp := 0.0
	for i in 6:
		seeded_xp += i+1
		s.gems.append({"pos":Vector2(220+i*4,180),"value":i+1,"velocity":Vector2.ZERO,"attract":0.0})
	s.chests.append({"pos":s.player+Vector2(70,0),"tier":0})
	var saw_merge := false
	var saw_chest := false
	var saw_reveal := false
	var safety := 0
	while s.elapsed < 300 and safety < 23000 and not s.over:
		safety += 1
		if not s.cards.is_empty():
			if s.chest_choices:
				saw_chest = true
				if s.chest_selected < 0: s.select_chest_card(0)
				else:
					saw_reveal = saw_reveal or s.chest_reveal_timer > 0
					if s.Progression.chest_ready(s): s.confirm_chest_card()
			else: s.choose_card(0)
		s.invincible = 1
		var goal := Vector2(640,380)
		if not s.chests.is_empty(): goal = s.chests[0].pos
		elif not s.gems.is_empty(): goal = s.gems[0].pos
		s.tick(1.0/60,s.player.direction_to(goal) if s.player.distance_to(goal)>8 else Vector2.ZERO,goal)
		saw_merge = saw_merge or not s.gem_merges.is_empty()
	check(s.elapsed >= 300 and not s.over,"five-minute game clock completes")
	check(saw_merge and seeded_xp == 21,"XP merge path was observed")
	check(saw_chest and saw_reveal and s.chests_opened > 0,"chest select/reveal/confirm path was observed")
	check(s.level > 1 and not s.owned.is_empty() and s.orbs_collected > 0,"growth path applies cards and XP")
	check(s.kills > 0 and s.shots_fired > 0 and s.discovered.size() > 0,"combat and direct-kill codex path progresses")
	check(s.enemies.size()-s.minion_count() <= 20 and s.bullets.size() <= 180 and s.hostile.size() <= 240,"entity caps survive integrated run")
	s.invincible = 0; s.shield = 0; s.hp = 1
	# Generated cards/pickups can prevent death; isolate the finish-path fixture.
	s.phase_charges = 0
	s.stats.revive = 0
	s.hurt(99999)
	check(s.dying and not s.over,"fatal damage starts the death sequence")
	for frame in 20: s.advance_frame(0.25,Vector2.ZERO,s.player,false)
	check(s.over and s.cards.is_empty(),"fatal damage finishes and clears modal cards")
	var frozen := s.elapsed
	s.tick(10,Vector2.ZERO,Vector2.ZERO,false)
	check(s.elapsed == frozen,"finished run remains frozen")
	var fresh := State.new(); fresh.setup(root.get_node("App").source_catalog,20261007)
	check(fresh.hp==100 and fresh.elapsed==0 and fresh.owned.is_empty() and fresh.gem_merges.is_empty(),"new run has no leaked state")
	print("PHASE2_END_TO_END: ","PASS" if failures==0 else "FAIL"," (",checks," checks, ",failures," failures; time=",s.elapsed," kills=",s.kills," level=",s.level," chests=",s.chests_opened,")")
	quit(0 if failures==0 else 1)
