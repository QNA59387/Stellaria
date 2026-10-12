# P2-02 — Card, buff and progression logic audit

Task P2-02 of `MASTER_PLAN.md` (plan 1.1, functional-first). Auditor: Claude Opus 5.5 in Claude Code, 2026-10-12. Audit only: no gameplay file was changed.
Source of truth: `reference/arcade/engine.py`, `upgrades.py`, `encounters.py`, `main.py` (STELLARIA v30.0, hashes verified in P1-01).
Code audited: commit `cfe7b88` (`scripts/core/run_state.gd`, `card_rules.gd`, `progression_flow.gd`, `scripts/combat/card_effects.gd`, `scripts/core/run.gd`).

## 1. Method and evidence

1. Every source use of a card stat (`s[...]`, `stats[...]`, `active_buffs`) and the functions `apply`, `shot`, `damage`, `skill_damage`, `meteor_strike`, `collect_buff`, `drop_buff`, `buff_drop_chance`, the bullet-hit block, the periodic-skill block, gem and pickup handling, `choices`, `tier_probabilities`, `chest_tier_roll`, `xp_requirement` and `combo_multiplier` were read next to the Godot code.
2. A differential harness runs the unmodified source and Godot side by side: `tests/compare_arcade_cards.py` (source side, 340 keys) and `tests/card_audit_snapshot.gd` (Godot side, through `Run-QuietTest.ps1`). Only RNG-independent values are compared; crit chance is forced to zero so damage is deterministic.
3. Result: **340 comparisons, 322 equal, 18 different.** Log with every key: `validation/20261012-p2-02-card-audit.log`. The harness exits 0 by design (differences are findings); it is not part of the pass/fail regression until P2-03 resolves the findings.

| Group | Keys | Equal | Different |
|---|---|---|---|
| A. apply (126 cards + 3 extra) | 129 | 129 | 0 |
| B. firing | 27 | 27 | 0 |
| C. bullet impact | 51 | 43 | 8 |
| D. skills | 29 | 29 | 0 |
| E. buffs | 19 | 18 | 1 |
| F. kills, combo, XP, orbs | 34 | 26 | 8 |
| G. player stats | 25 | 25 | 0 |
| H. draws, chests, levels | 26 | 25 | 1 |

Evidence scope: automated logic only. Nothing was run on screen. Statements marked "by reading" have no executed comparison.

## 2. Findings for P2-03 (logic)

Severity: medium = changes a number the player or a later system (statistics, badges) depends on; low = edge case or frame-rate detail.

| ID | Severity | Finding | Source | Godot | Evidence |
|---|---|---|---|---|---|
| F1 | medium | `total_damage` is counted differently. Source adds the full hit amount (overkill included) for bullets and skills, adds nothing for burn ticks and nothing for an execute. Godot caps each hit at the remaining HP, and also counts burn ticks and the execute amount. This number feeds the result screen and the damage badge (P5-01). | `engine.py` 552-565, 867-868, 1238-1240, 1257-1258; `encounters.py` 77-98 | `card_effects.gd` `damage` (line 20), `advance_status` (43), `impact` (101) | `impact_overkill_total_damage`, `impact_incendiary_dot_*`, `impact_execute_*`, `kill_*` |
| F2 | low | Execute is stopped by a remaining ally shield. Source sets `hp = 0` directly once the HP ratio is under the threshold; Godot routes the kill through `damage()`, where a second orbit shield absorbs it. | `engine.py` 1257-1258 | `card_effects.gd` `impact` (99-102) | by reading (needs an enemy with two or more ally shields) |
| F3 | low | Ordinary chest reveal wait can be shortened by a long frame. Source advances the 1.55 s reveal by at most 0.25 s per update; Godot adds the whole frame time. | `engine.py` 698-705, 733-736 | `run_state.gd` `advance_frame`, `progression_flow.gd` `tick_chest_reveal` | `chest_reveal_long_frame` |
| F4 | medium | Level-up cards can be picked at once. Source refuses a pick until every card is revealed: card *i* starts at 0.3 + 0.55·*i* s and needs 1.35 s, so three cards unlock after 2.75 s. On a luck-roulette draw each card must first be revealed by a click and unlocks 1.35 s after its own reveal. This is input gating (MASTER_PLAN 1A rule 2), not animation. | `main.py` 787-814 | `run.gd` `_select_card`, `_unhandled_input` | by reading (P4-02 already noted it as missing) |
| F5 | low | Treasure meteor when the 20-enemy cap is full: source skips that treasure and schedules the next one 35-50 s later; Godot waits and spawns it as soon as a slot frees. | `engine.py` 825-827 | `run_state.gd` `tick` (treasure spawn) | by reading |
| F6 | low | Homing target of drone shots: source gives a drone shot the player's current aim target (`self.target`, nearest to the pointer among on-screen enemies); Godot gives it the drone's own target (nearest to the pointer among all enemies). They differ only when the nearest enemy is off screen. | `engine.py` 669, 1149-1156 | `card_effects.gd` `skills` (158) | by reading |
| F7 | low | Player shots live in a larger area: source removes them outside x -40..1320 and 50 px above / 40 px below the screen; Godot keeps them to 100 px beyond every edge, so they can hit enemies up to 60 px further off screen. | `engine.py` 1283 | `run_state.gd` `tick` (bullet removal) | by reading |

