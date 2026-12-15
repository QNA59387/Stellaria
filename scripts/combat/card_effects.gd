extends RefCounted
## Source: reference/arcade/engine.py shot, tick, apply and collect_buff.
const PERIODS := {"nova":8.0, "sun":3.0, "judgment":8.0, "meteor":7.0, "singularity":12.0}
## Screen-wide damage was far too strong (user request 2026-10-23). It now scales with attack instead of fixed numbers:
## 천상의 심판 every 8 s (was 5 s, 1000 / boss 400 fixed): attack x12, bosses x4. 사건의 지평선 every 12 s (was 9 s): attack x12 (was x28).
## 우주 폭풍: 25% of attack a second per stack (was 60%).
const JUDGMENT_HIT := 6.0 # 2026-10-29 nerf (was 12)
const JUDGMENT_BOSS := 2.0 # (was 4)
const SINGULARITY_HIT := 6.0 # 2026-10-29 nerf (was 12)
const STORM_RATE := 0.25
## Burns go by maximum health ONLY (2026-12-15 user): fixed 0.5s tick interval (cannot be shortened), zero attack scaling.
const BOSS_BURN := 0.2 # a boss burns 20% of the normal max-HP rate
const BURN_TICK_INTERVAL := 0.5 # fixed 0.5s burn tick (never reducible)
const BURN_MAX_HP := 0.012 # base per 0.5s tick: 1.2% of enemy max HP (2.4%/s)
## Poison (2026-12-15 user): NO stacking (re-hitting refreshes duration), fast 0.15s tick, CURRENT HP proportional!
const POISON_TICK_BASE := 0.15
const POISON_CUR_HP := 0.014 # 1.4% of current HP per 0.15s tick
const BOSS_POISON := 0.16
## 유성우: each meteor's hit in attacks (was 15; far above every other 신화 card in the card-value report, 2026-10-23).
const METEOR_HIT := 8.0
const BUFFS := {"explosion":0.0,"repair":0.0,"phase":0.0,"rapid":12.0,"triple":12.0,"pierce":14.0,"overcharge":10.0,"absorb":0.0}
const BUFF_NAMES := {"explosion":"폭발","repair":"수리","phase":"무적","rapid":"가속","triple":"다중 사격","pierce":"관통","overcharge":"강화 사격","absorb":"흡수"}
const MASSES := [0.8,0.36,3.0,1.45,0.9,1.2,0.95,1.2,1.6,2.25,3.6,0.8,1.1,INF,INF,2.0,1.45,1.6,2.8,1.3,1.25,2.25,1.35,4.8,0.9,2.15,7.2]

static func damage(s: RefCounted, enemy: Dictionary, amount: float, burn_bonus: bool = true, count_health_damage: bool = true, tag: String = "") -> void:
	if bool(enemy.get("untargetable", false)): return
	if enemy.hp <= 0 or amount <= 0: return
	# A hacked meteor takes a hit in drips instead (2026-10-30 user): 10% of it every 0.25 s while hacked; the rest bursts at 150% when the hack ends.
	if s.Hack.is_hacked(enemy) and tag != "hack_drip" and tag != "hack_burst":
		s.Hack.defer(enemy, amount)
		# 스펙터's 시스템 장악: the hit also lands in full at once (the drip and the release burst still come).
		if s.ship_module == null or not s.ship_module.hack_through(): return
	if int(enemy.kind) in [13,14] and (s.BossSpecial.shielded(s,enemy) or s.BossFx.transforming(enemy) or s.BossFinale.active(enemy) or bool(enemy.get("awakened",false))):
		s.damaged.emit(enemy.pos,0.0,"block",int(enemy.id),false)
		return
	if int(enemy.kind) in [13,14]: amount *= s.BossMoves.weak_multiplier(enemy)
	if int(enemy.kind) in [13,14,26] and float(s.meta_mods.get("boss_dmg", 0.0)) > 0.0:
		amount *= 1.0 + float(s.meta_mods.get("boss_dmg", 0.0))
	var close_b := float(s.meta_mods.get("close_dmg", 0.0))
	if close_b > 0.0 and Vector2(s.player).distance_to(Vector2(enemy.pos)) <= 260.0 + float(enemy.radius):
		amount *= 1.0 + close_b
	var far_b := float(s.meta_mods.get("far_dmg", 0.0))
	if far_b > 0.0 and Vector2(s.player).distance_to(Vector2(enemy.pos)) >= 420.0:
		amount *= 1.0 + far_b
	var first_b := float(s.meta_mods.get("first_hit_dmg", 0.0))
	if first_b > 0.0 and float(enemy.hp) >= float(enemy.max_hp) * 0.90:
		amount *= 1.0 + first_b
	var low_b := float(s.meta_mods.get("low_hp_dmg", 0.0))
	if low_b > 0.0 and float(enemy.hp) <= float(enemy.max_hp) * 0.35:
		amount *= 1.0 + low_b
	var burn_b := float(s.meta_mods.get("burn_target_dmg", 0.0))
	if burn_b > 0.0 and float(enemy.get("burn_time", 0.0)) > 0.0:
		amount *= 1.0 + burn_b
	var chill_b := float(s.meta_mods.get("chill_target_dmg", 0.0))
	if chill_b > 0.0 and (float(enemy.get("freeze_time", 0.0)) > 0.0 or float(enemy.get("slow_time", 0.0)) > 0.0):
		amount *= 1.0 + chill_b
	if burn_bonus and float(enemy.get("burn_time",0)) > 0: amount *= 1.08*s.Synergy.fire_vulnerability(s,enemy)
	if s.stat("frost_brittle") > 0 and s.Synergy.in_frost(s,enemy.pos): amount *= 1.0+0.25*s.stat("frost_brittle") # 2026-10-23: 12% -> 25% (a narrow card)
	# Gravity, Shadow & Poison attribute synergies (질량 붕괴 / 어둠 침식 / 부식성 맹독 / 치명적 결말).
	amount *= s.Synergy.gravity_crush_mult(s, enemy)
	amount *= s.Synergy.shadow_mark_mult(s, enemy)
	amount *= s.Synergy.poison_vuln_mult(s, enemy)
	amount *= s.Synergy.poison_finisher_mult(s, enemy)
	# A mark that makes it take more for a while (스웜 자폭 편대 +15%, 그래비톤 중력 렌즈 +25%): `vuln` until `vuln_until`.
	if float(enemy.get("vuln_until",-1.0)) > float(s.elapsed): amount *= 1.0+float(enemy.get("vuln",0.0))
	var shields: Array = enemy.get("ally_shields",[])
	if not shields.is_empty():
		shields.remove_at(0)
		enemy.ally_shields = shields
		s.total_damage += amount
		s.effect.emit("shield_break",enemy.pos,Vector2.ZERO,float(enemy.radius)+24)
		s.event.emit("shield_break")
		s.damaged.emit(enemy.pos,0.0,"block",int(enemy.id),false)
		return
	# Source skill_damage / bullet hit: the damage statistic takes the full hit, overkill included.
	if count_health_damage: s.total_damage += amount
	# Souls-style health: the bar does not drop at once. The lost part stays white (`ghost`) and collapses when the hits stop.
	if float(enemy.get("ghost", enemy.hp)) <= float(enemy.hp): enemy.ghost_since = s.elapsed
	enemy.ghost = maxf(float(enemy.get("ghost", enemy.hp)), float(enemy.hp))
	enemy.ghost_wait = 0.55
	s.note_damage(minf(amount,maxf(0.0,float(enemy.hp)))) # what the pause panel's damage record counts (the health really taken)
	if int(enemy.kind) in [13,14]: s.add_perk_gauge(minf(amount,maxf(0.0,float(enemy.hp)))/maxf(1.0,float(enemy.max_hp))*s.PERK_BOSS_SHARE) # the perk gauge
	# Keep the actual final damage source on the enemy until the death loop runs.
	# `dmg_source` itself is temporary and is restored after every hit.
	enemy.last_damage_source = String(s.dmg_source)
	if s.is_multi_pilot():
		var pid: int = clampi(int(s.active_pilot_id), 0, s.pilots.size() - 1)
		enemy.last_pilot_id = pid
		var real_dmg := minf(amount, maxf(0.0, float(enemy.hp)))
		s.CoopRules.add(s.coop_tally, pid, "damage", real_dmg)
		if int(enemy.kind) in [13, 14]: s.CoopRules.add(s.coop_tally, pid, "boss_damage", real_dmg)
	enemy.hp -= amount
	s.damaged.emit(enemy.pos,amount,tag,int(enemy.id),enemy.hp <= 0)

