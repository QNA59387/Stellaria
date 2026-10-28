extends RefCounted
## What the meteor codex says about each meteor (user request 2026-10-18): the order of the list, the colour of the name, the numbers that really
## apply in a run and the description of its skills, in the markup of rich.gd. The split (3) and accelerating (11) meteors are not in the game any more.

const Special = preload("res://scripts/combat/special_enemies.gd")
const BossFlow = preload("res://scripts/combat/boss_flow.gd")
const NeonKinds = preload("res://scripts/ui/neon_kinds.gd")
const NeonSpecials = preload("res://scripts/ui/neon_specials.gd")
const State = preload("res://scripts/core/run_state.gd")

const HIDDEN := [3, 11, 12]
const TEXT := {
	0: "기본 운석입니다. 천천히 *플레이어 쪽으로* 떠내려오며 부딪히면 피해를 줍니다.",
	1: "작고 *빠른* 운석입니다. 체력이 낮아 한두 발이면 터지지만 맞히기 까다롭습니다.",
	2: "크고 *단단한* 운석입니다. 느리지만 부딪히면 아프고, 처치하면 점수를 많이 줍니다.",
	4: "화면에 들어오면 0.85초 동안 *경고선*을 고정한 뒤 그 방향으로 빠르게 ~직선 돌진~합니다. 경고선의 옆으로 빠져나가세요.",
	5: "0.45초 경고 뒤 짧게 돌진하고, 다시 0.45초를 기다린 뒤 *두 번째 돌진*을 합니다. 첫 돌진 뒤 진행 방향을 바꾸세요.",
	6: "화면에 3초 머문 뒤 2초마다 플레이어를 향해 탄환 *1발*을 발사합니다.",
	7: "화면에 3초 머문 뒤 0.75초마다 약한 탄환을 *연속 사격*합니다. 오래 살려둘수록 회피 공간이 줄어듭니다.",
	8: "화면에 3초 머문 뒤 2초마다 플레이어 방향을 중심으로 탄환 *5발*을 부채꼴로 발사합니다.",
	9: "0.85초 동안 총구 방향을 보여준 뒤 0.9초간 ~레이저~를 발사합니다. 경고선의 옆으로 이동하세요.",
	10: "5초마다 반경 250 안의 비보스 운석을 한 번만 *증폭*합니다(최대 체력 +30%, 이동속도 +15%).\n증폭 효과는 중첩되지 않으므로 이 운석을 ~우선 처치~하세요.",
	13: "",
	14: "",
	15: "반경 200 안의 *경험치*를 흡수하고 플레이어를 약하게 끌어당깁니다. 처치하면 흡수한 경험치의 80%를 추가로 돌려줍니다. 일반형은 플레이어 탄환에 영향을 주지 않습니다.",
	16: "플레이어 쪽으로 다가오며 3초마다 반경 80의 *공허 지뢰*를 설치합니다. 본체에 가까이 접근하면 1초 충전 뒤 폭발합니다.",
	17: "화면에 들어온 직후 1겹, 이후 10초마다 최대 3겹의 회전하는 육각형 *프리즘 파동*을 펼칩니다. 파동은 탄환을 막고 닿으면 피해를 줍니다.",
	18: "3.4초마다 0.9초 경고 뒤 반경 190의 *맥동* 피해와 함께 탄환 24발을 사방으로 발사합니다.",
	19: "1초 경고 뒤 플레이어 위치로 *시공 도약*하고 탄환 10발을 방사합니다. 탄환은 서로 다른 시간 뒤 도약 당시의 위치로 방향을 바꿉니다.",
	20: "플레이어를 향해 선회하며 8초 동안 남는 *혜성 꼬리*를 만듭니다. 꼬리에 닿으면 피해를 입고, 동시에 최대 2마리만 등장합니다.",
	21: "몸을 도는 소형 운석 5마리를 2초마다 하나씩 떨어뜨립니다. 소형 운석은 수명이 줄어들며 경험치와 궁극기 충전을 주지 않습니다.",
	22: "약 0.8초의 경고선 뒤 ~초고속 저격탄~을 발사합니다. 발사 직전까지 플레이어를 조준하므로 계속 방향을 바꾸세요.",
	23: "본체 주위를 도는 *위성 방패 3개*가 탄환을 막습니다. 일반 위성은 한 발에 파괴되며, 2초마다 근처 운석에 일회성 방패를 부여합니다.",
	24: "빠르게 지나가는 *황금 운석*입니다. 7~9초 안에 잡지 못하면 사라지지만, 처치하면 *경험치 폭우*와 체력 15 회복을 줍니다.",
	25: "1초 경고 뒤 반경 275까지 퍼지는 *충격파 고리*를 발사합니다. 4초마다 반복하며, 대시 무적 특전이 없어도 대시로 통과할 수 있습니다.",
	26: "화면 밖에서 들어와 1.35초 *경고선*을 띄운 뒤 ~초고속~으로 가로지릅니다. 닿으면 ~방어막을 뚫고~ 큰 피해를 줍니다.\n무적과 대쉬 무적만 막아냅니다. 최종 보스를 쓰러뜨린 뒤 등장하고, 동시에 3마리까지 나옵니다.",
}

