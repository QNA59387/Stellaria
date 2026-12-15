extends RefCounted
## A ship's own rules (2026-12-12, the eight new ships; docs/ai/MOBILE_PLAN.md "Agreed ship designs"; the original six since P3-01).
## RunState.apply_ship makes one for the run (ShipModules.make) and calls these hooks; every default leaves the game as it is, so a
## ship overrides only what is its own. Numbers live in the ship's file next to the rule that uses them. A module may also define
## `const KIT := {...}`: the traits the shared code reads without a module instance (ShipModules.kit, RunState.kit_flag) -- the
## base defines none, so a ship without KIT has no traits.

var s: RefCounted # the RunState

## The card effects every shot of the ship carries (RunState.fire_bullet copies the same stats into its bullets).
const CARD_KEYS := ["missile", "cascade", "incendiary", "execute", "knockback", "rebound", "shrapnel"]

func _init(state: RefCounted) -> void:
	s = state

## True: the ship does not fire RunState's bullet volley; `fire` runs every tick it may shoot instead.
func own_gun() -> bool:
	return false

## Every tick the ship may shoot (firing, a target, not dying): `target` is RunState's aim target.
func fire(_target: Dictionary, _dt: float) -> void:
	pass

## Every tick regardless of firing state (for hold-charge / release weapons like 노바 코어).
func fire_state(_firing: bool, _target: Dictionary, _mouse: Vector2, _dt: float) -> void:
	pass

## True to temporarily forbid dashing (e.g. 노바 코어 collapsing ultimate penalty).
func block_dash() -> bool:
	return false

## Called whenever the player takes real damage to shield or HP (e.g. 노바 코어 ult hit-cancel).
func on_player_hit(_amount: float) -> void:
	pass

## Every tick, firing or not: the ship's timers, summons and zones.
func step(_dt: float) -> void:
	pass

## Dash cells the ship's own rules add (RunState.max_stamina; 팬텀's 연속 섬광 +1).
func bonus_cells() -> int:
	return 0

## How many drones circle the ship and shoot (Effects.skills, world.gd).
func drone_count() -> int:
	return mini(7, int(s.stat("drone")))

## Drone fire rate multiplier (Synergy.drone_interval divides by it).
func drone_rate() -> float:
	return 1.0

## Main-gun fire rate multiplier.
func rate_factor() -> float:
	return 1.0

## A bullet RunState's gun just made (RunState.fire_bullet, the ship's own shots, not drones): the ship may change it (aim, pierce,
## damage ...; 오라클 leads its target).
func shaped(_bullet: Dictionary) -> void:
	pass

## A hit for Effects.impact made by the module itself (a beam tick, a disc, a scythe): `fields` plus the on-hit card effects
## (미사일, 연쇄, 화상, 처형 ...) that every bullet of the ship carries.
func shot(fields: Dictionary) -> Dictionary:
	for key: String in CARD_KEYS: fields[key] = s.stat(key)
	return fields

## The enemies (and boss cores) that may be within `radius` of the segment `a`-`b`: RunState's shot grid (built each tick;
## GRID_SLACK covers a tick of movement) when it matches the live lists, else all of them.
func near(a: Vector2, b: Vector2, radius: float) -> Array:
	if s._grid.is_empty() or s._grid_list.size() != s.enemies.size() + s.boss_cores.size(): return s.enemies + s.boss_cores
	return s._grid_near(a, b, radius)

## Multiplier on one of the ship's hits (Effects.impact) before it lands.
func damage_factor(_bullet: Dictionary, _enemy: Dictionary) -> float:
	return 1.0

## One of the ship's bullets hit `enemy` (after the damage).
func on_hit(_bullet: Dictionary, _enemy: Dictionary) -> void:
	pass

## An enemy died.
func on_kill(_enemy: Dictionary) -> void:
	pass

## The ship dashed toward `direction`.
func on_dash(_direction: Vector2) -> void:
	pass

## A ram (RunState._resolve_enemy_contacts) just landed on `enemy` for `amount` (타이탄's 돌격 장갑 lands it again).
func on_ram(_enemy: Dictionary, _amount: float) -> void:
	pass

## Wall bounces a main-gun lance or beam gets on top of its own (피어서's 다중 반사).
func extra_bounces() -> int:
	return 0

## A shot of the ship (or a beam's corner) bounced off the wall at `at`; `normal` points back into the field.
func on_bounce(_shot: Dictionary, _at: Vector2, _normal: Vector2) -> void:
	pass

## A hit of the ship's beam that skips Effects.impact (past the first twelve, the afterglow): 피어서's 흡혈 창 still counts it.
func lance_hit(_enemy: Dictionary) -> void:
	pass

## A shot of the ship marked `burst` touched `victim` (or reached its aim point: `victim` empty) at `at`; RunState then removes it
## (타이탄's 요새 포격: the shell's blast).
func shot_burst(_bullet: Dictionary, _victim: Dictionary, _at: Vector2) -> void:
	pass