## `damage` booked to a source for the pause panel's damage record (user request 2026-10-21): `source` is the card effect or
## stat key behind the hit ("main" for the gun, "drone", "orbit", "seeker" for summons ...); DamageBook names and groups it.
static func hit(s: RefCounted, source: String, enemy: Dictionary, amount: float, burn_bonus: bool = true, count_health_damage: bool = true, tag: String = "") -> void:
	var before: String = s.dmg_source
	s.dmg_source = source
	damage(s,enemy,amount,burn_bonus,count_health_damage,tag)
	s.dmg_source = before

## Kills `enemy` outright (처형): its health goes to 0 now and the death loop takes it like any kill -- a boss's bar ends as if
## emptied (the final boss's first bar evolves into phase 3; the last bar is a kill). Source rule: ally shields do not stop it and
## it is not in the damage statistic. The ship module hears of it (리퍼 heals).
static func execute(s: RefCounted, enemy: Dictionary, source: String) -> void:
	if enemy.hp <= 0 or s.Hack.is_hacked(enemy): return # a hacked meteor fights for the ship
	enemy.hp = 0.0
	enemy.last_damage_source = source
	s.damaged.emit(enemy.pos,0.0,"execute",int(enemy.id),true)
	visual(s,"execute",enemy.pos,minf(160.0,float(enemy.radius)*2))
	if s.ship_module != null: s.ship_module.on_execute(enemy)

static func nearby(s: RefCounted, at: Vector2, radius: float, excluded: int = -1) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for enemy: Dictionary in s.enemies:
		if enemy.hp > 0 and int(enemy.id) != excluded and not bool(enemy.get("untargetable", false)) and at.distance_to(enemy.pos) < radius: result.append(enemy)
	result.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return at.distance_squared_to(a.pos) < at.distance_squared_to(b.pos))
	return result

static func visual(s: RefCounted, kind: String, at: Vector2, radius: float, to: Vector2 = Vector2.ZERO) -> void:
	s.effect.emit(kind, at, to, radius)

## Non-stacking Poison application: re-hitting simply refreshes duration (never stacks multiple copies).
static func apply_poison(s: RefCounted, enemy: Dictionary, duration: float = -1.0) -> void:
	if float(enemy.hp) <= 0.0 or bool(enemy.get("untargetable", false)): return
	var dur: float = duration if duration > 0.0 else float(s.Synergy.poison_time(s))
	var had := float(enemy.get("poison_time", 0.0)) > 0.0
	enemy.poison_time = maxf(float(enemy.get("poison_time", 0.0)), dur)
	if not had:
		enemy.poison_tick = POISON_TICK_BASE

## A ship's own movement slow of `power` (0.2 = 20% slower) on one enemy for `duration` s, read by Freeze.time_scale through
## `slow_power` / `slow_until` (the bigger slow counts, they do not stack). A stronger slow already running (오라클 75%) is kept;
## the same power only extends it.
static func apply_slow(s: RefCounted, enemy: Dictionary, power: float, duration: float) -> void:
	if float(enemy.hp) <= 0.0 or power <= 0.0 or duration <= 0.0: return
	var now := float(s.elapsed)
	var until := float(enemy.get("slow_until", -1.0))
	if until > now:
		var cur := float(enemy.get("slow_power", 0.0))
		if cur > power + 0.001: return
		if cur >= power - 0.001:
			enemy.slow_until = maxf(until, now + duration)
			return
	enemy.slow_power = power
	enemy.slow_until = now + duration