### Resolution (P2-03, 2026-10-12)

All seven findings were fixed by P2-03; acceptance is P2-04. Counts in section 1 describe the audit run before the fixes; after them the harness has 355 keys (15 added for F2, F5, F6, F7), is strict, and passes with only N1-N3 differing.

| ID | Fix | Regression evidence |
|---|---|---|
| F1 | `card_effects.gd` `damage` counts the full hit; burn ticks and executes are not counted; `boss_special.gd` `hit_core` counts the full shot | harness `impact_overkill_total_damage`, `impact_incendiary_dot_1s`, `impact_execute_*`, `kill_*`; `card_logic_fixes_test.gd` |
| F2 | execute sets `hp = 0` directly | harness `execute_through_*_shields`; `card_logic_fixes_test.gd`. Note: in play the source grants at most one ally shield, so two shields are reachable only by test fixtures |
| F3 | `advance_frame` passes at most 0.25 s per frame to the chest reveal | harness `chest_reveal_long_frame`; `card_logic_fixes_test.gd` |
| F4 | `run.gd` level-up pick lock (0.3 + 0.55·(n−1) + 1.35 s), luck-roulette cards face down until clicked and pickable 1.35 s after the last reveal, lock restarted by a reroll or a new draw; plain text only | `card_logic_fixes_test.gd` (run scene, including the real physics loop) |
| F5 | treasure schedule advances even when the enemy list is full; untouched during a boss fight | harness `treasure_with_*_enemies`; `card_logic_fixes_test.gd` |
| F6 | drone rounds take the player's aim target as homing target | harness `drone_homing_target_is_player_target`, `drone_without_homing_has_no_target`; `card_logic_fixes_test.gd`; `boss_special_test.gd` assertion updated |
| F7 | player shots removed outside x −40..1320, y −50..760 (Godot coordinates) | harness `shot_bounds_*`; `card_logic_fixes_test.gd` |

## 3. Differences recorded without a proposed fix

| ID | Difference | Why no fix is proposed |
|---|---|---|
| N1 | The last burn tick: source applies the whole step while `burn_time > 0` (burn can overrun by up to one step); Godot clamps to the remaining burn time. | Godot is frame-rate independent; at 60 updates/s the gap is under 0.2 damage. Evidence: `impact_incendiary_dot_expires`. |
| N2 | A power-up pickup is collected one tick earlier in Godot (distance is checked after the pull, source checks before). | One tick; no rule depends on it. Evidence: `buff_pickup_at_60`. |
| N3 | Shrapnel angles are mirrored vertically (Godot y-down). Visible only when fewer fragments than directions are spawned, which needs rank 4. | The card caps at rank 3 (8 of 8 directions). Evidence: `impact_shrapnel_4`. |
| N4 | The XP-orb merge grid (130 px cells) is anchored at the top edge in Godot and the bottom edge in the source, so a cluster straddling a horizontal cell line can merge in one and not the other. | Which cells exist is arbitrary in both; totals of XP are unaffected. By reading. |
| N5 | `buff_drop` chance and crit chance are random and were compared by reading only: `min(0.08, 0.01 + buff_drop + 0.03 with the luck buff)`; `min(0.8, 0.05 + crit)`, double damage. | No RNG-independent observable. |

## 4. Outside this audit (owned by other tasks)

- Result statistics the source records and Godot does not: `healed`, `damage_taken`, `shield_absorbed`, `hits_taken`, `phase_blocks`, `combo_breaks`, `xp_gained`, `kills_by_kind`, `rush_kills`, `high_cards`, `draw_count` → P5-01.
- Special cards, reroll and wish → done in P4-01/P4-02. Death sequence → P2-01/P4-04.
- Enemy-side rules met on the way (ally shields, satellites, contact recoil) → P3-01.

## 5. Presentation gaps (deferred by MASTER_PLAN section 1A; no fix work before the prototype)

Recorded once here so later tasks (P6-01 functional UI, P6-08, P6-02) can pick them up.
- Floating numbers: hit, skill, burn, heal, armor, `BLOCK`, `COMBO SAFE`, combo-break display.
- Flashes and effect shapes for burst, debris, chain, nova, sun, freeze, burn, gravity absorb, execute, shield hit/break.
- Sound events the source emits and Godot does not play: `ability`, `chain`, `explosion`, `gravity_pull`, `shield_cast`, `divine`, `upgrade`, `level`, `combo_break`, `player_shield_break`, `shield_hit`.
- Panels: card inventory, skill cooldown list (`cooldown_remaining`), active buff list with colors, tooltips, luck multiplier text, chest probability screen including the fixed 1% special line.
- Card reveal animation, luck-roulette reveal animation and the `animation` speed setting (the input lock itself is finding F4).

