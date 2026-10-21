extends RefCounted
## What the meteor codex says about each meteor (user request 2026-10-18): the order of the list, the colour of the name, the numbers that really
## apply in a run and the description of its skills, in the markup of rich.gd. The split (3) and accelerating (11) meteors are not in the game any more.

const Special = preload("res://scripts/combat/special_enemies.gd")
const BossFlow = preload("res://scripts/combat/boss_flow.gd")
const NeonKinds = preload("res://scripts/ui/neon_kinds.gd")
const NeonSpecials = preload("res://scripts/ui/neon_specials.gd")
const State = preload("res://scripts/core/run_state.gd")

const HIDDEN := [3, 11]
const TEXT := {
	0: "기본 운석입니다. 천천히 *플레이어 쪽으로* 떠내려오며 부딪히면 피해를 줍니다.",
	1: "작고 *빠른* 운석입니다. 체력이 낮아 한두 발이면 터지지만 맞히기 까다롭습니다.",
	2: "크고 *단단한* 운석입니다. 느리지만 부딪히면 아프고, 처치하면 점수를 많이 줍니다.",
	4: "다가오다 멈춰서 *경고선*을 띄우고 0.5초 뒤 그 방향으로 ~직선 돌진~합니다.\n경고선 밖으로 비키면 피할 수 있습니다.",
	5: "돌진한 뒤 곧바로 *한 번 더* 돌진합니다. 2연속이라 첫 돌진을 피해도 방심할 수 없습니다.",
	6: "화면에 3초 머문 뒤 2초마다 플레이어를 향해 탄 *1발*을 쏩니다.",
	7: "0.75초마다 *연속 사격*을 합니다. 한 발은 약하지만 꾸준히 쌓입니다.",
	8: "2초마다 부채꼴로 탄 *5발*을 흩뿌립니다. 가까울수록 맞기 쉽습니다.",
	9: "0.85초 동안 *경고선*을 띄운 뒤 0.9초 동안 ~레이저~를 쏩니다. 경고선 밖으로 이동하세요.",
	10: "5초마다 반경 180 안의 다른 운석을 *강화*합니다(체력 +15%, 속도 +8%, 붉게 변함).\n보스와 다른 증폭 운석에는 통하지 않으니 ~먼저 처치~하세요.",
	12: "플레이어가 반경 150 안에 들어오면 1초 경고 뒤 ~자폭~합니다. 처치해도 터지니 *멀리서* 잡으세요.",
	13: "",
	14: "",
	15: "반경 200 안을 지나는 *내 탄환*을 자기 쪽으로 끌어당겨 막아 버립니다. 가까이서 잡거나 관통을 쓰세요.",
	16: "느리게 다가오며 *지뢰 지대*(반경 80)를 깔아 둡니다. 지대에 들어가면 피해를 입습니다.",
	17: "10초마다 회전하는 육각형 *프리즘 벽* 3겹을 펼칩니다. 벽은 내 탄환을 막고, 닿으면 ~피해~를 줍니다.\n탄환 한 발에 벽 한 줄이 사라집니다.",
	18: "3.4초마다 0.9초 경고 뒤 반경 190 *맥동*과 함께 탄 *24발*을 사방으로 쏩니다.",
	19: "1초 경고 뒤 플레이어 근처로 *순간이동*하고, 도착하는 순간 탄 *10발*을 방사합니다. 3초마다 반복합니다.",
	20: "빠르게 날며 *긴 꼬리*를 남깁니다. 꼬리에 닿으면 ~피해~를 입습니다. 동시에 최대 2마리까지만 나옵니다.",
	21: "몸을 도는 소형 운석 *5마리*를 2초에 하나씩 떨어뜨립니다. 새끼는 경험치를 주지 않습니다.",
	22: "0.8초 경고선 뒤 ~매우 빠른 저격탄~을 쏩니다. 쏘기 직전까지 조준하니 계속 움직이세요.",
	23: "*위성 방패* 세 개가 몸을 돌며 감쌉니다. 방패는 탄환을 막고 첫 피격에 깨집니다.",
	24: "빠르게 지나가는 *황금 운석*입니다. 7~9초 안에 잡지 못하면 사라지지만, 처치하면 *경험치 폭우*와 체력 15 회복을 줍니다.",
	25: "1초 경고 뒤 반경 200까지 퍼지는 *충격파 고리*를 쏩니다. 4초마다 반복합니다.",
	26: "화면 밖에서 들어와 1.35초 *경고선*을 띄운 뒤 ~초고속~으로 가로지릅니다. 닿으면 ~방어막을 뚫고~ 큰 피해를 줍니다.\n무적과 대쉬 무적만 막아냅니다. 최종 보스를 쓰러뜨린 뒤 등장하고, 동시에 3마리까지 나옵니다.",
}

## The order meteors first show up in a run (enemy_combat.roll_kind, the treasure timer at 35 s, the mid boss at 120 s, the final boss after it,
## the 절단자 after the final boss).
const APPEARANCE := [0, 1, 2, 4, 5, 6, 7, 8, 24, 20, 21, 10, 12, 16, 22, 15, 23, 9, 17, 13, 25, 18, 19, 14, 26]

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

## Health at the start of a run, as the game computes it (bosses and the 절단자 have fixed health).
static func health_of(meteor: Dictionary) -> float:
	match int(meteor.id):
		13: return BossFlow.MID_BOSS_HEALTH
		14: return BossFlow.FINAL_BOSS_HEALTH * BossFlow.FINAL_BOSS_BARS # two bars of 15000
		26: return 100000.0
	return float(meteor.hp) * 0.271 * (1.25 if int(meteor.id) == 15 else 1.0)

## Health and speed as a meteor of this kind spawns now, `elapsed` seconds into a run (the same scaling as RunState.spawn_enemy;
## user request 2026-10-22: the codex shows the current numbers). Bosses keep their fixed health.
static func health_now(meteor: Dictionary, s: RefCounted) -> float:
	if s == null or int(meteor.id) in [13, 14, 26]: return health_of(meteor)
	return health_of(meteor) * float(s.threat(0.18)) * (0.8 if float(s.elapsed) < 60.0 else 1.0)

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
