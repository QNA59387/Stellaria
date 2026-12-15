extends RefCounted
## Attribute card lines (user direction 2026-10-16, docs/ai/DECKBUILD_DESIGN.md). A line is one card ("화상 피해");
## drawing it rolls its rarity inside and the value comes from that rarity. Picks stack, every line has a limit, and a
## line only offers values up to the first one that reaches the room left under the limit. The old cards stay in the pool.
## This file holds the line data, the offer rules and the attribute draw odds; run_state.gd applies a picked line.

const CardRules = preload("res://scripts/core/card_rules.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")

const NEUTRAL := "무속성"
const GROUPS := ["화염", "빙결", "전기", "방벽", "소환", "흡수", "체력", "해킹", "중력", "어둠", "빛", "독", "무속성"]
const EXCLUSIVE_GROUPS := ["중력", "어둠", "빛", "독"] # Ship-exclusive attributes: 0% odds unless owned by the ship
const DUAL_ATTR := {"어둠·빛": ["어둠", "빛"]} # Eclipse uses both 어둠 and 빛 exclusively (15% each)
const HACK := "해킹"
const HACK_SHARE := 5.0 # 해킹 is drawn at a fixed 5%, taken from 무속성 (user decision 2026-10-28)
## 2026-10-16 (c): chosen attribute 25%, each other attribute 2% (six of them), neutral the rest (63%); a neutral choice gives neutral 79%.
const BASE_WEIGHT := 2.0
const NEUTRAL_WEIGHT := 63.0
const CHOSEN_BONUS := 23.0
const MAX_PICKS := 99 # no cap on the line as a whole any more (2026-10-24); see PER_TIER
## How many cards of each rarity one line may give (user decision 2026-10-24): 일반 5, 희귀 4, 레어 3, 에픽 2, 전설 2, 신화 1, 신성 1.
const PER_TIER := [5, 4, 3, 2, 2, 1, 1]

static func tier_key(line_id: String, index: int) -> String:
	return "line:%s@%d" % [line_id, index]
## Step lines (counts) offer +1..+4 with these weights instead of a rarity.
const STEP_WEIGHTS := [50.0, 30.0, 15.0, 5.0]

