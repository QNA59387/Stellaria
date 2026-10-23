extends RefCounted
## The six ships (user request 2026-10-16). One table drives the selection screen, the run start and the hexagon chart.
##  - `mods` are stat changes applied once at the start of a run (before the start cards): hp and shield move the maximum and
##    the current value, everything else adds to the stat of the same name (`special_dash` = dash cells, negative removes one).
##  - There are no start cards any more (user decision 2026-10-16): what they gave is part of `mods`, and `cards` stays an empty list.
##  - (old) `cards` were ordinary catalog card ids granted at the start. They count as owned (so their stacking cap applies and they can
##    still be drawn up to it) and add their stats, but they do not count as draws or as high-rarity cards.
##  - `attr` is the ship's attribute: the fixed for the whole run: it cannot be changed in play, the attribute window only shows the chances.
##  - The hexagon scores (0-10) are computed from the real starting state, see `metrics`; the targets in the design brief
##    (docs/ai/SHIPS.md) were goals, not values.

const DEFAULT := "orion"
## The colour of the outline round the aimed meteor, one per ship (it has to stand apart from the lilac and pink meteors).
const OUTLINE := {"orion": Color("ff3b3b"), "flare": Color("ff8a1f"), "splitter": Color("3dff8a"), "titan": Color("3da5ff"), "swift": Color("ffe433"), "piercer": Color("ff38d0")}

static func outline_colour(id: Variant) -> Color:
	return OUTLINE.get(safe_id(id), Color("ff3b3b"))

const AXES := ["화력", "연사", "다수 대응", "기동력", "내구력", "보호막"]

