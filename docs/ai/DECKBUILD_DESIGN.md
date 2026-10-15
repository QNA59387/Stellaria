# Deck-building direction (user decisions 2026-10-15/16) — redesign, NOT yet built

Goal: school-event game, one run per person, no meta progression, quick turnover. Real-time shooting stays; the
level-up draw stays (3 offered, pick 1). No cross-family combos (dropped by the user).

## Rules
- A card is a **line** (e.g. "풀피일 때 받는 피해 감소"). Drawing a line rolls its **rarity inside** (일반 / 희귀 / 레어 /
  에픽 / 전설 / 신화 / 신성); the value comes from that rarity. The existing odds table (key P) is reused for the roll.
- Picking the same line again adds the new rolled value; at most 5 picks per line, then it leaves the pool.
- Seven families x 6-7 lines = about 45-50 lines (pool 153 -> ~50, short enough for an 8-10 minute run). Each family has one
  **signature line**. A family still gives set bonuses at 3 / 6 picks (see synergy.gd).
- Values below are proposals: 일반 / 희귀 / 레어 / 에픽 / 전설 / 신화 / 신성.

## 화염 (burn) — signature 화염 취약
| line | values |
|---|---|
| 화상 피해 +% | 20 / 30 / 45 / 60 / 80 / 100 / 140 |
| 화상 지속 +초 | 0.5 / 0.8 / 1.1 / 1.5 / 2 / 2.5 / 3.5 |
| 점화 범위 (+px, 맞은 적 주변도 점화) | 20 / 30 / 40 / 55 / 70 / 90 / 120 |
| 화상 전이 범위 (+px, 죽으면 번짐) | 20 / 30 / 45 / 60 / 80 / 100 / 140 |
| 소각 폭발 (처치 시 공격력 x%) | 30 / 50 / 80 / 120 / 180 / 260 / 400 |
| **화염 취약**: 불타는 적이 받는 피해 +% | 5 / 8 / 12 / 17 / 23 / 30 / 40 |

## 전기 (chain; base: 2 enemies, no stun) — signature 체력 비례
| line | values |
|---|---|
| 연쇄 적 수 + (등급 없음, 단계만) | +1 / +2 / +3 / +4 |
| 연쇄 거리 +% | 10 / 15 / 20 / 30 / 40 / 55 / 75 |
| 연쇄 피해 +% | 15 / 20 / 30 / 40 / 55 / 75 / 100 |
| 감전 스턴 (연쇄에 맞은 적, 초; 첫 픽이 해금) | 0.2 / 0.3 / 0.4 / 0.5 / 0.7 / 0.9 / 1.2 |
| 연쇄 속도 (+%, 번개가 더 빨리 이어짐) | 10 / 15 / 20 / 30 / 40 / 55 / 75 |
| **체력 비례 타격**: 연쇄가 대상 현재 체력의 % 추가 (보스는 상한) | 1 / 1.5 / 2 / 3 / 4 / 5 / 7 |

## 빙결 (cold zone; guaranteed slow, area) — signature 한파
| line | values |
|---|---|
| 감속량 +%p | 5 / 8 / 12 / 16 / 20 / 26 / 35 |
| 냉기 범위 +% | 10 / 15 / 20 / 30 / 40 / 55 / 75 |
| 냉기 지속 +초 | 0.5 / 0.8 / 1.1 / 1.5 / 2 / 2.6 / 3.5 |
| 생성 간격 -% | 8 / 12 / 16 / 22 / 28 / 36 / 48 |
| 냉기 지대 수 + (등급 없음, 단계만) | +1 / +2 / +3 |
| 지대 안 적 탄 감속 +% | 10 / 15 / 20 / 28 / 36 / 46 / 60 |
| **한파**: 지대 안 적이 주는 피해 -% | 5 / 8 / 12 / 16 / 20 / 26 / 35 |

## 방벽 — signature 반격 파동
| line | values |
|---|---|
| 보호막 최대치 + | 10 / 16 / 24 / 34 / 46 / 62 / 90 |
| 보호막 재충전 속도 +% | 10 / 15 / 22 / 30 / 40 / 55 / 80 |
| 깨진 뒤 대기 -초 | 0.5 / 0.8 / 1.1 / 1.5 / 2 / 2.6 / 3.5 |
| 방벽 공명 (보호막 있는 동안 공격력 +%) | 4 / 6 / 9 / 12 / 16 / 21 / 28 |
| 피격 무적 +초 | 0.04 / 0.06 / 0.08 / 0.11 / 0.14 / 0.18 / 0.25 |
| **반격 파동** (깨질 때 충격파, 공격력 x배) | 4 / 6 / 9 / 13 / 18 / 25 / 36 |