static func advance_status(s: RefCounted, dt: float) -> void:
	for key: String in s.active_buffs.keys():
		if s.dying: break # Source tick(dying=True) freezes buff timers.
		s.active_buffs[key] -= dt
		if s.active_buffs[key] <= 0: s.active_buffs.erase(key)
	for field: Dictionary in s.fields.duplicate():
		field.life -= dt
		field.age = float(field.get("age",0.0))+dt # for the zone's opening look (world.gd)
		if field.life <= 0: s.fields.erase(field)
	var scale := -1.0 # Synergy.burn_scale walks the cards: once a tick, not once a burning enemy (150 burning cost 4.5 ms a frame)
	var p_dmg_scale := -1.0
	var p_spd_scale := -1.0
	var inc_rank := float(s.stat("incendiary"))
	for enemy: Dictionary in s.enemies:
		if float(enemy.hp) <= 0.0: continue
		if float(enemy.get("burn_time", 0.0)) > 0.0:
			if scale < 0.0: scale = s.Synergy.burn_scale(s)
			# Fixed 0.5s tick interval (cannot be shortened) & pure Max-HP proportional damage (zero attack scaling).
			var b_span := minf(dt, float(enemy.burn_time))
			var bt := float(enemy.get("burn_tick", BURN_TICK_INTERVAL)) - b_span
			enemy.burn_time = maxf(0.0, float(enemy.burn_time) - dt)
			while bt <= 0.0001 and float(enemy.hp) > 0.0:
				bt += BURN_TICK_INTERVAL
				var is_boss := int(enemy.kind) in [13, 14]
				var rank_mult := 1.0 + 0.5 * maxf(0.0, inc_rank)
				var tick_dmg: float = float(enemy.max_hp) * BURN_MAX_HP * rank_mult * (BOSS_BURN if is_boss else 1.0) * scale
				hit(s, "incendiary", enemy, tick_dmg, false, false, "burn")
			enemy.burn_tick = bt if float(enemy.burn_time) > 0.0 else BURN_TICK_INTERVAL
		if float(enemy.hp) > 0.0 and float(enemy.get("poison_time", 0.0)) > 0.0:
			if p_dmg_scale < 0.0:
				p_dmg_scale = float(s.Synergy.poison_dmg_scale(s))
				p_spd_scale = float(s.Synergy.poison_speed_scale(s))
			var haste := p_spd_scale
			if float(enemy.get("poison_haste_until", -1.0)) > float(s.elapsed): haste *= 2.0
			if float(enemy.get("poison_ult_haste_until", -1.0)) > float(s.elapsed): haste *= 2.0
			var p_span := minf(dt, float(enemy.poison_time))
			var pt := float(enemy.get("poison_tick", POISON_TICK_BASE)) - p_span * haste
			enemy.poison_time = maxf(0.0, float(enemy.poison_time) - dt)
			while pt <= 0.0001 and float(enemy.hp) > 0.0:
				pt += POISON_TICK_BASE
				var is_boss := int(enemy.kind) in [13, 14]
				var cur_hp := float(enemy.hp)
				var p_boost := float(enemy.get("poison_dmg_mult", 1.0)) if float(enemy.get("poison_boost_until", -1.0)) > float(s.elapsed) else 1.0
				var pdmg: float = cur_hp * POISON_CUR_HP * (BOSS_POISON if is_boss else 1.0) * p_dmg_scale * p_boost
				if is_boss:
					pdmg = minf(pdmg, maxf(18.0, float(enemy.max_hp) * 0.0045 * p_dmg_scale))
				else:
					pdmg = maxf(0.5, pdmg)
				hit(s, "poison", enemy, pdmg, false, true, "")
			enemy.poison_tick = pt if float(enemy.poison_time) > 0.0 else POISON_TICK_BASE

## The white part of a health bar waits while hits keep coming, then falls to the real health in a moment.
static func step_ghosts(s: RefCounted, dt: float) -> void:
	for enemy: Dictionary in s.enemies:
		var ghost := float(enemy.get("ghost", enemy.hp))
		if ghost <= float(enemy.hp):
			enemy.ghost = float(enemy.hp)
			continue
		var wait := float(enemy.get("ghost_wait", 0.0)) - dt
		enemy.ghost_wait = wait
		# 2026-10-24: it does not wait for the hits to stop once it has grown to 5% of the bar or 0.6 s have passed.
		var big: bool = ghost - float(enemy.hp) >= 0.05 * float(enemy.max_hp) or float(s.elapsed) - float(enemy.get("ghost_since", s.elapsed)) >= 0.6
		if wait > 0.0 and not big: continue
		var fallen := lerpf(ghost, float(enemy.hp), minf(1.0, dt * 9.0))
		enemy.ghost = float(enemy.hp) if fallen - float(enemy.hp) < 0.4 else fallen

## `trail`: the enemy is on 냉기 궤적 this tick (SwiftKit sets enemy.on_trail once a tick, body and all).
static func motion_scale(s: RefCounted, at: Vector2, projectile: bool = false, trail: bool = false) -> float:
	var power := 0.0
	var found := false
	for field: Dictionary in s.fields:
		if at.distance_squared_to(field.pos) < field.radius*field.radius:
			# The preserved source uses min for enemies and max for hostile bullets.
			power = maxf(power,field.power) if projectile else (minf(power,field.power) if found else float(field.power))
			found = true
	if projectile and found: power = minf(0.9,power+0.01*s.stat("frost_bullet"))
	# 냉기 궤적 (스위프트) slows the enemies on it like a cold zone; the bigger slow counts.
	if trail and not projectile: power = maxf(power, s.SwiftKit.TRAIL_SLOW)
	return maxf(0.3,1-s.stat("slow"))*(1-power)

static func steer(s: RefCounted, bullet: Dictionary, dt: float) -> void:
	# (The treasure meteor no longer pulls shots: user request 2026-10-22.)
	if s.stat("homing") <= 0 or int(bullet.get("target_id",0)) == 0: return
	for enemy: Dictionary in s.enemies+s.boss_cores:
		if enemy.hp <= 0 or int(enemy.id) != int(bullet.target_id): continue
		var desired: float = bullet.pos.angle_to_point(enemy.pos)
		var cap := deg_to_rad(30.0) # 유도탄: a fixed 30 degrees (2026-10-23, the angle card is gone)
		var delta := wrapf(desired-float(bullet.launch_angle),-PI,PI)
		var aimed := float(bullet.launch_angle)+clampf(delta,-cap,cap)
		bullet.velocity = bullet.velocity.lerp(Vector2.from_angle(aimed)*bullet.velocity.length(),minf(1,dt*5))
		return