const INFECTED_TEXT := {
	4: "돌진 거리 +30%, 돌진 속도 +100%. 돌진 0.3초 뒤 속도가 30% 느린 ~추가 돌진체~가 같은 길을 덮칩니다.",
	5: "각 돌진의 거리 +30%, 속도 +100%, 다음 돌진까지의 간격 -50%. 연속 회피가 필요합니다.",
	6: "탄환 크기 +500%, 탄속 +50%. 화면을 크게 점유하는 단발탄을 발사합니다.",
	7: "탄속 +100%, 발사 속도 +25%. 빠른 연속탄으로 이동 경로를 압박합니다.",
	8: "24도 간격으로 *곡선 탄환 12발*을 발사합니다. 탄환은 휘면서 서로 다른 진입각을 만듭니다.",
	9: "0.5초 정지 후 0.6초 경고하고 총구 폭만큼의 직선 영역을 즉시 공격합니다. 명중하면 ~즉사~하며 부활은 가능합니다.",
	10: "화면 안의 비보스 운석 전체에 1초마다 영구 증폭을 부여합니다. 증폭은 중첩되지 않으며 체력 +30%, 이동속도 +15%입니다.",
	15: "경험치·적 탄·플레이어를 끌어당기고 플레이어 탄환의 궤도를 자신 쪽으로 휘게 합니다. 탄환은 사라지지 않고 충돌 시 정상 피해를 줍니다. 흡수량에 따라 최대 100% 커지며 크기 1%마다 체력 +0.5%입니다.",
	16: "이동속도 +30%. 이동 경로에 1초마다 지뢰를 설치합니다. 지뢰는 체력을 초당 10% 잃고, 접근하거나 죽으면 1초 충전 뒤 폭발합니다.",
	17: "파동 5개를 발사하고 사거리 +30%, 이동속도 -50%, 수명 +100%. 동시에 최대 10개의 파동이 전장을 가릅니다.",
	18: "2초마다 0.5초 경고 후 플레이어 주변의 여러 지점을 향하는 *약유도탄*을 발사해 안전 공간을 줄입니다.",
	19: "0.7초 경고 후 플레이어 쪽으로 순간이동하며 크기·범위 +20%. 30도 간격 탄환 12발은 1초 뒤 플레이어 위치로 집결합니다.",
	20: "이동속도 +100%, 방향 전환 속도 +150%. 빠르게 선회하며 꼬리로 이동 공간을 잘라냅니다.",
	21: "매초 체력 300, 수명 5초, 이동속도 +50%인 미니 운석을 소환합니다. 최대 10마리 뒤 3초 동안 재장전합니다.",
	22: "체력 추가 ×2. 1.0/0.8/0.5/0.3초 경고 뒤 총 4발을 연속 사격합니다. 명중하면 보호막과 관계없이 ~즉사~합니다.",
	23: "본체·1차 틈·2차 틈을 차례로 막는 *3중 궤도 방패*. 각 방패는 세 발째에 파괴되며 피격마다 금이 갑니다.",
	25: "1초 경고 뒤 화면 끝까지 닿는 충격파 3개를 0.7초 간격으로 발사합니다. 일반 대시로 통과할 수 있습니다.",
}

