extends SceneTree
## 피어서's own perks (MASTER_PLAN_V2 P3-05; docs/ai/SHIP_PERKS_OLD4_SPEC_20261212.md): 다중 반사, 흡혈 창, 차원 창, 생명 착취.
## Headless.
const State = preload("res://scripts/core/run_state.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")
const Piercer = preload("res://scripts/ships/piercer.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh(upgrade: String = "") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 5)
	s.apply_ship("piercer")
	if upgrade != "": s.start_upgrade = upgrade
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.player = Vector2(640, 600); s.hp = 1e6; s.max_hp = 1e6
	s.stats["crit"] = -1.0
	return s
func rock(s: RefCounted, at: Vector2, hp: float = 1.0e7, radius: float = 15.0, kind: int = 0) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, kind)
	e.max_hp = hp; e.hp = hp; e.speed = 0.0; e.entered = true; e.pos = at
	if radius > 0.0: e.radius = radius
	return e
func lost(e: Dictionary) -> float:
	return float(e.max_hp) - float(e.hp)
func near(a: float, b: float, share: float = 0.01) -> bool:
	return absf(a - b) <= absf(b) * share + 0.01
func ids(list: Array) -> Array:
	return list.map(func(p: Dictionary) -> String: return String(p.id))

## One lance fired from `from` along `dir`, run until it is gone or `frames` pass: [walls, lance, pieces seen, lance alive at the end].
func fly(s: RefCounted, from: Vector2 = Vector2(640, 360), dir: Vector2 = Vector2.RIGHT, frames: int = 900) -> Dictionary:
	s.bullets.clear()
	s.fire_bullet(from, dir, 10.0)
	var lance: Dictionary = s.bullets[0]
	var seen := {"flips": 0, "pieces": 0, "alive": true, "lance": lance, "damage_after_last_flip": 0.0, "drawn_as_piece": false}
	var last_vx: float = lance.velocity.x
	for f in frames:
		s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(640, 0), false)
		if not s.bullets.has(lance):
			seen.alive = false
			break
		if signf(lance.velocity.x) != signf(last_vx):
			seen.flips = int(seen.flips) + 1
			seen.damage_after_last_flip = float(lance.damage)
		last_vx = lance.velocity.x
		if bool(lance.get("split", false)): seen.drawn_as_piece = true
		var pieces := 0
		for b: Dictionary in s.bullets:
			if b != lance and bool(b.get("split", false)): pieces += 1
		seen.pieces = maxi(int(seen.pieces), pieces)
	return seen