static func secondary(s: RefCounted, at: Vector2, velocity: Vector2, amount: float, rebound: int = 0, source: String = "main") -> void:
	if s.bullets.size() >= 180: return
	# Secondary fragments do not inherit the parent's proc stats (no recursive explosion).
	# Fragments wear the ship's own bullet look, smaller (user request 2026-10-23).
	s.bullets.append({"pos":at,"velocity":velocity,"damage":amount,"radius":3.0,"age":0.0,"hit":{},"pierce":0,"rebound":rebound,"src":source,"style":String(s.ship_id)})

static func impact(s: RefCounted, bullet: Dictionary, enemy: Dictionary) -> void:
	var amount: float = float(bullet.damage)*(1+s.stat("boss") if int(enemy.kind) in [13,14] else 1.0)
	# 약점 노출 - a hit marks the target for 3 s and a marked target takes +25% per rank;
	# 근접 사격 - a target within 260 px takes +70% per rank (2026-10-24; the first numbers were 12% / 18%).
	var weak := float(s.stat("weakpoint"))
	if weak > 0:
		if float(enemy.get("exposed_until",0.0)) > s.elapsed: amount *= 1.0 + 0.25 * weak
		enemy.exposed_until = s.elapsed + 3.0
	var close := float(s.stat("closeshot"))
	if close > 0 and s.player.distance_to(enemy.pos) < CLOSE_RANGE: amount *= 1.0 + 0.70 * close # 2026-10-24: 70% (a narrow card beats the plain ones)
	s.Synergy.focus_hit(s,bullet,enemy)
	amount = s.Synergy.target_bonus(s,enemy,amount)
	# 빙결 (Freeze): a hit on ice does +100% and cracks it, the third breaks it (a 150% burst follows the hit, then 40% slower for
	# 3 s); 스위프트's chill +30%. `no_crack`: a later segment of the same 얼음 광선 firing (one firing is one hit).
	amount = s.Freeze.on_hit(s,enemy,amount,not bool(bullet.get("no_crack",false)))
	if bullet.has("boss_share") and int(enemy.kind) in [13,14]: amount *= float(bullet.boss_share)
	if s.ship_module != null: amount *= s.ship_module.damage_factor(bullet,enemy)
	var hp_before := float(enemy.hp)
	hit(s,String(bullet.get("src","drone" if bool(bullet.get("drone",false)) else "main")),enemy,amount,true,true,"crit" if bool(bullet.get("crit",false)) else "")
	var broke: bool = s.Freeze.after_hit(s,enemy)
	if s.ship_module != null: s.ship_module.on_hit(bullet,enemy)
	# A returned ice shot freezes what it hits, unless this very hit just broke the ice there.
	if float(bullet.get("freezes",0.0)) > 0.0 and enemy.hp > 0 and not broke: s.Freeze.freeze(s,enemy,float(bullet.freezes))
	if s.stat("lifesteal") > 0: s.heal(minf(3.0,amount*0.01*s.stat("lifesteal")))
	if not bool(bullet.get("drone",false)): s.ShipKits.on_bullet_hit(s,bullet,enemy)
	# Gravity attribute on-hit hooks: 인력 장막 (pull nearby non-boss meteors) & 중력 우물 (gravity slow on enemy & nearby shots).
	var gp := float(s.stat("grav_pull"))
	if gp > 0.0 and enemy.hp > 0.0:
		var pull_r: float = 150.0 * float(s.Synergy.gravity_radius_scale(s))
		var pull_px := minf(42.0, 12.0 + 0.25 * gp)
		for other: Dictionary in nearby(s, enemy.pos, pull_r, enemy.id):
			if int(other.kind) in [13, 14, 24, 26] or bool(other.get("boss_summoned", false)): continue
			other.pos = Vector2(other.pos).move_toward(Vector2(enemy.pos), pull_px)
	var gs := float(s.stat("grav_slow"))
	if gs > 0.0:
		enemy.slow_time = maxf(float(enemy.get("slow_time", 0.0)), 2.5)
		var slow_mult := clampf(1.0 - 0.01 * gs, 0.4, 1.0)
		var epos := Vector2(enemy.pos)
		for h: Dictionary in s.hostile:
			if epos.distance_squared_to(Vector2(h.pos)) <= 130.0 * 130.0 and not bool(h.get("grav_slowed", false)):
				h.velocity = Vector2(h.velocity) * slow_mult
				h.grav_slowed = true
	s.feedback.emit("hit_enemy",enemy.pos)
	var rank := float(bullet.get("missile",0))
	if rank > 0:
		var radius := 55+20*rank
		for other: Dictionary in nearby(s,enemy.pos,radius,enemy.id): hit(s,"missile",other,bullet.damage*(0.45+0.1*rank),true,true,"blast")
		visual(s,"blast",enemy.pos,radius)
	var source: Dictionary = enemy
	var shock: float = s.Synergy.shock_scale(s)
	for i in (int(bullet.get("cascade",0))+(int(s.stat("arc_reach")) if float(bullet.get("cascade",0)) > 0 else 0)):
		var options := nearby(s,source.pos,145,source.id)
		if options.is_empty(): break
		var other: Dictionary = options[0]
		hit(s,"cascade",other,bullet.damage*0.55*shock,true,true,"shock")
		visual(s,"chain",source.pos,32,other.pos)
		source = other
	rank = float(bullet.get("incendiary",0))
	if rank > 0:
		enemy.burn = maxf(float(enemy.get("burn",0)),enemy.max_hp*0.01*rank*(BOSS_BURN if int(enemy.kind) in [13,14] else 1.0))
		enemy.burn_time = s.Synergy.burn_time(s)
		var spread := float(s.stat("ignite_area"))
		if spread > 0:
			for other: Dictionary in nearby(s,enemy.pos,spread,enemy.id):
				other.burn = maxf(float(other.get("burn",0)),other.max_hp*0.01*rank*(BOSS_BURN if int(other.kind) in [13,14] else 1.0))
				other.burn_time = s.Synergy.burn_time(s)
			visual(s,"blast",enemy.pos,spread)
	var execution := float(bullet.get("execute",0))
	var threshold: float = s.Synergy.execute_line(s,execution,enemy)
	# A boss (only 리퍼 executes them) only when this hit really landed: a shield, a transformation or the awakening stop it.
	var landed: bool = not int(enemy.kind) in [13,14] or float(enemy.hp) < hp_before
	if threshold > 0 and landed and enemy.hp > 0 and not s.Hack.is_hacked(enemy) and enemy.hp/enemy.max_hp < threshold:
		execute(s,enemy,String(bullet.get("src","drone" if bool(bullet.get("drone",false)) else "main"))) # the executing shot owns the kill
	rank = float(bullet.get("knockback",0))
	var mass: float = MASSES[clampi(int(enemy.kind),0,MASSES.size()-1)]
	if rank > 0 and is_finite(mass) and not s.SpecialEnemies.rush_locked(enemy): # a 차원 추격자 keeps its warned line
		enemy.velocity += s.player.direction_to(enemy.pos)*260*rank/maxf(0.25,mass) # 2026-10-29: harder again (150, first 55)
		s.SpecialEnemies.MeteorShove.mark(s, enemy) # a meteor knocked into a wall takes its wall damage
	var rebounds := int(bullet.get("rebound",0))
	if rebounds > 0:
		for candidate: Dictionary in nearby(s,enemy.pos,INF,enemy.id):
			if bullet.hit.has(candidate.id): continue
			var other: Dictionary = s.Hack.prefer(s,candidate) # 해킹: a rebound skips a hacked meteor when an unhacked one is close
			if bullet.hit.has(other.id): other = candidate
			# 2026-10-24 (it crawled at 235 px/s): a bounce flies faster than the ship's own shots, whatever the shot it came from.
			var bounce_speed: float = maxf(420.0, 304.75 * s.velocity_scale() * float(s.ShipKits.weapon(String(s.ship_id)).speed) * 1.2)
			secondary(s,enemy.pos,enemy.pos.direction_to(other.pos)*bounce_speed,bullet.damage*0.45*shock,rebounds-1,"rebound")
			break
	var fragments := int(bullet.get("shrapnel",0))
	if fragments > 0:
		for i in mini(8,fragments*4): secondary(s,enemy.pos,Vector2.from_angle(i*TAU/mini(8,fragments*4))*180,bullet.damage*0.24,0,"shrapnel")
	s.Synergy.frost_shot_zone(s,enemy.pos)
	var blast: float = s.stat("blast")
	var chain: int = s.Synergy.chain_targets(s)
	if blast > 0 or chain > 0:
		var others := nearby(s,enemy.pos,s.Synergy.chain_reach(s,maxf(130,blast)),enemy.id)
		for i in others.size():
			var other: Dictionary = others[i]
			if enemy.pos.distance_to(other.pos) < blast or i < chain:
				hit(s,"chain" if i < chain else "blast",other,bullet.damage*0.35*(shock if i < chain else 1.0),true,true,"shock" if i < chain else "blast")
				if i < chain:
					visual(s,"chain",enemy.pos,0,other.pos)
					s.Synergy.shock_hit(s,other)
		if blast > 0: visual(s,"blast",enemy.pos,blast)