## 6. Coverage by effect (48 effects, 126 cards)

"Apply" = stats, max HP, HP, shield, invincibility, stage count and luck multiplier after taking the card up to its cap, compared for every card. "Behaviour" = executed comparisons of what the stat does in play.

| Effect | Cards | Source | Godot | Apply equal | Behaviour | Notes |
|---|---|---|---|---|---|---|
| `damage` | 8 | engine.py damage() | run_state.gd attack_damage | 8/8 | 4/4 match |  |
| `hp` | 7 | engine.py apply | run_state.gd _apply_card | 7/7 | — | apply only |
| `rate` | 7 | engine.py tick fire_timer | run_state.gd tick | 7/7 | 4/4 match | cap 4x |
| `shield` | 7 | engine.py apply, hurt, tick | run_state.gd _apply_card, hurt, tick | 7/7 | 11/11 match |  |
| `crit` | 6 | engine.py tick (rng < min(.8,.05+crit), x2) | run_state.gd tick | 6/6 | — | random; formula compared by reading |
| `magnet` | 6 | engine.py gems, update_gem_merges | run_state.gd tick, progression_flow.gd | 6/6 | 8/8 match |  |
| `regen` | 6 | engine.py tick heal | run_state.gd tick | 6/6 | 3/3 match |  |
| `speed` | 6 | engine.py tick movement | run_state.gd tick | 6/6 | 6/6 match | cap 2.2x |
| `buff_drop` | 5 | engine.py buff_drop_chance | card_effects.gd on_kill | 5/5 | — | random; formula compared by reading |
| `luck` | 5 | engine.py luck_multiplier, upgrades.py | run_state.gd luck_multiplier, card_rules.gd | 5/5 | 1/1 match | apply rows also compare luck_multiplier |
| `shield_regen` | 5 | engine.py tick | run_state.gd tick | 5/5 | 4/4 match |  |
| `velocity` | 5 | engine.py shot | run_state.gd fire_bullet | 5/5 | 3/3 match |  |
| `xp` | 5 | engine.py gem collection | run_state.gd tick | 5/5 | 1/1 match |  |
| `drone` | 3 | engine.py tick drones, drone_position | card_effects.gd skills | 3/3 | 5/5 match | finding F6 (homing target of drone shots) |
| `orbit` | 3 | engine.py tick orbit | card_effects.gd skills | 3/3 | 4/4 match |  |
| `blast` | 2 | engine.py bullet hit | card_effects.gd impact | 2/2 | 5/5 match |  |
| `chest_luck` | 2 | engine.py chest_tier_roll/probabilities | run_state.gd chest_weights, roll_chest_tier | 2/2 | 5/5 match |  |
| `freeze` | 2 | engine.py tick freeze, fields | card_effects.gd skills, motion_scale | 2/2 | 7/7 match |  |
| `gravity` | 2 | engine.py hostile gravity | card_effects.gd hostile_step | 2/2 | 4/4 match |  |
| `homing` | 2 | engine.py shot, bullet steering | card_effects.gd steer | 2/2 | 5/5 match |  |
| `incendiary` | 2 | engine.py bullet hit burn, burn tick | card_effects.gd impact, advance_status | 2/2 | 4/6 match (differs: `impact_incendiary_dot_1s`, `impact_incendiary_dot_expires`) | note N1 (last burn tick), finding F1 |
| `pierce` | 2 | engine.py shot, bullet hit | run_state.gd fire_bullet, tick | 2/2 | 7/7 match |  |
| `rebound` | 2 | engine.py bullet hit | card_effects.gd impact, secondary | 2/2 | 3/3 match |  |
| `shots` | 2 | engine.py tick fire | run_state.gd tick | 2/2 | 6/6 match | cap 7 |
| `aegis` | 1 | engine.py apply | run_state.gd _apply_card | 1/1 | — | apply only |
| `boss` | 1 | engine.py bullet hit | card_effects.gd impact | 1/1 | 3/3 match |  |
| `cascade` | 1 | engine.py bullet hit chain_blast | card_effects.gd impact | 1/1 | 3/3 match |  |
| `cataclysm` | 1 | engine.py apply, meteor_strike | run_state.gd _apply_card, card_effects.gd meteor | 1/1 | 1/1 match |  |
| `chain` | 1 | engine.py bullet hit | card_effects.gd impact | 1/1 | 4/4 match |  |
| `creation` | 1 | engine.py apply, kill loop | run_state.gd _apply_card, card_effects.gd on_kill | 1/1 | 0/2 match (differs: `kill_creation`, `kill_creation_and_leech`) | heal and neighbour damage equal; only `total_damage` differs (F1) |
| `execute` | 1 | engine.py bullet hit | card_effects.gd impact | 1/1 | 3/7 match (differs: `impact_execute_1_0.14`, `impact_execute_2_0.19`, `impact_execute_3_0.24`, `impact_execute_5_0.29`) | findings F1, F2 |
| `heart` | 1 | engine.py apply | run_state.gd _apply_card | 1/1 | — | apply only |
| `judgment` | 1 | engine.py apply, specials | run_state.gd _apply_card, card_effects.gd skills | 1/1 | 2/2 match |  |
| `knockback` | 1 | engine.py bullet hit | card_effects.gd impact | 1/1 | 3/3 match |  |
| `leech` | 1 | engine.py kill loop | run_state.gd tick | 1/1 | 0/4 match (differs: `kill_leech_1`, `kill_leech_2`, `kill_leech_3`, `kill_leech_capped_at_max_hp`) | heal equal; only `total_damage` differs (F1) |
| `meteor` | 1 | engine.py specials, meteor_strike | card_effects.gd skills, meteor | 1/1 | 1/1 match |  |
| `missile` | 1 | engine.py bullet hit explosive | card_effects.gd impact | 1/1 | 4/4 match |  |
| `nebula` | 1 | engine.py apply | run_state.gd _apply_card | 1/1 | — | apply only |
| `nova` | 1 | engine.py specials | card_effects.gd skills | 1/1 | 2/2 match |  |
| `plasma` | 1 | engine.py shot | run_state.gd fire_bullet | 1/1 | 3/3 match |  |
| `rage` | 1 | engine.py damage() | run_state.gd attack_damage | 1/1 | 3/3 match |  |
| `revive` | 1 | engine.py hurt | run_state.gd hurt | 1/1 | — | compare_arcade_death.py `revive`, compare_arcade_boss_rewards.py `guard_lethal_revive` |
| `ruler` | 1 | engine.py apply | run_state.gd _apply_card | 1/1 | — | apply only |
| `shrapnel` | 1 | engine.py bullet hit | card_effects.gd impact, secondary | 1/1 | 3/4 match (differs: `impact_shrapnel_4`) | note N3 (rank 4 unreachable) |
| `singularity` | 1 | engine.py specials | card_effects.gd skills | 1/1 | 1/1 match |  |
| `slow` | 1 | engine.py tick slow | card_effects.gd motion_scale | 1/1 | 5/5 match |  |
| `storm` | 1 | engine.py tick storm | card_effects.gd skills | 1/1 | 2/2 match |  |
| `sun` | 1 | engine.py specials | card_effects.gd skills | 1/1 | 3/3 match |  |