const SHIPS := [
	{"id": "orion", "name": "오리온", "role": "균형형", "attr": "체력",
		"desc": "공격과 방어가 고른 입문용 기체.", "pros": "약점이 없어 어떤 카드와도 어울림", "cons": "특출난 강점도 없음",
		"mods": {"crit": 0.05, "damage": 0.22, "hp": 50.0, "regen": 1.2, "shield": 50.0, "shield_regen": 0.6, "velocity": 0.0}, "cards": [],
		"ultimate": {"name": "역행", "desc": "5초 전의 자리로 거슬러 날아가 그때의 체력, 보호막, 스테미나, 패링 대기를 되찾습니다(지금보다 나쁘면 지금 값). 출발 지점과 도착 지점에서 충격파가 터져 주위 적에게 공격력의 약 14배(기본 공격력 10.5일 때 약 150) 피해를 주고, 밀쳐내고, 2초간 이동 속도를 50% 낮춥니다. 도착하면 1초 무적이 되고 가까운 적 탄을 지웁니다."},
		"style": {}},
	{"id": "flare", "name": "플레어", "role": "화염형", "attr": "화염",
		"desc": "탄이 적을 불태우는 화력형. 화염 속성으로 시작합니다.", "pros": "지속 피해와 높은 화력, 화염 카드가 처음부터 열림", "cons": "내구력과 보호막이 낮음",
		"mods": {"crit": 0.03, "damage": 0.25, "rate": 0.15, "hp": -15.0, "shield": -5.0, "speed": -0.05, "incendiary": 2.0, "velocity": -0.10}, "cards": [],
		"ultimate": {"name": "태양 폭발", "desc": "화면 전체 적에게 큰 피해를 주고 8초간 불태웁니다. 불탄 적이 죽으면 불이 번집니다."},
		"style": {"hull": Color("fff1e6"), "neon": Color("ff7048"), "flame": Color("ff9a48"), "wing": 1.1}},
	{"id": "splitter", "name": "스플리터", "role": "다중 사격형", "attr": "전기",
		"desc": "처음부터 두 발씩 쏘고 번개가 이어지는 연사형. 한 발의 피해는 낮습니다. 전기 속성입니다.", "pros": "빠른 연사와 동시 사격으로 초반 정리가 쉬움", "cons": "한 발 한 발이 약하고 내구력이 낮음",
		"mods": {"crit": 0.0, "damage": -0.2, "rate": 0.32, "hp": -30.0, "shield": -5.0, "shots": 1.0, "shock_shot": 1.0, "velocity": 0.20}, "cards": [],
		"ultimate": {"name": "번개 폭풍", "desc": "3초 동안 무작위 적 셋에게 번개가 연달아 내리쳐 피해와 스턴을 줍니다."},
		"style": {"hull": Color("eafff1"), "neon": Color("7dff9c"), "flame": Color("7dffb0"), "wide": 1.15, "nose": 0.9}},
	{"id": "titan", "name": "타이탄", "role": "방어형", "attr": "방벽",
		"desc": "단단한 선체와 큰 보호막을 가진 느린 기체.", "pros": "체력과 보호막이 가장 높아 오래 버팀", "cons": "화력, 연사, 이동이 모두 낮음",
		"mods": {"crit": 0.02, "damage": -0.10, "rate": -0.10, "hp": 100.0, "speed": -0.2, "special_dash": -1.0, "shield": 75.0, "shield_regen": 1.4, "regen": 2.0, "velocity": -0.20}, "cards": [],
		"ultimate": {"name": "철벽 요새", "desc": "6초 동안 아무것도 나를 해치지 못하고 사격 대신 이동 속도 +30%로 들이받습니다. 막은 피해와 들이받기를 모아(최대 1000%) 마지막에 충격파로 돌려주고 보호막을 가득 채웁니다."},
		"style": {"hull": Color("d8e4f5"), "neon": Color("5aa8ff"), "flame": Color("78b8ff"), "wide": 1.45, "wing": 0.7, "nose": 0.85}},
	{"id": "swift", "name": "스위프트", "role": "기동형", "attr": "빙결",
		"desc": "빠르게 움직이며 쏘는 가벼운 기체. 탄이 닿는 곳에 냉기가 깔리고 대쉬를 한 번 더 쓸 수 있습니다. 빙결 속성입니다.", "pros": "이동과 연사가 빠르고 대쉬가 4칸", "cons": "체력이 낮고 한 발이 약함",
		"mods": {"crit": 0.03, "rate": 0.42, "speed": 0.46, "hp": -15.0, "special_dash": 1.0, "frost_shot": 1.0, "velocity": 0.35}, "cards": [],
		"ultimate": {"name": "절대영도", "desc": "5초 동안 모든 적과 적 탄, 보스의 공격까지 완전히 멈춥니다."},
		"style": {"hull": Color("fffbe0"), "neon": Color("ffe45c"), "flame": Color("ffd24a"), "wing": 1.3, "nose": 1.15, "wide": 0.85}},
	{"id": "piercer", "name": "피어서", "role": "관통형", "attr": "흡수",
		"desc": "느리지만 한 발이 강하고 적을 꿰뚫으며 처치로 체력을 되찾는 기체. 흡수 속성입니다.", "pros": "단일 대상 화력이 가장 높고 관통함", "cons": "연사가 느려 정리가 더딤",
		"mods": {"crit": 0.15, "damage": 0.8, "rate": -0.3, "pierce": 1.0, "leech": 1.0, "velocity": 0.55}, "cards": [],
		"ultimate": {"name": "절대 균열", "desc": "내 위치에 영역을 만들어 4초 동안 0.25초마다 적의 최대 체력을 8%씩 깎고, 적 하나당 체력 1을 회복합니다. 보스는 한 번에 최대 25%씩 깎이며, 같은 보스에게 두 번 쓰면 그 보스가 죽을 때까지 궁극기가 잠깁니다."},
		"style": {"hull": Color("efe6ff"), "neon": Color("b58cff"), "flame": Color("c8a4ff"), "wing": 0.8, "nose": 1.5, "wide": 0.9}},
]

