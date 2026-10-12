# P3-01 — Per-enemy logic audit

Task P3-01 of `MASTER_PLAN.md` (plan 1.1, functional-first). Auditor: Claude Opus 5.5 in Claude Code, 2026-10-12. Audit only: no gameplay file was changed.
Source of truth: `reference/arcade/engine.py`, `encounters.py`, `rush.py`, `prism.py`, `config.py` (STELLARIA v30.0).
Code audited: commit `bb1cabf` (`scripts/core/run_state.gd`, `scripts/combat/special_enemies.gd`, `enemy_combat.gd`, `card_effects.gd`).

## 1. Method and evidence

1. The source spawn function, the whole per-enemy part of `Game.tick`, `encounters.support`, the hazard updates, `rush.py` and `prism.py` were read next to the Godot handlers.
2. A differential harness runs the unmodified source and Godot side by side: `tests/compare_arcade_enemies.py` and `tests/enemy_audit_snapshot.gd` (through `Run-QuietTest.ps1`). Each of the 25 non-boss kinds is spawned with the random parts of its spawn fixed (radius, speed, speed factor, first attack timer) and simulated for 8 s at 60 steps per second beside a player who stands still and can be hit. Position, velocity, timers, hazard counts (shots, trails, waves, mine zones, prism edges), enemy count, damage taken and hit count are sampled every half second, in four situations: far from the player, close to the player, with the global slow card, and inside a freeze field. The slow and field runs matter because the source drives enemy timers with three different clocks (raw time, global slow, local slow).
3. Result: **214 comparisons, 187 equal, 27 different.** Log with every key: `validation/20261012-p3-01-enemy-audit.log`. The harness exits 0 during the audit; P3-02 makes it strict.

| Group | Keys | Equal | Different |
|---|---|---|---|
| Timelines: far, near, slow card, freeze field (25 kinds × 4) | 100 | 89 | 11 |
| Timelines late in the run (damage scaling) | 8 | 5 | 3 |
| Tick numbers of player hits | 26 | 20 | 6 |
| Spawn schedule, weights and spawn stats | 16 | 16 | 0 |
| Deaths: kill credit, codex, children, drops | 26 | 26 | 0 |
| Support kinds: amplifier, orbit shields and satellites, gravity lens | 18 | 18 | 0 |
| Hatch limits, echo wall bounce | 3 | 3 | 0 |
| Off-screen removal and hostile shot bounds | 17 | 10 | 7 |

Comparison limits, stated so nobody over-reads the table:
- A meteor that has reached a standing player keeps re-aiming at a point a few pixels away. That direction is ill-conditioned, so Godot's 32-bit positions wander by fractions of a pixel there. From the first sample within 60 px of the player, position is compared within 2.5 px and velocity within 80 px/s; everything else (timers, counts, damage, hits) stays exact. Before contact the tolerance is 0.05.
- The attack timer is not compared for kinds that never read it (0, 1, 2, 3, 10, 11, 12, 15, 20, 23, 24, 26): the source counts it down for every meteor, Godot only where it has a function.
- Kind 19 (temporal) is a recorded Godot extension for its volley (10 shots, summon per hit); only its movement, timers and teleport are compared. Kind 21 children have random size and speed; their later contacts are not compared. Kind 26 re-enters at a random angle after its first exit; only its first full cycle is compared.
- Spawn rolls are compared as frequencies of 30 000 rolls per time (tolerance 1.2 percentage points); the candidate lists and weights were also compared by reading and are identical.
- The player never moves or shoots in the timelines. Dodging, kiting and long mixed fights are covered by the existing soak suites, not by this audit.
- Evidence scope: automated logic only. Nothing was seen on screen.

## 2. Findings for P3-02 (logic)

