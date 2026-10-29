extends RefCounted
const BalanceTelemetry = preload("res://scripts/meta/balance_telemetry.gd")
## The play-through profiler (user request 2026-10-24): switched on in the display settings (성능 기록), it records a run while the
## player plays -- every half second the frame rate, the frame time, game logic, each drawing pass, GPU time, draw calls and what is
## on the field (with the boss, its phase, the 절단자 and a running ultimate) -- and every frame slower than SPIKE_MS on its own.
## When the run ends it writes user://perf/<time>.json (all samples) and <time>.txt: the slow stretches with their causes ranked,
## the five biggest costs over the whole run, and the spikes. Recording itself costs a few dictionary writes per half second.

const SPIKE_MS := 50.0
const SLOW_FPS := 50.0

var samples: Array[Dictionary] = []
var spikes: Array[Dictionary] = []
var started := ""
var telemetry := BalanceTelemetry.new()
var output_dir := "user://perf" # tests may redirect this to res://validation inside the workspace
var last_elapsed := -1.0
## How the run ended (2026-10-29): ship, score, level, kills, game time, shot down or left, and the meteors closest at the end.
var result: Dictionary = {}

func _init() -> void:
	started = Time.get_datetime_string_from_system(false).replace(":", "-")

## One window of the world's own timers (ms per frame by section), plus the logic, GPU and counts.
func window(world: Node, sections: Dictionary, logic: float, gpu: float, draws: int, fps: float, frame_ms: float, engine: Dictionary = {}) -> void:
	var s: RefCounted = world.state
	# Game time since the previous window (2026-10-29: the old fps*frame_ms*0.5 guess always gave 0.5 s while windows
	# come about 8 times a second, so card ownership read four times too long). Pauses and card picks add nothing.
	var now := float(s.elapsed)
	if last_elapsed >= 0.0: telemetry.sample(s, maxf(0.0, now - last_elapsed))
	last_elapsed = now
	var boss: Dictionary = s.BossFlow.current(s)
	var context := "일반"
	if not boss.is_empty(): context = "%s %d페이즈" % ["최종 보스" if int(boss.kind) == 14 else "중간 보스", int(boss.phase)]
	elif s.BossFlow.rusher_count(s) > 0: context = "차원 추격자 %d" % s.BossFlow.rusher_count(s)
	if s.ult_fortress > 0.0 or s.ult_freeze > 0.0 or s.ult_rewind > 0.0 or not s.ult_zone.is_empty(): context += " · 궁극기"
	samples.append({"t": snappedf(float(s.elapsed), 0.1), "fps": snappedf(fps, 0.1), "frame_ms": snappedf(frame_ms, 0.01), "logic_ms": snappedf(logic, 0.01),
		"gpu_ms": snappedf(gpu, 0.01), "draw_calls": draws, "sections": sections, "enemies": s.enemies.size(), "enemy_shots": s.hostile.size(),
		"shots": s.bullets.size(), "seekers": s.seekers.size(), "fields": s.fields.size(), "gems": s.gems.size(), "boss_hazards": s.boss_hazards.size(),
		"quality": int(world.quality), "graphics": String(world.get_tree().root.get_node("App").graphics), "context": context, "engine": engine}) # graphics: auto / high / low

func spike(world: Node, ms: float) -> void:
	var s: RefCounted = world.state
	if spikes.size() >= 200: return
	spikes.append({"t": snappedf(float(s.elapsed), 0.01), "ms": snappedf(ms, 0.1), "enemies": s.enemies.size(), "enemy_shots": s.hostile.size(), "shots": s.bullets.size()})