## 7. Buffs (9 kinds)

| Kind | Duration | Effect checked | Result |
|---|---|---|---|
| `luck` | 18 s | timer and stacking (`max(d, left + 0.35 d)`); +3% drop chance by reading | equal |
| `explosion` | instant | `max(45, damage × 5)` to every enemy | equal |
| `repair` | instant | heal `max(20, 25% of max HP)`, capped at max HP | equal |
| `phase` | instant | charge up to 3; a charge blocks one hit (`hurt_phase_charge`) | equal |
| `rapid` | 12 s | movement × 1.4 | equal |
| `triple` | 12 s | +2 shots, total capped at 7 | equal |
| `pierce` | 14 s | +3 pierce | equal |
| `overcharge` | 10 s | damage × 1.5, stacks with rage | equal |
| `absorb` | instant | pulls every orb, advances merges to 1.05 s | equal |

Also equal: at most 8 pickups, pull inside 145 px, pickup radius 22.5 px, 12 s lifetime, timers expire, kinds and durations (`buff_kinds`). Difference N2 applies.

## 8. Progression rules

| Rule | Result |
|---|---|
| XP needed for levels 1-60 | equal (`xp_requirements`) |
| One level per draw, surplus XP kept | equal (`one_level_per_draw`) |
| Every tenth level is a luck roulette (rare or better, luck × 10) | equal (`level_10_is_luck_roulette`, `draw_probabilities_lv20_roulette`) |
| Tier probabilities for nine pool/luck/level situations, divine from level 8 | equal (`draw_probabilities_*`) |
| Draw sampler (tier first by weight, random card in tier, no duplicates, shuffled) | equal by reading (`upgrades.choices` vs `card_rules.draw`) |
| Chest tier probabilities in four time sectors with chest luck, fixed 1% special | equal (`chest_probabilities_*`) |
| Chest opens three cards of its tier, divine chest needs level 8, 1.55 s confirm wait | equal (`chest_open_tier_*`, `chest_divine_before_level_8`, `chest_confirm_needs_1_55s`); F3 for long frames |
| Orb attraction radius, magnet, drag, swept collection, XP bonus | equal (`gem_*`) |
| Orb merging: six or more in a cell, skipped near the player, magnet widens the exclusion | equal (`merge_*`); N4 |
| Combo multiplier table, combo timeout 2.5 s, score per kill | equal (`combo_table`, `combo_timeout`, `kill_combo_*`) |
| Shield full block, 10 s lock when broken, regen, phase charge | equal (`hurt_*`, `shield_regen_*`) |
| Treasure meteor: kill heals 15, drops a chest, no orb | equal (`kill_treasure` except F1); F5 |

