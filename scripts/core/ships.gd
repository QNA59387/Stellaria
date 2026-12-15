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
const OUTLINE := {"orion": Color("ff3b3b"), "flare": Color("ff8a1f"), "splitter": Color("3dff8a"), "titan": Color("3da5ff"), "swift": Color("ffe433"), "piercer": Color("ff38d0"),
	"swarm": Color("9dff3d"), "lumen": Color("ffb13d"), "mirror": Color("9de8ff"), "reaper": Color("b45cff"), "oracle": Color("8fa8ff"), "phantom": Color("6f8dff"), "graviton": Color("9b6bff"), "spectre": Color("4dffa8"), "nova_core": Color("ffe46b"), "valkyrie": Color("ff6b98"), "eclipse": Color("8a6bff"), "bastion": Color("40dfe8"), "virus": Color("4dff88"), "chronos": Color("7fe0ff"), "colossus": Color("ff4b5c"), "seraphim": Color("ffe680"), "venom": Color("6bff4d"), "flasker": Color("a4ff3d")}

static func outline_colour(id: Variant) -> Color:
	return OUTLINE.get(safe_id(id), Color("ff3b3b"))

## The chart (redrawn 2026-10-23 at the user's request): six axes that tell the ships apart, each scored against the other ships
## (the best ship on an axis gets 10, the weakest 3, the rest in between), so the shape shows each ship's character.
const AXES := ["화력", "다수 대응", "사거리", "기동력", "생존력", "궁극기"]
## How strong each ultimate is judged to be (the charge rate multiplies it): the designer's reading, open for the user to change.
const ULT_RATING := {"orion": 7.5, "flare": 8.0, "splitter": 7.0, "titan": 8.5, "swift": 9.0, "piercer": 7.5, "swarm": 8.0, "lumen": 8.0, "mirror": 8.0, "reaper": 8.0, "oracle": 8.0, "phantom": 8.5, "graviton": 8.5, "spectre": 8.5, "nova_core": 9.2, "valkyrie": 8.5, "eclipse": 9.5, "bastion": 8.8, "virus": 8.8, "chronos": 9.0, "colossus": 9.2, "seraphim": 9.0, "venom": 8.8, "flasker": 9.0}

