extends "res://scripts/ships/ship_module.gd"
## 스펙터 (hacking, 해킹 attribute, a gem ship -- 105-110% of the others; docs/ai/MOBILE_PLAN.md, user changes 2026-12-11, the hack
## grenade 2026-12-13). RunState's gun fires hack grenades (shaped here): big, slow shells that home on their target, slow down as
## they go (SHELL_RANGE at most) and burst on the first enemy they touch or where they stop -- 100% on the one touched, BLAST_SHARE on
## every enemy within BLAST_RADIUS (it too). Every enemy a burst catches takes a hack hit: the first gives it the virus (for good:
## moves, attacks and shots Freeze.VIRUS_SLOW slower: Freeze.time_scale and shot_slow_owners), the next hacks it (Hack.apply: it fights for
## the ship for a number of the ship's attacks), at most HACK_SLOTS + 1 at once without cards (bosses, boss-like and infected
## meteors are never hacked and take no virus). The 해킹 cards work without their entry card (hack_ship in ships.gd).
##   Trait 백도어: a meteor that dies while hacked fires its attack once more -- its own attack where it has one (Hack.final_attack),
##   otherwise BACKDOOR_SHOTS ally shots at the nearest enemies.
##   Start upgrades: (1) 봇넷: +3 hacked at once, hacks 30% shorter; (2) 과부하: the release burst 150% -> 250%; (3) 루트 권한: two
##     hack hits on a boss seal its attacks 3 s and it takes +20% (once every 30 s a boss), and hacked meteors attack 40% faster.
##   Every release burst also splashes RELEASE_SPLASH of itself on enemies within RELEASE_RADIUS (x1.5 for the ultimate's release);
##     a hacked one takes it as a held hit. A meteor its own release burst kills dies hacked (백도어, 바이러스 확산).
##   Ultimate 시스템 장악 ULT_TIME s: every ordinary meteor is hacked, newcomers too; with no unhacked enemy left they fight each other;
##     the ship's hits on hacked meteors land in full at once and are held as usual (drip and the release burst still come); at the end
##     they are all released (one hacked before keeps the rest of its own hack), each back to its own attacks only after a moment.
##   Perks: 바이러스 확산 (a virus or hacked meteor's death gives the nearest enemy a hack hit), 원격 제어 (hacks last 50% longer),
##     좀비 네트워크 (lines between hacked meteors hurt enemies on them), 백업 복원 (a fatal hit: a hacked meteor is spent and the ship
##     comes back at half health; every 120 s).

const HACK_HITS := 2 # the first hit gives the virus, the second hacks (bosses: two hits seal them with 루트 권한)
const HACK_SLOTS := 4 # on top of Hack.limit's 1: five at once
const BOTNET_SLOTS := 3
const HACK_TIME := 0.6 # hacks run 3 of the ship's attacks (about 2.5 s at 1.2 grenades a second, as long as before the grenade)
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

## The hack grenade (2026-12-13 user: "해킹탄이 느린대신 유도 ... 유탄처럼 사거리 제한 두고 멀리 가면 느려지고 탄이 크고 강력하며
## 적에게 닿거나 멈추면 폭발"). It leaves at its kit speed (about 340 px/s) and slows evenly to a stop at SHELL_RANGE.
const SHELL_RANGE := 400.0
const SHELL_TURN := 3.0 # rad/s toward its target
const SHELL_SEEK := 260.0 # a shell whose target is gone (dead or hacked) takes the nearest enemy within this
const BLAST_RADIUS := 70.0
const BLAST_SIZE_CAP := 1.5 # bullet-size cards widen the blast up to this
const BLAST_SHARE := 0.5
const BLAST_FX := 0.45
const Freeze = preload("res://scripts/combat/freeze.gd")
const VIRUS_SHOT := 1.0 - Freeze.VIRUS_SLOW # the virus: shots 30% slower (moves and attacks: Freeze.time_scale), for good

const ULT_TIME := 5.0
const ULT_SPLASH := 1.5
const ULT_HOLD := 999 # hacked_left while the ultimate holds a meteor
const ULT_WAKE_MIN := 0.8 # a meteor let go at the end attacks again after 0.8-1.6 s (not all of them at once)
const ULT_WAKE_MAX := 1.6

const VIRUS_HITS := 1 # 바이러스 확산: the neighbour takes one hack hit (the virus; one that has it already is hacked)
const VIRUS_REACH := 220.0
const NET_TICK := 0.25
const NET_DAMAGE := 0.4
const NET_WIDTH := 10.0
const NET_REACH := 360.0 # hacked meteors farther apart are not linked
const BACKUP_RECHARGE := 120.0
const BACKUP_HEALTH := 0.5

