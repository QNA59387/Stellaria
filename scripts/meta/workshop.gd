extends RefCounted
## Overwatch Workshop-style Sandboxed Custom Mode Engine:
## - Supports Base Mode selection: "solo" (일반), "coop" (협동), "versus" (대결).
## - Global stat multipliers, Event-Condition-Action (ECA) rules, and Custom In-Game HUD Buttons.
## - Shareable Code Export & Import ("STW1:<base64-json>") with strict sanitization.

const CODE_PREFIX := "STW1:"
const MAX_RULES := 16
const MAX_BUTTONS := 6

const BASE_MODES := [
	{"id": "solo", "name": "일반 (솔로)"},
	{"id": "coop", "name": "협동 (Co-op)"},
	{"id": "versus", "name": "대결 (Versus)"},
]

const EVENTS := [
	{"id": "on_button", "name": "커스텀 버튼 클릭 시"},
	{"id": "on_kill", "name": "적 처치 시"},
	{"id": "on_hit", "name": "피격 시"},
	{"id": "on_dash", "name": "대시 시"},
	{"id": "on_ult", "name": "궁극기 사용 시"},
	{"id": "periodic", "name": "매 N초마다"},
]

const CONDITIONS := [
	{"id": "always", "name": "항상"},
	{"id": "hp_below", "name": "체력 ≤ N%"},
	{"id": "combo_ge", "name": "콤보 ≥ N"},
	{"id": "in_boss", "name": "보스전 중"},
]

const ACTIONS := [
	{"id": "heal_pct", "name": "체력 N% 회복"},
	{"id": "add_ult", "name": "궁극기 +N% 충전"},
	{"id": "grant_invuln", "name": "N초 무적 부여"},
	{"id": "shockwave", "name": "주위 폭발 (공격력 N배)"},
	{"id": "add_score", "name": "점수 +N 지급"},
	{"id": "clear_hostile", "name": "화면 적 탄환 소거"},
	{"id": "banner", "name": "HUD 알림 메시지"},
]

static func default_preset() -> Dictionary:
	return {
		"name": "커스텀 아레나",
		"base_mode": "solo",
		"coop_pilots": 2,
		"versus_mode": "1v1",
		"bot_level": "normal",
		"mods": {
			"hp_mult": 1.0,
			"atk_mult": 1.0,
			"rate_mult": 1.0,
			"speed_mult": 1.0,
			"ult_mult": 1.0,
		},
		"buttons": [
			{"id": "btn_1", "label": "⚡ 긴급 충전", "cooldown": 8.0, "color": "ffdf6b"},
		],
		"rules": [
			{"event": "on_button", "event_param": "btn_1", "condition": "always", "cond_value": 0.0, "action": "add_ult", "action_value": 35.0, "action_text": ""},
		],
	}

static func templates() -> Array[Dictionary]:
	return [
		{
			"name": "오버드라이브 아레나 (일반)",
			"base_mode": "solo", "coop_pilots": 2, "versus_mode": "1v1", "bot_level": "normal",
			"mods": {"hp_mult": 1.5, "atk_mult": 2.0, "rate_mult": 1.5, "speed_mult": 1.25, "ult_mult": 2.0},
			"buttons": [
				{"id": "btn_heal", "label": "💚 긴급 수복", "cooldown": 10.0, "color": "52f497"},
				{"id": "btn_wipe", "label": "🛡 탄막 소거", "cooldown": 12.0, "color": "7ce8ff"},
			],
			"rules": [
				{"event": "on_button", "event_param": "btn_heal", "condition": "always", "cond_value": 0.0, "action": "heal_pct", "action_value": 35.0, "action_text": ""},
				{"event": "on_button", "event_param": "btn_wipe", "condition": "always", "cond_value": 0.0, "action": "clear_hostile", "action_value": 1.0, "action_text": ""},
				{"event": "on_dash", "event_param": "", "condition": "always", "cond_value": 0.0, "action": "shockwave", "action_value": 2.5, "action_text": ""},
			],
		},
		{
			"name": "3인 협동 서바이벌 (협동)",
			"base_mode": "coop", "coop_pilots": 3, "versus_mode": "1v1", "bot_level": "normal",
			"mods": {"hp_mult": 1.2, "atk_mult": 1.3, "rate_mult": 1.2, "speed_mult": 1.1, "ult_mult": 1.5},
			"buttons": [
				{"id": "btn_nova", "label": "💥 지원 폭격", "cooldown": 15.0, "color": "ff6c90"},
			],
			"rules": [
				{"event": "on_button", "event_param": "btn_nova", "condition": "always", "cond_value": 0.0, "action": "shockwave", "action_value": 6.0, "action_text": ""},
				{"event": "on_kill", "event_param": "", "condition": "combo_ge", "cond_value": 20.0, "action": "add_ult", "action_value": 3.0, "action_text": ""},
			],
		},
		{
			"name": "초고속 1v1 대결 (대결)",
			"base_mode": "versus", "coop_pilots": 2, "versus_mode": "1v1", "bot_level": "hard",
			"mods": {"hp_mult": 1.0, "atk_mult": 1.5, "rate_mult": 1.6, "speed_mult": 1.4, "ult_mult": 1.8},
			"buttons": [
				{"id": "btn_inv", "label": "✨ 2초 무적", "cooldown": 14.0, "color": "c68cff"},
			],
			"rules": [
				{"event": "on_button", "event_param": "btn_inv", "condition": "always", "cond_value": 0.0, "action": "grant_invuln", "action_value": 2.0, "action_text": ""},
			],
		},
	]

