extends RefCounted
## Shared boss presentation (docs/ai/BOSS_DESIGN.md v2, W2): time control (slow motion and the
## short freeze of a phase change), the white flash, the charge darkening with its music duck, the
## transformation frame, and the body animation slots the pattern code fills from W3 on.
##
## Presentation clocks run in real (frame) time, so a freeze or slow motion never stalls them.
## State lives on the run state (`boss_time_scale`, `boss_time_left`, `boss_flash`,
## `boss_flash_total`, `boss_charge_left`, `boss_charge_level`) and on the boss (`anim`,
## `transform`).

const BossPatterns = preload("res://scripts/combat/boss_patterns.gd")

## Charge darkening (design section 5): screen edges up to this alpha, music down this many dB.
const CHARGE_EDGE_ALPHA := 0.35
const CHARGE_DUCK_DB := -6.0
## How fast the charge level follows its target (per second).
const CHARGE_FADE := 4.0
## Death (design sections 4 and 6): slow motion for this long at this speed, with a flash.
const DEATH_SLOW_TIME := 0.6
const DEATH_SLOW_SCALE := 0.25
const DEATH_FLASH := 0.35
## Phase change (design section 0 and 4): a roar, a shake and a short freeze while the shell cracks.
const PHASE_FREEZE := {13: 0.8, 14: 0.6}
const PHASE_FLASH := 0.25
const PHASE_SHAKE := 12.0

## --- Time control ---

## Plays the world at `scale` (0 = frozen) for `seconds` of real time. A stronger effect (lower
## scale) replaces a weaker one; otherwise the longer one wins.
static func set_time(s: RefCounted, seconds: float, scale: float) -> void:
	scale = clampf(scale, 0.0, 1.0)
	if s.boss_time_left > 0.0 and scale > s.boss_time_scale: return
	var same: bool = s.boss_time_left > 0.0 and is_equal_approx(scale, s.boss_time_scale)
	s.boss_time_scale = scale
	s.boss_time_left = maxf(seconds, s.boss_time_left) if same else seconds

## The part of a real frame `dt` the simulation should advance by. Counts the time effect down.
static func scale_frame(s: RefCounted, dt: float) -> float:
	if s.boss_time_left <= 0.0: return dt
	var slowed := minf(dt, s.boss_time_left)
	s.boss_time_left = maxf(0.0, s.boss_time_left - dt)
	return slowed * s.boss_time_scale + (dt - slowed)

static func flash(s: RefCounted, seconds: float) -> void:
	if seconds >= s.boss_flash:
		s.boss_flash = seconds
		s.boss_flash_total = seconds

## 0..1 strength of the white flash now.
static func flash_strength(s: RefCounted) -> float:
	return clampf(s.boss_flash / maxf(0.01, s.boss_flash_total), 0.0, 1.0) if s.boss_flash > 0.0 else 0.0

## --- Charge darkening ---

## A heavy pattern's telegraph: darken the edges and lower the music for `seconds`.
static func charge(s: RefCounted, seconds: float) -> void:
	s.boss_charge_left = maxf(s.boss_charge_left, seconds)

static func end_charge(s: RefCounted) -> void:
	s.boss_charge_left = 0.0

static func edge_alpha(s: RefCounted) -> float:
	return CHARGE_EDGE_ALPHA * s.boss_charge_level

static func music_duck_db(s: RefCounted) -> float:
	return CHARGE_DUCK_DB * s.boss_charge_level

## Advances the presentation clocks by a real frame `dt`, and the bosses' animations and
## transformations. Called once per frame from RunState.advance_frame.
static func advance(s: RefCounted, dt: float) -> void:
	s.boss_flash = maxf(0.0, s.boss_flash - dt)
	s.boss_charge_left = maxf(0.0, s.boss_charge_left - dt)
	var target := 1.0 if s.boss_charge_left > 0.0 else 0.0
	s.boss_charge_level = move_toward(s.boss_charge_level, target, CHARGE_FADE * dt)
	for e: Dictionary in s.enemies:
		if int(e.kind) not in BossPatterns.PHASE_PATTERNS: continue
		var anim: Dictionary = e.get("anim", {})
		if not anim.is_empty():
			anim.t = float(anim.t) + dt
			if float(anim.t) >= float(anim.length): e.anim = {}
		e.transform = maxf(0.0, float(e.get("transform", 0.0)) - dt)

## --- Body animation slots ---