## kind "rarity": `values` are the seven rarities (일반 .. 신성). kind "steps": `values` are the offered steps.
## `unit` is printed after the number; `limit` is the most the line may reach in total.
const LINES := [
	{"id": "fire_burn", "attr": "화염", "name": "작열 촉매", "kind": "rarity", "unit": "%", "limit": 150.0, "values": [5, 8, 11, 15, 20, 26, 35], "text": "화상 피해"},
	{"id": "fire_time", "attr": "화염", "name": "잔불 연료", "kind": "rarity", "unit": "초", "limit": 6.0, "values": [0.5, 0.8, 1.1, 1.5, 2.0, 2.5, 3.5], "text": "화상 지속 시간"},
	{"id": "ignite_area", "attr": "화염", "name": "연소 확산탄", "kind": "rarity", "unit": "px", "limit": 200.0, "values": [20, 30, 40, 55, 70, 90, 120], "text": "맞은 적 주변 점화 범위"},
	{"id": "fire_chain", "attr": "화염", "name": "불씨 전파", "kind": "rarity", "unit": "px", "limit": 300.0, "values": [20, 30, 45, 60, 80, 100, 140], "text": "불타던 적이 죽을 때 번지는 범위"},
	{"id": "fire_blast", "attr": "화염", "name": "소각 폭발", "kind": "rarity", "unit": "%", "limit": 1000.0, "values": [30, 50, 80, 120, 180, 260, 400], "text": "불타는 적 처치 시 폭발 피해(공격력 기준)"},
	{"id": "frost_slow", "attr": "빙결", "name": "절대 냉각", "kind": "rarity", "unit": "%", "limit": 60.0, "values": [5, 8, 12, 16, 20, 26, 35], "text": "냉기 지대 감속량"},
	{"id": "frost_area", "attr": "빙결", "name": "서리 확장", "kind": "rarity", "unit": "%", "limit": 200.0, "values": [10, 15, 20, 30, 40, 55, 75], "text": "냉기 지대 범위"},
	{"id": "frost_time", "attr": "빙결", "name": "영구 동토", "kind": "rarity", "unit": "초", "limit": 8.0, "values": [0.5, 0.8, 1.1, 1.5, 2.0, 2.6, 3.5], "text": "냉기 지대 지속 시간"},
	{"id": "frost_rate", "attr": "빙결", "name": "결빙 가속기", "kind": "rarity", "unit": "%", "limit": 70.0, "values": [8, 12, 16, 22, 28, 36, 48], "text": "냉기 지대 생성 간격 단축"},
	{"id": "frost_count", "attr": "빙결", "name": "다중 결빙", "kind": "steps", "unit": "개", "limit": 6.0, "values": [1, 2, 3], "text": "동시에 유지되는 냉기 지대"},
	{"id": "frost_bullet", "attr": "빙결", "name": "서리 장막", "kind": "rarity", "unit": "%", "limit": 70.0, "values": [10, 15, 20, 28, 36, 46, 60], "text": "냉기 지대 안 적 탄 감속"},
	{"id": "frost_chill", "attr": "빙결", "name": "한파", "kind": "rarity", "unit": "%", "limit": 50.0, "values": [5, 8, 12, 16, 20, 26, 35], "text": "냉기 지대 안 적이 주는 피해 감소"},
	{"id": "shock_count", "attr": "전기", "name": "전류 분기", "kind": "steps", "unit": "명", "limit": 8.0, "values": [1, 2, 3, 4], "text": "번개가 이어지는 적"},
	{"id": "shock_range", "attr": "전기", "name": "고압 전선", "kind": "rarity", "unit": "%", "limit": 200.0, "values": [10, 15, 20, 30, 40, 55, 75], "text": "번개 연쇄 거리"},
	{"id": "shock_dmg", "attr": "전기", "name": "과부하", "kind": "rarity", "unit": "%", "limit": 400.0, "values": [15, 20, 30, 40, 55, 75, 100], "text": "번개 연쇄 피해"},
	{"id": "shock_stun", "attr": "전기", "name": "신경 마비", "kind": "rarity", "unit": "초", "limit": 3.0, "values": [0.2, 0.3, 0.4, 0.5, 0.7, 0.9, 1.2], "text": "번개에 맞은 적 스턴 시간"},
	{"id": "shock_hp", "attr": "전기", "name": "뇌격 분쇄", "kind": "rarity", "unit": "%", "limit": 15.0, "values": [1, 2, 3, 4, 5, 6, 8], "text": "번개 적중 시 체력 비례 피해"},
	{"id": "barrier_max", "effect": "shield", "stat": "shield", "attr": "방벽", "name": "강화 방벽판", "kind": "rarity", "unit": "", "limit": 400.0, "values": [10, 16, 24, 34, 46, 62, 90], "text": "보호막 최대치"},
	{"id": "barrier_charge", "attr": "방벽", "name": "방벽 재생로", "kind": "rarity", "unit": "%", "limit": 300.0, "values": [10, 15, 22, 30, 40, 55, 80], "text": "보호막 재충전 속도"},
	{"id": "barrier_wait", "attr": "방벽", "name": "신속 재구축", "kind": "rarity", "unit": "초", "limit": 5.0, "values": [0.5, 0.8, 1.1, 1.5, 2.0, 2.6, 3.5], "text": "깨진 보호막이 돌아오는 시간 단축"}, # never under 5 s (Synergy.shield_lock_time)
	{"id": "barrier_atk", "attr": "방벽", "name": "공명 장갑", "kind": "rarity", "unit": "%", "limit": 600.0, "values": [23, 34, 49, 71, 101, 138, 188], "text": "보호막이 있는 동안 공격력"},
	{"id": "barrier_invuln", "attr": "방벽", "name": "반응 장갑", "kind": "rarity", "unit": "초", "limit": 2.0, "values": [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7], "text": "보호막이 막은 뒤 무적 시간"}, # 2026-10-29: 0.1 s from 일반, cap 2 s
	{"id": "barrier_wave", "attr": "방벽", "name": "반격 파동", "kind": "rarity", "unit": "배", "limit": 100.0, "values": [4, 6, 9, 13, 18, 25, 36], "text": "보호막이 깨질 때 충격파(공격력 배수)"},
	{"id": "hp_pct", "attr": "체력", "name": "생체 강화", "kind": "rarity", "unit": "%", "limit": 200.0, "values": [4, 6, 9, 12, 16, 22, 30], "text": "최대 체력"},
	{"id": "full_guard", "attr": "체력", "name": "완전무결", "kind": "rarity", "unit": "%", "limit": 90.0, "values": [5, 8, 12, 16, 20, 26, 35], "text": "체력이 가득일 때 받는 피해 감소"},
	{"id": "full_atk", "attr": "체력", "name": "만전의 일격", "kind": "rarity", "unit": "%", "limit": 600.0, "values": [23, 34, 49, 71, 101, 138, 188], "text": "체력이 가득 찼을 때 공격력"},
	{"id": "crisis_guard", "attr": "체력", "name": "최후의 방패", "kind": "rarity", "unit": "%", "limit": 50.0, "values": [5, 8, 12, 16, 20, 26, 35], "text": "체력 30% 미만일 때 받는 피해 감소"},
	# 충격 흡수 (hurt_invuln) removed 2026-10-29 (user).
	{"id": "giant", "attr": "체력", "name": "거목", "kind": "rarity", "unit": "%", "limit": 60.0, "values": [3.6, 4.5, 7.2, 9.9, 13.5, 17.1, 23.4], "text": "최대 체력 25당 공격력"},
	{"id": "summon_count", "effect": "drone", "stat": "drone", "attr": "소환", "name": "편대 확장", "kind": "steps", "unit": "기", "limit": 7.0, "values": [1, 2, 3, 4], "text": "호위 드론"},
	{"id": "summon_dmg", "attr": "소환", "name": "지휘 강화", "kind": "rarity", "unit": "%", "limit": 300.0, "values": [15, 22, 32, 45, 60, 80, 110], "text": "소환체 피해"},
	{"id": "summon_rate", "attr": "소환", "name": "편대 속사", "kind": "rarity", "unit": "%", "limit": 250.0, "values": [14, 20, 28, 38, 50, 66, 90], "text": "드론 발사 속도"}, # buffed 2026-10-29
	{"id": "seeker_life", "attr": "소환", "name": "끈질긴 추적자", "kind": "rarity", "unit": "초", "limit": 8.0, "values": [0.5, 0.8, 1.1, 1.5, 2.0, 2.6, 3.5], "text": "추적 소환수 지속 시간"},
	{"id": "seeker_speed", "attr": "소환", "name": "추적 가속", "kind": "rarity", "unit": "%", "limit": 200.0, "values": [10, 15, 22, 30, 40, 55, 75], "text": "추적 소환수 속도"},
	{"id": "seeker_dmg", "attr": "소환", "name": "맹독 송곳니", "kind": "rarity", "unit": "%", "limit": 300.0, "values": [15, 22, 32, 45, 60, 80, 110], "text": "추적 소환수 피해"},
	{"id": "summon_cmd", "attr": "소환", "name": "총사령관", "kind": "rarity", "unit": "%", "limit": 50.0, "values": [3, 4, 6, 8, 10, 13, 16], "text": "소환체 하나당 내 공격력"}, # buffed 2026-10-29
	{"id": "kill_heal", "attr": "흡수", "name": "수확", "kind": "rarity", "unit": "", "limit": 6.0, "values": [0.3, 0.4, 0.6, 0.8, 1.1, 1.5, 2.0], "text": "적을 처치할 때 체력 회복"}, # 신성 +2 (2026-10-29)
	{"id": "regen", "attr": "흡수", "name": "나노 재생", "kind": "rarity", "unit": "", "limit": 30.0, "values": [0.4, 0.6, 0.9, 1.3, 1.9, 2.7, 4.0], "text": "초당 체력 재생"}, # buffed 2026-10-29
	{"id": "exec_pct", "attr": "흡수", "name": "처형 선고", "kind": "rarity", "unit": "%", "limit": 40.0, "values": [3, 5, 8, 11, 15, 20, 26], "text": "체력이 이 비율 이하인 적을 즉시 처형 (보스 제외)"},
	# `피의 대가` was an exact duplicate of `벼랑 끝 분노`; it is no longer offered.  Its runtime stat remains
	# supported in Synergy so an older save that already owns it does not lose power.
	{"id": "crisis_atk", "attr": "체력", "name": "벼랑 끝 분노", "kind": "rarity", "unit": "%", "limit": 400.0, "values": [22.5, 34.2, 49.5, 67.5, 94.5, 130.5, 180], "text": "잃은 체력 비례 공격력"}, # buffed 2026-10-29; the 1%-step is in the underline
	{"id": "crisis_rate", "attr": "체력", "name": "벼랑 끝 질주", "kind": "rarity", "unit": "%", "limit": 300.0, "values": [20, 30, 45, 62, 88, 120, 160], "text": "잃은 체력 비례 공격 속도"}, # buffed 2026-10-29
	# 분쇄탄 (target_hp) removed 2026-10-29: it overlapped 거물 사냥 and misled the advice (user).
	{"id": "bullet_size", "attr": "무속성", "name": "탄두 확장", "kind": "rarity", "unit": "%", "limit": 150.0, "values": [8, 12, 16, 22, 30, 40, 55], "text": "탄 크기"}, # 2026-10-29 (user)
	{"id": "big_hunter", "attr": "무속성", "name": "거물 사냥", "kind": "rarity", "unit": "%", "limit": 100.0, "values": [5, 8, 12, 17, 23, 30, 40], "text": "체력 높은 운석에게 피해 증가"},
	{"id": "body_scale", "attr": "무속성", "name": "강철 환산", "kind": "rarity", "unit": "%", "limit": 20.0, "values": [0.3, 0.5, 0.8, 1.2, 1.7, 2.3, 3.2], "text": "최대 체력 + 최대 보호막 10마다 공격력"},
	# 방벽 환산 (shield_scale) removed 2026-10-28 (user: overlapping cards, plan A): 강철 환산 and 거목 cover it.
	# User request 2026-10-20: a status ward for 방벽 and basic gun upgrades for 무속성.
	{"id": "barrier_ward", "attr": "방벽", "name": "정화 방벽", "kind": "steps", "unit": "", "limit": 1.0, "values": [1], "text": "보호막이 있는 동안 화상·장판 같은 상태 이상 피해 무효"},
	{"id": "double_tap", "attr": "무속성", "name": "이중 격발", "kind": "ascension", "unit": "회", "limit": 4.0, "values": [1, 1, 2], "text": "한 번 공격할 때 잠시 뒤 한 번 더 발사"},
	{"id": "crit_dmg", "attr": "무속성", "name": "급소 강타", "kind": "rarity", "unit": "%", "limit": 200.0, "values": [10, 15, 22, 30, 40, 55, 75], "text": "치명타 피해 (기본 200%)"},
	{"id": "focus_rate", "attr": "무속성", "name": "집중 연사", "kind": "rarity", "unit": "%", "limit": 60.0, "values": [5, 6, 10, 14, 20, 28, 38], "text": "같은 운석 연속 명중 1회마다 공격 속도 (최대 5중첩)"},
	{"id": "focus_fire", "attr": "무속성", "name": "집요한 조준", "kind": "rarity", "unit": "%", "limit": 60.0, "values": [5, 6, 10, 14, 20, 28, 38], "text": "같은 운석 연속 명중 1회마다 피해 (최대 5중첩)"},
	{"id": "combo_atk", "attr": "무속성", "name": "연쇄 기세", "kind": "rarity", "unit": "%", "limit": 300.0, "values": [15, 23, 34, 47, 66, 90, 125], "text": "콤보 비례 공격력"}, # P5-02 (default values)
	{"id": "score_rate", "attr": "무속성", "name": "점수 가속", "kind": "rarity", "unit": "%", "limit": 200.0, "values": [10, 15, 22, 30, 42, 58, 80], "text": "점수 비례 공격 속도"}, # P5-02 (default values)
	{"id": "fire_vuln", "attr": "화염", "name": "녹아내린 장갑", "kind": "rarity", "unit": "%", "limit": 80.0, "values": [6, 10, 15, 21, 29, 38, 50], "text": "불타는 적이 받는 피해"},
	# Gravity attribute lines (그래비톤 · 슈퍼노바 전용)
	{"id": "grav_pull", "attr": "중력", "name": "인력 장막", "kind": "rarity", "unit": "%", "limit": 100.0, "values": [8, 12, 18, 25, 34, 46, 65], "text": "중력 끌어당김 세기"},
	{"id": "grav_radius", "attr": "중력", "name": "사건의 지평선", "kind": "rarity", "unit": "%", "limit": 100.0, "values": [6, 10, 15, 21, 29, 40, 55], "text": "중력 영역·광선 폭·폭발 범위"},
	{"id": "grav_crush", "attr": "중력", "name": "질량 붕괴", "kind": "rarity", "unit": "%", "limit": 150.0, "values": [10, 15, 22, 31, 43, 58, 80], "text": "주변 운석이 밀집된 적에게 중력 압착 피해"},
	{"id": "grav_slow", "attr": "중력", "name": "중력 우물", "kind": "rarity", "unit": "%", "limit": 60.0, "values": [6, 9, 13, 18, 24, 32, 42], "text": "적중 시 적과 주변 적 탄 중력 감속"},
	{"id": "grav_charge", "attr": "중력", "name": "임계 압축", "kind": "rarity", "unit": "%", "limit": 200.0, "values": [12, 18, 26, 36, 50, 68, 95], "text": "차징·붕괴·초신성 폭발 피해"},
	# Dark attribute lines (이클립스 전용 어둠)
	{"id": "shadow_mark", "attr": "어둠", "name": "어둠 침식", "kind": "rarity", "unit": "%", "limit": 150.0, "values": [10, 15, 22, 31, 43, 58, 80], "text": "표식이 새겨진 적에게 주는 피해"},
	{"id": "shadow_combo", "attr": "어둠", "name": "교차 공명", "kind": "rarity", "unit": "%", "limit": 200.0, "values": [14, 21, 30, 42, 58, 78, 110], "text": "빛·어둠 교차 콤보 추가 피해"},
	{"id": "shadow_veil", "attr": "어둠", "name": "암흑 장막", "kind": "rarity", "unit": "%", "limit": 45.0, "values": [4, 6, 9, 13, 18, 24, 32], "text": "태세 전환 후 3초간 받는 피해 감소 및 이동 가속"},
	{"id": "shadow_echo", "attr": "어둠", "name": "잔영 증폭", "kind": "rarity", "unit": "%", "limit": 200.0, "values": [12, 18, 26, 36, 50, 68, 95], "text": "빛 잔상·개기 일식 장판 피해 및 지속"},
	{"id": "shadow_reap", "attr": "어둠", "name": "일식 수확", "kind": "rarity", "unit": "%", "limit": 100.0, "values": [6, 9, 13, 18, 25, 34, 48], "text": "표식 적 처치 시 궁극기 충전 및 치명타 피해"},
	# Light attribute lines (이클립스 전용 빛)
	{"id": "light_beam", "attr": "빛", "name": "태양 섬광", "kind": "rarity", "unit": "%", "limit": 150.0, "values": [10, 15, 22, 31, 43, 58, 80], "text": "빛 모드 레이저 직격 피해"},
	{"id": "light_ramp", "attr": "빛", "name": "광속 가속", "kind": "rarity", "unit": "%", "limit": 120.0, "values": [8, 12, 17, 24, 33, 45, 62], "text": "전환 가속 램프업 속도 및 빛 연사 속도"},
	{"id": "light_flare", "attr": "빛", "name": "광휘 폭발", "kind": "rarity", "unit": "%", "limit": 200.0, "values": [15, 23, 33, 46, 64, 88, 120], "text": "빛 레이저 적중 시 주변 태양 광휘 폭발 피해"},
	{"id": "light_pierce", "attr": "빛", "name": "굴절 광선", "kind": "steps", "unit": "명", "limit": 4.0, "values": [1, 2, 3], "text": "빛 레이저 추가 관통 대상"},
	{"id": "light_ward", "attr": "빛", "name": "성광 방패", "kind": "rarity", "unit": "%", "limit": 60.0, "values": [4, 6, 9, 13, 18, 24, 32], "text": "빛 표식 적 처치·빛 전환 시 보호막 회복"},
	# Poison attribute lines (베놈 · 플라시커 전용 독)
	{"id": "poison_pct", "attr": "독", "name": "맹독 농축", "kind": "rarity", "unit": "%", "limit": 150.0, "values": [10, 15, 22, 31, 43, 58, 80], "text": "독 현재 체력 비례 피해"},
	{"id": "poison_time", "attr": "독", "name": "잔류 독소", "kind": "rarity", "unit": "초", "limit": 8.0, "values": [0.5, 0.8, 1.2, 1.7, 2.3, 3.0, 4.0], "text": "독 지속 시간"},
	{"id": "poison_speed", "attr": "독", "name": "고속 침투", "kind": "rarity", "unit": "%", "limit": 120.0, "values": [8, 12, 18, 25, 34, 46, 65], "text": "독 피해 틱 속도 가속"},
	{"id": "poison_vuln", "attr": "독", "name": "부식성 맹독", "kind": "rarity", "unit": "%", "limit": 80.0, "values": [6, 10, 15, 21, 29, 38, 50], "text": "독에 걸린 적이 받는 피해"},
	{"id": "poison_finisher", "attr": "독", "name": "치명적 결말", "kind": "rarity", "unit": "%", "limit": 150.0, "values": [12, 18, 26, 36, 50, 68, 95], "text": "독에 걸린 체력 40% 이하 적에게 마무리 추가 피해"},
]

