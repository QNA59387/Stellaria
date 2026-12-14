extends SceneTree
## 2026-10-18: the ESC panel's codex pages. Seven tabs; list on the left, page on the right; meteor pictures from the game's own world drawing;
## buffs and cards with their colours; the odds as bars; coloured numbers in the text.
const BossFlow = preload("res://scripts/combat/boss_flow.gd")
const State = preload("res://scripts/core/run_state.gd")
const Info = preload("res://scripts/ui/info_panel.gd")
const PanelView = preload("res://scripts/ui/panel_view.gd")
const CodexData = preload("res://scripts/ui/codex_data.gd")
const Rich = preload("res://scripts/ui/rich.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func view_of(s: RefCounted, found: Dictionary) -> Array:
	var catalog: Dictionary = root.get_node("App").source_catalog
	var panel := PanelView.new()
	panel.setup(s, catalog, found, true)
	var column := VBoxContainer.new()
	var centre := CenterContainer.new()
	var screen := PanelContainer.new()
	root.add_child(screen)
	screen.add_child(centre)
	centre.add_child(column)
	return [panel, column, screen]

func verify() -> void:
	var catalog: Dictionary = root.get_node("App").source_catalog
	var s := State.new()
	s.setup(catalog, 5)
	s.spawning = false
	# --- Tabs and text helpers.
	check(Info.TABS == ["일시정지", "현재 스탯", "보유 카드", "카드", "운석", "버프", "뽑기 확률", "화면 설정", "소리 설정", "조작"], "ten tabs: no combo, badge or perk; player-facing card-list tabs say 카드")
	var marked := Rich.markup("체력 +15%, 10초 동안 *관통* 3발")
	check(marked.contains("[color=#ffd36b]+15%[/color]") and marked.contains("[color=#ffd36b]10초[/color]") and marked.contains("[b][color=#7ee8ff]") and marked.contains("[color=#ffd36b]3발[/color]"), "numbers with their unit turn gold and *words* turn bold")
	check(not Rich.markup("가나다 라마바").replace(char(0x2060), "").contains(char(0x2060)) and Rich.markup("가나다").contains(char(0x2060)), "Korean words are glued so lines break at spaces only")
	# --- Meteor order and numbers.
	var order := CodexData.order(catalog.meteors)
	check(not order.has(3) and not order.has(11) and not order.has(12) and order.size() == catalog.meteors.size() - 3, "the split, accelerating and explosive meteors are not listed")
	var all_described := true
	for id in order:
		if CodexData.text_of(id) == "": all_described = false
	check(all_described, "every listed meteor has a description")
	check(is_equal_approx(CodexData.health_of(catalog.meteors[13]), BossFlow.MID_BOSS_HEALTH) and is_equal_approx(CodexData.health_of(catalog.meteors[14]), BossFlow.FINAL_BOSS_HEALTH + BossFlow.EVOLVED_HEALTH) and is_equal_approx(CodexData.health_of(catalog.meteors[0]), 24.0), "base health matches the current catalogue and fixed boss rules")
	# --- Meteor codex: names only, ??? until discovered, the page of a known one.
	var made := view_of(s, {0: true, 20: true})
	var panel: RefCounted = made[0]
	panel.fill(made[1], Info.METEORS)
	await process_frame
	var book: Control = panel.book
	check(book != null and book.entries.size() == order.size() and book.buttons.size() == order.size(), "one list button per meteor")
	var unknown: int = book.entries.filter(func(e: Dictionary) -> bool: return e.name == "???").size()
	check(unknown == order.size() - 2 and book.buttons[0].text == "중형" and book.buttons[1].text == "???", "undiscovered meteors read ???")
	check(made[1].get_child_count() == 4 and made[1].find_child("MeteorCodexScroll", true, false) != null, "the column keeps four children")
	var text: String = book.page_text()
	check(text.contains("중형") and text.contains("체력") and text.contains("접촉 피해") and text.contains("플레이어 쪽으로"), "the page of a known meteor has its name, numbers and skills")
	check(book.preview != null and book.preview.world != null and book.preview.enemy.kind == 0, "the page has a picture of the meteor")
	# The 1128 admin mode and its test summons are gone (2026-12-11 user).
	book.select(0)
	check(not book.page_text().contains("테스트 소환"), "no test summons in the codex")
	book.buttons[1].emit_signal("pressed")
	await process_frame
	check(book.selected == 1 and book.page_text().contains("???") and book.preview == null, "a locked meteor shows ??? and no picture")
	book.select_id(20)
	await process_frame
	await process_frame
	var turn_before := float(book.preview.enemy.rotation)
	for i in 10: await process_frame
	check(float(book.preview.enemy.rotation) > turn_before and book.preview.state.elapsed > 0.0, "the meteor in the picture turns slowly")
	# Every meteor can be shown without an error and with a world drawing it.
	var all_ok := true
	var every := view_of(s, {})
	for id in order: every[0].discovered[id] = true
	every[0].fill(every[1], Info.METEORS)
	for id in order:
		every[0].book.select_id(id)
		await process_frame
		var shown: Control = every[0].book.preview
		if shown == null or shown.world == null or int(shown.enemy.kind) != id: all_ok = false
	check(all_ok, "all %d meteors can be pictured" % order.size())
	# Keyboard focus walks through the list and selects.
	every[0].book.buttons[3].grab_focus()
	await process_frame
	check(every[0].book.selected == 3, "focusing a list entry selects it")
	# --- Buffs.
	var buffs := view_of(s, {})
	buffs[0].fill(buffs[1], Info.BUFFS)
	check(buffs[0].book.entries.size() == 8 and buffs[0].book.page_text().contains("폭발") and buffs[0].book.find_child("BuffPreview", true, false) != null, "eight buffs with the orb (and no name under it) on the page")
	buffs[0].book.select(5)
	check(buffs[0].book.page_text().contains("관통") and buffs[0].book.page_text().contains("14초"), "the page of a buff has its effect")
	# --- Cards: the catalogue lists every card, the owned tab only the owned ones; the page has rarity and description.
	var cards := view_of(s, {})
	cards[0].fill(cards[1], Info.CARDS)
	# Since 2026-10-20 the catalogue also lists the attribute card lines, the special grade and the perks.
	var perk_count := 0
	var codex_pairs: Dictionary = s.Synergy.pairs_for(String(s.ship_id))
	for level: int in codex_pairs: perk_count += (codex_pairs[level] as Array).size()
	var line_card_count := 0
	for line: Dictionary in s.CardLines.LINES: line_card_count += (line.values as Array).size()
	check(cards[0].book.entries.size() == s.pool.size() + line_card_count + s.special_pool.size() + perk_count, "the card codex lists every ordinary card, every line rarity, special and perk")
	# The perks are the ship's own (P3-06); 팬텀's own first perk is not called the same for every ship, 궁극 가속 is.
	var ph := State.new()
	ph.setup(catalog, 5)
	ph.apply_ship("phantom")
	ph.spawning = false
	var ph_cards := view_of(ph, {})
	ph_cards[0].fill(ph_cards[1], Info.CARDS)
	var ph_pages := {}
	for i in ph_cards[0].book.entries.size():
		var ph_entry: Dictionary = ph_cards[0].book.entries[i]
		if not ph_entry.has("perk"): continue
		ph_cards[0].book.select(i)
		ph_pages[String(ph_entry.perk.id)] = ph_cards[0].book.page_text()
	check(ph_pages.has("perk_phantom_reach") and ph_pages.has("perk_phantom_ghost") and not ph_pages.has("perk_boomerang"), "팬텀's codex lists its own perks (%s)" % [ph_pages.keys()])
	check(String(ph_pages.get("perk_phantom_reach", "")).contains("기체마다 다릅니다") and String(ph_pages.get("perk_parry", "")).contains("모든 기체에 같습니다"), "팬텀's own first perk is its own, 궁극 가속 is everyone's")
	ph_cards[2].queue_free()
	var common: Dictionary = cards[0].book.entries[0]
	check(int(common.tier) == 0 and cards[0].book.page_text().contains(String(common.card.description).substr(0, 4)), "the first card is a common one and its page reads its effect")
	var owned_state := State.new()
	owned_state.setup(catalog, 5)
	var first_card: Dictionary = Info.sorted_cards(owned_state)[0]
	owned_state.owned[first_card.id] = 2
	var mine := view_of(owned_state, {})
	mine[0].fill(mine[1], Info.OWNED)
	check(mine[0].book.entries.size() == 1 and mine[0].book.entries[0].count == 2 and mine[0].book.page_text().contains("2 / "), "the owned tab lists the owned cards with their stages")
	var none := view_of(s, {})
	none[0].fill(none[1], Info.OWNED)
	check(none[0].book.entries.is_empty() and none[0].book.page_text().contains("아직 획득한 카드가 없습니다."), "an empty inventory says so")
	# --- Odds as bars.
	var odds := view_of(s, {})
	odds[0].fill(odds[1], Info.ODDS)
	var bars: Array = odds[1].find_children("*", "Control", true, false).filter(func(c: Control) -> bool: return c.get_script() != null and String(c.get_script().resource_path).ends_with("odds_bar.gd"))
	check(bars.size() == 7 + s.CardLines.GROUPS.size() and odds[1].find_child("PanelScroll", true, false) != null, "seven rarity bars and %d attribute bars (중력/그림자 included)" % s.CardLines.GROUPS.size())
	var total := 0.0
	for k in 7: total += float(bars[k].share)
	check(float(bars[0].share) > 0.0 and total > 1.0, "the bars carry the shares")
	# --- The first tab shows the run.
	var pause := view_of(s, {})
	pause[0].fill(pause[1], Info.PAUSE)
	check(pause[1].find_child("PauseSummary", true, false) != null and pause[1].get_child_count() == 4, "the pause tab has the run tiles and the key legend")
	# --- 2026-10-21: search and grade filter on the meteor and card tabs; the damage record on the pause tab.
	var finder := view_of(s, {0: true, 1: true, 2: true, 13: true})
	finder[0].fill(finder[1], Info.METEORS)
	await process_frame
	var meteor_book: Control = finder[0].book
	check(meteor_book.search != null and meteor_book.filter_button != null and meteor_book.grade_checks.size() == 3 and meteor_book.attr_checks.is_empty(), "the meteor tab has a search box and a fold-out filter (일반 / 특수 / 보스)")
	meteor_book.set_filter(["보스"])
	check(meteor_book.entries.size() == 2 and meteor_book.entries.all(func(e: Dictionary) -> bool: return int(e.id) in [13, 14]), "the boss filter lists the two bosses")
	meteor_book.set_filter([]); meteor_book.search.text = "대형"; meteor_book._apply_filter()
	check(meteor_book.entries.size() == 1 and String(meteor_book.entries[0].name) == "대형", "the search finds a meteor by name")
	var card_view := view_of(s, {})
	card_view[0].fill(card_view[1], Info.CARDS)
	await process_frame
	var card_book: Control = card_view[0].book
	card_book.set_filter(["레어"])
	check(card_book.entries.any(func(e: Dictionary) -> bool: return e.has("line")), "attribute cards are ordinary cards: any rarity filter keeps them (2026-10-24)")
	check(card_book.attr_checks.is_empty(), "upgrade codex exposes rarity filters only")
	card_book.set_filter([]); card_book.search.text = "화염"; card_book._apply_filter()
	check(not card_book.entries.is_empty() and card_book.entries.all(func(e: Dictionary) -> bool: return card_book._words(e).contains("화염")), "the search finds cards by attribute")
	card_book.search.text = "없는카드이름"; card_book._apply_filter()
	check(card_book.entries.is_empty() and card_book.page_text().contains("찾는 항목이 없습니다"), "no match says so")
	var hit_state := State.new()
	hit_state.setup(catalog, 6)
	var rock: Dictionary = hit_state.spawn_enemy(Vector2(500, 300), 2)
	rock.hp = 1.0e6; rock.max_hp = 1.0e6
	hit_state.Effects.damage(hit_state, rock, 30.0)
	hit_state.Effects.hit(hit_state, "orbit", rock, 50.0)
	hit_state.Effects.hit(hit_state, "orbit", rock, 20.0)
	hit_state.Effects.hit(hit_state, "drone", rock, 10.0)
	var DamageBook: GDScript = load("res://scripts/ui/damage_book.gd")
	var groups: Array = DamageBook.groups(hit_state)
	check(groups.size() == 2 and String(groups[0].attr) == "소환" and is_equal_approx(float(groups[0].total), 80.0) and groups[0].cards.size() == 2 and String(groups[1].attr) == "무속성" and String(groups[1].cards[0].name) == "주포 사격", "damage is booked per source, summons under 소환 (orbit 70 as one entry, drone 10), the gun under 무속성")
	var record := view_of(hit_state, {})
	record[0].fill(record[1], Info.PAUSE)
	await process_frame
	var report: Control = record[1].find_child("DamageReport", true, false)
	check(report != null and report.list.get_child_count() == 2, "the pause tab shows the record with one row per attribute")
	report.toggle("소환")
	check(report.list.get_child_count() == 4, "opening 소환 lists its two cards")
	for entry: Array in [finder, card_view, record]: entry[2].queue_free()
	for entry: Array in [made, every, buffs, cards, mine, none, odds, pause]: entry[2].queue_free()
	await process_frame
	print("CODEX_BOOK checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
