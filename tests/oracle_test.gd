extends SceneTree
## 오라클 (2026-12-12, docs/ai/MOBILE_PLAN.md + MASTER_PLAN_V2): leading star shots, the slowing zone, 탄막 역류, 운명의 족쇄,
## 선견, 예언의 별 and the four perks. Headless.
const State = preload("res://scripts/core/run_state.gd")
const Oracle = preload("res://scripts/ships/oracle.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh(upgrade: String = "") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 11)
	s.apply_ship("oracle")
	s.start_upgrade = upgrade
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.stats["crit"] = -1.0
	s.player = Vector2(640, 560)
	return s
func step(s: RefCounted, seconds: float, firing: bool = true, mouse: Vector2 = Vector2(640, 300), movement: Vector2 = Vector2.ZERO) -> void:
	for f in int(round(seconds * 60.0)):
		s.advance_frame(1.0 / 60.0, movement, mouse, firing)
		if s.cards.size() > 0: s.cards.clear()
func rock(s: RefCounted, at: Vector2, hp: float = 1.0e7) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, 0)
	e.max_hp = hp; e.hp = hp; e.speed = 0.0; e.entered = true
	return e
func enemy_shot(s: RefCounted, at: Vector2, velocity: Vector2, owner: int = -1, damage: float = 1.0) -> Dictionary:
	var shot := {"pos": at, "velocity": velocity, "damage": damage, "radius": 5.0, "source": 0, "age": 0.0, "owner": owner}
	s.hostile.append(shot)
	return shot
func main_hit(s: RefCounted, enemy: Dictionary, crit: bool = false) -> void:
	s.Effects.impact(s, {"pos": Vector2(enemy.pos), "velocity": Vector2.UP * 500.0, "damage": 1.0, "radius": 4.0, "hit": {}, "pierce": 0, "age": 0.0, "crit": crit, "drone": false}, enemy)

