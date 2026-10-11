# PROJECT_STATE — Stellaria Godot Migration

**Canonical current-state document.** If this file disagrees with any other document, this file wins.
Update it whenever compile, test, runtime, or blocker status changes. Keep it concise.

Planning addendum (2026-10-12 KST, Codex): [MASTER_PLAN.md](MASTER_PLAN.md) now defines the detailed joint plan and exact model assignments.
TASKS.md is synchronized. This documentation-only update does not change the implementation/test baseline below or promote any parity row.
Read-only inspection confirmed a clean working tree before planning, an idle claim, the saved regression summary, and special-card source semantics.

- Last updated: 2026-10-12 01:20 KST
- Updated by: Claude Opus 5.5 via Claude Code (P4-03 boss codex and music selection implemented; review is P4-04)
- Project: `Stellaria_Godot_Development`, Godot 4.6.3-stable (official), GDScript, GL Compatibility renderer
- Project root: `C:\Users\김은준PC\Documents\Codex\2026-09-11\new-chat\Stellaria_Godot`
- Original source: Python Arcade *STELLARIA v30.0*. Preserved copy is `reference/arcade/` (read-only reference), 192 files. Provenance verified by SHA-256 on 2026-10-12 (P1-01): all 192 files match `reference/source_manifest.json`, the manifest origin folder `Downloads\Stellaria_v30.0`, and `Downloads\Stellaria_v30.0 (2).zip`. See §4 item 7 for copies that do **not** match. Evidence: `validation/20261012-p1-01-source-identity.log`.

## 1. Snapshot

| Area | Status | Evidence (date/time KST) |
|---|---|---|
| Funplay MCP connection | WORKING (Claude desktop and Claude Code) | `get_project_info` via official MCP from Claude Code, 2026-10-11 23:40. Tool profile `full`, port 8765, editor not playing. |
| Main scene | `res://scenes/main.tscn` (root `MainMenu`, `scripts/ui/main_menu.gd`) | `project.godot` `run/main_scene`; confirmed by `get_project_info`. |
| Autoloads | `App` (`scripts/core/app.gd`), `FunplayMcpRuntimeBridge` (addon) | Funplay `list_autoloads`, 2026-10-11. |
| Compile status | **PASS — 86 GDScript files, 0 errors** | Funplay `get_script_errors` from Claude Code, 2026-10-12 01:15. |
| Automated tests (latest code) | **PASS — 1522 checks / 0 failures across all 29 `tests/*_test.gd` suites** | Full regression after P4-03, 2026-10-12 01:10, `validation/20261012-p4-03-regression-summary.log`. The per-suite table in §2 is the P4-02 run (28 suites, 1462); P4-03 added `boss_codex_music_test.gd` (60) and changed no other count. |
| Automated tests (stale) | None. | — |
| Python differential (`compare_arcade_*.py`) | **PASS — 189 checks / 0 failures across 6 scripts** (new: `compare_arcade_boss_codex.py`, 8) | `validation/20261012-p4-03-compare-*.log`. |
| Runtime (visual) | Not verified. `get_play_state` 2026-10-12 00:51: not playing. The special-chest modal, chest sprite and right-click reroll have never been seen on screen. | — |
| Human playtest | **No recorded full human playthrough for any phase.** | — |
| Git working tree | **Repository initialized 2026-10-11** (branch `main`, local only, no remote). Baseline commit `3aee103` = tree unchanged, 930 files. `core.autocrlf=false` set locally. | `git log`, P0-04. |

Current totals are 1462 suite checks plus 181 Python differential checks (§2). Do not add the two into one number; older figures (916, 1349/126, 1435/177) are superseded.

## 2. Latest automated results (full regression in P4-02, 2026-10-12 00:49–00:50 KST, Claude Code review subagent)

All 28 `tests/*_test.gd` suites were run through `tests/Run-QuietTest.ps1` by the P4-02 reviewer on commit `7e36715` plus the uncommitted P4-02 changes (`run.gd` fix, added tests). **1462 checks / 0 failures / 0 `SCRIPT ERROR`** (`foundation_test.gd` prints no count). Summary: `validation/20261012-p4-02-regression-summary.log`. Before changing anything the reviewer reproduced the implementer figures on the unmodified commit: 1435/0 and 177/0. The +27 suite checks and +4 differential checks are tests added in P4-02.

