# PROJECT_STATE — Stellaria Godot Migration

**Canonical current-state document.** If this file disagrees with any other document, this file wins.
Update it whenever compile, test, runtime, or blocker status changes. Keep it concise.

Plan 1.1 (2026-10-12, user decision): **functional-first**. Until the PROTOTYPE milestone only rules, data and plain operable UI are built; sound, copy, effects and appearance come afterwards ([MASTER_PLAN.md](MASTER_PLAN.md) section 1A). The queue has 31 tasks.
TASKS.md is synchronized. This documentation-only update does not change the implementation/test baseline below or promote any parity row.
Read-only inspection confirmed a clean working tree before planning, an idle claim, the saved regression summary, and special-card source semantics.

- Last updated: 2026-10-12 18:10 KST
- Updated by: Claude Opus 5.5 via Claude Code (P2-02 card/buff/progression audit; no gameplay changes)
- Project: `Stellaria_Godot_Development`, Godot 4.6.3-stable (official), GDScript, GL Compatibility renderer
- Project root: `C:\Users\김은준PC\Documents\Codex\2026-09-11\new-chat\Stellaria_Godot`
- Original source: Python Arcade *STELLARIA v30.0*. Preserved copy is `reference/arcade/` (read-only reference), 192 files. Provenance verified by SHA-256 on 2026-10-12 (P1-01): all 192 files match `reference/source_manifest.json`, the manifest origin folder `Downloads\Stellaria_v30.0`, and `Downloads\Stellaria_v30.0 (2).zip`. See §4 item 7 for copies that do **not** match. Evidence: `validation/20261012-p1-01-source-identity.log`.

## 1. Snapshot

| Area | Status | Evidence (date/time KST) |
|---|---|---|
| Funplay MCP connection | WORKING (Claude desktop and Claude Code) | `get_project_info` via official MCP from Claude Code, 2026-10-11 23:40. Tool profile `full`, port 8765, editor not playing. |
| Main scene | `res://scenes/main.tscn` (root `MainMenu`, `scripts/ui/main_menu.gd`) | `project.godot` `run/main_scene`; confirmed by `get_project_info`. |
| Autoloads | `App` (`scripts/core/app.gd`), `FunplayMcpRuntimeBridge` (addon) | Funplay `list_autoloads`, 2026-10-11. |
| Compile status | **PASS — 88 GDScript files, 0 errors** | Funplay `get_script_errors` from the P4-04 review, 2026-10-12, after the fix. |
| Automated tests (latest code) | **PASS — 1590 checks / 0 failures across all 30 `tests/*_test.gd` suites** | Full regression by the P4-04 reviewer 2026-10-12, `validation/20261012-p4-04-regression-summary.log`. See §2. |
| Automated tests (stale) | None. | — |
| Python differential (`compare_arcade_*.py`) | **PASS — 206 checks / 0 failures across 7 scripts** (`compare_arcade_death.py` now 17) | `validation/20261012-p4-04-compare-*.log`. See §2. |
| Runtime (visual) | Not verified. Nothing added on 2026-10-12 (special chest modal, reroll, boss codex, bar markers, death overlay) has been seen on screen, and no music has been heard. | — |
| Human playtest | **No recorded full human playthrough for any phase.** | — |
| Git working tree | **Repository initialized 2026-10-11** (branch `main`, local only, no remote). Baseline commit `3aee103` = tree unchanged, 930 files. `core.autocrlf=false` set locally. | `git log`, P0-04. |

Current totals are 1590 suite checks plus 206 Python differential checks (§2). Do not add the two into one number; older figures are superseded.

## 2. Latest automated results (full regression by the P4-04 review, 2026-10-12, Claude Code subagent)

