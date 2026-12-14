extends RefCounted
## Plain-text content of the pause panel tabs (source panels.py TABS). Functional lists only:
## sliders, tooltips, colours and artwork belong to the presentation tasks (P6-08, P6-02).

const Badges = preload("res://scripts/meta/badges.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
const BossFlow = preload("res://scripts/combat/boss_flow.gd")

# The ESC panel's tabs (user request 2026-10-18: the combo, badge and perk tabs are gone; the line builders of those pages below stay for the tests).
# User request 2026-10-21: no "도감" in the names ("운석 도감" is just "운석").
const TABS := ["일시정지", "현재 스탯", "보유 카드", "카드", "운석", "버프", "뽑기 확률", "화면 설정", "소리 설정", "조작"]
const PAUSE := 0
const STATS := 1
const OWNED := 2
const CARDS := 3
const METEORS := 4
const BUFFS := 5
const ODDS := 6
const SETTINGS := 7
const SOUND := 8
const CONTROLS := 9 # 조준·사격과 키 설정 (2026-10-29)
const SHIPS := 10 # 기체 업그레이드 도감 (로비 도감 PanelView 연동)
const TIMED_EFFECTS := ["freeze", "nova", "sun", "judgment", "meteor", "singularity"]
const SPECIAL_EFFECTS := ["gravity", "nova", "storm", "sun", "missile", "freeze", "cascade"]
const BUFF_DETAILS := {
	"explosion": "획득 즉시 화면 전체 적에게 공격력 500% 피해",
	"repair": "획득 즉시 최대 체력의 50% 수리", "phase": "다음 피해를 완전히 막음 · 콤보 유지 · 최대 3회",
	"rapid": "12초 동안 이동 속도 +40%", "triple": "12초 동안 발사 탄환 +2",
	"pierce": "14초 동안 관통 +3", "overcharge": "10초 동안 공격력 +100%",
	"absorb": "화면의 모든 경험치 구슬을 즉시 끌어당김"}
const COMBO_THRESHOLDS := [5, 15, 30, 50, 80, 120, 175, 250, 350, 500, 700, 950, 1250, 1650, 2200, 3000]

static func title(tab: int, in_run: bool) -> String:
	if tab == PAUSE: return "일시정지" if in_run else "정보"
	if tab == SHIPS: return "기체 업그레이드"
	return TABS[tab]

## Source Game.cooldown_remaining: [remaining, period] of a timed passive skill.
static func cooldown(s: RefCounted, effect: String) -> Array[float]:
	if effect == "freeze":
		return [maxf(0, s.freeze_timer), float(maxi(1, 4 - mini(3, int(s.stat("freeze")))))]
	var period := float(Effects.PERIODS.get(effect, 0.0))
	if period <= 0: return [0.0, 0.0]
	return [maxf(0, period - fmod(s.special_timer, period)), period]

static func buff_drop_chance(s: RefCounted) -> float:
	return minf(0.08, 0.01 + s.stat("buff_drop") )

## Buffs and timed skills that are running now (source HUD buff_status and cooldowns).
static func status_lines(s: RefCounted) -> Array[String]:
	var lines: Array[String] = []
	if s.phase_charges > 0: lines.append("무적  ×%d" % s.phase_charges)
	for kind: String in s.active_buffs:
		lines.append("%s  %.1f초" % [Effects.BUFF_NAMES[kind], float(s.active_buffs[kind])])
	var seen := {}
	for card: Dictionary in s.pool:
		var effect := String(card.effect)
		if effect in TIMED_EFFECTS and s.owned.has(card.id) and not seen.has(effect):
			seen[effect] = true
			var timer := cooldown(s, effect)
			lines.append("%s  다음 발동까지 %.1f초 / %.0f초" % [card.name, timer[0], timer[1]])
	return lines

## Python "{:g}" for the magnitudes shown here: at most four decimals, no trailing zeros.
static func _plain(value: float) -> String:
	return ("%.4f" % value).rstrip("0").rstrip(".")

static func stat_lines(s: RefCounted) -> Array[String]:
	var specials: Array[String] = []
	for card: Dictionary in s.pool:
		if s.owned.has(card.id) and String(card.effect) in SPECIAL_EFFECTS: specials.append(String(card.name))
	var lines: Array[String] = [
		"공격력  %.1f" % s.attack_damage(),
		"공격 속도  %.1f/초" % (2.0 * s.rate_scale()),
		"탄환 수  %d" % (1 + int(s.stat("shots"))),
		"치명타  %d%%  (피해 %d%%)" % [roundi(minf(80, 5 + s.stat("crit") * 100)), roundi(200 + s.stat("crit_dmg"))],
		"이동 속도  %.0f" % (210.0 * s.speed_scale()),
		"최대 체력  %.0f" % s.max_hp,
		"초당 수리  %.1f" % s.stat("regen"),
		"쉴드  %.0f/%.0f" % [s.shield, s.stat("shield")],
		"쉴드 충전  %.1f/초" % (0.5 + s.stat("shield_regen")),
		"보호막 재충전 대기  %.1f초" % s.Synergy.shield_lock_time(s),
		"대쉬 횟수  %d회" % int(floor(s.max_stamina() / s.CELL)),
		"궁극기 충전 보너스  +%.0f%%" % (s.stat("ult_gain") * 100.0),
		"탄환 속도  %.0f%%" % (s.velocity_scale() * 100.0),
		"탄환 크기  %.0f%%" % ((1.0 + s.stat("size")) * 100.0),
		"도탄  %d회" % int(s.stat("bounce")),
		"관통  %d" % int(s.stat("pierce")),
		"경험치 보너스  %.0f%%" % (s.stat("xp") * 100),
		"버프 드롭  %.1f%%" % (buff_drop_chance(s) * 100),
		"경험치 수집  %s (+%s%%)" % [_plain(100 * (1 + s.stat("magnet"))), _plain(s.stat("magnet") * 100)],
		"특수 효과  %s" % ("없음" if specials.is_empty() else ", ".join(specials)),
	]
	var running := status_lines(s)
	lines.append("")
	lines.append("— 진행 중인 버프 · 쿨다운 —")
	if running.is_empty(): lines.append("없음")
	else: lines.append_array(running)
	return lines

static func sorted_cards(s: RefCounted) -> Array:
	var cards: Array = s.pool.duplicate()
	cards.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.tier) != int(b.tier): return int(a.tier) < int(b.tier)
		if String(a.name) != String(b.name): return String(a.name) < String(b.name)
		return String(a.id) < String(b.id))
	return cards

