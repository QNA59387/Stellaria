extends RefCounted
## Mailbox & Patch Notes system accessible from the top-right ≡ System Menu.
## Stores claimed mail IDs in `profile["claimed_mails"]` (Save v2 compatible).

const MAILS := [
	{
		"id": "mail_welcome_v2",
		"title": "Stellaria 대규모 개편 기념 선물",
		"date": "2026-12-14",
		"body": "새로운 모바일 스타일 로비, 5×5 기본 강화 그리드, 72노드 스킬 트리 및 신규 기체 업데이트를 기념하여 감사의 선물을 드립니다!",
		"coins": 500,
		"gems": 50,
		"tickets": 2,
	},
	{
		"id": "mail_pc_benefit",
		"title": "PC 플레이어 특별 혜택 안내",
		"date": "2026-12-14",
		"body": "PC 버전에서는 모든 상점 특가 패스(광고 제거·코인 2배·3배속·기체 올해금 등)를 인앱결제 대신 네더의 별 보석으로 해금할 수 있습니다.",
		"coins": 0,
		"gems": 30,
		"tickets": 1,
	},
]

const PATCH_NOTES := [
	{
		"ver": "v2.5 (2026-12-14)",
		"title": "메타 성장 · 5×5 기본 강화 · 그래프 스킬 트리 · 신규 기체 3종",
		"lines": [
			"• 기본 성능 업그레이드가 5×5 인접 확장 그리드로 전면 개편되었습니다 (중앙 공격력 시작 · 3번 칸 특수 기체 해금).",
			"• 스킬 트리가 실제 연결선 기반 72+노드 그래프 트리로 개편되었습니다 (2배속·3배속, 스페셜 4선택지, 일반 등급 제거, 속성 마스터리).",
			"• 상점에 [특가 & 패스] 및 [환전 & 뽑기권] 탭이 추가되었고 재화 밸런스가 통일되었습니다.",
			"• 신규 기체 3종(노바 코어 · 발키리 · 이클립스)과 상향된 업적 해금 조건이 적용되었습니다.",
			"• 상단 메뉴(≡)에 우편함·업데이트 내역·설정·게임 안내·종료가 통합되었습니다.",
		],
	},
	{
		"ver": "v2.4 (2026-12-14)",
		"title": "불가능 보스 패턴 & 기체 레벨 Lv.0~30 성장 개편",
		"lines": [
			"• 불가능 난이도 전용 +1 페이즈, 차원 추격자 소환(#26), 공허 무적 결계 & 전 기체 공용 대시 패링(#27), 공허 소멸(#28) 추가.",
			"• 기체 레벨 Lv.0~30 단일 스탯 성장·레벨업 재화/뽑기권 보상·14기체 고유 강점 특수 강화 168종 적용.",
			"• 솔로 출격 사망 시 보석 10★ 부활 및 판당 1회 무료 광고 부활 추가 (협동·대결 제외).",
		],
	},
	{
		"ver": "v2.3 (2026-12-14)",
		"title": "시작 업그레이드 4·5번(28종) & 로컬 협동 · 점수 카드",
		"lines": [
			"• 전 기체 시작 업그레이드 4번(Lv.10 해금)·5번(Lv.20 해금) 및 핵심 기체 5종 개편 완료.",
			"• 봇과 함께하는 2~4인 로컬 협동 모드(공유 필드·다운 부활·스페셜 팀 투표) 추가.",
			"• 무속성 콤보·점수 연동 카드 2종(연쇄 기세 · 점수 가속) 추가.",
		],
	},
]

static func ensure(profile: Dictionary) -> void:
	if profile.get("claimed_mails") is not Array:
		profile["claimed_mails"] = []

static func is_claimed(profile: Dictionary, mail_id: String) -> bool:
	ensure(profile)
	return mail_id in (profile["claimed_mails"] as Array)

static func rows(profile: Dictionary) -> Array[Dictionary]:
	ensure(profile)
	var out: Array[Dictionary] = []
	for m: Dictionary in MAILS:
		var copy := m.duplicate(true)
		copy["claimed"] = is_claimed(profile, String(m.id))
		out.append(copy)
	return out

static func unclaimed_count(profile: Dictionary) -> int:
	var n := 0
	for m: Dictionary in rows(profile):
		if not bool(m.claimed): n += 1
	return n

static func claim(profile: Dictionary, mail_id: String) -> Dictionary:
	ensure(profile)
	if is_claimed(profile, mail_id):
		return {"ok": false, "reason": "이미 수령한 우편입니다."}
	for m: Dictionary in MAILS:
		if String(m.id) == mail_id:
			var coins := int(m.get("coins", 0))
			var gems := int(m.get("gems", 0))
			var tickets := int(m.get("tickets", 0))
			profile["coins"] = int(profile.get("coins", 0)) + coins
			profile["gems"] = int(profile.get("gems", 0)) + gems
			profile["tickets"] = int(profile.get("tickets", 0)) + tickets
			(profile["claimed_mails"] as Array).append(mail_id)
			return {"ok": true, "coins": coins, "gems": gems, "tickets": tickets, "title": String(m.title)}
	return {"ok": false, "reason": "존재하지 않는 우편입니다."}

static func claim_all(profile: Dictionary) -> Dictionary:
	ensure(profile)
	var total_c := 0
	var total_g := 0
	var total_t := 0
	var count := 0
	for m: Dictionary in MAILS:
		var id := String(m.id)
		if not is_claimed(profile, id):
			var r := claim(profile, id)
			if bool(r.ok):
				count += 1
				total_c += int(r.coins)
				total_g += int(r.gems)
				total_t += int(r.tickets)
	return {"ok": count > 0, "count": count, "coins": total_c, "gems": total_g, "tickets": total_t}