static func drone_position(s: RefCounted, i: int, count: int) -> Vector2:
	return s.player+Vector2.from_angle(s.elapsed*0.72+i*TAU/maxi(1,count))*(54+4*sin(s.elapsed*1.1+i))

static func meteor(s: RefCounted, count: int, source: String = "meteor") -> void:
	# 2026-10-24 (user: like a boss pattern): stars rain at random spots in the thickest crowds -- each picks a crowded meteor, lands near
	# it with a marked circle, and hurts everything in STAR_RADIUS when it hits.
	var alive: Array[Dictionary] = []
	for enemy: Dictionary in s.enemies:
		if enemy.hp > 0 and s.field.has_point(enemy.pos): alive.append(enemy)
	if alive.is_empty(): return
	var crowd: Array = []
	for enemy: Dictionary in alive:
		var near := 0
		for other: Dictionary in alive:
			if Vector2(other.pos).distance_squared_to(enemy.pos) < 160.0 * 160.0: near += 1
		crowd.append([near, enemy])
	crowd.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	var pool := crowd.slice(0, maxi(3, crowd.size() / 2))
	for i in count:
		var centre: Dictionary = pool[s.rng.randi_range(0, pool.size() - 1)][1]
		var land: Vector2 = Vector2(centre.pos) + Vector2.from_angle(s.rng.randf() * TAU) * s.rng.randf_range(0.0, 70.0)
		var from: Vector2 = land + Vector2(-190, -430).rotated(s.rng.randf_range(-0.25, 0.25))
		s.falling_stars.append({"target": -1, "from": from, "to": land, "age": -float(i) * 0.12, "time": STAR_FALL + s.rng.randf_range(0.0, 0.15),
			"damage": s.attack_damage() * METEOR_HIT, "source": source})

const STAR_RADIUS := 85.0
const STAR_FALL := 0.5

## Moves the falling stars; on landing each hits its target (if it still lives) and leaves a burst.
static func step_falling_stars(s: RefCounted, dt: float) -> void:
	for star: Dictionary in s.falling_stars.duplicate():
		star.age = float(star.age) + dt
		if float(star.age) < float(star.time): continue
		s.falling_stars.erase(star)
		for enemy: Dictionary in s.enemies.duplicate():
			if enemy.hp > 0 and Vector2(enemy.pos).distance_to(star.to) < STAR_RADIUS + float(enemy.radius) * 0.5:
				hit(s, String(star.source), enemy, float(star.damage), true, true, "blast")
		visual(s, "star_impact", star.to, STAR_RADIUS)
		s.shake.emit(2.5, 0.12)

const ORBIT_HIT := 3.5 # 2026-12-15 buff: 350% attack + faster spin + bullet intercept
## 근접 사격's "close": within this distance of the ship (drawn as a blue ring while the card is held).
const CLOSE_RANGE := 260.0
const ORBIT_GAP := 0.35
const ORBIT_SPEED := 3.8
const ORBIT_RADIUS := 90.0
const ORBIT_HIT_R := 22.0