## Source tabs 2 and 3: owned cards, or the whole card catalogue with the owned count.
static func card_lines(s: RefCounted, rarities: Array, owned_only: bool) -> Array[String]:
	var CardText = load("res://scripts/ui/card_text.gd")
	var lines: Array[String] = []
	for card: Dictionary in sorted_cards(s):
		var count := int(s.owned.get(card.id, 0))
		if owned_only and count == 0: continue
		var detail := String(CardText.live(s, card))
		var current := String(CardText.note(s, card))
		if current == "" and s.stats.has(String(card.get("effect", ""))):
			var total := float(s.stat(String(card.effect)))
			current = "현재 누적 %s" % (("%.1f%%" % (total * 100.0)) if String(card.get("description", "")).contains("%") and absf(float(card.get("value", 0.0))) <= 1.0 else _plain(total))
		if current != "": detail += "  ·  " + current.replace(" → ", " / 다음 선택 ")
		lines.append("[%s] %s  [%d/%d]  %s" % [rarities[int(card.tier)], card.name, count, int(card.cap), detail])
	if lines.is_empty(): lines.append("아직 획득한 카드가 없습니다.")
	return lines

## Source tab 4: meteors in order of first appearance; undiscovered ones are hidden.
static func meteor_lines(meteors: Array, discovered: Dictionary) -> Array[String]:
	var order: Array = meteors.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if float(a.first_spawn_seconds) != float(b.first_spawn_seconds): return float(a.first_spawn_seconds) < float(b.first_spawn_seconds)
		return int(a.id) < int(b.id))
	var lines: Array[String] = []
	for definition: Dictionary in order:
		var kind := int(definition.id)
		if not discovered.has(kind):
			lines.append("???  /  직접 처치하면 해금")
			continue
		lines.append("%s  HP %d  속도 %d  점수 %d  첫 등장 %d초" % [definition.name, int(definition.hp), int(definition.speed), int(definition.score), int(definition.first_spawn_seconds)])
		if kind in BossFlow.KINDS:
			for line: String in BossFlow.codex_lines(kind): lines.append("    " + line)
	return lines

static func buff_lines() -> Array[String]:
	var lines: Array[String] = ["운석 처치 시 기본 1% · 카드로 증가", ""]
	for kind: String in Effects.BUFF_NAMES:
		lines.append("%s  —  %s" % [Effects.BUFF_NAMES[kind], BUFF_DETAILS[kind]])
	return lines