static func line_by_id(id: String) -> Dictionary:
	for line: Dictionary in LINES:
		if line.id == id: return line
	return {}

static func number_text(value: float) -> String:
	return "%d" % int(value) if is_equal_approx(value, roundf(value)) else "%.1f" % value

## Rarity indexes (steps for step lines) the line may offer, given the total it already has.
static func allowed(line: Dictionary, current: float, level: int, owned: Dictionary = {}) -> Array[int]:
	var result: Array[int] = []
	var room := limit_of(line) - current
	if room <= 0.0001: return result
	var values: Array = line.values
	if String(line.kind) == "ascension":
		var stage := int(owned.get("line:" + String(line.id), 0))
		if stage < values.size(): result.append(stage)
		return result
	for i in values.size():
		if String(line.kind) == "rarity" and i == 6 and level < CardRules.DIVINE_LEVEL: break
		if int(owned.get(tier_key(String(line.id), i), 0)) >= int(PER_TIER[i]): # steps lines use the same counts by step
			if float(values[i]) >= room: break
			continue
		result.append(i)
		if float(values[i]) >= room: break
	return result

static func available(line: Dictionary, stats: Dictionary, owned: Dictionary, level: int) -> bool:
	if not Synergy.active(stats, String(line.attr)): return false
	if not Synergy.card_allowed(stats, line): return false
	return not allowed(line, float(stats.get(String(line.get("stat", line.id)), 0.0)), level, owned).is_empty()