## What the ship's ultimate does is not decided yet (it is designed after the system exists); every ship shares this placeholder text.
static func ultimate_text(id: Variant) -> String:
	var u: Dictionary = by_id(id).ultimate
	return "%s: %s" % [u.name, u.desc]

static func ids() -> Array[String]:
	var result: Array[String] = []
	for ship: Dictionary in SHIPS: result.append(String(ship.id))
	return result

static func safe_id(id: Variant) -> String:
	return String(id) if String(id) in ids() else DEFAULT

static func by_id(id: Variant) -> Dictionary:
	var wanted := safe_id(id)
	for ship: Dictionary in SHIPS:
		if ship.id == wanted: return ship
	return SHIPS[0]

static func style_of(id: Variant) -> Dictionary:
	var ship := by_id(id)
	var style: Dictionary = ship.style.duplicate()
	style["design"] = ship.id # the hull drawing (scripts/ui/ship_art.gd)
	return style

## A preview state with the ship applied, for the chart and the selection screen.
static func preview(id: String, catalog: Dictionary) -> RefCounted:
	var state: RefCounted = load("res://scripts/core/run_state.gd").new()
	state.setup(catalog, 1)
	state.apply_ship(id)
	return state

## The numbers of a ship at the start of a run for the comparison on the selection screen (user request 2026-10-22):
## {name, value, text, better} where `better` is 1 when more is better. DPS first: one shot's damage x shots a second x
## shots per volley (the base gun, before cards).
static func stat_values(s: RefCounted) -> Array:
	# The ship's own gun counts (ShipKits): damage per shot, fire rate and pellets.
	var kit: Dictionary = load("res://scripts/core/ship_kits.gd").weapon(String(s.ship_id))
	var damage: float = s.base_damage * (1.0 + s.stat("damage")) * float(kit.damage)
	var rate: float = 2.0 * minf(4.0, 1.0 + s.stat("rate")) * float(kit.rate)
	var shots: float = 1.0 + s.stat("shots") + float(kit.pellets)
	var rows: Array = [
		{"name": "DPS", "value": damage * rate * shots, "text": "%.1f" % (damage * rate * shots), "better": 1},
		{"name": "최대 체력", "value": float(s.max_hp), "text": "%d" % int(s.max_hp), "better": 1},
		{"name": "보호막", "value": float(s.stat("shield")), "text": "%d" % int(s.stat("shield")), "better": 1},
		{"name": "공격력", "value": damage, "text": "%.1f" % damage, "better": 1},
		{"name": "연사", "value": rate, "text": "초당 %.1f회" % rate, "better": 1},
		{"name": "치명타 확률", "value": minf(0.8, 0.05 + s.stat("crit")), "text": "%d%%" % roundi(minf(0.8, 0.05 + s.stat("crit")) * 100.0), "better": 1},
		{"name": "발사 탄수", "value": shots, "text": "%d발" % int(shots), "better": 1},
		{"name": "관통", "value": 1.0 + s.stat("pierce"), "text": "%d회" % (1 + int(s.stat("pierce"))), "better": 1},
		{"name": "이동 속도", "value": 210.0 * minf(2.2, 1.0 + s.stat("speed")), "text": "%d" % int(210.0 * minf(2.2, 1.0 + s.stat("speed"))), "better": 1},
		{"name": "대쉬", "value": s.max_stamina() / 20.0, "text": "%d칸" % int(s.max_stamina() / 20.0), "better": 1},
		{"name": "체력 재생", "value": s.hp_regen_rate(), "text": "초당 %.1f" % s.hp_regen_rate(), "better": 1},
		{"name": "보호막 재충전", "value": s.shield_regen_rate(), "text": "초당 %.2f" % s.shield_regen_rate(), "better": 1},
	]
	return rows

