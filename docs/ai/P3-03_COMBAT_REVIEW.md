# P3-03 — Combat integration review

Date: 2026-10-12 KST. Reviewer: Codex; assigned model/effort Astra High (the user confirmed proceeding after the model prompt; the tools do not expose an independent active-effort identifier).
Base: `c19ae26cd3fd5cdb4c79b0672a0de895683c898e`. Local edits are not committed.

## Outcome and completion boundary

Automated combat integration checks PASS after one gameplay fix, G1. **P3-03 remains BLOCKED on the temporal-cap decision**, so P3-02 is still awaiting final acceptance. No bulk parity promotion, phase completion, prototype completion, or permission to start P5-02/P6-01 is implied.

The master plan P3-02 explicitly requires resolving a conflict between five contacts/five summons and the global cap; the implementer's description of the existing policy as “deliberate” is not evidence of the user's approval. No new policy has been applied.

## G1 — Shockwave damage used the pre-movement player position (fixed)

- Original `reference/arcade/engine.py`, `Game.tick`: player movement, comet trail damage, then expanding shockwave damage.
- Godot `scripts/core/run_state.gd`, `tick`: waves ran before movement, regeneration and trail processing. This could damage a player who dodged out in that step, miss one who entered the wave, or let the wave win the invincibility window instead of the stronger overlapping trail.
- Added `tests/combat_gate_snapshot.gd` and `tests/compare_arcade_combat_gate.py`: 15/60/120 FPS through the real `advance_frame`/`Game.update` paths, left/stationary/right motion, with/without a concurrent comet trail. Compare HP, hits, mirrored player coordinates, invincibility and hazard counts with strict numeric tolerances.
- Failing first: 12/18 comparisons failed against unchanged `c19ae26` gameplay. Snapshot `validation/quiet-combat_gate_snapshot-56be098a8f1f4123950f8b0a73267c21.log`. The nine overlapping-trail cases plus `moving_wave_15_1`, `moving_wave_60_1`, `moving_wave_120_-1` differed. Example at 60 FPS moving right: Arcade HP 1000/hits 0, Godot HP 966.399066666667/hits 1. This is a gameplay failure, not a fixture adjustment.
- Fix: move `SpecialEnemies.step_waves` immediately after the trail loop, before the enemy loop. No balance values changed.
- First fixed snapshot: `quiet-combat_gate_snapshot-a4af240f85c04762b288539fa8f1a2e6.log`, 18/0. Final regression snapshot: `quiet-combat_gate_snapshot-4d118939a12840faa74fe9a606c33830.log`, 18/0.

## Review and integration scope

Read the preceding P2-04/P5-01/P3-01/P3-02 handoffs and actual diffs since baseline `3aee103`; inspected RunState frame/tick/death/damage flow, card effects, progression/modal handoffs, boss lifecycle/attacks/special mechanics and the enemy audit/fix evidence against the preserved Arcade source. Reused preceding task-level findings and their documented exclusions, not a claim that every source line was newly re-audited.

- P3-02 E1 temporal glide, E2 mirrored rotations/teleport bounds, E4 hostile bounds, E5 offscreen culling and N1 hazard/invincibility ordering: read changes and source, reran the 65-check fix suite and enemy differential. G1 adds a moving-player case that the standing-player audit missed.
- Cards/rewards: reroll, staged special choices, ordinary/special chest plus queued level-up, reveal locks, leech/kill ordering, capped cards, shield/combo/revive and death settlement exercised by the existing focused suites and source comparisons.
- Bosses: entry cleanup, spawn exclusion except intentional boss-owned summons, phase thresholds, cores/tethers/rotating lasers/compression, pause/card boundaries, simultaneous death and post-boss ordinary-spawn return covered by the existing boss foundation/integration/special suites and differential fixtures.
- Added `tests/combat_gate_test.gd`, 30/0: five temporal contacts through shield, phase and invincibility; real frame loop at 15/60/120; pause/card freeze then exactly five summon emissions; wreck contact exclusion, terminal freeze, both boss-entry cancellation boundaries.
- The new boundary fixture initially asserted that all five summoned meteors remained alive. Three assertions failed because materializing at the player can kill a meteor by body contact immediately. The test now counts actual summon emissions, not surviving enemies; no gameplay change for that fixture correction. Initial log `quiet-combat_gate_test-ddd81f59841440de81388bbc84ac87b6.log` retained.
- `special_mixed_soak_test.gd` already loops 15, 60 and 120 simulation steps per second, two simulated minutes each, all 25 non-boss kinds and six hazard collections, bounded arrays/finite positions and pause freeze. Fresh run passes 18/0. Corrected the stale PROJECT_STATE claim that the rate matrix was not exercised. This is simulation coverage, not measured rendered FPS or difficulty.
- Five-minute bot loop: 300 simulated seconds, 681 kills, level 24, 8 chests, 10/0 assertions. It uses artificial survivability, so it is not a fairness or human-playthrough result.
- P5-01 counters/persistence suites and comparisons pass as regression only. Their independent design review still belongs to P5-02.

## Pending decisions and known differences

### Blocking: temporal hit reservations at the 20-meteor ceiling

Current `has_spawn_slot` counts enemies plus reservations. At 18 enemies, five contacts reserve only two; at 20, none. No reservations are accepted during a boss fight; boss entrance clears existing ordinary reservations. The old 27-check temporal suite explicitly expects the two-reservation behavior, so its PASS is not proof of the user's five-summon requirement.

