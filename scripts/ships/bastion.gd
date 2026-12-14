extends "res://scripts/ships/ship_module.gd"
## 캐슬러 (id: bastion — Luxury 10,000 Coin Ship, 소환 속성 / 타워 디펜스·듀얼 궁극기 시즈형):
## - Weak main gun (MAIN_DMG=0.34): gameplay revolves around building & orchestrating a 12-tower fortress!
## - Regular Towers (max 8; start with 1 + gain +1 every 60s; 5 types: gun/frost/zone/chain/heal — no per-type limit).
## - Ultimate Towers (max 4 permanent; 3 types: inferno railgun / EMP zap / aegis bunker — no per-type limit).
## - Right-Click enters Build Mode (30% time slow in Solo, 100% in MP, darkened spotlight overlay):
##     Left-Click = place (blocks click-move), Right-Click empty = cycle type, Right-Click on tower = delete & refund 100%,
##     ESC or top [취소] button = cancel without opening pause menu.
## - Mouse Wheel (or V) toggles Ultimate Mode: [0: 궤도 요새화 (all towers supercharged + nearest-neighbor Electric Fences)]
##   <-> [1: 궁 포탑 건설 (SPACE enters Ult Build Mode without spending ult charge until placed!)].

const MAIN_RATE := 1.25
const MAIN_DMG := 0.34
const REG_CAP := 8
const ULT_CAP := 4
const TOWER_GRANT_INTERVAL := 60.0
const LINK_RANGE := 360.0
const LINK_TICK := 0.22
const LINK_DMG := 0.55
const HOVER_DELETE_R := 30.0
const AEGIS_SU_RANGE := 165.0

const ULT_TIME := 6.0
const REVIVE_RECHARGE := 120.0
const REVIVE_HEALTH := 0.5

const REG_TYPES := ["gun", "frost", "zone", "chain", "heal"]
const ULT_TYPES := ["inferno", "emp", "bunker"]

const TOWER_INFO := {
	"gun": {"name": "사격 포탑", "range": 360.0, "color": Color("40dfe8"), "desc": "고속 단일 사격 (강화 궁: 쌍열 고속 연사)"},
	"frost": {"name": "빙결 포탑", "range": 310.0, "color": Color("7fe0ff"), "desc": "냉기 감속탄 (강화 궁: 광역 완전 빙결)"},
	"zone": {"name": "장판 포탑", "range": 135.0, "color": Color("ff8a3c"), "desc": "주변 지속 피해 장판 (강화 궁: 범위·화상 2.5배)"},
	"chain": {"name": "연쇄 포탑", "range": 330.0, "color": Color("ffe45c"), "desc": "3대상 연쇄 번개 (강화 궁: 6대상 무감쇠)"},
	"heal": {"name": "회복 포탑", "range": 185.0, "color": Color("52f497"), "desc": "아군 체력 지속 회복 (강화 궁: 2배+보호막)"},
	"inferno": {"name": "인페르노 타워", "range": 460.0, "color": Color("ff5247"), "desc": "단일 집중 가열 1→6.5배 (강화 궁: 관통·2.5배 가열)"},
	"emp": {"name": "EMP 감전 타워", "range": 260.0, "color": Color("7a9dff"), "desc": "광역 감전+행동 캔슬 (강화 궁: 주기 2배·범위 확대)"},
	"bunker": {"name": "이지스 벙커", "range": 210.0, "color": Color("6be6ff"), "desc": "적 탄환 요격 + 보호막 대기시간 1/2·회복 2.5배"},
}

const EXCLUDED := ["rebound"]
const KIT := {"excluded_effects": EXCLUDED}

var turrets: Array[Dictionary] = [] # regular towers: [{pos, kind, cd, angle}]
var ult_turrets: Array[Dictionary] = [] # permanent ult towers: [{pos, kind, cd, angle, target_id, ramp, tick_cd}]
var beam_fx: Array[Dictionary] = [] # [{from, to, color, width, life, max_life}]
var regular_stock := 1 # starts with 1 tower ready!
var regular_earned := 1 # total regular towers granted so far (1 + 1 every 60s up to cap)
var ult_stock := 0 # refunded ult towers (free re-placement)
var grant_timer := TOWER_GRANT_INTERVAL
var build_mode := 0 # 0=off, 1=regular build mode, 2=ult build mode (charge not spent yet!)
var ult_mode := 0 # 0=궤도 요새화 (buff), 1=궁 포탑 건설
var reg_idx := 0
var ult_idx := 0

var _main_cd := 0.0
var _link_tick := 0.0
var ult_time := 0.0
var ult_total_time := ULT_TIME
var _revive_ready_at := -999.0
var _revive_due := false