| Suite | Checks | Result | Log (`validation/`) |
|---|---|---|---|
| `advanced_special_batch_test.gd` | 42 | PASS | `quiet-advanced_special_batch_test-6d6b13b0b9e440e98f5da85de80f4d04.log` |
| `boss_attack_patterns_test.gd` | 61 | PASS | `quiet-boss_attack_patterns_test-39000e178a924ff58cb6afd9d29e3739.log` |
| `boss_foundation_test.gd` | 63 | PASS | `quiet-boss_foundation_test-c8dff75c4c444b4b8bb79ba1a69518da.log` |
| `boss_integration_test.gd` | 96 | PASS | `quiet-boss_integration_test-ce11a6c9748a458d80a248d20d924960.log` |
| `boss_rewards_test.gd` | 113 | PASS | `quiet-boss_rewards_test-b17b4acba7254817bb4b002177c99315.log` |
| `boss_special_test.gd` | 98 | PASS | `quiet-boss_special_test-62960287ef734b50ae606f20b11d2554.log` |
| `card_effects_test.gd` | 88 | PASS | `quiet-card_effects_test-6207e350629e4f0484511c545c10577e.log` |
| `combat_parity_test.gd` | 200 | PASS | `quiet-combat_parity_test-3cdde40541b8409699682983c346830e.log` |
| `comet_enemy_test.gd` | 21 | PASS | `quiet-comet_enemy_test-d3939728743c4b43ac17f565c528a30b.log` |
| `echo_enemy_test.gd` | 21 | PASS | `quiet-echo_enemy_test-07ecdcb5ec584dcea92949054869efce.log` |
| `enemy_combat_test.gd` | 76 | PASS | `quiet-enemy_combat_test-032ddc3eaf644fcc813dee5e24cb5ff1.log` |
| `explosive_enemy_test.gd` | 23 | PASS | `quiet-explosive_enemy_test-b8231c7c208c4bec9cda84abcd22e4d8.log` |
| `foundation_test.gd` | n/a (0 failures) | PASS | `quiet-foundation_test-e563297127b74153bb46d98a7a32324a.log` |
| `hatching_enemy_test.gd` | 22 | PASS | `quiet-hatching_enemy_test-5a80e8a4fec64cbba346eac1919914e6.log` |
| `isolated_script_diagnostics_test.gd` | 5 | PASS | `quiet-isolated_script_diagnostics_test-e73fa6638b8b4843bdee0f9d6900eb48.log` |
| `phase1_test.gd` | 155 | PASS | `quiet-phase1_test-2dcdebaf32c94b5198ad2572f04444db.log` |
| `phase2_end_to_end_test.gd` (300 s bot: 680 kills, Lv.27, 6 chests) | 9 | PASS | `quiet-phase2_end_to_end_test-ff40005eb954457ba0fc6197a271dbf0.log` |
| `phase2_followup_test.gd` | 51 | PASS | `quiet-phase2_followup_test-2a32d57ae144493f93148189e45a65e6.log` |
| `phase2_test.gd` | 27 | PASS | `quiet-phase2_test-48646eee2cc44b6e8fba0e0c6d480b51.log` |
| `progression_scaffold_test.gd` | 10 | PASS | `quiet-progression_scaffold_test-baa1c013aeef478c9dd6bba856aa1656.log` |
| `pulse_core_enemy_test.gd` | 26 | PASS | `quiet-pulse_core_enemy_test-a9a3a5f306af4165968cc372d2e5b1e7.log` |
| `ranged_support_batch_test.gd` | 55 | PASS | `quiet-ranged_support_batch_test-cba52331325247ecad9fadeb5573a70f.log` |
| `shockwave_enemy_test.gd` | 30 | PASS | `quiet-shockwave_enemy_test-c27de90a3bd041ee88a07d3283cdcc09.log` |
| `special_enemies_test.gd` | 28 | PASS | `quiet-special_enemies_test-13ebc496d5894c9fa1b348ce62e9527b.log` |
| `special_integration_test.gd` | 70 | PASS | `quiet-special_integration_test-36c000bb4cce44b88b78375b400c31dc.log` |
| `special_mixed_soak_test.gd` | 18 | PASS | `quiet-special_mixed_soak_test-b44efb6065d848728a5cc5a6f62fcf67.log` |
| `temporal_enemy_test.gd` | 27 | PASS | `quiet-temporal_enemy_test-398a5933cad64f648291052845db65cf.log` |
| `void_mine_enemy_test.gd` | 27 | PASS | `quiet-void_mine_enemy_test-7bfc44638b7b444d8e3218c6d82fcca0.log` |

