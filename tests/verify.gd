extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const BossPatterns = preload("res://scripts/combat/boss_patterns.gd")
const Ultimates = preload("res://scripts/core/ultimates.gd")
const CardValue = preload("res://scripts/core/card_value.gd")
const HitNumbers = preload("res://scripts/ui/hit_numbers.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
var catalog: Dictionary
var fails := 0

func ok(cond: bool, name: String, extra := "") -> void:
	print(("PASS " if cond else "FAIL ") + name + ("  " + extra if extra != "" else ""))
	if not cond: fails += 1

func fresh(ship := "orion") -> RefCounted:
	var s = State.new(); s.setup(catalog, 7); s.apply_ship(ship); return s

func _init() -> void:
	catalog = JSON.parse_string(FileAccess.get_file_as_string("res://data/source_catalog.json"))
	# 1 mid boss
	ok(not (24 in BossPatterns.PHASE_PATTERNS[13][2]), "중간보스 2페이즈 돌파 파도 제거")
	ok(not (25 in BossPatterns.PHASE_PATTERNS[14][2]) and not (25 in BossPatterns.PHASE_PATTERNS[14][3]), "최종보스 수렴 고리 제거 (2026-10-23)")
	# 2 luck roulette
	var s = fresh()
	s.level = 9; s.xp = s.next_xp + 1; s._check_level()
	ok(s.level == 10 and not s.luck_roulette and not s.cards.is_empty(), "10레벨 일반 뽑기 (x10 없음)")
	# 3 caps
	s = fresh()
	for i in 30:
		if s.has_spawn_slot(): s.spawn_enemy()
	ok(s.enemies.size() == 10, "일반 운석 최대 10", str(s.enemies.size()))
	for i in 30: s.queue_temporal_summon(Vector2(640, 360))
	ok(s.temporal_summons.size() == 10, "소환 최대 10", str(s.temporal_summons.size()))
	s.spawning = false
	var m = s.spawn_enemy(Vector2(200, 600), 1); m.hatchling = true; m.speed = 0.0
	var t := 0.0
	while m.hp > 0 and t < 5.0:
		s.tick(1.0 / 60, Vector2.ZERO, Vector2(640, 100), false); s.invincible = 99; t += 1.0 / 60
	ok(m.hp <= 0 and t <= 3.1, "소환체 3초 후 자동 사망", "%.2fs" % t)
	ok(State.ORDINARY_XP_BONUS == 1.5, "운석 경험치 x1.5")
	# 4 ult
	ok(Ultimates.PASSIVE_RATE == 1.4 and is_equal_approx(Ultimates.KILL_CHARGE, 0.42) and Ultimates.BOSS_CHARGE == 25.0, "궁극기 충전 시간x2 / 처치30% / 보스100%")
	s = fresh(); s.ult_charge = 0; s.spawning = false
	for i in 600: s.tick(1.0 / 60, Vector2.ZERO, Vector2(640, 100), false); s.invincible = 99
	ok(absf(s.ult_charge - 14.0 * s.Ultimates.charge_rate(s.ship_id)) < 0.5, "10초 시간 충전 = 14 (적 없음)", "%.1f kills=%d" % [s.ult_charge, s.kills])
	# 5 ships
	var want := {"orion": [150, 75, 10], "titan": [200, 100, 7], "flare": [85, 20, 8], "splitter": [70, 20, 5], "swift": [85, 25, 8], "piercer": [100, 25, 20]}
	for id in want:
		var q = fresh(id)
		var crit := roundi((0.05 + q.stat("crit")) * 100)
		ok(int(q.max_hp) == want[id][0] and int(q.stat("shield")) == want[id][1] and crit == want[id][2], "기체 %s 체력/보호막/치명" % id, "%d/%d/%d%%" % [q.max_hp, q.stat("shield"), crit])
	# 6 orion wave
	s = fresh("orion")
	for i in 120: s.tick(1.0 / 60, Vector2(1, 0), Vector2(640, 100), false)
	var e = s.spawn_enemy(s.player + Vector2(60, 0), 2); e.hp = 5000; e.max_hp = 5000
	var start: Vector2 = s.player
	s.ult_charge = 100; s.try_ultimate()
	var expect: float = s.attack_damage() * s.Ultimates.REWIND_WAVE_DAMAGE / 7.0
	ok(absf((5000 - e.hp) - expect) < 2.0 and Vector2(e.pos).distance_to(start) > 200 and float(e.rewind_slow_until) > s.elapsed, "역행 출발 충격파 피해/밀치기/감속", "%.0f dmg" % (5000 - e.hp))
	var b = s.spawn_enemy(s.rewind_log[0].pos + Vector2(0, 40), 2)
	for i in 45: s.tick(1.0 / 60, Vector2.ZERO, Vector2(640, 100), false)
	ok(float(b.get("rewind_slow_until", -1)) > s.elapsed, "역행 도착 충격파")
	# 7 boomerang
	s = fresh(); s.stats.perk_boomerang = 1.0
	s.fire_bullet(Vector2(640, 360), Vector2.RIGHT, 5.0)
	var bul: Dictionary = s.bullets[0]
	var maxx := 0.0; var back := false
	for i in 600:
		s.tick(1.0 / 60, Vector2.ZERO, Vector2(640, 100), false); s.invincible = 99
		if not s.bullets.has(bul): back = true; break
		maxx = maxf(maxx, bul.pos.x)
	ok(maxx > 1230 and back, "돌아오는 탄: 화면 끝까지 갔다가 귀환", "max x %.0f" % maxx)
	# 8 hit numbers follow
	var h = HitNumbers.new()
	h.add(Vector2(100, 100), 3, "burn", 5, false)
	var rec = h.add(Vector2(300, 200), 3, "burn", 5, false)
	ok(Vector2(rec.pos).distance_to(Vector2(300, 200)) < 30, "화염 피해 숫자가 대상을 따라감")
	# 9 perks
	s = fresh()
	ok(s.perk_choices().is_empty(), "게이지 전에는 특전 없음")
	s.perk_gauge = 999999; s.perk_gauge = float(s.PERK_COSTS[0])
	var tier: int = s.perk_tier
	ok(s.perk_choices().size() == 2 and s.cards.is_empty(), "게이지 차면 특전 2개, 게임 안 멈춤")
	ok(s.take_perk(0) and s.perk_tier == tier + 1 and s.perks.size() == 1, "특전 선택 적용")
	# 10 new cards
	s = fresh("orion")
	var a0: float = s.attack_damage()
	s.stats.flat_damage = 2.0
	ok(absf(s.attack_damage() / a0 - (s.default_base_damage + 2.0) / s.default_base_damage) < 0.01, "탄두 강화: 기본 공격력 +2")
	var ids := {}
	for c in catalog.upgrades: ids[c.id] = c
	ok(ids.has("lethal_1") and ids.lethal_1.effect == "crit_dmg", "치명 강화 카드 존재")
	var gone := ["pulse_cell","charge_core","reactor","aim_module","stellar_drive","bastion","thermal","glacier","gravity_well","vacuum","alloy","medbay","lucky_constellation","star_luck","vanguard","flare"]
	var any := false
	for g in gone: any = any or ids.has(g)
	ok(not any, "중복 카드 16장 제거", "%d장" % catalog.upgrades.size())
	var rx := RegEx.create_from_string("\\d\\.\\d+%")
	var dec := []
	for c in catalog.upgrades:
		if rx.search(String(c.description)) != null: dec.append(c.id)
	ok(dec.is_empty(), "카드 설명에 소수점 % 없음", str(dec))
	# 11 screen-wide nerf
	ok(Effects.PERIODS.judgment == 8.0 and Effects.STORM_RATE == 0.25 and Effects.SINGULARITY_HIT == 12.0, "화면 전체 피해 너프")
	# 12 card value on every card x ship
	var errs := 0; var rec_ok := true
	for id in want:
		var q = fresh(id)
		for c in q.pool:
			var r := CardValue.evaluate(q, c)
			if not r.has("score") or is_nan(float(r.score)): errs += 1
		var adv := CardValue.recommend(q, q.pool.slice(0, 3))
		rec_ok = rec_ok and adv.results.size() == 3
	ok(errs == 0 and rec_ok, "카드 추천 계산: 6기체 x 전체 카드")
	print("TOTAL_FAILS %d" % fails)
	quit()
