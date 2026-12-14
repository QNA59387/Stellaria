extends "res://scripts/ships/ship_module.gd"
## 오리온, the starting ship (P3-01, 2026-12-13: the original six ships moved into modules, behaviour unchanged). Its gun is
## RunState's plain volley; its trait 집중 (+30% attack, +15% speed, +30% maximum health after 3 s without a hit) lives in ShipKits and
## is switched on by KIT.focus; 역행 (the rewind) is Ultimates._orion. The perks are the shared laser / drone / dash sets
## (Synergy.SHIP_PERKS).

## What the shared code asks of the ship (ShipModules.kit). focus: 집중 (ShipKits.focused); rewind_preview: world.gd draws where the
## ready 역행 would end; twin_disrupt: 쌍열 교란 (su_orion_twin) marks every third main-gun shot of this ship.
const KIT := {
	"focus": true,
	"rewind_preview": true,
	"twin_disrupt": true,
}

const ECHO_LIFE := 3.0
const ECHO_PERIOD := 0.45
const ECHO_DAMAGE := 0.60
const NOVA_DAMAGE := 1.75
const NOVA_WIDTH := 16.0

var echoes: Array[Dictionary] = []
var _nova_volleys := 0

func _upgrade(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func has_ultimate() -> bool:
	return true

## 역행: the ship flies back along the last five seconds (Ultimates._orion).
func ultimate() -> void:
	if _upgrade("su_orion_echo"): _spawn_echo(Vector2(s.player))
	s.Ultimates._orion(s)

func on_dash(_direction: Vector2) -> void:
	if _upgrade("su_orion_echo"): _spawn_echo(Vector2(s.player))

func _spawn_echo(at: Vector2) -> void:
	echoes.append({"pos": at, "life": ECHO_LIFE, "fire_t": 0.15, "aim": Vector2(s.aim)})

func on_volley_fired(_target: Dictionary, _factor: float, _count: int) -> void:
	if not _upgrade("su_orion_nova"): return
	if float(s.hp) >= float(s.max_hp) - 0.01:
		_nova_volleys += 1
		if _nova_volleys % 2 == 0: _fire_plasma_laser()
	else:
		_nova_volleys = 0

func on_rewind_complete(healed_hp: bool) -> void:
	if _upgrade("su_orion_nova") and healed_hp: _fire_plasma_laser()

func _fire_plasma_laser() -> void:
	var from: Vector2 = Vector2(s.player)
	var dir: Vector2 = Vector2(s.aim).normalized() if Vector2(s.aim).length_squared() > 0.0 else Vector2.UP
	var reach := 1600.0
	var dmg: float = float(s.attack_damage()) * NOVA_DAMAGE * float(s.ShipKits.attack_factor(s))
	var crit: bool = s.rng.randf() < minf(1.0, 0.05 + float(s.stat("crit")))
	if crit: dmg *= 2.0 + 0.01 * float(s.stat("crit_dmg"))
	for enemy: Dictionary in (s.enemies + s.boss_cores).duplicate():
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
		var off: Vector2 = Vector2(enemy.pos) - from
		if off.dot(dir) <= 0.0 or absf(off.cross(dir)) > float(enemy.radius) + NOVA_WIDTH: continue
		if int(enemy.id) < 0: s.BossSpecial.hit_core(s, enemy, dmg)
		else:
			var hit_dmg: float = s.Freeze.on_hit(s, enemy, dmg)
			s.Effects.hit(s, "main", enemy, hit_dmg, true, true, "crit" if crit else "")
			s.Freeze.after_hit(s, enemy)
	s.beams.append({"from": from, "to": from + dir * reach, "life": 0.22, "max": 0.22, "colour": Color(0.35, 0.88, 1.0)})
	s.event.emit("laser")

func step(dt: float) -> void:
	if echoes.is_empty(): return
	for i in range(echoes.size() - 1, -1, -1):
		var ec: Dictionary = echoes[i]
		ec.life = float(ec.life) - dt
		if float(ec.life) <= 0.0:
			echoes.remove_at(i)
			continue
		ec.fire_t = float(ec.fire_t) - dt
		if float(ec.fire_t) > 0.0: continue
		ec.fire_t = ECHO_PERIOD
		var best: Dictionary = {}
		var best_d := INF
		var pos := Vector2(ec.pos)
		for enemy: Dictionary in s.enemies:
			if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy) or not s.field.has_point(enemy.pos): continue
			var d := pos.distance_squared_to(Vector2(enemy.pos))
			if d < best_d:
				best_d = d
				best = enemy
		if best.is_empty(): continue
		var dir := pos.direction_to(Vector2(best.pos))
		ec.aim = dir
		var dmg: float = float(s.attack_damage()) * ECHO_DAMAGE * float(s.ShipKits.attack_factor(s))
		s.fire_bullet(pos + dir * 12.0, dir, dmg, int(best.id), true)

func draw(canvas: Node2D, glows: Array) -> void:
	for ec: Dictionary in echoes:
		var fade := clampf(float(ec.life) / 0.5, 0.0, 1.0)
		var pos := Vector2(ec.pos)
		var dir := Vector2(ec.get("aim", Vector2.UP)).normalized()
		var side := dir.orthogonal()
		var pts := PackedVector2Array([pos + dir * 16.0, pos - dir * 10.0 + side * 11.0, pos - dir * 5.0, pos - dir * 10.0 - side * 11.0])
		canvas.draw_colored_polygon(pts, Color(0.35, 0.88, 1.0, 0.35 * fade))
		canvas.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(0.75, 0.96, 1.0, 0.8 * fade), 1.6, true)
		glows.append([pos, 26.0, Color(0.3, 0.85, 1.0, 0.35 * fade)])

## The cast of the ultimate, this ship's own look over world.gd's common flash (P3-01: moved from world._draw_ult_cast unchanged).
func draw_ult_cast(canvas: Node2D, _glows: Array, cast: float, at: Vector2, reach: float, _col: Color, _view: Rect2) -> void:
	var fade: float = 1.0 - cast
	var quick: float = clampf(cast * 2.2, 0.0, 1.0)
	# 역행 starts: a clock face snaps open round the ship, its hands spinning backwards.
	var face: float = reach * 0.35 * (0.6 + 0.4 * quick)
	canvas.draw_arc(at, face, 0.0, TAU, 64, Color(0.55, 0.85, 1.0, 0.9 * fade), 3.0, false)
	for i in 12:
		var d := Vector2.from_angle(float(i) * TAU / 12.0)
		canvas.draw_line(at + d * face * 0.84, at + d * face * (0.98 if i % 3 == 0 else 0.92), Color(0.85, 0.95, 1.0, fade), 2.0 if i % 3 == 0 else 1.2, false)
	canvas.draw_line(at, at + Vector2.from_angle(-cast * TAU * 2.0 - PI * 0.5) * face * 0.8, Color(1, 1, 1, fade), 3.0, false)
	canvas.draw_line(at, at + Vector2.from_angle(-cast * TAU * 0.5 - PI * 0.5) * face * 0.5, Color(1, 1, 1, fade), 4.0, false)