func _su(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func own_gun() -> bool:
	return true

func excluded(card: Dictionary) -> bool:
	return String(card.get("effect", "")) in EXCLUDED

func has_ultimate() -> bool:
	return true

func _regular_cap() -> int:
	return REG_CAP + (2 if _su("su_bastion_network") else 0) + int(s.meta_trait("mech_turret_cap"))

func _link_range() -> float:
	return (460.0 if _su("su_bastion_network") else LINK_RANGE) * (1.0 + float(s.meta_trait("mech_link_range")))

func _summon_mult() -> float:
	return 1.0 + 0.01 * float(s.stat("summon_dmg")) + 0.15 * float(s.stat("summon_power")) + float(s.meta_trait("summon_dmg"))

func _all_towers() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	all.append_array(turrets)
	all.append_array(ult_turrets)
	return all

## Nearest-neighbor electric fence links (ONLY active during 궤도 요새화 Ultimate!).
func _active_links() -> Array[Array]:
	if ult_time <= 0.0: return []
	var all := _all_towers()
	var n := all.size()
	if n < 2: return []
	var lr := _link_range()
	var lr2 := lr * lr
	var seen := {}
	var links: Array[Array] = []
	for i in n:
		var a := Vector2(all[i].pos)
		var cands: Array[Array] = []
		for j in n:
			if i == j: continue
			var d2 := a.distance_squared_to(Vector2(all[j].pos))
			if d2 <= lr2:
				cands.append([d2, j])
		cands.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
		for k in mini(2, cands.size()):
			var j := int(cands[k][1])
			var key := "%d:%d" % [mini(i, j), maxi(i, j)]
			if seen.has(key): continue
			seen[key] = true
			links.append([a, Vector2(all[j].pos)])
	return links

func _in_any_bunker() -> bool:
	if ult_turrets.is_empty(): return false
	var p := Vector2(s.player)
	var r := 300.0 if ult_time > 0.0 else 210.0
	var r2 := r * r
	for t: Dictionary in ult_turrets:
		if String(t.kind) == "bunker" and p.distance_squared_to(Vector2(t.pos)) <= r2:
			return true
	return false

## Non-stacking Bunker buff: 2x faster shield recovery lockout (0.5x time).
func shield_lock_factor() -> float:
	return 0.5 if _in_any_bunker() else 1.0

## Non-stacking Bunker buff: 2.5x shield regen rate (3.5x during 궤도 요새화).
func shield_regen_factor() -> float:
	if not _in_any_bunker(): return 1.0
	return 3.5 if ult_time > 0.0 else 2.5

func on_damage_taken_scale() -> float:
	if _su("su_bastion_aegis"):
		var p := Vector2(s.player)
		for t: Dictionary in _all_towers():
			if p.distance_squared_to(Vector2(t.pos)) <= AEGIS_SU_RANGE * AEGIS_SU_RANGE:
				return 0.75
	return 1.0

# --- Build Mode & Dual Ultimate Controls ---------------------------------------------------------

func is_build_mode() -> bool:
	return build_mode != 0

func cancel_build_mode() -> bool:
	if build_mode == 0: return false
	build_mode = 0
	return true

func build_time_scale(is_multiplayer: bool) -> float:
	if build_mode != 0 and not is_multiplayer:
		return 0.30
	return 1.0

func _selected_kind() -> String:
	return String(ULT_TYPES[ult_idx % ULT_TYPES.size()]) if build_mode == 2 else String(REG_TYPES[reg_idx % REG_TYPES.size()])

func build_status_text() -> String:
	if build_mode == 0: return ""
	var k := _selected_kind()
	var info: Dictionary = TOWER_INFO.get(k, {})
	if build_mode == 2:
		var stock_txt := ("반환 보유 %d" % ult_stock) if ult_stock > 0 else "궁극기 1회 소모 (설치 시 차감)"
		return "★ 궁 포탑 건설 [%s] · %s (%d/%d) · 좌클 설치 · 우클 종류변경/포탑위 삭제 · ESC 취소" % [
			String(info.get("name", k)), stock_txt, ult_turrets.size(), ULT_CAP]
	return "🏗 건설 모드 [%s] · 설치 가능 %d (총 %d/%d) · 좌클 설치 · 우클 종류변경/포탑위 삭제 · ESC 취소" % [
		String(info.get("name", k)), regular_stock, turrets.size(), _regular_cap()]

func hud_mode_badge() -> String:
	var mode_s := "⚡ 강화 궁 (궤도 요새화)" if ult_mode == 0 else "🏗 궁 포탑 건설 (%d/%d)" % [ult_turrets.size(), ULT_CAP]
	var next_s := ("+1까지 %ds" % ceili(grant_timer)) if regular_earned < _regular_cap() else "MAX"
	var u_ref := (" · 궁반환 %d" % ult_stock) if ult_stock > 0 else ""
	return "휠/V 전환: %s | 일반 포탑 %d/%d (대기 %d · %s)%s" % [
		mode_s, turrets.size(), _regular_cap(), regular_stock, next_s, u_ref]

func on_mouse_wheel(dir: int) -> bool:
	if s.dying or s.over: return false
	var step := 1 if dir >= 0 else -1
	if build_mode == 1:
		reg_idx = posmod(reg_idx + step, REG_TYPES.size())
		return true
	if build_mode == 2:
		ult_idx = posmod(ult_idx + step, ULT_TYPES.size())
		return true
	ult_mode = 1 - ult_mode
	return true

func on_ult_pressed() -> bool:
	if s.dying or s.over: return false
	if ult_mode == 1:
		if build_mode == 2:
			build_mode = 0
			return true
		if ult_stock > 0 or s.ult_ready():
			build_mode = 2
			s.destination = Vector2.INF
			return true
		return false
	# ult_mode == 0: close build mode if open and let RunState.try_ultimate() fire 궤도 요새화!
	build_mode = 0
	return false

func _find_tower_at(at: Vector2) -> Dictionary:
	var best_r2 := HOVER_DELETE_R * HOVER_DELETE_R
	var hit := {}
	for i in ult_turrets.size():
		var d2 := at.distance_squared_to(Vector2(ult_turrets[i].pos))
		if d2 <= best_r2:
			best_r2 = d2
			hit = {"ult": true, "idx": i, "tower": ult_turrets[i]}
	for i in turrets.size():
		var d2 := at.distance_squared_to(Vector2(turrets[i].pos))
		if d2 <= best_r2:
			best_r2 = d2
			hit = {"ult": false, "idx": i, "tower": turrets[i]}
	return hit

func _on_tower_placed_fx(p: Vector2) -> void:
	s.effect.emit("gravity", p, Vector2.ZERO, 36.0)
	if float(s.stat("perk_bastion_20b")) > 0.0:
		var max_sh := float(s.stat("shield"))
		if max_sh > 0.0: s.shield = minf(max_sh, float(s.shield) + 6.0)
		var wdmg := float(s.attack_damage()) * 1.40
		s.effect.emit("blast", p, Vector2.ZERO, 120.0)
		for e: Dictionary in s.enemies.duplicate():
			if float(e.hp) <= 0.0: continue
			if p.distance_to(Vector2(e.pos)) <= 120.0 + float(e.radius):
				s.Effects.hit(s, "perk_bastion_20b", e, wdmg, true, true, "blast")

## Right-Click: enters Build Mode, OR inside Build Mode deletes hovered tower (refunding it!) / cycles tower type.
func ship_action(at: Vector2) -> bool:
	if s.dying or s.over: return false
	if build_mode == 0:
		build_mode = 1
		s.destination = Vector2.INF
		return true
	var hovered := _find_tower_at(at)
	if not hovered.is_empty():
		var idx := int(hovered.idx)
		if bool(hovered.ult):
			ult_turrets.remove_at(idx)
			ult_stock += 1
		else:
			turrets.remove_at(idx)
			regular_stock += 1
		s.effect.emit("spark", at, Vector2.ZERO, 24.0)
		return true
	if build_mode == 1:
		reg_idx = (reg_idx + 1) % REG_TYPES.size()
	else:
		ult_idx = (ult_idx + 1) % ULT_TYPES.size()
	return true

## Left-Click in Build Mode: places tower at cursor & blocks click-movement!
func field_click(at: Vector2) -> bool:
	if build_mode == 0: return false
	var bounds: Rect2 = s.player_bounds()
	var p := at.clamp(bounds.position + Vector2(20, 20), bounds.end - Vector2(20, 20))
	if build_mode == 1:
		if regular_stock <= 0:
			return true
		var kind := String(REG_TYPES[reg_idx % REG_TYPES.size()])
		if turrets.size() >= _regular_cap():
			turrets.pop_front()
		turrets.append({"pos": p, "kind": kind, "cd": 0.12, "angle": -PI * 0.5})
		regular_stock -= 1
		_on_tower_placed_fx(p)
		s.event.emit("drone")
		if regular_stock <= 0:
			build_mode = 0
		return true
	# build_mode == 2 (Ultimate Tower placement)
	var ukind := String(ULT_TYPES[ult_idx % ULT_TYPES.size()])
	if ult_stock > 0:
		ult_stock -= 1
	elif s.ult_ready():
		s.ult_charge = 0.0
		s.ult_uses += 1
		s.event.emit("ultimate")
		s.event.emit("ultimate_bastion")
	else:
		build_mode = 0
		return true
	if ult_turrets.size() >= ULT_CAP:
		ult_turrets.pop_front()
	ult_turrets.append({"pos": p, "kind": ukind, "cd": 0.15, "angle": -PI * 0.5, "target_id": 0, "ramp": 0.0, "tick_cd": 0.0})
	_on_tower_placed_fx(p)
	s.effect.emit("ultimate", p, Vector2.ZERO, 140.0)
	build_mode = 0
	return true

# --- Main Gun & Tower Combat Step ----------------------------------------------------------------

func fire(target: Dictionary, dt: float) -> void:
	_main_cd -= dt
	if _main_cd > 0.0: return
	var rf := maxf(0.3, float(s.rate_scale()) * float(s.Synergy.crisis_rate(s)))
	_main_cd = 1.0 / (MAIN_RATE * rf)
	var p := Vector2(s.player)
	var dir := p.direction_to(Vector2(target.pos))
	if dir.length_squared() < 0.001: dir = Vector2(s.aim)
	if dir.length_squared() < 0.001: dir = Vector2.UP
	dir = dir.normalized()
	s.aim = dir
	var crit: bool = s.rng.randf() < minf(1.0, 0.05 + float(s.stat("crit")))
	var dmg := float(s.attack_damage()) * MAIN_DMG * ((2.0 + 0.01 * float(s.stat("crit_dmg"))) if crit else 1.0)
	s.fire_bullet(p + dir * 18.0, dir, dmg, int(target.get("id", 0)), false, crit)
	s.event.emit("shoot")

func _nearest_enemy(from: Vector2, max_r: float) -> Dictionary:
	var best: Dictionary = {}
	var best_d := max_r * max_r
	for e: Dictionary in s.enemies:
		if float(e.hp) <= 0.0 or bool(e.get("untargetable", false)) or s.Hack.is_hacked(e): continue
		var d := from.distance_squared_to(Vector2(e.pos))
		if d < best_d:
			best_d = d
			best = e
	return best

func _strongest_enemy(from: Vector2, max_r: float) -> Dictionary:
	var best: Dictionary = {}
	var best_score := -1.0
	var r2 := max_r * max_r
	for e: Dictionary in s.enemies:
		if float(e.hp) <= 0.0 or bool(e.get("untargetable", false)) or s.Hack.is_hacked(e): continue
		if from.distance_squared_to(Vector2(e.pos)) > r2: continue
		var boss_w := 3.0 if int(e.kind) in [13, 14] else 1.0
		var sc := float(e.hp) * boss_w
		if sc > best_score:
			best_score = sc
			best = e
	return best

func _enemy_by_id(eid: int) -> Dictionary:
	if eid <= 0: return {}
	for e: Dictionary in s.enemies:
		if int(e.id) == eid and float(e.hp) > 0.0 and not bool(e.get("untargetable", false)):
			return e
	return {}

func step(dt: float) -> void:
	if _revive_due and not s.dying and not s.over:
		_revive_due = false
		s.hostile.clear()
		var max_sh := float(s.stat("shield"))
		if max_sh > 0.0: s.shield = max_sh
		for k in 3:
			if turrets.size() >= _regular_cap(): break
			var ang := float(k) * TAU / 3.0
			var pos := (Vector2(s.player) + Vector2.from_angle(ang) * 95.0).clamp(s.player_bounds().position + Vector2(20, 20), s.player_bounds().end - Vector2(20, 20))
			turrets.append({"pos": pos, "kind": "gun", "cd": 0.1, "angle": ang})
		s.effect.emit("ultimate", s.player, Vector2.ZERO, 180.0)

	# Grant +1 regular tower every 60s (45s with SU1) up to cap
	if not s.dying and regular_earned < _regular_cap():
		var interval := TOWER_GRANT_INTERVAL * (0.75 if _su("su_bastion_rapid") else 1.0)
		grant_timer -= dt
		if grant_timer <= 0.0:
			grant_timer += interval
			regular_earned += 1
			regular_stock += 1
			s.effect.emit("buff", s.player, Vector2.ZERO, 40.0)

	# SU3 Aegis shield regen near any tower
	if _su("su_bastion_aegis") and not s.dying:
		var p := Vector2(s.player)
		for t: Dictionary in _all_towers():
			if p.distance_squared_to(Vector2(t.pos)) <= AEGIS_SU_RANGE * AEGIS_SU_RANGE:
				var max_sh := float(s.stat("shield"))
				if max_sh > 0.0 and float(s.shield_lock) <= 0.0:
					s.shield = minf(max_sh, float(s.shield) + 2.5 * dt)
				break

	# SU5: All towers intercept very close enemy bullets (36px)
	if _su("su_bastion_siege") and not s.hostile.is_empty():
		var all_t := _all_towers()
		if not all_t.is_empty():
			for i in range(s.hostile.size() - 1, -1, -1):
				var hp_pos := Vector2(s.hostile[i].pos)
				for t: Dictionary in all_t:
					if hp_pos.distance_squared_to(Vector2(t.pos)) <= 36.0 * 36.0:
						s.effect.emit("spark", hp_pos, Vector2.ZERO, 10.0)
						s.hostile.remove_at(i)
						break

	var is_ult := ult_time > 0.0
	var links := _active_links()
	var net_bonus := (1.0 + 0.10 * float(links.size())) if _su("su_bastion_network") else 1.0
	var rate_m := maxf(0.4, float(s.rate_scale()) * (1.0 + 0.01 * float(s.stat("summon_rate"))) * (1.35 if _su("su_bastion_rapid") else 1.0) * (1.0 + float(s.meta_trait("mech_turret_rate"))))
	var dmg_m := float(s.attack_damage()) * _summon_mult() * net_bonus
	var ult_pow := 1.0 + float(s.meta_trait("ult_power"))

	# --- Step 5 Regular Tower Types ---
	for t: Dictionary in turrets:
		var tp := Vector2(t.pos)
		var kind := String(t.kind)
		t.cd = float(t.cd) - dt
		match kind:
			"gun":
				if float(t.cd) <= 0.0:
					var tgt := _nearest_enemy(tp, 360.0)
					if not tgt.is_empty():
						t.cd = 0.42 / (rate_m * (1.6 if is_ult else 1.0))
						var dir := tp.direction_to(Vector2(tgt.pos))
						t.angle = dir.angle()
						var crit: bool = (is_ult and _su("su_bastion_siege")) or s.rng.randf() < minf(1.0, 0.05 + float(s.stat("crit")))
						var c_mul := (2.0 + 0.01 * float(s.stat("crit_dmg"))) if crit else 1.0
						if float(s.stat("perk_bastion_30a")) > 0.0:
							for ang: float in [-0.07, 0.07]:
								var bto := tp + dir.rotated(ang) * 360.0
								beam_fx.append({"from": tp, "to": bto, "color": Color("40dfe8"), "width": 3.5, "life": 0.11, "max_life": 0.11})
								var bdmg := dmg_m * 0.65 * (1.4 if is_ult else 1.0) * c_mul
								for e: Dictionary in s.enemies.duplicate():
									if float(e.hp) > 0.0 and s.segment_hits(tp, bto, Vector2(e.pos), float(e.radius) + 8.0):
										s.Effects.hit(s, "drone", e, bdmg, true, true, "crit" if crit else "")
						else:
							var angles := [-0.08, 0.08] if is_ult else [0.0]
							var tdmg := dmg_m * 0.62 * (1.15 if is_ult else 1.0) * c_mul
							for ang: float in angles:
								var sd := dir.rotated(ang)
								s.fire_bullet(tp + sd * 12.0, sd, tdmg, int(tgt.id), true, crit)
			"frost":
				if float(t.cd) <= 0.0:
					var tgt := _nearest_enemy(tp, 310.0 * (1.25 if is_ult else 1.0))
					if not tgt.is_empty():
						t.cd = 0.95 / (rate_m * (1.4 if is_ult else 1.0))
						var ep := Vector2(tgt.pos)
						t.angle = tp.direction_to(ep).angle()
						var splash_r := 145.0 if is_ult else 95.0
						var fdmg := dmg_m * (0.85 if is_ult else 0.45)
						beam_fx.append({"from": tp, "to": ep, "color": Color("7fe0ff"), "width": 3.0, "life": 0.14, "max_life": 0.14})
						s.effect.emit("ice_nova", ep, Vector2.ZERO, splash_r)
						for e: Dictionary in s.enemies.duplicate():
							if float(e.hp) <= 0.0: continue
							if ep.distance_to(Vector2(e.pos)) <= splash_r + float(e.radius):
								s.Effects.hit(s, "drone", e, fdmg, true, false, "")
								e.slow_time = maxf(float(e.get("slow_time", 0.0)), 2.5)
								if is_ult and int(e.kind) not in [13, 14]:
									s.Freeze.freeze(s, e, 1.0)
			"zone":
				if float(t.cd) <= 0.0:
					t.cd = 0.30
					var zr := 185.0 if is_ult else 135.0
					var zdmg := dmg_m * 0.38 * (2.5 if is_ult else 1.0)
					for e: Dictionary in s.enemies.duplicate():
						if float(e.hp) <= 0.0: continue
						if tp.distance_to(Vector2(e.pos)) <= zr + float(e.radius):
							s.Effects.hit(s, "drone", e, zdmg, true, false, "burn" if is_ult else "")
							if is_ult:
								e.burn_time = maxf(float(e.get("burn_time", 0.0)), 2.5)
								e.burn = maxf(float(e.get("burn", 0.0)), dmg_m * 0.30)
			"chain":
				if float(t.cd) <= 0.0:
					var first := _nearest_enemy(tp, 330.0)
					if not first.is_empty():
						t.cd = 0.85 / (rate_m * (1.35 if is_ult else 1.0))
						t.angle = tp.direction_to(Vector2(first.pos)).angle()
						var hops := 6 if is_ult else 3
						var cur_p := tp
						var cur_e := first
						var hit_ids := {}
						var cdmg := dmg_m * (0.78 if is_ult else 0.52)
						for h in hops:
							if cur_e.is_empty() or float(cur_e.hp) <= 0.0: break
							var ep := Vector2(cur_e.pos)
							hit_ids[int(cur_e.id)] = true
							beam_fx.append({"from": cur_p, "to": ep, "color": Color("ffe45c"), "width": 2.8, "life": 0.14, "max_life": 0.14})
							var step_d := cdmg if is_ult else cdmg * pow(0.85, float(h))
							s.Effects.hit(s, "drone", cur_e, step_d, true, false, "shock")
							cur_p = ep
							var nxt: Dictionary = {}
							var best_d := 215.0 * 215.0
							for cand: Dictionary in s.enemies:
								if float(cand.hp) <= 0.0 or hit_ids.has(int(cand.id)): continue
								var d2 := cur_p.distance_squared_to(Vector2(cand.pos))
								if d2 < best_d:
									best_d = d2
									nxt = cand
							cur_e = nxt
			"heal":
				var hr := 265.0 if is_ult else 185.0
				if not s.dying and tp.distance_squared_to(Vector2(s.player)) <= hr * hr:
					s.heal((4.4 if is_ult else 2.2) * dt)
					if is_ult and float(s.shield_lock) <= 0.0:
						var max_sh := float(s.stat("shield"))
						if max_sh > 0.0: s.shield = minf(max_sh, float(s.shield) + 3.0 * dt)

	# --- Step 3 Permanent Ultimate Tower Types ---
	for ut: Dictionary in ult_turrets:
		var up := Vector2(ut.pos)
		var ukind := String(ut.kind)
		match ukind:
			"inferno":
				# Clash Royale Inferno Tower: locks one target and ramps damage 1.0x -> 6.5x!
				var tgt := _enemy_by_id(int(ut.get("target_id", 0)))
				var irange := 460.0 * (1.25 if is_ult else 1.0)
				if tgt.is_empty() or up.distance_to(Vector2(tgt.pos)) > irange:
					tgt = _strongest_enemy(up, irange)
					ut.target_id = int(tgt.get("id", 0)) if not tgt.is_empty() else 0
					ut.ramp = 0.0
				if not tgt.is_empty():
					var ep := Vector2(tgt.pos)
					var dir := up.direction_to(ep)
					ut.angle = dir.angle()
					var ramp_speed := (1.0 / 1.4) if is_ult else (1.0 / 3.5)
					ut.ramp = minf(1.0, float(ut.get("ramp", 0.0)) + dt * ramp_speed)
					ut.tick_cd = float(ut.get("tick_cd", 0.0)) - dt
					if float(ut.tick_cd) <= 0.0:
						ut.tick_cd = 0.15
						var r := float(ut.ramp)
						var mult := lerpf(1.0, 6.5, r * r) * ult_pow
						var crit: bool = (is_ult and _su("su_bastion_siege")) or s.rng.randf() < minf(1.0, 0.05 + float(s.stat("crit")))
						var idmg := dmg_m * 0.42 * mult * ((2.0 + 0.01 * float(s.stat("crit_dmg"))) if crit else 1.0)
						var end_p := (up + dir * (irange + 180.0)) if is_ult else ep
						beam_fx.append({"from": up, "to": end_p, "color": Color(1.0, 0.35 + 0.55 * r, 0.20 + 0.5 * r), "width": 3.0 + 9.0 * r, "life": 0.16, "max_life": 0.16})
						if is_ult:
							for e: Dictionary in (s.enemies + s.boss_cores).duplicate():
								if float(e.hp) <= 0.0: continue
								if s.segment_hits(up, end_p, Vector2(e.pos), float(e.radius) + 10.0):
									if int(e.id) < 0: s.BossSpecial.hit_core(s, e, idmg)
									else: s.Effects.hit(s, "ult", e, idmg, true, true, "crit" if crit else "burn")
						else:
							s.Effects.hit(s, "ult", tgt, idmg, true, true, "crit" if crit else "burn")
				else:
					ut.ramp = maxf(0.0, float(ut.get("ramp", 0.0)) - dt * 1.5)
			"emp":
				# Clash Royale Zap style: AoE shock damage + interrupts active attacks/dashes/windups!
				ut.cd = float(ut.cd) - dt
				if float(ut.cd) <= 0.0:
					var er := 340.0 if is_ult else 260.0
					var hit_any := false
					var edmg := dmg_m * (2.2 if is_ult else 1.35) * ult_pow
					for e: Dictionary in s.enemies.duplicate():
						if float(e.hp) <= 0.0 or bool(e.get("untargetable", false)): continue
						if up.distance_to(Vector2(e.pos)) <= er + float(e.radius):
							hit_any = true
							s.Effects.hit(s, "ult", e, edmg, true, true, "shock")
							var is_boss := int(e.kind) in [13, 14]
							if is_boss:
								e.attack = maxf(float(e.get("attack", 0.0)), 0.45)
							else:
								e.stun_time = maxf(float(e.get("stun_time", 0.0)), 0.35)
								s.ShipKits._interrupt_attacks(s, e)
					if hit_any:
						ut.cd = 1.6 if is_ult else 3.2
						s.effect.emit("wave", up, Vector2.ZERO, er)
						s.event.emit("chain")
					else:
						ut.cd = 0.20
			"bunker":
				# Auto-destroys hostile bullets inside radius (shield buffs handled via shield_lock_factor / shield_regen_factor)
				ut.cd = maxf(0.0, float(ut.cd) - dt)
				if float(ut.cd) <= 0.0 and not s.hostile.is_empty():
					var br := 300.0 if is_ult else 210.0
					var br2 := br * br
					for i in range(s.hostile.size() - 1, -1, -1):
						var hp_pos := Vector2(s.hostile[i].pos)
						if up.distance_squared_to(hp_pos) <= br2:
							beam_fx.append({"from": up, "to": hp_pos, "color": Color("6be6ff"), "width": 3.0, "life": 0.10, "max_life": 0.10})
							s.effect.emit("spark", hp_pos, Vector2.ZERO, 12.0)
							s.hostile.remove_at(i)
							ut.cd = 0.04 if is_ult else 0.14
							if is_ult:
								var nearby := _nearest_enemy(hp_pos, 180.0)
								if not nearby.is_empty():
									s.Effects.hit(s, "ult", nearby, dmg_m * 1.10 * ult_pow, true, false, "shock")
							break

	# --- Electric Fence Links (ONLY during 궤도 요새화 Ult + nearest neighbors only!) ---
	_link_tick -= dt
	if is_ult and _link_tick <= 0.0 and not links.is_empty():
		_link_tick = LINK_TICK
		var fence_m := (1.75 if _su("su_bastion_fence") else 1.0) * 2.5 * (1.0 + float(s.meta_trait("mech_fence_dmg")))
		var fdmg := dmg_m * LINK_DMG * fence_m
		for seg: Array in links:
			var a := Vector2(seg[0])
			var b := Vector2(seg[1])
			for e: Dictionary in s.enemies.duplicate():
				if float(e.hp) <= 0.0 or bool(e.get("untargetable", false)): continue
				if s.segment_hits(a, b, Vector2(e.pos), float(e.radius) + 14.0):
					s.Effects.hit(s, "ult", e, fdmg, true, true, "shock")
					if _su("su_bastion_fence"):
						e.slow_time = maxf(float(e.get("slow_time", 0.0)), 1.5)
					if float(s.stat("perk_bastion_20a")) > 0.0:
						e.vuln = maxf(float(e.get("vuln", 0.0)), 0.20)
						e.vuln_until = maxf(float(e.get("vuln_until", 0.0)), float(s.elapsed) + 2.0)

	for i in range(beam_fx.size() - 1, -1, -1):
		beam_fx[i].life = float(beam_fx[i].life) - dt
		if float(beam_fx[i].life) <= 0.0: beam_fx.remove_at(i)

func save_from_death() -> bool:
	if float(s.stat("perk_bastion_30b")) <= 0.0 or float(s.elapsed) < _revive_ready_at: return false
	_revive_ready_at = float(s.elapsed) + REVIVE_RECHARGE
	s.hp = maxf(1.0, float(s.max_hp) * REVIVE_HEALTH)
	s._revived()
	_revive_due = true
	return true

func ultimate() -> void:
	build_mode = 0
	ult_total_time = 8.0 if _su("su_bastion_siege") else ULT_TIME
	ult_time = ult_total_time
	s.effect.emit("ultimate", s.player, Vector2.ZERO, 240.0)

func step_ultimate(dt: float) -> void:
	if ult_time > 0.0:
		ult_time = maxf(0.0, ult_time - dt)

func ult_left() -> float:
	return ult_time

func ult_total() -> float:
	return ult_total_time

# --- World Drawing & Darkened Build Mode Spotlight Overlay ---------------------------------------

func draw_ground(canvas: Node2D) -> void:
	var is_ult := ult_time > 0.0
	# Subtle range rings for zone / heal / bunker / emp towers
	for t: Dictionary in turrets:
		var tp := Vector2(t.pos)
		var k := String(t.kind)
		if k == "zone":
			var zr := 185.0 if is_ult else 135.0
			canvas.draw_circle(tp, zr, Color(1.0, 0.48, 0.18, 0.14 if is_ult else 0.08))
			canvas.draw_arc(tp, zr, 0.0, TAU, 36, Color(1.0, 0.60, 0.25, 0.55 if is_ult else 0.30), 2.0, true)
		elif k == "heal":
			var hr := 265.0 if is_ult else 185.0
			canvas.draw_circle(tp, hr, Color(0.32, 0.95, 0.58, 0.07))
			canvas.draw_arc(tp, hr, 0.0, TAU, 36, Color(0.32, 0.95, 0.58, 0.32), 1.6, true)
	for ut: Dictionary in ult_turrets:
		var up := Vector2(ut.pos)
		var uk := String(ut.kind)
		if uk == "bunker":
			var br := 300.0 if is_ult else 210.0
			canvas.draw_circle(up, br, Color(0.40, 0.88, 1.0, 0.09))
			canvas.draw_arc(up, br, 0.0, TAU, 44, Color(0.45, 0.92, 1.0, 0.45), 2.0, true)
		elif uk == "emp":
			var er := 340.0 if is_ult else 260.0
			canvas.draw_arc(up, er, 0.0, TAU, 44, Color(0.48, 0.62, 1.0, 0.28), 1.6, true)
	# Electric fence links ONLY while 궤도 요새화 is active!
	if is_ult:
		var col := Color(1.0, 0.80, 0.32, 0.92)
		for seg: Array in _active_links():
			var a := Vector2(seg[0])
			var b := Vector2(seg[1])
			canvas.draw_line(a, b, Color(col, 0.28), 14.0, true)
			canvas.draw_line(a, b, col, 4.2, true)
			canvas.draw_line(a, b, Color(1.0, 1.0, 1.0, 0.82), 1.6, true)

func draw(canvas: Node2D, _glows: Array) -> void:
	var is_ult := ult_time > 0.0
	for t: Dictionary in turrets:
		var tp := Vector2(t.pos)
		var k := String(t.kind)
		var col: Color = TOWER_INFO.get(k, {}).get("color", Color("40dfe8"))
		if is_ult: col = col.lightened(0.25)
		canvas.draw_circle(tp, 13.5, Color(0.06, 0.09, 0.16, 0.95))
		canvas.draw_arc(tp, 13.5, 0.0, TAU, 24, col, 2.5, true)
		var dir := Vector2.from_angle(float(t.angle))
		if k in ["gun", "frost", "chain"]:
			canvas.draw_line(tp, tp + dir * 16.0, Color.WHITE, 3.0, true)
		elif k == "heal":
			canvas.draw_line(tp + Vector2(-6, 0), tp + Vector2(6, 0), col, 2.8, true)
			canvas.draw_line(tp + Vector2(0, -6), tp + Vector2(0, 6), col, 2.8, true)
		canvas.draw_circle(tp, 4.5, col)
	for ut: Dictionary in ult_turrets:
		var up := Vector2(ut.pos)
		var uk := String(ut.kind)
		var ucol: Color = TOWER_INFO.get(uk, {}).get("color", Color("ffbe47"))
		if is_ult: ucol = Color("ffdf6b")
		canvas.draw_circle(up, 19.0, Color(0.08, 0.06, 0.14, 0.96))
		canvas.draw_arc(up, 19.0, 0.0, TAU, 6, ucol, 3.2, true)
		canvas.draw_arc(up, 13.0, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.65), 1.6, true)
		if uk == "inferno":
			var dir := Vector2.from_angle(float(ut.angle))
			canvas.draw_line(up, up + dir * 24.0, Color("ffdf6b"), 4.2, true)
		canvas.draw_circle(up, 6.0, ucol)
	for bf: Dictionary in beam_fx:
		var a := clampf(float(bf.life) / maxf(0.01, float(bf.max_life)), 0.0, 1.0)
		var c: Color = bf.color
		canvas.draw_line(Vector2(bf.from), Vector2(bf.to), Color(c, a * 0.45), float(bf.width) * 2.2 * a, true)
		canvas.draw_line(Vector2(bf.from), Vector2(bf.to), Color(1.0, 1.0, 1.0, a * 0.92), maxf(1.5, float(bf.width) * 0.55 * a), true)