## 소환 — signature 지휘
| line | values |
|---|---|
| 드론 수 + (등급 없음, 단계만) | +1 / +2 / +3 |
| 소환체 피해 +% | 15 / 22 / 32 / 45 / 60 / 80 / 110 |
| 소환체 발사 속도 +% | 8 / 12 / 17 / 23 / 30 / 40 / 55 |
| 위성 회전 속도·크기 +% | 10 / 15 / 22 / 30 / 40 / 55 / 75 |
| 속성 전파 (소환체 탄이 내 화염·냉기·전기 효과를 x% 적용) | 30 / 40 / 50 / 60 / 75 / 90 / 110 |
| **지휘**: 소환체 하나당 내 공격력 +% | 2 / 3 / 4 / 5 / 6 / 8 / 10 |

## 흡수 — signature 피의 대가
| line | values |
|---|---|
| 처치 시 회복 | 0.3 / 0.5 / 0.8 / 1.2 / 1.8 / 2.5 / 4 |
| 초당 재생 | 0.2 / 0.3 / 0.5 / 0.8 / 1.2 / 1.8 / 3 |
| 흡혈 (준 피해의 %) | 0.5 / 0.8 / 1.2 / 1.8 / 2.5 / 3.5 / 5 |
| 처형 기준 +%p (적 체력 바에 처형선 표시) | 3 / 5 / 8 / 11 / 15 / 20 / 26 |
| **피의 대가**: 체력이 낮을수록 공격력 (체력 0%에서 최대 +%) | 8 / 12 / 18 / 25 / 35 / 50 / 70 |

## 체력 — signature 거목
| line | values |
|---|---|
| 최대 체력 +% | 4 / 6 / 9 / 12 / 16 / 22 / 30 |
| 풀피일 때 받는 피해 -% | 5 / 8 / 12 / 16 / 20 / 26 / 35 |
| 풀피일 때 공격력 +% | 4 / 6 / 9 / 12 / 16 / 21 / 28 |
| 위기 방어 (체력 30% 미만일 때 받는 피해 -%) | 5 / 8 / 12 / 16 / 20 / 26 / 35 |
| 피격 후 무적 +초 | 0.1 / 0.15 / 0.2 / 0.3 / 0.4 / 0.55 / 0.8 |
| **거목** (최대 체력 100 초과 50마다 공격력 +%) | 1 / 1.5 / 2 / 3 / 4 / 5 / 7 |

## Build order (when approved)
1. Line data format + rarity roll inside a line + stacking/cap rules (replaces tier-first draw).
2. Status support: electric stun and chain count/range/speed, fire vulnerability, frost slow-in-zone with damage reduction.
3. Lines per family, one family at a time, each with tests.
4. Retire the old cards the lines replace; keep specials; tune values.

## Revision 2026-10-16 (user)
- **Count lines have no rarity** (chain targets, drones, cold zones): the offer is simply +1 / +2 / +3 / +4 (smaller steps are the
  likelier ones).
- **Stacking is shown**: a card face and the attribute window read "현재 +2 -> 선택 시 +5" so the player always knows picks add up.
- **Caps with a shrinking offer**: every line has a limit (감속량 60%). A line only offers values up to the first one that reaches the
  room left, and the total is clamped to the limit. Cap 60, have 58 -> only the smallest (5) is offered; have 51 -> up to 12.
  At the limit the line leaves the pool. Proposed limits: 감속량 60, 한파 피해 감소 50, 지대 안 탄 감속 70, 풀피 피해 감소 50,
  위기 방어 50, 처형 기준 40 (bosses stay immune), 흡혈 20, 재충전 속도 +200, 연쇄 적 수 +8, 드론 +7.
- **처형 (execute)**: raised (3/5/8/11/15/20/26 %p, limit 40%). Every enemy health bar draws a notch where execution starts; the aimed
  enemy also shows the number ("처형 25%").
- **Old cards stay.** The new lines are added to the pool. Every old card that applies an element wears that element's mark
  (`〔화염〕` etc., see synergy.gd TAGS); the rest are neutral (무속성).
- **Attribute window** (HUD window like the buff window, plus a key): pick exactly one of the seven attributes. The chosen attribute is
  50% of what the level-up draw offers; the other 50% is shared by the six other attributes and neutral (proposal: neutral 20%,
  the six others 5% each). Neutral is mostly the old cards (damage, rate, crit, speed, experience ...). The pick is made at the start of
  a run, switching later is free (it only changes the odds); the window also lists what each attribute has stacked so far.

