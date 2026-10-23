extends RefCounted
## Immutable, display-only end-of-run snapshot. Never serializes the live object.
const Report = preload("res://scripts/meta/report.gd")
const Ships = preload("res://scripts/core/ships.gd")
const Starts = preload("res://scripts/core/start_upgrades.gd")
const MAX_GROUPS := 16
const MAX_ROWS := 256

static func build(s: RefCounted, catalog: Dictionary, badges: Dictionary) -> Dictionary:
	# Legacy minimal record adapters still use the numeric-only record contract.
	if not s.has_method("hp_regen_rate"): return {}
	var groups: Array = Report.result_stat_groups(s, catalog, badges, true).duplicate(true)
	# Retain established leaderboard labels while including the richer result data.
	var captions := {"처치한 운석":"처치", "중간 보스 처치":"중간 보스", "최종 보스 처치":"최종 보스"}
	for group: Array in groups:
		for pair: Array in group[1]:
			pair[0] = captions.get(pair[0], pair[0])
	var stats: Array = []
	for item: Dictionary in Ships.stat_values(s): stats.append([String(item.name), String(item.text)])
	groups.append(["기체 표시 능력치 · 종료 시", stats])
	var start_name := "없음"
	for item: Dictionary in Starts.of(String(s.ship_id)):
		if item.id == s.start_upgrade: start_name = String(item.name)
	groups.append(["출격 특성", [["시작 강화", start_name], ["획득 특전", Report.perk_text(s)]]])
	var cards: Array = []
	var names := {}
	for item: Dictionary in catalog.upgrades: names[String(item.id)] = String(item.name)
	var ids: Array = s.owned.keys()
	ids.sort()
	for id: Variant in ids:
		cards.append([String(names.get(String(id), String(id))), "%d단계" % int(s.owned[id])])
	groups.append(["획득 카드 · 스페셜 포함", cards if not cards.is_empty() else [["획득 카드", "없음"]]])
	var defeated: Array = []
	var kinds: Array = s.kills_by_kind.keys()
	kinds.sort()
	for kind: Variant in kinds:
		var index := int(kind)
		var title := String(catalog.meteors[index].name) if index >= 0 and index < catalog.meteors.size() else "종류 %d" % index
		defeated.append([title, Report.whole(s.kills_by_kind[kind])])
	groups.append(["적 종류별 처치", defeated if not defeated.is_empty() else [["처치 기록", "없음"]]])
	return {"report_version": 1, "report_groups": groups,
		"damage_taken": int(s.damage_taken), "shield_absorbed": int(s.shield_absorbed),
		"hits_taken": int(s.hits_taken), "phase_blocks": int(s.phase_blocks),
		"combo_breaks": int(s.combo_breaks), "xp_gained": int(s.xp_gained),
		"orbs_collected": int(s.orbs_collected), "shots_fired": int(s.shots_fired)}

static func valid_groups(value: Variant) -> bool:
	if not value is Array or value.is_empty() or value.size() > MAX_GROUPS: return false
	var count := 0
	for group: Variant in value:
		if not group is Array or group.size() != 2 or not valid_text(group[0], 64) or not group[1] is Array: return false
		for pair: Variant in group[1]:
			count += 1
			if count > MAX_ROWS or not pair is Array or pair.size() != 2: return false
			if not valid_text(pair[0], 64) or not valid_text(pair[1], 256): return false
	return true

static func valid_text(value: Variant, limit: int) -> bool:
	if not value is String or value.is_empty() or value.length() > limit: return false
	for c: String in value:
		if c.unicode_at(0) < 32 or c.unicode_at(0) == 127: return false
	return true