## Per stat name, the average of all ships at the start (for "평균 대비").
static func stat_averages(catalog: Dictionary) -> Dictionary:
	var sums := {}
	for ship: Dictionary in SHIPS:
		for row: Dictionary in stat_values(preview(String(ship.id), catalog)):
			sums[row.name] = float(sums.get(row.name, 0.0)) + float(row.value)
	for key: String in sums: sums[key] = float(sums[key]) / float(SHIPS.size())
	return sums

## The plain numbers of a ship at the start of a run, as [name, text] rows (shown on the selection screen).
static func stat_lines(s: RefCounted) -> Array:
	var damage: float = s.base_damage * (1.0 + s.stat("damage"))
	var rate: float = 2.0 * minf(4.0, 1.0 + s.stat("rate"))
	return [
		["최대 체력", "%d" % int(s.max_hp)],
		["보호막", "%d" % int(s.stat("shield"))],
		["공격력", "%.1f" % damage],
		["연사", "초당 %.1f회" % rate],
		["치명타 확률", "%d%%" % roundi(minf(0.8, 0.05 + s.stat("crit")) * 100.0)],
		["발사 탄수", "%d발" % (1 + int(s.stat("shots")))],
		["관통", "%d회" % (1 + int(s.stat("pierce")))],
		["이동 속도", "%d" % int(210.0 * minf(2.2, 1.0 + s.stat("speed")))],
		["대쉬", "%d칸" % int(s.max_stamina() / 20.0)],
		["체력 재생", "초당 %.1f" % s.hp_regen_rate()],
		["보호막 재충전", "초당 %.2f" % s.shield_regen_rate()],
	]

## The six raw numbers behind the chart, their scores and the text shown in each tooltip, in AXES order.
static func metrics(s: RefCounted) -> Array[Dictionary]:
	var damage: float = s.base_damage * (1.0 + s.stat("damage"))
	var rate: float = 2.0 * minf(4.0, 1.0 + s.stat("rate"))
	var bullets: float = 1.0 + s.stat("shots")
	var pierce: float = 1.0 + s.stat("pierce")
	var burn: float = 1.5 if s.stat("incendiary") > 0 else 1.0
	var cover: float = bullets * pierce * burn
	var cells: float = s.max_stamina() / 20.0
	var move: float = minf(2.2, 1.0 + s.stat("speed")) * (1.0 + 0.15 * (cells - 3.0))
	var tough: float = s.max_hp / 100.0 * (1.0 + 0.1 * s.stat("regen"))
	var shield: float = s.stat("shield") / 25.0 * sqrt((0.5 + s.stat("shield_regen")) / 0.5)
	var rows: Array[Dictionary] = []
	rows.append({"score": 6.0 * damage / 7.0, "text": "한 발 피해 %.1f (기준 7 = 6점)" % damage})
	rows.append({"score": 6.0 * rate / 2.0, "text": "초당 %.1f회 사격 (기준 2.0 = 6점, 한 번에 나가는 탄 수와 별개)" % rate})
	rows.append({"score": 6.0 + 2.0 * log(cover) / log(2.0), "text": "탄 %d발 × 관통 %d%s = 동시 대응 %.1f (1.0 = 6점, 두 배마다 +2점)" % [int(bullets), int(pierce) , " × 화상 1.5" if burn > 1.0 else "", cover]})
	rows.append({"score": 6.0 * move, "text": "이동 ×%.2f, 대쉬 %d칸 → 기동 %.2f (1.0 = 6점)" % [minf(2.2, 1.0 + s.stat("speed")), int(cells), move]})
	rows.append({"score": 6.0 * tough, "text": "최대 체력 %d, 재생 %.1f/초 → 내구 %.2f (100 = 6점)" % [int(s.max_hp), s.stat("regen"), tough]})
	rows.append({"score": 6.0 * shield, "text": "보호막 %d, 재충전 %.2f/초 → %.2f (25 = 6점)" % [int(s.stat("shield")), 0.5 + s.stat("shield_regen"), shield]})
	for row: Dictionary in rows: row["score"] = clampf(float(row.score), 0.0, 10.0)
	return rows
