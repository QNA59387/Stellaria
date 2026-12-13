# 균열·구역 수치 (D4, MASTER_PLAN_V2 P6-01)

> 2026-12-13 (Claude): the D4 value packet for P6-02..05. MASTER_PLAN_V2 3-2 #37 and #38 are not ★ items, so these are
> Claude's default values, built as written. Every number here is a playtest candidate; the code constants live in
> `scripts/combat/rifts.gd` (one place to tune). Nothing here changes 쉬움/보통 play before the mid boss falls.

## When rifts happen

- First rift: 30 s after the mid boss falls. No mid-boss kill, no rifts.
- Then one every 60-90 s (random), counted only while no boss fights and no boss waits (BossFlow.fighting / boss_waiting):
  the countdown pauses through boss fights.
- One rift at a time. A boss arriving (stage mid_boss / final_boss, or boss_waiting) ends the running rift at once.
- Only when `spawning` is on (the tutorial and the test zone have none).
- The same rift never comes twice in a row. Equal weights over the table below.
- Each rift opens with a banner ("균열 · <이름>") and a HUD line at the top with the seconds left.

## The table (7 rifts)

| id | 이름 | time | rule |
|---|---|---|---|
| infected_surge | 감염 급증 | 25 s | each ordinary spawn is infected with 12% (24% once the final boss is down), still under INFECTED_CAP (3). Works before the final boss too. Not on 쉬움 (Difficulty `infected` false), so it is left out of the 쉬움 table. |
| rush | 운석 러쉬 | 20 s | spawn gap x0.55, ordinary cap 10 -> 15, meteors spawned during it move x1.25. |
| time_accel | 시간 가속 | 20 s | ordinary meteors' time x1.3 (movement and attack clocks; bosses and 차원 추격자 excluded). Experience orbs and kill score x2. Multiplies with every other multiplier (3-2 #37). |
| shower | 유성우 | 18 s | a rock every 0.6 s with a 1.2 s warning circle (radius 70); 30% of them land near the ship. Impact: the ship loses 8% of its max health (as a normal hit: shield and invincibility apply), meteors lose 15% of their max health. Bosses, 보물 and 차원 추격자 are not hit. |
| collapse | 차원 붕괴 | 20 s | the field's sides shrink 40% (to 60% x 60%, centred), easing in and out over 2 s. Outside is a damage zone for the ship only (4% of max health every 0.5 s); no wall, meteors and 차원 추격자 lines are untouched. |
| elite | 엘리트 침공 | up to 45 s | 3 (보통), 4 (어려움), 5 (불가능), 3 on 쉬움 elites: an ordinary rolled meteor with health x4, size x1.3, a gold outline and one affix -- 보호막 (3 one-hit plates, one back every 2 s), 가속 (speed x1.5, own time x1.25), 흡혈 (a body hit on the ship heals it 15% of its max health). No 분열. All killed in time: an elite chest is recorded as a waiting reward (the chest itself comes with P8-10). |
| bounty | 현상금 | 20 s | one ordinary meteor on the field is marked. Killed in time: 150 coins x Difficulty `reward` (105 / 150 / 225 / 375) recorded as a waiting reward (coins come with P8-04). Lost when it leaves the field or the time runs out. |

Not in the table, fixed by a test: 암흑 지대 (dark_zone), 중력 폭풍 (gravity_storm) (RIFT-DROPPED).

## Waiting rewards

`RunState.rift_rewards` lists what the rifts earned this run: `{kind: "bounty_coins", amount}` and `{kind: "elite_chest"}`.
The result report shows them on the 보스 · 기타 page as "균열 보상 (대기)". P8-04 (coins) and P8-10 (elite chest) pay them out.

## Zones (P6-05, 3-2 #38)

- Every 4 minutes (counted while no boss fights), cycling 성운 -> 블랙홀 지대 -> 차원 경계 -> 성운 ...
- A zone only reweights kinds that are already unlocked at that time (the time gates of EnemyCombat.roll_kind stay):

| zone | weights |
|---|---|
| 성운 | 18 성운 포격 x1.5 (the opening zone keeps the tuned mix otherwise) |
| 블랙홀 지대 | 15 블랙홀 x2.5, 16 지뢰 x1.5, 2 대형 x1.5, 18 성운 포격 x0.6 |
| 차원 경계 | 19 차원 이동 x2.5, 21 소환 x1.5, 25 충격파 x1.5, 22 저격 x1.5 |

- A change shows a banner ("구역 · <이름>") and the background takes the zone's tint (fading over 3 s).

## Open for playtest

- Rift frequency (60-90 s) and length; whether 유성우 8% / 15% and 붕괴 4% per 0.5 s feel fair.
- Elite health x4 and the counts per difficulty; bounty coin amount once coins exist.
- Zone length 4 min and the weights.