The user was asked to choose:
1. Recommended: preserve all five reservations, keep at most 20 live meteors, summon queued ones as space becomes available after the warning (delay can exceed 0.8 s).
2. Let hit-triggered summons exceed the live cap after 0.8 s (possible density/performance growth).
3. Explicitly accept the current drop-at-cap rule (relaxes the original five-contact requirement).

Do not invent approval or change the global cap. Once answered, implement only the selected behavior, update reservation/cap tests and repeat affected integration checks. Existing successful evidence for unchanged behavior remains usable.

### E3 sniper collision

Godot uses swept collision; original fast bullets can skip a stationary player. Retained as a recorded extension, not “equal to source.” P3-01's decision item remains open. Five enemy-comparison keys allow this difference; that allowance covers the whole key, not just the damage field, so these five keys are not exhaustive equivalence evidence. Temporal volley/hatch children and rush randomness also have the audit's documented limits. No visual/fairness acceptance is asserted.

Other deliberate differences (queued chest priority, death draw/input lock, caps and mirrored rotation notes) retain their previous documented scopes.

## Evidence and environment

Canonical new evidence: `validation/20261012-p3-03-regression-summary.log`, including commands, raw final output, unique log paths, base identity and Git blob hashes for changed code/fixtures.

- 35 Godot suites: **1842 counted checks, 0 final failures**, all final exits 0. Foundation prints no count; repeats are not added.
- 12 Python comparators: **920 checks, 0 unexpected differences**, separately counted. Cards allow 3 notes, enemies allow 5 E3 notes; “920 source equalities” would be inaccurate.
- Official Funplay MCP: `get_project_info`, `get_scene_info`, `get_scene_tree` before work; after changes `get_script_errors` checked 103 GDScript files/0 errors, `get_console_logs` error filter returned 0 editor-log lines, `get_play_state` false/main.tscn/time scale 1.
- Quiet tests use headless/Dummy audio/windowless owned processes and GUID logs; no GUI Play/Stop, direct HTTP, audio, addon edit or reference edit.
- Restricted test processes emitted Godot's native root-certificate-store diagnostic. The exact same new 30-check suite outside the sandbox passed with no diagnostic (`quiet-combat_gate_test-790f248f8f6645f4b4aec3351c7e4d93.log`). This is environment-specific evidence, not a claim that all log files contain no errors.
- Storage comparison initially hit a sandbox PermissionError creating a child of its fresh temp directory, before any comparison. Approved outside-sandbox retry passed 23/0 without changing the test or real records. Initial error retained in the summary.
- Human gates HV-01/02/03/04/05/06 are still pending as applicable; no image, sound, input-device, rendered-performance or event-machine claim.

## Handoff

Changed gameplay: `scripts/core/run_state.gd` only.
New tests: `tests/combat_gate_test.gd`, `tests/combat_gate_snapshot.gd`, `tests/compare_arcade_combat_gate.py`.
Documentation: this report, PROJECT_STATE, TASKS, SOURCE_PARITY_MATRIX, TEST_PROTOCOL, HANDOFF_LOG and CURRENT_TASK; new validation logs.
Existing untracked UID files are preserved. No commit or push.

Next action: user decides the temporal-cap policy; Codex Astra High closes the remaining P3-03 criterion. Only then start P5-02 (Codex Astra High, separate claim); P6-01 remains Claude Opus after both gates. Claude must not treat this blocked handoff as a completed gate.
Queue progress remains **16/31 (51.6%)**. This task count is not a gameplay-completeness percentage.

## Resolution of the blocker (2026-10-12, Claude Opus 5.5, on the user's instruction)

Codex reached its usage limit; the user asked Claude to continue and answered the policy question with a new rule instead of the three options above:

- Ordinary meteors keep the ceiling of 20.
- A meteor summoned by a temporal hit is a weakened temporal meteor (health and size differ), not an ordinary one.
- Summoned meteors have their own ceiling of 10.

Implemented: `run_state.gd` (`SUMMON_CAP` 10, `SUMMON_HEALTH` 0.4, `SUMMON_SIZE` 0.7, `summoned_count`, `has_spawn_slot` ignores summoned meteors and reservations, `queue_temporal_summon` uses the separate ceiling, summons are flagged `summoned`), `special_enemies.gd` (`SUMMONED_BULLET_COUNT` 5). The factors 0.4 / 0.7 / 5 are implementer defaults; the user gave no numbers. At 18 or 20 ordinary meteors five contacts now reserve five summons. Beyond ten summoned-plus-reserved a contact reserves nothing; boss rules are unchanged.

Tests: `enemy_logic_fixes_test.gd` 73/0 (new cases for the ceiling, weakening and volley), `temporal_enemy_test.gd`, `special_integration_test.gd`, `special_mixed_soak_test.gd` adapted to the two ceilings, `combat_gate_test.gd` 30/0 unchanged. Full run: 35 suites 1850/0, 12 comparisons 920/0, compile 103 files 0 errors (`validation/20261012-p3-03b-regression-summary.log`).

Limits: this last change was implemented and tested by the same model (no cross-model review); it should be re-read at P5-02 or P6-04. Whether hatching-meteor children should also move to the separate ceiling is an open question for the user. E3 and the human gates are unchanged. Queue progress: 18/31.
