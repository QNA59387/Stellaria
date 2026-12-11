extends SceneTree
## Perks (levels 10/20/30), boss special draws, seekers, absorb lines (2026-10-16).
const State = preload("res://scripts/core/run_state.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")
const Ultimates = preload("res://scripts/core/ultimates.gd")
const CardLines = preload("res://scripts/core/card_lines.gd")
const Boss = preload("res://scripts/combat/boss_flow.gd")
const CardView = preload("res://scripts/ui/card_view.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 16102027)
	s.spawning = false; s.treasure_next = INF; s.player = Vector2(600, 400); s.hp = 100000; s.max_hp = 100000
	s.auto_perk_draw = true # this suite checks the perk rules through the draw path (players use the ALT picker since 2026-10-23)
	return s

func target(s: RefCounted, at: Vector2) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, 0)
	e.pos = at; e.hp = 1000000.0; e.max_hp = e.hp
	return e

func level_up(s: RefCounted) -> void:
	s.xp = s.next_xp
	s._check_level()

func verify() -> void:
	# (Header note: perks no longer come at levels 10/20/30.)
	# --- Perks come from the perk gauge (2026-10-22), three in a run, two fixed choices each, the same for everyone.
	var s := fresh(); s.level = 9
	level_up(s)
	check(s.level == 10 and not s.perk_draw, "level ten is no longer a perk")
	s.cards.clear()
	s.add_perk_gauge(99.0)
	s.tick(1.0 / 60.0, Vector2.ZERO, s.player, false)
	check(not s.perk_draw and s.perk_part() > 0.98, "the gauge fills toward 100")
	s.add_perk_gauge(5.0)
	s.tick(1.0 / 60.0, Vector2.ZERO, s.player, false)
	check(s.perk_draw and s.cards.size() == 2 and not s.special_draw, "a full gauge offers two perks")
	check(s.cards[0].id == "perk_dash" and s.cards[1].id == "perk_parry", "the first pair is fixed")
	check(s.apply_perk(0) and s.perks.has("perk_dash") and not s.perk_draw and s.cards.is_empty() and s.perk_tier == 1 and s.perk_gauge > 3.9 and s.perk_gauge < 4.2, "picking a perk closes the draw and carries charge earned past the threshold")
	s.add_perk_gauge(1000.0)
	check(is_equal_approx(s.perk_gauge, 370.0), "stored charge is bounded by the remaining second and third perk costs")
	s.tick(1.0 / 60.0, Vector2.ZERO, s.player, false)
	check(s.perk_draw and s.cards[0].id == "perk_boomerang" and s.cards[1].id == "perk_bounce", "perk two: bullet-path perks")
	s.apply_perk(1)
	s.add_perk_gauge(1000.0); s.tick(1.0 / 60.0, Vector2.ZERO, s.player, false)
	check(s.perk_draw and s.cards[0].id == "perk_laser" and s.cards[1].id == "perk_lastword", "perk three: laser or the last word")
	s.apply_perk(1)
	s.add_perk_gauge(1000.0); s.tick(1.0 / 60.0, Vector2.ZERO, s.player, false)
	check(not s.perk_draw and s.perk_tier == 3 and s.perk_part() == 1.0, "three in a run, then the gauge stays full")
	# Pace: flying alone fills perk one in about two and a half minutes; kills and bosses bring it sooner.
	var pace := fresh()
	for i in 60 * 120: pace.add_perk_gauge(pace.PERK_PASSIVE / 60.0)
	check(pace.perk_gauge >= 80.0 and pace.perk_gauge < 100.0, "two minutes of flying alone: %.0f of 100" % pace.perk_gauge)
	# --- 섬광 대쉬: invulnerable while dashing.
	s = fresh(); s.stats["perk_dash"] = 1.0; s.stamina = 60.0
	s.try_dash(Vector2.RIGHT, Vector2.ZERO)
	check(s.invincible >= State.DASH_TIME, "the dash grants invulnerability")
	# --- 궁극 가속: passive charge only, no former parry action.
	s = fresh(); s.stats["perk_parry"] = 1.0
	var charge_before: float = float(s.ult_charge)
	for i in 60: s.tick(1.0 / 60.0, Vector2.ZERO, s.player, false)
	check(not s.try_parry() and is_equal_approx(s.parry_time, 0.0), "궁극 가속 grants no active parry")
	var gained: float = float(s.ult_charge) - charge_before
	var expected_gain: float = Ultimates.PASSIVE_RATE * 2.5 * Ultimates.charge_rate("orion")
	check(is_equal_approx(gained, expected_gain), "궁극 가속 grants +150%% automatic charge only (%.3f / %.3f)" % [gained, expected_gain])
	# --- 돌아오는 탄.
	s = fresh(); s.stats["perk_boomerang"] = 1.0
	var foe := target(s, Vector2(1100, 100))
	s.fire_bullet(Vector2(620, 400), Vector2.RIGHT, 100.0)
	var bullet: Dictionary = s.bullets[0]
	check(bool(bullet.boomerang), "the bullet is a boomerang")
	var sent: float = float(bullet.damage)
	for i in 60:
		s.tick(0.05, Vector2.ZERO, s.player, false)
		if bool(bullet.get("returning", false)): break
	check(bool(bullet.get("returning", false)) and is_equal_approx(float(bullet.damage), sent) and int(bullet.pierce) >= 1_000_000, "it turns back at full damage with unlimited penetration")
	for i in 80: s.tick(0.05, Vector2.ZERO, s.player, false)
	check(not s.bullets.has(bullet), "and is gone once it is back at the ship")
	# --- 벽 반사탄.
	s = fresh(); s.stats["perk_bounce"] = 1.0
	foe = target(s, Vector2(100, 700))
	s.fire_bullet(Vector2(1200, 400), Vector2.RIGHT, 100.0)
	bullet = s.bullets[0]
	check(int(bullet.bounce_left) == 1 and int(bullet.pierce) == 0, "the bullet may bounce once without free penetration")
	s.stats["pierce"] = 2.0
	s.fire_bullet(Vector2(1200, 400), Vector2.RIGHT, 100.0)
	check(int(s.bullets[s.bullets.size() - 1].pierce) == 2, "wall bounce preserves penetration granted by cards")
	for i in 6: s.tick(0.05, Vector2.ZERO, s.player, false)
	check(int(bullet.bounce_left) == 0 and bullet.velocity.x < 0.0 and is_equal_approx(float(bullet.damage), 150.0), "it bounced off the edge with +50% damage")
	# --- 레이저.
	s = fresh(); s.stats["perk_laser"] = 1.0
	var near_foe := target(s, Vector2(800, 400))
	var far_foe := target(s, Vector2(1200, 402))
	var off_foe := target(s, Vector2(1000, 500))
	s.aim = Vector2.RIGHT
	s.fire_timer = 0.0
	s.tick(0.05, Vector2.ZERO, Vector2(1200, 400), true)
	check(s.beams.size() >= 1 and s.bullets.is_empty(), "the laser replaces bullets with a beam")
	check(near_foe.hp < near_foe.max_hp and far_foe.hp < far_foe.max_hp and is_equal_approx(off_foe.hp, off_foe.max_hp), "the beam pierces everything on its line and nothing beside it")
	Synergy.step_perks(s, 1.0)
	check(s.beams.is_empty(), "the flash fades")
	s = fresh(); s.stats["perk_laser"] = 1.0
	var guard_foe := target(s, Vector2(900, 400))
	Synergy.fire_beam(s, Vector2(620, 400), Vector2.RIGHT, 100.0)
	check(is_equal_approx(guard_foe.max_hp - guard_foe.hp, 130.0 + 195.0), "the beam does 130% of the shot (2026-10-23), and its reflection 130% x 1.5")
	s = fresh(); s.stats["perk_laser"] = 1.0
	var reflected_foe := target(s, Vector2(1100, 560))
	Synergy.fire_beam(s, Vector2(620, 400), Vector2(1, 1).normalized(), 100.0)
	check(is_equal_approx(reflected_foe.max_hp - reflected_foe.hp, 195.0), "an enemy only on the reflected segment takes the +50% hit")
	check(s.beams.size() == 2, "a beam is drawn as two segments")
	# --- 최후의 반격.
	s = fresh(); s.stats["perk_lastword"] = 1.0; s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0
	foe = target(s, Vector2(800, 400))
	s.hostile.append({"pos": Vector2(900, 100), "velocity": Vector2.ZERO, "damage": 20.0, "radius": 5.0, "source": 6, "age": 0.0})
	s.hurt(50.0)
	check(not s.dying and is_equal_approx(s.hp, 50.0) and s.hostile.is_empty() and foe.hp < foe.max_hp and is_equal_approx(s.invincible, 1.0), "the fatal hit is held off: 50% health (2026-10-23), shots gone, a blast, 1 s invulnerability (2026-12-11)")
	s.invincible = 0.0; s.hp = 5.0
	s.hurt(50.0)
	check(s.dying or s.hp <= 0.0, "only once per run")
	# --- 거울 분신.
	s = fresh(); s.stats["perk_mirror"] = 1.0
	var mirrored: Vector2 = s.mirror_position()
	check(mirrored.distance_to(s.BOUNDS.position + s.BOUNDS.end - s.player) < 0.01, "the twin sits across the centre of the field")
	foe = target(s, Vector2(900, 400))
	s.aim = Vector2.RIGHT
	s.fire_timer = 0.0
	s.tick(0.05, Vector2.ZERO, Vector2(900, 400), true)
	check(s.bullets.size() == 2 and is_equal_approx(float(s.bullets[1].damage), float(s.bullets[0].damage) * 0.7), "the twin fires too, at 70%")
	# --- Boss special draws.
	s = fresh(); s.elapsed = 320
	var boss: Dictionary = Boss.begin(s, 13)
	boss.pos = Vector2(300, 300); s.boss_intro = 0
	Effects.damage(s, boss, boss.hp + 1)
	s.tick(0.0, Vector2.ZERO, s.player, false)
	check(s.special_pending == 1 and not s.special_draw, "a fallen boss queues the special draw behind its death sequence")
	for i in int((Boss.DEATH_BODY + 3.2) * 30.0): s.tick(1.0 / 30.0, Vector2.ZERO, s.player, false)
	check(s.special_draw and s.cards.size() == 3, "which opens after the death sequence")
	check(s.apply_special(0) and s.special_draw, "the first special pick remains open for the three-pick reward")
	check(s.apply_special(0) and s.special_draw, "the second special pick also remains open")
	check(s.apply_special(0) and not s.special_draw, "the third special pick closes it")
	s = fresh(); s.level = 5
	level_up(s)
	check(not s.cards.is_empty() and not s.special_draw, "an ordinary draw is open")
	s.queue_special_draw()
	check(s.special_pending == 1 and not s.special_draw, "a boss draw waits behind the open one")
	s.choose_card(0)
	check(s.special_draw, "and opens when it closes")
	# --- Drum roll lengths.
	check(CardView.suspense_time(4) < CardView.suspense_time(5) and CardView.suspense_time(5) < CardView.suspense_time(6) and CardView.suspense_time(6) < CardView.suspense_time(7) and CardView.suspense_time(7) >= 2.0, "the drum roll grows 전설 < 신화 < 신성 < 스페셜")
	# --- 추적 소환수.
	s = fresh(); s.stats["seeker"] = 1.0
	var first := target(s, Vector2(900, 400))
	var second := target(s, Vector2(1000, 500))
	s.enemies.erase(first)
	Synergy.on_kill(s, first)
	check(s.seekers.size() == 1, "a kill opens a seeker where the enemy fell")
	var guard := 0
	while not s.seekers.is_empty() and guard < 200:
		Synergy.step_seekers(s, 0.05)
		guard += 1
	check(second.hp < 1000000.0, "the seeker hunts the next enemy")
	# A summon must land the actual killing blow to heal one.  A main-gun kill
	# does not inherit credit from an earlier summon hit.
	s = fresh(); s.hp = 50.0
	for summon_source: String in ["drone", "orbit", "seeker"]:
		var summon_victim := target(s, Vector2(900, 400)); summon_victim.hp = 1.0
		Effects.hit(s, summon_source, summon_victim, 2.0)
		s.tick(0.0, Vector2.ZERO, s.player, false)
	check(is_equal_approx(s.hp, 53.0), "drone, orbit and seeker killing blows each restore one health")
	var main_victim := target(s, Vector2(900, 400)); main_victim.hp = 1.0
	Effects.hit(s, "main", main_victim, 2.0)
	s.tick(0.0, Vector2.ZERO, s.player, false)
	check(is_equal_approx(s.hp, 53.0), "a non-summon killing blow does not trigger summon healing")
	# 2026-10-28 review: kills that zero health directly (execute, ultimate drain, self-destruct) are not the earlier summon's.
	var executed := target(s, Vector2(900, 400))
	Effects.hit(s, "seeker", executed, 10.0)
	executed.hp = executed.max_hp * 0.01
	Effects.impact(s, {"damage": 0.0, "execute": 1.0}, executed)
	s.tick(0.0, Vector2.ZERO, s.player, false)
	check(executed.hp <= 0 and is_equal_approx(s.hp, 53.0), "a main-shot execute after a seeker hit does not heal")
	var drained := target(s, Vector2(900, 400))
	Effects.hit(s, "orbit", drained, 10.0)
	drained.echo_drain = 1.0; drained.echo_rate = drained.hp * 2.0
	Ultimates._step_echoes(s, 0.6)
	s.tick(0.0, Vector2.ZERO, s.player, false)
	check(drained.hp <= 0 and is_equal_approx(s.hp, 53.0), "an ultimate drain kill after an orbit hit does not heal")
	s.stats["seeker"] = 1.0
	for i in 20: Synergy.spawn_seeker(s, Vector2(100, 100), 0)
	check(s.seekers.size() == 20, "tracking summons have no simultaneous-count cap")
	var before: int = s.seekers.size()
	s.seekers.clear()
	Synergy.spawn_seeker(s, Vector2(100, 100), 3)
	check(s.seekers.is_empty() and before == 20, "chains still stop after three links")
	s = fresh(); s.stats["summon_cmd"] = 10.0; s.stats["drone"] = 2.0
	var plain: float = s.base_damage * (1 + s.stat("damage"))
	check(is_equal_approx(s.attack_damage(), plain * 1.2), "지휘: +10% per summon")
	# --- Absorb lines.
	s = fresh(); s.hp = 50.0; s.stats["kill_heal"] = 2.0
	Synergy.on_kill(s, target(s, Vector2(800, 400)))
	check(is_equal_approx(s.hp, 52.0), "처치 회복")
	s = fresh(); s.hp = 50.0; s.stats["lifesteal"] = 5.0
	foe = target(s, Vector2(900, 400))
	Effects.impact(s, {"damage": 40.0, "hit": {}}, foe)
	check(is_equal_approx(s.hp, 52.0), "흡혈 returns 5% of the hit")
	s = fresh(); s.stats["exec_pct"] = 20.0
	check(is_equal_approx(Synergy.execute_threshold(s, 0.0), 0.2) and is_equal_approx(Synergy.execute_threshold(s, 1.0), 0.45) and is_equal_approx(Synergy.execute_threshold(s, 2.0), 0.5), "처형 기준: 보너스 포함 1단계 45%, 2단계 최대 50%")
	foe = target(s, Vector2(900, 400))
	foe.hp = foe.max_hp * 0.15
	Effects.impact(s, {"damage": 1.0, "hit": {}}, foe)
	check(foe.hp <= 0.0, "a target under the line is executed")
	var big := target(s, Vector2(900, 300))
	big.kind = 14
	big.hp = big.max_hp * 0.1
	Effects.impact(s, {"damage": 1.0, "hit": {}}, big)
	check(big.hp > 0.0, "bosses are never executed")
	s.enemies.erase(big)
	s = fresh(); s.max_hp = 100.0; s.hp = 50.0; s.stats["blood_price"] = 40.0
	plain = s.base_damage * (1 + s.stat("damage"))
	check(is_equal_approx(s.attack_damage(), plain * (1.0 + 0.4 * Synergy.missing_part(s))), "피의 대가: +40% x the missing part (full at 30% health since the handoff)")
	# --- The new lines are offered only after their source.
	s = fresh()
	check(not CardLines.available(CardLines.line_by_id("seeker_life"), s.stats, s.owned, 5), "seeker lines wait for a summon source")
	s.stats["seeker"] = 1.0
	check(CardLines.available(CardLines.line_by_id("seeker_life"), s.stats, s.owned, 5), "and appear once a seeker card is owned")
	check(not CardLines.available(CardLines.line_by_id("kill_heal"), s.stats, s.owned, 5), "absorb lines wait for 흡수 sources")
	s.stats["leech"] = 1.0
	check(CardLines.available(CardLines.line_by_id("kill_heal"), s.stats, s.owned, 5), "leech switches absorb on")
	print("PERK checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
