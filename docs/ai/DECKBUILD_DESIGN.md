# Deck-building direction (user decision 2026-10-15)

Goal: a school-event game, single run per person (no meta progression), quick turnover. Cards link to each other and
the deck is built from those links. Real-time shooting stays; the level-up draw stays (3 cards, pick 1).

## Families (7)
화염, 빙결, 전기, 방벽, 소환, 흡수, 체력. A card belongs to families through its `effect` (`scripts/combat/synergy.gd`
TAGS). The card face shows `〔family〕`. Owning 3 / 6 ranks in a family switches on its set bonus level 1 / 2:
- 화염: burn damage +40% per level, burn lasts +1.5 s per level.
- 빙결: cold zones +25% radius per level.
- 전기: chain / cascade / rebound damage +25% per level.
- 방벽: shield regeneration +0.4 per level.
- 소환: drone fire interval -15% per level.
- 흡수: life-on-kill x(1+level).
- 체력: damage +8% and +0.5 hp/s per level.

## Synergy cards (13, all in the ordinary pool)
불꽃 증폭, 그을린 장갑 (burning enemies deal -15%), 불씨 전이, 동상, 빙결 파쇄, 감전 증폭, 도약 전류, 방벽 공명,
방벽 폭발, 지휘 신호, 군단 결속, 생명 수확, 강건한 몸.

## Still to do
1. Starting-set pick (3 families) at the start of a run; a "your deck" view; mark cards that link with the deck.
2. More synergy cards across families (fire x frost steam, shock x barrier, pierce x summon ...), 30-40 in all.
3. Trim the 150-card pool to what an 8-10 minute run can show; rebalance.
4. Event checks: run length, first-time-player clarity, result screen with the deck.
