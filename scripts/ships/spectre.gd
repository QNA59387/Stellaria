extends "res://scripts/ships/ship_module.gd"
## 스펙터 (hacking, 해킹 attribute, a gem ship -- 105-110% of the others; docs/ai/MOBILE_PLAN.md, user changes 2026-12-11). RunState's
## gun fires data shots (80% of 오리온's); every hit of one leaves a hack mark, and the fifth mark hacks the meteor (Hack.apply: it
## fights for the ship for a number of the ship's attacks), at most HACK_SLOTS + 1 at once without cards (bosses, boss-like and
## infected meteors are never hacked). The 해킹 cards work without their entry card (hack_ship in ships.gd).
##   Trait 백도어: a meteor that dies while hacked fires its attack once more -- its own attack where it has one (Hack.final_attack),
##   otherwise BACKDOOR_SHOTS ally shots at the nearest enemies.
##   Start upgrades: (1) 봇넷: +2 hacked at once, hacks 30% shorter; (2) 과부하: the release burst 150% -> 250%; (3) 루트 권한: five
##     marks on a boss seal its attacks 3 s and it takes +20% (once every 30 s a boss), and hacked meteors attack 40% faster.
##   Every release burst also splashes RELEASE_SPLASH of itself on enemies within RELEASE_RADIUS (x1.5 for the ultimate's release);
##     a hacked one takes it as a held hit. A meteor its own release burst kills dies hacked (백도어, 바이러스 확산).
##   Ultimate 시스템 장악 ULT_TIME s: every ordinary meteor is hacked, newcomers too; with no unhacked enemy left they fight each other;
##     the ship's hits on hacked meteors land in full at once and are held as usual (drip and the release burst still come); at the end
##     they are all released (one hacked before keeps the rest of its own hack), each back to its own attacks only after a moment.
##   Perks: 바이러스 확산 (a marked or hacked meteor's death gives the nearest enemy 3 marks), 원격 제어 (hacks last 50% longer),
##     좀비 네트워크 (lines between hacked meteors hurt enemies on them), 백업 복원 (a fatal hit: a hacked meteor is spent and the ship
##     comes back at half health; every 120 s).

const MARKS := 5
const HACK_SLOTS := 1 # on top of Hack.limit's 1: two at once
const BOTNET_SLOTS := 2
const BOTNET_LENGTH := 0.7
const REMOTE_LENGTH := 1.5
const OVERLOAD_BURST := 2.5
const RELEASE_RADIUS := 90.0
const RELEASE_SPLASH := 0.5
const ROOT_SEAL := 3.0
const ROOT_VULN := 0.2
const ROOT_EVERY := 30.0
const ROOT_RATE := 0.4
const BACKDOOR_SHOTS := 3
const BOSSLIKE := [13, 14, 24, 26]

const ULT_TIME := 5.0
const ULT_SPLASH := 1.5
const ULT_HOLD := 999 # hacked_left while the ultimate holds a meteor
const ULT_WAKE_MIN := 0.8 # a meteor let go at the end attacks again after 0.8-1.6 s (not all of them at once)
const ULT_WAKE_MAX := 1.6

const VIRUS_MARKS := 3
const VIRUS_REACH := 220.0
const NET_TICK := 0.25
const NET_DAMAGE := 0.4
const NET_WIDTH := 10.0
const NET_REACH := 360.0 # hacked meteors farther apart are not linked
const BACKUP_RECHARGE := 120.0
const BACKUP_HEALTH := 0.5

const TONE := Color(0.82, 0.45, 1.0)
const CODE := Color(0.55, 1.0, 0.75)

var ult_time := 0.0
var ult_hacked := {} # enemy id -> what was left of its own hack when the ultimate took it (0: not hacked before)
var _ending := false # the ultimate is letting them all go (its release loop)
var root_ready := {} # boss id -> elapsed it may be sealed again
var net_tick := 0.0
var backup_ready_at := 0.0
var _links: Array = [] # [a, b] positions of this tick's network lines

