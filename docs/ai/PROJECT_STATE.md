# PROJECT_STATE — Stellaria Godot Migration

**Canonical current-state document.** If this file disagrees with any other document, this file wins.
Update it whenever compile, test, runtime, or blocker status changes. Keep it concise.

Plan 1.1 (2026-10-12, user decision): **functional-first**. Until the PROTOTYPE milestone only rules, data and plain operable UI are built; sound, copy, effects and appearance come afterwards ([MASTER_PLAN.md](MASTER_PLAN.md) section 1A). The queue has 31 tasks.
TASKS.md is synchronized. This documentation-only update does not change the implementation/test baseline below or promote any parity row.
Read-only inspection confirmed a clean working tree before planning, an idle claim, the saved regression summary, and special-card source semantics.

- Last updated: 2026-10-12 18:55 KST
- Updated by: Claude Opus 5.5 via Claude Code (P2-03 audit fixes implemented; P2-04 review pending)
- Project: `Stellaria_Godot_Development`, Godot 4.6.3-stable (official), GDScript, GL Compatibility renderer
- Project root: `C:\Users\김은준PC\Documents\Codex\2026-09-11\new-chat\Stellaria_Godot`
- Original source: Python Arcade *STELLARIA v30.0*. Preserved copy is `reference/arcade/` (read-only reference), 192 files. Provenance verified by SHA-256 on 2026-10-12 (P1-01): all 192 files match `reference/source_manifest.json`, the manifest origin folder `Downloads\Stellaria_v30.0`, and `Downloads\Stellaria_v30.0 (2).zip`. See §4 item 7 for copies that do **not** match. Evidence: `validation/20261012-p1-01-source-identity.log`.

## 1. Snapshot

| Area | Status | Evidence (date/time KST) |
|---|---|---|
| Funplay MCP connection | WORKING (Claude desktop and Claude Code) | `get_project_info` via official MCP from Claude Code, 2026-10-11 23:40. Tool profile `full`, port 8765, editor not playing. |
| Main scene | `res://scenes/main.tscn` (root `MainMenu`, `scripts/ui/main_menu.gd`) | `project.godot` `run/main_scene`; confirmed by `get_project_info`. |
| Autoloads | `App` (`scripts/core/app.gd`), `FunplayMcpRuntimeBridge` (addon) | Funplay `list_autoloads`, 2026-10-11. |
| Compile status | **PASS — 90 GDScript files, 0 errors** | Funplay `get_script_errors` from Claude Code, 2026-10-12 18:50. |
| Automated tests (latest code) | **PASS — 1645 checks / 0 failures across all 31 `tests/*_test.gd` suites** | Full regression 2026-10-12 about 18:50, `validation/20261012-p2-03-regression-summary.log`. See §2. |
| Automated tests (stale) | None. | — |
| Python differential (`compare_arcade_*.py`) | **PASS — 561 checks / 0 failures across 8 scripts** (new: `compare_arcade_cards.py`, 355, strict with 3 recorded notes) | `validation/20261012-p2-03-compare-*.log`. See §2. |
| Runtime (visual) | Not verified. Nothing added on 2026-10-12 (special chest modal, reroll, boss codex, bar markers, death overlay) has been seen on screen, and no music has been heard. | — |
| Human playtest | **No recorded full human playthrough for any phase.** | — |
| Git working tree | **Repository initialized 2026-10-11** (branch `main`, local only, no remote). Baseline commit `3aee103` = tree unchanged, 930 files. `core.autocrlf=false` set locally. | `git log`, P0-04. |

Current totals are 1645 suite checks plus 561 Python differential checks (§2). Do not add the two into one number; older figures are superseded.

## 2. Latest automated results (full regression after P2-03, 2026-10-12 about 18:50 KST, Claude Code)

All 31 `tests/*_test.gd` suites were run through `tests/Run-QuietTest.ps1` on the P2-03 working tree (committed right after this run). **1645 checks / 0 failures / 0 `SCRIPT ERROR`** (`foundation_test.gd` prints no count). Summary: `validation/20261012-p2-03-regression-summary.log`. P2-03 results are implementer evidence; the task-level acceptance is P2-04.