static func skills(s: RefCounted, dt: float, target: Dictionary, mouse: Vector2) -> void:
	var orbit_count := int(s.stat("orbit"))
	var orbit_pts: Array[Vector2] = []
	for i in orbit_count:
		orbit_pts.append(s.player + Vector2.from_angle(s.elapsed * ORBIT_SPEED + i * TAU / maxi(1, orbit_count)) * ORBIT_RADIUS)
	# Rotating satellites intercept incoming hostile bullets on contact!
	if orbit_count > 0 and not s.hostile.is_empty():
		for hi in range(s.hostile.size() - 1, -1, -1):
			var h: Dictionary = s.hostile[hi]
			var hpos := Vector2(h.pos)
			var hr := float(h.get("radius", 6.0))
			var blocked := false
			for at: Vector2 in orbit_pts:
				if at.distance_to(hpos) <= ORBIT_HIT_R + hr:
					blocked = true
					break
			if blocked:
				s.effect.emit("spark", hpos, Vector2.ZERO, 10.0)
				s.hostile.remove_at(hi)
	for enemy: Dictionary in s.enemies:
		if s.stat("storm") > 0: hit(s,"storm",enemy,s.attack_damage()*STORM_RATE*s.stat("storm")*dt,true,true,"shock")
		for i in orbit_count:
			var at: Vector2 = orbit_pts[i]
			var key := "orbit_%d" % i
			if at.distance_to(enemy.pos) < enemy.radius + ORBIT_HIT_R and float(s.elapsed) >= float(enemy.get(key, -99.0)):
				enemy[key] = float(s.elapsed) + ORBIT_GAP
				hit(s,"orbit",enemy,s.attack_damage()*ORBIT_HIT*s.Synergy.summon_scale(s),true,true,"summon")
	s.drone_timer -= dt
	if s.drone_count() > 0 and s.drone_timer <= 0:
		var targets := nearby(s,mouse,INF)
		if not s.boss_cores.is_empty():
			targets.assign(s.boss_cores)
			targets.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return mouse.distance_squared_to(a.pos) < mouse.distance_squared_to(b.pos))
		if not targets.is_empty():
			s.drone_timer = s.Synergy.drone_interval(s)
			var count: int = s.drone_count()
			for i in count:
				var at := drone_position(s,i,count)
				# Source shot(): a homing drone round follows the player's aim target, not the drone's own.
				var homing_id := int(target.id) if not target.is_empty() and target.hp > 0 else 0
				s.fire_bullet(at,at.direction_to(targets[0].pos),s.attack_damage()*0.6*s.Synergy.summon_scale(s),homing_id,true)
	var old: float = s.special_timer
	s.special_timer += dt
	s.freeze_timer -= dt
	if s.stat("freeze") > 0 and s.freeze_timer <= 0:
		var rank := mini(3,int(s.stat("freeze")))
		var radius: float = (110+30*rank)*0.75*s.Synergy.field_scale(s)
		var at: Vector2 = s.player if target.is_empty() else target.pos
		if s.fields.size() < s.Synergy.zone_limit(s): s.fields.append({"pos":at,"radius":radius,"power":s.Synergy.zone_power(s,minf(0.90,(0.30+0.12*rank)*1.30)),"life":s.Synergy.zone_life(s,3.4),"age":0.0})
		s.freeze_timer = maxi(1,4-rank)*s.Synergy.zone_rate(s)
		visual(s,"freeze",at,radius)
	for effect: String in PERIODS:
		var period: float = PERIODS[effect]
		if s.stat(effect) <= 0 or int(old/period) >= int(s.special_timer/period): continue
		if effect == "meteor":
			meteor(s,6*int(s.stat(effect)))
			continue
		if effect == "singularity": s.hostile.clear()
		if effect == "nova":
			for bullet: Dictionary in s.hostile.duplicate():
				if s.player.distance_to(bullet.pos) <= 250: s.hostile.erase(bullet)
		visual(s,effect,s.player,250 if effect == "nova" else 500)
		for enemy: Dictionary in s.enemies:
			if effect == "sun" and absf(enemy.pos.x-s.player.x) >= SUN_HALF_WIDTH+enemy.radius: continue
			if effect == "nova" and s.player.distance_to(enemy.pos) > 250+enemy.radius: continue
			var amount: float = s.attack_damage()*5*s.stat(effect)
			if effect == "judgment": amount = s.attack_damage()*(JUDGMENT_BOSS if int(enemy.kind) in [13,14] else JUDGMENT_HIT)
			elif effect == "singularity": amount = s.attack_damage()*SINGULARITY_HIT
			elif effect == "nova": amount = s.attack_damage()*2
			hit(s,effect,enemy,amount,true,true,"frost" if effect == "freeze" else "blast")

const HOSTILE_SCALE := 1.4
const SUN_HALF_WIDTH := 56.25 * 1.5 # 태양광선 50% wider (2026-10-29)