func verify() -> void:
	var s := fresh()
	var pairs: Dictionary = Synergy.pairs_for("piercer")
	check(ids(pairs[20]) == ["perk_multi_bounce", "perk_vampire_lance"], "피어서's tier 2: 다중 반사 / 흡혈 창")
	check(ids(pairs[30]) == ["perk_rift_lance", "perk_life_siphon"], "and tier 3: 차원 창 / 생명 착취")
	check(ids(pairs[10]) == ["perk_dash", "perk_parry"], "tier 1 shared")
	check(ids(Synergy.pairs_for("orion")[20])[0] == "perk_boomerang" and not ids(Synergy.pairs_for("swift")[20]).has("perk_multi_bounce"), "오리온 and 스위프트 unchanged")
	for id: String in ["perk_multi_bounce", "perk_vampire_lance", "perk_rift_lance", "perk_life_siphon"]:
		check(Synergy.all_perks().filter(func(p: Dictionary) -> bool: return String(p.id) == id).size() == 1, "all_perks lists %s once" % id)
	check(s.ship_module != null and s.ship_module.get_script() == Piercer, "피어서 has its module")
	verify_bounce()
	verify_vamp()
	verify_rift()
	verify_siphon()
	print("PIERCER_PERKS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)

# --- 다중 반사 --------------------------------------------------------------------------------------------------------------------
func verify_bounce() -> void:
	var plain := fresh()
	plain.fire_bullet(Vector2(640, 360), Vector2.UP, 10.0)
	var s := fresh()
	s.stats["perk_multi_bounce"] = 1.0
	s.fire_bullet(Vector2(640, 360), Vector2.UP, 10.0)
	s.fire_bullet(Vector2(640, 360), Vector2.UP, 10.0, 0, true)
	check(int(plain.bullets[0].bounce_left) == 1 and int(s.bullets[0].bounce_left) == 2 and int(s.bullets[1].bounce_left) == 0, "다중 반사: two wall bounces (one without; a drone shot none)")
	check(near(float(s.bullets[0].launch_damage), float(s.bullets[0].damage)), "the lance keeps its launch damage")
	var r := fly(s)
	var lance: Dictionary = r.lance
	check(int(r.flips) == 2 and near(float(r.damage_after_last_flip), float(lance.launch_damage) * 2.25) and not bool(r.alive), "two bounces: x1.5 then x2.25, then it leaves the field (%s, %.2f)" % [r.flips, float(r.damage_after_last_flip)])
	r = fly(plain)
	check(int(r.flips) == 1, "without the perk one bounce (%d)" % int(r.flips))
	# 굴절 분열: two pieces at the first wall, the lance lives on and bounces once more (only then +50%).
	s = fresh("su_piercer_refract")
	s.stats["perk_multi_bounce"] = 1.0
	r = fly(s)
	check(int(r.pieces) == 2 and int(r.flips) == 2 and not bool(r.drawn_as_piece) and near(float(r.damage_after_last_flip), float(r.lance.launch_damage) * 1.5), "굴절 분열 + 다중 반사: two pieces at the first wall, the lance bounces again for x1.5 (%s)" % str([r.pieces, r.flips, r.damage_after_last_flip]))
	# 무한 관통: the bounce's x1.5 stays (it used to be wiped on the next hit).
	s = fresh("su_piercer_infinite")
	var a := rock(s, Vector2(300, 360))
	var b := rock(s, Vector2(420, 360))
	s.bullets.clear()
	s.fire_bullet(Vector2(40, 360), Vector2.LEFT, 10.0)
	var shot: Dictionary = s.bullets[0]
	var launch: float = float(shot.launch_damage)
	for f in 240:
		s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(640, 0), false)
		if lost(b) > 0.0: break
	check(near(lost(a), launch * 1.5) and near(lost(b), launch * 1.5 * 1.3), "무한 관통 after a bounce: %.2f then %.2f (%.2f, %.2f)" % [lost(a), lost(b), launch * 1.5, launch * 1.95])
	# A big target in line with the wall: the perk about doubles the damage.
	var totals: Array = []
	for perk in [false, true]:
		s = fresh()
		if perk: s.stats["perk_multi_bounce"] = 1.0
		var big := rock(s, Vector2(640, 250), 1.0e9, 70.0)
		for f in 600: s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 250), true)
		totals.append(lost(big))
	check(float(totals[1]) >= 1.8 * float(totals[0]), "a big target between ship and wall: x%.2f with the perk (%.0f -> %.0f)" % [float(totals[1]) / maxf(1.0, float(totals[0])), totals[0], totals[1]])
	# The final boss's wide field: the second bounce still comes.
	s = fresh()
	s.stats["perk_multi_bounce"] = 1.0
	s.field = State.WIDE_FIELD
	r = fly(s, Vector2(640, 360), Vector2.RIGHT, 1200)
	check(int(r.flips) == 2, "wide field: two bounces along the long axis (%d)" % int(r.flips))
	# 차원 창 + 다중 반사: three stretches.
	s = fresh()
	s.stats["perk_rift_lance"] = 1.0
	s.stats["perk_multi_bounce"] = 1.0
	Synergy.fire_beam(s, Vector2(640, 360), Vector2(1, -0.5).normalized(), 100.0)
	check(s.beams.size() == 3 and near(float(s.beams[2].damage), 130.0 * 2.25), "차원 창 + 다중 반사: three stretches, the last x2.25 (%d)" % s.beams.size())
	# A shot with bounces left lives 2 s more per bounce.
	s = fresh()
	s.stats["perk_multi_bounce"] = 1.0
	s.fire_bullet(Vector2(640, 360), Vector2.UP, 10.0)
	var slow: Dictionary = s.bullets[0]
	slow.velocity = Vector2.ZERO; slow.accel = 0.0; slow.age = 7.0
	s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(640, 0), false)
	var kept: bool = s.bullets.has(slow)
	slow.bounce_left = 0
	s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(640, 0), false)
	check(kept and not s.bullets.has(slow), "a lance with two bounces left lives past 6 s, one without is gone")
	# The bounce flash.
	s = fresh()
	s.stats["perk_multi_bounce"] = 1.0
	s.bullets.clear()
	s.fire_bullet(Vector2(1200, 360), Vector2.RIGHT, 10.0)
	var flashed := false
	for f in 60:
		s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(640, 0), false)
		if s.ship_module._fx.any(func(item: Array) -> bool: return String(item[0]) == "lance_bounce"): flashed = true; break
	check(flashed, "a wall bounce leaves a flash")