const SHIPS := [
	{"id": "orion", "name": "오리온", "role": "균형형", "attr": "체력",
		"desc": "공격과 방어가 고른 입문용 기체.", "pros": "약점이 없어 어떤 카드와도 어울림", "cons": "특출난 강점도 없음",
		"mods": {"crit": 0.15, "damage": 0.35, "flat_damage": 8.0185185, "hp": 50.0, "regen": 1.2, "shield": 50.0, "shield_regen": 0.6, "barrier_wait": 5.0, "speed": 0.10, "velocity": 0.15}, "cards": [],
		"ultimate": {"name": "역행", "desc": "5초 전 자리로 돌아가 그때의 체력·보호막·스테미나를 되찾습니다. 출발·도착 충격파가 적의 공격을 2초간 봉쇄하고, 도착 후 1초 무적이 됩니다."},
		"style": {}},
	{"id": "flare", "name": "플레어", "role": "화염형", "attr": "화염",
		"desc": "탄이 적을 불태우는 화력형. 화염 속성으로 시작합니다.", "pros": "지속 피해와 높은 화력, 화염 카드가 처음부터 열림", "cons": "내구력과 보호막이 낮음",
		"mods": {"crit": 0.03, "damage": 0.30, "rate": 0.22, "hp": -20.0, "shield": -5.0, "speed": -0.119047619, "incendiary": 2.0, "velocity": 0.0}, "cards": [],
		"ultimate": {"name": "태양 폭발", "desc": "8초 동안 화염 방사의 사거리가 30% 늘고 부채꼴이 30도 넓어집니다. 전방위 화염일 때는 사거리 30%와 화염 피해 30%가 늘어납니다."},
		"style": {"hull": Color("fff1e6"), "neon": Color("ff7048"), "flame": Color("ff9a48"), "wing": 1.1}},
	{"id": "splitter", "name": "스플리터", "role": "다중 사격형", "attr": "전기",
		"desc": "한 번 공격할 때 잠시 뒤 한 번 더 발사하고, 주기적으로 4발씩 연발하는 사격형. 전기 속성입니다.", "pros": "빠른 연발과 주기적인 4발 사격으로 초반 정리가 쉬움", "cons": "한 발 한 발이 약하고 내구력이 낮음",
		"mods": {"crit": 0.05, "damage": -0.10, "rate": 0.0, "hp": -20.0, "shield": 0.0, "shots": 0.0, "shock_shot": 1.0, "velocity": 0.25}, "cards": [],
		"ultimate": {"name": "번개 폭풍", "desc": "3초 동안 번개가 연달아 내리치며 공격·이동 속도가 30% 증가하고, 모든 공격이 확정 치명타가 됩니다."},
		"style": {"hull": Color("eafff1"), "neon": Color("7dff9c"), "flame": Color("7dffb0"), "wide": 1.15, "nose": 0.9}},
	{"id": "titan", "name": "타이탄", "role": "방어형", "attr": "방벽",
		"desc": "단단한 선체와 큰 보호막을 가진 느린 기체.", "pros": "체력과 보호막이 가장 높아 오래 버팀", "cons": "화력, 연사, 이동이 모두 낮음",
		"mods": {"crit": 0.03, "damage": 0.05, "rate": 0.25, "hp": 100.0, "speed": -0.10, "special_dash": -1.0, "shots": 2.0, "shield": 75.0, "shield_regen": 1.4, "regen": 2.0, "velocity": 0.0}, "cards": [],
		"ultimate": {"name": "철벽 요새", "desc": "3초 동안 아무것도 나를 해치지 못하고 사격 대신 이동 속도 +30%로 들이받습니다. 막은 피해와 들이받기를 모아(최대 1000%) 마지막에 충격파로 돌려주고 보호막을 가득 채웁니다."},
		"style": {"hull": Color("d8e4f5"), "neon": Color("5aa8ff"), "flame": Color("78b8ff"), "wide": 1.45, "wing": 0.7, "nose": 0.85}},
	{"id": "swift", "name": "스위프트", "role": "기동형", "attr": "빙결",
		"desc": "빠르게 움직이며 쏘는 가벼운 기체. 탄이 닿는 곳에 냉기가 깔리고 대쉬를 한 번 더 쓸 수 있습니다. 빙결 속성입니다.", "pros": "이동과 연사가 빠르고 대쉬가 4칸", "cons": "체력이 낮고 한 발이 약함",
		"mods": {"crit": 0.03, "rate": 0.42, "speed": 0.46, "hp": -15.0, "special_dash": 1.0, "frost_shot": 1.0, "velocity": 0.35}, "cards": [],
		"ultimate": {"name": "절대영도", "desc": "5초 동안 적 탄과 보스의 공격이 멈추고 모든 적이 얼어붙습니다. 언 적은 피해를 2배로 받지만 3번 맞으면 얼음이 깨지며 공격력 150% 피해를 받고, 3초 동안 40% 느려집니다."},
		"style": {"hull": Color("fffbe0"), "neon": Color("ffe45c"), "flame": Color("ffd24a"), "wing": 1.3, "nose": 1.15, "wide": 0.85}},
	{"id": "piercer", "name": "피어서", "role": "관통형", "attr": "흡수",
		"desc": "느리지만 적을 연달아 꿰뚫을수록 강해지고 처치로 체력을 되찾는 다수전 기체. 흡수 속성입니다.", "pros": "적이 겹칠수록 관통 피해가 증폭되어 다수전에 강함", "cons": "적이 적거나 흩어지면 느린 연사 때문에 효율이 낮음",
		"mods": {"crit": 0.15, "damage": 0.9, "rate": -0.15, "speed": 0.15, "pierce": 1.0, "leech": 1.0, "seeker": 1.0, "velocity": 0.65}, "cards": [],
		"ultimate": {"name": "절대 균열", "desc": "내 위치에 영역을 만들어 4초 동안 0.25초마다 적의 최대 체력을 8%씩 깎고, 적 하나당 체력 1을 회복합니다. 보스는 한 번에 최대 25%씩 깎이며, 같은 보스에게 두 번 쓰면 그 보스가 죽을 때까지 궁극기가 잠깁니다."},
		"style": {"hull": Color("efe6ff"), "neon": Color("b58cff"), "flame": Color("c8a4ff"), "wing": 0.8, "nose": 1.5, "wide": 0.9}},
	# The new ships (2026-12-12, docs/ai/MOBILE_PLAN.md "Agreed ship designs"); their rules live in scripts/ships/<id>.gd.
	{"id": "swarm", "name": "스웜", "role": "드론형", "attr": "소환",
		"desc": "약한 주포 대신 드론 세 대를 데리고 시작하는 소환 기체. 처치할 때마다 작은 드론이 잠시 합류합니다. 소환 속성입니다.", "pros": "드론이 알아서 싸워 다수전과 생존이 안정적", "cons": "주포가 약하고 드론이 없으면 화력이 낮음",
		"mods": {"crit": 0.05, "damage": 0.25, "flat_damage": 4.0, "hp": 20.0, "shield": 25.0, "shield_regen": 0.4, "speed": 0.05, "drone": 3.0, "velocity": 0.1}, "cards": [],
		"ultimate": {"name": "군단 호출", "desc": "6초 동안 드론이 두 배(최대 14대)가 되고 50% 빨리 쏩니다. 끝날 때 모든 드론이 적에게 돌격해 공격력 300% 피해를 줍니다."},
		"style": {"hull": Color("efffe0"), "neon": Color("9dff3d"), "flame": Color("b6ff6a"), "wide": 1.2, "wing": 1.0, "nose": 0.9}},
	{"id": "lumen", "name": "루멘", "role": "광선형", "attr": "화염",
		"desc": "한 적에게 광선을 계속 쏘아 점점 강해지는 기체. 오래 비출수록 불이 붙습니다. 화염 속성입니다.", "pros": "한 대상을 녹이는 힘이 가장 강하고 궁극기가 빨리 참", "cons": "사거리가 짧고 대상을 바꾸면 위력이 처음부터 다시 오름",
		"mods": {"crit": 0.05, "damage": 0.3, "flat_damage": 4.0, "hp": 0.0, "shield": 20.0, "shield_regen": 0.5, "speed": 0.05, "velocity": 0.0}, "cards": [],
		"ultimate": {"name": "태양 렌즈", "desc": "5초 동안 모든 것을 꿰뚫는 굵은 광선이 최대 위력으로 적이 많은 쪽을 향해 돌아가며 불을 붙입니다. 궁극기가 30% 빨리 찹니다."},
		"style": {"hull": Color("fff4e2"), "neon": Color("ffb13d"), "flame": Color("ffc46a"), "wide": 1.0, "wing": 0.9, "nose": 1.2}},
	{"id": "mirror", "name": "미러", "role": "반사형", "attr": "방벽",
		"desc": "직접 쏘지 않고, 사라지지 않는 원반이 적에서 적으로 튕기며 공격하는 기체. 보호막으로 막은 탄을 쏜 적에게 돌려보내고, 대쉬 직후에는 탄을 받아쳐 냅니다. 방벽 속성입니다.", "pros": "원반이 적 사이를 오가며 끊임없이 때리고 적 탄을 되돌려 보냄", "cons": "원반 한 개라 처음엔 다수전이 느리고, 받아치기는 타이밍이 필요",
		"mods": {"crit": 0.05, "damage": 0.3, "flat_damage": 4.0, "hp": 20.0, "shield": 60.0, "shield_regen": 1.0, "barrier_wait": 4.0, "speed": 0.0, "velocity": 0.0}, "cards": [],
		"ultimate": {"name": "거울 결계", "desc": "4초 동안 기체에 닿는 모든 적 탄과 레이저를 평소의 2배 피해로 유도해 돌려보내고, 그 탄과 레이저에는 피해를 받지 않습니다(몸통 충돌은 받음). 유령 원반 3개가 대칭으로 나타나 함께 때립니다(75% 피해)."},
		"style": {"hull": Color("eef8ff"), "neon": Color("9de8ff"), "flame": Color("b0ecff"), "wide": 1.1, "wing": 1.0, "nose": 1.0}},
	{"id": "reaper", "name": "리퍼", "role": "처형형", "attr": "흡수",
		"desc": "던진 낫이 떨어진 자리에 남아 닿는 적에게 출혈을 걸고, 체력이 낮은 적은 즉시 처형하는 기체. 우클릭으로 낫을 회수합니다. 흡수 속성입니다.", "pros": "깔아 둔 낫이 적 무리를 계속 베고, 처형할 때마다 체력 회복", "cons": "피해 대부분이 출혈이라 한 대상을 빨리 녹이지는 못함",
		"mods": {"crit": 0.05, "damage": 0.3, "flat_damage": 4.0, "hp": 10.0, "shield": 20.0, "shield_regen": 0.5, "speed": 0.05, "velocity": 0.0, "exec_base": 0.1}, "cards": [],
		"ultimate": {"name": "처형의 시간", "desc": "10초 동안 좌클릭으로 크고 붉은 처형 낫 3개를 하나씩 던집니다. 닿은 적은 즉시 처형되고, 보스는 낫마다 최대 체력 5%와 낫 피해 300%를 받습니다. 던지지 않은 낫은 시간이 끝나면 사라집니다."},
		"style": {"hull": Color("f3eaff"), "neon": Color("b45cff"), "flame": Color("c98cff"), "wide": 1.0, "wing": 1.1, "nose": 1.1}},
	{"id": "oracle", "name": "오라클", "role": "예지형", "attr": "빙결",
		"desc": "적이 갈 곳을 미리 읽고 별탄을 쏘는 기체. 기체 둘레의 적 탄은 느려집니다. 빙결 속성입니다.", "pros": "움직이는 적도 잘 맞히고, 가까이 온 적 탄을 피할 틈이 생김", "cons": "한 발의 위력은 평범하고, 영역 밖의 탄은 그대로",
		"mods": {"crit": 0.1, "damage": 0.35, "flat_damage": 8.0185185, "hp": 30.0, "shield": 45.0, "shield_regen": 0.6, "barrier_wait": 5.0, "speed": 0.05, "velocity": 0.0}, "cards": [],
		"ultimate": {"name": "예언의 별", "desc": "체력이 가장 많은 적 5(보스 포함)를 선으로 이어 오각형을 만들고 1.5초 뒤 오각형 안의 모든 적에게 공격력 800%, 선에 걸친 적에게는 700%를 더 줍니다(꼭짓점의 적 1500%). 그동안 별이 새겨진 적의 탄은 기체를 빗나갑니다."},
		"style": {"hull": Color("eef2ff"), "neon": Color("8fa8ff"), "flame": Color("b0c4ff"), "wide": 0.95, "wing": 1.0, "nose": 1.2}},
	{"id": "phantom", "name": "제피르", "role": "섬광형", "attr": "전기",
		"desc": "적 사이를 튕기는 단검을 네 번 연달아 던지고, 대쉬 대신 순간이동하며 지나간 자리의 적을 베는 기체. 떠난 자리의 잔상이 적의 공격을 끌어들입니다. 전기 속성입니다.", "pros": "순간이동으로 적 사이를 베고 빠지며, 잔상이 적 탄을 대신 받음", "cons": "단검 사거리가 짧아 가까이 붙어야 하고 체력이 낮음",
		"mods": {"crit": 0.12, "damage": 0.35, "flat_damage": 8.0185185, "hp": 20.0, "shield": 30.0, "shield_regen": 0.5, "barrier_wait": 5.0, "speed": 0.15, "special_dash": 1.0, "velocity": 0.0}, "cards": [],
		"ultimate": {"name": "천 개의 섬광", "desc": "시전 시 스테미나를 최대치까지 즉시 회복하며, 3초 동안 무적이 되어 0.075초마다 적에게서 적으로 순간이동(40번)해 이동 경로를 빛나는 선과 표식 10개로 남긴 뒤 처음 시전한 위치로 복귀합니다. 선 위나 선이 둘러싼 영역 안의 적은 지속 확정 치명타 피해를 입습니다(같은 보스 직접 타격은 최대 10번)."},
		"style": {"hull": Color("e8eeff"), "neon": Color("6f8dff"), "flame": Color("9ab0ff"), "wide": 0.9, "wing": 1.1, "nose": 1.3}},
	{"id": "graviton", "name": "그래비톤", "role": "중력형", "attr": "중력",
		"desc": "드물게 쏘지만 한 발이 무거운 중력탄으로 맞힌 적에게 큰 피해를 주고, 터진 자리에 특이점을 만들어 운석을 끌어모은 뒤 붕괴하며 터지는 기체. 붙어 있는 특이점은 하나로 합쳐집니다. 중력 속성입니다.", "pros": "적을 한데 모아 한꺼번에 처리하고, 블랙홀로 적을 붙잡아 둠", "cons": "탄이 느리고 연사가 낮아 빠른 적을 맞히기 어려움",
		"mods": {"crit": 0.05, "damage": 0.35, "flat_damage": 8.0185185, "hp": 30.0, "shield": 40.0, "shield_regen": 0.6, "barrier_wait": 5.0, "speed": 0.0, "velocity": 0.0, "gravity_core": 1.0}, "cards": [],
		"ultimate": {"name": "블랙홀", "desc": "5초 동안 기체에 블랙홀이 생겨 따라다니며, 반경 450 안의 운석을 빨아들여 붙잡습니다. 붙잡힌 운석은 움직이거나 공격하지 못하고 기체를 해치지 못하며, 끝날 때 기체에 가까울수록 큰 피해(최대 공격력 500%)를 받고 튕겨 나갑니다. 보스는 40% 느려지기만 합니다."},
		"style": {"hull": Color("efe8ff"), "neon": Color("9b6bff"), "flame": Color("b89cff"), "wide": 1.15, "wing": 0.95, "nose": 0.95}},
	{"id": "spectre", "name": "오버라이드", "role": "해킹형", "attr": "해킹",
		"desc": "느리지만 적을 따라가는 해킹 유탄을 쏘는 기체. 한 번 맞은 운석은 바이러스로 영영 느려지고, 두 번째에 해킹되어 아군으로 싸웁니다. 해킹된 운석은 죽을 때도 공격을 한 번 더 남깁니다. 해킹 속성입니다.", "pros": "적을 아군으로 바꿔 수 싸움을 뒤집고, 해킹 카드가 처음부터 효과를 냄", "cons": "유탄이 느리고 사거리가 짧으며, 보스는 해킹할 수 없음",
		"mods": {"crit": 0.08, "damage": 0.35, "flat_damage": 8.0185185, "hp": 20.0, "shield": 40.0, "shield_regen": 0.6, "barrier_wait": 5.0, "speed": 0.08, "velocity": 0.0, "hack_ship": 1.0}, "cards": [],
		"ultimate": {"name": "시스템 장악", "desc": "5초 동안 보스가 아닌 모든 운석을 해킹합니다. 해킹되지 않은 적이 없으면 서로 공격하고, 그동안 해킹된 운석에게 준 피해는 곧바로 모두 들어가면서 지연 피해와 해제 폭발도 그대로 남습니다."},
		"style": {"hull": Color("e8fff2"), "neon": Color("4dffa8"), "flame": Color("8affc4"), "wide": 1.05, "wing": 1.05, "nose": 1.0}},
	{"id": "nova_core", "name": "슈퍼노바", "role": "차지 포격형", "attr": "중력",
		"desc": "좌클릭을 꾹 눌러 에너지를 차징하고 관통 플라즈마 레이저를 발사하는 특수 기체. 풀 차징 시 적 탄환까지 격추합니다. 5×5 기본 강화 3번 칸 전용 해금·레벨업 기체이며 중력 속성입니다.", "pros": "풀 차징 관통 레이저의 압도적 화력과 적 탄 격추, 초신성 광역 폭격", "cons": "궁극기 충전이 느리고 시전 중 대쉬 불가·피격 시 취소되는 하이리스크",
		"mods": {"crit": 0.10, "damage": 0.45, "flat_damage": 9.0, "hp": 25.0, "shield": 60.0, "shield_regen": 0.8, "speed": -0.04, "velocity": 0.0, "gravity_core": 1.0}, "cards": [],
		"ultimate": {"name": "붕괴 영역", "desc": "화면 가장자리부터 5초간 가속 수축하는 영역을 생성(밖의 적은 거리에 반비례하는 주기로 최대 체력 1% 피해) 후 1초 암전 뒤 화면 전체 초대형 초신성 폭발! 시전 중 대쉬 불가·피격 시 취소."},
		"style": {"hull": Color("fff9e6"), "neon": Color("ffe46b"), "flame": Color("7ce8ff"), "wide": 1.25, "wing": 0.95, "nose": 1.15}},
	{"id": "valkyrie", "name": "발키리", "role": "근중거리 도끼형", "attr": "방벽",
		"desc": "체력(60)은 낮지만 방어막이 있을 때 받는 피해 -30%와 높은 보호막으로 적진에 파고들어 180도 도끼 베기와 표식 회전 도끼(주변 적 타격)로 적을 분쇄하는 전사 기체. 우클릭(꾹 눌러 연사 가능)으로 본인 회전 도끼를 자동 조준 투척합니다.", "pros": "방어막 유지 시 높은 피해 감소와 회전 도끼 최대 8개 + 적 표식 광역 톱날", "cons": "기본 체력이 60으로 낮아 방어막이 깨지면 매우 위험",
		"mods": {"crit": 0.10, "damage": 0.35, "flat_damage": 7.5, "hp": -40.0, "shield": 115.0, "shield_regen": 1.6, "barrier_wait": 4.0, "speed": 0.08, "velocity": 0.0}, "cards": [],
		"ultimate": {"name": "전장의 여신", "desc": "3초 동안 표식이 있는 모든 적과 본인의 도끼가 즉시 최대치(적 4개 · 본인 8개)로 상승하며 본인 회전 도끼 크기·회전·투척 속도가 급증합니다. 종료 시 원래 상태로 복귀하며 순환이 빠릅니다."},
		"style": {"hull": Color("fff0f4"), "neon": Color("ff6b98"), "flame": Color("ffdf6b"), "wide": 1.2, "wing": 1.25, "nose": 1.05}},
	{"id": "eclipse", "name": "이클립스", "role": "빛·어둠 전환형", "attr": "어둠·빛",
		"desc": "우클릭으로 빛(초고속 레이저+0.2초 잔상)과 어둠(3대상 곡선 관통탄)을 즉시 전환하며 교차 표식 콤보(유턴 복귀 / 3연쇄 곡선탄)를 터뜨리는 최상위 기체. 이클립스 전용 어둠·빛 속성입니다.", "pros": "빛·어둠 교차 콤보와 전용 어둠·빛 카드 시너지, 킬 연쇄로 연장되는 개기 일식 궁극기", "cons": "전환 직후 0.5초 공격 잠금 및 3초 가속 램프업 관리 필요",
		"mods": {"crit": 0.14, "damage": 0.40, "flat_damage": 8.5, "hp": 15.0, "shield": 50.0, "shield_regen": 0.8, "speed": 0.12, "shadow_core": 1.0, "light_core": 1.0, "velocity": 0.0}, "cards": [],
		"ultimate": {"name": "개기 일식", "desc": "기본 4초간 빛과 어둠 공격을 동시에 확정 치명타로 발사하며 이클립스 표식을 부여합니다. 표식 적 처치 시 지속 시간 연장(+0.50→0.49s…) 및 지속 장판을 설치합니다."},
		"style": {"hull": Color("f4eaff"), "neon": Color("9b75ff"), "flame": Color("ffdf6b"), "wide": 1.1, "wing": 1.35, "nose": 1.3}},
	{"id": "bastion", "name": "캐슬러", "role": "포탑 진지형", "attr": "소환",
		"desc": "약한 주포 대신 우클릭 건설 모드(솔로 30% 슬로우)로 일반 포탑 5종(최대 8대 · 시작 1대+60초마다 +1)과 영구 궁극기 포탑 3종(최대 4대)을 조합해 성채를 구축하는 타워 디펜스형 최상급 시즈 기체.", "pros": "일반 5종 + 궁극기 3종(인페르노·EMP·벙커) 12포탑 자유 조합과 휠 전환 듀얼 궁극기", "cons": "본체 주포 화력이 낮아 포탑 배치·조합 전략 의존도가 높음",
		"mods": {"crit": 0.08, "damage": 0.30, "flat_damage": 6.0, "hp": 40.0, "shield": 75.0, "shield_regen": 1.0, "speed": -0.05, "velocity": 0.0}, "cards": [],
		"ultimate": {"name": "궤도 요새화 / 궁 포탑 건설", "desc": "마우스 휠(또는 V)로 전환: [궤도 요새화] 6초간 모든 포탑이 고유 특색대로 폭주 + 인접 포탑 간 전기 울타리 활성화 / [궁 포탑 건설] 인페르노 레일건·EMP 감전·이지스 벙커 중 선택해 영구 포탑(최대 4대) 건설 (설치 전 취소 시 궁 게이지 유지)."},
		"style": {"hull": Color("e6f8ff"), "neon": Color("40dfe8"), "flame": Color("ffbe47"), "wide": 1.35, "wing": 0.85, "nose": 0.9}},
	{"id": "virus", "name": "바이러스", "role": "전염 해킹형", "attr": "해킹",
		"desc": "빠른 데이터 펄스로 적(보스 포함)에게 악성코드(최대 5중첩: 취약·감속·지속 피해)를 심고, 처치 시 주변 3명에게 전염시키며 우클릭으로 화면 전체 스택을 일제 폭파하는 해킹 기체.", "pros": "보스에게도 통하는 취약·지속 피해와 연쇄 전염, 탄막 역해킹 궁극기", "cons": "초반 단발 화력이 낮아 스택 누적과 폭파 타이밍 관리가 중요",
		"mods": {"crit": 0.10, "damage": 0.35, "flat_damage": 7.0, "hp": 15.0, "shield": 45.0, "shield_regen": 0.7, "speed": 0.10, "hack_ship": 1.0, "velocity": 0.0}, "cards": [],
		"ultimate": {"name": "제로데이 붕괴", "desc": "화면의 모든 적 탄환을 즉시 아군 유도 데이터 파편(280% 피해)으로 역해킹해 되돌려 보내며, 모든 적에게 악성코드 최대 중첩을 즉시 주입합니다."},
		"style": {"hull": Color("e8fff0"), "neon": Color("4dff88"), "flame": Color("7dffb8"), "wide": 1.0, "wing": 1.15, "nose": 1.15}},
	{"id": "chronos", "name": "크로노스", "role": "시간 역행형", "attr": "빙결",
		"desc": "3초 전 궤적을 따라오는 과거 분신이 함께 사격하고, 우클릭으로 분신과 위치를 맞바꾸며 냉기 폭발을 일으키는 시간 조종 기체. 빙결 속성입니다.", "pros": "분신 화력 증폭, 위치 맞바꾸기 회피, 궁극기 중 적·탄환 시간 역행 제어", "cons": "3초 전 동선을 미리 설계해야 최대 효율이 나오는 상급 기체",
		"mods": {"crit": 0.12, "damage": 0.35, "flat_damage": 7.5, "hp": 10.0, "shield": 45.0, "shield_regen": 0.7, "speed": 0.14, "special_dash": 1.0, "frost_shot": 1.0, "velocity": 0.0}, "cards": [],
		"ultimate": {"name": "시간 역행 루프", "desc": "6초 동안 3초 전·6초 전 과거 분신이 모두 활성화(3기 동시 사격)되며, 공격에 맞은 일반 적이 0.5초에 걸쳐 1초 전 위치·상태로 역행(체력은 유지)하고 쏜 탄환까지 되감겨 소멸합니다. 종료 시 분신들이 빙결 대폭발을 일으킵니다."},
		"style": {"hull": Color("eaf8ff"), "neon": Color("7fe0ff"), "flame": Color("b8f0ff"), "wide": 1.0, "wing": 1.25, "nose": 1.2}},
	{"id": "colossus", "name": "콜로서스", "role": "거신 광전사", "attr": "체력",
		"desc": "보호막이 아예 없는 대신 기본 체력 300으로 시작해 최대 체력이 늘수록 피해·치명타가 강해지고, 가만히 서 있으면 0.25초마다 체력을 회복하며 체력 30% 이하에서 광폭화(공속+50%·이속+30%)하는 거신 기체. 피격으로만 궁극기가 충전됩니다(300 피해 = 100%).", "pros": "궁극기 시전마다 영구 최대 체력 +5% 무한 성장, 피격 피해 100% 체력 흡수", "cons": "보호막 영구 불가(0 고정) · 일반 궁극기 충전 불가 · 우클릭 스킬 없음",
		"mods": {"crit": 0.06, "damage": 0.35, "flat_damage": 8.0, "hp": 200.0, "shield": -25.0, "shield_regen": -0.5, "regen": 1.5, "speed": -0.10, "special_dash": -1.0, "velocity": 0.0}, "cards": [],
		"ultimate": {"name": "거신의 포효", "desc": "5초간(Space로 조기 종료 가능) 크기가 1초에 걸쳐 +30% 커지고 피해 +30%·광폭화(공속+50%)에 돌입하며, 받는 모든 피해를 체력으로 흡수합니다(초과 회복량은 주변 충격파로 방출). 종료 시 최대 체력이 영구히 +5% 증가합니다."},
		"style": {"hull": Color("ffeae8"), "neon": Color("ff4b5c"), "flame": Color("ff7854"), "wide": 1.5, "wing": 0.75, "nose": 0.85}},
	{"id": "seraphim", "name": "세라핌", "role": "치유 지원형", "attr": "체력",
		"desc": "협동·멀티 특화 지원 기체. 초당 체력 재생에 비례해 강해지고 관통 제한 없이 적을 뚫을 때마다 20%씩 약해지는(보통 5명) 성광 빔으로 아군을 치유·추가 생명력(본인 100%·팀원 50%)을 부여하고, 적 적중 시 가까운 팀원에게 치유 곡사탄을 보냅니다.", "pros": "협동·멀티에서 압도적인 팀 유지력과 추가 생명력 부여, 성역 역전 폭발", "cons": "솔로 플레이 시 화력이 낮고 빔 연사가 느림",
		"mods": {"crit": 0.05, "damage": 0.20, "flat_damage": 5.5, "hp": 40.0, "shield": 35.0, "shield_regen": 0.6, "regen": 2.8, "speed": 0.04, "velocity": 0.0}, "cards": [],
		"ultimate": {"name": "성역의 고동", "desc": "즉시 본인 체력 100% 회복 후 12초간(Space로 즉시 기폭 가능) 0.5초마다 주변 팀원 체력 +25%·추가 생명력 +10%(본인 추가 생명력 +10%)를 부여합니다. 적에게도 치유·추가 생명력을 주며, 종료 시 준 치유량의 1.5배+추가 생명력만큼 일제 폭발 피해를 입힙니다(보스는 소량 상한 · 차원 추격자는 100% 적용)."},
		"style": {"hull": Color("fffbe6"), "neon": Color("ffe680"), "flame": Color("9bffb8"), "wide": 1.15, "wing": 1.4, "nose": 1.1}},
	{"id": "venom", "name": "베놈", "role": "굴절 독침형", "attr": "독",
		"desc": "느리지만 강력한 2단계 굴절 독침을 발사해 사거리 끝 폭발 후 가장 가까운 적에게 휘어 돌진하며 5초 전염 표식을 새기는 독 속성 기체. 표식 적은 주변 적에게 독을 자동 전이시킵니다.", "pros": "강력한 단발 2단계 굴절 폭발과 독안개의 적 어그로 차단·이탈 유도", "cons": "연사 속도가 느려 정교한 사거리·굴절 운용이 필요",
		"mods": {"crit": 0.08, "damage": 0.35, "flat_damage": 7.5, "hp": 10.0, "shield": 35.0, "shield_regen": 0.6, "speed": 0.10, "poison_core": 1.0, "velocity": 0.0}, "cards": [],
		"ultimate": {"name": "무한 독안개", "desc": "지정 영역에 독안개를 살포합니다(최대 3개 영구 무한 지속 · 4개째부터는 15초 지속). 안개 안의 일반 적은 기체를 인식하지 못하고 공격을 멈춘 채 바깥으로 빠져나가려 하며 지속 독 피해를 입습니다."},
		"style": {"hull": Color("ebffe8"), "neon": Color("6bff4d"), "flame": Color("9bff5c"), "wide": 0.95, "wing": 1.2, "nose": 1.3}},
	{"id": "flasker", "name": "플라시커", "role": "맹독 장판형", "attr": "독",
		"desc": "독이 든 유리병을 던져 오래 지속되는 맹독 장판을 깔고(겹칠수록 장판 공격력 피해 2배·3배 중첩, 독은 비중첩 1회), 우클릭으로 일반 장판을 일제 기폭하는 독 속성 지역 장악 기체.", "pros": "장판 중첩 폭딜과 우클릭 일제 기폭, 초대형 5웅덩이 독 틱 2배 궁극기", "cons": "투척 연사가 느리고 장판 밖의 빠른 적에겐 화력 공백 발생",
		"mods": {"crit": 0.06, "damage": 0.30, "flat_damage": 7.0, "hp": 20.0, "shield": 40.0, "shield_regen": 0.6, "speed": 0.05, "poison_core": 1.0, "velocity": 0.0}, "cards": [],
		"ultimate": {"name": "대범람 웅덩이", "desc": "10초간(Space로 조기 기폭 가능) 화면에 겹치지 않는 초대형 맹독 웅덩이 5개를 살포합니다. 위를 지나는 적은 독 틱 속도 2배 및 장판 공격 피해 주기 0.25초로 급증하며, 우클릭으로는 터지지 않고 궁극기 종료 시 자동 대폭발합니다."},
		"style": {"hull": Color("f2ffe6"), "neon": Color("a4ff3d"), "flame": Color("5cff8a"), "wide": 1.15, "wing": 1.05, "nose": 1.0}},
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
	var weapon := preview_weapon(s)
	var damage: float = weapon.damage
	var rate: float = weapon.rate
	var shots: float = weapon.shots
	var rows: Array = [
		{"name": "DPS", "value": weapon.dps, "text": "%.1f" % float(weapon.dps), "better": 1},
		{"name": "최대 체력", "value": float(s.max_hp), "text": "%d" % int(s.max_hp), "better": 1},
		{"name": "보호막", "value": float(s.stat("shield")), "text": "%d" % int(s.stat("shield")), "better": 1},
		{"name": "공격력", "value": damage, "text": "%.1f" % damage, "better": 1},
		{"name": "연사", "value": rate, "text": "초당 %.1f회" % rate, "better": 1},
		{"name": "치명타 확률", "value": minf(1.0, 0.05 + s.stat("crit")), "text": "%d%%" % roundi(minf(1.0, 0.05 + s.stat("crit")) * 100.0), "better": 1},
		{"name": "발사 탄수", "value": shots, "text": "%d발" % int(shots), "better": 1},
		{"name": "관통", "value": 1.0 + s.stat("pierce"), "text": "%d회" % (1 + int(s.stat("pierce"))), "better": 1},
		{"name": "이동 속도", "value": 210.0 * s.speed_scale(), "text": "%d" % int(210.0 * s.speed_scale()), "better": 1},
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
	var result: Array = []
	for row: Dictionary in stat_values(s):
		if String(row.name) != "DPS": result.append([row.name, row.text])
	return result

## Uses the combat factors; conditional bonuses describe the supplied state only.
static func preview_weapon(s: RefCounted) -> Dictionary:
	var kits = load("res://scripts/core/ship_kits.gd")
	var synergy = load("res://scripts/combat/synergy.gd")
	var kit: Dictionary = kits.weapon(String(s.ship_id))
	var damage: float = s.attack_damage() * float(kit.damage) * kits.attack_factor(s)
	var rate: float = 2.0 * s.rate_scale() * float(kit.rate) * kits.rate_factor(s) * synergy.crisis_rate(s) * synergy.focus_rate_factor(s)
	var shots: float = float(mini(7, 1 + int(s.stat("shots")))) + float(kit.pellets)
	if String(s.start_upgrade) == "su_splitter_triple": shots += 1.0
	var barrel_bonus := float(s.barrel_bonus_shots())
	var weighted_shots: float = shots - barrel_bonus + barrel_bonus * float(s.barrel_damage_factor())
	# Splitter pulls 1.7 times/s: every pull has two taps, and every fourth pull has
	# three additional projectiles on both taps. Cards add their projectiles to every tap.
	var traits: Dictionary = kits.traits(s)
	var pulls := bool(traits.get("double_pull", false)) # 스플리터
	var effective_shots: float = 2.0 * weighted_shots + 1.5 if pulls and String(s.start_upgrade) != "su_splitter_triple" else weighted_shots
	var follow_shots: float = weighted_shots + (0.75 if pulls and String(s.start_upgrade) != "su_splitter_triple" else 0.0)
	if pulls and String(s.start_upgrade) == "su_splitter_triple": effective_shots = 2.0 * weighted_shots
	var dps: float = s.flame_dps() if bool(traits.get("flame_gun", false)) else damage * rate * (effective_shots + follow_shots * s.stat("double_tap") * float(s.double_tap_damage_factor()))
	return {"damage": damage, "rate": rate, "shots": shots, "dps": dps}

## The six raw numbers behind the chart, their scores and the text shown in each tooltip, in AXES order.
static func metrics(s: RefCounted) -> Array[Dictionary]:
	var raw := raw_metrics(s)
	var span := _span_raw()
	var rows: Array[Dictionary] = []
	for k in AXES.size():
		var low: float = float(span[k][0]) if k < span.size() else 0.0
		var high: float = float(span[k][1]) if k < span.size() else float(raw[k].value)
		var u: float = clampf((float(raw[k].value) - low) / maxf(0.001, high - low), 0.0, 1.0)
		rows.append({"score": 3.0 + 7.0 * u, "text": String(raw[k].text)})
	return rows

## The raw numbers behind each axis, before scaling against the other ships.
static func raw_metrics(s: RefCounted) -> Array[Dictionary]:
	var kit: Dictionary = load("res://scripts/core/ship_kits.gd").weapon(String(s.ship_id))
	var weapon := preview_weapon(s)
	var damage: float = weapon.damage
	var rate: float = weapon.rate
	var shots: float = weapon.shots
	var crit: float = 1.0 + minf(1.0, 0.05 + s.stat("crit"))
	# On one target: a shotgun lands all its pellets up close, a flame cone about half of its tongues.
	var flame := bool(load("res://scripts/core/ship_kits.gd").traits(s).get("flame_gun", false)) # 플레어
	var on_one: float = shots * (0.6 if flame else 1.0)
	var single: float = float(weapon.dps) * (1.0 if flame else crit)
	if s.ship_module != null: single = float(s.ship_module.preview_dps(single)) # drones, blinks, hacked allies
	var pierce: float = minf(4.0, 1.0 + s.stat("pierce") + float(kit.get("pierce", 0)))
	var spread: float = 1.0 + 0.25 * float(kit.spread) * (shots - 1.0)
	var burn: float = 1.5 if s.stat("incendiary") > 0 or kit.has("ignite") else 1.0
	# Many targets: every shot can find its own enemy, passes through some and spreads; the root keeps one big number from flattening the rest.
	var crowd: float = sqrt(damage * rate * crit * shots * pierce * spread * burn)
	var reach: float = 700.0 if float(kit.life) <= 0.0 else 304.75 * float(kit.speed) * float(kit.life)
	if kit.has("falloff"): reach = 520.0 # no range limit, but it weakens with distance
	var cells: float = s.max_stamina() / 20.0
	var move: float = s.speed_scale() * (1.0 + 0.15 * (cells - 3.0))
	var survive: float = s.max_hp + s.stat("shield") * 1.2 + s.stat("regen") * 30.0
	var ult: float = float(ULT_RATING.get(String(s.ship_id), 6.0)) * load("res://scripts/core/ultimates.gd").charge_rate(String(s.ship_id))
	return [
		{"value": single, "text": "한 대상 초당 피해 %.0f (탄 피해 %.1f × 초당 %.1f회 × 적중 %.1f발, 치명 포함)" % [single, damage, rate, on_one]},
		{"value": crowd, "text": "여러 적 처리: 관통 %d, 퍼짐, %s" % [int(pierce), "화상" if burn > 1.0 else "화상 없음"]},
		{"value": reach, "text": "유효 사거리 약 %d" % int(reach)},
		{"value": move, "text": "이동 ×%.2f, 대쉬 %d칸" % [s.speed_scale(), int(cells)]},
		{"value": survive, "text": "체력 %d + 보호막 %d, 재생 %.1f/초" % [int(s.max_hp), int(s.stat("shield")), s.stat("regen")]},
		{"value": ult, "text": "궁극기 위력 %.0f × 충전 속도 %.2f" % [float(ULT_RATING.get(String(s.ship_id), 6.0)), load("res://scripts/core/ultimates.gd").charge_rate(String(s.ship_id))]},
	]

static var _span_cache: Array = []
## The lowest and highest raw value on each axis among the six ships (computed once from fresh ships).
static func _span_raw() -> Array:
	if not _span_cache.is_empty(): return _span_cache
	var loop := Engine.get_main_loop()
	if not (loop is SceneTree) or not (loop as SceneTree).root.has_node("App"): return []
	var catalog: Dictionary = (loop as SceneTree).root.get_node("App").source_catalog
	var span: Array = []
	for k in AXES.size(): span.append([INF, -INF])
	for id: String in ids():
		var raw := raw_metrics(preview(id, catalog))
		for k in span.size(): span[k] = [minf(float(span[k][0]), float(raw[k].value)), maxf(float(span[k][1]), float(raw[k].value))]
	_span_cache = span
	return span
