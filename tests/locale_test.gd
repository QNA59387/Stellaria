extends SceneTree
## Languages (2026-12-12 user: a language setting, the region decides by default, no translations yet). Headless.
const Locale = preload("res://scripts/core/locale.gd")
const DisplaySettings = preload("res://scripts/ui/display_settings.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")

func verify() -> void:
	# No translation shipped yet: Korean (the source) only, whatever the region.
	check(Locale.available() == ["ko"], "only the source language without translations (%s)" % str(Locale.available()))
	check(Locale.resolve("auto", "en_US") == "ko" and Locale.resolve("auto", "ja_JP") == "ko", "any region falls back to Korean")
	check(Locale.label("auto").begins_with("자동 ("), "the button reads 자동 (...)")
	# A translation appears (as a .po in res://locale would): the region picks it.
	var en := Translation.new()
	en.locale = "en"
	en.add_message("게임 시작", "Start")
	TranslationServer.add_translation(en)
	var tw := Translation.new()
	tw.locale = "zh_TW"
	tw.add_message("게임 시작", "開始遊戲")
	TranslationServer.add_translation(tw)
	check(Locale.available() == ["ko", "en", "zh_TW"], "the source first, then each translation (%s)" % str(Locale.available()))
	check(Locale.resolve("auto", "en_GB") == "en", "an English region gets English")
	check(Locale.resolve("auto", "ko_KR") == "ko", "a Korean region keeps Korean")
	check(Locale.resolve("auto", "zh_HK") == "zh_TW", "the same language in another region is used")
	check(Locale.resolve("auto", "ja_JP") == "en", "a region with no translation gets English")
	check(Locale.resolve("en", "ko_KR") == "en", "a chosen language wins over the region")
	check(Locale.resolve("fr", "ko_KR") == "ko", "a chosen language that is gone falls back to the region")
	check(Locale.next("auto") == "ko" and Locale.next("ko") == "en" and Locale.next("zh_TW") == "auto", "the button cycles 자동 -> each language -> 자동")
	# Applying it translates every text with that msgid at once.
	Locale.apply("en")
	check(TranslationServer.get_locale().begins_with("en") and TranslationServer.translate("게임 시작") == "Start", "English applied: 게임 시작 -> Start")
	Locale.apply("ko")
	check(TranslationServer.translate("게임 시작") == "게임 시작", "Korean shows the source text")
	# The setting is kept, and the settings panel has the button.
	var app: Node = root.get_node("App")
	var work := OS.get_user_data_dir().path_join("locale_test_%d" % Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(work)
	app.settings_path = work.path_join("settings.json")
	app.set_language("en")
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(app.settings_path))
	check(saved is Dictionary and String(saved.get("language", "")) == "en", "settings.json keeps the language")
	app.language = "auto"
	app.load_settings()
	check(app.language == "en" and TranslationServer.get_locale().begins_with("en"), "the next start applies it")
	var column := VBoxContainer.new()
	root.add_child(column)
	DisplaySettings.resolution_buttons(column, func() -> void: pass)
	var button: Button = column.find_child("Language", true, false)
	check(button != null and button.text.contains("English"), "설정 has the 언어 button (%s)" % (button.text if button != null else "none"))
	app.set_language("auto")
	DirAccess.remove_absolute(app.settings_path)
	DirAccess.remove_absolute(work)
	print("LOCALE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
