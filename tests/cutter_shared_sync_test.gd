extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Boss = preload("res://scripts/combat/boss_flow.gd")
const Outbox = preload("res://scripts/meta/leaderboard_outbox.gd")
const Client = preload("res://scripts/meta/shared_leaderboard_client.gd")
class MockClient extends Client:
	var requests := 0
	func _send(_method: int, _route: String, _body: String = "") -> void:
		busy = true
		requests += 1
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func verify() -> void:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 10242026)
	s.mid_boss_spawned = true
	s.final_boss_spawned = true
	s.final_boss_defeated_at = 0.0
	s.rush_next = 30.0
	s.spawning = true
	var expected := [100000,100000,100000,100000,100000,110000,120000,130000,140000,150000]
	var gaps := [25,20,15,10,5,5,5,5,5,5]
	for i in expected.size():
		s.enemies.clear()
		s.elapsed = s.rush_next
		Boss.advance(s, 0.0)
		check(s.enemies.size() == 1 and s.enemies[0].hp == expected[i] and s.enemies[0].max_hp == expected[i], "scheduled HP tier %d" % (i+1))
		check(is_equal_approx(s.rush_next-s.elapsed, gaps[i]), "unchanged spawn gap %d" % (i+1))
	var previous := s.rush_spawned
	s.elapsed = s.rush_next
	while s.enemies.size() < Boss.MAX_RUSHERS: s.spawn_enemy(Vector2(100,100),26)
	Boss.advance(s,0.0)
	check(s.rush_spawned == previous, "blocked cap never consumes a health tier")
	s.enemies.clear()
	Boss.advance(s,0.0)
	check(s.enemies[0].hp == 160000, "delayed slot gets next tier exactly once")
	var direct: Dictionary = s.spawn_enemy(Vector2(100,100),26)
	check(direct.hp == 100000, "direct/codex/mini spawn base is unchanged")
	var fresh := State.new()
	check(fresh.rush_spawned == 0, "new run resets escalation")
	var a := Outbox.new("res://tests/nonexistent-sync-config.json")
	var b := Outbox.new("res://tests/nonexistent-sync-config.json")
	a.cached_rows = [{"id":"r","name":"SERVER","score":10,"time":20}]
	b.cached_rows = a.cached_rows.duplicate(true)
	a.pending = {"offline":{"id":"offline","name":"LOCAL","score":999,"time":1}}
	check(a.merged([{"id":"r","damage":777}]) == b.merged([]), "PC-local details and pending scores cannot change shared snapshot")
	check(a.pending.size() == 1, "display filtering does not discard unsent data")
	var client := MockClient.new()
	root.add_child(client)
	client.state = a
	a.enabled = true
	client.watching = true
	client._request_kind = "get"
	client._retry("offline")
	var retry_at := client.next_retry_msec
	client._process(6.0)
	check(client.requests == 0 and client.next_retry_msec == retry_at, "automatic poll cannot bypass network backoff")
	check(client.status.contains("미전송 1개") and client.status.contains("서버 기록 1개"), "unsent and cached counts are explicit")
	client.next_retry_msec = Time.get_ticks_msec()-1
	client._process(0.0)
	check(client.requests == 1, "due retry is pumped")
	client.free()
	print("CUTTER_SHARED_SYNC checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