static func combo_lines(s: RefCounted) -> Array[String]:
	var lines: Array[String] = ["운석을 연속으로 처치하면 점수 배율이 상승합니다. 피해를 받으면 초기화됩니다.", "현재 콤보 %d  ·  배율 %sx" % [s.combo, Badges.number_text(s.combo_multiplier(s.combo))], ""]
	for need: int in COMBO_THRESHOLDS:
		lines.append("%s 콤보  →  %sx" % [Badges.with_commas(need), Badges.number_text(s.combo_multiplier(need))])
	lines.append("")
	lines.append("위상 버프가 막은 피해는 콤보를 끊지 않습니다.")
	return lines

## Source tab 8 with the five event badges: grade reached in this run and every condition.
static func badge_lines(s: RefCounted) -> Array[String]:
	var metrics := Badges.event_run_metrics(s)
	var earned := Badges.evaluate(Badges.EVENT_BADGES, metrics)
	var reached := 0
	for badge: Dictionary in Badges.EVENT_BADGES:
		if int(earned.get(badge.id, 0)) > 0: reached += 1
	var lines: Array[String] = ["현재 출격에서 달성한 배지 %d / %d" % [reached, Badges.EVENT_BADGES.size()], "금 등급은 달성한 순서가 #번호로 기록됩니다.", ""]
	for badge: Dictionary in Badges.EVENT_BADGES:
		var conditions: Array[String] = []
		for index in badge.thresholds.size(): conditions.append("%s %s" % [Badges.EVENT_TIER_NAMES[index + 1], Badges.event_condition(badge, index)])
		lines.append("%s  [%s]  현재 %s" % [badge.name, Badges.EVENT_TIER_NAMES[int(earned.get(badge.id, 0))], Badges.event_value(badge, metrics)])
		lines.append("    %s" % badge.description)
		lines.append("    " + " · ".join(conditions))
	return lines

static func odds_lines(s: RefCounted, rarities: Array) -> Array[String]:
	var lines: Array[String] = ["3장 중 각 등급의 평균 비율 · 현재 Lv.%d · 행운 ×%.2f" % [s.level, s.luck_multiplier()], ""]
	var probabilities: Array[float] = s.tier_probabilities()
	for i in probabilities.size(): lines.append("%s  %.2f%%" % [rarities[i], probabilities[i] * 100])
	# Which attribute the cards come from (the attribute window changes it; E).
	var odds: Dictionary = s.attribute_odds()
	lines.append("")
	lines.append("속성별 확률 · 현재 선택 %s (E 키로 변경, 고른 속성이 가장 자주 나옵니다)" % s.attribute)
	var parts: Array[String] = []
	for group: String in s.CardLines.GROUPS: parts.append("%s %.0f%%" % [group, float(odds[group])])
	lines.append("    " + "   ".join(parts))
	return lines

## The 특전 list follows the gauge-based three-choice flow, not obsolete level gates.
static func perk_lines(s: RefCounted) -> Array[String]:
	var lines: Array[String] = ["특전 게이지가 가득 차면 ALT로 선택 창을 열어 두 특전 중 하나를 고릅니다 (판당 3번). 미리 보고 계획하세요.", ""]
	var ship_pairs: Dictionary = s.Synergy.pairs_for(String(s.ship_id))
	var levels: Array = ship_pairs.keys()
	levels.sort()
	for stage in levels.size():
		var level: int = int(levels[stage])
		var pair: Array = ship_pairs[level]
		var chosen := false
		for perk: Dictionary in pair:
			if s.perks.has(perk.id): chosen = true
		lines.append("%d번째 선택%s" % [stage + 1, "   (이미 선택함)" if chosen else "   (선택 대기)"])
		for perk: Dictionary in pair:
			var mark := "● " if s.perks.has(perk.id) else ("× " if chosen else "○ ")
			lines.append("    %s%s  —  %s" % [mark, perk.name, perk.description])
		lines.append("")
	return lines

static func tab_lines(tab: int, s: RefCounted, catalog: Dictionary, discovered: Dictionary) -> Array[String]:
	match tab:
		STATS: return stat_lines(s)
		OWNED: return card_lines(s, catalog.rarities, true)
		CARDS: return card_lines(s, catalog.rarities, false)
		METEORS: return meteor_lines(catalog.meteors, discovered)
		BUFFS: return buff_lines()
		ODDS: return odds_lines(s, catalog.rarities)
	return []
