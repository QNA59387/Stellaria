extends SceneTree
## Godot side of tests/compare_arcade_meta.py (P5-01). Keys and layouts mirror that script.
## Arcade (x, 340 + dy) is Godot (x, 380 - dy). No score file is read or written here.
const State = preload("res://scripts/core/run_state.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
const Badges = preload("res://scripts/meta/badges.gd")
const Report = preload("res://scripts/meta/report.gd")
const ResultFlow = preload("res://scripts/meta/result_flow.gd")

# Stands in for the score store in the result_action trace: one saved row, always succeeds.
class StubStore extends RefCounted:
	var calls := 0
	func load_rows() -> Array: return []
	func save(player_name: String, _score: int, _elapsed: float, run_id: String, _meta: Dictionary = {}) -> Dictionary:
		calls += 1
		return {"ok":true,"rows":[{"id":run_id,"name":player_name}],"error":""}
const PLAYER := Vector2(640,380)
var result := {}
var catalog: Dictionary
func _initialize() -> void: call_deferred("snapshot")

func quiet(elapsed: float = 0.0) -> RefCounted:
	var s := State.new(); s.setup(catalog,77); s.surge_time = 300.0 # source SPIKE_TIME
	s.spawning = false; s.treasure_next = INF; s.mid_boss_spawned = true; s.final_boss_spawned = true
	s.elapsed = elapsed; s.player = PLAYER; s.invincible = 0.0
	s.stats.crit = -0.05; s.stats.buff_drop = -1.0
	return s

func at(dx: float, dy: float) -> Vector2:
	return Vector2(PLAYER.x+dx,PLAYER.y-dy)

func enemy(s: RefCounted, dx: float, dy: float, hp: float = 1.0, kind: int = 0) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at(dx,dy),kind)
	e.hp = hp; e.max_hp = hp; e.radius = 20.0; e.speed = 0; e.velocity = Vector2.ZERO
	return e

func tick(s: RefCounted, dt: float = 0.0) -> void:
	s.tick(dt,Vector2.ZERO,PLAYER,false)

func items(d: Dictionary) -> Array:
	var out: Array = []
	for key: Variant in d: out.append([str(key),d[key]])
	out.sort_custom(func(a: Array,b: Array) -> bool: return String(a[0]) < String(b[0]))
	return out

func card(id: String) -> Dictionary:
	for c: Dictionary in catalog.upgrades:
		if String(c.id) == id: return c
	return {}

func by_tier(tier: int) -> Array:
	var out: Array = []
	for c: Dictionary in catalog.upgrades:
		if int(c.tier) == tier: out.append(c)
	return out

func take(s: RefCounted, c: Dictionary) -> void:
	s.cards.assign([c]); s._apply_card(0)

func staged() -> RefCounted:
	var s := quiet(187.456)
	s.score = 123456; s.kills = 321; s.total_damage = 98765.9; s.max_combo = 77; s.level = 23
	s.mid_boss_time = 42.56; s.final_boss_time = null; s.rush_kills = 3; s.chests_opened = 4
	s.high_cards = 5; s.powers_collected = 6; s.healed = 33.7
	s.started_at = "2026-10-12T19:00:00"; s.ended_at = "2026-10-12T19:03:07"
	s.owned = {by_tier(2)[0].id:3,by_tier(4)[0].id:2,by_tier(4)[1].id:1,by_tier(5)[0].id:1,by_tier(6)[0].id:1,"special_combo":2,"not_a_card":1}
	return s

func record(s: RefCounted, student_id: String, player_name: String, rows: Array, badges: Array, tiers: Dictionary) -> Array:
	var participant := Badges.participant_name(student_id,player_name)
	var run_badges := Badges.evaluate(badges,Badges.run_metrics(s))
	var orders := Badges.assign_red_orders(badges,run_badges,rows,participant)
	return [participant,Badges.record_meta(s,run_badges,orders,tiers)]

