# Ships (user request 2026-10-16)

One table, `scripts/core/ships.gd`, drives the selection screen (`scripts/ui/ship_select.gd`), the run start
(`RunState.apply_ship`, called once from `run.gd` when not a tutorial) and the hexagon chart (`Ships.metrics`).

## Flow and rules
- Main menu start entry -> ship selection (left: six ships; centre: preview, name, role; right: hexagon, pros/cons, start cards;
  bottom: Back / Launch) -> run. Every ship is open; there is no unlock.
- The last choice is saved as `"ship"` in settings.json (`App.remember_ship`); a missing or unknown value reads as `orion`, other keys in
  the file are kept, so old files stay valid.
- Applied exactly once per state (`ship_applied`); a repeat call or another id changes nothing. A state without `apply_ship` keeps the
  plain stats (tests, the menu's codex preview). The tutorial applies no ship.
- Start cards are ordinary pool cards: counted in `owned` (their stacking cap still applies, they can still be drawn until the cap), their
  stat is added, `_apply_card_effects` runs (health, shield ...). They do NOT count as draws (`draw_count`) or high-rarity cards, and the
  codex (meteor discoveries) is unaffected. `Badges.record_meta` counts them like any owned card.
- Records: new rows store `"ship"`; old rows have none and read as the default ship (`Ships.by_id`). The ranking detail shows the ship.
- The ship's attribute is the starting choice of the attribute window (it can still be changed).

## Ships, mods, start cards and the real hexagon
Axes: 화력 / 연사 / 다수 대응 / 기동력 / 내구력 / 보호막 (0-10, from the real starting state; formulas in `Ships.metrics`, shown in the
tooltips). Reference 오리온 without cards = 6 on every axis.

| ship | attribute | mods | start cards | computed hexagon |
|---|---|---|---|---|
| 오리온 | 체력 | none | 항성 화력 증폭, 강화 장갑 | 6.7 / 6.0 / 6.0 / 6.0 / 6.9 / 6.0 |
| 플레어 | 화염 | damage +25%, rate +15%, hp -15, shield -5, speed -5% | 성운 소이탄, 열핵 장전 | 7.5 / 6.9 / 7.2 / 5.7 / 5.1 / 4.8 |
| 스플리터 | 전기 | damage -20%, rate +42%, hp -30, shield -5 | 쌍열 포신, 감전탄 | 4.8 / 8.5 / 8.0 / 6.0 / 4.2 / 4.8 |
| 타이탄 | 방벽 | damage -15%, rate -35%, hp +60, speed -30%, one dash cell fewer | 에너지 방벽 II, 쉴드 충전 회로 II | 5.1 / 3.9 / 6.0 / 3.6 / 9.6 / 10 |
| 스위프트 | 빙결 | rate +42%, speed +35%, hp -30, one dash cell more | 이온 엔진 II, 빙결탄 | 6.0 / 8.5 / 6.0 / 10 / 4.2 / 6.0 |
| 피어서 | 흡수 | damage +63%, rate -50% | 관통 코어, 생체 흡수탄 | 9.8 / 3.0 / 8.0 / 6.0 / 6.0 / 6.0 |

Every ship has exactly one attribute (no neutral); it cannot be changed in a run. The attribute window (E) is read-only and only shows the
chances (chosen 25%, others 3% each, neutral cards the rest). 소환 is not used by any ship yet. A ship's start cards switch its attribute on.

Design targets from the brief (6/6/6/6/6/6 etc.) are goals, not values; where the computed numbers differ it is because the real start
cards add stats (e.g. 오리온's shield card lifts its shield axis to 8.4) and totals are not forced to 36 (computed totals 36.3-40.7).
Notes: 스플리터's two bullets use the existing 쌍열 포신 card (a slight spread, not a parallel pair); 다수 대응 uses bullets x pierce x
burn so it is not an automatic 9 for parallel shots.