Python differential against `reference/arcade/engine.py` (Python 3.14.5, arcade 3.3.3), all through the quiet runner — **181 checks / 0 failures**, counted separately from the suites above:

| Script | Checks | Result | Log (`validation/`) |
|---|---|---|---|
| `compare_arcade_combat.py` | 54 | PASS | `20261012-p4-02-regression-summary.log` |
| `compare_arcade_boss_attacks.py` | 12 | PASS | `20261012-p4-02-regression-summary.log` |
| `compare_arcade_boss_special.py` | 35 | PASS | `20261012-p4-02-regression-summary.log` |
| `compare_arcade_boss_integration.py` | 25 | PASS | `20261012-p4-02-regression-summary.log` |
| `compare_arcade_boss_rewards.py` | 55 | PASS | `20261012-p4-02-regression-summary.log` |

Bot runs use high HP / invincibility; they prove loop stability, not difficulty or fairness. The `phase2_end_to_end_test.gd` bot figures changed from 522 kills / Lv.23 to 680 kills / Lv.27 because the source 1% special-chest roll now consumes one RNG value per treasure chest; its 9 assertions are unchanged and pass. `special_mixed_soak_test.gd` was run once at its default settings; the 15/60/120 step matrix was not separately exercised.

## 3. Implementation vs verification by phase

| Phase | Implementation | Automated verification | Human verification |
|---|---|---|---|
| 1 Foundation | Implemented | Passing (phase1, current) | Not recorded |
| 2 Core combat & progression | Mostly implemented (see matrix: death sequence, chest/merge presentation partial) | Passing (phase2 suites, current) | Not recorded — **phase not complete** |
| 3 Special enemies & effects | 25 non-boss kinds have behavior code | Mixed integration and all per-enemy suites passing (current, 23:42) | Not recorded — final visuals/sound pending |
| 4 Boss battles | Spawn/phases/attacks/integration, tier-7 rewards, boss codex text and music selection implemented | Rewards reviewed in P4-02 (logic only). Codex and music: `boss_codex_music_test` 60/0 and differential 8/0, implementer evidence, P4-04 review pending | Not recorded — HV-04 (bosses, rewards) and HV-05 (music, never heard) pending |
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
10. P4-01 decisions and known differences (details in `HANDOFF_LOG.md`): (a) the source 1% special-chest roll for treasure chests is included, on Claude's recommendation with no objection from the user; (b) when a level-up and a chest pickup fall in the same tick the source overwrites the special cards with the level-up draw while the special-draw flags stay set — Godot instead finishes the special draw and then shows the queued level-up, so no reward is lost (`DIFFERS_FROM_ORIGINAL`, deliberate); (c) `high_cards` and other result statistics are left to P5-01; (d) `assets/ui/chests/chest_special.png` was copied from the source but the editor has not imported it yet, so the tier-7 chest is drawn with the tinted divine sprite until the editor rescans.
11. P4-02 findings (details in `HANDOFF_LOG.md`): (a) fixed — `run.gd` `_confirm_chest_card` hid the modal of a level-up queued behind an ordinary chest, leaving the game paused with invisible cards; (b) the same-tick difference in item 10(b) also covers ordinary chests, and the source behavior was reproduced by running `engine.py`; (c) Godot closes a special draw when no special stage is left, where the source would stay stuck (unreachable through chests, relevant if P5-01 grants special stages another way); (d) for P2-01: the source opens a chest touched during the death sequence and then never ends the run — do not port that; (e) the ordinary level-up reveal lock of `main.py` `cards_ready` (1.35 s, restarted by a reroll) does not exist in Godot and belongs to the presentation tasks.

## 5. Legacy documents

`MIGRATION_STATUS.md`, `FEATURE_MATRIX.md`, `README.md`, and `docs/*.md` (Korean) are the historical record up to 2026-10-11 and remain valid evidence sources. They are **not** canonical for current state after this date. Do not delete them.

## 6. Current task

See `docs/ai/CURRENT_TASK.json`. `P4-03` is implemented and waits for `P4-04`; `P2-01` (death sequence) is next for Claude Opus 5.5, then `P4-04` reviews both as a fresh-Opus subagent.
Next: `P4-03` (boss codex and music selection, Opus) and `P2-01` (death sequence, Opus). Astra High runs only at P3-03, P5-02 and P6-03.
Astra High is reserved for three consolidated gates: `P3-03` combat, `P5-02` event meta, and `P6-03` final release.
P0-07 changed test tooling only; gameplay behavior and phase acceptance were not changed.
