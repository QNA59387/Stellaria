extends SceneTree
## 스플리터's own perks (MASTER_PLAN_V2 P3-03; docs/ai/SHIP_PERKS_OLD4_SPEC_20261212.md): 연쇄 번개탄, 과충전, 레일건, 비상 방전.
## Headless.
const State = preload("res://scripts/core/run_state.gd")
const Splitter = preload("res://scripts/ships/splitter.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh(upgrade: String = "") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 11)
	s.apply_ship("splitter")
	s.start_upgrade = upgrade
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.stats["crit"] = -1.0
	s.player = Vector2(640, 560)
	return s
func step(s: RefCounted, seconds: float, firing: bool = true, mouse: Vector2 = Vector2(640, 300)) -> void:
	for f in int(round(seconds * 60.0)):
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, mouse, firing)
		if s.cards.size() > 0: s.cards.clear()
func rock(s: RefCounted, at: Vector2, hp: float = 1.0e7) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, 0)
	e.max_hp = hp; e.hp = hp; e.speed = 0.0; e.entered = true
	return e

func verify() -> void:
	var s := fresh()
	var pairs: Dictionary = s.Synergy.pairs_for("splitter")
	check((pairs[20] as Array).map(func(p: Dictionary) -> String: return String(p.id)) == ["perk_chain_bolt", "perk_overcharge"], "스플리터's tier 2: 연쇄 번개탄 / 과충전")
	check((pairs[30] as Array).map(func(p: Dictionary) -> String: return String(p.id)) == ["perk_railgun", "perk_discharge"], "and tier 3: 레일건 / 비상 방전")
	# --- 연쇄 번개탄 ---------------------------------------------------------------------------------------------------------
	s = fresh()
	s.stats["perk_chain_bolt"] = 1.0
	var struck := rock(s, Vector2(640, 300))
	var nearby := rock(s, Vector2(780, 300))
	var bullet := {"pos": Vector2(640, 300), "velocity": Vector2.UP * 500.0, "damage": 100.0, "radius": 4.0, "hit": {}, "pierce": 0, "age": 0.0, "crit": false, "drone": false}
	s.Effects.impact(s, bullet, struck)
	check(absf((nearby.max_hp - nearby.hp) - 70.0) < 0.5, "연쇄 번개탄: the first hit leaps to the next enemy for 70%% (%.1f)" % (nearby.max_hp - nearby.hp))
	nearby.hp = nearby.max_hp
	s.Effects.impact(s, bullet, struck)
	check(nearby.hp == nearby.max_hp, "once a bullet")
	var drone_shot := {"pos": Vector2(640, 300), "velocity": Vector2.UP * 500.0, "damage": 100.0, "radius": 4.0, "hit": {}, "pierce": 0, "age": 0.0, "crit": false, "drone": true}
	s.Effects.impact(s, drone_shot, struck)
	check(nearby.hp == nearby.max_hp, "drone shots do not leap")
	var marked_shot := {"pos": Vector2(640, 300), "velocity": Vector2.UP * 500.0, "damage": 100.0, "radius": 4.0, "hit": {}, "pierce": 0, "age": 0.0, "crit": false, "drone": false}
	s.Effects.impact(s, marked_shot, struck)
	check(Dictionary(marked_shot.hit).has(int(nearby.id)) and int(marked_shot.pierce) == 1, "the leap counts as the shot's hit on that enemy, and its pierce is given back")
	# Through the bullet loop: a piercing shot that leapt to the rock behind does not hit it again on the way.
	s = fresh()
	s.stats["perk_chain_bolt"] = 1.0
	s.stats["pierce"] = 1.0
	struck = rock(s, Vector2(640, 400))
	var behind := rock(s, Vector2(640, 250))
	var farther := rock(s, Vector2(640, 60))
	s.bullets.clear()
	s.fire_bullet(Vector2(640, 520), Vector2.UP, 100.0)
	var dealt: float = float(s.bullets[0].damage)
	step(s, 1.5, false)
	check(absf((behind.max_hp - behind.hp) - dealt * Splitter.LEAP_SHARE) < 0.5 and farther.hp < farther.max_hp, "a pierce-1 shot: the leap's 70%% on the rock behind, no second hit, and it flies on to the next (%.1f of %.1f)" % [behind.max_hp - behind.hp, dealt])
	var ally := rock(s, Vector2(500, 400))
	ally.hacked_left = 50.0
	var hidden := rock(s, Vector2(780, 400))
	hidden.untargetable = true
	var alone := rock(s, Vector2(640, 600))
	var leap_shot := {"pos": Vector2(640, 600), "velocity": Vector2.UP * 500.0, "damage": 100.0, "radius": 4.0, "hit": {}, "pierce": 0, "age": 0.0, "crit": false, "drone": false}
	struck.hp = struck.max_hp
	s.Effects.impact(s, leap_shot, alone)
	check(ally.hp == ally.max_hp and hidden.hp == hidden.max_hp and struck.hp < struck.max_hp, "it skips a hacked meteor and an untargetable one")
	# --- 과충전 ---------------------------------------------------------------------------------------------------------------
	var plain := fresh()
	var bursts_plain: Array = []
	for k in 4: bursts_plain.append(plain.ShipKits.extra_shots(plain))
	check(bursts_plain == [0, 0, 0, 3], "without it: 분열 every 4th pull")
	s = fresh()
	s.stats["perk_overcharge"] = 1.0
	var bursts: Array = []
	for k in 3: bursts.append(s.ShipKits.extra_shots(s))
	check(bursts == [0, 0, 3] and s.ship_module.charged, "과충전: every 3rd, and that pull is charged")
	var triple := fresh("su_splitter_triple")
	triple.stats["perk_overcharge"] = 1.0
	var triple_bursts: Array = []
	for k in 3: triple_bursts.append(triple.ShipKits.extra_shots(triple))
	check(triple_bursts[2] == 3, "삼중 분열 too: four a tap on its pull (+%d)" % int(triple_bursts[2]))
	var aimed := rock(s, Vector2(640, 250))
	s.target_id = int(aimed.id)
	s.ship_module.charged = true
	var charged_shot := {"pos": Vector2(600, 540), "velocity": Vector2(0.3, -1).normalized() * 300.0, "damage": 10.0, "radius": 4.0, "aim_id": int(aimed.id)}
	s.ship_module.shaped(charged_shot)
	check(is_equal_approx(float(charged_shot.damage), 13.0) and is_equal_approx(float(charged_shot.radius), 4.0 * Splitter.OVERCHARGE_SIZE), "a charged shot: 130%, 40% larger")
	check(Vector2(charged_shot.velocity).normalized().distance_to(Vector2(600, 540).direction_to(aimed.pos)) < 0.001, "and straight at the aim point")
	# The burst sound follows 과충전's cadence: every 3rd pull, both taps.
	s = fresh()
	s.stats["perk_overcharge"] = 1.0
	rock(s, Vector2(640, 250))
	var cues: Array = []
	var state := s
	s.event.connect(func(name: String) -> void:
		if name in ["shoot", "splitter_burst"]: cues.append([int(state.volleys), name]))
	step(s, 6.0)
	var bursts_ok := not cues.is_empty() and cues.any(func(c: Array) -> bool: return String(c[1]) == "splitter_burst")
	for c: Array in cues:
		if (int(c[0]) % 3 == 0) != (String(c[1]) == "splitter_burst"): bursts_ok = false
	check(bursts_ok, "splitter_burst on pulls 3, 6, 9 with 과충전 (%d cues)" % cues.size())
	# The overcharged pull leaves as a tight bundle: shots at most 6 px apart across the nose, no two from one muzzle.
	s = fresh()
	s.stats["perk_overcharge"] = 1.0
	var bundle_target := rock(s, Vector2(640, 150))
	s.target_id = int(bundle_target.id)
	s.volleys = 2
	s.bullets.clear()
	var taps: int = s.ShipKits.extra_shots(s)
	s._volley(bundle_target, 1.0, 1 + taps, true)
	var starts: Array = s.bullets.map(func(b: Dictionary) -> float: return Vector2(b.pos).x)
	starts.sort()
	var gaps_ok := starts.size() == 4
	for k in range(1, starts.size()):
		if absf(float(starts[k]) - float(starts[k - 1]) - 6.0) > 0.5: gaps_ok = false
	check(gaps_ok and s.bullets.all(func(b: Dictionary) -> bool: return String(b.style) == "splitter_charged"), "과충전's four shots leave 6 px apart and draw as charged shots (%s)" % str(starts))
	# --- 레일건 -----------------------------------------------------------------------------------------------------------------
	s = fresh()
	s.stats["perk_railgun"] = 1.0
	var line: Array = []
	for k in 15: line.append(rock(s, Vector2(640, 500 - 30 * k)))
	step(s, 1.0 / 60.0)
	var rails: Array = s.bullets.filter(func(b: Dictionary) -> bool: return bool(b.get("rail", false)))
	check(rails.size() == 1 and s.bullets.size() == 1, "레일건: one rail a tap, no shots (%d rails, %d bullets)" % [rails.size(), s.bullets.size()])
	var unit: float = s.attack_damage() * float(s.ShipKits.weapon("splitter").damage) * float(s.ShipKits.attack_factor(s))
	check(not rails.is_empty() and absf(float(rails[0].damage) - unit * Splitter.RAIL_SHARE) < 0.5, "140%% of the shot it replaces (%.1f)" % (float(rails[0].damage) if not rails.is_empty() else -1.0))
	step(s, 0.6, false)
	check(line.all(func(e: Dictionary) -> bool: return e.hp < e.max_hp), "it goes through everything")
	check(not s.card_compatible({"id": "pierce", "effect": "pierce"}), "no pierce cards with it")
	# --- 비상 방전 ---------------------------------------------------------------------------------------------------------------
	s = fresh()
	s.stats["perk_discharge"] = 1.0
	var close := rock(s, Vector2(660, 540))
	var near_far := rock(s, Vector2(640, 140)) # past the shove's reach, within the blast's
	near_far.velocity = Vector2(100, 0) # its own motion: kept for the stun's end
	var beyond := rock(s, Vector2(100, 60))
	var boss: Dictionary = s.spawn_enemy(Vector2(800, 300), 13)
	boss.max_hp = 1.0e8; boss.hp = 1.0e8
	s.hostile.append({"pos": Vector2(640, 400), "velocity": Vector2.ZERO, "damage": 1.0, "radius": 5.0, "source": 0, "age": 0.0, "owner": -1})
	s.BossMoves.begin(s, boss, s.BossFlow.BossPatterns.next(s.rng, boss, int(boss.phase))) # in its first telegraph
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0; s.shield_lock = 99.0
	s.hurt(1000.0)
	check(not s.dying and absf(s.hp - 50.0) < 0.5, "비상 방전: back at half health")
	step(s, 1.0 / 60.0, false)
	check(s.hostile.is_empty(), "the enemy shots near are gone")
	check(near_far.max_hp - near_far.hp >= s.attack_damage() * Splitter.DISCHARGE_DAMAGE * 0.99 and bool(near_far.get("stun_hold", false)), "enemies within 450 take 600% and are stunned")
	check(beyond.hp == beyond.max_hp, "not beyond 450")
	check(Vector2(close.pos).distance_to(s.player) >= Splitter.CLEAR_GAP + float(close.radius) - 1.0, "one right beside the ship is set apart first")
	check(float(boss.get("seal_until", -1.0)) > s.elapsed and not bool(boss.get("stun_hold", false)), "a boss is sealed, not stunned")
	check(int(boss.get("move", 0)) == 0, "and its telegraphed move is dropped, not fired")
	var close_from: float = Vector2(close.pos).distance_to(s.player)
	var held_at := Vector2(near_far.pos)
	near_far.speed = 200.0 # it would steer at the ship if it could
	step(s, 1.0, false)
	check(Vector2(close.pos).distance_to(s.player) > close_from + 20.0, "the revive's shove still carries the meteor beside it off (P1-04) (%.0f -> %.0f)" % [close_from, Vector2(close.pos).distance_to(s.player)])
	check(Vector2(near_far.pos).distance_to(held_at) < 0.5, "a stunned meteor does not steer at the ship")
	step(s, 0.9, false)
	check(Vector2(close.get("stun_slide", Vector2.ZERO)).length() < 60.0 and Vector2(close.velocity).length() < 1.0, "the throw is spent before the stun ends (%.0f px/s left)" % Vector2(close.get("stun_slide", Vector2.ZERO)).length())
	check(Vector2(near_far.velocity).is_equal_approx(Vector2(100, 0)) and Vector2(near_far.pos).distance_to(held_at) < 0.5, "its own motion waits for the stun's end (%s)" % [near_far.velocity])
	step(s, 0.3, false)
	check(not bool(near_far.get("stun_hold", false)), "and is free after 2 s")
	# A meteor stunned in the middle of a dash does not hit the ship along its old line when the invulnerability ends.
	s = fresh()
	s.stats["perk_discharge"] = 1.0
	var dasher := rock(s, s.player + Vector2(0, -150))
	dasher.dash = 0.5; dasher.swept_contact = true; dasher.previous_pos = s.player + Vector2(0, 150)
	dasher.velocity = Vector2(0, 1560) # charging at the ship: the shove does not cancel it, and the slide must not carry it in
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0; s.shield_lock = 99.0
	s.hurt(1000.0)
	step(s, 1.0 / 60.0, false)
	var dasher_from: float = Vector2(dasher.pos).distance_to(s.player)
	step(s, 1.8, false)
	check(not s.dying and s.hp >= 49.0, "a meteor held mid-dash does not hit the ship from its old line (%.1f health)" % s.hp)
	check(Vector2(dasher.pos).distance_to(s.player) >= dasher_from - 0.5, "nor slides in on its charge (%.0f -> %.0f)" % [dasher_from, Vector2(dasher.pos).distance_to(s.player)])
	# A 차원 추격자 within reach gives up its run.
	s = fresh()
	s.stats["perk_discharge"] = 1.0
	var chaser: Dictionary = s.spawn_enemy(s.player + Vector2(0, -300), 26)
	chaser.max_hp = 1.0e8; chaser.hp = 1.0e8; chaser.pos = s.player + Vector2(0, -300) # it arrives from outside the field
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0; s.shield_lock = 99.0
	s.hurt(1000.0)
	step(s, 1.0 / 60.0, false)
	check(String(chaser.get("rush_stage", "")) == "exit", "a 차원 추격자 gives up its run")
	print("SPLITTER_PERKS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
