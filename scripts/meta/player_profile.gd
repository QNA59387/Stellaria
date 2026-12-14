extends RefCounted
## Player Profile Cosmetics & Lifetime Statistics:
## - Tracks cumulative career stats (lifetime coins, gems, kills, runs, best score, best time).
## - Overwatch Competitive Drive-style Nameplate / Gradient Name Colors (gem-purchasable).
## - Simple Profile Card Frames (color/accent shells ready for future visual polish).
## - Local Friends & Party state shell ready for online backend hookup.

const NAME_STYLES := [
	{"id": "plain_white", "name": "기본 화이트", "gems": 0, "c1": Color("ffffff"), "c2": Color("d8e2ff"), "drive": false, "desc": "깔끔한 기본 조종사 닉네임 스타일."},
	{"id": "cyber_cyan", "name": "네온 시안", "gems": 50, "c1": Color("40dfe8"), "c2": Color("40dfe8"), "drive": false, "desc": "선명한 사이버 네온 시안 단색 닉네임."},
	{"id": "solar_amber", "name": "솔라 골드", "gems": 60, "c1": Color("ffdf6b"), "c2": Color("ff9248"), "drive": false, "desc": "항성의 빛을 담은 골드-앰버 그라데이션."},
	{"id": "drive_neon", "name": "✦ 드라이브: 네온 펄스", "gems": 110, "c1": Color("58f0ff"), "c2": Color("c66cff"), "drive": true, "bg": Color("181038"), "desc": "경쟁전 드라이브 스타일! 시안↔바이올렛 네온 배너와 그라데이션 이름."},
	{"id": "drive_crimson", "name": "✦ 드라이브: 블러드 이클립스", "gems": 140, "c1": Color("ff5c77"), "c2": Color("ffbe47"), "drive": true, "bg": Color("330c18"), "desc": "붉은 일식 오라가 감도는 그라데이션 드라이브 네임플레이트."},
	{"id": "drive_aurora", "name": "✦ 드라이브: 오로라 프리즘", "gems": 160, "c1": Color("52f497"), "c2": Color("5cc8ff"), "drive": true, "bg": Color("0c292b"), "desc": "에메랄드↔아이스 블루 프리즘이 빛나는 최상위 드라이브."},
	{"id": "drive_christmas", "name": "✦ 드라이브: 크리스마스 홀리", "gems": 120, "c1": Color("ff5768"), "c2": Color("7dffb0"), "drive": true, "bg": Color("172e21"), "desc": "크리스마스 시즌 한정 레드↔에메랄드 축제 드라이브 네임플레이트!"},
	{"id": "drive_pro_eclipse", "name": "👑 드라이브: 크라운 이클립스", "gems": 9999, "c1": Color("ffdf6b"), "c2": Color("c46bff"), "drive": true, "bg": Color("240b36"), "desc": "프로 시즌 패스 티어 20 전용! 황금빛 일식과 로열 퍼플 오라의 최상위 드라이브."},
]

const PROFILE_CARDS := [
	{"id": "card_default", "name": "기본 성간 카드", "gems": 0, "bg": Color("161334"), "border": Color("6a78b8"), "desc": "기본 조종사 프로필 카드 틀."},
	{"id": "card_cyan", "name": "네뷸라 블루 카드", "gems": 45, "bg": Color("0c2338"), "border": Color("40dfe8"), "desc": "깊은 성운 시안 컬러 프로필 카드."},
	{"id": "card_gold", "name": "로열 골드 카드", "gems": 80, "bg": Color("2a1f0f"), "border": Color("ffcf5c"), "desc": "황금 테두리가 돋보이는 프리미엄 프로필 카드."},
	{"id": "card_crimson", "name": "크림슨 에이스 카드", "gems": 80, "bg": Color("2e0e19"), "border": Color("ff5c77"), "desc": "강렬한 크림슨 레드 프로필 카드."},
	{"id": "card_emerald", "name": "에메랄드 매트릭스 카드", "gems": 70, "bg": Color("0b261e"), "border": Color("52f497"), "desc": "네온 에메랄드 컬러 프로필 카드."},
	{"id": "card_christmas", "name": "🎄 윈터 페스티벌 카드", "gems": 90, "bg": Color("112922"), "border": Color("ffdf6b"), "desc": "눈꽃 포인트가 어우러진 크리스마스 프로필 카드."},
	{"id": "card_pro_celestial", "name": "👑 셀레스티얼 프로 카드", "gems": 9999, "bg": Color("220d35"), "border": Color("ffdf6b"), "desc": "프로 시즌 패스 티어 10 전용! 로열 퍼플과 찬란한 골드 프레임의 프로 전용 카드."},
]