static func line_tier(line: Dictionary, index: int) -> int:
	match String(line.kind):
		"rarity": return index
		"ascension": return 4 + index
		_: return mini(3, index)

## Rolls the rarity (or step) of `line`; `lucky` is the usual luck multiplier of the draw.
static func roll(line: Dictionary, current: float, level: int, lucky: float, rng: RandomNumberGenerator, owned: Dictionary = {}, max_tier: int = 6) -> int:
	var options := allowed(line, current, level, owned)
	options = options.filter(func(index: int) -> bool: return line_tier(line, index) <= max_tier)
	if options.is_empty(): return -1
	var weights: Array[float] = []
	var total := 0.0
	for index: int in options:
		var weight: float
		if String(line.kind) == "rarity" or String(line.kind) == "ascension": weight = float(CardRules.WEIGHTS[index]) * (1.0 + maxf(0.0, lucky - 1.0) * index * 0.75)
		else: weight = float(STEP_WEIGHTS[index])
		weights.append(weight)
		total += weight
	var pick := rng.randf() * total
	for i in options.size():
		pick -= weights[i]
		if pick <= 0.0: return options[i]
	return options[options.size() - 1]

## Lines that keep their cap (2026-10-23: the rest have none -- hard to reach and harmless): damage taken, slows, invulnerability,
## execution, lifesteal and per-enemy percentages, and counts that cost frame time.
const KEEP_LIMIT := ["fire_burn", "frost_slow", "frost_chill", "frost_bullet", "frost_rate", "full_guard", "crisis_guard", "hurt_invuln", "barrier_invuln",
	"exec_pct", "shock_hp", "target_hp", "focus_rate", "focus_fire", "combo_atk", "score_rate", "double_tap", "barrier_ward", "frost_count", "summon_count",
	"grav_slow", "shadow_veil", "shadow_reap", "light_pierce", "light_ward"]
