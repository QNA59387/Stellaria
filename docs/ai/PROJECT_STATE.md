# PROJECT_STATE — Stellaria Godot Migration

**Canonical current-state document.** If this file disagrees with any other document, this file wins.
Update it whenever compile, test, runtime, or blocker status changes. Keep it concise.

Plan 1.1 (2026-10-12, user decision): **functional-first**. Until the PROTOTYPE milestone only rules, data and plain operable UI are built; sound, copy, effects and appearance come afterwards ([MASTER_PLAN.md](MASTER_PLAN.md) section 1A). The queue has 31 tasks.
TASKS.md is synchronized. This documentation-only update does not change the implementation/test baseline below or promote any parity row.
Read-only inspection confirmed a clean working tree before planning, an idle claim, the saved regression summary, and special-card source semantics.

- Last updated: 2026-10-12 20:40 KST
- Updated by: Claude Opus 5.5, fresh review context (P2-04: P2-02 audit and P2-03 fixes accepted with one more fix)
- Project: `Stellaria_Godot_Development`, Godot 4.6.3-stable (official), GDScript, GL Compatibility renderer
- Project root: `C:\Users\김은준PC\Documents\Codex\2026-09-11\new-chat\Stellaria_Godot`
- Original source: Python Arcade *STELLARIA v30.0*. Preserved copy is `reference/arcade/` (read-only reference), 192 files. Provenance verified by SHA-256 on 2026-10-12 (P1-01): all 192 files match `reference/source_manifest.json`, the manifest origin folder `Downloads\Stellaria_v30.0`, and `Downloads\Stellaria_v30.0 (2).zip`. See §4 item 7 for copies that do **not** match. Evidence: `validation/20261012-p1-01-source-identity.log`.

## 1. Snapshot

| Area | Status | Evidence (date/time KST) |
|---|---|---|
| Funplay MCP connection | WORKING (Claude desktop and Claude Code) | `get_project_info` via official MCP from Claude Code, 2026-10-11 23:40. Tool profile `full`, port 8765, editor not playing. |
| Main scene | `res://scenes/main.tscn` (root `MainMenu`, `scripts/ui/main_menu.gd`) | `project.godot` `run/main_scene`; confirmed by `get_project_info`. |
| Autoloads | `App` (`scripts/core/app.gd`), `FunplayMcpRuntimeBridge` (addon) | Funplay `list_autoloads`, 2026-10-11. |
| Compile status | **PASS — 90 GDScript files, 0 errors** | Funplay `get_script_errors` from the P2-04 review, 2026-10-12 20:35 (editor not playing). |
| Automated tests (latest code) | **PASS — 1654 checks / 0 failures across all 31 `tests/*_test.gd` suites** | Full regression 2026-10-12 about 20:30 (P2-04), `validation/20261012-p2-04-regression-summary.log`. See §2. |
| Automated tests (stale) | None. | — |
| Python differential (`compare_arcade_*.py`) | **PASS — 574 checks / 0 failures across 8 scripts** (`compare_arcade_cards.py` 368, strict with 3 recorded notes) | `validation/20261012-p2-04-regression-summary.log`. See §2. |
| Runtime (visual) | Not verified. Nothing added on 2026-10-12 (special chest modal, reroll, boss codex, bar markers, death overlay) has been seen on screen, and no music has been heard. | — |
| Human playtest | **No recorded full human playthrough for any phase.** | — |
| Git working tree | **Repository initialized 2026-10-11** (branch `main`, local only, no remote). Baseline commit `3aee103` = tree unchanged, 930 files. `core.autocrlf=false` set locally. | `git log`, P0-04. |

Current totals are 1654 suite checks plus 574 Python differential checks (§2). Do not add the two into one number; older figures are superseded.

## 2. Latest automated results (full regression after the P2-04 review, 2026-10-12 about 20:30 KST, Claude Code subagent)