All 30 `tests/*_test.gd` suites were run through `tests/Run-QuietTest.ps1` on commit `1f2f795` plus the uncommitted P4-04 diff (`run.gd` marker fix, added tests). **1590 checks / 0 failures / 0 `SCRIPT ERROR`** (`foundation_test.gd` prints no count). Summary with the per-suite `quiet-*.log` names: `validation/20261012-p4-04-regression-summary.log`; the log names in the table below are from the earlier P2-01 run and are superseded by that file. The same file holds the reviewer's baseline on the unmodified commit: 1578/0 and 201/0, equal to the implementer figures. Changed counts: `boss_codex_music_test.gd` 62 (was 60), `death_sequence_test.gd` 58 (was 48), `compare_arcade_death.py` 17 (was 12); every other suite is unchanged.

| Suite | Checks | Result | Log (`validation/`) |
|---|---|---|---|
| `advanced_special_batch_test.gd` | 42 | PASS | `quiet-advanced_special_batch_test-ca00e25f583b4225acb9bd335c2da535.log` |
| `boss_attack_patterns_test.gd` | 61 | PASS | `quiet-boss_attack_patterns_test-339b4420cbf44ab2b2d2687737060811.log` |
| `boss_codex_music_test.gd` | 62 | PASS | `quiet-boss_codex_music_test-3169f46bd15e4d79aa1d771913754095.log` |
| `boss_foundation_test.gd` | 63 | PASS | `quiet-boss_foundation_test-415b929e3ecc4bb89fc7ae0e568a2ce4.log` |
| `boss_integration_test.gd` | 98 | PASS | `quiet-boss_integration_test-b49cd29203c54df180321b32a07bb4a8.log` |
| `boss_rewards_test.gd` | 115 | PASS | `quiet-boss_rewards_test-96263d2f96b6449f813f21608c686343.log` |
| `boss_special_test.gd` | 98 | PASS | `quiet-boss_special_test-1cc8ca93943841f4a7e739d0bb3a7f85.log` |
| `card_effects_test.gd` | 88 | PASS | `quiet-card_effects_test-3962790400b840e39338594413b50990.log` |
| `combat_parity_test.gd` | 201 | PASS | `quiet-combat_parity_test-cf534bfd6efd49b2bb1d59e354bac116.log` |
| `comet_enemy_test.gd` | 21 | PASS | `quiet-comet_enemy_test-0d42797d2d80498f83dd7580fa431e06.log` |
| `death_sequence_test.gd` | 58 | PASS | `quiet-death_sequence_test-a6621091d01742ffb4641a344924f453.log` |
| `echo_enemy_test.gd` | 21 | PASS | `quiet-echo_enemy_test-aa1263c73af74e19ac6516ebc94154a3.log` |
| `enemy_combat_test.gd` | 76 | PASS | `quiet-enemy_combat_test-8a65bc9776e74f8bbaa5c93d33e1a78f.log` |
| `explosive_enemy_test.gd` | 23 | PASS | `quiet-explosive_enemy_test-c63f72839c164b42ad4a814611d2ce01.log` |
| `foundation_test.gd` | n/a (0 failures) | PASS | `quiet-foundation_test-63c67a6e9eb941b98c45caf9b5e2bcf7.log` |
| `hatching_enemy_test.gd` | 22 | PASS | `quiet-hatching_enemy_test-fcceef92106f4ff39b227a48bd8f67e6.log` |
| `isolated_script_diagnostics_test.gd` | 5 | PASS | `quiet-isolated_script_diagnostics_test-47393db7d9324a1cbc3b4921460749f6.log` |
| `phase1_test.gd` | 156 | PASS | `quiet-phase1_test-6cc1ceb49ea147b3ba2f8274969df971.log` |
| `phase2_end_to_end_test.gd` (300 s bot: 682 kills, Lv.27, 6 chests) | 10 | PASS | `quiet-phase2_end_to_end_test-ebba7f172a1847c098685b84cc2af84b.log` |
| `phase2_followup_test.gd` | 52 | PASS | `quiet-phase2_followup_test-65fa7e5e65dd4a199d13913100bde352.log` |
| `phase2_test.gd` | 27 | PASS | `quiet-phase2_test-f336bca793384e158b2d76103e9ef243.log` |
| `progression_scaffold_test.gd` | 10 | PASS | `quiet-progression_scaffold_test-87b28f74bdcd440498912048527769d7.log` |
| `pulse_core_enemy_test.gd` | 26 | PASS | `quiet-pulse_core_enemy_test-2d1799d879d34b97a6ac950d2a139cd8.log` |
| `ranged_support_batch_test.gd` | 55 | PASS | `quiet-ranged_support_batch_test-49efc4bae20d4e4da3c037509a34aaae.log` |
| `shockwave_enemy_test.gd` | 30 | PASS | `quiet-shockwave_enemy_test-a2eac4a84ecc4dff8842137f44d55253.log` |
| `special_enemies_test.gd` | 28 | PASS | `quiet-special_enemies_test-ae271e6dd5fa4b65960b07700190652e.log` |
| `special_integration_test.gd` | 70 | PASS | `quiet-special_integration_test-7949509b755f491da523739be4ebb460.log` |
| `special_mixed_soak_test.gd` | 18 | PASS | `quiet-special_mixed_soak_test-18b373ee3be3422e9d68a7df0e060ea1.log` |
| `temporal_enemy_test.gd` | 27 | PASS | `quiet-temporal_enemy_test-3c07de37b0f1479cbc89cd2b3fc65c47.log` |
| `void_mine_enemy_test.gd` | 27 | PASS | `quiet-void_mine_enemy_test-4ced98aea4bd4e30a18e0eb2302ff55a.log` |

