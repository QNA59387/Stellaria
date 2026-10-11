extends RefCounted
## Music selection only; it never touches an audio device. Port of the selection
## in reference/arcade/main.py on_update and of set_music's "same key" guard.
## run.gd owns the single AudioStreamPlayer and is silent in headless runs.
const KEYS := ["early1", "early2", "mid1", "mid2", "late1", "late2", "boss1", "boss2"]
const IDLE_KEY := "early1"
const MID_SECTOR_AT := 90.0
const LATE_SECTOR_AT := 240.0
const VARIANT_SECONDS := 60.0
# Source defaults: master 0.7 x music 0.35. Settings arrive with P6-01.
const VOLUME := 0.7 * 0.35
var key := ""
var switches := 0

static func key_for(elapsed: float, mid_boss: bool, final_boss: bool) -> String:
	if final_boss: return "boss2"
	if mid_boss: return "boss1"
	var sector := "late" if elapsed >= LATE_SECTOR_AT else ("mid" if elapsed >= MID_SECTOR_AT else "early")
	return sector + str(1 + int(elapsed / VARIANT_SECONDS) % 2)

static func key_for_state(s: RefCounted) -> String:
	# Source returns to early1 on the result screen and in the menu.
	if s.over: return IDLE_KEY
	var mid_boss := false
	var final_boss := false
	for enemy: Dictionary in s.enemies:
		if int(enemy.kind) == 13: mid_boss = true
		elif int(enemy.kind) == 14: final_boss = true
	return key_for(s.elapsed, mid_boss, final_boss)

func request(next: String) -> bool:
	# True only when the track really changes, so a caller polling every frame
	# never restarts the current track.
	if next == key or next not in KEYS: return false
	key = next
	switches += 1
	return true

static func stream_path(music_key: String) -> String:
	return "res://assets/audio/music-%s.wav" % music_key
