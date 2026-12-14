extends SceneTree
## P4-01 [DIFF-HARD-TRAITS, DIFF-HARD] (MASTER_PLAN_V2): on 어려움 and 불가능 every skill meteor gets one sharper rule (Difficulty.KIND_TRAITS,
## Claude 값 2026-12-12), 불가능 never softer than 어려움, 보통 exactly as before; and the 어려움 charge goes x1.25, not 1.15 x 1.25 (3-2 #43).
## Each kind is checked through the code that uses its trait. Headless.
const State = preload("res://scripts/core/run_state.gd")
const Difficulty = preload("res://scripts/core/difficulty.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")
const EnemyCombat = preload("res://scripts/combat/enemy_combat.gd")
## Which trait answers for which kind: every skill meteor must have one.
const TRAIT_OF := {4: "dash_chain", 5: "chain_warn", 6: "single_speed", 7: "rapid_lead", 8: "spread_extra", 9: "laser_time",
	10: "buff_period", 15: "lens_pull", 16: "mine_radius", 17: "prism_rings", 18: "pulse_extra", 19: "warp_extra", 20: "comet_turn",
	21: "hatch_extra", 22: "sniper_speed", 23: "plate_extra", 25: "wave_extra", 26: "rush_rest"}
## Traits where a smaller number is the harder one.
const SHRINK := ["chain_warn", "buff_period", "rush_rest", "rush_warn", "rapid_lead"]
const IDS := ["normal", "hard", "impossible"]
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh(id: String, seed: int = 31) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, seed)
	s.difficulty_id = id
	s.apply_ship("orion")
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.player = Vector2(900, 400); s.velocity = Vector2.ZERO
	s.enemies.clear(); s.hostile.clear()
	return s
func place(s: RefCounted, kind: int, at := Vector2(640, 360)) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, kind)
	e.pos = at; e.screen_time = 5.0
	return e
## Value for each id in IDS of `probe.call(id)`.
func per(probe: Callable) -> Array:
	var out := []
	for id: String in IDS: out.append(probe.call(id))
	return out
func near(a: float, b: float, eps := 0.01) -> bool: return absf(a - b) <= eps