## An enemy shot is about to reach the ship (Effects.hostile_step, before it hits): true when the ship took it its own way (the shot
## is then removed and does no damage).
func catch_shot(_shot: Dictionary, _previous: Vector2) -> bool:
	return false

## The ship's zone for enemy shots, read once a tick by Effects.hostile_step: x = radius (0: none), y = the speed of a shot inside it
## (오라클: half speed within 150).
func shot_zone() -> Vector2:
	return Vector2(0.0, 1.0)

## Enemy id -> the speed share of that enemy's new shots (스펙터's virus: 0.7), read once a tick by Effects.hostile_step; each shot
## is scaled once, on its first tick.
func shot_slow_owners() -> Dictionary:
	return {}

## An enemy shot has reached the ship: true when it passes through this time and flies on (오라클's 예지 회피, its marked
## shooters). Mark the shot (`passed`) so it keeps passing on the next frames.
func shot_misses(_shot: Dictionary) -> bool:
	return false

## The ship's shield just broke (RunState.hurt).
func on_shield_break() -> void:
	pass

## A laser touched the ship (the laser sites call it after Parry.laser): true when the ship took it its own way and it does not
## hurt (미러's 거울 결계 sends it back harmlessly); false: the hit goes through RunState.hurt as usual.
func on_laser(_owner_id: int, _hazard: Dictionary) -> bool:
	return false

## The highest execution line (처형) the cards can reach: 50% for ordinary enemies, none for bosses (리퍼 raises both).
func execute_cap(boss: bool) -> float:
	return 0.0 if boss else 0.5

## True when `enemy` counts as a boss for the execution line besides the bosses themselves (리퍼: 차원 추격자, 보물 운석).
func bosslike(_enemy: Dictionary) -> bool:
	return false

## The ship executed `enemy` (Effects.execute; its health is already 0).
func on_execute(_enemy: Dictionary) -> void:
	pass

## The hacking rules a ship changes (Hack asks; 스펙터): extra hacked at once, the hack length factor, the release burst factor,
## whether hits on hacked meteors also land at once, and whether hacked meteors may fight each other.
func hack_slots() -> int:
	return 0

func hack_length_factor() -> float:
	return 1.0

func hack_burst_factor() -> float:
	return 1.0

func hack_through() -> bool:
	return false

func hack_infighting() -> bool:
	return false

## How much faster hacked meteors' attack clocks run (스펙터's 루트 권한: 1.4).
func hack_attack_rate() -> float:
	return 1.0

## A hacked meteor's release burst of `burst` just landed on `enemy` (스펙터 splashes it round).
func on_hack_release(_enemy: Dictionary, _burst: float) -> void:
	pass

## A tap of RunState's gun (RunState._volley, follow-up taps too): true when the ship fired it its own way instead (스플리터's
## 레일건: one rail carrying the tap's shots).
func volley(_target: Dictionary, _factor: float, _count: int) -> bool:
	return false

## 스플리터's 분열: which pull bursts (ShipKits.extra_shots), and the pull mark (과충전).
func burst_every() -> int:
	return 4

## Extra shots on this tap of RunState's gun (ShipKits.extra_shots; 스플리터's 분열 counts its pulls here).
func extra_shots() -> int:
	return 0

## This pull is overcharged (RunState._volley; 스플리터's 과충전).
func charged_pull() -> bool:
	return false

## One of the ship's own gun shots hit `enemy` (ShipKits.on_bullet_hit, after the damage, before the start upgrades' hit rules):
## 플레어's flame sets it alight, 피어서's lance grows.
func gun_hit(_bullet: Dictionary, _enemy: Dictionary) -> void:
	pass

func mark_pull(_volley: int) -> void:
	pass

## 플레어's flamethrower asks (RunState._flamethrower, flame_covers, flame_reach): whether 용의 숨결's jet replaces the cone, whether a
## body is inside it, the reach and damage factors, the puffs' direction; and tells every damage tick.
func breath_on() -> bool:
	return false

func breath_covers(_at: Vector2, _radius: float) -> bool:
	return false

func flame_reach_factor() -> float:
	return 1.0

func flame_factor() -> float:
	return 1.0

func breath_puff_dir(facing: Vector2, _ring: bool) -> Vector2:
	return facing

func on_flame_tick(_span: float) -> void:
	pass

## 용의 숨결's jets as polygons (world.gd draws them in place of the cone); empty without it.
func jet_shapes() -> Array:
	return []

## Drawn on the ground layer, under the meteors (world.gd, right after the cold trail; 플레어's 불길 지대).
func draw_ground(_canvas: Node2D) -> void:
	pass