func _upgrade(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func _perk(id: String) -> bool:
	return s.stat(id) > 0.0

## The ship screen: the hacked meteors fighting for the ship (a second's worth each, as many as may be hacked at once).
func preview_dps(dps: float) -> float:
	return dps + float(s.Hack.limit(s)) * float(s.Hack.ally_hit(s, 1.0))

# --- the hack rules the module changes (Hack asks) --------------------------------------------------------------------------
func hack_slots() -> int:
	return HACK_SLOTS + (BOTNET_SLOTS if _upgrade("su_spectre_botnet") else 0)

func hack_length_factor() -> float:
	return (BOTNET_LENGTH if _upgrade("su_spectre_botnet") else 1.0) * (REMOTE_LENGTH if _perk("perk_spectre_remote") else 1.0)

func hack_burst_factor() -> float:
	return OVERLOAD_BURST / 1.5 if _upgrade("su_spectre_overload") else 1.0

## True while the ship's hits on hacked meteors land in full at once (and are held as well).
func hack_through() -> bool:
	return ult_time > 0.0

## True while hacked meteors with no unhacked enemy left fight each other.
func hack_infighting() -> bool:
	return ult_time > 0.0

## 루트 권한: hacked meteors attack 40% faster (Hack runs their attack clocks this much faster, on their own time).
func hack_attack_rate() -> float:
	return 1.0 + ROOT_RATE if _upgrade("su_spectre_root") else 1.0

## A release burst of `burst` on `enemy`: it splashes on the enemies around -- a hacked one takes it as a held hit, like any hit,
## except in the ultimate's release, where everything takes it at once (held, the splashes would swell the bursts still to come).
## A burst that kills the meteor counts as a hacked death (백도어, 바이러스 확산): its hack ended only a moment before the burst.
func on_hack_release(enemy: Dictionary, burst: float) -> void:
	if burst <= 0.0: return
	if enemy.hp <= 0: enemy.hack_died = true
	var radius := RELEASE_RADIUS * (ULT_SPLASH if ult_time > 0.0 or _ending else 1.0)
	for other: Dictionary in near(enemy.pos, enemy.pos, radius):
		if other == enemy or other.hp <= 0 or int(other.id) < 0 or bool(other.get("untargetable", false)): continue
		if Vector2(other.pos).distance_to(enemy.pos) > radius + float(other.radius): continue
		if s.Hack.is_hacked(other) and not _ending:
			s.Hack.defer(other, burst * RELEASE_SPLASH)
			continue
		s.Effects.hit(s, "hack", other, burst * RELEASE_SPLASH, false, true, "hack_burst")
	s.effect.emit("hack_blast", enemy.pos, Vector2.ZERO, radius)

# --- marks ------------------------------------------------------------------------------------------------------------------
func on_hit(bullet: Dictionary, enemy: Dictionary) -> void:
	if bool(bullet.get("drone", false)) or String(bullet.get("src", "main")) != "main": return
	if enemy.hp <= 0 or int(enemy.id) < 0: return
	add_marks(enemy, 1)

func add_marks(enemy: Dictionary, count: int) -> void:
	if s.Hack.is_hacked(enemy): return
	var marks: int = mini(MARKS, int(enemy.get("hack_marks", 0)) + count)
	enemy.hack_marks = marks
	if marks < MARKS: return
	if int(enemy.kind) in BOSSLIKE:
		# 루트 권한: five marks on a boss seal it for a while (once every ROOT_EVERY s a boss).
		if _upgrade("su_spectre_root") and int(enemy.kind) in [13, 14] and float(s.elapsed) >= float(root_ready.get(int(enemy.id), 0.0)):
			root_ready[int(enemy.id)] = float(s.elapsed) + ROOT_EVERY
			enemy.seal_until = maxf(float(enemy.get("seal_until", -1.0)), float(s.elapsed) + ROOT_SEAL)
			enemy.seal_length = float(enemy.seal_until) - float(s.elapsed) # the seal ring's full length
			enemy.vuln = maxf(float(enemy.get("vuln", 0.0)) if float(enemy.get("vuln_until", -1.0)) > float(s.elapsed) else 0.0, ROOT_VULN)
			enemy.vuln_until = float(s.elapsed) + ROOT_SEAL
			enemy.hack_marks = 0
			s.effect.emit("hack_fizzle", enemy.pos, Vector2.ZERO, float(enemy.radius))
		return
	if s.Hack.hackable(enemy) and s.Hack.hacked_count(s) < s.Hack.limit(s):
		enemy.hack_marks = 0
		s.Hack.apply(s, enemy)

# --- 백도어 and 바이러스 확산 -------------------------------------------------------------------------------------------------
func on_kill(enemy: Dictionary) -> void:
	var was_hacked: bool = s.Hack.is_hacked(enemy) or bool(enemy.get("hack_died", false))
	if was_hacked: _backdoor(enemy)
	if _perk("perk_spectre_virus") and (was_hacked or int(enemy.get("hack_marks", 0)) > 0):
		var next: Dictionary = {}
		var best := VIRUS_REACH
		for other: Dictionary in s.enemies:
			if other.hp <= 0 or other == enemy or int(other.id) < 0 or s.Hack.is_hacked(other) or bool(other.get("untargetable", false)): continue
			var d: float = Vector2(other.pos).distance_to(enemy.pos)
			if d < best:
				best = d
				next = other
		if not next.is_empty():
			add_marks(next, VIRUS_MARKS)
			s.effect.emit("chain", enemy.pos, Vector2(next.pos), 0.0)

## The dying hacked meteor's last attack: its own attack where it has one (Hack.final_attack, P1-10), otherwise ally shots at the
## nearest unhacked enemies.
func _backdoor(enemy: Dictionary) -> void:
	if s.Hack.final_attack(s, enemy):
		s.effect.emit("hack_burst", enemy.pos, Vector2.ZERO, float(enemy.radius))
		return
	var targets: Array = []
	for other: Dictionary in s.enemies:
		if other.hp <= 0 or other == enemy or s.Hack.is_hacked(other) or bool(other.get("untargetable", false)) or not s.field.has_point(other.pos): continue
		targets.append(other)
	targets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Vector2(enemy.pos).distance_squared_to(a.pos) < Vector2(enemy.pos).distance_squared_to(b.pos))
	var damage: float = s.Hack.ALLY_BASE_DAMAGE * float(s.threat(0.12)) + s.Hack.ally_hit(s, s.Hack.ALLY_ATTACK_PERIOD)
	for k in BACKDOOR_SHOTS:
		var angle: float
		if k < targets.size(): angle = Vector2(enemy.pos).angle_to_point(targets[k].pos)
		else: angle = float(k) * TAU / float(BACKDOOR_SHOTS)
		s.ally_shots.append({"pos": Vector2(enemy.pos) + Vector2.from_angle(angle) * float(enemy.radius), "velocity": Vector2.from_angle(angle) * s.Hack.ALLY_ATTACK_SPEED * 1.4,
			"damage": damage, "radius": 7.0, "source": int(enemy.kind), "owner": int(enemy.id), "age": 1.0})
	s.effect.emit("hack_burst", enemy.pos, Vector2.ZERO, float(enemy.radius))