static func sanitize(raw: Dictionary) -> Dictionary:
	var out := default_preset()
	out["name"] = String(raw.get("name", "커스텀 아레나")).strip_edges().substr(0, 28)
	if String(out.name) == "": out["name"] = "커스텀 아레나"
	var bm := String(raw.get("base_mode", "solo"))
	out["base_mode"] = bm if bm in ["solo", "coop", "versus"] else "solo"
	out["coop_pilots"] = clampi(int(raw.get("coop_pilots", 2)), 2, 4)
	var vm := String(raw.get("versus_mode", "1v1"))
	out["versus_mode"] = vm if vm in ["1v1", "3p", "4p", "2v2"] else "1v1"
	var bl := String(raw.get("bot_level", "normal"))
	out["bot_level"] = bl if bl in ["easy", "normal", "hard"] else "normal"

	var rm: Variant = raw.get("mods", {})
	if rm is Dictionary:
		var m: Dictionary = rm
		out.mods["hp_mult"] = clampf(float(m.get("hp_mult", 1.0)), 0.25, 5.0)
		out.mods["atk_mult"] = clampf(float(m.get("atk_mult", 1.0)), 0.25, 5.0)
		out.mods["rate_mult"] = clampf(float(m.get("rate_mult", 1.0)), 0.25, 4.0)
		out.mods["speed_mult"] = clampf(float(m.get("speed_mult", 1.0)), 0.5, 2.5)
		out.mods["ult_mult"] = clampf(float(m.get("ult_mult", 1.0)), 0.25, 5.0)

	var clean_btns: Array = []
	var rb: Variant = raw.get("buttons", [])
	if rb is Array:
		for b_v: Variant in (rb as Array):
			if clean_btns.size() >= MAX_BUTTONS: break
			if b_v is not Dictionary: continue
			var bd: Dictionary = b_v
			var bid := String(bd.get("id", "btn_%d" % (clean_btns.size() + 1))).strip_edges().substr(0, 16)
			if bid == "": bid = "btn_%d" % (clean_btns.size() + 1)
			clean_btns.append({
				"id": bid,
				"label": String(bd.get("label", "커스텀 버튼")).strip_edges().substr(0, 16),
				"cooldown": clampf(float(bd.get("cooldown", 8.0)), 1.0, 60.0),
				"color": String(bd.get("color", "7ce8ff")),
			})
	out["buttons"] = clean_btns

	var clean_rules: Array = []
	var rr: Variant = raw.get("rules", [])
	if rr is Array:
		for r_v: Variant in (rr as Array):
			if clean_rules.size() >= MAX_RULES: break
			if r_v is not Dictionary: continue
			var rd: Dictionary = r_v
			clean_rules.append({
				"event": String(rd.get("event", "on_kill")),
				"event_param": String(rd.get("event_param", "")),
				"condition": String(rd.get("condition", "always")),
				"cond_value": clampf(float(rd.get("cond_value", 0.0)), 0.0, 100000.0),
				"action": String(rd.get("action", "add_ult")),
				"action_value": clampf(float(rd.get("action_value", 10.0)), 0.0, 100000.0),
				"action_text": String(rd.get("action_text", "")).substr(0, 40),
			})
	out["rules"] = clean_rules
	return out