Python differential against `reference/arcade/` (Python 3.14.5, arcade 3.3.3), all through the quiet runner — **206 checks / 0 failures** (logs of this run: `validation/20261012-p4-04-compare-*.log`), counted separately from the suites above:

| Script | Checks | Result | Log (`validation/`) |
|---|---|---|---|
| `compare_arcade_boss_attacks.py` | 12 | PASS | `20261012-p2-01-compare-boss_attacks.log` |
| `compare_arcade_boss_codex.py` | 8 | PASS | `20261012-p2-01-compare-boss_codex.log` |
| `compare_arcade_boss_integration.py` | 25 | PASS | `20261012-p2-01-compare-boss_integration.log` |
| `compare_arcade_boss_rewards.py` | 55 | PASS | `20261012-p2-01-compare-boss_rewards.log` |
| `compare_arcade_boss_special.py` | 35 | PASS | `20261012-p2-01-compare-boss_special.log` |
| `compare_arcade_combat.py` | 54 | PASS | `20261012-p2-01-compare-combat.log` |
| `compare_arcade_death.py` | 17 | PASS | `20261012-p2-01-compare-death.log` |

Bot runs use high HP / invincibility; they prove loop stability, not difficulty or fairness. The 300 s bot figures moved from 522 kills / Lv.23 (baseline) to 680 / Lv.27 (P4-01, 1% special-chest roll shifts the RNG stream) to 682 (P2-01, two kills land during the 2.6 s death sequence at the end of that test). `special_mixed_soak_test.gd` was run once at its default settings; the 15/60/120 step matrix was not separately exercised. `validation/20261012-p2-01-first-regression-summary.log` is the intermediate run that listed the 15 assertions which assumed an instant result (see `HANDOFF_LOG.md` P2-01).

## 3. Implementation vs verification by phase

