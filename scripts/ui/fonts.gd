extends RefCounted
## The UI fonts in one place. 에이투지체 is taller than the BM한나 the layouts were made for (24 against 20 px at size 19), so it is wrapped in
## a FontVariation with a little negative line spacing; widths stay as they are.

static var _cache := {}

static func _variation(path: String, top: int, bottom: int) -> Font:
	if _cache.has(path): return _cache[path]
	var variation := FontVariation.new()
	variation.base_font = load(path)
	variation.spacing_top = top
	variation.spacing_bottom = bottom
	_cache[path] = variation
	return variation

## Body and HUD text: IBM Plex Sans KR (user request 2026-10-18: a family with a technical look instead of the plain gothic).
static func ui() -> Font:
	return _variation("res://assets/fonts/IBMPlexSansKR-Medium.otf", 0, 0)

## Labels on the field and strong HUD text.
static func ui_bold() -> Font:
	return _variation("res://assets/fonts/IBMPlexSansKR-Bold.otf", 0, 0)

## Titles: Black Han Sans.
static func title() -> Font:
	return _variation("res://assets/fonts/BlackHanSans-Regular.ttf", 0, 0)

## Buttons and card names: Gmarket Sans Bold.
static func button() -> Font:
	return _variation("res://assets/fonts/GmarketSansBold.otf", 0, 0)

## Small English tags and key caps: Audiowide.
static func tag() -> Font:
	return _variation("res://assets/fonts/Audiowide-Regular.ttf", 0, 0)

## Numbers: Orbitron.
static func number() -> Font:
	return _variation("res://assets/fonts/Orbitron-Bold.ttf", 0, 0)

## The theme of the menu screens: the body font as the default, so no control falls back to the engine's own font.
static func make_theme(size: int = 22) -> Theme:
	var theme := Theme.new()
	theme.default_font = ui()
	theme.default_font_size = size
	theme.set_font("font", "Button", button())
	return theme
