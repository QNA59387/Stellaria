extends SceneTree
## Boss rewards and special cards after the chest system was removed (user request 2026-10-15):
## a fallen boss showers experience (no chest, no special chest); every tenth level offers one special
## card (a draw of three, pick one, never two at once); the new special cards apply their effects.
const State = preload("res://scripts/core/run_state.gd")
const Boss = preload("res://scripts/combat/boss_flow.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func fresh(time: float = 320) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,12102026)
	s.elapsed = time; s.spawning = false; s.treasure_next = INF; s.player = Vector2(1000,600)
	s.hp = 1000000; s.max_hp = s.hp
	return s

func tick(s: RefCounted, dt: float = 0) -> void:
	s.tick(dt,Vector2.ZERO,s.player,false)

func boss(s: RefCounted, kind: int, at: Vector2) -> Dictionary:
	var e: Dictionary = Boss.begin(s,kind)
	e.pos = at; e.speed = 0; e.velocity = Vector2.ZERO; e.attack = 100
	e.special_timer = INF; e.summon_timer = INF; e.mid_barrage_timer = INF
	s.boss_intro = 0
	return e

func kill(s: RefCounted, e: Dictionary) -> void:
	# Boss redesign v2: the final boss dies only on its second bar after its last stand.
	if int(e.kind) == 14: e.bar = 2; e.finale_done = true
	Effects.damage(s,e,e.hp+1)
	tick(s)

func verify() -> void:
	# --- A fallen boss: experience, a record, no chest.
	var s := fresh()
	var e := boss(s, 13, Vector2(300, 300))
	var need: int = s.next_xp
	kill(s, e)
	check(s.chests.is_empty(), "no chest after the mid boss")
	check(s.pending_special_rewards.size() == 1 and bool(s.pending_special_rewards[0].claimed), "one reward record, already paid")
	var shower := 0.0
	for gem: Dictionary in s.gems: shower += float(gem.value)
	check(shower >= float(need) * 2.5, "the mid boss gems are worth about 2.5 level-ups (%d of %d xp)" % [int(shower), need])
	s = fresh(600)
	s.mid_boss_spawned = true
	e = boss(s, 14, Vector2(300, 300))
	need = int(s.next_xp)
	kill(s, e)
	shower = 0.0
	for gem: Dictionary in s.gems: shower += float(gem.value)
	check(s.chests.is_empty() and shower >= float(need) * 5.0, "the final boss gems are worth about 5 level-ups (%d of %d xp)" % [int(shower), need])
	# --- The treasure meteor never comes.
	s = fresh(100); s.spawning = true; s.spawn_timer = INF
	for i in 400: tick(s, 0.1)
	check(not s.enemies.any(func(n: Dictionary) -> bool: return int(n.kind) == 24) and s.chests.is_empty(), "no treasure meteor, no chest")
	# --- Every tenth level: one special card, one pick.
	s = fresh(60); s.level = 8
	s.xp = s.next_xp; s._check_level()
	check(s.level == 9 and not s.special_draw and s.cards.size() == 3, "level nine offers ordinary cards")
	s = fresh(60); s.level = 9
	s.xp = s.next_xp; s._check_level()
	check(s.level == 10 and not s.perk_draw, "level ten is an ordinary draw now (perks come from the perk gauge, 2026-10-22)")
	s.cards.clear()
	s.queue_special_draw()
	check(s.special_draw and s.cards.size() == 3, "a boss opens a special draw of three")
	check(s.cards.all(func(c: Dictionary) -> bool: return int(c.tier) == 7), "all three are special cards")
	var picked_id: String = s.cards[0].id
	check(s.apply_special(0), "a special card can be picked")
	check(s.special_draw and int(s.owned.get(picked_id, 0)) == 1, "the first of three special picks stays open")
	check(s.apply_special(0) and s.apply_special(0) and not s.special_draw and s.cards.is_empty(), "the third special pick closes the draw")
	# More kinds than before.
	check(s.special_pool.size() >= 13, "the special pool has many kinds (%d)" % s.special_pool.size())
	# --- The new effects.
	s = fresh(60); s.level = 9
	var base_damage: float = s.attack_damage()
	var hp_before: float = s.max_hp
	for id: String in ["special_power", "special_fortress", "special_aegis", "special_dash"]:
		var card: Dictionary = {}
		for c: Dictionary in s.special_pool:
			if c.id == id: card = c
		check(not card.is_empty(), "special card %s exists" % id)
		s.cards.clear(); s.cards.append(card); s.special_draw = true; s.special_picks = 0
		s.apply_special(0)
	check(is_equal_approx(s.attack_damage(), base_damage * 1.2), "한계 돌파 first stage: +20% damage")
	check(is_equal_approx(s.max_hp, hp_before + 75.0), "불굴의 선체 first stage: +75 max hp")
	check(s.stat("shield") >= 30.0, "성벽 방벽 first stage: +30 shield")
	check(is_equal_approx(s.max_stamina(), 80.0), "질주의 숨결: a fourth dash cell")
	print("BOSS_REWARDS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