func draw_overlay(canvas: Node2D, view: Rect2, cursor: Vector2) -> void:
	if build_mode == 0: return
	# Darken the arena so buildable area, cursor ghost, and existing towers pop immediately!
	canvas.draw_rect(view, Color(0.01, 0.02, 0.06, 0.52), true)
	var bounds: Rect2 = s.player_bounds()
	var frame_col := Color("ffdf6b") if build_mode == 2 else Color("40dfe8")
	canvas.draw_rect(bounds, Color(frame_col, 0.06), true)
	canvas.draw_rect(bounds, Color(frame_col, 0.72), false, 2.5)
	var hovered := _find_tower_at(cursor)
	# Highlight existing towers cleanly over the dark wash
	for t: Dictionary in turrets:
		var tp := Vector2(t.pos)
		var is_h: bool = not hovered.is_empty() and not bool(hovered.ult) and hovered.tower == t
		var col := Color("ff4d6d") if is_h else Color(TOWER_INFO.get(String(t.kind), {}).get("color", Color("40dfe8")))
		canvas.draw_arc(tp, 22.0 if is_h else 16.0, 0.0, TAU, 28, col, 3.2 if is_h else 2.0, true)
	for ut: Dictionary in ult_turrets:
		var up := Vector2(ut.pos)
		var is_h: bool = not hovered.is_empty() and bool(hovered.ult) and hovered.tower == ut
		var col := Color("ff4d6d") if is_h else Color(TOWER_INFO.get(String(ut.kind), {}).get("color", Color("ffdf6b")))
		canvas.draw_arc(up, 26.0 if is_h else 21.0, 0.0, TAU, 6, col, 3.6 if is_h else 2.2, true)
	# Cursor preview: either Delete indicator or Tower Ghost + Range Circle
	var p := cursor.clamp(bounds.position + Vector2(20, 20), bounds.end - Vector2(20, 20))
	if not hovered.is_empty():
		var hp := Vector2(hovered.tower.pos)
		canvas.draw_circle(hp, 26.0, Color(1.0, 0.25, 0.35, 0.28))
		canvas.draw_line(hp + Vector2(-10, -10), hp + Vector2(10, 10), Color("ff4d6d"), 3.2, true)
		canvas.draw_line(hp + Vector2(10, -10), hp + Vector2(-10, 10), Color("ff4d6d"), 3.2, true)
	else:
		var k := _selected_kind()
		var info: Dictionary = TOWER_INFO.get(k, {})
		var rng_r := float(info.get("range", 200.0))
		var col: Color = info.get("color", frame_col)
		var can_place: bool = (regular_stock > 0) if build_mode == 1 else (ult_stock > 0 or bool(s.ult_ready()))
		var draw_c := col if can_place else Color("ff5c72")
		canvas.draw_circle(p, rng_r, Color(draw_c, 0.11))
		canvas.draw_arc(p, rng_r, 0.0, TAU, 48, Color(draw_c, 0.78), 2.2, true)
		canvas.draw_circle(p, 19.0 if build_mode == 2 else 14.0, Color(draw_c, 0.40))
		canvas.draw_arc(p, 19.0 if build_mode == 2 else 14.0, 0.0, TAU, 24, Color.WHITE, 2.4, true)
