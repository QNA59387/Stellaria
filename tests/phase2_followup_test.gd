extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Rules = preload("res://scripts/core/card_rules.gd")
var checks := 0
var failures := 0
var catalog: Dictionary

func _initialize() -> void:
	call_deferred("verify")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func fresh() -> RefCounted:
	var state := State.new()
	state.setup(catalog, 702)
	state.spawning = false
	return state

func take(state: RefCounted, id: String) -> void:
	state.cards.clear()
	for card: Dictionary in state.pool:
		if String(card.id) == id:
			state.cards.append(card)
			check(state.choose_card(0), "choose " + id)
			return
	check(false, "missing " + id)

func compare_probs(actual: Array[float], expected: Array, label: String) -> void:
	var matches := true
	for i in 7: matches = matches and absf(actual[i] - float(expected[i])) < 0.0000001
	check(matches, label)
	if not matches: print("PROBS ", label, " ", actual)

func verify() -> void:
	State.default_base_damage = 10.0   # the source's base shot; the game itself now starts at 7
	catalog = root.get_node("App").source_catalog
	var s = fresh()
	# Golden values computed by running the unmodified Python upgrades.tier_probabilities.
	compare_probs(s.tier_probabilities(), [0.46561886051081,0.24557956777996,0.14734774066798,0.09233791748527,0.04125736738703,0.00687622789784,0.00098231827112], "level-one probabilities (2026-10-22: 신성 from level 1 at about 0.1%)")
	s.level = 8
	compare_probs(s.tier_probabilities(), [0.46561886051081,0.24557956777996,0.14734774066798,0.09233791748527,0.04125736738703,0.00687622789784,0.00098231827112], "level-eight probabilities match level one now (신성 about 0.1%)")
	s.level = 9
	s.elapsed = 120
	s.xp = s.next_xp
	s._check_level()
	check(not s.perk_draw and s.luck_roulette, "tenth level is the luck roulette (perks come from the gauge since 2026-10-22)")
	s.cards.clear(); s.perk_draw = false; s.chest_choices = false; s.luck_roulette = true
	s.cards.assign(s.draw_cards(s.available_cards(2), 3))   # the old luck roulette's odds are still checked
	compare_probs(s.tier_probabilities(), [0.0,0.0,0.38407494145199,0.35516003122561,0.20983606557377,0.04349726775956,0.00743169398907], "tenth-level (roulette) probabilities")
	for card: Dictionary in s.cards: check(int(card.tier) >= 2, "roulette excludes common and uncommon")
	s.choose_card(0)
	check(not s.luck_roulette, "roulette clears after choosing")
	s = fresh()
	s.level = 8
	s.stats.luck = 1.2
	for card: Dictionary in s.pool:
		if int(card.tier) == 0: s.owned[card.id] = int(card.cap)
	compare_probs(s.tier_probabilities(), [0.0,0.32075089472618,0.2836113174421,0.23485718144372,0.13046120602336,0.02599770409886,0.00432169626578], "exhausted-tier and luck probabilities")
	var tiny: Array[Dictionary] = [{"id":"a","tier":0}, {"id":"b","tier":6}, {"id":"c","tier":6}]
	compare_probs(Rules.probabilities(tiny), [1.0/3,0,0,0,0,0,2.0/3], "three-card marginal handles depleted tier exactly")
	s = fresh()
	var counts: Array[int] = [0,0,0,0,0,0,0]
	var unique := true
	for i in 6000:
		var seen: Dictionary = {}
		for card: Dictionary in Rules.draw(s.available_cards(), 3, s.rng, s.luck_multiplier(false)): # the tier table; attribute draws are tested in card_lines_test
			unique = unique and not seen.has(card.id)
			seen[card.id] = true
			counts[int(card.tier)] += 1
	check(unique and counts[6] < 60, "actual draws are unique and divine is rare (about 0.1%%: %d of 18000)" % counts[6])
	var predicted: Array[float] = s.tier_probabilities()
	for i in 7: check(absf(float(counts[i]) / 18000 - predicted[i]) < 0.015, "observed rarity matches display %d" % i)
	s = fresh()
	take(s, "scatter")
	s.spawn_enemy(Vector2(640, 150))
	s.tick(1.0/60, Vector2.ZERO, Vector2(640, 150))
	check(s.bullets.size() == 2 and s.shots_fired == 2, "shots card fires two projectiles")
	s = fresh()
	take(s, "pierce")
	for x in [650, 550, 750]:
		var e: Dictionary = s.spawn_enemy(Vector2(x, 200))
		e.hp = 1000
		e.speed = 0
	s.fire_bullet(Vector2(500,200), Vector2.RIGHT, 10)
	s.bullets[0].velocity = Vector2(20000, 0)
	s.tick(1.0/60, Vector2.ZERO, Vector2.ZERO, false)
	var grown_hp := 1000*State.difficulty(1.0/60,0.18)/0.8
	check(is_equal_approx(s.enemies[1].hp,grown_hp-10) and is_equal_approx(s.enemies[0].hp,grown_hp-10) and is_equal_approx(s.enemies[2].hp,grown_hp), "pierce hits exactly two enemies in contact order")
	check(s.bullets.is_empty(), "pierce budget consumes projectile")
	s = fresh()
	var large: Dictionary = s.spawn_enemy(Vector2(550, 200))
	large.hp = 1000
	large.speed = 0
	large.radius = 40
	s.stats.pierce = 4
	s.fire_bullet(Vector2(550,200), Vector2.RIGHT, 10)
	s.bullets[0].velocity = Vector2.ZERO
	for i in 10: s.tick(1.0/60, Vector2.ZERO, Vector2.ZERO, false)
	var expected_hp := (1000*State.difficulty(1.0/60,0.18)/0.8-10)*State.difficulty(10.0/60,0.18)/State.difficulty(1.0/60,0.18)
	check(is_equal_approx(large.hp,expected_hp), "stationary piercing bullet cannot repeatedly damage one enemy; HP still scales")
	s = fresh()
	take(s, "plasma")
	s.fire_bullet(Vector2.ZERO, Vector2.RIGHT, 10)
	check(is_equal_approx(s.bullets[0].damage, 13.5) and s.bullets[0].radius == 5, "plasma increases damage and collision size")
	take(s, "rage")
	s.hp = 39
	check(is_equal_approx(s.attack_damage(), 18), "rage below forty percent")
	s.hp = 40
	check(is_equal_approx(s.attack_damage(), 10), "rage strict source threshold")
	s = fresh()
	take(s, "revive")
	s.shield = 0
	s.hurt(1000)
	check(not s.over and s.hp == s.max_hp and s.invincible == 3 and s.stat("revive") == 0, "revive prevents first death and consumes charge")
	s.invincible = 0
	s.hurt(1000)
	check(s.dying and not s.over, "second lethal hit starts the death sequence")
	for frame in 20: s.advance_frame(0.25,Vector2.ZERO,s.player,false)
	check(s.over, "second lethal hit ends run")
	s = fresh()
	take(s, "heart")
	check(s.max_hp == 200 and s.hp == 200 and is_equal_approx(s.stat("damage"),0.8) and s.stat("regen") == 2, "heart applies all three stats")
	take(s, "nebula")
	check(s.stat("shots") == 3 and is_equal_approx(s.stat("rate"),0.8) and is_equal_approx(s.stat("speed"),0.3), "nebula applies all three stats")
	s.shield_lock = 5
	s.shield = 0
	take(s, "aegis")
	check(s.stat("shield") == 105 and s.shield == 0 and s.invincible == 1.4, "aegis preserves shield lock and grants invincibility")
	for pair: Array in [[0,14],[1,8],[2,24],[3,17],[24,30]]:
		s = fresh()
		s.shield = 0
		s.shield_lock = 10
		var contact_enemy: Dictionary = s.spawn_enemy(s.player, int(pair[0]))
		# Keep the target alive: treasure death would independently heal 15 HP.
		contact_enemy.hp = 1000
		s.tick(0, Vector2.ZERO, Vector2.ZERO, false)
		check(is_equal_approx(s.hp,100-float(pair[1])), "source contact damage for kind %d" % pair[0])
	s = fresh()
	take(s, "leech")
	s.hp = 50
	var split: Dictionary = s.spawn_enemy(Vector2(500,200),3)
	split.hp = 0
	s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(s.hp == 52 and s.gems[0].value == 6, "kill heals and splitter drops source XP amount")
	s = fresh()
	var treasure: Dictionary = s.spawn_enemy(Vector2(300,300),24)
	var direction: Vector2 = treasure.velocity
	s.tick(1,Vector2.RIGHT,Vector2.ZERO,false)
	check(treasure.velocity == direction, "treasure follows straight crossing path")
	treasure.age = 10
	s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(s.enemies.is_empty() and s.kills == 0 and s.chests.is_empty(), "expired treasure grants no kill or chest (seeing it opens its codex entry since 2026-10-22)")
	s = fresh()
	check(s.chest_weights()[0] == 62, "opening chest weights")
	s.elapsed = 270
	s.stats.chest_luck = 0.1
	check(s.chest_weights()[0] == 25 and s.chest_weights()[2] == 34, "late chest weights and luck")
	s.chests.append({"pos":s.player,"tier":6})
	s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(s.chests.is_empty() and s.chest_choices, "a divine chest opens from level 1 (신성 unlocked from the start since 2026-10-22)")
	print("PHASE2_FOLLOWUP: ", "PASS" if failures == 0 else "FAIL", " (", checks, " checks, ", failures, " failures)")
	quit(0 if failures == 0 else 1)