| ID | Severity | Finding | Source | Godot | Evidence |
|---|---|---|---|---|---|
| E1 | medium | Temporal meteor (19) stops dead when its 1.2 s teleport warning starts. The source keeps the movement code running with a zero target, so it glides to a halt (response 1.5) and is up to about 40 px further along when it teleports; it also moves one more tick before the warning begins. | `engine.py` 965-972, 1109-1123 | `special_enemies.gd` `step_temporal` | `far_19`, `near_19`, `slow_19`, `field_19` |
| E2 | low | Three age-driven rotations turn the opposite way on screen because their angles are used unmirrored in Godot's y-down space (ARCHITECTURE rule: angles are negated): orbit satellites (23), prism hexagons (17), and the temporal teleport offset (19, mirrored above/below the player). Shapes and speeds are the same; the tick at which a standing player is touched differs. | `engine.py` `satellite_position`, 1115; `prism.py` `geometry` | `special_enemies.gd` `satellite_position`, `prism_line`, `step_temporal` | `near_23`, `hit_steps_near_23`, `far_17`, `hit_steps_far_17`, `hit_steps_near_17`, y of the `*_19` rows |
| E4 | low | Hostile shots are removed at vertically mirrored bounds: the source keeps them from 40 px below to 50 px above the screen; Godot keeps them 40 px above to 50 px below. Shot counts differ by one or two near the edges. Same class as P2-03 F7 for player shots. | `engine.py` hostile filter (1318) | `card_effects.gd` `hostile_step` | `hostile_bounds_below_out`, `hostile_bounds_above_in`, `far_18`, `near_18`, `late_18` |
| E5 | medium | Meteors far outside the screen are never removed. The source deletes any meteor (except kinds 11, 13, 14, 26) that is more than 150 px outside the left or right edge or more than 100 px below the screen, without kill credit. In Godot such a meteor (pushed out by knockback, or after a dash) stays alive, keeps a slot of the 20-enemy cap and can come back. | `engine.py` 1354 | `run_state.gd` `tick` (no counterpart) | `offscreen_*` (5 keys) |

### Needs a user decision, not a fix by default

| ID | Finding | Why it is not simply fixed |
|---|---|---|
| E3 | Sniper shots (22) always hit a player who does not move; in the source most of them miss. The source tests the shot only at its position after each step, and at about 43 px per step against an 11.5 px hit radius the shot usually jumps over the player. In 8 s beside a standing player the source lands 2 hits where Godot lands 3 (far) and 2 where Godot lands 3 (near). | Godot's swept collision is a recorded extension (`SOURCE_PARITY_MATRIX.md` section E) and matches the source comment that the locked aim is meant to be dodged during its warning. Restoring the source behavior would make the sniper mostly harmless by accident. Evidence: `far_22`, `near_22`, `late_22`, `hit_steps_far_22`, `hit_steps_near_22`. |

## 3. Differences recorded without a proposed fix

| ID | Difference | Why no fix is proposed |
|---|---|---|
| N1 | After a hit from a hazard that the source processes before the player section (mine burst, comet trail, shockwave, boss hazard), Godot's invincibility lasts one step (1/60 s) longer, because Godot counts the timer down before those hazards and the source after. | One step; total damage over time is equal (see the `near_16` timeline: the same hits, one sample later). Evidence: `near_16`, `late_16`, `hit_steps_near_16`. |
| N2 | The orbit, prism and temporal differences of E2 would remain as tick-level timing noise if E2 is not fixed. | Covered by E2. |

## 4. Outside this audit

- Bosses 13 and 14: P4-01..P4-04 and their differentials. Cards against enemies: P2-02/P2-04 (`compare_arcade_cards.py`).
- The temporal volley and summon rule (10 shots, one summon per hit) is the user's extension and is not compared.
- Swept collision for dashes and fast shots is a recorded extension; apart from E3 the timelines show no other effect of it on a standing player.

## 5. Presentation gaps (deferred by MASTER_PLAN section 1A)