| Suite | Checks | Result | Log (`validation/`) |
|---|---|---|---|
| `advanced_special_batch_test.gd` | 42 | PASS | `quiet-advanced_special_batch_test-f8b37cfbc6094e5891845b392595d440.log` |
| `boss_attack_patterns_test.gd` | 61 | PASS | `quiet-boss_attack_patterns_test-902626e32db94c1ba9ae92c49b13106b.log` |
| `boss_codex_music_test.gd` | 62 | PASS | `quiet-boss_codex_music_test-eaf196089fd9401a9daa033990641aba.log` |
| `boss_foundation_test.gd` | 63 | PASS | `quiet-boss_foundation_test-104c47a2b87c4ca5b803a98c25a554f6.log` |
| `boss_integration_test.gd` | 98 | PASS | `quiet-boss_integration_test-d5c0d46bac01480791e3a6efd5a92bbf.log` |
| `boss_rewards_test.gd` | 115 | PASS | `quiet-boss_rewards_test-2b27e59b319c45d2b9eb1c84675f1c40.log` |
| `boss_special_test.gd` | 99 | PASS | `quiet-boss_special_test-1a6c1f72f85b45858f1fcbb607aead3b.log` |
| `card_effects_test.gd` | 88 | PASS | `quiet-card_effects_test-63dac1c727ad4204a9ab95b248778f1d.log` |
| `card_logic_fixes_test.gd` | 54 | PASS | `quiet-card_logic_fixes_test-df5799b1aac441399259f7c9c1cb987b.log` |
| `combat_parity_test.gd` | 201 | PASS | `quiet-combat_parity_test-58d4e4b53d9e488f9d7aa005163f30b2.log` |
| `comet_enemy_test.gd` | 21 | PASS | `quiet-comet_enemy_test-c38bfcd983fc432b90b1c31919b137ae.log` |
| `death_sequence_test.gd` | 58 | PASS | `quiet-death_sequence_test-55a75db499c44464999151f54de6d91e.log` |
| `echo_enemy_test.gd` | 21 | PASS | `quiet-echo_enemy_test-09140190fe1d44019b49d9c9492490bd.log` |
| `enemy_combat_test.gd` | 76 | PASS | `quiet-enemy_combat_test-7f1bb4c1ee674c1daa723ffd3a939c3a.log` |
| `explosive_enemy_test.gd` | 23 | PASS | `quiet-explosive_enemy_test-ad20abffdc2846458389d52baf24b3e9.log` |
| `foundation_test.gd` | n/a (0 failures) | PASS | `quiet-foundation_test-1b3c61770ea04d4ba0b4b94861ca2b98.log` |
| `hatching_enemy_test.gd` | 22 | PASS | `quiet-hatching_enemy_test-77fcabdcc56949589f7ef19918f58626.log` |
| `isolated_script_diagnostics_test.gd` | 5 | PASS | `quiet-isolated_script_diagnostics_test-db7378ff590d4194adade89416f790fe.log` |
| `phase1_test.gd` | 156 | PASS | `quiet-phase1_test-f4c18613c0534dc58a9d542ece6c9aa5.log` |
| `phase2_end_to_end_test.gd` (300 s bot: 576 kills, Lv.24, 6 chests) | 10 | PASS | `quiet-phase2_end_to_end_test-3576e55641ae4e76bfc4c13e8a7298d2.log` |
| `phase2_followup_test.gd` | 52 | PASS | `quiet-phase2_followup_test-a3ff5fa85d36422da4f654e076643707.log` |
| `phase2_test.gd` | 27 | PASS | `quiet-phase2_test-9e170d29e26c4bea8ccafc3583c7e4d1.log` |
| `progression_scaffold_test.gd` | 10 | PASS | `quiet-progression_scaffold_test-4a7f39aa0729431c9b0a1bc2705d2cfc.log` |
| `pulse_core_enemy_test.gd` | 26 | PASS | `quiet-pulse_core_enemy_test-326fc4ef8f154aeca48a8e1560a56331.log` |
| `ranged_support_batch_test.gd` | 55 | PASS | `quiet-ranged_support_batch_test-1a80072d99fc46e3b877bca69fd5fb59.log` |
| `shockwave_enemy_test.gd` | 30 | PASS | `quiet-shockwave_enemy_test-653677892726408ebfe6bf6ac947ab70.log` |
| `special_enemies_test.gd` | 28 | PASS | `quiet-special_enemies_test-35d0f5bf62d74b59a29e77521db6ccfa.log` |
| `special_integration_test.gd` | 70 | PASS | `quiet-special_integration_test-e01fa7df31da4f8cb169d58c1e36c384.log` |
| `special_mixed_soak_test.gd` | 18 | PASS | `quiet-special_mixed_soak_test-0685698659a54aefb0e29d5ea7ec6f45.log` |
| `temporal_enemy_test.gd` | 27 | PASS | `quiet-temporal_enemy_test-9d06e60cc612458aa9ef00effd397a2b.log` |
| `void_mine_enemy_test.gd` | 27 | PASS | `quiet-void_mine_enemy_test-fc4d85c3260d4520a8b6f4fcdda8381f.log` |