All 31 `tests/*_test.gd` suites were run through `tests/Run-QuietTest.ps1` on the P2-04 working tree (P2-03 commit `1b63dde` plus the review changes: leech order fix R1, harness and test additions). **1654 checks / 0 failures / 0 `SCRIPT ERROR`** (`foundation_test.gd` prints no count). Summary: `validation/20261012-p2-04-regression-summary.log`. The same reviewer first reproduced the implementer figures on the unmodified `1b63dde` tree (1645/0 and 561/0): `validation/20261012-p2-04-baseline-regression-summary.log`.

| Suite | Checks | Result | Log (`validation/`) |
|---|---|---|---|
| `advanced_special_batch_test.gd` | 42 | PASS | `quiet-advanced_special_batch_test-cbe10ece5022412a906efd08f0f1b5ed.log` |
| `boss_attack_patterns_test.gd` | 61 | PASS | `quiet-boss_attack_patterns_test-d4f27e7ebc3344f5bb8f67ec1334a537.log` |
| `boss_codex_music_test.gd` | 62 | PASS | `quiet-boss_codex_music_test-b7ba5385b0e745948c14585d367a845c.log` |
| `boss_foundation_test.gd` | 63 | PASS | `quiet-boss_foundation_test-ced21b8daaa54918b8c0dec56b39f5f8.log` |
| `boss_integration_test.gd` | 98 | PASS | `quiet-boss_integration_test-a19b1a4c0e1248f19d5ccae3783cf8f0.log` |
| `boss_rewards_test.gd` | 115 | PASS | `quiet-boss_rewards_test-f76b09af9dca405692fb54f7183fdd56.log` |
| `boss_special_test.gd` | 99 | PASS | `quiet-boss_special_test-6be8d279e53f4755a99c51b29a71274d.log` |
| `card_effects_test.gd` | 88 | PASS | `quiet-card_effects_test-4f48713d97fd458b900d3ee611b81c37.log` |
| `card_logic_fixes_test.gd` | 63 | PASS | `quiet-card_logic_fixes_test-b4d7d03863aa469e8e03447ee0866a68.log` |
| `combat_parity_test.gd` | 201 | PASS | `quiet-combat_parity_test-3f027b1179c144db9e010c24b846084c.log` |
| `comet_enemy_test.gd` | 21 | PASS | `quiet-comet_enemy_test-749970b205904531b0f0ace14272b945.log` |
| `death_sequence_test.gd` | 58 | PASS | `quiet-death_sequence_test-2e3b581c0f394b109dcf8667586f6c05.log` |
| `echo_enemy_test.gd` | 21 | PASS | `quiet-echo_enemy_test-d7cf326d64444714a7093d1f10d048ba.log` |
| `enemy_combat_test.gd` | 76 | PASS | `quiet-enemy_combat_test-46489262f6404ec3a4b24ffa572d27b0.log` |
| `explosive_enemy_test.gd` | 23 | PASS | `quiet-explosive_enemy_test-583c98d7659748e195a35f269e15889f.log` |
| `foundation_test.gd` | n/a (0 failures) | PASS | `quiet-foundation_test-23b6bcb2f52d4a7e9828ebb57cc5ceb9.log` |
| `hatching_enemy_test.gd` | 22 | PASS | `quiet-hatching_enemy_test-5d5d1982a970404cb0a46854ace4aae8.log` |
| `isolated_script_diagnostics_test.gd` | 5 | PASS | `quiet-isolated_script_diagnostics_test-53cf53ddfacf4e429f1b7152ba3458e3.log` |
| `phase1_test.gd` | 156 | PASS | `quiet-phase1_test-a707faf187264334a452f52643e8ded4.log` |
| `phase2_end_to_end_test.gd` (300 s bot: 576 kills, Lv.24, 6 chests) | 10 | PASS | `quiet-phase2_end_to_end_test-8f4e4bcaee5f41e095e60e945a6b78dd.log` |
| `phase2_followup_test.gd` | 52 | PASS | `quiet-phase2_followup_test-b022c5323d4744f49b8e9c3ce1aefa29.log` |
| `phase2_test.gd` | 27 | PASS | `quiet-phase2_test-61fb3683b56c47a6a6e8c40f752e547a.log` |
| `progression_scaffold_test.gd` | 10 | PASS | `quiet-progression_scaffold_test-cb452fe1c0934ad5adea50177a1756b9.log` |
| `pulse_core_enemy_test.gd` | 26 | PASS | `quiet-pulse_core_enemy_test-a04b094b30854b63b760b8adb8877e54.log` |
| `ranged_support_batch_test.gd` | 55 | PASS | `quiet-ranged_support_batch_test-edbdf215fd364dd29448c68d6bc9a15e.log` |
| `shockwave_enemy_test.gd` | 30 | PASS | `quiet-shockwave_enemy_test-8dabee9acc4849ccb3b5e8434bdf17b7.log` |
| `special_enemies_test.gd` | 28 | PASS | `quiet-special_enemies_test-906e07b9a268444eb72093a691f4c141.log` |
| `special_integration_test.gd` | 70 | PASS | `quiet-special_integration_test-812dc6a77b24429cba96207e382c10eb.log` |
| `special_mixed_soak_test.gd` | 18 | PASS | `quiet-special_mixed_soak_test-3d376c95017d4a509e406264bed1de90.log` |
| `temporal_enemy_test.gd` | 27 | PASS | `quiet-temporal_enemy_test-ff8bc0ce35b045c4a7cf52412aff6d90.log` |
| `void_mine_enemy_test.gd` | 27 | PASS | `quiet-void_mine_enemy_test-fadeb747bb3b4ccfbcf8b633914f1a2b.log` |