static func ensure(profile: Dictionary) -> Dictionary:
	var c: Variant = profile.get("cosmetics")
	if c is not Dictionary:
		c = {}
		profile["cosmetics"] = c
	var cos: Dictionary = c
	if String(cos.get("nickname", "")).strip_edges() == "":
		cos["nickname"] = "조종사"
	if cos.get("owned_name_styles") is not Array:
		cos["owned_name_styles"] = ["plain_white"]
	if String(cos.get("active_name_style", "")) == "":
		cos["active_name_style"] = "plain_white"
	if cos.get("owned_cards") is not Array:
		cos["owned_cards"] = ["card_default"]
	if String(cos.get("active_card", "")) == "":
		cos["active_card"] = "card_default"

	var st: Variant = profile.get("career_stats")
	if st is not Dictionary:
		st = {}
		profile["career_stats"] = st
	var stats: Dictionary = st
	for k: String in ["lifetime_coins", "lifetime_gems", "lifetime_kills", "lifetime_runs", "best_score", "best_time_sec"]:
		if not stats.has(k): stats[k] = 0

	var soc: Variant = profile.get("social")
	if soc is not Dictionary:
		soc = {"friends": [], "party": []}
		profile["social"] = soc
	if (soc as Dictionary).get("friends") is not Array: (soc as Dictionary)["friends"] = []
	if (soc as Dictionary).get("party") is not Array: (soc as Dictionary)["party"] = []
	return cos

static func record_run(profile: Dictionary, state: Variant, earned_coins: int, earned_gems: int) -> void:
	ensure(profile)
	var stats: Dictionary = profile["career_stats"]
	stats["lifetime_coins"] = int(stats.get("lifetime_coins", 0)) + maxi(0, earned_coins)
	stats["lifetime_gems"] = int(stats.get("lifetime_gems", 0)) + maxi(0, earned_gems)
	stats["lifetime_kills"] = int(stats.get("lifetime_kills", 0)) + maxi(0, int(state.get("kills")))
	stats["lifetime_runs"] = int(stats.get("lifetime_runs", 0)) + 1
	stats["best_score"] = maxi(int(stats.get("best_score", 0)), int(state.get("score")))
	stats["best_time_sec"] = maxi(int(stats.get("best_time_sec", 0)), int(round(float(state.get("elapsed")))))

static func name_style_by_id(id: String) -> Dictionary:
	for s: Dictionary in NAME_STYLES:
		if String(s.id) == id: return s
	return NAME_STYLES[0]

static func active_name_style(profile: Dictionary) -> Dictionary:
	var cos := ensure(profile)
	return name_style_by_id(String(cos.get("active_name_style", "plain_white")))

static func card_by_id(id: String) -> Dictionary:
	for c: Dictionary in PROFILE_CARDS:
		if String(c.id) == id: return c
	return PROFILE_CARDS[0]

static func active_card(profile: Dictionary) -> Dictionary:
	var cos := ensure(profile)
	return card_by_id(String(cos.get("active_card", "card_default")))

static func owns_name_style(profile: Dictionary, id: String) -> bool:
	var cos := ensure(profile)
	var item := name_style_by_id(id)
	if int(item.gems) <= 0: return true
	return String(item.id) in (cos.owned_name_styles as Array)

static func owns_card(profile: Dictionary, id: String) -> bool:
	var cos := ensure(profile)
	var item := card_by_id(id)
	if int(item.gems) <= 0: return true
	return String(item.id) in (cos.owned_cards as Array)

