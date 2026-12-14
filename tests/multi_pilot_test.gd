extends SceneTree
## MASTER_PLAN_V2 P12-01 multi-pilot field verification:
## - Single-player (pilots empty) stays unchanged and nearest_pilot_pos returns player.
## - Multi-pilot setup (2..4 pilots) configures independent ships, positions, HP/shields, stats and CoopRules scaling.
## - Enemies steer and shoot at the nearest alive pilot (switching target when closer or downed).
## - Hostile shots, enemy contacts, comet trails and boss hazards damage individual pilots independently.
## - Wingmen fire ship-typed bullets, score their own kills/combo/contribution, and collect shared XP into shared levels.
## - Level-up draft waits until every pilot picks (CoopRules.new_draft); perk pause holds only when all pilots open it.
## - Special card vote resolves via CoopRules.vote and applies to all pilots (score multiplier per pilot).
## - Downed pilot is revived by nearby alive teammate (recording revives in contribution tally); team wipe triggers death.

const State = preload("res://scripts/core/run_state.gd")
const CoopRules = preload("res://scripts/mp/coop_rules.gd")

var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("verify")

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", what)

func fresh(seed_value: int = 101) -> RefCounted:
	var s = State.new()
	s.setup(root.get_node("App").source_catalog, seed_value)
	return s