static func hostile_step(s: RefCounted, dt: float) -> void:
	# Worked out once a tick, not per shot (2026-10-30 perf: 236 shots cost 0.32 ms a frame here, ~3 ms on the target laptop).
	var centre: Vector2 = s.hit_center()
	var catch_radius: float = s.hit_radius()
	var cull: Rect2 = s.cull_rect()
	var base_scale: float = maxf(0.3, 1 - s.stat("slow"))
	var no_fields: bool = s.fields.is_empty()
	var wells := mini(4, int(s.stat("gravity")))
	# The ship's zone (오라클: shots inside it fly slower; outside at full speed again).
	var zone: Vector2 = s.ship_module.shot_zone() if s.ship_module != null else Vector2(0.0, 1.0)
	var zone_reach := zone.x * zone.x
	var ship_at: Vector2 = s.player
	# Shooters whose new shots fly slower (스펙터's virus); each shot is scaled once, on its first tick here.
	var slow_owners: Dictionary = s.ship_module.shot_slow_owners() if s.ship_module != null else {}
	# A hacked 프리즘's violet rings stop hostile shots and break (2026-12-12 user); none on the field costs nothing.
	var ally_edges: Array = s.SpecialEnemies.ally_prism_edges(s) if not s.prism_waves.is_empty() else []
	for bullet: Dictionary in s.hostile.duplicate():
		if not slow_owners.is_empty() and not bullet.has("owner_slowed"):
			bullet.owner_slowed = true
			var share: float = float(slow_owners.get(int(bullet.get("owner", 0)), 1.0))
			if share < 1.0: bullet.velocity = Vector2(bullet.velocity) * share
		if bullet.has("program"): s.BossMoves.steer(s,bullet,dt)
		if float(bullet.get("curve_rate", 0.0)) != 0.0:
			bullet.velocity = Vector2(bullet.velocity).rotated(float(bullet.curve_rate) * dt)
		if float(bullet.get("homing_timer",0)) > 0:
			bullet.homing_timer = maxf(0,float(bullet.homing_timer)-dt)
			var current: float = bullet.velocity.angle()
			var desired: float = bullet.pos.angle_to_point(s.nearest_pilot_pos(Vector2(bullet.pos)))
			var turn := clampf(wrapf(desired-current,-PI,PI),-1.4*dt,1.4*dt)
			bullet.velocity = Vector2.from_angle(current+turn)*bullet.velocity.length()
		if bool(bullet.get("temporal",false)):
			if not bool(bullet.get("target_locked",false)) and float(bullet.get("age",0)) >= float(bullet.retarget_at):
				bullet.target_locked = true
				bullet.target_pos = s.nearest_pilot_pos(Vector2(bullet.pos))
				bullet.turn_left = 0.35
				if bool(bullet.get("void_rift", false)): bullet.velocity = Vector2(bullet.velocity) * 6.0 # 40% -> 240%: slow, then a sudden dash
			if float(bullet.get("turn_left",0)) > 0:
				var current_angle: float = bullet.velocity.angle()
				var target_angle: float = bullet.pos.angle_to_point(bullet.target_pos)
				var turn_step: float = minf(1.0,dt/maxf(0.0001,float(bullet.turn_left)))
				var speed: float = bullet.velocity.length()
				bullet.velocity = Vector2.from_angle(lerp_angle(current_angle,target_angle,turn_step))*speed
				bullet.turn_left = maxf(0,float(bullet.turn_left)-dt)
		# Infected 산탄: stop for a moment after `regroup` s, then fly back at the ship (2026-10-30).
		if bullet.has("regroup"):
			var age_now := float(bullet.get("age", 0.0))
			if age_now >= float(bullet.regroup) and not bool(bullet.get("regrouped", false)):
				if not bullet.has("regroup_speed"):
					bullet.regroup_speed = Vector2(bullet.velocity).length()
					bullet.curve_rate = 0.0
				bullet.velocity = Vector2.ZERO
				if age_now >= float(bullet.regroup) + 0.25:
					var regroup_at: Vector2 = s.nearest_pilot_pos(Vector2(bullet.pos)) if s.is_multi_pilot() else centre
					bullet.velocity = Vector2(bullet.pos).direction_to(regroup_at) * float(bullet.regroup_speed)
					bullet.regrouped = true
		# Infected 단발: the big shot bursts into eight small ones 150 px from the ship (2026-10-30).
		var burst_ref: Vector2 = s.nearest_pilot_pos(Vector2(bullet.pos)) if s.is_multi_pilot() else centre
		if bool(bullet.get("burst_near", false)) and float(bullet.get("age", 0.0)) > 0.3 and Vector2(bullet.pos).distance_to(burst_ref) < 150.0:
			var speed_now: float = Vector2(bullet.velocity).length()
			for k in 8:
				s.hostile.append({"pos": Vector2(bullet.pos), "velocity": Vector2.from_angle(float(k) * TAU / 8.0 + 0.2) * speed_now * 0.9,
					"damage": float(bullet.damage) * 0.5, "radius": 6.0, "source": 6, "age": 0.0, "owner": int(bullet.get("owner", -1))})
			visual(s, "blast", bullet.pos, 40.0)
			s.hostile.erase(bullet)
			continue
		var previous: Vector2 = bullet.pos
		var zone_scale: float = zone.y if zone.x > 0.0 and Vector2(bullet.pos).distance_squared_to(ship_at) < zone_reach else 1.0
		bullet.pos += bullet.velocity*dt*(base_scale if no_fields else motion_scale(s,bullet.pos,true))*zone_scale
		bullet.age = float(bullet.get("age",0))+dt
		var radius := float(bullet.get("radius",5))
		if not ally_edges.is_empty() and s.SpecialEnemies.shot_breaks_ally_prism(s, bullet, previous, ally_edges):
			s.hostile.erase(bullet)
			continue
		# 빙결 반사탄: a shot reaching the ship while the parry is open goes back to its shooter as ice (Parry).
		if s.parry_time > 0.0 and s.Parry.catch(s,bullet,previous):
			s.hostile.erase(bullet)
			continue
		# A new ship's own way with shots (미러: the parry after a dash, its ultimate, the shield sending them back).
		if s.ship_module != null and s.ship_module.catch_shot(bullet,previous):
			s.hostile.erase(bullet)
			continue
		# Source: hostile shots pass through the wreck during the death sequence.
		# The shield bubble catches shots at its own edge; without it the hull's small circle does (2026-10-21).
		if not s.dying and not s.pilot0_downed and s.segment_hits(previous,bullet.pos,centre,catch_radius+radius) and not (s.ship_module != null and s.ship_module.shot_misses(bullet)):
			if s.shield_up():
				s.shield_hit_pos = s.shield_draw_center()+s.shield_draw_center().direction_to(bullet.pos)*s.shield_draw_radius() # the ripple on the drawn rim
				s.shield_hit = 1.0
			# Only the original 시공 도약's shots call up a copy; a copy's own shots do not split again (2026-10-29 user).
			if bool(bullet.get("temporal",false)) and not bool(bullet.get("no_summon",false)): s.queue_temporal_summon(s.player, bool(bullet.get("void_rift",false)))
			# Meteor shots hit 1.4x harder since 2026-10-22 (user: no tension); boss shots are set in BossFlow.RANGED_DAMAGE.
			var shot_damage: float = INF if bool(bullet.get("boundless", false)) else float(bullet.damage) * (1.0 if int(bullet.get("source",-1)) in [13,14] else HOSTILE_SCALE)
			s.hurt(shot_damage, bool(bullet.get("lethal",false)), int(bullet.get("owner", 0)))
			s.hostile.erase(bullet)
			continue
		if not s.dying and s.is_multi_pilot():
			var hit_wingman := false
			for wi in range(1, s.pilots.size()):
				var wp: RefCounted = s.pilots[wi]
				if not bool(wp.is_alive()): continue
				if s.segment_hits(previous, bullet.pos, Vector2(wp.hit_center()), float(wp.hit_radius()) + radius):
					if bool(bullet.get("temporal", false)) and not bool(bullet.get("no_summon", false)): s.queue_temporal_summon(Vector2(wp.pos), bool(bullet.get("void_rift", false)))
					var shot_dmg: float = INF if bool(bullet.get("boundless", false)) else float(bullet.damage) * (1.0 if int(bullet.get("source", -1)) in [13, 14] else HOSTILE_SCALE)
					s.hurt_pilot(wp, shot_dmg, bool(bullet.get("lethal", false)))
					s.hostile.erase(bullet)
					hit_wingman = true
					break
			if hit_wingman: continue
		var count := wells
		for i in count:
			var at: Vector2 = s.player+Vector2.from_angle(s.elapsed*1.8+i*TAU/count)*84
			var distance: float = at.distance_to(bullet.pos)
			if distance < 22+radius:
				s.hostile.erase(bullet)
				visual(s,"gravity",at,18)
				break
			if distance < 110:
				bullet.velocity += bullet.pos.direction_to(at)*pow(1-distance/110,2)*1900*dt
				break
		# Source: -40..1320 by Arcade y -40..770, i.e. 50 px above to 40 px below the screen here.
		if bullet.age >= 16 or not cull.has_point(bullet.pos): s.hostile.erase(bullet)
	while s.hostile.size() > 240: s.hostile.pop_front()