## The two build-defining gun-card families use independent pity per rarity.
## Every same-rarity miss adds 0.1x and the multiplier tops out at 2x after ten misses.
## Locked mythic/divine stages still accrue misses, so their stored multiplier is ready
## when the preceding stage unlocks them.
const FEATURED_PITY_STEP := 0.1
const FEATURED_PITY_MAX := 2.0
const FEATURED_CARD_FAMILY := {
	"double": "barrel", "scatter": "barrel", "volley": "barrel",
	"line:double_tap": "double_tap",
	# 글리치 (2026-10-28): each epic glitch card has its own hidden weight.
	"glitch_core": "glitch_core", "glitch_rate": "glitch_rate", "glitch_up": "glitch_up", "glitch_floor": "glitch_floor",
}
const FEATURED_FAMILIES := ["barrel", "double_tap", "glitch_core", "glitch_rate", "glitch_up", "glitch_floor"]
## Only entry/progression cards protect their offer from a much higher rarity.
## Glitch/hack upgrades may keep their own pity rules, but must not suppress
## stronger choices after the attribute has already been unlocked.
const OFFER_RARITY_GUARD_IDS := ["double", "scatter", "volley", "line:double_tap", "glitch_core", "hack_core"]

static func featured_pity_key(family: String, tier: int) -> String:
	return "%s@%d" % [family, tier]

