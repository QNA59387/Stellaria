extends RefCounted
## State of the result screen after a run: statistics pages, nickname entry, save.
## Port of main.py prepare_result, result_action and save (logic only, no drawing).
##
## Flow: stats page -> ENTER -> identity page (nickname) -> ENTER saves -> stats page with the rank message -> ENTER -> menu.
## P0-03 (MASTER_PLAN_V2): the school event's five-digit student ID step is gone; the release game asks for a nickname only,
## and the nickname is required because it is now the only thing that tells two players apart in the ranking.
const Badges = preload("res://scripts/meta/badges.gd")
const NAME_LIMIT := 12 # Korean syllables, English letters, and digits allowed (2..12 chars)
const NAME_RULE := "닉네임은 한글·영어·숫자 2~12자로 입력해주세요. (예: 별사냥01, Star7)"
const SUBMIT_GUARD := 0.25 # An IME can deliver ENTER twice; only one press per 0.25 s counts.

var page := "stats"        # "stats" or "identity"
var tab := 0               # 0 badges, 1 detailed statistics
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
	elif not valid_name(player_name): message = NAME_RULE
	else: save(s, store, catalog)

	return ""

func save(s: RefCounted, store: RefCounted, catalog: Dictionary) -> bool:
	if saved: return true
	var participant := player_name.strip_edges()
	rows = store.load_rows()
	badge_orders = Badges.gold_orders(run_badges, rows, participant)
	var tiers := {}
	for card: Dictionary in catalog.upgrades: tiers[card.id] = int(card.tier)
	var meta := Badges.record_meta(s, run_badges, badge_orders, tiers)
	meta.merge(preload("res://scripts/meta/shared_run_report.gd").build(s, catalog, run_badges))
	var result: Dictionary = store.save(participant, int(s.score), s.elapsed, s.run_id, meta)
	rows = result.rows
	if not result.ok:
		# The record stays unsaved and the entered nickname is kept; ENTER tries again.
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

## Two to twelve characters: completed Korean syllables (가..힣), English letters (A-Z, a-z), or digits (0-9).
static func valid_name(text: String) -> bool:
	var name := text.strip_edges()
	if name.length() < 2 or name.length() > NAME_LIMIT: return false
	for k in name.length():
		var code := name.unicode_at(k)
		var is_kor := code >= 0xAC00 and code <= 0xD7A3
		var is_eng := (code >= 0x41 and code <= 0x5A) or (code >= 0x61 and code <= 0x7A)
		var is_num := code >= 0x30 and code <= 0x39
		if not (is_kor or is_eng or is_num): return false
	return true
