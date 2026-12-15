extends RefCounted
## Per-ship starting upgrades (user design 2026-10-23, expanded to 5 slots with ship-level unlocks in P3-07..10 on 2026-12-14):
## slots 1..3 unlock at ship Lv.1, slot 4 at ship Lv.10, slot 5 at ship Lv.20. Before a sortie the player picks one for the
## chosen ship; it lasts that run only (RunState.start_upgrade). Ids start with "su_<ship>_" so they never clash with cards.

const UNLOCK_LEVELS := [0, 0, 0, 10, 20]

const UPGRADES := {
	"orion": [
		{"id": "su_orion_perfect", "name": "완벽주의자", "desc": "집중 강화: 공격력 +30% → +50%\n공격 속도 +30% 추가 · 처음 받는 피해 50% 감소",
			"focus_attack": 1.5, "focus_rate": 1.3, "focus_guard": 0.5},
		{"id": "su_orion_twin", "name": "집중 교란", "desc": "세 번째 탄은 확정 치명타 포함 최종 피해 200%\n명중 지점 반경 75의 운석이 1초 동안 공격 불가",
			"disrupt_every": 3, "disrupt_radius": 75.0, "disrupt_time": 1.0, "damage_factor": 1.0},
		{"id": "su_orion_collapse", "name": "시간 붕괴", "desc": "궁극기 역행의 충격파 범위 +30%, 피해 +125%\n충격파에 맞은 운석은 5초간 공격 불가", "note": "보스는 2.5초",
			"wave_radius": 1.3, "wave_damage": 2.25, "seal": 5.0, "seal_boss": 2.5},
		{"id": "su_orion_echo", "name": "시간 메아리", "unlock_level": 10,
			"desc": "대쉬나 역행을 쓰면 떠난 자리에 3초간 시간 잔상 생성\n잔상이 공격력 60%로 가장 가까운 적을 함께 사격", "note": "개수 제한 없음",
			"echo_life": 3.0, "echo_share": 0.6, "echo_interval": 0.45},
		{"id": "su_orion_nova", "name": "초신성 과부하", "unlock_level": 20,
			"desc": "체력이 100%일 때 2발마다 관통 플라즈마 레이저(175%) 발사\n역행으로 체력을 회복하면 즉시 1회 추가 발사",
			"every": 2, "laser_share": 1.75},
	],
	"flare": [
		{"id": "su_flare_focus", "name": "집중 연소", "desc": "같은 운석을 계속 태우면 화염 피해가 점점 증가", "note": "최대 +100%",
			"focus_step": 0.10, "focus_max": 1.0, "focus_window": 0.60},
		{"id": "su_flare_ring", "name": "전방위 화염", "desc": "화염 방사가 피해 감소 없이 기체 주위 360도로 퍼짐\n동시에 공격 중인 적 하나마다 피해 +5%",
			"ring_time": 0.4, "enemy_damage": 0.05},
		{"id": "su_flare_chain", "name": "연쇄 발화", "desc": "불타는 운석이 부서지면 주변에 폭발\n그 운석 최대 체력 10%의 피해 + 화상 3초",
			"chain_share": 0.10, "chain_boss_attack": 5.0, "chain_radius": 135.0, "chain_burn": 3.0},
		{"id": "su_flare_lava", "name": "용암 지각", "unlock_level": 10,
			"desc": "화염 방사가 0.4초마다 3초간 타오르는 용암 지대(반경 55) 생성\n초당 공격력 90% 화염 피해 + 25% 감속", "note": "개수 제한 없음 · 적당 최대 3중첩",
			"lava_every": 0.4, "lava_life": 3.0, "lava_radius": 55.0, "lava_dps": 0.9, "lava_slow": 0.25, "lava_max_stack": 3},
		{"id": "su_flare_melt", "name": "백열 초융해", "unlock_level": 20,
			"desc": "화상 적에게 화염 방사 피해 +40%\n화상 3초 유지 시 매초 잃은 체력의 4% 추가 피해", "note": "보스는 초당 0.6%",
			"burn_bonus": 1.4, "white_heat_time": 3.0, "missing_share": 0.04, "missing_boss": 0.006},
	],
	"splitter": [
		{"id": "su_splitter_triple", "name": "삼중 분열", "desc": "특성 분열 대신\n모든 공격이 3발로 나감",
			"shots": 3},
		{"id": "su_splitter_beam", "name": "녹뢰 광선", "desc": "5번째 공격마다 관통 레이저 · 확정 치명타\n지나간 자리에 1초간 피해 잔향",
			"beam_every": 5, "beam_final": 2.5},
		{"id": "su_splitter_refund", "name": "폭풍 회수", "desc": "궁극기로 운석을 부술 때마다\n궁극기 게이지 6% 환급", "note": "궁극기 한 번에 최대 60%",
			"refund_per_kill": 6.0, "refund_kills": 10},
		{"id": "su_splitter_ring", "name": "자기장 탄막", "unlock_level": 10,
			"desc": "4번째 연발마다 360도 20발(피해 감소 없음) 발사\n탄환 사이 전기 아크가 스치는 적에게 75% 피해 + 0.5초 감전",
			"ring_shots": 20, "arc_share": 0.75, "arc_stun": 0.5},
		{"id": "su_splitter_surge", "name": "과전류 쇄도", "unlock_level": 20,
			"desc": "치명타마다 2초간 공속 +4% (최대 20스택 = +80%)\n최대 스택 유지 중 2초마다 주변 4적에게 연쇄 낙뢰(220%)",
			"stack_rate": 0.04, "stack_max": 20, "stack_time": 2.0, "bolt_every": 2.0, "bolt_targets": 4, "bolt_share": 2.2},
	],
	"titan": [
		{"id": "su_titan_heavy", "name": "초중 장갑", "desc": "방벽이 있는 동안 들이받기 피해 +125%\n받는 충돌 피해 75% 감소",
			"contact_taken": 0.25, "ram_bonus": 2.25},
		{"id": "su_titan_emergency", "name": "비상 요새", "desc": "방벽이 깨지면 1초간 궁극기 철벽 요새 발동\n이때 끝 충격파 피해는 35%",
			"fortress_time": 1.0, "fortress_burst": 0.35},
		{"id": "su_titan_charge", "name": "전투 충전", "desc": "방벽이 있는 동안 운석을 부수면\n방벽 +6 회복",
			"kill_shield": 6.0},
		{"id": "su_titan_siege", "name": "공성 포탑 모드", "unlock_level": 10,
			"desc": "1초 이상 정지 시 받는 피해 30% 감소 · 한 번에 2연사\n사거리 +30% · 방벽 재생 +50%", "note": "이동 시 0.5초 뒤 해제",
			"hold_time": 1.0, "grace_time": 0.5, "damage_taken": 0.7, "range_factor": 1.3, "shield_regen": 1.5},
		{"id": "su_titan_citadel", "name": "성채 반격포", "unlock_level": 20,
			"desc": "방벽이 깨질 때 그동안 막은 피해의 300%를\n가장 가까운 적들에게 유도 공성 미사일 6발로 반격", "note": "최소 공격력 400% · 최대 2500%",
			"store_mult": 3.0, "missiles": 6, "min_attack": 4.0, "max_attack": 25.0},
	],
	"swift": [
		{"id": "su_swift_cruise", "name": "가속 항행", "desc": "계속 이동하면 이동 속도 최대 +30%\n스테미나 칸 +1 · 회복 +30% · 대쉬 거리 +33%",
			"ramp_time": 5.0, "ramp_speed": 0.3, "stamina_regen": 1.3, "kill_stamina": 1.0, "dash_reach": 4.0 / 3.0, "grace": 0.25},
		{"id": "su_swift_twin", "name": "쌍열 가속탄", "desc": "2번째 공격마다 양옆으로 가속탄 2발 추가",
			"start_speed": 0.1, "top_speed": 2.0, "ramp": 0.6},
		{"id": "su_swift_combo", "name": "광속 콤보", "desc": "기본 피해 -10% · 콤보 5마다 공격 속도 +5%", "note": "최대 +100%",
			"damage_factor": 0.9, "combo_step": 5, "combo_rate": 0.05, "combo_max": 20},
		{"id": "su_swift_gust", "name": "서리 돌풍", "unlock_level": 10,
			"desc": "대쉬 도착 시 반경 140 서리 폭발(180% + 1.5초 빙결)\n대쉬로 얼어붙은 적을 스치면 즉시 파쇄",
			"gust_radius": 140.0, "gust_damage": 1.8, "gust_freeze": 1.5},
		{"id": "su_swift_resonance", "name": "만년설 공명", "unlock_level": 20,
			"desc": "빙결 파쇄 시 반경 150 다른 적에게 얼음 파편 3개(각 110% + 1초 빙결)\n파쇄로 처치 시 대쉬 스테미나 50% 회복",
			"shard_count": 3, "shard_radius": 150.0, "shard_damage": 1.1, "shard_freeze": 1.0, "kill_stamina_ratio": 0.5},
	],
	"piercer": [
		{"id": "su_piercer_refract", "name": "굴절 분열", "desc": "반사될 때 피해 150%의 분열탄 2발로 갈라짐\n분열탄은 관통하지 않음",
			"split_share": 1.5, "split_angle": 0.45, "start_speed": 0.05, "top_share": 0.18},
		{"id": "su_piercer_infinite", "name": "무한 관통", "desc": "운석을 관통할 때마다 탄 피해 +30%, 크기 +5%", "note": "최대 피해 +350% · 크기 +60%",
			"pierce_damage": 0.3, "pierce_damage_max": 3.5, "pierce_size": 0.05, "pierce_size_max": 0.6},
		{"id": "su_piercer_rift", "name": "이동 균열", "desc": "궁극기 절대 균열의 영역이 기체를 따라다님\n영역 회복량 +75% · 궁극기 충전 2배 빠름",
			"rift_heal": 1.75, "rift_charge": 2.0, "rift_cut": 0.75},
		{"id": "su_piercer_chain", "name": "혈창 공명", "unlock_level": 10,
			"desc": "창이 2마리 이상 동시 관통 시 1.5초간 붉은 사슬 연결\n서로 끌어당기며 받는 피해 +20%", "note": "보스는 끌리지 않음",
			"chain_time": 1.5, "chain_vuln": 0.2, "chain_pull": 140.0},
		{"id": "su_piercer_abyss", "name": "심연의 일격", "unlock_level": 20,
			"desc": "4번째 발사가 거대 심연 창(너비 2.5배 · 피해 260%)으로 강화\n관통 적마다 체력 2% 회복 · 처치 초과 피해 50% 다음 창 이월",
			"every": 4, "size_mult": 2.5, "damage_mult": 2.6, "heal_ratio": 0.02, "overkill_share": 0.5},
	],
	# The new ships keep their numbers in their own module (scripts/ships/<id>.gd); these entries name and describe them.
	"swarm": [
		{"id": "su_swarm_dive", "name": "자폭 편대", "desc": "10초마다 드론 하나가 목표에 돌격해 공격력 300% 피해\n폭발에 맞은 적은 4초 동안 받는 피해 +15% · 드론은 1초 뒤 복귀"},
		{"id": "su_swarm_guard", "name": "방어 드론", "desc": "날아오는 탄을 몸으로 막는 방어 드론 3대\n한 대당 3발까지 막고 부서지면 6초 뒤 재생", "note": "레이저와 몸통 공격은 막지 못함"},
		{"id": "su_swarm_queen", "name": "여왕벌", "desc": "주포 사격 없음 · 드론 +2대\n드론 발사 속도 +30%"},
		{"id": "su_swarm_bee", "name": "비드론 편대", "unlock_level": 10,
			"desc": "현재 드론 수의 50%만큼 비드론 추가 · 적에게 돌진해 0.5초 독 주입\n1.5초간 랜덤 이동·공격 불가 + 0.3초마다 최대 체력 5% 피해", "note": "보스는 행동 정상 · 0.3초당 0.1% 피해"},
		{"id": "su_swarm_hive", "name": "하이브 마인드", "unlock_level": 20,
			"desc": "10발마다 주포 적중 위치에 반경 180 원 생성(5초) · 지나가면 영구 표식\n표식 적에게 모든 드론 확정 치명타 · 처치 시 궁극기 +2%"},
	],
	"spectre": [
		{"id": "su_spectre_botnet", "name": "봇넷", "desc": "동시 해킹 +3 (5 → 8마리)\n해킹 지속 -30%"},
		{"id": "su_spectre_overload", "name": "과부하", "desc": "해킹 해제 폭발 150% → 250%"},
		{"id": "su_spectre_root", "name": "루트 권한", "desc": "보스에 해킹탄 2타: 3초 동안 공격 봉인, 받는 피해 +20% (보스마다 30초에 1번)\n해킹된 운석의 공격 속도 +40%"},
		{"id": "su_spectre_worm", "name": "웜 바이러스", "unlock_level": 10,
			"desc": "바이러스·해킹 적 사망 시 반경 140 정상 적 최대 2마리에 바이러스 전파\n이미 바이러스면 즉시 해킹 · 유탄 사거리 +30%"},
		{"id": "su_spectre_overclock", "name": "오버클럭 프로토콜", "unlock_level": 20,
			"desc": "해킹 중인 적 1마리당 공격력 +12% · 보호막 재생 +20% (제한 없음)\n해킹된 적이 처치할 때마다 궁극기 +5% (궁극기 중에도 충전)"},
	],
	"graviton": [
		{"id": "su_graviton_horizon", "name": "사건의 지평선", "desc": "특이점 반경 +40%\n지속 시간 +1초"},
		{"id": "su_graviton_lens", "name": "중력 렌즈", "desc": "특이점 안의 적은 받는 피해 +25%\n(취약 표식, 나온 뒤 1초 유지)"},
		{"id": "su_graviton_amp", "name": "중력 증폭", "desc": "특이점 안의 적 하나마다 피해 +8%, 반경 +5%\n끌어당긴 적 하나마다 지속 +0.15초", "note": "최대 10마리"},
		{"id": "su_graviton_slingshot", "name": "궤도 포격", "unlock_level": 10,
			"desc": "특이점 근처를 지나는 중력탄이 가속(탄속 +60% · 크기 +30% · 피해 +45%)\n주변 적을 향해 궤도가 휘어짐"},
		{"id": "su_graviton_whitehole", "name": "초신성 백홀", "unlock_level": 20,
			"desc": "2개 이상 합체한 특이점이 붕괴할 때 반발파 폭발(붕괴 피해 2배)\n반경 220 적 탄 소거 · 2초간 이동·공격 속도 +35%"},
	],
	"phantom": [
		{"id": "su_phantom_chain", "name": "연속 섬광", "desc": "대쉬 칸 +1 · 순간이동 거리 +30% · 베기 피해 +40%\n순간이동으로 적을 처치하면 대쉬 칸 하나를 돌려받음"},
		{"id": "su_phantom_assassin", "name": "암살", "desc": "순간이동 뒤 1초 안의 모든 공격이\n확정 치명타 + 피해 +100%"},
		{"id": "su_phantom_storm", "name": "번개 잔상", "desc": "잔상이 0.5초마다 가까운 적에게 번개를 침\n대쉬하지 않고 움직여도 1.5초마다 잔상이 남음"},
		{"id": "su_phantom_cross", "name": "환영 교차", "unlock_level": 10,
			"desc": "잔상에 가까운 적 탄이 잔상을 기체로 착각해 공격·흡수됨\n잔상이 살아 있는 동안 다시 순간이동하면 두 지점 사이 고압 전기 궤적(240%) + 잔상 지속 초기화"},
		{"id": "su_phantom_dance", "name": "유령 단검무", "unlock_level": 20,
			"desc": "단검이 튕길 때마다 피해 +25% (최대 +100%)\n순간이동 후 2초간 단검 6연투 · 사거리 +35%"},
	],
	"oracle": [
		{"id": "su_oracle_backflow", "name": "탄막 역류", "desc": "보호막이 깨지면 반경 150 안의 적 탄이 멈췄다가\n쏜 적에게 되돌아감 (탄 피해의 3배)", "note": "쏜 적이 죽었으면 그 자리에서 가장 가까운 적에게"},
		{"id": "su_oracle_fate", "name": "운명의 족쇄", "desc": "같은 적을 3번 맞히면 75% 감속, 1초 뒤 유도 별탄이 날아감\n그 별탄에 맞아야 감속이 풀림 (다른 적은 꿰뚫음)", "note": "보스는 감속되지 않음"},
		{"id": "su_oracle_sight", "name": "선견", "desc": "치명타가 나면 다음 공격이 예측 지점 3곳으로\n관통 · 피해 80%"},
		{"id": "su_oracle_warp", "name": "시간 왜곡장", "unlock_level": 10,
			"desc": "감속 영역(150)에 1.5초 이상 머문 적 탄을 증발시키고\n가장 가까운 적에게 별빛 반격탄(140%) 자동 발사"},
		{"id": "su_oracle_constellation", "name": "별자리 각인", "unlock_level": 20,
			"desc": "일반 공격 5회 명중·처치로 성좌 표식 부여\n표식 적 3마리 시 삼각 성좌 발동(내부·경계 450% + 1.5초 빙결)"},
	],
	"reaper": [
		{"id": "su_reaper_executioner", "name": "처형 집행자", "desc": "처형 기준 최대치 60% → 80%\n보스 처형 기준 최대치 10% → 20%"},
		{"id": "su_reaper_soul", "name": "영혼 수확", "desc": "처형할 때마다 궁극기 1% 충전"},
		{"id": "su_reaper_finish", "name": "숨통 끊기", "desc": "보스가 잃은 체력 1%마다\n그 보스에게 주는 피해 +1.5%", "note": "상한 없음"},
		{"id": "su_reaper_orbit", "name": "사신의 궤도", "unlock_level": 10,
			"desc": "회수 시 낫이 1.2초간 기체 주위를 고속 회전한 뒤 복귀\n2개 이상 낫에 동시 피격된 적은 남은 출혈 피해를 즉시 일괄 적용"},
		{"id": "su_reaper_feast", "name": "처형의 심판", "unlock_level": 20,
			"desc": "궁극기 충전 +30% · 처형 낫 3개 → 5개\n처형 낫 크기 +30% · 투척 속도 +40% · 낫 피해 +35%"},
	],
	"mirror": [
		{"id": "su_mirror_parry", "name": "완벽한 받아치기", "desc": "대쉬 후 받아치기 시간 0.2초 → 0.5초\n받아치면 대쉬 한 칸 돌려받음"},
		{"id": "su_mirror_prism", "name": "프리즘 원반", "desc": "원반이 적을 맞히면 작은 원반 2개가 갈라져 나감\n작은 원반은 한 번 맞히면 사라짐 (50%)"},
		{"id": "su_mirror_guard", "name": "방패 원반", "desc": "원반 크기 +30%\n원반이 10초마다 적 탄 하나를 막음 (막을 수 있으면 원반에 방어막 윤곽)", "note": "레이저와 보스 광선은 막지 못함"},
		{"id": "su_mirror_hall", "name": "거울 회랑", "unlock_level": 10,
			"desc": "궁극기 충전 +30% · 거울 결계 유령 원반 3개 → 7개", "note": "유령 원반 피해 50% (8방향 대칭)"},
		{"id": "su_mirror_karma", "name": "절대 반사", "unlock_level": 20,
			"desc": "최대 체력 30 · 보호막 최대 50 고정 (체력 카드 제외)\n치명 공격 5회 무조건 반사: 일반·차원 추격자 즉사, 보스 체력 25%", "note": "판당 5회 · 쿨타임 없음"},
	],
	"lumen": [
		{"id": "su_lumen_prism", "name": "분광", "desc": "광선이 세 갈래로 나뉨 (각 45%) · 위력 상승 속도 2배\n적이 셋보다 적으면 같은 적을 겹쳐 비춤"},
		{"id": "su_lumen_focus", "name": "집속 렌즈", "desc": "최대 위력 +150% → +250% · 대상을 바꿔도 위력 절반 유지\n최대 위력일 때 대상 최대 체력의 초당 3% 추가", "note": "보스는 초당 0.5%"},
		{"id": "su_lumen_chain", "name": "연쇄 점화", "desc": "처치하면 광선이 위력을 유지한 채 가장 가까운 적으로 옮겨감\n남은 피해도 넘어가고, 최대 위력 처치는 폭발 (반경 80, 100%)"},
		{"id": "su_lumen_mirror", "name": "위성 거울", "unlock_level": 10,
			"desc": "프리즘 위성 2기가 같은 적도 동시 공격\n주 광선 위력 0%→위성 100% · 주 광선 100%→위성 25% 반비례"},
		{"id": "su_lumen_collapse", "name": "항성 붕괴", "unlock_level": 20,
			"desc": "광선 최대 위력 도달 시간 1.5초 → 1.0초\n최대 위력 처치 시 화면 전체 적 최대 체력 5% 피해 + 1초 화상", "note": "보스는 1%"},
	],
	"nova_core": [
		{"id": "su_nova_core_fast", "name": "쾌속 축적", "desc": "레이저 차징 속도 +35%\n반차징(50% 미만) 최소 피해 하한 62% → 100%"},
		{"id": "su_nova_core_intercept", "name": "탄막 소거포", "desc": "풀차징 레이저 폭 +20%\n적 탄환 격추 1발당 궁극기 게이지 +0.5%", "note": "한도 없음"},
		{"id": "su_nova_core_still", "name": "이동 공명", "desc": "이동 중 정지 가속 효율 50% · 정지→이동 시 공속 2초에 걸쳐 서서히 감소\n정지 시 받는 피해 -30% · 정지 시 최대 125% 차징 가능"},
		{"id": "su_nova_core_overcharge", "name": "과충전 코어", "unlock_level": 10,
			"desc": "상시 최대 차징 상한 100% → 150% 확장\n150% 도달 시 레이저 폭 +35% · 최종 피해 +55%"},
		{"id": "su_nova_core_collapse", "name": "불굴의 붕괴", "unlock_level": 20,
			"desc": "궁극기 수축 시간 5.0초 → 2.5초 단축 · 시전 중 대쉬 금지 해제\n궁극기 시전 중 피격 취소 1회 면역"},
	],
	"valkyrie": [
		{"id": "su_valkyrie_twin", "name": "쌍격 참격", "desc": "180도 도끼 베기가 '슈슉' 2연타(각 135% · 135%)로 발동\n베기 사거리 +30%"},
		{"id": "su_valkyrie_thorns", "name": "가시 흉갑", "desc": "방어막이 있을 때 받는 피해 추가 -30% (고유 포함 총 -60%)\n몸통 충돌 시 공격력 200% 반격 피해"},
		{"id": "su_valkyrie_pierce", "name": "관통 투척", "desc": "투척 도끼가 적을 무한 관통하며 확정 치명타 적용", "note": "발키리의 유일한 관통 수단"},
		{"id": "su_valkyrie_orbit", "name": "무한 궤도", "unlock_level": 10,
			"desc": "적 표식 상한 4 → 6 · 본인 회전 도끼 상한 8 → 12 확장", "note": "궁극기 최대치에도 적용"},
		{"id": "su_valkyrie_vortex", "name": "전신의 회오리", "unlock_level": 20,
			"desc": "궁극기 지속 3초 → 2초 · 궁극기 순환 +40%\n궁 중 모든 회전 도끼가 적 공격 방어 · 0.1초마다 미표식 적에게 무료 표식 도끼 투척"},
	],
	"eclipse": [
		{"id": "su_eclipse_fluid", "name": "유연한 식", "desc": "빛↔어둠 전환 가속 램프 시간 0초\n전환 시 공격 불가 시간 0초"},
		{"id": "su_eclipse_trail", "name": "긴 잔광", "desc": "빛 모드 잔상 지속시간 0.2초 → 0.5초\n잔상 피해 10% → 20%"},
		{"id": "su_eclipse_curve", "name": "심연의 궤적", "desc": "어둠 탄환이 휘어진 강도에 비례해 최대 +30% 피해 증가\n어둠 모드 동시 발사 탄환 3개 → 4개"},
		{"id": "su_eclipse_resonance", "name": "교차 공명", "unlock_level": 10,
			"desc": "빛→어둠 유턴 탄환 피해 +30%\n어둠→빛 연쇄 탄환 추적 대상 3명 → 5명"},
		{"id": "su_eclipse_domino", "name": "일식 연쇄 붕괴", "unlock_level": 20,
			"desc": "궁극기 기본 지속 4초 → 6초 · 종료 시 모든 이클립스 장판이 도미노 연쇄 폭발(각 180%)\n보스 소환 직전 기존 장판 자동 폭발 후 보스 등장", "note": "개수 제한 없음 · 차원 추격자 제외"},
	],
	"bastion": [
		{"id": "su_bastion_rapid", "name": "신속 전개", "desc": "포탑 지급 주기 60초 → 45초 단축\n모든 일반 포탑의 공격 속도 +35%"},
		{"id": "su_bastion_fence", "name": "고전압 울타리", "desc": "강화 궁 전기 울타리 피해 +75%\n울타리에 닿은 적 1.5초 감속"},
		{"id": "su_bastion_aegis", "name": "방어 진지", "desc": "포탑 반경 165 이내에 있을 때 받는 피해 -25%\n보호막 재생 +2.5/초"},
		{"id": "su_bastion_network", "name": "요새 네트워크", "unlock_level": 10,
			"desc": "최대 일반 포탑 8대 → 10대 · 전기 울타리 연결 거리 360 → 460\n활성화된 전기 울타리 1줄당 포탑·울타리 피해 +10%"},
		{"id": "su_bastion_siege", "name": "궤도 레일건 포대", "unlock_level": 20,
			"desc": "강화 궁 지속 6초 → 8초 · 강화 궁 중 사격·인페르노 확정 치명타\n모든 포탑이 초근접 적 탄환(반경 36)을 자동 요격"},
	],
	"virus": [
		{"id": "su_virus_pandemic", "name": "대유행", "desc": "처치 시 전염 대상 3명 → 5명 · 전염 반경 260 → 340\n전염될 때 악성코드 +1중첩 추가"},
		{"id": "su_virus_execute", "name": "오버클럭 실행", "desc": "우클릭 [강제 실행] 쿨타임 4초 → 2.4초 · 폭파 피해 +50%\n폭파 후 악성코드가 2중첩 잔류"},
		{"id": "su_virus_corrode", "name": "커널 침식", "desc": "악성코드 중첩당 취약 7% → 11% · 지속 피해 주기 +40% 가속"},
		{"id": "su_virus_strain", "name": "변종 바이러스", "unlock_level": 10,
			"desc": "악성코드 최대 중첩 5 → 7 확장\n최대 중첩 적 타격 시 반경 130 생체 충격 폭발 (공격력 120%)", "note": "적당 0.6초 쿨타임"},
		{"id": "su_virus_zeroday", "name": "제로데이 백도어", "unlock_level": 20,
			"desc": "역해킹 데이터 파편 피해 ×2.2 및 적중 시 55% 즉시 폭파\n궁극기로 적 탄 10발 이상 역해킹 시 궁극기 게이지 20% 환급"},
	],
	"chronos": [
		{"id": "su_chronos_echo", "name": "잔영 증폭", "desc": "과거 분신 피해 65% → 95% 상승\n과거 분신이 2발 동시 사격"},
		{"id": "su_chronos_swap", "name": "순간 역행", "desc": "우클릭 [시간 도약] 쿨타임 3.5초 → 2초 · 무적 0.3초 → 0.5초\n위치 교대 후 2.5초간 공격 속도 +25%"},
		{"id": "su_chronos_frost", "name": "영구 동토", "desc": "크로노 탄환 적중 시 2초 감속 부여\n감속·빙결 상태 적에게 주는 피해 +30%"},
		{"id": "su_chronos_paradox", "name": "이중 시간선", "unlock_level": 10,
			"desc": "평상시에도 5초 전 2번째 과거 분신(위력 55%)이 상시 활성화", "note": "궁극기 중엔 100% 위력으로 강화"},
		{"id": "su_chronos_singularity", "name": "인과율 붕괴", "unlock_level": 20,
			"desc": "궁극기 지속 6초 → 8초 · 시간 역행 당한 적에게 2초간 피해 +45%\n되감겨 돌아간 적 탄환이 도착 지점에서 110% 시간 파열 폭발"},
	],
	"colossus": [
		{"id": "su_colossus_titan_blood", "name": "거인의 혈통", "desc": "최대 체력 100당 공격력 보너스 10% → 14% · 치명타 확률 4% → 6%\n최대 체력 100당 치명타 피해 +12% 추가"},
		{"id": "su_colossus_bastion_stance", "name": "부동의 거석", "desc": "정지 상태 체력 재생 초당 5% → 10% (0.25초마다 펄스)\n매 0.25초 회복량의 30%만큼 주위 팀 치유 · 공격력×(치유량/50)만큼 주위 적 피해"},
		{"id": "su_colossus_bloodlust", "name": "분노의 임계점", "desc": "광폭화 발동 체력 기준 30% → 75% 대폭 완화\n광폭화 공격 속도 보너스 +50% → +75% 상승"},
		{"id": "su_colossus_vengeance", "name": "피의 앙갚음", "unlock_level": 10,
			"desc": "피격 시 궁극기 충전 효율 +75% 대폭 상승\n대신 궁극기 지속시간 5초 → 3초로 단축 (고속 순환 영구 체력 성장)"},
		{"id": "su_colossus_eternal_roar", "name": "불멸의 포효", "unlock_level": 20,
			"desc": "궁극기 지속 5초 → 10초 연장 · 궁극기 중 모든 공격(사격·충격파·정지 파동) 확정 치명타\n궁극기 종료 시 영구 최대 체력 증가량 5% → 7.5%"},
	],
	"seraphim": [
		{"id": "su_seraphim_grace", "name": "성광의 축복", "desc": "체력 재생 1당 빔 피해 계수 20% → 30% · 관통당 약화 폭 20% → 10% 반감\n치유할 팀원이 없으면 치유 곡사탄이 본인에게 돌아와 회복 + 주변 140 적 성광 파동(60%)"},
		{"id": "su_seraphim_benevolence", "name": "넘치는 자비", "desc": "성광 빔 기본 피해 +25% · 추가 생명력 보유 시 적에게 주는 피해 +25% 추가\n팀원 직접 치유 +35% · 팀원 추가 생명력 상한 50% → 80% · 3초간 팀원 공+20%/이속+15%"},
		{"id": "su_seraphim_prism", "name": "칠색 프리즘", "desc": "성광 빔이 적 2명 이상 관통 시 다음 사격이 ±25° 보조 광선 2줄기(각 65%) 동시 발사\n빔 경로에 0.6초 성광 잔광 생성 (아군 치유 · 적 25% 감속)"},
		{"id": "su_seraphim_halo", "name": "대성당의 후광", "unlock_level": 10,
			"desc": "궁극기 반경 340 → 450 · 펄스 0.5초 → 0.35초 · 성역 내 적 탄환 40% 감속\n성역 중 내게 맞은 적 탄환은 피해 대신 그 피해량만큼 나와 모든 팀원을 치유"},
		{"id": "su_seraphim_judgement", "name": "최후의 심판", "unlock_level": 20,
			"desc": "궁극기 종료·취소 기폭 계수 치유×2.2 · 추가 생명력×1.6 (실보스 상한 6%→9%)\n기폭 처치 1명당 궁 게이지 +4% 환급(제한 없음) + 반경 160 성광 연쇄 폭발(180%)"},
	],
	"venom": [
		{"id": "su_venom_catalyst", "name": "촉매 독침", "desc": "독 또는 표식이 묻은 적 적중 시 3초간 독 틱 속도 2배 + 독 피해 +25%\n2단계 굴절탄으로 독 상태 적 처치 시 다음 사격 대기시간 50% 단축"},
		{"id": "su_venom_fang", "name": "삼중 굴절 송곳니", "desc": "1단계 사거리 340 → 420 · 기본 피해 275% → 310%\n1단계 사거리 끝 폭발 시 서로 다른 최인접 적 3명에게 동시 분열 굴절(각 75%)"},
		{"id": "su_venom_contagion", "name": "대역병 진원지", "desc": "표식 지속 5초 → 8초 · 전이 반경 185 → 260 · 표식 자체도 1단계 연쇄 전파\n표식 적은 받는 모든 피해 +15% 취약 · 이동 속도 20% 감속"},
		{"id": "su_venom_toxic_burst", "name": "신경 마비 독액", "unlock_level": 10,
			"desc": "기본 독 지속 3.5초 → 5.5초 · 2단계 직격 시 일반 적 0.8초 기절(보스 2초 35% 감속)\n독 상태 일반 적이 체력 12% 이하로 떨어지면 즉시 독성 파열 처형 (반경 130 폭발)"},
		{"id": "su_venom_miasma", "name": "영구 역병 영역", "unlock_level": 20,
			"desc": "영구 무한 독안개 상한 3개 → 5개 · 반경 185 → 245 · 임시 안개 15초 → 25초\n안개 2개 이상 겹친 구역 독 틱 2배 + 적 45% 추가 감속 · 안개 내 처치 시 궁 +1.5%"},
	],
	"flasker": [
		{"id": "su_flasker_acid", "name": "연쇄 튕김 플라스크", "desc": "던진 유리병이 착탄 후 1회 더 튕겨(+140px) 2번째 장판(크기 85%) 생성\n일반 장판 공격력 비례 피해 +25% · 장판 위 적 이동 속도 20% 감속"},
		{"id": "su_flasker_wide", "name": "고압 반응 용액", "desc": "일반 장판 반경 +25% (95 → 119)\n장판 2개 이상 겹친 구역에서 겹친 장판 1개당 공격 피해 +20% (2중첩 2.4배 · 3중첩 4.2배) + 독 피해 +30%"},
		{"id": "su_flasker_catalyst", "name": "도미노 촉매 기폭", "desc": "우클릭 기폭 반경 +30% · 피해 +50% · 폭발 범위 적 탄환 소거\n인접 일반 장판이 0.12초 간격 도미노 연쇄 폭발 (연쇄마다 피해 +15% 누적, 제한 없음)"},
		{"id": "su_flasker_overflow", "name": "독액 범람 저장고", "unlock_level": 10,
			"desc": "일반 장판 지속 8초 → 12초 · 최대 동시 장판 10개 → 15개 확장\n우클릭 기폭으로 터뜨린 장판 1개당 보호막 +3 회복 + 궁극기 게이지 +2% 충전 (제한 없음)"},
		{"id": "su_flasker_deluge", "name": "대재앙의 대범람", "unlock_level": 20,
			"desc": "궁극기 초대형 웅덩이 5개 → 7개 살포 · 웅덩이 안 적을 중심으로 약하게 흡인\n궁극기 종료·취소 자동 기폭 피해 +50% + 기존 일반 장판 지속시간 100% 초기화"},
	],
}

## The five choices for a ship (slots 1..3 Lv.1, slot 4 Lv.10, slot 5 Lv.20).
static func of(ship_id: String) -> Array:
	return UPGRADES.get(ship_id, [])

static func unlock_level_of(entry: Dictionary, index: int = 0) -> int:
	if entry.has("unlock_level"): return int(entry.unlock_level)
	return int(UNLOCK_LEVELS[clampi(index, 0, UNLOCK_LEVELS.size() - 1)])

static func unlocked(ship_id: String, upgrade_id: String, ship_level: int, unlock_all: bool = false) -> bool:
	if unlock_all or upgrade_id == "": return true
	var list := of(ship_id)
	for i in list.size():
		var entry: Dictionary = list[i]
		if String(entry.id) == upgrade_id:
			return ship_level >= unlock_level_of(entry, i)
	return false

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