static func featured_multiplier(family: String, tier: int, pity: Dictionary) -> float:
	var misses := int(pity.get(featured_pity_key(family, tier), 0))
	return minf(FEATURED_PITY_MAX, 1.0 + float(misses) * FEATURED_PITY_STEP)

static func featured_card_multiplier(card: Dictionary, pity: Dictionary) -> float:
	var family := String(FEATURED_CARD_FAMILY.get(String(card.id), ""))
	return 1.0 if family == "" else featured_multiplier(family, int(card.tier), pity)

static func guards_offer_rarity(card: Dictionary) -> bool:
	return String(card.get("id", "")) in OFFER_RARITY_GUARD_IDS

static func record_featured_rarity(card: Dictionary, pity: Dictionary) -> void:
	var tier := int(card.get("tier", -1))
	if tier < 3 or tier > 6: return
	var appeared_family := String(FEATURED_CARD_FAMILY.get(String(card.get("id", "")), ""))
	for family: String in FEATURED_FAMILIES:
		# The family that appeared keeps its weight until the offer is settled (commit_featured_offer); a reroll is not a
		# decision (user decision 2026-10-28), so a card rerolled away does not reset it.
		if family == appeared_family: continue
		var key := featured_pity_key(family, tier)
		pity[key] = int(pity.get(key, 0)) + 1

## The offer is settled (a card chosen or the draw closed): every featured card still in it resets its own rarity's weight.
static func commit_featured_offer(offer: Array, pity: Dictionary) -> void:
	for card: Dictionary in offer:
		var family := String(FEATURED_CARD_FAMILY.get(String(card.get("id", "")), ""))
		if family != "": pity[featured_pity_key(family, int(card.get("tier", -1)))] = 0

static func short_text(line: Dictionary) -> String:
	var text := String(line.text)
	if text.contains(" ("): text = text.substr(0, text.find(" ("))
	# `적` 한 글자를 무조건 바꾸면 "무적"->"무운석", "- 적"->"- 운석" 같은 문장 파손이 생긴다.
	for pair: Array in [["같은 적", "같은 운석"], ["다른 적", "다른 운석"], ["근처 적", "근처 운석"], ["적의", "운석의"], ["적이", "운석이"], ["적을", "운석을"], ["적에게", "운석에게"], ["적에", "운석에"], ["적마다", "운석마다"], ["적 처치", "운석 처치"]]:
		text = text.replace(String(pair[0]), String(pair[1]))
	return text

static func limit_of(line: Dictionary) -> float:
	return float(line.limit) if String(line.id) in KEEP_LIMIT else INF

