extends RefCounted
## P8-09: 84 Ship Level Traits (14 ships x 6 milestones at Lv.5, 10, 15, 20, 25, 30).
## Data-driven table keyed by ship_id (no ship-id equality branches outside scripts/ships/).
## Ships below Lv.5 receive empty mods so fresh baseline/snapshot runs remain 100% unchanged.

const Ships = preload("res://scripts/core/ships.gd")

const MILESTONES := [5, 10, 15, 20, 25, 30]

const TRAITS := {
	"orion": [
		{"lv": 5, "id": "tr_orion_5", "name": "균형 조율", "desc": "공격력 +3% · 최대 체력 +12", "mods": {"damage": 0.03, "hp": 12.0}},
		{"lv": 10, "id": "tr_orion_10", "name": "궤도 가속", "desc": "공격 속도 +3% · 이동 속도 +2%", "mods": {"rate": 0.03, "speed": 0.02}},
		{"lv": 15, "id": "tr_orion_15", "name": "전술 반응", "desc": "치명타 확률 +2% · 대시 회복 +6%", "mods": {"crit": 0.02, "dash": 0.06}},
		{"lv": 20, "id": "tr_orion_20", "name": "시간 동조", "desc": "궁극기 충전 +6% · 보호막 +15", "mods": {"ult": 0.06, "shield": 15.0}},
		{"lv": 25, "id": "tr_orion_25", "name": "성간 내구", "desc": "받는 피해 -2% · 보스 피해 +5%", "mods": {"dmg_reduce": 0.02, "boss_dmg": 0.05}},
		{"lv": 30, "id": "tr_orion_30", "name": "완벽한 항성", "desc": "공격력 +6% · 치명타 피해 +12% · 최대 체력 +25", "mods": {"damage": 0.06, "crit_dmg": 0.12, "hp": 25.0}},
	],
	"flare": [
		{"lv": 5, "id": "tr_flare_5", "name": "화염 점화", "desc": "공격력 +4%", "mods": {"damage": 0.04}},
		{"lv": 10, "id": "tr_flare_10", "name": "열기 가속", "desc": "공격 속도 +4% · 이동 속도 +2%", "mods": {"rate": 0.04, "speed": 0.02}},
		{"lv": 15, "id": "tr_flare_15", "name": "초고열 연소", "desc": "치명타 피해 +10% · 보스 피해 +4%", "mods": {"crit_dmg": 0.10, "boss_dmg": 0.04}},
		{"lv": 20, "id": "tr_flare_20", "name": "태양 코어", "desc": "궁극기 충전 +8% · 최대 체력 +15", "mods": {"ult": 0.08, "hp": 15.0}},
		{"lv": 25, "id": "tr_flare_25", "name": "화염 폭풍", "desc": "공격력 +5% · 치명타 확률 +2%", "mods": {"damage": 0.05, "crit": 0.02}},
		{"lv": 30, "id": "tr_flare_30", "name": "항성 붕괴", "desc": "공격력 +8% · 보스 피해 +8%", "mods": {"damage": 0.08, "boss_dmg": 0.08}},
	],
	"splitter": [
		{"lv": 5, "id": "tr_splitter_5", "name": "전류 충전", "desc": "공격 속도 +4%", "mods": {"rate": 0.04}},
		{"lv": 10, "id": "tr_splitter_10", "name": "다중 동기화", "desc": "치명타 확률 +2% · 공격 속도 +3%", "mods": {"crit": 0.02, "rate": 0.03}},
		{"lv": 15, "id": "tr_splitter_15", "name": "과전압 펄스", "desc": "치명타 피해 +12%", "mods": {"crit_dmg": 0.12}},
		{"lv": 20, "id": "tr_splitter_20", "name": "치명 방전", "desc": "치명타 확률 +3% · 궁극기 충전 +5%", "mods": {"crit": 0.03, "ult": 0.05}},
		{"lv": 25, "id": "tr_splitter_25", "name": "고속 연쇄", "desc": "공격력 +5% · 이동 속도 +3%", "mods": {"damage": 0.05, "speed": 0.03}},
		{"lv": 30, "id": "tr_splitter_30", "name": "번개 군주", "desc": "공격 속도 +6% · 치명타 피해 +18%", "mods": {"rate": 0.06, "crit_dmg": 0.18}},
	],
	"titan": [
		{"lv": 5, "id": "tr_titan_5", "name": "중장갑 코팅", "desc": "최대 체력 +25", "mods": {"hp": 25.0}},
		{"lv": 10, "id": "tr_titan_10", "name": "방벽 증폭", "desc": "최대 보호막 +20 · 보호막 재생 +0.4/s", "mods": {"shield": 20.0, "shield_regen": 0.4}},
		{"lv": 15, "id": "tr_titan_15", "name": "요새 재생", "desc": "받는 피해 -2% · 최대 체력 +25", "mods": {"dmg_reduce": 0.02, "hp": 25.0}},
		{"lv": 20, "id": "tr_titan_20", "name": "충격 분산", "desc": "보호막 재생 +0.6/s · 궁극기 충전 +6%", "mods": {"shield_regen": 0.6, "ult": 0.06}},
		{"lv": 25, "id": "tr_titan_25", "name": "강철 결계", "desc": "최대 보호막 +30 · 받는 피해 -2%", "mods": {"shield": 30.0, "dmg_reduce": 0.02}},
		{"lv": 30, "id": "tr_titan_30", "name": "난공불락", "desc": "최대 체력 +45 · 최대 보호막 +35 · 공격력 +5%", "mods": {"hp": 45.0, "shield": 35.0, "damage": 0.05}},
	],
	"swift": [
		{"lv": 5, "id": "tr_swift_5", "name": "경량 추진", "desc": "이동 속도 +3% · 대시 회복 +6%", "mods": {"speed": 0.03, "dash": 0.06}},
		{"lv": 10, "id": "tr_swift_10", "name": "냉기 가속", "desc": "공격 속도 +4%", "mods": {"rate": 0.04}},
		{"lv": 15, "id": "tr_swift_15", "name": "고속 반사", "desc": "치명타 확률 +2% · 대시 회복 +8%", "mods": {"crit": 0.02, "dash": 0.08}},
		{"lv": 20, "id": "tr_swift_20", "name": "치명 활강", "desc": "치명타 피해 +12% · 이동 속도 +3%", "mods": {"crit_dmg": 0.12, "speed": 0.03}},
		{"lv": 25, "id": "tr_swift_25", "name": "스태미나 순환", "desc": "대시 회복 +10% · 궁극기 충전 +6%", "mods": {"dash": 0.10, "ult": 0.06}},
		{"lv": 30, "id": "tr_swift_30", "name": "절대 영속", "desc": "공격 속도 +6% · 공격력 +6% · 이동 속도 +4%", "mods": {"rate": 0.06, "damage": 0.06, "speed": 0.04}},
	],
	"piercer": [
		{"lv": 5, "id": "tr_piercer_5", "name": "정밀 관통", "desc": "공격력 +4%", "mods": {"damage": 0.04}},
		{"lv": 10, "id": "tr_piercer_10", "name": "약점 포착", "desc": "치명타 확률 +3%", "mods": {"crit": 0.03}},
		{"lv": 15, "id": "tr_piercer_15", "name": "보스 사냥", "desc": "보스 피해 +6% · 치명타 피해 +8%", "mods": {"boss_dmg": 0.06, "crit_dmg": 0.08}},
		{"lv": 20, "id": "tr_piercer_20", "name": "치명 쇄도", "desc": "공격 속도 +4% · 공격력 +4%", "mods": {"rate": 0.04, "damage": 0.04}},
		{"lv": 25, "id": "tr_piercer_25", "name": "혈류 가속", "desc": "최대 체력 +25 · 특전 게이지 +6%", "mods": {"hp": 25.0, "perk": 0.06}},
		{"lv": 30, "id": "tr_piercer_30", "name": "차원의 창끝", "desc": "공격력 +7% · 보스 피해 +10% · 치명타 피해 +14%", "mods": {"damage": 0.07, "boss_dmg": 0.10, "crit_dmg": 0.14}},
	],
	"swarm": [
		{"lv": 5, "id": "tr_swarm_5", "name": "군체 연결", "desc": "공격력 +3% · 최대 체력 +15", "mods": {"damage": 0.03, "hp": 15.0}},
		{"lv": 10, "id": "tr_swarm_10", "name": "드론 충전", "desc": "공격 속도 +4% · 자석 범위 +12%", "mods": {"rate": 0.04, "magnet": 0.12}},
		{"lv": 15, "id": "tr_swarm_15", "name": "특전 지휘", "desc": "특전 게이지 +8% · 경험치 획득 +5%", "mods": {"perk": 0.08, "xp": 0.05}},
		{"lv": 20, "id": "tr_swarm_20", "name": "하이브 방벽", "desc": "보호막 +20 · 궁극기 충전 +6%", "mods": {"shield": 20.0, "ult": 0.06}},
		{"lv": 25, "id": "tr_swarm_25", "name": "여왕의 명령", "desc": "공격력 +5% · 치명타 피해 +12%", "mods": {"damage": 0.05, "crit_dmg": 0.12}},
		{"lv": 30, "id": "tr_swarm_30", "name": "무한 군단", "desc": "공격력 +7% · 궁극기 충전 +10% · 특전 게이지 +8%", "mods": {"damage": 0.07, "ult": 0.10, "perk": 0.08}},
	],
	"lumen": [
		{"lv": 5, "id": "tr_lumen_5", "name": "집광 렌즈", "desc": "공격력 +4%", "mods": {"damage": 0.04}},
		{"lv": 10, "id": "tr_lumen_10", "name": "광선 안정화", "desc": "궁극기 충전 +7% · 보호막 +15", "mods": {"ult": 0.07, "shield": 15.0}},
		{"lv": 15, "id": "tr_lumen_15", "name": "보스 소각", "desc": "보스 피해 +7%", "mods": {"boss_dmg": 0.07}},
		{"lv": 20, "id": "tr_lumen_20", "name": "태양 축전", "desc": "치명타 확률 +3% · 공격 속도 +3%", "mods": {"crit": 0.03, "rate": 0.03}},
		{"lv": 25, "id": "tr_lumen_25", "name": "굴절 가속", "desc": "공격력 +6% · 궁극기 충전 +8%", "mods": {"damage": 0.06, "ult": 0.08}},
		{"lv": 30, "id": "tr_lumen_30", "name": "백열 초신성", "desc": "공격력 +8% · 보스 피해 +10%", "mods": {"damage": 0.08, "boss_dmg": 0.10}},
	],
	"mirror": [
		{"lv": 5, "id": "tr_mirror_5", "name": "프리즘 외피", "desc": "최대 보호막 +18", "mods": {"shield": 18.0}},
		{"lv": 10, "id": "tr_mirror_10", "name": "반사 재생", "desc": "보호막 재생 +0.5/s · 공격력 +3%", "mods": {"shield_regen": 0.5, "damage": 0.03}},
		{"lv": 15, "id": "tr_mirror_15", "name": "거울 충격 완화", "desc": "받는 피해 -2% · 대시 회복 +8%", "mods": {"dmg_reduce": 0.02, "dash": 0.08}},
		{"lv": 20, "id": "tr_mirror_20", "name": "위상 결계", "desc": "궁극기 충전 +8% · 보호막 +20", "mods": {"ult": 0.08, "shield": 20.0}},
		{"lv": 25, "id": "tr_mirror_25", "name": "광학 가속", "desc": "공격 속도 +5% · 치명타 확률 +3%", "mods": {"rate": 0.05, "crit": 0.03}},
		{"lv": 30, "id": "tr_mirror_30", "name": "만화경의 주인", "desc": "공격력 +7% · 궁극기 충전 +10% · 보호막 재생 +0.8/s", "mods": {"damage": 0.07, "ult": 0.10, "shield_regen": 0.8}},
	],
	"reaper": [
		{"lv": 5, "id": "tr_reaper_5", "name": "예리한 칼날", "desc": "공격력 +4%", "mods": {"damage": 0.04}},
		{"lv": 10, "id": "tr_reaper_10", "name": "사신의 발걸음", "desc": "이동 속도 +3% · 치명타 확률 +2%", "mods": {"speed": 0.03, "crit": 0.02}},
		{"lv": 15, "id": "tr_reaper_15", "name": "급소 절단", "desc": "치명타 피해 +14%", "mods": {"crit_dmg": 0.14}},
		{"lv": 20, "id": "tr_reaper_20", "name": "처형 가속", "desc": "궁극기 충전 +8% · 공격 속도 +3%", "mods": {"ult": 0.08, "rate": 0.03}},
		{"lv": 25, "id": "tr_reaper_25", "name": "영혼 수확", "desc": "보스 피해 +7% · 최대 체력 +20", "mods": {"boss_dmg": 0.07, "hp": 20.0}},
		{"lv": 30, "id": "tr_reaper_30", "name": "죽음의 군주", "desc": "공격력 +8% · 치명타 피해 +16% · 궁극기 충전 +8%", "mods": {"damage": 0.08, "crit_dmg": 0.16, "ult": 0.08}},
	],
	"oracle": [
		{"lv": 5, "id": "tr_oracle_5", "name": "예지 통찰", "desc": "경험치 획득 +6% · 자석 범위 +10%", "mods": {"xp": 0.06, "magnet": 0.10}},
		{"lv": 10, "id": "tr_oracle_10", "name": "별빛 방벽", "desc": "보호막 +20 · 보호막 재생 +0.4/s", "mods": {"shield": 20.0, "shield_regen": 0.4}},
		{"lv": 15, "id": "tr_oracle_15", "name": "시간 축적", "desc": "궁극기 충전 +7% · 특전 게이지 +6%", "mods": {"ult": 0.07, "perk": 0.06}},
		{"lv": 20, "id": "tr_oracle_20", "name": "운명 감지", "desc": "치명타 확률 +3% · 받는 피해 -2%", "mods": {"crit": 0.03, "dmg_reduce": 0.02}},
		{"lv": 25, "id": "tr_oracle_25", "name": "성좌 공명", "desc": "공격력 +6% · 보스 피해 +6%", "mods": {"damage": 0.06, "boss_dmg": 0.06}},
		{"lv": 30, "id": "tr_oracle_30", "name": "전지적 시야", "desc": "공격력 +7% · 궁극기 충전 +10% · 코인 획득 +12%", "mods": {"damage": 0.07, "ult": 0.10, "coin_gain": 0.12}},
	],
	"phantom": [
		{"lv": 5, "id": "tr_phantom_5", "name": "섬광 보폭", "desc": "이동 속도 +3% · 대시 회복 +8%", "mods": {"speed": 0.03, "dash": 0.08}},
		{"lv": 10, "id": "tr_phantom_10", "name": "잔상 치명", "desc": "치명타 확률 +3% · 치명타 피해 +8%", "mods": {"crit": 0.03, "crit_dmg": 0.08}},
		{"lv": 15, "id": "tr_phantom_15", "name": "공간 도약", "desc": "공격 속도 +5% · 대시 회복 +8%", "mods": {"rate": 0.05, "dash": 0.08}},
		{"lv": 20, "id": "tr_phantom_20", "name": "고속 회피", "desc": "받는 피해 -2% · 궁극기 충전 +7%", "mods": {"dmg_reduce": 0.02, "ult": 0.07}},
		{"lv": 25, "id": "tr_phantom_25", "name": "번개 일섬", "desc": "공격력 +6% · 치명타 피해 +14%", "mods": {"damage": 0.06, "crit_dmg": 0.14}},
		{"lv": 30, "id": "tr_phantom_30", "name": "천의 환영", "desc": "공격력 +8% · 대시 회복 +12% · 공격 속도 +5%", "mods": {"damage": 0.08, "dash": 0.12, "rate": 0.05}},
	],
	"graviton": [
		{"lv": 5, "id": "tr_graviton_5", "name": "중력 압축", "desc": "공격력 +4%", "mods": {"damage": 0.04}},
		{"lv": 10, "id": "tr_graviton_10", "name": "사건 외피", "desc": "최대 체력 +20 · 보호막 +15", "mods": {"hp": 20.0, "shield": 15.0}},
		{"lv": 15, "id": "tr_graviton_15", "name": "특이점 화력", "desc": "보스 피해 +6% · 공격 속도 +3%", "mods": {"boss_dmg": 0.06, "rate": 0.03}},
		{"lv": 20, "id": "tr_graviton_20", "name": "중력 견인", "desc": "자석 범위 +20% · 궁극기 충전 +7%", "mods": {"magnet": 0.20, "ult": 0.07}},
		{"lv": 25, "id": "tr_graviton_25", "name": "항성 질량", "desc": "공격력 +6% · 받는 피해 -2%", "mods": {"damage": 0.06, "dmg_reduce": 0.02}},
		{"lv": 30, "id": "tr_graviton_30", "name": "블랙홀 지배자", "desc": "공격력 +9% · 최대 체력 +30 · 보스 피해 +8%", "mods": {"damage": 0.09, "hp": 30.0, "boss_dmg": 0.08}},
	],
	"spectre": [
		{"lv": 5, "id": "tr_spectre_5", "name": "패킷 주입", "desc": "공격 속도 +4% · 특전 게이지 +5%", "mods": {"rate": 0.04, "perk": 0.05}},
		{"lv": 10, "id": "tr_spectre_10", "name": "봇넷 가속", "desc": "궁극기 충전 +7% · 경험치 획득 +5%", "mods": {"ult": 0.07, "xp": 0.05}},
		{"lv": 15, "id": "tr_spectre_15", "name": "루트 권한", "desc": "보스 피해 +6% · 보호막 +20", "mods": {"boss_dmg": 0.06, "shield": 20.0}},
		{"lv": 20, "id": "tr_spectre_20", "name": "침투 축전", "desc": "보호막 재생 +0.6/s · 특전 게이지 +8%", "mods": {"shield_regen": 0.6, "perk": 0.08}},
		{"lv": 25, "id": "tr_spectre_25", "name": "시스템 과부하", "desc": "공격력 +6% · 궁극기 충전 +8%", "mods": {"damage": 0.06, "ult": 0.08}},
		{"lv": 30, "id": "tr_spectre_30", "name": "네트워크 신", "desc": "공격력 +8% · 공격 속도 +6% · 궁극기 충전 +10%", "mods": {"damage": 0.08, "rate": 0.06, "ult": 0.10}},
	],
}

static func of(ship_id: String) -> Array:
	return TRAITS.get(Ships.safe_id(ship_id), [])

static func total_count() -> int:
	var n := 0
	for sid: String in Ships.ids():
		n += of(sid).size()
	return n

static func unlocked_traits(ship_id: String, ship_level: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in of(ship_id):
		if ship_level >= int(entry.lv): out.append(entry)
	return out

static func active_mods(ship_id: String, ship_level: int) -> Dictionary:
	if ship_level < 5: return {}
	var out: Dictionary = {}
	for entry: Dictionary in unlocked_traits(ship_id, ship_level):
		var m: Dictionary = entry.mods
		for key: Variant in m:
			var k := String(key)
			out[k] = float(out.get(k, 0.0)) + float(m[key])
	return out