func verify() -> void:
	# --- the gun: star shots that lead their target ------------------------------------------------------------------------
	var s := fresh()
	var m: RefCounted = s.ship_module
	check(m != null and not m.own_gun(), "오라클 fires RunState's gun")
	var still := rock(s, Vector2(640, 300))
	step(s, 0.2)
	check(s.bullets.any(func(b: Dictionary) -> bool: return String(b.get("style", "")) == "oracle"), "star shots")
	var mover := rock(s, Vector2(900, 300))
	mover.previous_pos = Vector2(900, 300) - Vector2(150, 0) / 60.0 # moving right at 150 px/s
	m._dt = 1.0 / 60.0
	var from := Vector2(640, 560)
	var speed := 518.0
	var meet: Vector2 = m.lead(from, speed, mover)
	var t := from.distance_to(meet) / speed
	check(absf(meet.y - 300.0) < 0.01 and absf(meet.x - (900.0 + 150.0 * t)) < 0.5, "it aims where the target will be (%.1f, %.1f)" % [meet.x, meet.y])
	s.target_id = int(mover.id)
	var shot := {"pos": from, "velocity": from.direction_to(mover.pos) * speed}
	m.shaped(shot)
	check(Vector2(shot.velocity).normalized().distance_to(from.direction_to(meet)) < 0.001 and absf(Vector2(shot.velocity).length() - speed) < 0.01, "and each shot is turned there")
	# --- 예지 영역: shots inside 150 at half speed ------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	var near_shot := enemy_shot(s, Vector2(640, 460), Vector2(300, 0))
	var far_shot := enemy_shot(s, Vector2(640, 200), Vector2(300, 0))
	s.Effects.hostile_step(s, 0.1)
	check(absf(Vector2(near_shot.pos).x - 655.0) < 0.5, "a shot inside the zone flies at half speed (%.1f)" % Vector2(near_shot.pos).x)
	check(absf(Vector2(far_shot.pos).x - 670.0) < 0.5, "outside at full speed (%.1f)" % Vector2(far_shot.pos).x)
	# --- 탄막 역류 ----------------------------------------------------------------------------------------------------------------
	s = fresh("su_oracle_backflow")
	m = s.ship_module
	var shooter := rock(s, Vector2(400, 200))
	var caught_a := enemy_shot(s, Vector2(700, 520), Vector2.ZERO, int(shooter.id))
	var caught_b := enemy_shot(s, Vector2(580, 500), Vector2.ZERO, int(shooter.id))
	var free_shot := enemy_shot(s, Vector2(640, 150), Vector2.ZERO, int(shooter.id))
	s.shield = 5.0; s.shield_lock = 0.0; s.invincible = 0.0
	s.hurt(10.0)
	check(m.held.size() == 2 and not s.hostile.has(caught_a) and not s.hostile.has(caught_b) and s.hostile.has(free_shot), "탄막 역류: the shield breaks, the shots in the zone stop")
	step(s, Oracle.HOLD + 0.05, false)
	var back: Array = s.bullets.filter(func(b: Dictionary) -> bool: return String(b.get("style", "")) == "oracle_return")
	check(back.size() == 2 and back.all(func(b: Dictionary) -> bool: return int(b.get("home_id", 0)) == int(shooter.id)), "and fly back at their shooter")
	# --- 운명의 족쇄 ---------------------------------------------------------------------------------------------------------------
	s = fresh("su_oracle_fate")
	m = s.ship_module
	var bound := rock(s, Vector2(640, 250))
	var between := rock(s, Vector2(640, 420))
	for k in 2: main_hit(s, bound)
	check(not bool(bound.get("fate_bound", false)), "two hits: nothing yet")
	main_hit(s, bound)
	check(bool(bound.get("fate_bound", false)) and is_equal_approx(s.Freeze.time_scale(s, bound), 0.25), "the third hit binds it: 75% slower")
	bound.hp = bound.max_hp; between.hp = between.max_hp
	step(s, Oracle.FATE_WAIT + 0.6, false)
	check(not bool(bound.get("fate_bound", false)) and is_equal_approx(s.Freeze.time_scale(s, bound), 1.0), "its star lands and frees it")
	check(absf((bound.max_hp - bound.hp) - s.attack_damage() * Oracle.FATE_DAMAGE) < 1.0, "the star hits its target for 150%")
	check(absf((between.max_hp - between.hp) - s.attack_damage() * Oracle.FATE_PASS) < 1.0, "and passes through the enemy on its way (60%%: %.1f)" % (between.max_hp - between.hp))
	var doomed := rock(s, Vector2(500, 250))
	for k in 3: main_hit(s, doomed)
	check(bool(doomed.get("fate_bound", false)), "bound again")
	doomed.hp = 0.0
	step(s, 0.1, false)
	step(s, Oracle.FATE_WAIT + 2.0, false)
	check(m.fates.is_empty(), "a star whose target died flies to the spot and on, off the field")
	var boss: Dictionary = s.spawn_enemy(Vector2(640, 200), 13)
	boss.max_hp = 1.0e7; boss.hp = 1.0e7
	for k in 3: main_hit(s, boss)
	check(bool(boss.get("fate_bound", false)) and is_equal_approx(s.Freeze.time_scale(s, boss), 1.0), "a boss is not slowed (its star still comes)")
	# --- 선견 ------------------------------------------------------------------------------------------------------------------
	s = fresh("su_oracle_sight")
	m = s.ship_module
	var aimed := rock(s, Vector2(640, 300))
	rock(s, Vector2(760, 280))
	rock(s, Vector2(520, 280))
	main_hit(s, aimed, true)
	check(m.sight_ready, "선견: a crit readies it")
	s.fire_timer = 0.0
	step(s, 1.0 / 60.0)
	var sight: Array = s.bullets.filter(func(b: Dictionary) -> bool: return bool(b.get("sight", false)))
	check(sight.size() == 3 and sight.all(func(b: Dictionary) -> bool: return int(b.pierce) >= 99), "the next attack is three piercing shots (%d)" % sight.size())
	var plain_damage: float = s.attack_damage() * 1.15 * (1.0 + 0.35 * s.stat("plasma"))
	check(sight.all(func(b: Dictionary) -> bool: return absf(float(b.damage) - plain_damage * Oracle.SIGHT_SHARE) < 0.01), "at 80%")
	var headings: Array = sight.map(func(b: Dictionary) -> float: return snappedf(Vector2(b.velocity).angle(), 0.01))
	check(headings[0] != headings[1] and headings[1] != headings[2] and headings[0] != headings[2], "at three different spots")
	check(not m.sight_ready, "once")
	# --- 예언의 별 ------------------------------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	var rocks: Array = []
	for k in 6: rocks.append(rock(s, Vector2(240 + 150 * k, 200), 1000.0 * float(k + 1)))
	s.ult_charge = s.Ultimates.MAX
	check(s.try_ultimate() and m.marks.size() == 5, "예언의 별: five marks")
	check(not m.marks.any(func(mark: Dictionary) -> bool: return int(mark.id) == int(rocks[0].id)), "on the five with the most health")
	s.max_hp = 100.0; s.hp = 100.0; s.shield = 0.0; s.invincible = 0.0
	var marked_shot := enemy_shot(s, Vector2(640, 545), Vector2(0, 300), int(rocks[5].id), 30.0)
	step(s, 0.2, false)
	check(s.hp >= 99.99, "a marked enemy's shot misses the ship")
	var before: Array = rocks.map(func(e: Dictionary) -> float: return float(e.hp))
	step(s, Oracle.MARK_TIME, false)
	check(absf((float(before[5]) - float(rocks[5].hp)) - s.attack_damage() * (Oracle.INSIDE_DAMAGE + Oracle.EDGE_DAMAGE)) < 1.0 or rocks[5].hp <= 0.0, "1.5 s later each corner takes 800% + 700%")
	check(rocks[0].hp == float(before[0]), "the unmarked one off the lines is spared")
	# 예언의 별 (2026-12-13 user): the five marks make a pentagon; inside takes 800%, on a line 700% more.
	s = fresh()
	m = s.ship_module
	var middle := Vector2(640, 280)
	var corner_rocks: Array = []
	for k in 5: corner_rocks.append(rock(s, middle + Vector2.from_angle(deg_to_rad(-90.0 + 72.0 * k)) * 200.0, 1.0e6))
	var inner := rock(s, middle, 1.0e5)
	var on_edge := rock(s, (Vector2(corner_rocks[0].pos) + Vector2(corner_rocks[1].pos)) * 0.5, 1.0e5)
	var outside := rock(s, Vector2(200, 280), 1.0e5)
	s.ult_charge = s.Ultimates.MAX
	check(s.try_ultimate() and m.marks.size() == 5 and m.pentagon.size() == 5, "five marks joined into a pentagon")
	check(not m.marks.any(func(mark: Dictionary) -> bool: return int(mark.id) in [int(inner.id), int(on_edge.id), int(outside.id)]), "the corners are the five with the most health")
	step(s, Oracle.MARK_TIME + 0.05, false)
	var attack: float = s.attack_damage()
	check(absf((inner.max_hp - inner.hp) - attack * Oracle.INSIDE_DAMAGE) < 1.0, "an enemy inside takes 800%% (%.1f)" % (inner.max_hp - inner.hp))
	check(absf((on_edge.max_hp - on_edge.hp) - attack * (Oracle.INSIDE_DAMAGE + Oracle.EDGE_DAMAGE)) < 1.0, "an enemy on a line takes 700%% more (%.1f)" % (on_edge.max_hp - on_edge.hp))
	check(corner_rocks.all(func(e: Dictionary) -> bool: return absf((e.max_hp - e.hp) - attack * (Oracle.INSIDE_DAMAGE + Oracle.EDGE_DAMAGE)) < 1.0), "each corner takes 1500% as before")
	check(outside.hp == outside.max_hp, "an enemy outside is spared")
	check(m.marks.is_empty() and m.flash_time > 0.0, "it lands once and flashes")
	# Two marks left: the line between them.
	s = fresh()
	m = s.ship_module
	var left_end := rock(s, Vector2(440, 260), 1.0e6)
	var right_end := rock(s, Vector2(840, 260), 1.0e6)
	var on_line := rock(s, Vector2(640, 262), 1.0e5)
	var off_line := rock(s, Vector2(640, 380), 1.0e5)
	var doomed_marks: Array = []
	for k in 3: doomed_marks.append(rock(s, Vector2(300 + 300 * k, 120), 1.0e6))
	s.ult_charge = s.Ultimates.MAX
	check(s.try_ultimate() and m.marks.size() == 5, "fixture: 예언의 별 on five")
	for e: Dictionary in doomed_marks: e.hp = 0.0 # three corners die before it lands
	var hit_before: float = on_line.hp
	step(s, Oracle.MARK_TIME + 0.05, false)
	check(on_line.hp < hit_before and off_line.hp == off_line.max_hp and left_end.hp < left_end.max_hp, "with fewer than three corners only the line between them strikes")
	# A hacked enemy inside fights for the ship and is spared.
	s = fresh()
	m = s.ship_module
	for k in 5: rock(s, middle + Vector2.from_angle(deg_to_rad(-90.0 + 72.0 * k)) * 200.0, 1.0e6)
	var ally := rock(s, middle, 1.0e5)
	s.ult_charge = s.Ultimates.MAX
	s.try_ultimate()
	ally.hacked_left = 5
	step(s, Oracle.MARK_TIME + 0.05, false)
	check(ally.hp == ally.max_hp, "a hacked enemy inside is spared")
	# --- perks ----------------------------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	s.stats["perk_oracle_dodge"] = 1.0
	s.max_hp = 100.0; s.hp = 20.0; s.shield = 0.0; s.invincible = 0.0
	s.shield_lock = 99.0 # no shield coming back (any shield at all takes a whole hit, so nothing would be lethal)
	enemy_shot(s, Vector2(640, 545), Vector2(0, 300), -1, 500.0)
	step(s, 0.2, false)
	check(s.hp >= 19.99 and not s.dying, "예지 회피: a killing shot passes through (health %.1f)" % s.hp)
	s.invincible = 0.0
	enemy_shot(s, Vector2(640, 545), Vector2(0, 300), -1, 500.0)
	step(s, 0.2, false)
	check(s.dying, "once every 60 s")
	s = fresh()
	m = s.ship_module
	s.stats["perk_oracle_guide"] = 1.0
	check(is_equal_approx(m.damage_factor({}, {"pos": Vector2(640, 560)}), 1.5) and is_equal_approx(m.damage_factor({}, {"pos": Vector2(640, 410)}), 1.1) and is_equal_approx(m.damage_factor({}, {"pos": Vector2(640, 300)}), 1.0), "별의 인도: +50% next to the ship, +10% at the edge, nothing outside")
	s.stats["perk_oracle_fate"] = 1.0
	check(is_equal_approx(m.zone_radius(), 300.0) and is_equal_approx(m.shot_zone().y, 0.25), "운명 개변: r 300, shots 75% slower")
	s = fresh()
	m = s.ship_module
	s.stats["perk_oracle_vision"] = 1.0
	step(s, 1.0, false)
	var then := Vector2(s.player)
	step(s, 3.0, false, Vector2(640, 300), Vector2(1, 0))
	check(s.player.distance_to(then) > 100.0, "fixture: the ship flew away")
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0
	s.hurt(1000.0)
	check(not s.dying and s.player.distance_to(then) < 40.0, "미래 시야: a fatal hit turns time back 3 s (%.0f px from where it was)" % s.player.distance_to(then))
	check(absf(s.hp - 50.0) < 0.5, "at half health")
	s.hp = 5.0; s.invincible = 0.0
	s.hurt(1000.0)
	check(s.dying, "once a run")
	# --- review fixes (2026-12-12) ----------------------------------------------------------------------------------------
	s = fresh("su_oracle_fate")
	m = s.ship_module
	var jumper := rock(s, Vector2(640, 250))
	for k in 3: main_hit(s, jumper)
	step(s, Oracle.FATE_WAIT + 0.15, false)
	jumper.pos = Vector2(760, 400) # leaps beside the star (시공 도약, a shove)
	jumper.hp = jumper.max_hp
	step(s, Oracle.FATE_FLIGHT + 0.5, false)
	check(m.fates.is_empty() and not bool(jumper.get("fate_bound", false)) and is_equal_approx(s.Freeze.time_scale(s, jumper), 1.0), "a target that leaps beside the star is still struck and freed")
	check(absf((jumper.max_hp - jumper.hp) - s.attack_damage() * Oracle.FATE_DAMAGE) < 1.0, "with its 150%")
	var dies_close := rock(s, Vector2(640, 250))
	for k in 3: main_hit(s, dies_close)
	step(s, Oracle.FATE_WAIT + 0.3, false)
	dies_close.pos = Vector2(720, 330)
	dies_close.hp = 0.0
	step(s, 3.0, false)
	check(m.fates.is_empty(), "a star whose target dies right beside it does not circle the spot")
	s = fresh()
	m = s.ship_module
	s.stats["perk_oracle_dodge"] = 1.0
	s.max_hp = 100.0; s.hp = 20.0; s.shield = 0.0; s.shield_lock = 99.0; s.invincible = 0.0
	s.phase_charges = 1
	enemy_shot(s, Vector2(640, 545), Vector2(0, 300), -1, 500.0)
	step(s, 0.2, false)
	check(s.phase_charges == 0 and float(m.dodge_ready_at) == 0.0 and not s.dying, "a 무적 charge takes the hit: 예지 회피 is not spent")
	check(not s.would_kill(1000.0) and s.would_kill(1000.0) == false, "would_kill: invulnerable after the charge")
	s.invincible = 0.0
	s.shield = 10.0; s.shield_lock = 0.0
	check(not s.would_kill(1000.0) and s.would_kill(1000.0, true), "a shield takes any ordinary hit, not a lethal one")
	s = fresh("su_oracle_backflow")
	m = s.ship_module
	for k in 40: enemy_shot(s, Vector2(560 + 4 * k, 470), Vector2.ZERO)
	s.shield = 5.0; s.shield_lock = 0.0; s.invincible = 0.0
	s.hurt(10.0)
	check(m.held.size() == Oracle.RETURN_MAX, "탄막 역류 sends back at most %d at once (%d)" % [Oracle.RETURN_MAX, m.held.size()])
	s = fresh()
	m = s.ship_module
	var marked := rock(s, Vector2(640, 200))
	m.marks = [{"id": int(marked.id), "time": 0.2}]
	var through := {"owner": int(marked.id)}
	check(m.shot_misses(through), "a marked enemy's shot passes")
	m.marks = []
	s.elapsed += Oracle.PASS_TIME + 0.1
	check(not m.shot_misses(through), "and can hit again once it has flown clear and the mark is gone")
	s = fresh("su_oracle_sight")
	m = s.ship_module
	s.stats["shots"] = 2.0
	var a := rock(s, Vector2(640, 300))
	rock(s, Vector2(780, 280))
	rock(s, Vector2(500, 280))
	main_hit(s, a, true)
	s.fire_timer = 0.0
	step(s, 1.0 / 60.0)
	sight = s.bullets.filter(func(b: Dictionary) -> bool: return bool(b.get("sight", false)))
	var spots_hit := {}
	for b: Dictionary in sight: spots_hit[int(b.get("aim_id", 0))] = true
	check(sight.size() == 5 and spots_hit.size() == 3, "with 발사 수 the volley covers the three spots (%d shots, %d spots)" % [sight.size(), spots_hit.size()])
	print("ORACLE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