- Meteor outlines: the source builds a random 9-14 point outline and spin per meteor from its id; Godot draws fixed shapes per kind.
- Colors: `config.py` `METEOR_COLORS`; Godot has its own table in `special_enemies.gd` `COLORS` (not compared).
- Effects and flashes for dash, burst, debris, freeze, buff, shield cast, teleport, wave, mine, hatch; floating armor and burn numbers.
- Sound events the source emits per enemy action: `dash`, `laser`, `wave`, `mine`, `hatch`, `teleport`, `shield_charge`, `shield_cast`, `gravity_pull`, `sniper`, `enemy_shoot`, `rush`, `explosion`.
- Boss screen shake and the rush warning shake.

## 6. Per-kind table (27 source IDs)

"Evidence" counts the harness keys that belong to the kind (timelines, hit ticks, death, and its special cases). Damage is the source base contact / ranged value before time scaling.

| ID | Name | Source | Godot | Evidence equal | Contact / ranged | Result |
|---|---|---|---|---|---|---|
| 0 | 일반 | engine.py tick generic chase (965-972) | run_state.gd tick | 16/21 | 14 / 14 | differs: E4, E5 |
| 1 | 소형 | same as 0 | run_state.gd tick | 5/5 | 8 / 8 | equal |
| 2 | 대형 | same, response 0.85 | run_state.gd tick | 5/5 | 24 / 24 | equal |
| 3 | 분열 | same; split into two kind 1 on death (1341-1343) | run_state.gd tick | 6/6 | 17 / 17 | equal |
| 4 | 돌진 | engine.py dash block (915-943) | special_enemies.gd step | 7/8 | 34 / 34 | differs: E5 |
| 5 | 연쇄 돌진 | same block, chained dash | special_enemies.gd step | 5/5 | 30 / 30 | equal |
| 6 | 단발 | engine.py shooters (1065-1073), enemy_shot | enemy_combat.gd | 8/8 | 14 / 8 | equal |
| 7 | 연사 | same, 0.6 s period | enemy_combat.gd | 5/5 | 15 / 6 | equal |
| 8 | 산탄 | same, five-shot fan | enemy_combat.gd | 5/5 | 18 / 7 | equal |
| 9 | 레이저 | engine.py laser (1124-1135) | special_enemies.gd step_laser | 8/8 | 20 / 32 | equal |
| 10 | 증폭 | encounters.support (buff) | special_enemies.gd step_support | 9/9 | 16 / 16 | equal |
| 11 | 가속 | engine.py echo block (946-962) | special_enemies.gd step_echo | 7/7 | 16 / 16 | equal |
| 12 | 폭발 | engine.py explosive (1096-1108), kill loop 1349-1352 | special_enemies.gd step_explosive, death_explosion | 9/9 | 26 / 28 | equal |
| 13 | 성간 파쇄자 | P4 scope | boss_flow.gd, boss_special.gd | — | — | Boss: covered by the P4 differentials (`compare_arcade_boss_*.py`, 127 keys) and P4-04; not re-audited here |
| 14 | 종말의 관측자 | P4 scope | boss_flow.gd, boss_special.gd | — | — | Boss: covered by the P4 differentials (`compare_arcade_boss_*.py`, 127 keys) and P4-04; not re-audited here |
| 15 | 중력 렌즈 | encounters.support (lens) | special_enemies.gd step_support | 8/8 | 18 / 18 | equal |
| 16 | 공허 지뢰 | engine.py mine layer (1074-1083), encounters.update_hazards mine zones | special_enemies.gd step_mine_layer, step_mines | 5/8 | 22 / 28 | differs: N1 |
| 17 | 프리즘 | prism.py emit/update/intercept | special_enemies.gd step_prism_enemy, step_prisms, intercept_prism | 4/7 | 18 / 7 | differs: E2 |
| 18 | 맥동 성핵 | engine.py pulse core (1084-1095) | special_enemies.gd step_pulse_core | 5/8 | 26 / 32 | differs: E4 |
| 19 | 시공 도약 | engine.py temporal (1109-1123) | special_enemies.gd step_temporal | 1/5 | 18 / 10 | differs: E1, E2 |
| 20 | 혜성 | engine.py comet trail (978-989), trails 829-835 | special_enemies.gd emit_comet_trail, run_state.gd trails | 7/7 | 22 / 30 | equal |
| 21 | 부화 | engine.py hatch (990-998), 1344-1348 | special_enemies.gd hatch | 7/7 | 20 / 20 | equal |
| 22 | 저격 | engine.py sniper (966-968, 999-1005) | special_enemies.gd step_sniper | 3/8 | 16 / 26 | differs: E3 |
| 23 | 궤도 | encounters.support (shields), satellite_position, bullet interception 1228-1235 | special_enemies.gd step_support, satellites | 16/18 | 20 / 20 | differs: E2 |
| 24 | 보물 | engine.py treasure (896-902), spawn 366-369 | run_state.gd tick | 5/6 | 30 / 0 | differs: E5 |
| 25 | 충격파 | engine.py shockwave (1001-1007), waves 836-842 | special_enemies.gd step_shockwave, step_waves | 8/8 | 24 / 28 | equal |
| 26 | 급속 돌진체 | rush.py | special_enemies.gd prepare_rush, step_rush | 7/7 | 75 / 75 | equal |

