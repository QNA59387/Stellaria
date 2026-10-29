extends SceneTree
## Special-card audit (2026-10-29, user request): every special card alone at its full stage, every pair, and all of them together,
## each taken through apply_special as a draw would, then ten seconds of a crowded fight with level-ups and their draws. Checks
## that each reaches its cap, that no stat or the ship goes NaN/INF or negative where it must not, and that the fight goes on.
## Script errors show in the log (Run-QuietTest counts them).
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func fresh(seed_value: int) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, seed_value)
	s.apply_ship("orion")
	s.tutorial_safe = true
	return s

## Takes `card` to its full stage the way a special draw does.
func take(s: RefCounted, card: Dictionary) -> void:
	for k in int(card.cap):
		s.cards.assign([card])
		s.special_draw = true
		s.chest_choices = true
		s.special_picks = 0
		s.apply_special(0)
	s.cards.clear()
	s.special_draw = false
	s.chest_choices = false

func sane(s: RefCounted, label: String) -> void:
	var bad := []
	for key: String in s.stats:
		var v := float(s.stats[key])
		if is_nan(v) or is_inf(v): bad.append(key)
	for v: float in [float(s.hp), float(s.max_hp), float(s.shield), float(s.ult_charge), float(s.elapsed)]:
		if is_nan(v) or is_inf(v): bad.append("vital")
	check(bad.is_empty(), "%s: no NaN/INF (%s)" % [label, str(bad)])
	check(float(s.max_hp) > 0.0 and float(s.hp) >= 0.0 and float(s.shield) >= 0.0, "%s: health and shield stay valid" % label)

## Ten seconds of a crowded fight: level-ups and draws are answered at once (a level card, then the special draw's picks).
func fight(s: RefCounted, label: String) -> void:
	s.spawning = true
	var frames := 600
	for f in frames:
		if not s.cards.is_empty():
			if s.special_draw:
				s.apply_special(0) if int(s.owned.get(s.cards[0].id, 0)) < int(s.cards[0].cap) else s.apply_special(mini(1, s.cards.size() - 1))
				if s.special_draw and f % 60 == 59: s._close_draw()
			else:
				s.choose_card(0)
		if f % 120 == 0: s.xp = s.next_xp; s._check_level()
		if f % 200 == 100: s.queue_special_draw()
		s.advance_frame(1.0 / 60.0, Vector2(sin(f * 0.05), cos(f * 0.03)) * 0.7, s.player + Vector2(0, -200), true)
	check(float(s.elapsed) > 3.0, "%s: the fight ran (%.1f s)" % [label, float(s.elapsed)])
	sane(s, label)

func run() -> void:
	var probe := fresh(1)
	var specials: Array = []
	for card: Dictionary in probe.special_pool: specials.append(card)
	print("SPECIALS ", specials.size(), ": ", ", ".join(PackedStringArray(specials.map(func(c: Dictionary) -> String: return String(c.name)))))
	# Alone.
	for card: Dictionary in specials:
		var s := fresh(7)
		take(s, card)
		check(int(s.owned.get(card.id, 0)) == int(card.cap), "%s reaches its cap %d" % [card.name, int(card.cap)])
		sane(s, String(card.name))
		fight(s, String(card.name))
	# Every pair.
	for i in specials.size():
		for j in range(i + 1, specials.size()):
			var s := fresh(11 + i * 31 + j)
			take(s, specials[i]); take(s, specials[j])
			fight(s, "%s + %s" % [specials[i].name, specials[j].name])
	# All together.
	var all := fresh(99)
	for card: Dictionary in specials: take(all, card)
	fight(all, "all specials")
	for ship: String in ["flare", "splitter", "titan", "swift", "piercer"]:
		var s := fresh(5)
		s.apply_ship(ship)
		for card: Dictionary in specials: take(s, card)
		fight(s, "all specials on " + ship)
	# 선택지 확장 is in every draw until taken (user 2026-10-29); afterwards draws go on without it.
	var always := true
	for k in 50:
		var s := fresh(500 + k)
		s._open_special_chest()
		if not s.cards.any(func(c: Dictionary) -> bool: return String(c.id) == "special_choice"): always = false
	check(always, "선택지 확장 is offered in every draw until taken")
	var with_core := true
	for k in 50:
		var s := fresh(700 + k)
		s._open_special_chest()
		if not s.cards.any(func(c: Dictionary) -> bool: return String(c.id) in ["special_reroll", "special_upgrade"]): with_core = false
	check(with_core, "one of 선택 재구성 / 등급 상승 comes beside it")
	var taken := fresh(600)
	for card: Dictionary in taken.special_pool: if String(card.id) == "special_choice": take(taken, card)
	taken._open_special_chest()
	check(not taken.cards.is_empty() and not taken.cards.any(func(c: Dictionary) -> bool: return String(c.id) == "special_choice"), "once taken it no longer comes")
	print("SPECIAL_AUDIT checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