Python differential against `reference/arcade/` (Python 3.14.5, arcade 3.3.3), all through the quiet runner — **574 checks / 0 failures**, counted separately from the suites above (one line per script in `validation/20261012-p2-04-regression-summary.log`):

| Script | Checks | Result |
|---|---|---|
| `compare_arcade_boss_attacks.py` | 12 | PASS |
| `compare_arcade_boss_codex.py` | 8 | PASS |
| `compare_arcade_boss_integration.py` | 25 | PASS |
| `compare_arcade_boss_rewards.py` | 55 | PASS |
| `compare_arcade_boss_special.py` | 35 | PASS |
| `compare_arcade_cards.py` | 368 | PASS |
| `compare_arcade_combat.py` | 54 | PASS |
| `compare_arcade_death.py` | 17 | PASS |

`compare_arcade_cards.py` is strict since P2-03: it fails on any difference except three recorded notes (N1-N3 of `P2-02_CARD_AUDIT.md`), which it lists as `notes=3`. P2-04 tightened its absolute tolerance from 2e-3 to 1e-6, repaired three keys that compared nothing (`impact_pierce_*`), added the crit value to every apply row and added 13 keys (368 in total).
Bot runs use high HP / invincibility; they prove loop stability, not difficulty or fairness. The 300 s bot now reports 576 kills, Lv.24, 6 chests; the figure moves whenever a change shifts the RNG stream or the shot bounds (522 kills at the baseline, 680 after P4-01, 682 after P2-01). `special_mixed_soak_test.gd` was run once at its default settings; the 15/60/120 step matrix was not separately exercised.

## 3. Implementation vs verification by phase

| Phase | Implementation | Automated verification | Human verification |
|---|---|---|---|
| 1 Foundation | Implemented | Passing (phase1, current) | Not recorded |
| 2 Core combat & progression | Mostly implemented; death sequence ported in P2-01 (chest/merge presentation and result tabs still partial; card/buff/progression logic audited, fixed and accepted in P2-02/P2-03/P2-04) | Passing (phase2 suites, `death_sequence_test` 58/0, death differential 17/0, `card_logic_fixes_test` 63/0, card differential 368/0; P2-01 accepted by P4-04, cards by P2-04, logic only) | Not recorded — **phase not complete** |
| 3 Special enemies & effects | 25 non-boss kinds have behavior code | Mixed integration and all per-enemy suites passing (current, 23:42) | Not recorded — final visuals/sound pending |
| 4 Boss battles | Spawn/phases/attacks/integration, tier-7 rewards, boss codex text and music selection implemented | Rewards reviewed in P4-02, codex text and music selection in P4-04 (logic only; `boss_codex_music_test` 62/0, differential 8/0). Bar markers fixed in P4-04 but not promoted (never seen) | Not recorded — HV-04 (bosses, rewards, bar markers) and HV-05 (music, never heard) pending |
| 5 Event meta | **Not implemented** (badges, storage, name/ID, leaderboard). Special cards are done under Phase 4. | — | — |
| 6 UI, balance, release | **Not started** (tutorial, settings, ranking UI, music, final visuals) | — | — |

