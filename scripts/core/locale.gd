extends RefCounted
## Languages (2026-12-12 user: "언어 변경도 설정해서 할 수 있게 하고 현재 설정 지역에 따라 언어 적용되게 ... 언어를 제작하지는 말고
## 기능만"). The game is written in Korean, so Korean is the source language: a text with no translation shows as written.
##
## A language is added by putting `<locale>.po` (gettext, msgid = the Korean text, e.g. en.po, ja.po, zh_TW.po) into LOCALE_DIR; it is
## found at start, listed in 설정 > 언어 and used by every Label/Button whose text matches a msgid (Godot's auto-translate) and by
## every tr() call. The setting is "auto" (the device or system region, OS.get_locale()) or one locale code (settings.json
## "language"). `tools/extract_strings.py` writes the template locale/stellaria.pot from the scripts' Korean texts.
## Fonts: the bundled fonts cover Korean and Latin only; Japanese, Chinese, Thai or Cyrillic need fallback fonts when they come.

const SOURCE := "ko"
const LOCALE_DIR := "res://locale"
const AUTO := "auto"
## Each language under its own name (what a player looks for in the list).
const NAMES := {
	"ko": "한국어", "en": "English", "ja": "日本語", "zh_CN": "简体中文", "zh_TW": "繁體中文", "es": "Español",
	"pt_BR": "Português (Brasil)", "pt": "Português", "de": "Deutsch", "fr": "Français", "it": "Italiano", "ru": "Русский",
	"th": "ไทย", "vi": "Tiếng Việt", "id": "Bahasa Indonesia", "tr": "Türkçe", "pl": "Polski",
}
## The language used when the region's own language is missing, before falling back to the source.
const FALLBACK := "en"

static var _loaded := false

## Loads every translation in LOCALE_DIR once (an exported game keeps `<file>.po.import` remaps, so both are accepted).
static func load_catalog() -> void:
	if _loaded: return
	_loaded = true
	if not DirAccess.dir_exists_absolute(LOCALE_DIR): return
	var seen := {}
	for file: String in DirAccess.get_files_at(LOCALE_DIR):
		var path := file.trim_suffix(".import").trim_suffix(".remap")
		if not (path.ends_with(".po") or path.ends_with(".translation")) or seen.has(path): continue
		seen[path] = true
		var resource: Resource = load(LOCALE_DIR.path_join(path))
		if resource is Translation: TranslationServer.add_translation(resource)

## The languages that can be chosen: the source and every loaded translation, the source first.
static func available() -> Array[String]:
	var found: Array[String] = [SOURCE]
	var others: Array[String] = []
	for code: String in TranslationServer.get_loaded_locales():
		var clean := code.replace("-", "_")
		if clean != SOURCE and not others.has(clean): others.append(clean)
	others.sort()
	found.append_array(others)
	return found

## The language to show for `setting` on a system whose region is `system` (OS.get_locale(), e.g. "ko_KR", "en_US", "zh_TW").
static func resolve(setting: String, system: String = "") -> String:
	var have := available()
	if setting != AUTO and have.has(setting): return setting
	return best(system if system != "" else OS.get_locale(), have)

## The best match among `have` for a system region: the exact locale, then the same language in any region, then FALLBACK,
## then the source language.
static func best(system: String, have: Array[String] = []) -> String:
	if have.is_empty(): have = available()
	var code := system.replace("-", "_")
	if have.has(code): return code
	var language := code.get_slice("_", 0)
	if have.has(language): return language
	for candidate: String in have:
		if candidate.get_slice("_", 0) == language: return candidate
	if have.has(FALLBACK): return FALLBACK
	return SOURCE

## Applies `setting` to the whole game (every auto-translated text follows at once).
static func apply(setting: String) -> String:
	load_catalog()
	var code := resolve(setting)
	TranslationServer.set_locale(code)
	return code

static func name_of(code: String) -> String:
	return String(NAMES.get(code, code))

## What the 언어 button shows: "자동 (한국어)" or the chosen language.
static func label(setting: String) -> String:
	if setting == AUTO: return "자동 (%s)" % name_of(resolve(AUTO))
	return name_of(setting)

## The next choice in the 언어 button's cycle: 자동, then each available language.
static func next(setting: String) -> String:
	var order: Array[String] = [AUTO]
	order.append_array(available())
	var at := order.find(setting)
	return order[(at + 1) % order.size()]