| Phase | Implementation | Automated verification | Human verification |
|---|---|---|---|
| 1 Foundation | Implemented | Passing (phase1, current) | Not recorded |
| 2 Core combat & progression | Mostly implemented; death sequence ported in P2-01 (chest/merge presentation and result tabs still partial; full card/buff audit is P2-02) | Passing (phase2 suites, `death_sequence_test` 58/0, death differential 17/0; P2-01 accepted by the P4-04 review, logic only) | Not recorded — **phase not complete** |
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
14. P2-02 audit result: card, buff and progression logic matches the source in 322 of 340 executed comparisons. The 18 differences reduce to seven logic findings (F1 `total_damage` accounting and F4 missing level-up pick lock are medium; F2, F3, F5, F6, F7 are low) and five recorded notes. `tests/compare_arcade_cards.py` exits 0 while they are open, so its 340 keys are not part of the pass/fail totals in section 2 yet.
12. Editor import (observed 2026-10-12 17:17): `.import` files now exist for the eight music tracks and `chest_special.png`, so a real run will play music and draw the source special-chest sprite. Neither has been heard or seen.
13. Open user decision from P4-04: the source allows ESC/pause, the guide and give-up during the death sequence (pausing holds the death clock); Godot refuses all input there because MASTER_PLAN P2-01 says so. Kept as a recorded difference unless the user wants source behavior.
11. P2-01 decisions and known differences (details in `HANDOFF_LOG.md`): during the death sequence no chest or level-up draw can open (the source opens one and then never ends the run); HP is held at 0 (the source lets leech/regen refill the bar while dying); the dying rules apply from the moment of death inside the fatal tick (the source finishes the current frame's remaining sub-steps at normal speed); pause, codex and probability screens are refused while dying. The source overlay vignette (eight inset boxes) and camera drift toward the wreck are not ported (P6-02).
12. P4-04 findings (details in `HANDOFF_LOG.md`): (a) fixed — the boss health bar was tinted with `modulate`, which also tinted its child phase markers with the fill colour, so a marker was invisible until HP had already fallen below it; `run.gd` now uses `self_modulate` and the source marker tints; (b) the source lets the player pause (ESC), open the guide (H) and give up from the pause menu during the death sequence; Godot refuses all input there, following `MASTER_PLAN.md` P2-01 — a deliberate difference that P2-01 had left as an open question; (c) the rest of the fatal frame still advances the world at normal speed (as in the source) while the ship and the run clock stop at once; (d) music: the source plays `early1` in the menu and keeps it running into the run; Godot has no menu music and restarts the track on every new run because the player belongs to the run scene, and the older `ambient.wav` loop (never played by the source) still runs under the music — both left for the presentation track (P6-08, HV-05); (e) `world.gd` hit/skill flashes fade in real time during the 0.28× death sequence (presentation only).
10. P4-01 decisions and known differences (details in `HANDOFF_LOG.md`): (a) the source 1% special-chest roll for treasure chests is included, on Claude's recommendation with no objection from the user; (b) when a level-up and a chest pickup fall in the same tick the source overwrites the special cards with the level-up draw while the special-draw flags stay set — Godot instead finishes the special draw and then shows the queued level-up, so no reward is lost (`DIFFERS_FROM_ORIGINAL`, deliberate); (c) `high_cards` and other result statistics are left to P5-01; (d) `assets/ui/chests/chest_special.png` was copied from the source but the editor has not imported it yet, so the tier-7 chest is drawn with the tinted divine sprite until the editor rescans.
11. P4-02 findings (details in `HANDOFF_LOG.md`): (a) fixed — `run.gd` `_confirm_chest_card` hid the modal of a level-up queued behind an ordinary chest, leaving the game paused with invisible cards; (b) the same-tick difference in item 10(b) also covers ordinary chests, and the source behavior was reproduced by running `engine.py`; (c) Godot closes a special draw when no special stage is left, where the source would stay stuck (unreachable through chests, relevant if P5-01 grants special stages another way); (d) for P2-01: the source opens a chest touched during the death sequence and then never ends the run — do not port that; (e) the ordinary level-up reveal lock of `main.py` `cards_ready` (1.35 s, restarted by a reroll) does not exist in Godot and belongs to the presentation tasks.

## 5. Legacy documents

`MIGRATION_STATUS.md`, `FEATURE_MATRIX.md`, `README.md`, and `docs/*.md` (Korean) are the historical record up to 2026-10-11 and remain valid evidence sources. They are **not** canonical for current state after this date. Do not delete them.

## 6. Current task

See `docs/ai/CURRENT_TASK.json`. `P2-02` audit is done (`docs/ai/P2-02_CARD_AUDIT.md`); next is `P2-03` (fix findings F1-F7, Claude Opus 5.5), then `P2-04` (fresh-Opus subagent). 13 of 31 queue tasks are done.
Astra High is reserved for three consolidated gates: `P3-03` combat, `P5-02` event meta, and `P6-03` final release.
P0-07 changed test tooling only; gameplay behavior and phase acceptance were not changed.