const WORM_RADIUS := 140.0
const WORM_TARGETS := 2
const WORM_RANGE_MULT := 1.30
const OVERCLOCK_ATK_PER := 0.12
const OVERCLOCK_SHIELD_PER := 0.20
const OVERCLOCK_KILL_ULT := 5.0

const TONE := Color(0.82, 0.45, 1.0)
const CODE := Color(0.55, 1.0, 0.75)

var ult_time := 0.0
var ult_hacked := {} # enemy id -> what was left of its own hack when the ultimate took it (0: not hacked before)
var _ending := false # the ultimate is letting them all go (its release loop)
var root_ready := {} # boss id -> elapsed it may be sealed again
var net_tick := 0.0
var backup_ready_at := 0.0
var _links: Array = [] # [a, b] positions of this tick's network lines
var _virus_owners := {} # enemy id -> VIRUS_SHOT, the meteors whose new shots fly slower (rebuilt every tick)
var _fx: Array = [] # [at, life, radius] grenade bursts

func _upgrade(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func _perk(id: String) -> bool:
	return s.stat(id) > 0.0

## hack_how: how 해킹 works for this ship in the 해킹 explanation (CardText), until a hack card gives it the usual hack shots.
const KIT := {"hack_how": "해킹 유탄 1타에 바이러스 (영구, 30% 느려짐), 2타에 해킹."}

## The ship screen: the grenade's blast on the one it hits, and the hacked meteors fighting for the ship (a second's worth each, as
## many as may be hacked at once).
func preview_dps(dps: float) -> float:
	return dps * (1.0 + BLAST_SHARE) + float(s.Hack.limit(s)) * float(s.Hack.ally_hit(s, 1.0))

## The grenade homes on its own and bursts on the first enemy it touches: 유도탄 and 관통 have nothing to add.
func excluded(card: Dictionary) -> bool:
	return String(card.get("effect", "")) in ["homing", "pierce"]

# --- the hack rules the module changes (Hack asks) --------------------------------------------------------------------------
func hack_slots() -> int:
	return HACK_SLOTS + (BOTNET_SLOTS if _upgrade("su_spectre_botnet") else 0) + int(s.meta_trait("mech_1"))

func hack_length_factor() -> float:
	return HACK_TIME * (BOTNET_LENGTH if _upgrade("su_spectre_botnet") else 1.0) * (REMOTE_LENGTH if _perk("perk_spectre_remote") else 1.0) * (1.0 + float(s.meta_trait("mech_hack_len")))

func hack_burst_factor() -> float:
	var base := OVERLOAD_BURST / 1.5 if _upgrade("su_spectre_overload") else 1.0
	var trait_boost: float = float(s.meta_trait("mech_hack_burst")) + (float(s.meta_trait("ult_power")) if _ending else 0.0)
	return base * (1.0 + trait_boost)

## True while the ship's hits on hacked meteors land in full at once (and are held as well).
func hack_through() -> bool:
	return ult_time > 0.0

## True while hacked meteors with no unhacked enemy left fight each other.
func hack_infighting() -> bool:
	return ult_time > 0.0

## 루트 권한: hacked meteors attack 40% faster (Hack runs their attack clocks this much faster, on their own time).
func hack_attack_rate() -> float:
	return 1.0 + ROOT_RATE if _upgrade("su_spectre_root") else 1.0

func attack_bonus_factor() -> float:
	if not _upgrade("su_spectre_overclock"): return 1.0
	return 1.0 + OVERCLOCK_ATK_PER * float(s.Hack.hacked_count(s))

func shield_regen_factor() -> float:
	if not _upgrade("su_spectre_overclock"): return 1.0
	return 1.0 + OVERCLOCK_SHIELD_PER * float(s.Hack.hacked_count(s))

func allow_ult_charge_while_active() -> bool:
	return _upgrade("su_spectre_overclock")

func on_enemy_killed_by_hack(_enemy: Dictionary) -> void:
	if _upgrade("su_spectre_overclock"):
		s.add_ult(OVERCLOCK_KILL_ULT)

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

# --- the hack grenade ---------------------------------------------------------------------------------------------------------
## RunState.fire_bullet made one of the ship's shots: it becomes a grenade (big from its kit radius, slow from its kit speed).
func shaped(bullet: Dictionary) -> void:
	var speed: float = Vector2(bullet.velocity).length()
	if speed <= 1.0: return
	bullet.spectre_shell = true
	bullet.burst = true
	bullet.pierce = 0
	bullet.target_id = 0 # it homes its own way (step)
	bullet.v0 = speed
	var range_mult := (WORM_RANGE_MULT if _upgrade("su_spectre_worm") else 1.0) * (1.20 if s.meta_trait("mech_2") > 0.0 else 1.0)
	bullet.life_max = 2.0 * SHELL_RANGE * range_mult / speed # slowing evenly from `speed` to a stop covers SHELL_RANGE
	bullet.seek_id = int(bullet.get("aim_id", 0))

func blast_radius() -> float:
	return BLAST_RADIUS * minf(float(s.bullet_size_factor()), BLAST_SIZE_CAP)

## Every tick before RunState moves its shots: each grenade slows with its age and turns toward its target.
func _step_shells(dt: float) -> void:
	for bullet: Dictionary in s.bullets:
		if not bool(bullet.get("spectre_shell", false)): continue
		var life := float(bullet.life_max)
		var speed := float(bullet.v0) * maxf(0.0, 1.0 - float(bullet.age) / life)
		var heading: Vector2 = Vector2(bullet.velocity).normalized() if Vector2(bullet.velocity).length_squared() > 0.0001 else Vector2.from_angle(float(bullet.get("launch_angle", 0.0)))
		var target := _shell_target(bullet)
		if not target.is_empty():
			var wanted: float = Vector2(bullet.pos).angle_to_point(target.pos)
			var turn := clampf(wrapf(wanted - heading.angle(), -PI, PI), -SHELL_TURN * dt, SHELL_TURN * dt)
			heading = heading.rotated(turn)
		bullet.velocity = heading * maxf(speed, 0.001) # never quite zero: the look keeps its heading

## The enemy a grenade flies at: the one it was fired at while that one is alive and not hacked, otherwise the nearest such enemy
## within SHELL_SEEK of the shell (and it keeps that one).
func _shell_target(bullet: Dictionary) -> Dictionary:
	var id := int(bullet.get("seek_id", 0))
	if id != 0:
		for enemy: Dictionary in (s.enemies if id > 0 else s.boss_cores):
			if int(enemy.id) != id: continue
			if enemy.hp > 0 and not s.Hack.is_hacked(enemy) and not bool(enemy.get("untargetable", false)): return enemy
			break
	var best: Dictionary = {}
	var best_d := SHELL_SEEK * SHELL_SEEK
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or s.Hack.is_hacked(enemy) or bool(enemy.get("untargetable", false)) or bool(enemy.get("mine_dead", false)): continue
		var d: float = Vector2(bullet.pos).distance_squared_to(enemy.pos)
		if d < best_d:
			best_d = d
			best = enemy
	bullet.seek_id = int(best.get("id", 0))
	return best

## RunState's bullet loop: the grenade touched `victim` (or stopped, `victim` empty) at `at`. The one touched takes the shell in full
## (with the on-hit cards), every enemy within the blast BLAST_SHARE of it (that one too), and each of them a hack hit.
func shot_burst(bullet: Dictionary, victim: Dictionary, at: Vector2) -> void:
	var amount := float(bullet.damage)
	var radius := blast_radius()
	var crit := bool(bullet.get("crit", false))
	if not victim.is_empty():
		if int(victim.id) < 0: s.BossSpecial.hit_core(s, victim, amount)
		else: s.Effects.impact(s, bullet, victim)
	var caught: Array = []
	for enemy: Dictionary in near(at, at, radius):
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or bool(enemy.get("mine_dead", false)): continue
		if at.distance_to(enemy.pos) > radius + float(enemy.radius): continue
		if int(enemy.id) < 0:
			s.BossSpecial.hit_core(s, enemy, amount * BLAST_SHARE)
			continue
		var splash: float = amount * BLAST_SHARE * (1.0 + s.stat("boss") if int(enemy.kind) in [13, 14] else 1.0)
		splash = s.Freeze.on_hit(s, enemy, splash)
		s.Effects.hit(s, "main", enemy, splash, true, true, "crit" if crit else "blast")
		s.Freeze.after_hit(s, enemy)
		caught.append(enemy)
	for enemy: Dictionary in caught:
		if enemy.hp > 0: hack_hit(enemy)
	_fx.append([at, BLAST_FX, radius])
	s.event.emit("explosion")

# --- hack hits ----------------------------------------------------------------------------------------------------------------
## A hit of the ship's that is not a grenade (a 레이저's beam) counts as a hack hit as well; the grenade counts its own (shot_burst).
func on_hit(bullet: Dictionary, enemy: Dictionary) -> void:
	if bool(bullet.get("spectre_shell", false)) or bool(bullet.get("drone", false)) or String(bullet.get("src", "main")) != "main": return
	if enemy.hp <= 0 or int(enemy.id) < 0: return
	hack_hit(enemy)

## `count` hack hits on `enemy` (one at a time).
func add_marks(enemy: Dictionary, count: int) -> void:
	for k in count:
		if enemy.hp <= 0: return
		hack_hit(enemy)

## One hack hit. An ordinary meteor: the first gives it the virus (for good), the next hacks it -- while fewer than the limit are
## hacked; at the limit it keeps the virus and the next hit after a hack ends takes it. A boss: 루트 권한 counts its hits (HACK_HITS
## seal it). Hacked meteors, treasure meteors, cutters and infected meteors take nothing.
func hack_hit(enemy: Dictionary) -> void:
	if s.Hack.is_hacked(enemy): return
	if int(enemy.kind) in BOSSLIKE:
		if not (_upgrade("su_spectre_root") and int(enemy.kind) in [13, 14]): return
		var marks: int = mini(HACK_HITS, int(enemy.get("hack_marks", 0)) + 1)
		enemy.hack_marks = marks
		if marks < HACK_HITS or float(s.elapsed) < float(root_ready.get(int(enemy.id), 0.0)): return
		# 루트 권한: two hits on a boss seal it for a while (once every ROOT_EVERY s a boss).
		root_ready[int(enemy.id)] = float(s.elapsed) + ROOT_EVERY
		enemy.seal_until = maxf(float(enemy.get("seal_until", -1.0)), float(s.elapsed) + ROOT_SEAL)
		enemy.seal_length = float(enemy.seal_until) - float(s.elapsed) # the seal ring's full length
		enemy.vuln = maxf(float(enemy.get("vuln", 0.0)) if float(enemy.get("vuln_until", -1.0)) > float(s.elapsed) else 0.0, ROOT_VULN)
		enemy.vuln_until = float(s.elapsed) + ROOT_SEAL
		enemy.hack_marks = 0
		s.effect.emit("hack_fizzle", enemy.pos, Vector2.ZERO, float(enemy.radius))
		return
	if not s.Hack.hackable(enemy): return
	if not bool(enemy.get("virus", false)):
		enemy.virus = true
		s.effect.emit("hack_fizzle", enemy.pos, Vector2.ZERO, float(enemy.radius))
		return
	if s.Hack.hacked_count(s) < s.Hack.limit(s): s.Hack.apply(s, enemy)

## 스펙터's virus: the meteors whose new shots fly VIRUS_SLOW slower (Effects.hostile_step asks once a tick). A hacked one shoots
## for the ship, at its full speed.
func shot_slow_owners() -> Dictionary:
	return _virus_owners

func _step_virus() -> void:
	_virus_owners = {}
	for enemy: Dictionary in s.enemies:
		if bool(enemy.get("virus", false)) and enemy.hp > 0 and not s.Hack.is_hacked(enemy): _virus_owners[int(enemy.id)] = VIRUS_SHOT

# --- 백도어 and 바이러스 확산 -------------------------------------------------------------------------------------------------
func on_kill(enemy: Dictionary) -> void:
	var was_hacked: bool = s.Hack.is_hacked(enemy) or bool(enemy.get("hack_died", false))
	if was_hacked: _backdoor(enemy)
	if _perk("perk_spectre_virus") and (was_hacked or bool(enemy.get("virus", false))):
		var next: Dictionary = {}
		var best := VIRUS_REACH
		for other: Dictionary in s.enemies:
			if other.hp <= 0 or other == enemy or int(other.id) < 0 or s.Hack.is_hacked(other) or bool(other.get("untargetable", false)): continue
			var d: float = Vector2(other.pos).distance_to(enemy.pos)
			if d < best:
				best = d
				next = other
		if not next.is_empty():
			add_marks(next, VIRUS_HITS)
			s.effect.emit("chain", enemy.pos, Vector2(next.pos), 0.0)
	if _upgrade("su_spectre_worm") and (was_hacked or bool(enemy.get("virus", false))):
		var near_foes: Array = []
		for other: Dictionary in s.enemies:
			if other.hp <= 0 or other == enemy or int(other.id) < 0 or s.Hack.is_hacked(other) or not s.Hack.hackable(other): continue
			var d: float = Vector2(other.pos).distance_to(enemy.pos)
			if d <= WORM_RADIUS + float(other.radius): near_foes.append([d, other])
		near_foes.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		for k in mini(WORM_TARGETS, near_foes.size()):
			var target: Dictionary = near_foes[k][1]
			add_marks(target, 1)
			s.effect.emit("chain", enemy.pos, Vector2(target.pos), 0.0)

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
	var damage: float = s.Hack.ALLY_BASE_DAMAGE * float(s.threat(0.12)) + s.Hack.ally_hit(s, s.Hack.ALLY_ATTACK_PERIOD, enemy)
	for k in BACKDOOR_SHOTS:
		var angle: float
		if k < targets.size(): angle = Vector2(enemy.pos).angle_to_point(targets[k].pos)
		else: angle = float(k) * TAU / float(BACKDOOR_SHOTS)
		s.ally_shots.append({"pos": Vector2(enemy.pos) + Vector2.from_angle(angle) * float(enemy.radius), "velocity": Vector2.from_angle(angle) * s.Hack.ALLY_ATTACK_SPEED * 1.4,
			"damage": damage, "radius": 7.0, "source": int(enemy.kind), "owner": int(enemy.id), "age": 1.0})
	s.effect.emit("hack_burst", enemy.pos, Vector2.ZERO, float(enemy.radius))

# --- every tick -------------------------------------------------------------------------------------------------------------
func step(dt: float) -> void:
	_step_fx(dt)
	if s.over: return
	_step_shells(dt)
	_step_virus()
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
	ult_time = ULT_TIME + s.meta_trait("ult_dur")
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
func _step_fx(dt: float) -> void:
	for fx: Array in _fx.duplicate():
		fx[1] = float(fx[1]) - dt
		if float(fx[1]) <= 0.0: _fx.erase(fx)

func draw(canvas: Node2D, glows: Array) -> void:
	var now := float(Time.get_ticks_msec()) * 0.001
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or s.Hack.is_hacked(enemy): continue
		var r := float(enemy.radius)
		if bool(enemy.get("virus", false)):
			# The virus (for good): a broken green ring turning slowly round it and two pips above it, one lit -- "one more hit hacks".
			var spin := now * 0.8 + float(enemy.id)
			for k in 8:
				var a0 := spin + float(k) * TAU / 8.0
				canvas.draw_arc(enemy.pos, r + 4.0, a0, a0 + TAU / 8.0 * 0.45, 4, Color(CODE, 0.75), 2.0, true)
			_pips(canvas, enemy, 1)
		elif int(enemy.get("hack_marks", 0)) > 0:
			_pips(canvas, enemy, int(enemy.hack_marks)) # 루트 권한's count on a boss
	for link: Array in _links:
		canvas.draw_line(link[0], link[1], Color(TONE, 0.35), 6.0, false)
		canvas.draw_line(link[0], link[1], Color(CODE, 0.8), 1.6, false)
	if ult_time > 0.0:
		var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.01)
		canvas.draw_arc(s.player, 34.0 + 6.0 * pulse, 0.0, TAU, 40, Color(CODE, 0.7), 2.0, true)
		glows.append([s.player, 70.0, Color(TONE, 0.35)])
	for fx: Array in _fx:
		# A grenade's burst: a white flash, a green hexagon shock to the blast's edge and the blast's reach as a fading ring.
		var u := 1.0 - clampf(float(fx[1]) / BLAST_FX, 0.0, 1.0)
		var at: Vector2 = fx[0]
		var radius := float(fx[2])
		if u < 0.3: canvas.draw_circle(at, radius * (0.25 + 0.9 * u), Color(0.9, 1.0, 0.95, 0.7 * (1.0 - u / 0.3)))
		canvas.draw_arc(at, radius * (0.4 + 0.6 * u), now * 2.0, now * 2.0 + TAU, 6, Color(CODE, 0.9 * (1.0 - u)), 4.0 * (1.0 - u) + 1.0, true)
		canvas.draw_arc(at, radius, 0.0, TAU, 40, Color(TONE, 0.5 * (1.0 - u)), 2.0, true)
		glows.append([at, radius * 1.2, Color(CODE, 0.4 * (1.0 - u))])

## HACK_HITS small pips over an enemy (above its health bar), `lit` of them lit.
func _pips(canvas: Node2D, enemy: Dictionary, lit: int) -> void:
	var top: Vector2 = Vector2(enemy.pos) + Vector2(-float(HACK_HITS - 1) * 5.0, -float(enemy.radius) - 28.0)
	for k in HACK_HITS:
		var at := top + Vector2(float(k) * 10.0, 0.0)
		var on := k < lit
		canvas.draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), Color(CODE, 0.95) if on else Color(0.2, 0.3, 0.25, 0.6), on)