## The card (a Dictionary like the catalog's) for `line` at rarity/step `index`.
static func make_card(line: Dictionary, index: int, current: float) -> Dictionary:
	var value := minf(float(line.values[index]), limit_of(line) - current)
	var after := current + value
	var unit := String(line.unit)
	# Short effect; the stacking and the cap go in the grey note (user request 2026-10-23).
	var text := short_text(line)
	var description := "%s +%s%s" % [text, number_text(value), unit]
	var base := 200.0 if String(line.id) == "crit_dmg" else 0.0 # 치명타 피해 starts at 200%
	var note := "현재 %s%s → %s%s" % [number_text(base + current), unit, number_text(base + after), unit]
	if String(line.id) in KEEP_LIMIT: note += "\n최대 %s%s" % [number_text(base + float(line.limit)), unit]
	# Synergy.size_bonus: the attack from health and shield size is capped as one sum (2026-12-11 user).
	if String(line.id) == "giant": note += "\n체력 환산 공격력 최대 +100%"
	if String(line.id) == "body_scale": note += "\n최대 공격력 상한 없음 (체력·보호막에 비례해 계속 증가)"
	# These are two separate conditional cards. Show what this pick itself contributes,
	# not the current accumulated stat and never the other card's stat.
	if String(line.id) in ["crisis_atk", "crisis_rate"]:
		var stat_name := "공격력" if String(line.id) == "crisis_atk" else "공격 속도"
		var per_missing := ("%.2f" % (value / 70.0)).trim_suffix("0").trim_suffix(".")
		note = "잃은 체력 1%%마다 %s +%s%%\n체력 30%% 이하에서 최대 +%s%%" % [stat_name, per_missing, number_text(value)]
	elif String(line.id) == "combo_atk":
		var per_combo := ("%.2f" % (value / Synergy.COMBO_ATK_MAX_COMBO)).trim_suffix("0").trim_suffix(".")
		note = "콤보 1마다 공격력 +%s%%\n콤보 %d에서 최대 +%s%%" % [per_combo, int(Synergy.COMBO_ATK_MAX_COMBO), number_text(value)]
	elif String(line.id) == "score_rate":
		note = "점수가 오를수록 공격 속도 증가(로그 곡선)\n%d점에서 최대 +%s%%" % [int(Synergy.SCORE_RATE_MAX_SCORE), number_text(value)]
	var tier := index if String(line.kind) == "rarity" else mini(3, index)
	var cap := MAX_PICKS
	if String(line.id) == "double_tap":
		tier = 4 + index
		cap = 3
		var damage_pct: int = [30, 50, 100][index]
		var total_repeats := int(after)
		var unlock := "최종 단계" if index >= 2 else "[%s] 이중 격발 잠금 해제" % (["신화", "신성"][index])
		description = "추가 후속 발사 +%d회 (총 +%d회)\n모든 추가 탄환 피해 %d%%\n%s" % [int(value), total_repeats, damage_pct, unlock]
		note = "현재 후속 발사 %d회 → %d회" % [int(current), total_repeats]
	return {"id": "line:" + String(line.id), "name": line.name, "tier": tier,
		"effect": line.get("effect", line.id), "value": value, "description": description, "note": note, "cap": cap, "line": true, "attr": line.attr, "line_id": line.id, "line_index": index}

## The attribute group of a catalog card: its first family mark, or neutral.
static func group_of(card: Dictionary) -> String:
	var tags := Synergy.tags_of(card)
	return NEUTRAL if tags.is_empty() else String(tags[0])

## Draw odds in percent for every group, for the chosen attribute: the chosen one 25%, each other attribute 2%, 해킹 its fixed 5%,
## neutral the rest. A ship whose own attribute is 해킹 (스펙터) has it as its chosen attribute like any other: 해킹 25%, the seven
## others 2% each, neutral the rest.
static func odds(chosen: String) -> Dictionary:
	var weights := {}
	var total := 0.0
	if chosen == HACK:
		for group: String in GROUPS:
			weights[group] = 0.0 if group in EXCLUSIVE_GROUPS else BASE_WEIGHT
		weights[HACK] = BASE_WEIGHT + CHOSEN_BONUS
		weights[NEUTRAL] = 0.0
		for group: String in weights: total += float(weights[group])
		weights[NEUTRAL] = 100.0 - total
		return weights
	if DUAL_ATTR.has(chosen):
		var pair: Array = DUAL_ATTR[chosen]
		for group: String in GROUPS:
			if group in pair: weights[group] = 15.0 # 15% 어둠 + 15% 빛 = 30% exclusive Eclipse synergy
			elif group in EXCLUSIVE_GROUPS: weights[group] = 0.0
			elif group == HACK: weights[group] = HACK_SHARE # 5%
			elif group == NEUTRAL: weights[group] = 0.0
			else: weights[group] = BASE_WEIGHT # 2% each of the 7 standard attributes
		for group: String in weights: total += float(weights[group])
		weights[NEUTRAL] = maxf(0.0, 100.0 - total)
		return weights
	if chosen in EXCLUSIVE_GROUPS:
		for group: String in GROUPS:
			if group == chosen: weights[group] = BASE_WEIGHT + CHOSEN_BONUS # 25%
			elif group in EXCLUSIVE_GROUPS: weights[group] = 0.0
			elif group == HACK: weights[group] = HACK_SHARE # 5%
			elif group == NEUTRAL: weights[group] = 0.0
			else: weights[group] = BASE_WEIGHT # 2% each of the 7 standard attributes
		for group: String in weights: total += float(weights[group])
		weights[NEUTRAL] = maxf(0.0, 100.0 - total)
		return weights
	for group: String in GROUPS:
		if group == HACK: continue
		if group in EXCLUSIVE_GROUPS:
			weights[group] = 0.0
			continue
		var weight: float = NEUTRAL_WEIGHT if group == NEUTRAL else BASE_WEIGHT
		if group == chosen: weight += CHOSEN_BONUS
		weights[group] = weight
		total += weight
	for group: String in weights: weights[group] = weights[group] / total * 100.0
	weights[NEUTRAL] = float(weights[NEUTRAL]) - HACK_SHARE
	weights[HACK] = HACK_SHARE
	return weights