func snapshot() -> void:
	catalog = root.get_node("App").source_catalog
	var badges: Array = catalog.badges
	var ids: Array = []
	for b: Dictionary in badges: ids.append([b.id,b.metric,b.thresholds,b.lower_is_better])
	result.badge_ids = ids
	result.tier_names = catalog.badge_tier_names
	for b: Dictionary in badges:
		var values: Array = [null,0]
		for need: Variant in b.thresholds: values.append_array([need-1,need,need+1])
		values.append(1000000000)
		var tiers: Array = []
		for v: Variant in values: tiers.append(Badges.tier_for(b,v))
		result["tiers_"+String(b.id)] = tiers
		var nexts: Array = []
		for tier in 6: nexts.append(Badges.next_requirement(b,tier))
		result["next_"+String(b.id)] = nexts
		var formats: Array = []
		for v: Variant in [null,0,7,1234,1234567,59.96,120.04]: formats.append(Badges.format_value(b,v))
		result["format_"+String(b.id)] = formats
	var low := {"score":9999,"elapsed":179.99,"kills":99,"damage":24999,"max_combo":49,"mid_boss_time":null,"final_boss_time":null,"rush_kills":0,"chests_opened":0,"high_cards":0,"powers_collected":1,"level":9}
	var mid := {"score":70000,"elapsed":450.0,"kills":500,"damage":200000,"max_combo":300,"mid_boss_time":65.0,"final_boss_time":135.0,"rush_kills":4,"chests_opened":6,"high_cards":6,"powers_collected":10,"level":30}
	var top := {"score":280000,"elapsed":780.0,"kills":1500,"damage":1000000,"max_combo":1500,"mid_boss_time":30.0,"final_boss_time":65.0,"rush_kills":15,"chests_opened":18,"high_cards":18,"powers_collected":25,"level":60}
	var slow_boss := mid.duplicate(); slow_boss.mid_boss_time = 120.01; slow_boss.final_boss_time = 240.0
	for pair: Array in [["low",low],["mid",mid],["top",top],["slow_boss",slow_boss],["empty",{}]]:
		result["evaluate_"+String(pair[0])] = items(Badges.evaluate(badges,pair[1]))
	var rows: Array = [
		{"id":"b","name":"11111 가","date":"2026-01-02T10:00:00","score":5,"time":1.0,"badges":{"score":5,"kills":5}},
		{"id":"a","name":"22222 나","date":"2026-01-01T10:00:00","score":5,"time":1.0,"badges":{"score":5}},
		{"id":"c","name":"11111 가","date":"2026-01-03T10:00:00","score":5,"time":1.0,"badges":{"score":5,"combo":5}},
		{"id":"d","name":"33333 다","date":"2026-01-03T10:00:00","score":5,"time":1.0,"badges":{"kills":4,"level":5}},
		{"id":"f","name":"55555 마","date":"2026-01-03T10:00:00","score":5,"time":1.0,"badges":{"level":5}},
		{"id":"e","name":"44444 라","date":"","score":5,"time":1.0,"badges":null}]
	var current := {"score":5,"kills":5,"combo":5,"level":5,"rush":4}
	for who: String in ["22222 나","11111 가","33333 다","55555 마","99999 새"]:
		result["red_orders_"+who.split(" ")[0]] = items(Badges.assign_red_orders(badges,current,rows,who))
	result.red_orders_no_rows = items(Badges.assign_red_orders(badges,current,[],"99999 새"))
	result.red_orders_no_special = items(Badges.assign_red_orders(badges,{"score":4},rows,"22222 나"))
	# counters
	var s := quiet(); s.hp = 100.0; s.shield = 25.0; s.stats.shield = 25.0
	var series: Array = []
	var snap := func() -> void: series.append([s.damage_taken,s.shield_absorbed,s.hits_taken,s.phase_blocks,s.combo_breaks,s.combo,s.hp,s.shield])
	s.combo = 3
	s.hurt(10.0); snap.call()
	s.invincible = 0; s.hurt(40.0); snap.call()
	s.invincible = 0; s.hurt(30.0); snap.call()
	s.invincible = 0; s.hurt(5.0); snap.call()
	s.invincible = 0; s.phase_charges = 1; s.combo = 4; s.hurt(50.0); snap.call()
	s.invincible = 0; s.combo_guards = 1; s.hurt(7.5); snap.call()
	s.invincible = 0; s.hurt(2.5); snap.call()
	result.hurt_counters = series
	s = quiet(); s.hp = 50.0; s.stats.regen = 2.0; s.invincible = 100
	for i in 60: tick(s,1.0/60)
	result.heal_regen = [s.healed,s.hp]
	s = quiet(); s.hp = 99.5; s.stats.regen = 5.0
	tick(s,1.0)
	result.heal_regen_capped = [s.healed,s.hp]
	s = quiet(); s.hp = 90.0
	Effects.collect(s,"repair"); Effects.collect(s,"repair")
	result.heal_repair = [s.healed,s.hp]
	s = quiet(); s.hp = 50.0; s.stats.leech = 3
	var t := enemy(s,-240,60); s.fire_bullet(t.pos,Vector2.RIGHT,10.0); tick(s)
	result.heal_leech = [s.healed,s.hp]
	s = quiet(); s.hp = 95.0
	t = enemy(s,-240,60,1.0,24); s.fire_bullet(t.pos,Vector2.RIGHT,10.0); tick(s)
	result.heal_treasure = [s.healed,s.hp]
	s = quiet(); s.hp = 50.0; s.stats.creation = 1
	t = enemy(s,-240,60); s.fire_bullet(t.pos,Vector2.RIGHT,10.0); tick(s)
	result.heal_creation = [s.healed,s.hp]
	s = quiet(); s.level = 30; s.hp = 40.0
	take(s,card("heart"))
	for c: Dictionary in catalog.upgrades:
		if String(c.effect) == "hp":
			take(s,c)
			break
	result.heal_cards_do_not_count = [s.healed,s.hp]
	s = quiet(); s.hp = 3.0; s.stats.revive = 1
	s.hurt(50.0)
	result.heal_revive_does_not_count = [s.healed,s.hp,s.damage_taken,s.hits_taken]
	s = quiet(100.0)
	for kind: int in [0,0,3,26,12]: enemy(s,-400+5*s.enemies.size(),150+40*s.enemies.size(),1.0,kind)
	for e: Dictionary in s.enemies.duplicate(): s.fire_bullet(e.pos,Vector2.RIGHT,10.0)
	tick(s)
	result.kills_by_kind = [items(s.kills_by_kind),s.rush_kills,s.kills,s.mid_boss_time,s.final_boss_time]
	for row: Array in [[13,180.0,221.5],[14,341.5,400.25]]:
		s = quiet(float(row[2])); s.mid_boss_spawned = false; s.final_boss_spawned = false
		if int(row[0]) == 13: s.mid_boss_started_at = row[1]
		else: s.final_boss_started_at = row[1]
		var b: Dictionary = s.spawn_enemy(at(-300,100),int(row[0]))
		b.speed = 0; b.velocity = Vector2.ZERO; b.hp = 1; b.attack = 100
		b.special_timer = INF; b.summon_timer = INF; b.mid_barrage_timer = INF
		if int(row[0]) == 14: b.phase = 3
		s.fire_bullet(b.pos,Vector2.RIGHT,10.0); tick(s)
		result["boss_time_%d" % int(row[0])] = [s.mid_boss_time,s.final_boss_time,items(s.kills_by_kind),s.rush_kills]
	s = quiet(); s.stats.xp = 0.5
	s.gems.append({"pos":at(10,0),"value":10,"velocity":Vector2.ZERO,"attract":0.0})
	s.gems.append({"pos":at(-10,0),"value":4,"velocity":Vector2.ZERO,"attract":0.0})
	tick(s)
	result.xp_gained = [s.xp_gained,s.orbs_collected,s.xp]
	s = quiet(); s.level = 30
	for c: Dictionary in [by_tier(0)[0],by_tier(3)[0],by_tier(4)[0],by_tier(4)[1],by_tier(5)[0],by_tier(6)[0]]: take(s,c)
	s.cards.assign([card("special_combo")]); s.special_draw = true; s.chest_choices = true
	s.apply_special(0); s.apply_special(0)
	var stages := 0
	for count: Variant in s.owned.values(): stages += int(count)
	result.high_cards = [s.high_cards,stages,s.owned.size()]
	s = quiet(); s.level = 3
	for i in 3:
		s.cards.clear(); s.xp = s.next_xp; tick(s)
	result.draw_count = [s.draw_count,s.level]
	# run metrics and saved record
	var tiers := {}
	for c: Dictionary in catalog.upgrades: tiers[c.id] = int(c.tier)
	s = staged()
	result.run_metrics = items(Badges.run_metrics(s))
	result.run_badges = items(Badges.evaluate(badges,Badges.run_metrics(s)))
	var saved := record(s,"12345","  홍길동 ",rows,badges,tiers)
	result.record_participant = [saved[0]]
	var meta_rows: Array = []
	var meta: Dictionary = saved[1]
	var keys: Array = meta.keys(); keys.sort()
	for key: String in keys: meta_rows.append([key,items(meta[key]) if meta[key] is Dictionary else meta[key]])
	result.record_meta = meta_rows
	var second := staged(); second.score = 300000; second.max_combo = 2000
	saved = record(second,"11111","가",rows,badges,tiers)
	result.record_meta_with_orders = [saved[0],items(saved[1].badges),items(saved[1].badge_orders)]
	# result and ranking screens (logic only)
	var times: Array = []
	for v: Variant in [null,0,5.04,59.96,60,125.37,600.0,3599.99]: times.append(Report.stat_time(v))
	result.stat_time = times
	s = staged()
	s.shots_fired = 4321; s.damage_taken = 250.5; s.shield_absorbed = 99.5; s.hits_taken = 17; s.phase_blocks = 2
	s.combo_breaks = 3; s.xp_gained = 5432.5; s.orbs_collected = 210; s.kills_by_kind = {0:40,3:55,12:55,1:7}
	s.max_hp = 325.0; s.stats.shield = 60.0; s.final_boss_time = 131.25
	result.result_stat_groups = Report.result_stat_groups(s,catalog,Badges.evaluate(badges,Badges.run_metrics(s)))
	s = quiet(0.0)
	result.result_stat_groups_empty_run = Report.result_stat_groups(s,catalog,Badges.evaluate(badges,Badges.run_metrics(s)))
	var rank_rows: Array = [
		{"id":"r1","name":"A","score":500,"time":100.0,"level":5,"date":"2026-01-01T10:00:00","badges":{"score":1,"mid_speed":3,"survival":0},"mid_boss_time":60.0},
		{"id":"r2","name":"B","score":900,"time":50.0,"level":9,"date":"2026-01-02T10:00:00","badges":{"score":2,"mid_speed":5,"survival":0},"mid_boss_time":25.0},
		{"id":"r3","name":"C","score":900,"time":40.0,"level":9,"date":"2026-01-03T10:00:00","badges":{"score":2,"mid_speed":5,"survival":0},"mid_boss_time":29.0},
		{"id":"r4","name":"D","score":900,"time":40.0,"level":12,"date":"2026-01-01T09:00:00"},
		{"id":"r5","name":"E","score":100,"time":400.0,"level":2,"date":"2026-01-05T10:00:00","badges":{},"mid_boss_time":null},
		{"id":"r6","name":"F","score":100,"time":400.0,"level":2,"date":"2026-01-04T10:00:00","badges":{"score":0,"mid_speed":0,"survival":2}},
		{"id":"r7","name":"G","score":0,"time":0.0,"date":""}]
	var order_of := func(sorted_rows: Array) -> Array:
		var out: Array = []
		for row: Dictionary in sorted_rows: out.append(row.id)
		return out
	for tab in 3: result["ranking_tab_%d" % tab] = order_of.call(Report.ranking_rows(rank_rows,tab,badges))
	for index in badges.size(): result["ranking_badge_"+String(badges[index].id)] = order_of.call(Report.ranking_rows(rank_rows,3,badges,index))
	var fallbacks: Array = []
	var specials: Array = []
	for row: Dictionary in rank_rows:
		fallbacks.append(items(Badges.row_badges(badges,row)))
		specials.append(Badges.row_has_special(badges,row))
	result.row_badges_fallback = fallbacks
	result.row_has_special = specials
	var flow := ResultFlow.new()
	var stub := StubStore.new()
	var played := quiet(0.0)
	flow.prepare(played,badges)
	var trace: Array = []
	var press := func(clock: float, id: Variant = null, player: Variant = null) -> void:
		if id != null: flow.set_student_id(String(id))
		if player != null: flow.set_player_name(String(player))
		var outcome: String = flow.action(clock,played,stub,catalog)
		trace.append([flow.page,flow.input_stage,flow.message,flow.saved,"menu" if outcome == "menu" else "result"])
	press.call(0.0)
	press.call(0.1)
	press.call(0.5)
	press.call(1.0,"1234")
	press.call(1.5,"12345")
	press.call(1.6)
	press.call(2.0)
	press.call(2.5,null,"   ")
	press.call(3.0,null,"홍길동")
	press.call(3.1)
	press.call(3.5)
	result.result_action_trace = trace
	print("EVENT_META_SNAPSHOT:"+JSON.stringify(result))
	quit()