# --- every tick -------------------------------------------------------------------------------------------------------------
func step(dt: float) -> void:
	if s.over: return
	if _perk("perk_spectre_network"): _step_network(dt)
	else: _links = []

func _step_network(dt: float) -> void:
	_links = []
	var hacked: Array = []
	for enemy: Dictionary in s.enemies:
		if enemy.hp > 0 and s.Hack.is_hacked(enemy): hacked.append(enemy)
	# Each hacked meteor links to the nearest other one within NET_REACH (a line once a pair).
	var seen := {}
	for a: Dictionary in hacked:
		var best: Dictionary = {}
		var best_d := NET_REACH * NET_REACH
		for b: Dictionary in hacked:
			if b == a: continue
			var d: float = Vector2(a.pos).distance_squared_to(b.pos)
			if d < best_d:
				best_d = d
				best = b
		if best.is_empty(): continue
		var key := "%d:%d" % [mini(int(a.id), int(best.id)), maxi(int(a.id), int(best.id))]
		if seen.has(key): continue
		seen[key] = true
		_links.append([Vector2(a.pos), Vector2(best.pos)])
	net_tick -= dt
	if net_tick > 0.0: return
	net_tick += NET_TICK
	for link: Array in _links:
		for enemy: Dictionary in near(link[0], link[1], NET_WIDTH):
			if enemy.hp <= 0 or int(enemy.id) < 0 or s.Hack.is_hacked(enemy) or bool(enemy.get("untargetable", false)): continue
			var reach := NET_WIDTH + float(enemy.radius)
			if Geometry2D.get_closest_point_to_segment(enemy.pos, link[0], link[1]).distance_squared_to(enemy.pos) > reach * reach: continue
			s.Effects.hit(s, "perk_spectre_network", enemy, float(s.attack_damage()) * NET_DAMAGE, true, true, "shock")

# --- 시스템 장악 -------------------------------------------------------------------------------------------------------------
func has_ultimate() -> bool:
	return true

func ultimate() -> void:
	ult_time = ULT_TIME
	ult_hacked = {}
	_take_all()