static func on_kill(s: RefCounted, enemy: Dictionary, defer_creation_heal: bool = false) -> void:
	if int(enemy.kind) != 24 and s.rng.randf() < minf(0.08,0.01+s.stat("buff_drop")):
		if s.buff_pickups.size() < 8:
			var keys := BUFFS.keys()
			for key: String in s.ShipKits.traits(s).get("no_buffs", []): keys.erase(key) # 플레어: no 다중 사격 (user 2026-10-29)
			s.buff_pickups.append({"pos":enemy.pos,"kind":keys[s.rng.randi_range(0,keys.size()-1)],"age":0.0})
	var creation: bool = s.stat("creation") > 0
	if int(enemy.kind) == 12 or creation:
		for other: Dictionary in nearby(s,enemy.pos,100,enemy.id): hit(s,"creation" if creation else "kind12",other,s.attack_damage()*1.5,true,true,"blast")
	if creation:
		visual(s,"blast",enemy.pos,100)
		if not defer_creation_heal: finish_kill(s,enemy)

static func finish_kill(s: RefCounted, enemy: Dictionary) -> void:
	if s.stat("creation") > 0:
		s.heal(2)

static func collect(s: RefCounted, kind: String) -> void:
	if not BUFFS.has(kind): return
	s.powers_collected += 1
	match kind:
		"explosion":
			for enemy: Dictionary in s.enemies: hit(s,"buff_explosion",enemy,maxf(45,s.attack_damage()*5),true,true,"blast")
		"repair": s.heal(maxf(20,s.max_hp*0.5))
		"phase": s.phase_charges = mini(3,s.phase_charges+1)
		"absorb":
			for gem: Dictionary in s.gems: gem.attract = maxf(gem.attract,1.2)
			for merge: Dictionary in s.gem_merges: merge.age = maxf(float(merge.age),1.05)
		_:
			var duration: float = BUFFS[kind]
			s.active_buffs[kind] = maxf(duration,float(s.active_buffs.get(kind,0))+duration*0.35)
	visual(s,"buff",s.player,55)

static func collect_for_pilot(s: RefCounted, kind: String, p: RefCounted) -> void:
	if p == null or int(p.index) == 0:
		collect(s, kind)
		return
	if not BUFFS.has(kind): return
	s.powers_collected += 1
	match kind:
		"explosion":
			var prev_pid: int = int(s.active_pilot_id)
			s.active_pilot_id = int(p.index)
			for enemy: Dictionary in s.enemies: hit(s, "buff_explosion", enemy, maxf(45.0, float(p.attack_damage()) * 5.0), true, true, "blast")
			s.active_pilot_id = prev_pid
		"repair": p.heal(maxf(20.0, float(p.max_hp) * 0.5))
		"phase": p.phase_charges = mini(3, int(p.phase_charges) + 1)
		"absorb":
			for gem: Dictionary in s.gems: gem.attract = maxf(gem.attract, 1.2)
			for merge: Dictionary in s.gem_merges: merge.age = maxf(float(merge.age), 1.05)
		_:
			var duration: float = BUFFS[kind]
			p.active_buffs[kind] = maxf(duration, float(p.active_buffs.get(kind, 0.0)) + duration * 0.35)
	visual(s, "buff", Vector2(p.pos), 55)

static func pickups(s: RefCounted, dt: float) -> void:
	for pickup: Dictionary in s.buff_pickups.duplicate():
		pickup.age += dt
		var near_p: RefCounted = s.nearest_pilot(Vector2(pickup.pos)) if s.is_multi_pilot() else null
		var near_pos: Vector2 = Vector2(near_p.pos) if near_p != null else Vector2(s.player)
		var distance: float = pickup.pos.distance_to(near_pos)
		if distance < 145: pickup.pos = pickup.pos.move_toward(near_pos,minf(650,90+(145-distance)*5)*dt)
		if pickup.pos.distance_to(near_pos) < 22.5:
			if near_p != null: collect_for_pilot(s, pickup.kind, near_p)
			else: collect(s, pickup.kind)
			s.buff_pickups.erase(pickup)
		elif pickup.age > 12:
			s.buff_pickups.erase(pickup)
			s.effect.emit("pickup_pop", pickup.pos, Vector2.ZERO, 22.0) # gone with a small pop (2026-10-24)
