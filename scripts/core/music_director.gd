extends RefCounted
## Music selection only; it never touches an audio device. Port of the selection
## in reference/arcade/main.py on_update and of set_music's "same key" guard.
## run.gd owns the single AudioStreamPlayer and is silent in headless runs.
const KEYS := ["early1", "early2", "mid1", "mid2", "late1", "late2", "pause", "lobby", "christmas", "versus", "boss1", "boss2", "boss1_p2", "boss2_p2", "boss2_p3", "boss2_awake", "boss_impossible"]
## The user-selected normal track is intentionally shared by every ordinary
## sector.  The final boss's awakening continues phase 3: there are exactly
## three authored boss movements, not a surprise fourth musical identity.
const STREAM_ALIASES := {
	"early1": "gameplay", "early2": "gameplay",
	"mid1": "gameplay", "mid2": "gameplay",
	"late1": "gameplay", "late2": "gameplay",
	# A quieter legacy movement is reserved for the menu and ESC pause screen.
	"pause": "early1",
	"boss2_awake": "boss2_p3",
}
## A track per boss phase (user request 2026-10-22): mid boss 1 / 2, final boss 1 / 2 / evolved / awakened. A phase whose file is not made
## yet plays its boss's base track (`stream_path` falls back), so the selection already works before the music exists.
const BOSS_FALLBACK := {
	"boss1_p2": "boss1", "boss2_p2": "boss2", "boss2_p3": "boss2", "boss2_awake": "boss2",
	"boss_impossible": "boss2", "lobby": "early1", "christmas": "early1", "versus": "gameplay",
}
const IDLE_KEY := "early1"
const MID_SECTOR_AT := 90.0
const LATE_SECTOR_AT := 240.0
const VARIANT_SECONDS := 60.0
# Source defaults: master 0.7 x music 0.35. Settings arrive with P6-01.
const VOLUME := 0.7 * 0.28

static func path_gain(path: String) -> float:
	# The first-page boss remains present, but sits just below the second-page boss mix.
	return 0.90 if path.contains("music-boss1") else 1.0
var key := ""
var switches := 0

static func key_for(elapsed: float, mid_boss: bool, final_boss: bool) -> String:
	if final_boss: return "boss2"
	if mid_boss: return "boss1"
	var sector := "late" if elapsed >= LATE_SECTOR_AT else ("mid" if elapsed >= MID_SECTOR_AT else "early")
	return sector + str(1 + int(elapsed / VARIANT_SECONDS) % 2)

static func key_for_lobby(profile: Dictionary) -> String:
	if String(profile.get("active_theme", "default")) == "christmas_eve":
		return "christmas"
	return "lobby"

static func key_for_state(s: RefCounted) -> String:
	# Source returns to early1 on the result screen and in the menu.
	if s.over: return IDLE_KEY
	if s.paused: return "pause"
	for enemy: Dictionary in s.enemies:
		if int(enemy.kind) == 13: return "boss1" if int(enemy.get("phase", 1)) < 2 else "boss1_p2"
		if int(enemy.kind) == 14:
			if String(s.get("difficulty_id")) == "impossible" and (bool(enemy.get("evolved", false)) or bool(enemy.get("awakened", false))):
				return "boss_impossible"
			if bool(enemy.get("awakened", false)): return "boss2_awake"
			if bool(enemy.get("evolved", false)): return "boss2_p3"
			return "boss2" if int(enemy.get("phase", 1)) < 2 else "boss2_p2"
	if String(s.get("match_mode")) == "versus": return "versus"
	return key_for(s.elapsed, false, false)

func request(next: String) -> bool:
	# True only when the track really changes, so a caller polling every frame
	# never restarts the current track.
	if next == key or next not in KEYS: return false
	key = next
	switches += 1
	return true

static func stream_path(music_key: String) -> String:
	var stream_key := String(STREAM_ALIASES.get(music_key, music_key))
	var path := "res://assets/audio/music-%s.wav" % stream_key
	if BOSS_FALLBACK.has(music_key) and not ResourceLoader.exists(path): return "res://assets/audio/music-%s.wav" % String(BOSS_FALLBACK[music_key])
	return path