## Every ordinary meteor on the field is hacked for as long as the ultimate runs (the limit does not count).
func _take_all() -> void:
	for enemy: Dictionary in s.enemies:
		if not s.Hack.hackable(enemy): continue
		var id := int(enemy.id)
		if not ult_hacked.has(id): ult_hacked[id] = int(enemy.hacked_left) if s.Hack.is_hacked(enemy) else 0
		if not s.Hack.is_hacked(enemy): s.Hack.apply(s, enemy)
		enemy.hacked_left = ULT_HOLD # held by the ultimate (it lets them go at its end)

func step_ultimate(dt: float) -> void:
	if ult_time <= 0.0: return
	ult_time = maxf(0.0, ult_time - dt)
	if ult_time > 0.0 and not s.dying:
		_take_all()
		return
	ult_time = 0.0
	_ending = true
	for enemy: Dictionary in s.enemies.duplicate():
		if enemy.hp <= 0 or not s.Hack.is_hacked(enemy): continue
		var id := int(enemy.id)
		# Hacked apart from the ultimate in its last tick: keeps its own hack (one hatched from a held meteor took the hold: let go).
		if not ult_hacked.has(id) and int(enemy.hacked_left) < ULT_HOLD / 2: continue
		var own := int(ult_hacked.get(id, 0))
		if own > 0:
			enemy.hacked_left = own # hacked before the ultimate: the rest of its own hack
			continue
		s.Hack.release(s, enemy)
		if enemy.has("attack"): enemy.attack = maxf(float(enemy.attack), s.rng.randf_range(ULT_WAKE_MIN, ULT_WAKE_MAX))
	_ending = false
	ult_hacked = {}

func ult_left() -> float:
	return ult_time

func ult_total() -> float:
	return ULT_TIME

# --- 백업 복원 ---------------------------------------------------------------------------------------------------------------
func save_from_death() -> bool:
	if not _perk("perk_spectre_backup") or float(s.elapsed) < backup_ready_at: return false
	var spent := _backup_pick()
	if spent.is_empty(): return false
	backup_ready_at = float(s.elapsed) + BACKUP_RECHARGE
	spent.hacked_left = 0
	spent.hack_debt = []
	if int(spent.kind) == 16: spent.mine_detonated = true # spent, not blown: it does not arm and go off by the revived ship
	spent.hp = 0.0 # spent for the ship: its death loop takes it (no backdoor shot: it is no longer hacked)
	s.effect.emit("hack_burst", spent.pos, Vector2.ZERO, float(spent.radius) * 2.0)
	s.effect.emit("chain", spent.pos, Vector2(s.player), 0.0)
	s.hp = maxf(1.0, float(s.max_hp) * BACKUP_HEALTH)
	s._revived()
	return true

## The hacked meteor 백업 복원 spends: any but a 지뢰 first, and never a mine already set to blow.
func _backup_pick() -> Dictionary:
	var mine: Dictionary = {}
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or not s.Hack.is_hacked(enemy) or bool(enemy.get("untargetable", false)): continue
		if int(enemy.kind) != 16: return enemy
		if mine.is_empty() and not bool(enemy.get("mine_pending", false)) and not bool(enemy.get("mine_armed", false)): mine = enemy
	return mine

# --- drawing ----------------------------------------------------------------------------------------------------------------
func draw(canvas: Node2D, glows: Array) -> void:
	# Marks: small code pips over an enemy, one a mark.
	for enemy: Dictionary in s.enemies:
		var marks := int(enemy.get("hack_marks", 0))
		if marks <= 0 or enemy.hp <= 0 or s.Hack.is_hacked(enemy): continue
		var top: Vector2 = Vector2(enemy.pos) + Vector2(-float(MARKS - 1) * 5.0, -float(enemy.radius) - 28.0) # above the health bar
		for k in MARKS:
			var at := top + Vector2(float(k) * 10.0, 0.0)
			var lit := k < marks
			canvas.draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), Color(CODE, 0.95) if lit else Color(0.2, 0.3, 0.25, 0.6), lit)
	for link: Array in _links:
		canvas.draw_line(link[0], link[1], Color(TONE, 0.35), 6.0, false)
		canvas.draw_line(link[0], link[1], Color(CODE, 0.8), 1.6, false)
	if ult_time > 0.0:
		var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.01)
		canvas.draw_arc(s.player, 34.0 + 6.0 * pulse, 0.0, TAU, 40, Color(CODE, 0.7), 2.0, true)
		glows.append([s.player, 70.0, Color(TONE, 0.35)])