func verify() -> void:
	table()
	dash()
	shooters()
	specials()
	print("DIFFICULTY_TRAITS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)

func table() -> void:
	var kinds: Array = Special.KINDS + EnemyCombat.KINDS
	for kind: int in kinds:
		check(TRAIT_OF.has(kind) and Difficulty.KIND_TRAITS_BASE.has(TRAIT_OF.get(kind, "")), "kind %d has a difficulty trait" % kind)
	for key: String in Difficulty.KIND_TRAITS_BASE.keys():
		var base: float = float(Difficulty.KIND_TRAITS_BASE[key])
		var hard: float = float(Difficulty.KIND_TRAITS.hard.get(key, NAN))
		var hell: float = float(Difficulty.KIND_TRAITS.impossible.get(key, NAN))
		check(not is_nan(hard) and not is_nan(hell), "%s is set for 어려움 and 불가능" % key)
		if key == "rapid_lead":
			check(base == 0.0 and hard > 0.0 and hell > 0.0 and hell <= hard, "rapid_lead: never on 보통, more often on 불가능 (%d / %d)" % [hard, hell])
		elif key in SHRINK:
			check(hard < base and hell <= hard, "%s: 어려움 below 보통, 불가능 not above 어려움 (%.2f / %.2f / %.2f)" % [key, base, hard, hell])
		else:
			check(hard > base and hell >= hard, "%s: 어려움 above 보통, 불가능 not below 어려움 (%.2f / %.2f / %.2f)" % [key, base, hard, hell])
	check(Difficulty.kind_value(null, "spread_extra") == 0 and Difficulty.kind_value(fresh("easy"), "plate_extra") == 0, "보통 values without a state, and 쉬움 is 보통")
	check(Difficulty.KIND_TRAITS.hard.spread_extra == 2, "산탄 +2 on 어려움 (the plan's number)")

func dash() -> void:
	# 3-2 #43: the charge speed is x dash_speed exactly (the movement speed no longer stacks on it), the length x dash_reach.
	var normal := place(fresh("normal"), 4)
	for id: String in ["hard", "impossible"]:
		var e := place(fresh(id), 4)
		# The same seed gives the same random speed; take it out anyway in case another roll came first.
		var roll: float = (float(normal.speed_factor) / 0.56) / (float(e.speed_factor) / 0.56 / float(Difficulty.of(id, "speed")))
		var speed_ratio: float = Special.dash_speed(e) / Special.dash_speed(normal) * roll
		var length_ratio: float = Special.dash_length(e) / Special.dash_length(normal) * roll
		check(near(speed_ratio, float(Difficulty.of(id, "dash_speed"))), "%s: a 돌진 charges x%.2f (%.3f)" % [id, Difficulty.of(id, "dash_speed"), speed_ratio])
		check(near(length_ratio, float(Difficulty.of(id, "dash_reach"))), "%s: and x%.2f as far (%.3f)" % [id, Difficulty.of(id, "dash_reach"), length_ratio])
	# 4 돌진: one / two more charges in a row, 0.3 s apart.
	var chain := per(func(id: String) -> Array:
		var s := fresh(id)
		var e := place(s, 4)
		e.warning = 0.0001; e.dash_left = 0; e.aim = s.player; e.attack = 0.5
		Special.step(s, e, 0.016)
		var started := [int(e.dash_left), float(e.dash) > 0.0]
		e.dash = 0.000001
		Special.step(s, e, 0.016)
		return started + [float(e.attack)])
	check(chain[0] == [0, true, 2.6], "보통: one charge, then 2.6 s (%s)" % [chain[0]])
	check(chain[1][0] == 1 and chain[1][1] and near(chain[1][2], 0.30), "어려움: a second charge 0.3 s later (%s)" % [chain[1]])
	check(chain[2][0] == 2 and chain[2][1] and near(chain[2][2], 0.30), "불가능: two more (%s)" % [chain[2]])
	# 5 연속 돌진: the stop between charges.
	var gap := per(func(id: String) -> float:
		var s := fresh(id)
		var e := place(s, 5)
		e.dash = 0.000001; e.velocity = Vector2(100, 0)
		Special.step(s, e, 0.016)
		return float(e.attack))
	check(near(gap[0], 0.45) and near(gap[1], 0.45 * 0.85) and near(gap[2], 0.45 * 0.75), "연속 돌진 stops 0.45 / 0.38 / 0.34 s (%s)" % [gap])

func shooters() -> void:
	# 8 산탄: 5 / 7 / 9 pellets on the same spacing.
	var pellets := per(func(id: String) -> int:
		var s := fresh(id)
		var e := place(s, 8)
		EnemyCombat.fire(s, e)
		return s.hostile.size())
	check(pellets == [5, 7, 9], "산탄 pellets 5 / 7 / 9 (%s)" % [pellets])
	# 6 단발: the shot is faster.
	var single := per(func(id: String) -> float:
		var s := fresh(id)
		var e := place(s, 6)
		EnemyCombat.fire(s, e)
		return Vector2(s.hostile[0].velocity).length())
	check(near(single[1] / single[0], 1.25) and near(single[2] / single[0], 1.4), "단발 shot x1.25 / x1.4 (%.2f / %.2f)" % [single[1] / single[0], single[2] / single[0]])
	# 7 연사 on 어려움: shots one and two at the ship, the third where it is heading (보통: always at the ship).
	var leads := per(func(id: String) -> Array:
		var s := fresh(id)
		var e := place(s, 7)
		s.velocity = Vector2(0, 220)
		var off := []
		for i in 3:
			s.hostile.clear()
			EnemyCombat.fire(s, e)
			var bullet: Dictionary = s.hostile[0]
			var straight: float = Vector2(bullet.pos).angle_to_point(s.player)
			off.append(absf(angle_difference(Vector2(bullet.velocity).angle(), straight)) > 0.02)
		return off)
	check(leads[0] == [false, false, false], "보통 연사 aims at the ship (%s)" % [leads[0]])
	check(leads[1] == [false, false, true], "어려움 연사 leads every third shot (%s)" % [leads[1]])
	check(leads[2][1] and leads[2][2], "불가능 연사 leads (%s)" % [leads[2]])
	# 22 저격: faster shot.
	var sniper := per(func(id: String) -> float:
		var s := fresh(id)
		var e := place(s, 22)
		e.aim = s.player
		Special.fire_sniper(s, e)
		return Vector2(s.hostile[0].velocity).length())
	check(near(sniper[1] / sniper[0], 1.25) and near(sniper[2] / sniper[0], 1.4), "저격 shot x1.25 / x1.4 (%.2f / %.2f)" % [sniper[1] / sniper[0], sniper[2] / sniper[0]])
	# 18 성운 포격 and 19 차원 이동: more shots, still an even ring.
	var pulse := per(func(id: String) -> Array:
		var s := fresh(id)
		Special.fire_pulse_volley(s, place(s, 18))
		var step := absf(angle_difference(Vector2(s.hostile[0].velocity).angle(), Vector2(s.hostile[1].velocity).angle()))
		return [s.hostile.size(), step])
	check(pulse[0][0] == 24 and pulse[1][0] == 32 and pulse[2][0] == 36, "성운 포격 ring 24 / 32 / 36 (%s)" % [pulse])
	check(near(pulse[1][1], TAU / 32.0, 0.001) and near(pulse[2][1], TAU / 36.0, 0.001), "and the ring stays even")
	var warp := per(func(id: String) -> int:
		var s := fresh(id)
		Special.fire_temporal_volley(s, place(s, 19))
		return s.hostile.size())
	check(warp == [10, 14, 16], "차원 이동 volley 10 / 14 / 16 (%s)" % [warp])

func specials() -> void:
	# 9 레이저: longer and wider; a ship just outside the 보통 beam is hit on 어려움.
	var beam := per(func(id: String) -> Array:
		var s := fresh(id)
		var e := place(s, 9, Vector2(400, 300))
		s.player = Vector2(700, 300 + s.hit_radius() + 7.0 * 1.1)
		s.invincible = 0.0; s.shield = 0.0
		e.aim = Vector2(1000, 300); e.warning = 0.0001; e.laser = 0.0
		var before: float = s.hp
		Special.step(s, e, 0.016)
		return [float(e.get("laser_full", 0.0)), s.hp < before])
	check(near(beam[0][0], 0.9) and near(beam[1][0], 0.9 * 1.25) and near(beam[2][0], 0.9 * 1.4), "레이저 lasts 0.9 / 1.13 / 1.26 s (%s)" % [beam])
	check(not beam[0][1] and beam[1][1] and beam[2][1], "and its edge reaches 20%% / 35%% further (%s)" % [beam])
	# 10 증폭: charges sooner.
	var buff := per(func(id: String) -> float:
		var s := fresh(id)
		var e := place(s, 10)
		return Special.buff_period(e) if near(float(e.buff_timer), Special.buff_period(e)) else -1.0)
	check(near(buff[0], 3.0) and near(buff[1], 2.4) and near(buff[2], 1.95), "증폭 charges in 3 / 2.4 / 1.95 s (%s)" % [buff])
	# 15 블랙홀: a stronger pull on the ship.
	var pull := per(func(id: String) -> float:
		var s := fresh(id)
		var e := place(s, 15)
		s.player = Vector2(e.pos) + Vector2(150, 0); s.player_knock = Vector2.ZERO
		Special.step_support(s, 0.016)
		return Vector2(s.player_knock).length())
	check(pull[0] > 0.0 and near(pull[1] / pull[0], 1.3) and near(pull[2] / pull[0], 1.5), "블랙홀 pull x1.3 / x1.5 (%s)" % [pull])
	# 16 지뢰: a larger blast, infected ones too.
	var mine := per(func(id: String) -> Array:
		var s := fresh(id)
		var e := place(s, 16)
		var plain := Special.mine_blast_radius(e)
		e.infected = true
		return [plain, Special.mine_blast_radius(e)])
	check(near(mine[0][0], 80.0) and near(mine[1][0], 100.0) and near(mine[2][0], 112.0) and near(mine[1][1], 187.5), "지뢰 blast 80 / 100 / 112 (infected 150 / 187.5) (%s)" % [mine])
	# 17 프리즘: builds up to 4 / 5 rings (3 on 보통); infected keeps its five.
	var prism := per(func(id: String) -> int:
		var s := fresh(id)
		var e := place(s, 17)
		s.prism_waves.clear(); e.prism_casts = 10
		Special.emit_prism(s, e)
		return s.prism_waves.size())
	check(prism == [18, 24, 30], "프리즘 rings 3 / 4 / 5 (edges %s)" % [prism])
	# 20 혜성: turns sharper.
	var comet := per(func(id: String) -> float:
		var s := fresh(id)
		var e := place(s, 20)
		e.velocity = Vector2.ZERO
		Special.step(s, e, 0.1)
		return Vector2(e.velocity).length() / (float(e.speed) * 0.7))
	for i in 3:
		var turn: float = 0.85 * [1.0, 1.3, 1.5][i]
		check(near(comet[i], 1.0 - exp(-turn * 0.1), 0.002), "%s 혜성 turns at %.3f (%.4f)" % [IDS[i], turn, comet[i]])
	# 21 소환: carries 5 / 6 / 7 and drops the sixth on 어려움.
	var hatch := per(func(id: String) -> Array:
		var s := fresh(id)
		var e := place(s, 21)
		e.hatch_count = 5; e.attack = 0.0
		var before: int = s.enemies.size()
		Special.step(s, e, 0.016)
		return [Special.hatch_total(e), s.enemies.size() > before])
	check(hatch[0] == [5, false] and hatch[1] == [6, true] and hatch[2] == [7, true], "소환 carries 5 / 6 / 7 (%s)" % [hatch])
	# 23 방패: 3 / 4 / 5 plates that never overlap, each still a working plate.
	var plates := per(func(id: String) -> Array:
		var s := fresh(id)
		var e := place(s, 23)
		var count: int = e.satellites.size()
		var spaced := true
		var solid := true
		for index in count:
			var a3 := Special.satellite_position(e, index)
			var b3 := Special.satellite_position(e, (index + 1) % count)
			var a := Vector2(a3.x, a3.y) - Vector2(e.pos)
			var b := Vector2(b3.x, b3.y) - Vector2(e.pos)
			if absf(a.angle_to(b)) + 0.0001 < Special.shield_arc(e): spaced = false
			if not Special.in_plate(e, index, Vector2(a3.x, a3.y), 0.0): solid = false
		return [count, rad_to_deg(Special.shield_arc(e)), spaced, solid])
	check(plates[0][0] == 3 and near(plates[0][1], 100.0), "보통 방패: three 100-degree plates (%s)" % [plates[0]])
	check(plates[1][0] == 4 and plates[2][0] == 5, "어려움 / 불가능: 4 / 5 plates (%s / %s)" % [plates[1], plates[2]])
	for row: Array in plates: check(row[2] and row[3], "the plates never overlap and each blocks (%s)" % [row])
	var sick := place(fresh("impossible"), 23)
	sick.infected = true; Special.apply_infected(sick)
	check(sick.satellites.size() == 9 and near(rad_to_deg(Special.shield_arc(sick)), 100.0), "the infected shield keeps its nine plates")
	# 25 충격파: one / two more rings 0.7 s apart.
	var waves := per(func(id: String) -> int:
		var s := fresh(id)
		var e := place(s, 25)
		e.speed = 0.0; e.warning = 0.0001; e.attack = 4.0
		s.waves.clear()
		Special.step(s, e, 0.016)
		for i in 32: Special.step(s, e, 0.05)
		return s.waves.size())
	check(waves == [1, 2, 3], "충격파 rings 1 / 2 / 3 (%s)" % [waves])
	# 26 차원 추격자: a shorter rest between rushes.
	var rest := per(func(id: String) -> float:
		var s := fresh(id)
		var e := place(s, 26)
		e.rush_stage = "dash"; e.rush_entry = Vector2.ZERO; e.dash = 1.0
		e.pos = Vector2(1280.0 + float(e.radius) + 45.0, 360.0); e.velocity = Vector2(4200, 0)
		Special.step_rush(s, e, 0.016)
		return float(e.rush_timer) if String(e.rush_stage) == "chase" else -1.0)
	check(near(rest[0], 2.0) and near(rest[1], 1.6) and near(rest[2], 1.1), "차원 추격자 rests 2 / 1.6 / 1.1 s (%s)" % [rest])
	# 26 차원 추격자: shorter (but fair, >= 0.75s) warning duration on 어려움 / 불가능.
	var warn := per(func(id: String) -> float:
		var s := fresh(id)
		var e := place(s, 26)
		e.rush_stage = "approach"; e.rush_entry = Vector2(0.0, 360.0); e.pos = Vector2(0.0, 360.0)
		Special.step_rush(s, e, 0.016)
		return float(e.warning) if String(e.rush_stage) == "warning" else -1.0)
	check(near(warn[0], 1.35) and near(warn[1], 1.35 * 0.78) and near(warn[2], 1.35 * 0.65) and warn[2] >= 0.75, "차원 추격자 warn 1.35 / 1.05 / 0.88 s (%s)" % [warn])