## Revision 2026-10-16 (b): draw odds by attribute (replaces the 50% / 20% / 5% proposal)
Base weights: each of the seven attributes 5%, neutral (무속성) 40%. The chosen attribute gets +25 points on top of its 5.
- Chosen 화염 (any attribute): 그 속성 30%, other six 5% each (30%), 무속성 40%.
- Chosen 무속성: 무속성 65%, all seven attributes 5% each (35%).
- The attribute window prints under every attribute its chance for the current choice ("30%" for the chosen one, "5%" for the
  others, "40%" / "65%" for neutral) and updates when the choice changes.
- Rationale: the attribute should shape the build without making the game all about attributes; neutral cards (damage, rate, crit,
  speed, experience ...) stay the most common single group.

## Revision 2026-10-16 (c): odds, perks, boss specials, summons, absorb
- **Odds**: chosen attribute 25%, each other attribute 3%, neutral the rest (57%); neutral chosen = neutral 79%, attributes 3% each. The
  attribute window stays until the ships exist; then each ship's attribute becomes the choice (user agreed: attribute = ship trait).
- **Perks (특성)** replace the level-10 special cards. Levels 10 / 20 / 30, two FIXED options each, the same for every run, neutral, not
  obtainable from cards: Lv10 섬광 대쉬 (invulnerable while dashing) vs 패링 (right click: reflect near shots, 4 s cooldown);
  Lv20 돌아오는 탄 (returns at 40% damage) vs 분열탄 (first hit sheds two 30% fragments); Lv30 과부하 (8 s: 3 s of +60% fire rate) vs
  충격 펄스 (every 6 s attack x10 around the ship). Beyond 30 the luck roulette returns every tenth level.
- **Special cards** now come from bosses: each fallen boss (mid and final) opens a special draw (three, pick one) that plays like the
  ordinary draw but with a steady light show and a bigger reveal burst. Drum roll before the reveal: 전설 1.5 s, 신화 2.2 s, 신성 3.0 s,
  스페셜 3.8 s. A draw that is open when a boss falls makes the boss draw wait (`special_pending`).
- **추적 소환수** is a 소환 source card (`seeker`): a kill opens a seeker that hunts the next enemy (cap 4 + 2 per rank + the
  line, at most three links of chained kills). Lines: 드론 수 [steps], 소환체 피해, 소환체 발사 속도, 추적 소환수 수 [steps], 추적 지속,
  추적 속도, 추적 피해, 지휘 (signature).
- **흡수** lines: 처치 회복, 초당 재생, 흡혈, 처형 기준, 피의 대가 (signature). Execution notches are drawn on enemy health bars and the
  nearest enemy to the mouse shows "처형 N%". 흡수 turns on with 생체 흡수탄 or 공허 처형탄.
- Starting cards of future ships must also be ordinary draw cards (user).

## Revision 2026-10-16 (d): perks replaced (user)
Lv10 unchanged (섬광 대쉬 / 패링). Lv20: 돌아오는 탄 / **벽 반사탄** (bounces off the field edge up to 3 times, +25% damage each time).
Lv30: **레이저** / **거울 분신**. 레이저 turns every main-gun shot into a hit-scan beam with unlimited range, unlimited pierce and
unlimited speed, never reflected by walls; beam damage 70% per enemy, the shot's card effects apply to the first twelve targets, so
boomerang and bounce do not apply. 거울 분신 puts a twin at the point-mirror of the ship through the field centre; it fires at the same
target for 70% damage (and with a laser perk it fires beams). 분열탄, 과부하 and 충격 펄스 were removed.
Other candidates kept for later: 지뢰탄, 블랙홀, 최후의 반격, 탄 포획, 시간 정지 대쉬.

## Revision 2026-10-16 (e): bounce rules (user)
벽 반사탄 now bounces once with +50% damage afterwards (was three bounces at +25%). The laser also bounces off the wall once (a
hit-scan beam drawn as two segments); the reflected segment does +50% damage (70% x 1.5 of the shot). Boomerang and the bullet bounce
still do not apply to beams.

## Revision 2026-10-16 (f)
Lv30 pair is now 레이저 / 최후의 반격 (the fatal hit is held off once per run: 20% health, 3 s invulnerable, all enemy shots cleared, a
blast of attack x20 within 520 px). 거울 분신 stays in the code, dormant, as a candidate. 벽 반사탄 also gives +3 pierce.