# --- 흡혈 창 ------------------------------------------------------------------------------------------------------------------
func lance(s: RefCounted) -> Dictionary:
	s.bullets.clear()
	s.fire_bullet(Vector2(640, 500), Vector2.UP, 10.0)
	var shot: Dictionary = s.bullets[0]
	s.bullets.clear()
	return shot
func verify_vamp() -> void:
	var s := fresh()
	s.stats["perk_vampire_lance"] = 1.0
	s.max_hp = 100.0; s.hp = 50.0
	var a := rock(s, Vector2(640, 300))
	var b := rock(s, Vector2(640, 260))
	s.Effects.impact(s, lance(s), a)
	check(near(s.hp, 51.0), "흡혈 창: one hit heals 1 (%.2f)" % s.hp)
	var through := lance(s)
	s.Effects.impact(s, through, a)
	s.Effects.impact(s, through, b)
	check(near(s.hp, 53.0), "a lance through two rocks: 2 more (%.2f)" % s.hp)
	check(bool(lance(s).get("vamp", false)), "its lances carry the crimson core")
	# Full health: the shield takes it, not while it is broken.
	s = fresh()
	s.stats["perk_vampire_lance"] = 1.0
	s.max_hp = 100.0; s.hp = 100.0; s.shield = 10.0; s.shield_lock = 0.0
	a = rock(s, Vector2(640, 300))
	s.Effects.impact(s, lance(s), a)
	check(near(s.shield, 11.0) and near(s.hp, 100.0), "full health: the shield +1 (%.2f)" % s.shield)
	s.shield_lock = 2.0
	s.Effects.impact(s, lance(s), a)
	check(near(s.shield, 11.0), "a broken shield waits out its lock")
	s.shield_lock = 0.0; s.shield = s.stat("shield")
	s.Effects.impact(s, lance(s), a)
	check(near(s.shield, s.stat("shield")), "never past the shield's size")
	# The bucket: six a second.
	s = fresh()
	s.stats["perk_vampire_lance"] = 1.0
	s.max_hp = 100.0; s.hp = 10.0
	a = rock(s, Vector2(640, 300))
	for k in 20: s.Effects.impact(s, lance(s), a)
	check(near(s.hp, 16.0), "20 hits in one tick heal 6 (%.2f)" % s.hp)
	for f in 61: s.ship_module.step(1.0 / 60.0)
	for k in 20: s.Effects.impact(s, lance(s), a)
	check(near(s.hp, 22.0), "a second later 6 more (%.2f)" % s.hp)
	# What does not heal.
	s = fresh()
	s.stats["perk_vampire_lance"] = 1.0
	s.max_hp = 100.0; s.hp = 10.0
	a = rock(s, Vector2(640, 300))
	var fragment := lance(s); fragment.src = "rebound"
	s.Effects.impact(s, fragment, a)
	var drone := lance(s); drone.drone = true
	s.Effects.impact(s, drone, a)
	var ally := rock(s, Vector2(500, 300))
	ally.hacked_left = 50.0
	s.ship_module.lance_hit(ally)
	s.ship_module.lance_hit({"id": -3, "pos": Vector2(600, 200)})
	check(near(s.hp, 10.0), "no heal from a rebound fragment, a drone shot, a hacked meteor or a boss core (%.2f)" % s.hp)
	# 굴절 분열's pieces heal.
	s = fresh("su_piercer_refract")
	s.stats["perk_vampire_lance"] = 1.0
	s.max_hp = 100.0; s.hp = 10.0
	a = rock(s, Vector2(640, 300))
	Synergy.refract_pieces(s, lance(s), Vector2(640, 0), Vector2.DOWN * 600.0)
	s.Effects.impact(s, s.bullets[0], a)
	check(near(s.hp, 11.0), "a 굴절 분열 piece heals 1 (%.2f)" % s.hp)
	# 차원 창: every beam hit and the rift's late hit; past the twelfth too.
	s = fresh()
	s.stats["perk_vampire_lance"] = 1.0
	s.stats["perk_rift_lance"] = 1.0
	s.max_hp = 100.0; s.hp = 10.0
	var diagonal := Vector2(1, -1).normalized()
	line(s, Vector2(100, 700), diagonal, 3)
	var late := rock(s, Vector2(1200, 650))
	Synergy.fire_beam(s, Vector2(100, 700), diagonal, 10.0)
	check(near(s.hp, 13.0), "a rift lance through three rocks heals 3 (%.2f)" % s.hp)
	for f in 30: Synergy.step_perks(s, 1.0 / 60.0)
	late.pos = Vector2(100, 700) + diagonal * 450.0
	Synergy.step_perks(s, 1.0 / 60.0)
	check(near(s.hp, 14.0) and lost(late) > 0.0, "a rock moving onto the rift half a second later heals 1 more (%.2f)" % s.hp)
	s = fresh()
	s.stats["perk_vampire_lance"] = 1.0
	s.stats["perk_rift_lance"] = 1.0
	s.max_hp = 100.0; s.hp = 10.0
	for k in 14: rock(s, Vector2(100 + 80 * k, 360))
	s.ship_module.vamp_bucket = 99.0
	Synergy.fire_beam(s, Vector2(40, 360), Vector2.RIGHT, 10.0)
	check(s.hp >= 10.0 + 14.0, "past the twelfth rock the beam still heals (%.2f)" % s.hp)
	# Without the perk nothing heals.
	s = fresh()
	s.max_hp = 100.0; s.hp = 10.0
	a = rock(s, Vector2(640, 300))
	s.Effects.impact(s, lance(s), a)
	check(near(s.hp, 10.0), "without the perk nothing heals")