## 9. Per-card inventory (126 IDs)

| ID | Name | Tier | Effect | Value | Cap | Apply |
|---|---|---|---|---|---|---|
| `power_0` | 항성 화력 증폭 | 0 | `damage` | 0.12 | 5 | PASS |
| `rapid_0` | 초고속 장전 | 0 | `rate` | 0.12 | 5 | PASS |
| `engine_0` | 이온 엔진 | 0 | `speed` | 0.07 | 5 | PASS |
| `hull_0` | 강화 장갑 | 0 | `hp` | 15 | 5 | PASS |
| `velocity_0` | 가속 탄환 | 0 | `velocity` | 0.12 | 5 | PASS |
| `study_0` | 우주 분석 | 0 | `xp` | 0.1 | 5 | PASS |
| `critical_0` | 정밀 조준 | 0 | `crit` | 0.03 | 5 | PASS |
| `repair_0` | 자가 수리 | 0 | `regen` | 0.3 | 5 | PASS |
| `magnet_0` | 중력 수집기 | 0 | `magnet` | 0.105 | 5 | PASS |
| `shield_0` | 에너지 방벽 | 0 | `shield` | 10 | 5 | PASS |
| `shield_charge_0` | 쉴드 충전 회로 | 0 | `shield_regen` | 0.06 | 5 | PASS |
| `supply_0` | 보급 탐색 | 0 | `buff_drop` | 0.001 | 5 | PASS |
| `power_1` | 항성 화력 증폭 | 1 | `damage` | 0.18 | 5 | PASS |
| `rapid_1` | 초고속 장전 | 1 | `rate` | 0.18 | 5 | PASS |
| `engine_1` | 이온 엔진 | 1 | `speed` | 0.11 | 5 | PASS |
| `hull_1` | 강화 장갑 | 1 | `hp` | 20 | 5 | PASS |
| `velocity_1` | 가속 탄환 | 1 | `velocity` | 0.18 | 5 | PASS |
| `study_1` | 우주 분석 | 1 | `xp` | 0.15 | 5 | PASS |
| `critical_1` | 정밀 조준 | 1 | `crit` | 0.04 | 5 | PASS |
| `repair_1` | 자가 수리 | 1 | `regen` | 0.4 | 5 | PASS |
| `magnet_1` | 중력 수집기 | 1 | `magnet` | 0.158 | 5 | PASS |
| `shield_1` | 에너지 방벽 | 1 | `shield` | 20 | 5 | PASS |
| `shield_charge_1` | 쉴드 충전 회로 | 1 | `shield_regen` | 0.09 | 5 | PASS |
| `supply_1` | 보급 탐색 | 1 | `buff_drop` | 0.0015 | 5 | PASS |
| `power_2` | 항성 화력 증폭 | 2 | `damage` | 0.26 | 5 | PASS |
| `rapid_2` | 초고속 장전 | 2 | `rate` | 0.26 | 5 | PASS |
| `engine_2` | 이온 엔진 | 2 | `speed` | 0.15 | 5 | PASS |
| `hull_2` | 강화 장갑 | 2 | `hp` | 35 | 5 | PASS |
| `velocity_2` | 가속 탄환 | 2 | `velocity` | 0.26 | 5 | PASS |
| `study_2` | 우주 분석 | 2 | `xp` | 0.22 | 5 | PASS |
| `critical_2` | 정밀 조준 | 2 | `crit` | 0.07 | 5 | PASS |
| `repair_2` | 자가 수리 | 2 | `regen` | 0.7 | 5 | PASS |
| `magnet_2` | 중력 수집기 | 2 | `magnet` | 0.231 | 5 | PASS |
| `shield_2` | 에너지 방벽 | 2 | `shield` | 25 | 5 | PASS |
| `shield_charge_2` | 쉴드 충전 회로 | 2 | `shield_regen` | 0.13 | 5 | PASS |
| `supply_2` | 보급 탐색 | 2 | `buff_drop` | 0.0022 | 5 | PASS |
| `power_3` | 항성 화력 증폭 | 3 | `damage` | 0.38 | 5 | PASS |
| `rapid_3` | 초고속 장전 | 3 | `rate` | 0.38 | 5 | PASS |
| `engine_3` | 이온 엔진 | 3 | `speed` | 0.22 | 5 | PASS |
| `hull_3` | 강화 장갑 | 3 | `hp` | 50 | 5 | PASS |
| `velocity_3` | 가속 탄환 | 3 | `velocity` | 0.38 | 5 | PASS |
| `study_3` | 우주 분석 | 3 | `xp` | 0.32 | 5 | PASS |
| `critical_3` | 정밀 조준 | 3 | `crit` | 0.1 | 5 | PASS |
| `repair_3` | 자가 수리 | 3 | `regen` | 1 | 5 | PASS |
| `magnet_3` | 중력 수집기 | 3 | `magnet` | 0.336 | 5 | PASS |
| `shield_3` | 에너지 방벽 | 3 | `shield` | 40 | 5 | PASS |
| `shield_charge_3` | 쉴드 충전 회로 | 3 | `shield_regen` | 0.19 | 5 | PASS |
| `supply_3` | 보급 탐색 | 3 | `buff_drop` | 0.0032 | 5 | PASS |
| `power_4` | 항성 화력 증폭 | 4 | `damage` | 0.54 | 5 | PASS |
| `rapid_4` | 초고속 장전 | 4 | `rate` | 0.54 | 5 | PASS |
| `engine_4` | 이온 엔진 | 4 | `speed` | 0.32 | 5 | PASS |
| `hull_4` | 강화 장갑 | 4 | `hp` | 70 | 5 | PASS |
| `velocity_4` | 가속 탄환 | 4 | `velocity` | 0.54 | 5 | PASS |
| `study_4` | 우주 분석 | 4 | `xp` | 0.45 | 5 | PASS |
| `critical_4` | 정밀 조준 | 4 | `crit` | 0.14 | 5 | PASS |
| `repair_4` | 자가 수리 | 4 | `regen` | 1.3 | 5 | PASS |
| `magnet_4` | 중력 수집기 | 4 | `magnet` | 0.472 | 5 | PASS |
| `shield_4` | 에너지 방벽 | 4 | `shield` | 55 | 5 | PASS |
| `shield_charge_4` | 쉴드 충전 회로 | 4 | `shield_regen` | 0.27 | 5 | PASS |
| `supply_4` | 보급 탐색 | 4 | `buff_drop` | 0.0045 | 5 | PASS |
| `chest_luck` | 상자 감별 | 2 | `chest_luck` | 0.1 | 3 | PASS |
| `greater_chest_luck` | 정밀 감별 | 4 | `chest_luck` | 0.2 | 2 | PASS |
| `missile` | 유도 폭발탄 | 3 | `missile` | 1 | 3 | PASS |
| `freeze` | 빙결 장판 | 3 | `freeze` | 1 | 3 | PASS |
| `cascade` | 연쇄 폭발 | 4 | `cascade` | 1 | 3 | PASS |
| `incendiary` | 성운 소이탄 | 2 | `incendiary` | 1 | 3 | PASS |
| `plasma` | 중입자 플라즈마 | 3 | `plasma` | 1 | 3 | PASS |
| `shrapnel` | 성간 파편탄 | 3 | `shrapnel` | 1 | 3 | PASS |
| `leech` | 생체 흡수탄 | 3 | `leech` | 1 | 3 | PASS |
| `execute` | 공허 처형탄 | 4 | `execute` | 1 | 3 | PASS |
| `knockback` | 반중력 탄두 | 2 | `knockback` | 1 | 3 | PASS |
| `rebound` | 도탄 코어 | 3 | `rebound` | 1 | 3 | PASS |
| `double` | 쌍열 포신 | 3 | `shots` | 1 | 2 | PASS |
| `pierce` | 관통 코어 | 1 | `pierce` | 1 | 3 | PASS |
| `burst` | 폭발 탄두 | 2 | `blast` | 30 | 3 | PASS |
| `seek` | 추적 프로세서 | 2 | `homing` | 1 | 1 | PASS |
| `chain` | 연쇄 번개 | 2 | `chain` | 1 | 3 | PASS |
| `drone` | 호위 드론 | 2 | `drone` | 1 | 3 | PASS |
| `orbit` | 궤도 위성 | 3 | `orbit` | 1 | 3 | PASS |
| `nova` | 정화 파동 | 3 | `nova` | 1 | 3 | PASS |
| `gravity` | 중력 방벽 | 3 | `gravity` | 1 | 2 | PASS |
| `rage` | 최후의 저항 | 3 | `rage` | 1 | 1 | PASS |
| `boss` | 행성 파괴자 | 4 | `boss` | 1 | 2 | PASS |
| `twin` | 분신 전투기 | 4 | `drone` | 3 | 1 | PASS |
| `sun` | 태양광선 | 5 | `sun` | 1 | 2 | PASS |
| `time` | 시간 왜곡 | 5 | `slow` | 0.35 | 1 | PASS |
| `storm` | 우주 폭풍 | 5 | `storm` | 1 | 2 | PASS |
| `revive` | 불사 프로토콜 | 5 | `revive` | 1 | 1 | PASS |
| `heart` | 초신성의 심장 | 5 | `heart` | 1 | 1 | PASS |
| `luck` | 별의 예지 | 5 | `luck` | 0.75 | 3 | PASS |
| `meteor` | 유성우 | 5 | `meteor` | 1 | 1 | PASS |
| `aegis` | 성운 방주 | 5 | `aegis` | 1 | 1 | PASS |
| `judgment` | 천상의 심판 | 6 | `judgment` | 1 | 1 | PASS |
| `nebula` | 무한 성운의 권능 | 6 | `nebula` | 1 | 1 | PASS |
| `creation` | 창조의 빛 | 6 | `creation` | 1 | 1 | PASS |
| `ruler` | 은하 절대자 | 6 | `ruler` | 1 | 1 | PASS |
| `celestial_luck` | 천구의 축복 | 6 | `luck` | 1.8 | 1 | PASS |
| `singularity` | 사건의 지평선 | 6 | `singularity` | 1 | 1 | PASS |
| `cataclysm` | 별의 종언 | 6 | `cataclysm` | 1 | 1 | PASS |
| `pulse_cell` | 과충전 펄스 셀 | 1 | `rate` | 0.18 | 5 | PASS |
| `lucky_shard` | 행운 파편 | 1 | `luck` | 0.12 | 5 | PASS |
| `alloy` | 성간 합금 | 1 | `hp` | 25 | 5 | PASS |
| `aim_module` | 궤도 조준기 | 2 | `crit` | 0.07 | 4 | PASS |
| `charge_core` | 고밀도 전하핵 | 2 | `damage` | 0.26 | 4 | PASS |
| `vacuum` | 진공 포획기 | 2 | `magnet` | 0.225 | 4 | PASS |
| `scatter` | 산개 포신 | 2 | `shots` | 1 | 2 | PASS |
| `thermal` | 열핵 장전 | 2 | `incendiary` | 1 | 3 | PASS |
| `reactor` | 쌍성 반응로 | 3 | `damage` | 0.38 | 3 | PASS |
| `medbay` | 구조 드론 | 3 | `regen` | 1.1 | 3 | PASS |
| `glacier` | 빙하 코어 | 3 | `freeze` | 1 | 3 | PASS |
| `gravity_well` | 중력 우물 | 3 | `gravity` | 1 | 2 | PASS |
| `flare` | 플레어 탄두 | 3 | `blast` | 35 | 3 | PASS |
| `bastion` | 성간 요새 | 4 | `shield` | 55 | 3 | PASS |
| `hunter` | 성운 사냥꾼 | 4 | `homing` | 1 | 2 | PASS |
| `vanguard` | 선봉 편대 | 4 | `drone` | 2 | 2 | PASS |
| `arc` | 아크 도약 | 4 | `rebound` | 1 | 3 | PASS |
| `stellar_drive` | 항성 도약로 | 4 | `speed` | 0.32 | 3 | PASS |
| `solar_forge` | 태양 단조 | 5 | `damage` | 0.75 | 2 | PASS |
| `astral_fortress` | 성간 성채 | 5 | `shield` | 120 | 2 | PASS |
| `eternal_orbit` | 영원의 궤도 | 5 | `orbit` | 3 | 1 | PASS |
| `lucky_constellation` | 행운 성좌 | 5 | `luck` | 1.05 | 2 | PASS |
| `void_cannon` | 공허 포신 | 5 | `pierce` | 4 | 1 | PASS |
| `nova_engine` | 천공의 가속 | 6 | `rate` | 1.44 | 1 | PASS |
| `immortal_hull` | 불멸의 선체 | 6 | `hp` | 260 | 1 | PASS |
| `star_luck` | 별무리의 가호 | 6 | `luck` | 3 | 1 | PASS |
| `celestial_orbit` | 천체 고리 | 6 | `orbit` | 6 | 1 | PASS |