## 7. Rules checked for every kind

| Rule | Result |
|---|---|
| Which kinds can appear at 30, 50, 70, 100, 140, 190, 250 and 400 s and how often, including the two-shooter cap before 60 s and the two-prism cap | equal (`spawn_roll_*`, 10 keys; lists and weights also by reading) |
| Spawn HP for size, time scaling (×0.8 before 60 s, ×1.25 for the lens, rush base 1100), dash speed factor, orbit satellites, hatch timer, echo speed | equal (`spawn_stats_*`, 6 times) |
| Kill credit, codex discovery, children (splitter, hatch), orb and chest drops, explosive kill near the player | equal (`death_*`, 26 keys) |
| Enemy cap of 20 for splitter children and hatching | equal (`death_3_near_cap`, `hatch_*`) |
| Combat readiness after 3 s on screen (0.15 s for dashers), timers under the slow card and inside a freeze field | equal for every kind except E1 (`slow_*`, `field_*`) |
| Damage scaling late in the run | equal except E3/E4/N1 (`late_*`) |

## Resolution (P3-02, 2026-10-12)

The tables above describe the code as audited in P3-01. Status after P3-02 (implementer evidence; gate P3-03 pending):

| ID | Status | Change | Regression case |
|---|---|---|---|
| E1 | fixed | `special_enemies.gd` `step_temporal`: movement runs every tick with a zero target during the warning | `enemy_logic_fixes_test.gd` E1 block; `far_19`, `near_19`, `slow_19`, `field_19` |
| E2 | fixed | negated angles in `satellite_position`, `prism_line`, the temporal teleport offset (clamp y 100..685) and the prism body drawing in `world.gd` | E2 block; kinds 17, 19, 23 keys |
| E4 | fixed | `card_effects.gd` hostile bounds `Rect2(-40,-50,1360,810)` | E4 block; `shot_bounds` |
| E5 | fixed | `run_state.gd` removes meteors with y > 820, x < -150 or x > 1430 without credit, kinds 11, 13, 14, 26 exempt | E5 block; `offscreen_*` |
| N1 | fixed | invincibility countdown moved after mine zones and boss hazards; a boss entrance in the same tick restores its 2.5 s grace | N1 block; `boss_foundation_test.gd` |
| E3 | open, user decision | unchanged; five keys recorded as notes in `compare_arcade_enemies.py` (`far_22`, `near_22`, `late_22`, `hit_steps_far_22`, `hit_steps_near_22`) | — |

`compare_arcade_enemies.py`: 214 checks, 0 failures, 5 notes (`validation/20261012-p3-02-compare-enemies.log`).

## Later user rules (2026-10-12, P3-03-U1)

- E3 is closed by a user rule instead of a parity fix: the sniper aim follows the player until 0.06 s before the shot. The five sniper keys stay recorded differences in `compare_arcade_enemies.py`.
- Hatchlings and weakened temporal summons are minions: outside the ordinary cap, no count limit, 10 s lifetime by health decay. `hatch_respects_enemy_cap` is a recorded difference for that reason.