## The order meteors first show up in a run (enemy_combat.roll_kind, the treasure timer at 35 s, the mid boss at 120 s, the final boss after it,
## the 절단자 after the final boss).
const APPEARANCE := [0, 1, 2, 4, 5, 6, 7, 8, 24, 20, 21, 10, 16, 22, 15, 23, 9, 17, 13, 25, 18, 19, 14, 26]

## Meteor ids in the order of the list: the order they appear in the game.
static func order(meteors: Array) -> Array[int]:
	var ids: Array[int] = []
	for id: int in APPEARANCE:
		if id < meteors.size() and id not in HIDDEN: ids.append(id)
	for meteor: Dictionary in meteors:
		var id := int(meteor.id)
		if id not in HIDDEN and id not in ids: ids.append(id)
	return ids

static func colour_of(meteor: Dictionary) -> Color:
	var kind := int(meteor.id)
	var rgb: Array = meteor.get("color_rgb", [200, 210, 225])
	var base := Color8(int(rgb[0]), int(rgb[1]), int(rgb[2]))
	if kind in BossFlow.KINDS: return BossFlow.COLORS[kind]
	if kind in NeonKinds.KINDS: return NeonKinds.colour_of(kind)
	if kind in Special.DASH_KINDS: return NeonSpecials.colour_of(kind == 5)
	return Special.COLORS.get(kind, base)

static func infected_available(kind: int) -> bool:
	return kind in State.INFECTED_KINDS

static func infected_text_of(kind: int) -> String:
	return String(INFECTED_TEXT.get(kind, "공통 감염 강화와 공격적인 추적 AI가 적용됩니다."))

## Health at the start of a run, as the game computes it (bosses and the 절단자 have fixed health).
static func health_of(meteor: Dictionary) -> float:
	match int(meteor.id):
		13: return BossFlow.MID_BOSS_HEALTH
		14: return BossFlow.FINAL_BOSS_HEALTH + BossFlow.EVOLVED_HEALTH # phases 1-2 (bar 1) plus the evolved phase 3 (bar 2)
		26: return 100000.0
	return float(meteor.hp) * (1.25 if int(meteor.id) == 15 else 1.0)

## Health and speed as a meteor of this kind spawns now, `elapsed` seconds into a run (the same scaling as RunState.spawn_enemy;
## user request 2026-10-22: the codex shows the current numbers). Bosses keep their fixed health.
static func health_now(meteor: Dictionary, s: RefCounted) -> float:
	if s == null or int(meteor.id) in [13, 14, 26]: return health_of(meteor)
	return health_of(meteor) * float(s.threat(0.18))

static func speed_now(meteor: Dictionary, s: RefCounted) -> float:
	if s == null: return speed_of(meteor)
	var elapsed := float(s.elapsed)
	return speed_of(meteor) * (1.0 + elapsed / 500.0 if elapsed <= 300.0 else 1.6 + (elapsed - 300.0) / 250.0)

static func speed_of(meteor: Dictionary) -> float:
	return float(meteor.speed) * 1.65 * 0.56

static func contact_of(kind: int) -> float:
	return float(Special.CONTACT_DAMAGE.get(kind, State.CONTACT_DAMAGE.get(kind, 14.0)))

## The description; the two bosses read theirs off the boss rules.
static func text_of(kind: int) -> String:
	if kind in BossFlow.KINDS:
		var out: Array[String] = []
		for line: String in BossFlow.codex_lines(kind):
			var cut := line.find("):")
			if line.contains("단계 (") and cut > 0: out.append("*%s*%s" % [line.substr(0, cut + 1), line.substr(cut + 1)])
			else: out.append(line)
		return "\n".join(out)
	return String(TEXT.get(kind, ""))

static func format_number(value: float) -> String:
	var rounded := int(roundf(value))
	var text := str(absi(rounded))
	var out := ""
	for i in text.length():
		if i > 0 and (text.length() - i) % 3 == 0: out += ","
		out += text[i]
	return out
