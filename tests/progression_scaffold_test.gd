extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Progression = preload("res://scripts/core/progression_flow.gd")
var failures := 0
var checks := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func verify() -> void:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,221)
	s.spawning = false
	var total := 0.0
	for i in 6:
		var value := float(i+1); total += value
		s.gems.append({"pos":Vector2(300+i*5,200),"value":value,"velocity":Vector2.ZERO,"attract":0.0})
	Progression.tick_merges(s,1.0)
	check(s.gems.is_empty() and s.gem_merges.size()==1,"six distant same-cell gems reserve into one merge")
	check(is_equal_approx(float(s.gem_merges[0].value),total),"merge preserves total XP")
	Progression.tick_merges(s,1.4)
	check(s.gem_merges.is_empty() and s.gems.size()==1 and is_equal_approx(float(s.gems[0].value),total),"merge completes as one collectible")
	s.gems.clear()
	for i in 6: s.gems.append({"pos":s.player+Vector2(i,0),"value":1.0,"velocity":Vector2.ZERO,"attract":0.0})
	s.gem_merge_timer=0
	Progression.tick_merges(s,0)
	check(s.gem_merges.is_empty() and s.gems.size()==6,"nearby collectible gems are never reserved")
	check(s.open_chest(0),"normal chest opens")
	check(s.select_chest_card(0) and not s.select_chest_card(1),"only first chest selection is accepted")
	var before := s.owned.duplicate()
	check(not s.confirm_chest_card() and s.owned==before,"early confirmation cannot apply card")
	s.tick(1.0,Vector2.ZERO,Vector2.ZERO,false)
	check(s.elapsed==0 and s.chest_reveal_timer==1.0,"reveal advances while combat clock stays frozen")
	s.tick(0.55,Vector2.ZERO,Vector2.ZERO,false)
	check(s.confirm_chest_card(),"confirmation applies selected card after 1.55 seconds")
	check(not s.confirm_chest_card() and s.cards.is_empty() and not s.chest_choices,"card cannot be confirmed twice")
	print("PROGRESSION_SCAFFOLD: ","PASS" if failures==0 else "FAIL"," (",checks," checks, ",failures," failures)")
	quit(0 if failures==0 else 1)