# --- 차원 창 ------------------------------------------------------------------------------------------------------------------
func line(s: RefCounted, from: Vector2, dir: Vector2, count: int, gap: float = 70.0, first: float = 80.0) -> Array:
	var made: Array = []
	for k in count: made.append(rock(s, from + dir * (first + gap * float(k))))
	return made
func verify_rift() -> void:
	var s := fresh()
	check(not Synergy.beam_weapon(s.stats), "no beam without it")
	var size_ok: bool = s.card_compatible({"id": "size", "effect": "bullet_size"})
	s.stats["perk_rift_lance"] = 1.0
	check(Synergy.beam_weapon(s.stats), "차원 창: the gun is a beam")
	var rejected := true
	for effect: String in ["pierce", "homing", "velocity", "bullet_size"]:
		if s.card_compatible({"id": effect, "effect": effect}): rejected = false
	check(size_ok and rejected, "pierce, homing, velocity and bullet_size are no longer offered")
	s._fire_main(s.player, Vector2.UP, 100.0, 0)
	check(s.beams.size() == 2 and bool(s.beams[0].rift) and near(float(s.beams[0].linger), 1.0) and near(float(s.beams[0].damage), 130.0) and near(float(s.beams[1].damage), 195.0), "a firing: two rift stretches, 130 then 195")
	# Growth: x1.15 per enemy passed, at most x3.
	s = fresh()
	s.stats["perk_rift_lance"] = 1.0
	var dir := Vector2(1, -1).normalized()
	var from := Vector2(100, 700)
	var three := line(s, from, dir, 3)
	Synergy.fire_beam(s, from, dir, 100.0)
	check(near(lost(three[0]), 130.0) and near(lost(three[1]), 149.5) and near(lost(three[2]), 171.925), "three in line: 130 / 149.5 / 171.9 (%.1f, %.1f, %.1f)" % [lost(three[0]), lost(three[1]), lost(three[2])])
	s = fresh()
	s.stats["perk_rift_lance"] = 1.0
	var ten := line(s, from, dir, 10, 60.0, 60.0)
	Synergy.fire_beam(s, from, dir, 100.0)
	check(near(lost(ten[8]), 390.0) and near(lost(ten[9]), 390.0) and near(lost(ten[7]), 130.0 * pow(1.15, 7.0)), "ten in line: the 9th and 10th take 390 (%.1f, %.1f)" % [lost(ten[8]), lost(ten[9])])
	s = fresh("su_piercer_infinite")
	s.stats["perk_rift_lance"] = 1.0
	var inf_line := line(s, from, dir, 10, 60.0, 60.0)
	Synergy.fire_beam(s, from, dir, 100.0)
	var infinite_ok := true
	for k in 10:
		if not near(lost(inf_line[k]), 130.0 * (1.0 + minf(3.5, 0.3 * float(k)))): infinite_ok = false
	check(infinite_ok, "무한 관통: the k-th takes 130 x (1 + min(3.5, 0.3 k)) (%.1f ... %.1f)" % [lost(inf_line[0]), lost(inf_line[9])])
	# The rift: a rock that steps onto a stretch within 1 s takes it once.
	s = fresh()
	s.stats["perk_rift_lance"] = 1.0
	var hit_first := rock(s, Vector2(640, 300))
	var late := rock(s, Vector2(900, 300))
	var too_late := rock(s, Vector2(1000, 300))
	Synergy.fire_beam(s, Vector2(640, 560), Vector2.UP, 100.0)
	var first_hit := lost(hit_first)
	for f in 30: Synergy.step_perks(s, 1.0 / 60.0)
	late.pos = Vector2(640, 420)
	for f in 10: Synergy.step_perks(s, 1.0 / 60.0)
	check(near(lost(late), 130.0) and near(lost(hit_first), first_hit), "a rock on the rift at 0.5 s takes 130 once; the one the beam hit is not hit again (%.1f)" % lost(late))
	for f in 26: Synergy.step_perks(s, 1.0 / 60.0)
	too_late.pos = Vector2(640, 380)
	for f in 10: Synergy.step_perks(s, 1.0 / 60.0)
	check(lost(too_late) == 0.0, "at 1.1 s the rift is closed")
	# Card effects on the first twelve only (성운 소이탄 sets fire on impact).
	s = fresh()
	s.stats["perk_rift_lance"] = 1.0
	s.stats["incendiary"] = 1.0
	var fifteen: Array = []
	for k in 15: fifteen.append(rock(s, Vector2(60 + 80 * k, 360)))
	Synergy.fire_beam(s, Vector2(20, 360), Vector2.RIGHT, 100.0)
	var burning: int = fifteen.filter(func(e: Dictionary) -> bool: return float(e.get("burn_time", 0.0)) > 0.0).size()
	check(burning == 12, "on-hit cards on the first twelve (%d burning)" % burning)
	# At most 24 rifts hurt at once.
	s = fresh()
	s.stats["perk_rift_lance"] = 1.0
	for k in 30: Synergy.fire_beam(s, Vector2(640, 560), Vector2.UP.rotated(0.02 * float(k)), 100.0)
	var open: int = s.beams.filter(func(beam: Dictionary) -> bool: return float(beam.get("linger", 0.0)) > 0.0).size()
	check(open <= Piercer.RIFT_CAP and s.beams.size() == 60, "60 stretches: %d still hurt (cap %d)" % [open, Piercer.RIFT_CAP])
	# 굴절 분열: two pieces at the first corner.
	s = fresh("su_piercer_refract")
	s.stats["perk_rift_lance"] = 1.0
	Synergy.fire_beam(s, Vector2(640, 360), Vector2(1, -0.5).normalized(), 10.0)
	check(s.bullets.filter(func(b: Dictionary) -> bool: return bool(b.get("split", false))).size() == 2, "굴절 분열 + 차원 창: two pieces at the first corner")
	# Through the real game loop: firing, the rifts' cap and no script errors with full cards.
	s = fresh()
	s.stats["perk_rift_lance"] = 1.0
	s.stats["perk_multi_bounce"] = 1.0
	s.stats["shots"] = 6.0
	s.stats["rate"] = 3.0
	for k in 40: rock(s, Vector2(80 + 28 * (k % 40), 120 + 9 * (k % 7)), 1.0e7)
	var most := 0
	var started := Time.get_ticks_usec()
	for f in 600:
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 200), true)
		var live: int = s.beams.filter(func(beam: Dictionary) -> bool: return float(beam.get("linger", 0.0)) > 0.0).size()
		most = maxi(most, live)
	var per_frame := float(Time.get_ticks_usec() - started) / 600.0 / 1000.0
	check(most <= Piercer.RIFT_CAP and s.beams.size() < 200, "10 s with shots +6, rate +300%%: at most %d rifts hurting, %d stretches kept" % [most, s.beams.size()])
	print("  (soak: %.2f ms a frame headless with 40 rocks)" % per_frame)

