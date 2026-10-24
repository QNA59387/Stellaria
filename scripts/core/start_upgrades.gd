extends RefCounted
## Per-ship starting upgrades (user design 2026-10-23, docs/ai/START_UPGRADES_20261023.md): before a sortie the player picks one of
## three for the chosen ship; it lasts that run only (RunState.start_upgrade, never saved). Every number lives here; the effects read
## them through `value`. Ids start with "su_" so they never clash with the level-up cards, which never offer them.

const UPGRADES := {
	"orion": [
		{"id": "su_orion_perfect", "name": "완벽주의자", "desc": "집중 상태일 때 공격력 +50%, 공격 속도 +30%\n집중 중 처음 받는 피해 50% 감소", "note": "집중: 3초 동안 피해를 받지 않은 상태",
			"focus_attack": 1.5, "focus_rate": 1.3, "focus_guard": 0.5},
		{"id": "su_orion_twin", "name": "쌍성 포격", "desc": "탄이 명중하면 가장 가까운 다른 운석에게\n피해 50%의 보조탄 발사",
			"twin_share": 0.5},
		{"id": "su_orion_collapse", "name": "시간 붕괴", "desc": "궁극기 역행의 충격파 범위 +30%, 피해 +100%\n충격파에 맞은 운석은 5초간 공격 불가", "note": "보스는 2.5초",
			"wave_radius": 1.3, "wave_damage": 2.0, "seal": 5.0, "seal_boss": 2.5},
	],
	"flare": [
		{"id": "su_flare_focus", "name": "집중 연소", "desc": "같은 운석을 계속 태우면 화염 피해가 점점 증가", "note": "최대 +80%",
			"focus_step": 0.08, "focus_max": 0.8, "focus_window": 0.45},
		{"id": "su_flare_ring", "name": "전방위 화염", "desc": "화염 방사가 피해 감소 없이\n기체 주위 360도로 퍼짐",
			"ring_time": 0.4},
		{"id": "su_flare_chain", "name": "연쇄 발화", "desc": "불타는 운석이 부서지면 주변에 폭발\n그 운석 최대 체력 10%의 피해 + 화상 3초",
			"chain_share": 0.10, "chain_boss_attack": 5.0, "chain_radius": 110.0, "chain_burn": 3.0},
	],
	"splitter": [
		{"id": "su_splitter_triple", "name": "삼중 분열", "desc": "특성 분열 대신\n모든 공격이 3발로 나감",
			"shots": 3},
		{"id": "su_splitter_beam", "name": "녹뢰 광선", "desc": "5번째 공격마다 레이저 발사\n모든 운석 관통 · 확정 치명타\n지나간 자리에 1초간 피해 잔향",
			"beam_every": 5, "beam_final": 2.5},
		{"id": "su_splitter_refund", "name": "폭풍 회수", "desc": "궁극기로 운석을 부술 때마다\n궁극기 게이지 5% 환급", "note": "궁극기 한 번에 최대 50%",
			"refund_per_kill": 5.0, "refund_kills": 10},
	],
	"titan": [
		{"id": "su_titan_heavy", "name": "초중 장갑", "desc": "방벽이 있는 동안 들이받기 피해 +100%\n받는 충돌 피해 75% 감소",
			"contact_taken": 0.25, "ram_bonus": 2.0},
		{"id": "su_titan_emergency", "name": "비상 요새", "desc": "방벽이 깨지면 1.5초간 궁극기 철벽 요새 발동\n이때 끝 충격파 피해는 25%",
			"fortress_time": 1.5, "fortress_burst": 0.25},
		{"id": "su_titan_charge", "name": "전투 충전", "desc": "방벽이 있는 동안 운석을 부수면\n방벽 +5 회복",
			"kill_shield": 5.0},
	],
	"swift": [
		{"id": "su_swift_cruise", "name": "가속 항행", "desc": "멈추지 않고 이동하면 5초에 걸쳐 이동 속도 최대 +30%\n스테미나 칸 +1 · 스테미나 회복 +30%\n처치 시 스테미나 +1 추가 · 대쉬 거리 +33%",
			"ramp_time": 5.0, "ramp_speed": 0.3, "stamina_regen": 1.3, "kill_stamina": 1.0, "dash_reach": 4.0 / 3.0, "grace": 0.25},
		{"id": "su_swift_twin", "name": "쌍열 가속탄", "desc": "2번째 공격마다 양옆으로 가속탄 2발 추가\n느리게 출발해 일반 탄의 2배 속도까지 가속",
			"start_speed": 0.5, "top_speed": 2.0, "ramp": 0.6},
		{"id": "su_swift_combo", "name": "광속 콤보", "desc": "콤보 5마다 공격 속도 +5%", "note": "최대 +100%",
			"combo_step": 5, "combo_rate": 0.05, "combo_max": 20},
	],
	"piercer": [
		{"id": "su_piercer_refract", "name": "굴절 분열", "desc": "벽에 반사될 때 피해 75%의 분열탄 2발로 갈라짐\n분열탄은 관통하지 않음",
			"split_share": 0.75, "split_angle": 0.45, "start_speed": 0.05, "top_share": 0.18},
		{"id": "su_piercer_infinite", "name": "무한 관통", "desc": "운석을 관통할 때마다 탄 피해 +30%, 크기 +5%", "note": "최대 피해 +300% · 크기 +50%",
			"pierce_damage": 0.3, "pierce_damage_max": 3.0, "pierce_size": 0.05, "pierce_size_max": 0.5},
		{"id": "su_piercer_rift", "name": "이동 균열", "desc": "궁극기 절대 균열의 영역이 기체를 따라다님\n영역 회복량 +50% · 궁극기 충전 2배 빠름",
			"rift_heal": 1.5, "rift_charge": 2.0, "rift_cut": 0.75},
	],
}

## The three choices for a ship.
static func of(ship_id: String) -> Array:
	return UPGRADES.get(ship_id, [])

static func find(id: String) -> Dictionary:
	for ship: String in UPGRADES:
		for entry: Dictionary in UPGRADES[ship]:
			if String(entry.id) == id: return entry
	return {}

## Whether upgrade `id` is the run's choice.
static func active(s: RefCounted, id: String) -> bool:
	return String(s.get("start_upgrade")) == id

## A number of the run's upgrade when it is `id`, else `fallback`.
static func value(s: RefCounted, id: String, key: String, fallback: float) -> float:
	if not active(s, id): return fallback
	return float(find(id).get(key, fallback))
