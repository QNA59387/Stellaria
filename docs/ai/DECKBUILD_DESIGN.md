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
| 연쇄 적 수 + | 1 / 1 / 2 / 2 / 3 / 3 / 4 |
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
| 냉기 지대 수 + | 1 / 1 / 1 / 1 / 2 / 2 / 3 |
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
| 드론 수 + | 1 / 1 / 1 / 2 / 2 / 3 / 3 |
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
| 처형 기준 +%p | 2 / 3 / 4 / 5 / 6 / 8 / 10 |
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