# --- 생명 착취 ------------------------------------------------------------------------------------------------------------------
func siphon_state() -> RefCounted:
	var s := fresh()
	s.stats["perk_life_siphon"] = 1.0
	s.max_hp = 200.0; s.hp = 10.0; s.shield = 0.0; s.invincible = 0.0
	return s
func verify_siphon() -> void:
	var s := siphon_state()
	var attack: float = s.attack_damage()
	var near_rock := rock(s, s.player + Vector2(0, -200), 1000.0)
	var far_rock := rock(s, s.player + Vector2(0, -600), 1000.0)
	var small := rock(s, s.player + Vector2(150, -150), 48.0)
	var ally := rock(s, s.player + Vector2(-150, -150), 1000.0)
	ally.hacked_left = 50.0
	var boss: Dictionary = s.spawn_enemy(s.player + Vector2(-250, -150), 13)
	boss.max_hp = 1.0e6; boss.hp = 1.0e6
	var cutter := rock(s, s.player + Vector2(250, -150), 1.0e5, 30.0, 26)
	cutter.max_hp = 1.0e5; cutter.hp = 1.0e5
	var close_shot := {"pos": s.player + Vector2(0, -200), "velocity": Vector2.ZERO, "radius": 4.0, "damage": 1.0}
	var far_shot := {"pos": s.player + Vector2(0, -600), "velocity": Vector2.ZERO, "radius": 4.0, "damage": 1.0}
	s.hostile.append(close_shot); s.hostile.append(far_shot)
	var kills_before: int = s.kills
	s.hurt(1000.0)
	check(not s.dying and near(s.hp, 100.0) and s.invincible >= 0.99, "생명 착취: back at half health, briefly invulnerable")
	check(lost(near_rock) == 0.0 and s.hostile.has(close_shot), "nothing is drained inside hurt() itself")
	s.ship_module.step(1.0 / 60.0)
	check(near(lost(near_rock), clampf(250.0, 6.0 * attack, 40.0 * attack)) and lost(far_rock) == 0.0, "next tick: the rock at 200 px loses 25%% (%.0f), the one at 600 px nothing" % lost(near_rock))
	check(small.hp <= 0.0, "a 48-health rock in reach dies (the 6x floor)")
	check(near(lost(boss), 40.0 * attack) and lost(cutter) <= 40.0 * attack + 0.01 and lost(cutter) > 0.0, "a boss and a 차원 추격자 lose 40x the attack at most (%.0f, %.0f)" % [lost(boss), lost(cutter)])
	check(lost(ally) == 0.0, "a hacked meteor is spared")
	check(not s.hostile.has(close_shot) and s.hostile.has(far_shot), "the shot at 200 px is gone, the one at 600 px stays")
	check(near(float(s.damage_book.get("perk_life_siphon", 0.0)), lost(near_rock) + 48.0 + lost(boss) + lost(cutter), 0.02), "booked under 생명 착취")
	# The kill counts (the death loop runs on the next frame).
	s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 0), false)
	check(s.kills > kills_before, "the drained rock's death is a kill")
	check(s.DamageBook.describe(s, "perk_life_siphon") == ["흡수", "생명 착취"] if "DamageBook" in s else preload("res://scripts/ui/damage_book.gd").describe(s, "perk_life_siphon") == ["흡수", "생명 착취"], "damage panel: 흡수 / 생명 착취")
	# Not again within 120 s; again after.
	s.invincible = 0.0; s.shield = 0.0
	s.hp = 5.0
	s.hurt(1000.0)
	check(s.dying, "not again within 120 s")
	s = siphon_state()
	s.hurt(1000.0)
	s.ship_module.step(1.0 / 60.0)
	s.elapsed += 121.0
	s.invincible = 0.0
	s.hp = 5.0
	s.hurt(1000.0)
	check(not s.dying, "again after 120 s")
	# Without the perk: dying.
	s = fresh()
	s.max_hp = 200.0; s.hp = 10.0; s.shield = 0.0; s.invincible = 0.0
	s.hurt(1000.0)
	check(s.dying, "without it a fatal hit is fatal")