Python differential against `reference/arcade/` (Python 3.14.5, arcade 3.3.3), all through the quiet runner — **561 checks / 0 failures**, counted separately from the suites above:

| Script | Checks | Result | Log (`validation/`) |
|---|---|---|---|
| `compare_arcade_boss_attacks.py` | 12 | PASS | `20261012-p2-03-compare-boss_attacks.log` |
| `compare_arcade_boss_codex.py` | 8 | PASS | `20261012-p2-03-compare-boss_codex.log` |
| `compare_arcade_boss_integration.py` | 25 | PASS | `20261012-p2-03-compare-boss_integration.log` |
| `compare_arcade_boss_rewards.py` | 55 | PASS | `20261012-p2-03-compare-boss_rewards.log` |
| `compare_arcade_boss_special.py` | 35 | PASS | `20261012-p2-03-compare-boss_special.log` |
| `compare_arcade_cards.py` | 355 | PASS | `20261012-p2-03-compare-cards.log` |
| `compare_arcade_combat.py` | 54 | PASS | `20261012-p2-03-compare-combat.log` |
| `compare_arcade_death.py` | 17 | PASS | `20261012-p2-03-compare-death.log` |

`compare_arcade_cards.py` is strict since P2-03: it fails on any difference except three recorded notes (N1-N3 of `P2-02_CARD_AUDIT.md`), which it lists as `notes=3`.
Bot runs use high HP / invincibility; they prove loop stability, not difficulty or fairness. The 300 s bot now reports 576 kills, Lv.24, 6 chests; the figure moves whenever a change shifts the RNG stream or the shot bounds (522 kills at the baseline, 680 after P4-01, 682 after P2-01). `special_mixed_soak_test.gd` was run once at its default settings; the 15/60/120 step matrix was not separately exercised.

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
14. P2-02 audit result: card, buff and progression logic matched the source in 322 of 340 executed comparisons; the 18 differences reduced to seven logic findings and five notes (`docs/ai/P2-02_CARD_AUDIT.md`). P2-03 fixed all seven (F1 damage statistic, F2 execute through shields, F3 chest reveal frame cap, F4 level-up pick lock and luck-roulette reveal, F5 treasure skip, F6 drone homing target, F7 shot bounds); the harness now has 355 keys, is strict, and passes with the three note keys N1-N3 still differing by design. F4 changes how a level-up feels: cards cannot be picked for 2.75 s (three cards), exactly as in the source; whether that wait is wanted is for the human check.
12. Editor import (observed 2026-10-12 17:17): `.import` files now exist for the eight music tracks and `chest_special.png`, so a real run will play music and draw the source special-chest sprite. Neither has been heard or seen.
13. Open user decision from P4-04: the source allows ESC/pause, the guide and give-up during the death sequence (pausing holds the death clock); Godot refuses all input there because MASTER_PLAN P2-01 says so. Kept as a recorded difference unless the user wants source behavior.
11. P2-01 decisions and known differences (details in `HANDOFF_LOG.md`): during the death sequence no chest or level-up draw can open (the source opens one and then never ends the run); HP is held at 0 (the source lets leech/regen refill the bar while dying); the dying rules apply from the moment of death inside the fatal tick (the source finishes the current frame's remaining sub-steps at normal speed); pause, codex and probability screens are refused while dying. The source overlay vignette (eight inset boxes) and camera drift toward the wreck are not ported (P6-02).
12. P4-04 findings (details in `HANDOFF_LOG.md`): (a) fixed — the boss health bar was tinted with `modulate`, which also tinted its child phase markers with the fill colour, so a marker was invisible until HP had already fallen below it; `run.gd` now uses `self_modulate` and the source marker tints; (b) the source lets the player pause (ESC), open the guide (H) and give up from the pause menu during the death sequence; Godot refuses all input there, following `MASTER_PLAN.md` P2-01 — a deliberate difference that P2-01 had left as an open question; (c) the rest of the fatal frame still advances the world at normal speed (as in the source) while the ship and the run clock stop at once; (d) music: the source plays `early1` in the menu and keeps it running into the run; Godot has no menu music and restarts the track on every new run because the player belongs to the run scene, and the older `ambient.wav` loop (never played by the source) still runs under the music — both left for the presentation track (P6-08, HV-05); (e) `world.gd` hit/skill flashes fade in real time during the 0.28× death sequence (presentation only).
10. P4-01 decisions and known differences (details in `HANDOFF_LOG.md`): (a) the source 1% special-chest roll for treasure chests is included, on Claude's recommendation with no objection from the user; (b) when a level-up and a chest pickup fall in the same tick the source overwrites the special cards with the level-up draw while the special-draw flags stay set — Godot instead finishes the special draw and then shows the queued level-up, so no reward is lost (`DIFFERS_FROM_ORIGINAL`, deliberate); (c) `high_cards` and other result statistics are left to P5-01; (d) `assets/ui/chests/chest_special.png` was copied from the source but the editor has not imported it yet, so the tier-7 chest is drawn with the tinted divine sprite until the editor rescans.
11. P4-02 findings (details in `HANDOFF_LOG.md`): (a) fixed — `run.gd` `_confirm_chest_card` hid the modal of a level-up queued behind an ordinary chest, leaving the game paused with invisible cards; (b) the same-tick difference in item 10(b) also covers ordinary chests, and the source behavior was reproduced by running `engine.py`; (c) Godot closes a special draw when no special stage is left, where the source would stay stuck (unreachable through chests, relevant if P5-01 grants special stages another way); (d) for P2-01: the source opens a chest touched during the death sequence and then never ends the run — do not port that; (e) the ordinary level-up reveal lock of `main.py` `cards_ready` (1.35 s, restarted by a reroll) does not exist in Godot and belongs to the presentation tasks.

## 5. Legacy documents

`MIGRATION_STATUS.md`, `FEATURE_MATRIX.md`, `README.md`, and `docs/*.md` (Korean) are the historical record up to 2026-10-11 and remain valid evidence sources. They are **not** canonical for current state after this date. Do not delete them.

## 6. Current task

See `docs/ai/CURRENT_TASK.json`. `P2-03` (fixes for audit findings F1-F7) is implemented and committed; `P2-04` (fresh-Opus subagent acceptance) is next, then `P5-01` (local event meta, Claude Opus 5.5). 13 of 31 queue tasks are done.
Astra High is reserved for three consolidated gates: `P3-03` combat, `P5-02` event meta, and `P6-03` final release.
P0-07 changed test tooling only; gameplay behavior and phase acceptance were not changed.