static func export_code(preset: Dictionary) -> String:
	var clean := sanitize(preset)
	var json_str := JSON.stringify(clean)
	return CODE_PREFIX + Marshalls.utf8_to_base64(json_str)

static func import_code(code: String) -> Dictionary:
	var trimmed := code.strip_edges()
	if not trimmed.begins_with(CODE_PREFIX):
		return {"ok": false, "preset": {}, "reason": "올바른 스텔라리아 워크샵 코드(STW1:...)가 아닙니다."}
	var payload := trimmed.substr(CODE_PREFIX.length())
	var decoded := Marshalls.base64_to_utf8(payload)
	if decoded == "":
		return {"ok": false, "preset": {}, "reason": "코드 디코딩에 실패했습니다."}
	var parsed: Variant = JSON.parse_string(decoded)
	if parsed is not Dictionary:
		return {"ok": false, "preset": {}, "reason": "코드 형식이 손상되었습니다."}
	return {"ok": true, "preset": sanitize(parsed as Dictionary), "reason": ""}

## Applies global Workshop stat multipliers onto a RunState once at run start.
static func apply_to_state(state: RefCounted, preset: Dictionary) -> void:
	if preset.is_empty(): return
	var clean := sanitize(preset)
	var m: Dictionary = clean.mods
	var hp_m := float(m.get("hp_mult", 1.0))
	if absf(hp_m - 1.0) > 0.001:
		state.max_hp = maxf(10.0, float(state.max_hp) * hp_m)
		state.hp = float(state.max_hp)
	var atk_m := float(m.get("atk_mult", 1.0))
	if absf(atk_m - 1.0) > 0.001:
		state.stats["damage"] = float(state.stat("damage")) + (atk_m - 1.0)
	var rate_m := float(m.get("rate_mult", 1.0))
	if absf(rate_m - 1.0) > 0.001:
		state.stats["rate"] = float(state.stat("rate")) + (rate_m - 1.0)
	var spd_m := float(m.get("speed_mult", 1.0))
	if absf(spd_m - 1.0) > 0.001:
		state.stats["speed"] = float(state.stat("speed")) + (spd_m - 1.0)
	var ult_m := float(m.get("ult_mult", 1.0))
	if absf(ult_m - 1.0) > 0.001:
		state.stats["ult_gain"] = float(state.stat("ult_gain")) + (ult_m - 1.0)

static func check_condition(state: RefCounted, rule: Dictionary) -> bool:
	var cond := String(rule.get("condition", "always"))
	var val := float(rule.get("cond_value", 0.0))
	if cond == "always": return true
	if cond == "hp_below":
		return float(state.hp) / maxf(1.0, float(state.max_hp)) * 100.0 <= val
	if cond == "combo_ge":
		return int(state.combo) >= int(val)
	if cond == "in_boss":
		return not state.BossFlow.current(state).is_empty()
	return true

static func execute_action(state: RefCounted, rule: Dictionary) -> String:
	var act := String(rule.get("action", ""))
	var val := float(rule.get("action_value", 0.0))
	if act == "heal_pct":
		state.heal(float(state.max_hp) * clampf(val, 0.0, 100.0) * 0.01)
		state.feedback.emit("heal", state.player)
		return "체력 +%.0f%% 회복" % val
	if act == "add_ult":
		state.add_ult(val)
		return "궁극기 +%.0f%%" % val
	if act == "grant_invuln":
		state.invincible = maxf(float(state.invincible), clampf(val, 0.1, 15.0))
		state.feedback.emit("phase", state.player)
		return "%.1f초 무적" % val
	if act == "shockwave":
		var dmg := float(state.attack_damage()) * maxf(0.5, val)
		state.effect.emit("ultimate", state.player, Vector2.ZERO, 260.0)
		for e: Dictionary in state.enemies.duplicate():
			if float(e.hp) <= 0.0: continue
			if Vector2(state.player).distance_to(Vector2(e.pos)) <= 260.0 + float(e.radius):
				state.Effects.hit(state, "ult", e, dmg, true, false, "")
		return "충격파 발동!"
	if act == "add_score":
		state.add_score(int(round(val)))
		return "+%d 점수" % int(round(val))
	if act == "clear_hostile":
		state.hostile.clear()
		state.feedback.emit("phase", state.player)
		return "적 탄환 소거!"
	if act == "banner":
		return String(rule.get("action_text", "워크샵 이벤트 발동!"))
	return ""