## The ship screen's one-target damage a second (Ships.raw_metrics) with what the gun alone leaves out: drones, blinks, hacked
## allies. `dps` is the gun's figure, crits included.
func preview_dps(dps: float) -> float:
	return dps

## The ship's own button (PC: right click; mobile: the ship button later): true when it did something.
func ship_action(_at: Vector2) -> bool:
	return false

## A left click on the field: true when the ship took it (리퍼's ultimate throws a scythe there), so it does not also move the ship.
func field_click(_at: Vector2) -> bool:
	return false

## A fatal hit: true when the ship's own rule held it off (a tier 3 B revive perk).
func save_from_death() -> bool:
	return false

## The ship's ultimate: true when this module has one (Ultimates.activate calls `ultimate`, Ultimates.step calls `step_ultimate`).
## The cast of the ultimate: the ship's own look drawn over world.gd's common flash (`cast` 0 to 1 over 1.2 s, `col` its ult
## colour, `view` the part of the world on screen). Nothing by default.
func draw_ult_cast(_canvas: Node2D, _glows: Array, _cast: float, _at: Vector2, _reach: float, _col: Color, _view: Rect2) -> void:
	pass

func has_ultimate() -> bool:
	return false

func ultimate() -> void:
	pass

func step_ultimate(_dt: float) -> void:
	pass

## P3-08..10 Start Upgrades 4 & 5 hooks (default no-op so untouched ships stay unchanged).
func on_volley_fired(_target: Dictionary, _factor: float, _count: int) -> void:
	pass

func on_damage_taken_scale() -> float:
	return 1.0

func on_shield_absorbed(_amount: float) -> void:
	pass

func shatter_power_bonus() -> float:
	return 0.0

func seeker_power_bonus() -> float:
	return 0.0

func on_shatter(_enemy: Dictionary) -> void:
	pass

func on_shatter_kill(_enemy: Dictionary) -> void:
	pass

func on_rewind_complete(_healed_hp: bool) -> void:
	pass

func ult_charge_factor() -> float:
	return 1.0

func allow_ult_charge_while_active() -> bool:
	return false

func attack_bonus_factor() -> float:
	return 1.0

func shield_regen_factor() -> float:
	return 1.0

func shield_lock_factor() -> float:
	return 1.0

func is_build_mode() -> bool:
	return false

func cancel_build_mode() -> bool:
	return false

func build_time_scale(_is_multiplayer: bool) -> float:
	return 1.0

func build_status_text() -> String:
	return ""

func hud_mode_badge() -> String:
	return ""

func on_ult_pressed() -> bool:
	return false

func on_mouse_wheel(_dir: int) -> bool:
	return false

func draw_overlay(_canvas: Node2D, _view: Rect2, _cursor: Vector2) -> void:
	pass

## Called in RunState.hurt() before damage is taken (e.g. Colossus ultimate converts incoming damage to HP heal).
func absorb_hit(_amount: float) -> bool:
	return false

## Additional critical hit chance from ship passive (e.g. Colossus max-HP scaling).
func bonus_crit() -> float:
	return 0.0

## Visual ship hull draw scale multiplier (e.g. Colossus +30% ult swell).
func ship_size_scale() -> float:
	return 1.0

## Universal SPACE mid-ultimate cancel: finishes running ultimate immediately (firing its end payoff).
func cancel_ultimate() -> bool:
	var left := ult_left()
	if left <= 0.0: return false
	step_ultimate(left + 0.05)
	return true

func max_hp_cap() -> float:
	return -1.0

func max_shield_cap() -> float:
	return -1.0

func on_fatal_hit(_attacker_id: int, _damage: float) -> bool:
	return false

func strip_hp_from_cards() -> bool:
	return false

func falloff_reach_factor() -> float:
	return 1.0

func on_enemy_killed_by_hack(_enemy: Dictionary) -> void:
	pass

func extra_full_taps() -> int:
	return 0

func on_dash_end() -> void:
	pass

## Called right before a real boss (mid-boss 13 or final-boss 14; NOT dimensional rusher 26) spawns.
func on_boss_spawning(_kind: int) -> void:
	pass

## Called continuously while right-click / ship action is held during combat (e.g. Valkyrie auto-throw).
func ship_action_held(_at: Vector2) -> bool:
	return false

func speed_bonus_factor() -> float:
	return 1.0

func no_shield() -> bool:
	return false

func bonus_crit_dmg() -> float:
	return 0.0

func force_crit() -> bool:
	return false

## Seconds left of the running ultimate and its full length (the HUD's ultimate icon); 0 when it is not running.
func ult_left() -> float:
	return 0.0

func ult_total() -> float:
	return 1.0

## Cards this ship is never offered.
func excluded(_card: Dictionary) -> bool:
	return false

## world.gd hands its canvas (the World node) over to draw the ship's own things (beams, discs, scythes, drones ...).
func draw(_canvas: Node2D, _glows: Array) -> void:
	pass