## Writes the two files; returns the text report's path ("" when nothing was recorded).
func finish(s: RefCounted) -> void:
	var near: Array = []
	for enemy: Dictionary in s.enemies:
		near.append([float(enemy.pos.distance_to(s.player)) - float(enemy.radius), String(s.meteors[int(enemy.kind)].name) + (" (감염)" if bool(enemy.get("infected", false)) else "")])
	near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var names: Array = []
	for k in mini(3, near.size()): names.append(near[k][1])
	result = {"ship": String(s.ship_id), "shot_down": float(s.hp) <= 0.0, "score": int(s.score), "level": int(s.level), "kills": int(s.kills),
		"elapsed": snappedf(float(s.elapsed), 0.1), "context": String(samples[samples.size() - 1].context) if not samples.is_empty() else "",
		"nearest": names}

func save() -> String:
	if samples.is_empty(): return ""
	var perf_dir := ProjectSettings.globalize_path(output_dir)
	if DirAccess.make_dir_recursive_absolute(perf_dir) != OK and not DirAccess.dir_exists_absolute(perf_dir): return ""
	var base := ProjectSettings.globalize_path("%s/%s" % [output_dir, started])
	var json := FileAccess.open(base + ".json", FileAccess.WRITE)
	if json == null: return ""
	json.store_string(JSON.stringify({"result": result, "samples": samples, "spikes": spikes, "balance": telemetry.export(), "performance_summary": performance_summary()}, "\t"))
	json.close()
	var text := FileAccess.open(base + ".txt", FileAccess.WRITE)
	if text == null: return ""
	text.store_string(report())
	text.close()
	return base + ".txt"

## Full machine-readable report sent through the same durable Cloudflare transport as rankings.
## The local JSON/TXT files remain the source copy even when the network is unavailable.
func cloud_payload(s: RefCounted) -> Dictionary:
	if samples.is_empty() or String(s.ship_id) == "": return {} # no ship (menus, previews): the server would refuse it
	var duration := maxf(0.0, float(samples[samples.size() - 1].t) - float(samples[0].t))
	var payload := {"version": 2, "id": "%s-%s" % [started, String(s.run_id).replace("/", "-")],
		"created_at": started, "ship": String(s.ship_id), "duration": snappedf(duration, 0.1),
		"summary": report(), "result": result, "samples": samples.duplicate(true), "spikes": spikes.duplicate(true), "balance": telemetry.export(), "performance_summary": performance_summary()}
	# The server's database keeps at most about 2 MB a row (2026-10-29: long runs, 3-4 MB, were refused and lost). Over CLOUD_BYTES
	# the uploaded copy keeps every slow sample and thins the rest, then drops the engine counters; the local files stay whole.
	var keep := 2
	while JSON.stringify(payload).length() > CLOUD_BYTES and keep <= 64:
		var thinned: Array = []
		for i in samples.size():
			var sample: Dictionary = samples[i]
			if i % keep == 0 or float(sample.fps) < SLOW_FPS:
				var copy := sample.duplicate()
				if keep >= 8: copy.erase("engine")
				thinned.append(copy)
		payload.samples = thinned
		payload.thinned = keep
		keep *= 2
	return payload

const CLOUD_BYTES := 1500000

func performance_summary() -> Dictionary:
	if samples.is_empty(): return {}
	var frames: Array[float] = []
	var fps_values: Array[float] = []
	for sample: Dictionary in samples:
		frames.append(float(sample.frame_ms)); fps_values.append(float(sample.fps))
	frames.sort(); fps_values.sort()
	return {"frame_ms_p50": _percentile(frames, 0.50), "frame_ms_p95": _percentile(frames, 0.95), "frame_ms_p99": _percentile(frames, 0.99),
		"fps_1pct_low": _percentile(fps_values, 0.01), "sample_count": samples.size()}

static func _percentile(values: Array[float], part: float) -> float:
	if values.is_empty(): return 0.0
	return snappedf(values[clampi(roundi((values.size() - 1) * part), 0, values.size() - 1)], 0.01)

