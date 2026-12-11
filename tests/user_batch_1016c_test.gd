extends SceneTree
## 2026-10-16 (night): laser with several shots, final boss health, 절단자 cap and bars, no growth of living enemies after the final boss,
## per-ship bullet speed, rarity odds, attribute odds, the perk tab.
const State = preload("res://scripts/core/run_state.gd")
const Info = preload("res://scripts/ui/info_panel.gd")
const Ships = preload("res://scripts/core/ships.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh(ship: String = "") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 11)
	if ship != "": s.apply_ship(ship)
	s.spawning = false
	return s
func verify() -> void:
	# --- A laser with the extra-shot cards fires one beam for every shot.
	var s := fresh()
	s.stats.perk_laser = 1.0; s.perks["perk_laser"] = true; s.stats.shots = 2.0
	var target: Dictionary = s.spawn_enemy(Vector2(640, 150), 0)
	target.speed = 0.0
	s.tick(0.02, Vector2.ZERO, Vector2(640, 150), true)
	check(s.beams.size() >= 3, "three shots with the laser make three beams (%d)" % s.beams.size())
	# --- Final boss health and the rush-body cap.
	s = fresh()
	var boss: Dictionary = s.BossFlow.begin(s, 14)
	check(is_equal_approx(boss.max_hp, s.BossFlow.FINAL_BOSS_HEALTH) and s.BossFlow.FINAL_BOSS_BARS == 2, "the final boss has two bars of FINAL_BOSS_HEALTH")
	s = fresh()
	s.final_boss_defeated_at = 100.0; s.elapsed = 500.0; s.rush_next = 0.0
	for i in 3: s.spawn_enemy(Vector2(640, 300), 26)
	var before: int = s.BossFlow.rusher_count(s)
	s.BossFlow.advance(s, 0.016)
	check(before == 3 and s.BossFlow.rusher_count(s) == 3, "no fourth 절단자 while three live")
	# --- Living enemies stop growing once the final boss is down.
	s = fresh()
	s.elapsed = 100.0 # early, below the pre-final growth cap (by 400 s it has reached it, so 520 s adds nothing)
	var rock: Dictionary = s.spawn_enemy(Vector2(640, 300), 0)
	var hp0: float = rock.max_hp
	s.surge_time = 400.0
	s.elapsed = 520.0
	s._scale_enemy_health(rock)
	check(is_equal_approx(rock.max_hp, hp0), "after the final boss a living meteor keeps its maximum health")
	s.surge_time = -1.0
	s._scale_enemy_health(rock)
	check(rock.max_hp > hp0, "(before it, they still grow with time)")
	# --- Bullet speed differs by ship.
	var speeds := {}
	for id: String in Ships.ids():
		var ship_state := fresh(id)
		speeds[id] = snappedf(ship_state.velocity_scale(), 0.01) # the ship's own offset is apart from the cards since 2026-12-11
	var distinct := {}
	for id: String in speeds: distinct[speeds[id]] = true
	# Current table: 플레어 and 타이탄 share the base speed; the others differ.
	var table := {"orion": 1.15, "flare": 1.0, "splitter": 1.25, "titan": 1.0, "swift": 1.35, "piercer": 1.65}
	check(table.keys().all(func(id: String) -> bool: return absf(float(speeds.get(id, -1.0)) - float(table[id])) < 0.001), "ship bullet speeds are today's table %s" % str(speeds))
	# --- Rarity: 신성 is the rarest at about half a percent; 전설 and above got more likely.
	s = fresh()
	var probabilities: Array[float] = s.CardRules.distribution(s.CardRules.counts_for(s.pool), 1.0)
	check(probabilities[6] > 0.0008 and probabilities[6] < 0.0012 and probabilities[6] < probabilities[5] and probabilities[5] < probabilities[4], "신성 about 0.1%% and the rarest (%.4f, 2026-10-22)" % probabilities[6])
	# --- Other attributes 2% each.
	s = fresh("flare")
	var odds: Dictionary = s.attribute_odds()
	check(is_equal_approx(float(odds["빙결"]), 2.0) and is_equal_approx(float(odds["화염"]), 25.0), "a non-chosen attribute is 2%% and the chosen one 25%% (%s)" % str(odds))
	# --- The perk tab lists the pairs from the start.
	s = fresh()
	var lines := Info.perk_lines(s)
	var text := "\n".join(lines)
	check(Info.TABS.size() == 10 and text.contains("섬광 대쉬") and text.contains("레이저") and text.contains("최후의 반격"), "the perk lines list the perks before any is chosen (the tab itself is gone)")
	# --- Tank ships are clearly the sturdiest.
	var orion := fresh("orion")
	var titan := fresh("titan")
	var swift := fresh("swift")
	check(orion.hp_regen_rate() >= 1.5 and titan.hp_regen_rate() >= 2.0 and titan.shield_regen_rate() >= 1.5 and orion.shield_regen_rate() >= 1.0, "orion and titan regenerate a lot")
	check(titan.max_hp >= 2.0 * swift.max_hp and orion.max_hp > swift.max_hp, "and carry much more health")
	# --- The turning beams of the final boss switch off while it charges.
	s = fresh()
	boss = s.BossFlow.begin(s, 14)
	boss.phase = 2
	s.BossSpecial.rotating(s, boss, 1)
	var beam: Dictionary = s.boss_hazards[0]
	beam.age = 5.0
	s.player = boss.pos + Vector2.from_angle(float(beam.start) + float(beam.speed) * 3.75) * 300.0
	boss.dash = 0.5
	s.hp = 1000.0; s.max_hp = 1000.0; s.invincible = 0.0
	s.BossSpecial.persistent(s, beam, 0.016)
	check(float(beam.pause) > 0.0 and s.hp == 1000.0, "a charging boss's beam does no harm and stays off for a moment")
	# --- HUD: three 절단자 get three bars; an ultimate that is running gets an icon with a tooltip.
	var scene: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var st: RefCounted = scene.state
	st.spawning = false
	st.final_boss_defeated_at = 10.0; st.elapsed = 100.0
	for i in 3: st.spawn_enemy(Vector2(300 + 150 * i, 300), 26)
	for e: Dictionary in st.enemies: if int(e.kind) == 26: st.target_id = int(e.id) # an aimed 절단자
	scene._update_hud()
	# Current design: the aimed 절단자 alone is shown on the main bar; the extra bars belong to infected black holes only.
	check(scene.boss_health.visible and scene.rush_bars.all(func(b: Control) -> bool: return not b.visible), "three 절단자: the main bar shows the aimed one, no extra bars (main %s, extras %s)" % [str(scene.boss_health.visible), str(scene.rush_bars.map(func(b: Control) -> bool: return b.visible))])
	st.enemies.clear()
	scene._update_hud()
	check(not scene.boss_health.visible, "and it goes when the 절단자 are gone")
	st.ult_guard = 3.0
	var entries: Dictionary = scene.buff_icon_entries()
	check(entries.has("ult_guard") and String(entries.ult_guard.tooltip).contains("남은 시간"), "a running ultimate shows as an icon with its effect on hover")
	scene.queue_free()
	print("USER_BATCH_1016C checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
