extends RefCounted
## Per-ship starting upgrades (user design 2026-10-23, docs/ai/START_UPGRADES_20261023.md): before a sortie the player picks one of
## three for the chosen ship; it lasts that run only (RunState.start_upgrade, never saved). Every number lives here; the effects read
## them through `value`. Ids start with "su_" so they never clash with the level-up cards, which never offer them.

const UPGRADES := {
	"orion": [
		{"id": "su_orion_perfect", "name": "완벽주의자", "desc": "집중 강화: 공격력 +30% → +50%\n공격 속도 +30% 추가 · 처음 받는 피해 50% 감소",
			"focus_attack": 1.5, "focus_rate": 1.3, "focus_guard": 0.5},
		{"id": "su_orion_twin", "name": "집중 교란", "desc": "세 번째 탄은 확정 치명타 포함 최종 피해 200%\n명중 지점 반경 75의 운석이 1초 동안 공격 불가",
			"disrupt_every": 3, "disrupt_radius": 75.0, "disrupt_time": 1.0, "damage_factor": 1.0},
		{"id": "su_orion_collapse", "name": "시간 붕괴", "desc": "궁극기 역행의 충격파 범위 +30%, 피해 +125%\n충격파에 맞은 운석은 5초간 공격 불가", "note": "보스는 2.5초",
			"wave_radius": 1.3, "wave_damage": 2.25, "seal": 5.0, "seal_boss": 2.5},
	],
	"flare": [
		{"id": "su_flare_focus", "name": "집중 연소", "desc": "같은 운석을 계속 태우면 화염 피해가 점점 증가", "note": "최대 +100%",
			"focus_step": 0.10, "focus_max": 1.0, "focus_window": 0.60},
		{"id": "su_flare_ring", "name": "전방위 화염", "desc": "화염 방사가 피해 감소 없이 기체 주위 360도로 퍼짐\n동시에 공격 중인 적 하나마다 피해 +5%",
			"ring_time": 0.4, "enemy_damage": 0.05},
		{"id": "su_flare_chain", "name": "연쇄 발화", "desc": "불타는 운석이 부서지면 주변에 폭발\n그 운석 최대 체력 10%의 피해 + 화상 3초",
			"chain_share": 0.10, "chain_boss_attack": 5.0, "chain_radius": 135.0, "chain_burn": 3.0},
	],
	"splitter": [
		{"id": "su_splitter_triple", "name": "삼중 분열", "desc": "특성 분열 대신\n모든 공격이 3발로 나감",
			"shots": 3},
		{"id": "su_splitter_beam", "name": "녹뢰 광선", "desc": "5번째 공격마다 관통 레이저 · 확정 치명타\n지나간 자리에 1초간 피해 잔향",
			"beam_every": 5, "beam_final": 2.5},
		{"id": "su_splitter_refund", "name": "폭풍 회수", "desc": "궁극기로 운석을 부술 때마다\n궁극기 게이지 6% 환급", "note": "궁극기 한 번에 최대 60%",
			"refund_per_kill": 6.0, "refund_kills": 10},
	],
	"titan": [
		{"id": "su_titan_heavy", "name": "초중 장갑", "desc": "방벽이 있는 동안 들이받기 피해 +125%\n받는 충돌 피해 75% 감소",
			"contact_taken": 0.25, "ram_bonus": 2.25},
		{"id": "su_titan_emergency", "name": "비상 요새", "desc": "방벽이 깨지면 1초간 궁극기 철벽 요새 발동\n이때 끝 충격파 피해는 35%",
			"fortress_time": 1.0, "fortress_burst": 0.35},
		{"id": "su_titan_charge", "name": "전투 충전", "desc": "방벽이 있는 동안 운석을 부수면\n방벽 +6 회복",
			"kill_shield": 6.0},
	],
	"swift": [
		{"id": "su_swift_cruise", "name": "가속 항행", "desc": "계속 이동하면 이동 속도 최대 +30%\n스테미나 칸 +1 · 회복 +30% · 대쉬 거리 +33%",
			"ramp_time": 5.0, "ramp_speed": 0.3, "stamina_regen": 1.3, "kill_stamina": 1.0, "dash_reach": 4.0 / 3.0, "grace": 0.25},
		{"id": "su_swift_twin", "name": "쌍열 가속탄", "desc": "2번째 공격마다 양옆으로 가속탄 2발 추가",
			"start_speed": 0.1, "top_speed": 2.0, "ramp": 0.6},
		{"id": "su_swift_combo", "name": "광속 콤보", "desc": "기본 피해 -10% · 콤보 5마다 공격 속도 +5%", "note": "최대 +100%",
			"damage_factor": 0.9, "combo_step": 5, "combo_rate": 0.05, "combo_max": 20},
	],
	"piercer": [
		{"id": "su_piercer_refract", "name": "굴절 분열", "desc": "반사될 때 피해 150%의 분열탄 2발로 갈라짐\n분열탄은 관통하지 않음",
			"split_share": 1.5, "split_angle": 0.45, "start_speed": 0.05, "top_share": 0.18},
		{"id": "su_piercer_infinite", "name": "무한 관통", "desc": "운석을 관통할 때마다 탄 피해 +30%, 크기 +5%", "note": "최대 피해 +350% · 크기 +60%",
			"pierce_damage": 0.3, "pierce_damage_max": 3.5, "pierce_size": 0.05, "pierce_size_max": 0.6},
		{"id": "su_piercer_rift", "name": "이동 균열", "desc": "궁극기 절대 균열의 영역이 기체를 따라다님\n영역 회복량 +75% · 궁극기 충전 2배 빠름",
			"rift_heal": 1.75, "rift_charge": 2.0, "rift_cut": 0.75},
	],
	# The new ships keep their numbers in their own module (scripts/ships/<id>.gd); these entries name and describe them.
	"swarm": [
		{"id": "su_swarm_dive", "name": "자폭 편대", "desc": "10초마다 드론 하나가 목표에 돌격해 공격력 300% 피해\n폭발에 맞은 적은 4초 동안 받는 피해 +15% · 드론은 1초 뒤 복귀"},
		{"id": "su_swarm_guard", "name": "방어 드론", "desc": "날아오는 탄을 몸으로 막는 방어 드론 3대\n한 대당 3발까지 막고 부서지면 6초 뒤 재생", "note": "레이저와 몸통 공격은 막지 못함"},
		{"id": "su_swarm_queen", "name": "여왕벌", "desc": "주포 사격 없음 · 드론 +2대\n드론 발사 속도 +30%"},
	],
	"spectre": [
		{"id": "su_spectre_botnet", "name": "봇넷", "desc": "동시 해킹 +3 (5 → 8마리)\n해킹 지속 -30%"},
		{"id": "su_spectre_overload", "name": "과부하", "desc": "해킹 해제 폭발 150% → 250%"},
		{"id": "su_spectre_root", "name": "루트 권한", "desc": "보스에 해킹탄 2타: 3초 동안 공격 봉인, 받는 피해 +20% (보스마다 30초에 1번)\n해킹된 운석의 공격 속도 +40%"},
	],
	"graviton": [
		{"id": "su_graviton_horizon", "name": "사건의 지평선", "desc": "특이점 반경 +40%\n지속 시간 +1초"},
		{"id": "su_graviton_lens", "name": "중력 렌즈", "desc": "특이점 안의 적은 받는 피해 +25%\n(취약 표식, 나온 뒤 1초 유지)"},
		{"id": "su_graviton_amp", "name": "중력 증폭", "desc": "특이점 안의 적 하나마다 피해 +8%, 반경 +5%\n끌어당긴 적 하나마다 지속 +0.15초", "note": "최대 10마리"},
	],
	"phantom": [
		{"id": "su_phantom_chain", "name": "연속 섬광", "desc": "대쉬 칸 +1\n순간이동으로 적을 처치하면 대쉬 칸 하나를 돌려받음"},
		{"id": "su_phantom_assassin", "name": "암살", "desc": "순간이동 뒤 1초 안의 첫 공격은\n확정 치명타 + 피해 +100%"},
		{"id": "su_phantom_storm", "name": "번개 잔상", "desc": "잔상이 0.5초마다 가까운 적에게 번개를 침\n대쉬하지 않고 움직여도 1.5초마다 잔상이 남음"},
	],
	"oracle": [
		{"id": "su_oracle_backflow", "name": "탄막 역류", "desc": "보호막이 깨지면 반경 150 안의 적 탄이 멈췄다가\n쏜 적에게 되돌아감 (탄 피해의 3배)", "note": "쏜 적이 죽었으면 그 자리에서 가장 가까운 적에게"},
		{"id": "su_oracle_fate", "name": "운명의 족쇄", "desc": "같은 적을 3번 맞히면 75% 감속, 1초 뒤 유도 별탄이 날아감\n그 별탄에 맞아야 감속이 풀림 (다른 적은 꿰뚫음)", "note": "보스는 감속되지 않음"},
		{"id": "su_oracle_sight", "name": "선견", "desc": "치명타가 나면 다음 공격이 예측 지점 3곳으로\n관통 · 피해 80%"},
	],
	"reaper": [
		{"id": "su_reaper_executioner", "name": "처형 집행자", "desc": "처형 기준 최대치 60% → 80%\n보스 처형 기준 최대치 10% → 20%"},
		{"id": "su_reaper_soul", "name": "영혼 수확", "desc": "처형할 때마다 궁극기 1% 충전"},
		{"id": "su_reaper_finish", "name": "숨통 끊기", "desc": "보스가 잃은 체력 1%마다\n그 보스에게 주는 피해 +1.5%", "note": "상한 없음"},
	],
	"mirror": [
		{"id": "su_mirror_parry", "name": "완벽한 받아치기", "desc": "대쉬 후 받아치기 시간 0.2초 → 0.5초\n받아치면 대쉬 한 칸 돌려받음"},
		{"id": "su_mirror_prism", "name": "프리즘 원반", "desc": "원반이 적을 맞히면 작은 원반 2개가 갈라져 나감\n작은 원반은 한 번 맞히면 사라짐 (50%)"},
		{"id": "su_mirror_guard", "name": "방패 원반", "desc": "원반 크기 +30%\n원반이 10초마다 적 탄 하나를 막음 (막을 수 있으면 원반에 방어막 윤곽)", "note": "레이저와 보스 광선은 막지 못함"},
	],
	"lumen": [
		{"id": "su_lumen_prism", "name": "분광", "desc": "광선이 세 갈래로 나뉨 (각 45%) · 위력 상승 속도 2배\n적이 셋보다 적으면 같은 적을 겹쳐 비춤"},
		{"id": "su_lumen_focus", "name": "집속 렌즈", "desc": "최대 위력 +150% → +250% · 대상을 바꿔도 위력 절반 유지\n최대 위력일 때 대상 최대 체력의 초당 3% 추가", "note": "보스는 초당 0.5%"},
		{"id": "su_lumen_chain", "name": "연쇄 점화", "desc": "처치하면 광선이 위력을 유지한 채 가장 가까운 적으로 옮겨감\n남은 피해도 넘어가고, 최대 위력 처치는 폭발 (반경 80, 100%)"},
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