## Measured section costs. Engine monitors and our half-second averages have different
## sampling windows: subtracting them does NOT measure an unknown UI/physics cost.
static func causes(sample: Dictionary) -> Array:
	var parts: Array = [["게임 계산", float(sample.logic_ms)]]
	var drawing := 0.0
	for key: String in sample.sections:
		var ms: float = float(sample.sections[key])
		if key in COUNTERS or key == "run_physics": continue
		if NESTED.has(key) and sample.sections.has(NESTED[key]): continue
		if key.begins_with("kind_") and sample.sections.has("sec_prisms_enemy_loop"): continue
		if key in PROCESS_SECTIONS:
			parts.append([NAMES.get(key, key), ms])
			continue
		if key == "world": continue
		parts.append([NAMES.get(key, key), ms])
		# Child CanvasItems draw after World._draw and are not inside its timer.
		if key not in CHILD_DRAWS: drawing += ms
	var world_ms: float = float(sample.sections.get("world", drawing))
	parts.append(["기타 그리기", maxf(0.0, world_ms - drawing)])
	parts.append(["GPU 렌더(별도)", float(sample.gpu_ms)])
	parts.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) > float(b[1]))
	return parts

const NAMES := {"body": "운석 그리기", "glow": "빛 효과", "boss_hazards": "보스 장판·레이저", "boss_overlay": "보스 연출", "numbers": "피해 숫자",
	"contours": "조준 윤곽선", "rocks": "운석 몸체", "cached_bodies": "운석 캐시", "sec_fields_trails_zones": "장판·궤적", "sec_gems_chests": "경험치·상자",
	"sec_prisms_enemy_loop": "운석 반복", "sec_boss_hazards": "보스 위험 지역", "bars": "체력바", "names": "운석 이름", "outline_flash": "피격 윤곽",
	"sec_hostile_shots": "적 탄", "sec_my_shots_impacts": "내 탄·명중", "sec_ship": "기체", "sec_sweeps_summons_drones": "소환체·드론", "ship_shield": "보호막",
	"ship_trail": "기체 궤적", "status": "상태 표시", "kind_13": "중간 보스 몸체", "kind_14": "최종 보스 몸체", "kind_26": "차원 추격자 몸체",
	"run_pre": "게임 화면 전처리", "tutorial_update": "튜토리얼 갱신", "hud_update": "HUD·카드 UI 갱신", "world_process": "전장 프레임 갱신"}

## Nested sections (a pass inside another) are left out of the ranking so nothing is counted twice.
const NESTED := {"body": "sec_prisms_enemy_loop", "names": "sec_prisms_enemy_loop", "bars": "sec_prisms_enemy_loop", "outline_flash": "sec_prisms_enemy_loop", "status": "sec_prisms_enemy_loop", "ship_shield": "sec_ship", "ship_trail": "sec_ship", "comet_trails": "sec_fields_trails_zones", "boss_overlay": "sec_sweeps_summons_drones"}
const CHILD_DRAWS := ["cached_bodies", "rocks", "glow", "numbers", "contours"]
const COUNTERS := ["glow_spots", "bar_hit", "bar_miss", "fire_hit"]
const PROCESS_SECTIONS := ["run_pre", "tutorial_update", "hud_update", "world_process"]

