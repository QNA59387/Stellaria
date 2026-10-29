extends RefCounted
## State of the result screen after a run: statistics pages, ID and name entry, save.
## Port of main.py prepare_result, result_action and save (logic only, no drawing).
##
## Flow: stats page -> ENTER -> identity page (5-digit ID, then name of at most 12
## characters, optional since 2026-10-29) -> ENTER saves -> stats page with the rank message -> ENTER -> menu.
const Badges = preload("res://scripts/meta/badges.gd")
const ID_LENGTH := 5
const NAME_LIMIT := 4 # 2026-10-29 (user): at most four characters, whole Korean syllables only
const SUBMIT_GUARD := 0.25 # An IME can deliver ENTER twice; only one press per 0.25 s counts.

var page := "stats"        # "stats" or "identity"
var tab := 0               # 0 badges, 1 detailed statistics
var input_stage := "id"    # "id" or "name"
var student_id := ""
var player_name := ""
var saved := false
var message := ""
var rank := 0
var run_badges: Dictionary = {}
var badge_orders: Dictionary = {}
var rows: Array = []
var last_submit := -1000.0
var counted := false # the report's figures counted up once, when it first opened

func prepare(s: RefCounted, _badges: Array = []) -> void:
	# The game uses the five event badges (user decision 2026-10-13).
	run_badges = Badges.event_run_badges(s)
	badge_orders = {}
	tab = 0

func switch_tab() -> void:
	if page == "stats": tab = 1 - tab

func set_student_id(text: String) -> String:
	# Digits only, at most five. Returns the accepted value so a text field can show it.
	if saved: return student_id
	var digits := ""
	for character: String in text:
		if character >= "0" and character <= "9": digits += character
	student_id = digits.left(ID_LENGTH)
	return student_id

func set_player_name(text: String) -> String:
	if saved: return player_name
	player_name = text.strip_edges().left(NAME_LIMIT)
	return player_name

func action(now: float, s: RefCounted, store: RefCounted, catalog: Dictionary) -> String:
	# Shared ENTER / button handler. Returns "menu" when the screen should close.
	if now - last_submit < SUBMIT_GUARD: return ""
	last_submit = now
	if page == "stats":
		if saved: return "menu"
		page = "identity"
		message = ""
	elif saved: page = "stats"
	elif input_stage == "id":
		if student_id.length() != ID_LENGTH: message = "학번은 숫자 5자리로 입력해주세요."
		elif not valid_student_id(student_id): message = "학년(1~3) · 반(01~30) · 번호(01~50) 순서의 학번을 입력해주세요."
		else:
			input_stage = "name"
			message = ""
	elif not valid_name(player_name): message = "이름은 완성된 한글 2~4자로 입력해주세요. (예: 김은찬)"
	else: save(s, store, catalog) # the name is optional (user 2026-10-29): left empty, the record shows the ID alone

	return ""

func save(s: RefCounted, store: RefCounted, catalog: Dictionary) -> bool:
	if saved: return true
	var participant := Badges.participant_name(student_id, player_name)
	rows = store.load_rows()
	badge_orders = Badges.gold_orders(run_badges, rows, participant)
	var tiers := {}
	for card: Dictionary in catalog.upgrades: tiers[card.id] = int(card.tier)
	var meta := Badges.record_meta(s, run_badges, badge_orders, tiers)
	meta.merge(preload("res://scripts/meta/shared_run_report.gd").build(s, catalog, run_badges))
	var result: Dictionary = store.save(participant, int(s.score), s.elapsed, s.run_id, meta)
	rows = result.rows
	if not result.ok:
		# The record stays unsaved and the entered ID and name are kept; ENTER tries again.
		message = String(result.error) if String(result.error) != "" else "저장 실패: 폴더 쓰기 권한 확인 후 Enter로 재시도"
		return false
	rank = 0
	for i in rows.size():
		if String(rows[i].get("id", "")) == s.run_id: rank = i + 1
	var queued := false
	var shared_note := ""
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		var app := tree.root.get_node_or_null("App")
		if app != null and app.has_method("queue_shared_score"):
			for row: Dictionary in rows:
				if String(row.get("id", "")) == s.run_id:
					queued = bool(app.call("queue_shared_score", row))
					break
			var client: Variant = app.get("shared_leaderboard")
			if client != null and client.is_enabled():
				shared_note = " · 공유 전송 대기" if queued else " · 공유 전송 보류 (랭킹에서 상태 확인)"
	message = "기록 저장 완료 · 현재 %d위%s" % [rank, shared_note]
	saved = true
	page = "stats"
	return true

## 2026-10-29 (user: "말 되는 조합만"): grade 1-3, class 01-30, number 01-50 -- 20514 is grade 2, class 05, number 14.
static func valid_student_id(id: String) -> bool:
	if id.length() != ID_LENGTH or not id.is_valid_int(): return false
	var grade := int(id.substr(0, 1))
	var room := int(id.substr(1, 2))
	var number := int(id.substr(3, 2))
	return grade >= 1 and grade <= 3 and room >= 1 and room <= 30 and number >= 1 and number <= 50

## Empty (the name is optional) or two to four whole Korean syllables: 김은찬 yes, ㄱ은찬 or 김a no.
static func valid_name(text: String) -> bool:
	var name := text.strip_edges()
	if name == "": return true
	if name.length() < 2 or name.length() > NAME_LIMIT: return false
	for k in name.length():
		var code := name.unicode_at(k)
		if code < 0xAC00 or code > 0xD7A3: return false
	return true