## Starts body animation `name` on boss `e` for `length` seconds (replaces the one running).
static func play(e: Dictionary, name: String, length: float) -> void:
	e.anim = {"name": name, "t": 0.0, "length": maxf(0.01, length)}

static func playing(e: Dictionary) -> String:
	var anim: Dictionary = e.get("anim", {})
	return "" if anim.is_empty() else str(anim.name)

## 0..1 progress of the running animation (1 when none runs).
static func progress(e: Dictionary) -> float:
	var anim: Dictionary = e.get("anim", {})
	return 1.0 if anim.is_empty() else clampf(float(anim.t) / float(anim.length), 0.0, 1.0)

## The body pose now: {"offset": Vector2, "scale": float, "spin": float, "glow": 0..1,
## "crack": 0..1}. Each animation is its own pose curve in `_pose_of`; pattern animations join
## there from W3 on (one per pattern, no shared recoil).
static func pose(e: Dictionary) -> Dictionary:
	var result := {"offset": Vector2.ZERO, "scale": 1.0, "spin": 0.0, "glow": 0.0, "crack": 0.0}
	var name := playing(e)
	if name != "": result.merge(_pose_of(name, progress(e), e), true)
	if float(e.get("transform", 0.0)) > 0.0: result.merge(_transform_pose(e), true)
	return result

## Pose curve of animation `name` at progress `t` (0..1). Pattern animations join here in W3+.
static func _pose_of(name: String, t: float, e: Dictionary) -> Dictionary:
	match name:
		"phase_up": return _phase_up_pose(t, e)
	return {}

## Phase change: the body swells, shudders and its shell cracks with light, then settles.
static func _phase_up_pose(t: float, e: Dictionary) -> Dictionary:
	var swell := sin(minf(1.0, t / 0.55) * PI)
	var shudder := (1.0 - t) * 0.06
	var jitter := Vector2(sin(t * 91.0), cos(t * 77.0)) * float(e.get("radius", 40.0)) * shudder
	return {"scale": 1.0 + 0.16 * swell, "offset": jitter, "glow": swell, "crack": clampf(t * 2.0, 0.0, 1.0) * (1.0 - smoothstep(0.75, 1.0, t))}

## --- Transformation frame ---

## Starts a transformation of `seconds`: the boss cannot be hurt, every hostile shot and hazard
## is cleared, and the body plays the transform pose. W4 adds the final boss's eye split.
static func start_transform(s: RefCounted, e: Dictionary, seconds: float) -> void:
	e.transform = seconds
	e.transform_length = seconds
	s.hostile.clear(); s.boss_hazards.clear(); s.pending_boss_volleys.clear(); s.corner_sweeps.clear()
	flash(s, 0.4)
	s.shake.emit(PHASE_SHAKE, minf(seconds, 1.2))

static func transforming(e: Dictionary) -> bool:
	return float(e.get("transform", 0.0)) > 0.0

static func _transform_pose(e: Dictionary) -> Dictionary:
	var length := maxf(0.01, float(e.get("transform_length", 1.0)))
	var t := 1.0 - float(e.transform) / length
	var r := float(e.get("radius", 40.0))
	return {"scale": 1.0 + 0.25 * sin(t * PI), "offset": Vector2(sin(t * 63.0), cos(t * 71.0)) * r * 0.05 * (1.0 - t), "glow": 1.0 - absf(t * 2.0 - 1.0), "crack": clampf(t * 1.5, 0.0, 1.0)}

## --- Moments ---

## A boss reaches a new phase: roar (event), shake scaled by the phase rules, a short freeze while
## the shell cracks, a flash.
static func phase_up(s: RefCounted, e: Dictionary, phase: int) -> void:
	var boss := int(e.kind)
	var hold: float = PHASE_FREEZE.get(boss, 0.6)
	set_time(s, hold, 0.0)
	flash(s, PHASE_FLASH)
	play(e, "phase_up", hold + 0.4)
	s.shake.emit(PHASE_SHAKE * minf(BossPatterns.SHAKE_CAP, 1.0 + BossPatterns.SHAKE_STEP * float(phase - 1)), 0.8 * BossPatterns.shake_time(phase))
	s.event.emit("boss_roar")

## The killing blow: slow motion and a flash (the explosion is the existing boss_death effect).
static func death(s: RefCounted) -> void:
	set_time(s, DEATH_SLOW_TIME, DEATH_SLOW_SCALE)
	flash(s, DEATH_FLASH)
	end_charge(s)