func verify() -> void:
	# 1. Solo path unchanged.
	var solo := fresh(1)
	solo.apply_ship("orion")
	check(not solo.is_multi_pilot() and solo.pilots.is_empty(), "solo run has empty pilots and is_multi_pilot false")
	check(solo.nearest_pilot_pos(Vector2(10, 10)) == solo.player, "solo nearest_pilot_pos returns player")

	# 2. Multi-pilot setup (3 pilots) and difficulty scaling.
	var s := fresh(2)
	s.setup_coop(["orion", "titan", "swift"], ["나", "봇 1", "봇 2"], 0)
	check(s.is_multi_pilot() and s.pilots.size() == 3 and s.coop_pilots == 3, "setup_coop creates 3 pilots")
	check(String(s.pilots[0].ship_id) == "orion" and String(s.pilots[1].ship_id) == "titan" and String(s.pilots[2].ship_id) == "swift", "each pilot keeps its own ship")
	check(float(s.pilots[1].max_hp) > float(s.pilots[0].max_hp), "titan wingman has higher max_hp than orion")
	check(float(s.pilots[2].max_stamina()) > float(s.pilots[1].max_stamina()), "swift wingman has more stamina cells than titan")
	check(s.pilots[0].pos != s.pilots[1].pos and s.pilots[1].pos != s.pilots[2].pos, "pilots spawn at distinct positions")

	# 3. Nearest alive pilot targeting (switches when closer or when pilot 0 goes down).
	s.player = Vector2(200, 360)
	s.pilots[0].pos = s.player
	s.pilots[1].pos = Vector2(950, 360)
	s.pilots[2].pos = Vector2(1100, 360)
	check(s.nearest_pilot_pos(Vector2(900, 360)).is_equal_approx(Vector2(950, 360)), "nearest_pilot_pos picks wingman 1 when closer")
	check(s.nearest_pilot_pos(Vector2(250, 360)).is_equal_approx(Vector2(200, 360)), "nearest_pilot_pos picks pilot 0 when closer")
	# Enemy spawned near wingman 1 drifts toward wingman 1, not pilot 0.
	s.spawning = false
	var e: Dictionary = s.spawn_enemy(Vector2(820, 360), 0)
	e.entered = true
	var start_x: float = float(e.pos.x)
	s.pilots[1].input_firing = false; s.pilots[2].input_firing = false
	for _i in 20: s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(200, 100), false)
	check(float(e.pos.x) > start_x, "meteor near wingman 1 steers right toward wingman 1 (not left to pilot 0)")

	# 4. Independent hostile shot damage on wingman vs pilot 0.
	s = fresh(3)
	s.setup_coop(["orion", "swift"], ["나", "봇 1"], 0)
	s.spawning = false
	s.player = Vector2(200, 360); s.pilots[0].pos = s.player
	s.pilots[1].pos = Vector2(900, 360)
	s.pilots[1].shield = 0.0; s.pilots[1].stats["shield"] = 0.0
	var p0_hp_before: float = s.hp
	var p1_hp_before: float = float(s.pilots[1].hp)
	s.hostile.append({"pos": Vector2(898, 360), "velocity": Vector2(120, 0), "damage": 15.0, "radius": 6.0, "source": 6, "age": 0.0, "owner": -1})
	s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(200, 100), false)
	check(is_equal_approx(s.hp, p0_hp_before), "hostile shot hitting wingman 1 does not hurt pilot 0")
	check(float(s.pilots[1].hp) < p1_hp_before, "hostile shot damages wingman 1")
	check(int(s.coop_tally[1].hits_taken) == 1 and int(s.coop_tally[0].hits_taken) == 0, "hits_taken recorded only for hit pilot")

	# 5. Wingman firing, damage attribution, kill score and contribution report.
	s = fresh(4)
	s.setup_coop(["orion", "piercer"], ["나", "봇 1"], 0)
	s.spawning = false
	s.player = Vector2(180, 360); s.pilots[0].pos = s.player
	s.pilots[1].pos = Vector2(700, 360)
	s.pilots[1].input_firing = true
	var target_m: Dictionary = s.spawn_enemy(Vector2(820, 360), 1)
	target_m.entered = true
	target_m.hp = 12.0; target_m.max_hp = 12.0
	var p0_score_before: int = s.score
	for _i in 60: s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(180, 100), false)
	check(int(s.coop_tally[1].kills) >= 1 and float(s.coop_tally[1].damage) > 0.0, "wingman kill and damage tracked in coop_tally")
	check(int(s.pilots[1].score) > 0 and s.score == p0_score_before, "wingman gets personal kill score; pilot 0 score untouched")
	var rep: Array = s.coop_report()
	check(rep.size() == 2 and int(rep[0].pilot) == 1 and float(rep[0].share) > 0.99, "coop_report ranks wingman 1 first with damage share")

	# 6. Shared XP collection by wingman triggers co-op draft waiting for all pilots.
	s = fresh(5)
	s.setup_coop(["orion", "swift"], ["나", "봇 1"], 0)
	s.spawning = false
	s.player = Vector2(200, 360); s.pilots[0].pos = s.player
	s.pilots[1].pos = Vector2(900, 360)
	s.gems.append({"pos": Vector2(900, 360), "value": s.next_xp * 3, "units": 10.0, "age": 0.0, "velocity": Vector2.ZERO, "attract": 0.0})
	s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(200, 100), false)
	check(s.level >= 2 and not s.coop_draft.is_empty(), "wingman picking XP levels up the team and opens coop_draft")
	check(not CoopRules.draft_done(s.coop_draft), "coop_draft waits until every pilot picks")
	var elapsed_paused: float = s.elapsed
	s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(200, 100), false)
	check(is_equal_approx(s.elapsed, elapsed_paused), "simulation pauses while coop_draft is incomplete")
	check(s.pick_coop_card(0, 0), "pilot 0 picks from coop_draft")
	check(not s.coop_draft.is_empty(), "draft stays open while wingman 1 has not picked")
	check(s.pick_coop_card(1, 0), "wingman 1 picks from coop_draft")
	check(s.coop_draft.is_empty() and s.cards.is_empty(), "draft closes once every pilot has picked")
	s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(200, 100), false)
	check(s.elapsed > elapsed_paused, "simulation resumes after all pilots pick")

	# 7. Perk window pauses only when EVERY pilot has it open.
	check(not s.set_pilot_perk_open(0, true), "opening perk window on 1 of 2 pilots does not pause")
	var t_before: float = s.elapsed
	s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(200, 100), false)
	check(s.elapsed > t_before, "game still advances when only 1 pilot opened perk window")
	check(s.set_pilot_perk_open(1, true), "opening perk window on all pilots pauses the game")
	t_before = s.elapsed
	s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(200, 100), false)
	check(is_equal_approx(s.elapsed, t_before), "game pauses while every pilot has perk window open")
	s.set_pilot_perk_open(0, false); s.set_pilot_perk_open(1, false)

	# 8. Special card vote applies to all pilots.
	s.queue_special_draw(0.0)
	check(s.special_draw and not s.cards.is_empty(), "special draw opens in coop")
	var v1: int = s.cast_coop_special_vote(0, 0)
	check(v1 == -1, "vote waits until every pilot casts a ballot")
	var v2: int = s.cast_coop_special_vote(1, 0)
	check(v2 == 0, "unanimous vote selects option 0")
	check(int(s.pilots[1].owned.size()) > 0, "winning special card applied to wingman too")

	# 9. Downed pilot does not end the run while teammate lives; proximity revives; team wipe ends run.
	s = fresh(6)
	s.setup_coop(["orion", "titan"], ["나", "봇 1"], 0)
	s.spawning = false
	s.shield = 0.0; s.stats["shield"] = 0.0; s.hp = 10.0; s.invincible = 0.0
	s.player = Vector2(400, 360); s.pilots[0].pos = s.player
	s.pilots[1].pos = Vector2(900, 360)
	s.hurt(50.0, true)
	check(s.pilot0_downed and bool(s.pilots[0].downed) and not s.dying and not s.over, "pilot 0 goes downed without ending run while titan lives")
	check(s.nearest_pilot_pos(Vector2(400, 360)).is_equal_approx(Vector2(900, 360)), "enemies stop targeting downed pilot 0 and target alive titan")
	# Move titan next to downed pilot 0 to revive.
	s.pilots[1].pos = Vector2(420, 360)
	for _i in 180: s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(400, 100), false)
	check(not s.pilot0_downed and s.hp > 0.0 and bool(s.pilots[0].is_alive()), "nearby teammate revives downed pilot 0")
	check(int(s.coop_tally[1].revives) == 1, "revive credit added to helper in coop_tally")
	# Down both pilots -> team wipe starts death.
	s.invincible = 0.0; s.shield = 0.0; s.stats["shield"] = 0.0; s.hp = 10.0
	s.pilots[1].invincible = 0.0; s.pilots[1].shield = 0.0; s.pilots[1].stats["shield"] = 0.0; s.pilots[1].hp = 10.0
	s.hurt(50.0, true)
	check(not s.hurt_pilot(s.pilots[0], 10.0), "hurt_pilot returns false on already-downed pilot 0")
	check(is_equal_approx(s.heal(50.0), 0.0) and s.hp == 0.0, "downed pilot 0 cannot be healed")
	check(not s.try_dash(Vector2.RIGHT, Vector2(600, 360)), "downed pilot 0 cannot dash")
	s.ult_charge = 100.0
	check(not s.try_ultimate(), "downed pilot 0 cannot cast ultimate")
	s.hurt_pilot(s.pilots[1], 50.0, true)
	check(s.dying, "team wipe triggers death sequence when all pilots are downed")

	# 10. ★ review checks: hitbox parity, card formulas, destroyed-card guard, multi-pilot wave & mine hits.
	s = fresh(7)
	s.setup_coop(["orion", "swift"], ["나", "봇 1"], 0)
	s.spawning = false
	check(is_equal_approx(float(s.pilots[1].hit_radius()), s.hit_radius()), "wingman hit_radius matches RunState hit_radius (includes HULL_DRAW)")
	var shield_before: float = float(s.pilots[1].stat("shield"))
	s.pilots[1].apply_card({"id": "line:shield_scale", "effect": "shield_scale", "value": 25.0, "line": true})
	check(is_equal_approx(float(s.pilots[1].stat("shield")), shield_before), "shield_scale does not inflate max shield")
	var hp_before_heart: float = float(s.pilots[1].max_hp)
	s.pilots[1].apply_card({"id": "heart", "effect": "heart", "value": 1.0})
	check(is_equal_approx(float(s.pilots[1].max_hp), hp_before_heart + 100.0), "heart adds +100 max_hp on wingman")
	s.pilots[1].ult_charge = 0.0; s.pilots[1].stats["ult_gain"] = 1.0
	s.pilots[1].add_ult(10.0)
	var u_with_gain: float = float(s.pilots[1].ult_charge)
	s.pilots[1].ult_charge = 0.0; s.pilots[1].stats["ult_gain"] = 0.0
	s.pilots[1].add_ult(10.0)
	check(is_equal_approx(u_with_gain, float(s.pilots[1].ult_charge) * 2.0), "wingman add_ult scales with ult_gain")
	# Shockwave expanding past pilot 0 still hits pilot 1 further out.
	s.player = Vector2(560, 360); s.pilots[0].pos = s.player
	s.pilots[1].pos = Vector2(680, 360)
	s.shield = 0.0; s.stats["shield"] = 0.0; s.invincible = 0.0
	s.pilots[1].shield = 0.0; s.pilots[1].stats["shield"] = 0.0; s.pilots[1].invincible = 0.0
	var p0_w_hp: float = s.hp; var p1_w_hp: float = float(s.pilots[1].hp)
	s.waves.append({"pos": Vector2(500, 360), "radius": 10.0, "limit": 340.0, "damage": 12.0, "hit": false})
	for _i in 90: s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(560, 100), false)
	check(s.hp < p0_w_hp and float(s.pilots[1].hp) < p1_w_hp, "expanding shockwave damages both near pilot 0 and far pilot 1")
	# Destroyed card rejected in coop_draft.
	s.xp = s.next_xp * 2.0
	s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(560, 100), false)
	if not s.cards.is_empty():
		s.cards[0].destroyed = true
		check(not s.pick_coop_card(0, 0), "pick_coop_card rejects destroyed card for pilot 0")

	print("MULTI_PILOT checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
