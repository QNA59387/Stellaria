# Translations

The game's texts are written in Korean (the source language). To add a language:

1. Run `python -I tools/extract_strings.py` from the project folder: it rewrites `locale/stellaria.pot` from the scripts.
2. Copy the template to `locale/<code>.po` (`en.po`, `ja.po`, `zh_TW.po` ...), set the `Language:` header and fill in `msgstr`.
3. Open the project in the Godot editor once so the `.po` file is imported. The language then appears in 설정 > 언어, and
   `자동` picks it for players whose device region matches (scripts/core/locale.gd).

Texts built from several parts (numbers, names) still need `tr()` with a format string in code before they can be translated;
the UI redesign is the place to do that. Fonts cover Korean and Latin only: other scripts need fallback fonts.