Detailed per-feature status: `docs/ai/SOURCE_PARITY_MATRIX.md`.

## 4. Known blockers and risks

1. Version control: resolved by P0-04 (local Git, baseline `3aee103`). No remote; nothing is pushed. Claude commits locally at sensible checkpoints (user decision 2026-10-12); Codex commits only on request.
2. Stale boss attack test: resolved by P0-02 (61/0 on current code).
3. Claude Code (local) can run `tests/Run-QuietTest.ps1`, Python and Git. The cloud/desktop Claude session still cannot; it is limited to file access and Funplay MCP.
4. Python differential fixed by P0-07: all four `compare_arcade_*.py` scripts use `Run-QuietTest.ps1`, which supplies headless/Dummy-audio/windowless execution, GUID logs, bounded waits and owned-process termination. The 2026-10-12 run passed 126/0 and preserved the old fixed-name logs byte-for-byte.
5. Stray files: `new_gd_script.gd` at the project root (user-saved shockwave fixture, keep), `*.tmp` files in `tests/` and `scripts/core/` (ignored by `.gitignore`). Do not delete without user approval.
6. `.funplay/skills/funplay-godot-project.md` still says tool profile `core`; the live server reports `full`. Regenerating it is Funplay-owned; harmless.
7. Source copies (P1-01, hashes): `Downloads\Stellaria_v30.0.zip` (13 differing files incl. `engine.py`, `upgrades.py`, `main.py`, `config.py`; 83 missing) and `new-chat\outputs\Stellaria_v30.0` (18 differing files incl. `engine.py`, `upgrades.py`, `main.py`, `storage.py`; 120 missing) are **different builds**. Never use them as parity sources; `reference/arcade/` stays canonical.
8. The preserved snapshot does not contain `cloudflare/` (`worker.mjs`, `schema.sql`, migrations) or `leaderboard.example.json`, which exist only in the origin folder. `MASTER_PLAN.md` P5-03 names `cloudflare/` as source. User decision 2026-10-12: the Cloudflare shared leaderboard (sharing rankings between computers) is applied only after the base game is fully built, so P5-03/P5-04 stay last before release and nothing is needed from `cloudflare/` until then; how to provide those files is decided when P5-03 opens. The origin folder also holds `leaderboard.json` and a `leaderboard-test-*/scores.db`; agents did not open them and must not copy them into the project.
9. Evidence identity: the 2026-10-11 logs (1349/126) describe commit `d063556` code; P4-01 changed gameplay code, so §2 now lists the 2026-10-12 run on the P4-01 tree.
14. P2-02/P2-03/P2-04 result: the P2-02 audit (340 executed comparisons, seven logic findings F1-F7, five notes) and the P2-03 fixes were accepted by the P2-04 fresh review. Each F2/F5/F6/F7 regression key was proved by reverting its fix. The review found one more logic difference and fixed it (R1: the leech heal now lands before the kill explosion of a kind-12 meteor, as in the source), and three weaknesses of the audit harness, all repaired (R2 `impact_pierce_*` compared nothing, R3 crit value not compared at apply, R4 tolerance too wide for small values); two further differences are recorded without a fix (R6 shrapnel at the 180-shot cap, R7 mirrored rotation direction). `compare_arcade_cards.py` now has 368 keys and passes with N1-N3 differing by design. Verification scope and limits: `docs/ai/P2-02_CARD_AUDIT.md` section 10. Random chances (crit, buff drop) are verified by reading only; nothing was seen on screen; HV-01 and HV-02 stay pending.
12. Editor import (observed 2026-10-12 17:17): `.import` files now exist for the eight music tracks and `chest_special.png`, so a real run will play music and draw the source special-chest sprite. Neither has been heard or seen.
13. Open user decision from P4-04: the source allows ESC/pause, the guide and give-up during the death sequence (pausing holds the death clock); Godot refuses all input there because MASTER_PLAN P2-01 says so. Kept as a recorded difference unless the user wants source behavior.
11. P2-01 decisions and known differences (details in `HANDOFF_LOG.md`): during the death sequence no chest or level-up draw can open (the source opens one and then never ends the run); HP is held at 0 (the source lets leech/regen refill the bar while dying); the dying rules apply from the moment of death inside the fatal tick (the source finishes the current frame's remaining sub-steps at normal speed); pause, codex and probability screens are refused while dying. The source overlay vignette (eight inset boxes) and camera drift toward the wreck are not ported (P6-02).
12. P4-04 findings (details in `HANDOFF_LOG.md`): (a) fixed — the boss health bar was tinted with `modulate`, which also tinted its child phase markers with the fill colour, so a marker was invisible until HP had already fallen below it; `run.gd` now uses `self_modulate` and the source marker tints; (b) the source lets the player pause (ESC), open the guide (H) and give up from the pause menu during the death sequence; Godot refuses all input there, following `MASTER_PLAN.md` P2-01 — a deliberate difference that P2-01 had left as an open question; (c) the rest of the fatal frame still advances the world at normal speed (as in the source) while the ship and the run clock stop at once; (d) music: the source plays `early1` in the menu and keeps it running into the run; Godot has no menu music and restarts the track on every new run because the player belongs to the run scene, and the older `ambient.wav` loop (never played by the source) still runs under the music — both left for the presentation track (P6-08, HV-05); (e) `world.gd` hit/skill flashes fade in real time during the 0.28× death sequence (presentation only).
10. P4-01 decisions and known differences (details in `HANDOFF_LOG.md`): (a) the source 1% special-chest roll for treasure chests is included, on Claude's recommendation with no objection from the user; (b) when a level-up and a chest pickup fall in the same tick the source overwrites the special cards with the level-up draw while the special-draw flags stay set — Godot instead finishes the special draw and then shows the queued level-up, so no reward is lost (`DIFFERS_FROM_ORIGINAL`, deliberate); (c) `high_cards` and other result statistics are left to P5-01; (d) `assets/ui/chests/chest_special.png` was copied from the source but the editor has not imported it yet, so the tier-7 chest is drawn with the tinted divine sprite until the editor rescans.
11. P4-02 findings (details in `HANDOFF_LOG.md`): (a) fixed — `run.gd` `_confirm_chest_card` hid the modal of a level-up queued behind an ordinary chest, leaving the game paused with invisible cards; (b) the same-tick difference in item 10(b) also covers ordinary chests, and the source behavior was reproduced by running `engine.py`; (c) Godot closes a special draw when no special stage is left, where the source would stay stuck (unreachable through chests, relevant if P5-01 grants special stages another way); (d) for P2-01: the source opens a chest touched during the death sequence and then never ends the run — do not port that; (e) the ordinary level-up reveal lock of `main.py` `cards_ready` (1.35 s, restarted by a reroll) does not exist in Godot and belongs to the presentation tasks.

## 5. Legacy documents

`MIGRATION_STATUS.md`, `FEATURE_MATRIX.md`, `README.md`, and `docs/*.md` (Korean) are the historical record up to 2026-10-11 and remain valid evidence sources. They are **not** canonical for current state after this date. Do not delete them.

## 6. Current task

See `docs/ai/CURRENT_TASK.json` (idle). `P2-03` and `P2-04` are done (accepted with one more fix, 2026-10-12); the review changes are uncommitted until the parent session commits them. Next: `P5-01` (local event meta, Claude Opus 5.5). 15 of 31 queue tasks are done (48.4%).
Astra High is reserved for three consolidated gates: `P3-03` combat, `P5-02` event meta, and `P6-03` final release.
P0-07 changed test tooling only; gameplay behavior and phase acceptance were not changed.