## 10. P2-04 review additions

Independent review by a fresh Claude Opus 5.5 context, 2026-10-12. The harness now has 368 keys (13 added, 3 repaired) and passes with only N1-N3 differing.

| ID | Severity | Finding | Source | Godot | Status |
|---|---|---|---|---|---|
| R1 | low (logic) | Order of the leech heal and the kill explosion of a kind-12 meteor. The source heals `2 x leech` first and then applies the explosion to the player; Godot applied the explosion first, so a hit that the heal would have covered started the death sequence (up to 6 HP difference). | `engine.py` 1333 (leech), 1349-1353 (explosion, then creation heal) | `run_state.gd` `tick` kill loop | Fixed in P2-04: the leech line moved before `Effects.on_kill` / `death_explosion`. Regression: harness `leech_heals_before_kill_explosion` (failed before the fix: Arcade `[3.0, False, 1]`, Godot `[0.0, True, 1]`), two checks in `card_logic_fixes_test.gd`. |
| R2 | audit defect (test only) | `impact_pierce_0/1/2` compared nothing: the first tick rescales the 1000 HP fixtures to 1250 (spawn scale 0.8 before 60 s), so `hp < 1000` counted zero hits on both sides and the shot was always consumed (`[0, 0]` three times). The "pierce 7/7 match" row of section 6 therefore rested on the four firing keys only. | `engine.py` 1226-1284 | `run_state.gd` `tick` bullet loop | Repaired: the keys report the hit count against 1250, the sorted HP list and the surviving shots, and `impact_pierce_3` (shot survives three targets) was added. Equal on both sides. |
| R3 | audit weakness (test only) | The `crit` stat was excluded from the apply comparison on both sides (it is forced to -0.05 for determinism), so the six crit cards compared no crit value. | `engine.py` `apply` | `run_state.gd` `_apply_card` | Repaired: every apply row now also reports `crit + 0.05`. Equal for all 126 cards (0.15, 0.20, 0.35, 0.50, 0.70, 0.28 for the six crit cards). |
| R4 | audit weakness (test only) | `close()` used `abs_tol=2e-3`. That is wider than a whole stage of `supply_0..4` (0.001-0.0045), than the 0.1% divine weight and than the 0.02% divine chest chance, so a wrong small value could pass. | — | — | Tightened to `abs_tol=1e-6` (`rel_tol` stays 1e-5 for float32 positions). No key changed its result. |
| R5 | coverage added, no difference | Interactions the audit had not executed: shrapnel and rebound fragments start inside the meteor that spawned them with an empty hit list and strike it again on the next tick (`impact_shrapnel_3_followup`, `impact_rebound_3_followup`); homing caps of 30/45/60 degrees with a steep target (`homing_steep_*`; the old `homing_*` fixture only bound the 30 degree cap); drone rounds inherit plasma, pierce, the pierce buff, missile and rebound (`drone_shot_inherits_procs`); gravity orb count 1/2/4 and the cap of four (`skill_gravity_orbs_*`; the old keys were identical for every rank). | `engine.py` 663-671, 1201-1210, 1263-1271, 1301-1317 | `card_effects.gd`, `run_state.gd` `fire_bullet` | Equal. |
| R6 | note, no fix | At the 180-shot cap the source checks the cap once and then adds every shrapnel fragment (up to 187), trimming the oldest shots at the end of the tick; Godot checks per fragment and never drops an older shot. | `engine.py` 1268-1271, 1284 | `card_effects.gd` `secondary` | Recorded. Only which shots exist at the cap differs; no rule or statistic depends on it. |
| R7 | note, no fix | Screen rotation direction of orbit satellites, the drone ring, gravity orbs, the shot fan order and shrapnel is mirrored, because the same angle formulas run in y-down space (the general case of N3). The harness fixtures are symmetric about the horizontal axis and cannot see it. | `engine.py` 399-402, 801, 1137-1139, 1308 | `card_effects.gd` `drone_position`, `skills`, `hostile_step` | Recorded. Hit sets over time are statistically the same; a presentation-side choice for P6-02. |
| R8 | existing test adapted | `special_integration_test.gd` "leech cannot revive after a fatal on-death explosion" used `leech = 20` (+40 HP, unreachable: the card caps at 3) with 1 HP and relied on the explosion landing before the heal. With the source order (R1) that fixture survives, as it does in the source. | `engine.py` 1333, 1352 | `tests/special_integration_test.gd` | Fixture changed to `leech = 3` (1 + 6 < 28, still fatal); the assertion text and intent are unchanged. |