## Draws `count` distinct cards: first an attribute group by the odds (groups without anything to offer drop out),
## then an entry inside it. Old cards keep their rarity weights inside the group; a line weighs as much as an average
## old card and rolls its rarity when chosen.
static func draw(pool: Array[Dictionary], stats: Dictionary, owned: Dictionary, level: int, chosen: String, lucky: float, count: int, rng: RandomNumberGenerator, with_lines: bool = true, pity: Variant = null, compatible: Callable = Callable()) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var taken := {}
	# A hidden-pity card should remain a meaningful choice. Once one enters the
	# offer, do not place a higher-rarity card beside it (for example a divine
	# beside an epic glitch card or a legendary barrel stage). If the featured
	# card was rolled after a stronger card, replace that earlier card instead.
	var offer_tier_ceiling := 6
	var pity_state: Dictionary = pity if pity is Dictionary else {}
	var track_pity := pity is Dictionary
	var group_odds := odds(chosen)
	while result.size() < count:
		var entries := {}
		for group: String in GROUPS: entries[group] = []
		for card: Dictionary in pool:
			if not taken.has(card.id) and int(card.get("tier", 0)) <= offer_tier_ceiling and Synergy.card_allowed(stats, card): entries[group_of(card)].append({"card": card})
		if with_lines:
			for line: Dictionary in LINES:
				if compatible.is_valid() and not compatible.call({"id": "line:" + String(line.id), "effect": line.get("effect", line.id)}): continue
				if taken.has("line:" + String(line.id)) or not available(line, stats, owned, level): continue
				var current := float(stats.get(String(line.get("stat", line.id)), 0.0))
				var fits_ceiling := allowed(line, current, level, owned).any(func(index: int) -> bool: return line_tier(line, index) <= offer_tier_ceiling)
				if fits_ceiling: entries[line.attr].append({"line": line})
		var weights := {}
		var total := 0.0
		for group: String in GROUPS:
			var list: Array = entries[group]
			if list.is_empty(): continue
			weights[group] = float(group_odds[group])
			total += float(weights[group])
		if total <= 0.0: break
		var roll_value := rng.randf() * total
		var group_pick := ""
		for group: String in weights:
			group_pick = group
			roll_value -= float(weights[group])
			if roll_value <= 0.0: break
		var list: Array = entries[group_pick]
		var old: Array[Dictionary] = []
		for entry: Dictionary in list:
			if entry.has("card"): old.append(entry.card)
		var counts := CardRules.counts_for(old)
		var tier_weights := CardRules.distribution(counts, lucky)
		var entry_weights: Array[float] = []
		var entry_total := 0.0
		for entry: Dictionary in list:
			var weight := 1.0
			if entry.has("line") and String(entry.line.id) == "double_tap":
				var stage := int(owned.get("line:double_tap", 0))
				var desired_tier := mini(6, 4 + stage)
				weight = float(CardRules.WEIGHTS[desired_tier]) / float(CardRules.WEIGHTS[0]) * (1.0 + maxf(0.0, lucky - 1.0) * desired_tier * 0.75)
				weight *= featured_multiplier("double_tap", desired_tier, pity_state)
			if entry.has("card"):
				var tier := int(entry.card.tier)
				weight = float(old.size()) * tier_weights[tier] / maxf(1.0, float(counts[tier]))
				weight *= featured_card_multiplier(entry.card, pity_state)
			entry_weights.append(weight)
			entry_total += weight
		var pick := rng.randf() * entry_total
		var chosen_entry: Dictionary = list[list.size() - 1]
		for i in list.size():
			pick -= entry_weights[i]
			if pick <= 0.0:
				chosen_entry = list[i]
				break
		if chosen_entry.has("card"):
			result.append(chosen_entry.card)
			taken[chosen_entry.card.id] = true
		else:
			var line: Dictionary = chosen_entry.line
			var current := float(stats.get(String(line.get("stat", line.id)), 0.0))
			var index := roll(line, current, level, lucky, rng, owned, offer_tier_ceiling)
			taken["line:" + String(line.id)] = true
			if index < 0: continue
			var made := make_card(line, index, current)
			result.append(made)
		if guards_offer_rarity(result.back()):
			offer_tier_ceiling = mini(offer_tier_ceiling, int(result.back().tier))
			for i in range(result.size() - 1, -1, -1):
				if int(result[i].tier) <= offer_tier_ceiling: continue
				taken.erase(String(result[i].id))
				result.remove_at(i)
	if track_pity:
		for card: Dictionary in result: record_featured_rarity(card, pity_state)
	return result