static func buy_or_equip_name_style(profile: Dictionary, id: String) -> Dictionary:
	var cos := ensure(profile)
	var item := name_style_by_id(id)
	var sid := String(item.id)
	if owns_name_style(profile, sid):
		cos["active_name_style"] = sid
		return {"ok": true, "cost": 0, "reason": ""}
	var cost := int(item.gems)
	if int(profile.get("gems", 0)) < cost:
		return {"ok": false, "cost": cost, "reason": "보석이 부족합니다."}
	profile["gems"] = int(profile.get("gems", 0)) - cost
	(cos.owned_name_styles as Array).append(sid)
	cos["active_name_style"] = sid
	return {"ok": true, "cost": cost, "reason": ""}

static func buy_or_equip_card(profile: Dictionary, id: String) -> Dictionary:
	var cos := ensure(profile)
	var item := card_by_id(id)
	var cid := String(item.id)
	if owns_card(profile, cid):
		cos["active_card"] = cid
		return {"ok": true, "cost": 0, "reason": ""}
	var cost := int(item.gems)
	if int(profile.get("gems", 0)) < cost:
		return {"ok": false, "cost": cost, "reason": "보석이 부족합니다."}
	profile["gems"] = int(profile.get("gems", 0)) - cost
	(cos.owned_cards as Array).append(cid)
	cos["active_card"] = cid
	return {"ok": true, "cost": cost, "reason": ""}

static func set_nickname(profile: Dictionary, raw_name: String) -> String:
	var cos := ensure(profile)
	var clean := raw_name.strip_edges().substr(0, 14)
	if clean == "": clean = "조종사"
	cos["nickname"] = clean
	return clean

static func add_friend(profile: Dictionary, friend_tag: String) -> Dictionary:
	ensure(profile)
	var clean := friend_tag.strip_edges().substr(0, 18)
	if clean == "": return {"ok": false, "reason": "친구 닉네임이나 태그를 입력하세요."}
	var list: Array = profile.social.friends
	for f: Variant in list:
		if f is Dictionary and String((f as Dictionary).get("tag", "")) == clean:
			return {"ok": false, "reason": "이미 친구 목록에 등록되어 있습니다."}
	list.append({"tag": clean, "status": "오프라인 (온라인 연동 대기)", "ship": "orion"})
	return {"ok": true, "reason": ""}

static func remove_friend(profile: Dictionary, friend_tag: String) -> void:
	ensure(profile)
	var list: Array = profile.social.friends
	for i in range(list.size() - 1, -1, -1):
		if list[i] is Dictionary and String((list[i] as Dictionary).get("tag", "")) == friend_tag:
			list.remove_at(i)
	var party: Array = profile.social.party
	party.erase(friend_tag)

static func toggle_party_member(profile: Dictionary, friend_tag: String) -> Dictionary:
	ensure(profile)
	var party: Array = profile.social.party
	if friend_tag in party:
		party.erase(friend_tag)
		return {"ok": true, "in_party": false, "reason": ""}
	if party.size() >= 3:
		return {"ok": false, "in_party": false, "reason": "파티는 본인 포함 최대 4인까지 가능합니다."}
	party.append(friend_tag)
	return {"ok": true, "in_party": true, "reason": ""}

## Rich BBCode for rendering gradient / Drive-style player names for any nickname + style ID.
static func styled_name_for(nickname: String, style_id: String) -> String:
	var nick := nickname if nickname != "" else "조종사"
	var st := name_style_by_id(style_id)
	var c1: Color = st.c1
	var c2: Color = st.c2
	var out := ""
	var n := maxi(1, nick.length())
	for i in nick.length():
		var t := float(i) / float(maxi(1, n - 1)) if n > 1 else 0.0
		var col := c1.lerp(c2, t)
		out += "[color=#%s]%s[/color]" % [col.to_html(false), nick.substr(i, 1)]
	return out

## Rich BBCode for rendering gradient / Drive-style player names in Profile & Chat.
static func styled_name_bbcode(profile: Dictionary) -> String:
	var cos := ensure(profile)
	var nick := String(cos.get("nickname", "조종사"))
	var st := active_name_style(profile)
	return styled_name_for(nick, String(st.id))
