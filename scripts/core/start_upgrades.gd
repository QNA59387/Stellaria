extends RefCounted
## Per-ship starting upgrades (user design 2026-10-23, docs/ai/START_UPGRADES_20261023.md): before a sortie the player picks one of
## three for the chosen ship; it lasts that run only (RunState.start_upgrade, never saved). Every number lives here; the effects read
## them through `value`. Ids start with "su_" so they never clash with the level-up cards, which never offer them.

const UPGRADES := {
	"orion": [
		{"id": "su_orion_perfect", "name": "완벽주의자", "desc": "집중: 공격력 +50%, 공격 속도 +30%, 첫 피해 50% 감소",
			"focus_attack": 1.5, "focus_rate": 1.3, "focus_guard": 0.5},
		{"id": "su_orion_twin", "name": "쌍성 포격", "desc": "적중 시 가까운 적에게 피해 50%의 보조탄 발사",
			"twin_share": 0.5},
		{"id": "su_orion_collapse", "name": "시간 붕괴", "desc": "역행 충격파 범위 +30%, 피해 +100%, 적 공격 봉인",
			"wave_radius": 1.3, "wave_damage": 2.0, "seal": 5.0, "seal_boss": 2.5},
	],
	"flare": [
		{"id": "su_flare_focus", "name": "집중 연소", "desc": "같은 적을 계속 태우면 피해가 최대 +80%",
			"focus_step": 0.08, "focus_max": 0.8, "focus_window": 0.45},
		{"id": "su_flare_ring", "name": "전방위 화염", "desc": "화염방사가 피해 감소 없이 360도로 확장",
			"ring_time": 0.4},
		{"id": "su_flare_chain", "name": "연쇄 발화", "desc": "화상 적 처치 시 최대 체력 10%의 연쇄 폭발",
			"chain_share": 0.10, "chain_boss_attack": 5.0, "chain_radius": 110.0, "chain_burn": 3.0},
	],
	"splitter": [
		{"id": "su_splitter_triple", "name": "삼중 분열", "desc": "분열 사격을 제거하고 모든 공격이 3발로 변경",
			"shots": 3},
		{"id": "su_splitter_beam", "name": "녹뢰 광선", "desc": "5번째 공격마다 모든 적을 관통하는 확정 치명타 레이저",
			"beam_every": 5, "beam_final": 2.5},
		{"id": "su_splitter_refund", "name": "폭풍 회수", "desc": "궁극기 처치당 게이지 5% 환급, 최대 50%",
			"refund_per_kill": 5.0, "refund_kills": 10},
	],
	"titan": [
		{"id": "su_titan_heavy", "name": "초중 장갑", "desc": "방벽 유지 중 충돌 피해 +100%, 충돌 피해 75% 감소",
			"contact_taken": 0.25, "ram_bonus": 2.0},
		{"id": "su_titan_emergency", "name": "비상 요새", "desc": "방벽 파괴 시 1.5초간 철벽 요새, 충격파 피해 50%",
			"fortress_time": 1.5, "fortress_burst": 0.5},
		{"id": "su_titan_charge", "name": "전투 충전", "desc": "방벽 유지 중 적 처치 시 방벽 5 회복",
			"kill_shield": 5.0},
	],
	"swift": [
		{"id": "su_swift_cruise", "name": "가속 항행", "desc": "계속 이동하면 이동 속도 +30%, 스테미나 회복 강화",
			"ramp_time": 5.0, "ramp_speed": 0.3, "stamina_regen": 1.3, "kill_stamina": 1.0, "dash_reach": 4.0 / 3.0, "grace": 0.25},
		{"id": "su_swift_twin", "name": "쌍열 가속탄", "desc": "두 번째 공격마다 느리게 출발하는 가속탄 2발 발사",
			"start_speed": 0.5, "top_speed": 2.0, "ramp": 0.6},
		{"id": "su_swift_combo", "name": "광속 콤보", "desc": "콤보 5마다 공격 속도 +5%, 최대 +100%",
			"combo_step": 5, "combo_rate": 0.05, "combo_max": 20},
	],
	"piercer": [
		{"id": "su_piercer_refract", "name": "굴절 분열", "desc": "반사 시 피해 75%의 고속 분열탄 2발로 분리",
			"split_share": 0.75, "split_angle": 0.45, "start_speed": 0.1, "top_share": 0.6},
		{"id": "su_piercer_infinite", "name": "무한 관통", "desc": "관통마다 피해 +30%, 크기 +5%", "note": "최대 피해 +300% · 크기 +50%",
			"pierce_damage": 0.3, "pierce_damage_max": 3.0, "pierce_size": 0.05, "pierce_size_max": 0.5},
		{"id": "su_piercer_rift", "name": "이동 균열", "desc": "균열이 기체를 추적하고 회복량 150%, 충전 요구량 절반",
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