func report() -> String:
	var lines: PackedStringArray = ["스텔라리아 성능 기록 · %s" % started, "기록 %d초 · 샘플 %d개 · 끊김 %d회" % [int(float(samples[samples.size() - 1].t) - float(samples[0].t)), samples.size(), spikes.size()]]
	lines.append("구간 시간은 직접 계측값입니다. 엔진 process/physics 원시값은 JSON에 별도 보관하며, 샘플 주기가 달라 구간 평균에서 빼지 않습니다. GPU 렌더는 CPU와 병행되므로 합산하지 않습니다.")
	if not result.is_empty():
		lines.append("%s · %s · %s · 점수 %d · 레벨 %d · 처치 %d" % [result.ship, _clock(float(result.elapsed)), "격추" if result.shot_down else "종료", result.score, result.level, result.kills])
		if bool(result.shot_down): lines.append("격추 당시: %s · 가까운 운석 %s" % [result.context, ", ".join(PackedStringArray(result.nearest)) if not (result.nearest as Array).is_empty() else "없음"])
	lines.append("")
	# Slow stretches: consecutive samples under SLOW_FPS, at least 2 s long.
	lines.append("[느려진 구간]")
	var run: Array = []
	var found := 0
	for i in samples.size() + 1:
		var slow: bool = i < samples.size() and float(samples[i].fps) < SLOW_FPS
		if slow:
			run.append(samples[i])
			continue
		if run.size() >= 4:
			found += 1
			lines.append(_stretch(run))
		run = []
	if found == 0: lines.append("없음 (계속 %d FPS 이상)" % int(SLOW_FPS))
	lines.append("")
	# The whole run's biggest costs.
	lines.append("[전체 상위 병목 5개 · 프레임당 평균]")
	var totals := {}
	for sample: Dictionary in samples:
		for part: Array in causes(sample): totals[part[0]] = float(totals.get(part[0], 0.0)) + float(part[1])
	var ranked: Array = totals.keys()
	ranked.sort_custom(func(a: String, b: String) -> bool: return float(totals[a]) > float(totals[b]))
	for k in mini(5, ranked.size()): lines.append("%d. %s  %.2fms" % [k + 1, ranked[k], float(totals[ranked[k]]) / float(samples.size())])
	lines.append("")
	lines.append("[카드별 조건 충족률 · 획득 후 시간 기준]")
	var card_rows: Array = telemetry.export().cards
	var conditional := 0
	for row: Dictionary in card_rows:
		if String(row.condition_kind) == "unconditional_or_event": continue
		conditional += 1
		var damage_text := "기록 피해 %.0f" % float(row.damage) if String(row.get("damage_kind", "stat")) == "source" else "피해: 수치 카드(따로 측정 불가)"
		lines.append("%s  %.1f%%  평균 강도 %.2f  %s" % [String(row.name), float(row.condition_pct), float(row.average_condition_strength), damage_text])
	if conditional == 0: lines.append("조건형 보유 카드 없음")
	lines.append("")
	lines.append("[끊긴 순간 · %dms 넘는 프레임]" % int(SPIKE_MS))
	if spikes.is_empty(): lines.append("없음")
	for spike_entry: Dictionary in spikes.slice(0, 30):
		lines.append("%s  %.0fms  운석 %d · 적 탄 %d · 내 탄 %d" % [_clock(float(spike_entry.t)), float(spike_entry.ms), int(spike_entry.enemies), int(spike_entry.enemy_shots), int(spike_entry.shots)])
	return "\n".join(lines) + "\n"

func _stretch(run: Array) -> String:
	var fps := 0.0
	var totals := {}
	var counts := Vector3.ZERO
	var contexts := {}
	for sample: Dictionary in run:
		fps += float(sample.fps)
		counts += Vector3(float(sample.enemies), float(sample.enemy_shots), float(sample.draw_calls))
		contexts[sample.context] = int(contexts.get(sample.context, 0)) + 1
		for part: Array in causes(sample): totals[part[0]] = float(totals.get(part[0], 0.0)) + float(part[1])
	var n := float(run.size())
	var ranked: Array = totals.keys()
	ranked.sort_custom(func(a: String, b: String) -> bool: return float(totals[a]) > float(totals[b]))
	var top: PackedStringArray = []
	for k in mini(4, ranked.size()): top.append("%s %.1fms" % [ranked[k], float(totals[ranked[k]]) / n])
	var where: String = contexts.keys().reduce(func(a: String, b: String) -> String: return a if int(contexts[a]) >= int(contexts[b]) else b)
	return "%s~%s  %s  평균 %.0f FPS  (운석 %.0f · 적 탄 %.0f · 드로우콜 %.0f)\n    원인: %s" % [_clock(float(run[0].t)), _clock(float(run[run.size() - 1].t)), where, fps / n, counts.x / n, counts.y / n, counts.z / n, ", ".join(top)]

static func _clock(t: float) -> String:
	return "%02d:%02d" % [int(t) / 60, int(t) % 60]