Reviewer judgement of sections 2-8:
- F1-F7: each fix was read against the source and is correct and complete (details in the P2-04 handoff). Revert-proof of the keys written after the fixes: F2 reverted -> `execute_through_2_shields`, `execute_through_3_shields` fail; F5 reverted -> `treasure_with_20_enemies` fails; F6 reverted -> `drone_homing_target_is_player_target` fails; F7 reverted -> the four `shot_bounds_*_out` keys fail. `card_logic_fixes_test.gd` fails in each case as well.
- N1-N5: agreed, no fix needed. N5 was re-read: crit `min(0.8, 0.05 + crit)` per shot with double damage, drop chance `min(0.08, 0.01 + buff_drop + 0.03 with the luck buff)`, no drop from a treasure meteor, at most 8 pickups; both sides read the same.
- Source line references in section 2 are one line low for the execute (`engine.py` 1258-1259) and the shot removal (1284).
- Verification scope after P2-04. Executed against the unmodified source: apply of all 126 cards (stats including crit, max HP, HP, shield, invincibility, stage count, luck multiplier), 239 non-apply keys covering 40 of the 48 effects, the 9 buffs, and the progression rules of section 8. By reading only: crit chance, buff drop chance, the `luck` buff's +3%, the draw sampler, revive (also covered by the death and reward differentials). Apply only (no separate behaviour exists): `hp`, `heart`, `nebula`, `aegis`, `ruler`. Not tested at all: anything on screen, real random streams, card effects against each special enemy kind (P3-01), long mixed play (HV-02).
