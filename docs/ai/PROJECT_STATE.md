# PROJECT_STATE — Stellaria Godot Migration

**Canonical current-state document.** If this file disagrees with any other document, this file wins.
Update it whenever compile, test, runtime, or blocker status changes. Keep it concise.

Planning addendum (2026-10-12 KST, Codex): [MASTER_PLAN.md](MASTER_PLAN.md) now defines the detailed joint plan and exact model assignments.
TASKS.md is synchronized. This documentation-only update does not change the implementation/test baseline below or promote any parity row.
Read-only inspection confirmed a clean working tree before planning, an idle claim, the saved regression summary, and special-card source semantics.

- Last updated: 2026-10-12 00:45 KST
- Updated by: Claude Opus 5.5 via Claude Code (P4-01 boss rewards implemented, awaiting P4-02 review)
- Project: `Stellaria_Godot_Development`, Godot 4.6.3-stable (official), GDScript, GL Compatibility renderer
- Project root: `C:\Users\김은준PC\Documents\Codex\2026-09-11\new-chat\Stellaria_Godot`
- Original source: Python Arcade *STELLARIA v30.0*. Preserved copy is `reference/arcade/` (read-only reference), 192 files. Provenance verified by SHA-256 on 2026-10-12 (P1-01): all 192 files match `reference/source_manifest.json`, the manifest origin folder `Downloads\Stellaria_v30.0`, and `Downloads\Stellaria_v30.0 (2).zip`. See §4 item 7 for copies that do **not** match. Evidence: `validation/20261012-p1-01-source-identity.log`.

## 1. Snapshot

| Area | Status | Evidence (date/time KST) |
|---|---|---|
| Funplay MCP connection | WORKING (Claude desktop and Claude Code) | `get_project_info` via official MCP from Claude Code, 2026-10-11 23:40. Tool profile `full`, port 8765, editor not playing. |
| Main scene | `res://scenes/main.tscn` (root `MainMenu`, `scripts/ui/main_menu.gd`) | `project.godot` `run/main_scene`; confirmed by `get_project_info`. |
| Autoloads | `App` (`scripts/core/app.gd`), `FunplayMcpRuntimeBridge` (addon) | Funplay `list_autoloads`, 2026-10-11. |
| Compile status | **PASS — 83 GDScript files, 0 errors** | Funplay `get_script_errors` from Claude Code, 2026-10-12 00:38 (81 + 2 new test scripts). `get_console_logs` severity error: 0 lines. |
| Automated tests (latest code) | **PASS — 1435 checks / 0 failures across all 28 `tests/*_test.gd` suites** | Full regression 2026-10-12 00:35–00:38, `validation/20261012-p4-01-regression-summary.log`. See §2. |
| Automated tests (stale) | None. | — |
| Python differential (`compare_arcade_*.py`) | **PASS — 177 checks / 0 failures across 5 scripts** (new: `compare_arcade_boss_rewards.py`, 51) | `validation/20261012-p4-01-compare-*.log`. See §2. |
| Runtime (visual) | Not verified. `get_play_state` 2026-10-12 00:38: not playing. The special-chest modal, chest sprite and right-click reroll have never been seen on screen. | — |
| Human playtest | **No recorded full human playthrough for any phase.** | — |
| Git working tree | **Repository initialized 2026-10-11** (branch `main`, local only, no remote). Baseline commit `3aee103` = tree unchanged, 930 files. `core.autocrlf=false` set locally. | `git log`, P0-04. |

Current totals are 1435 suite checks plus 177 Python differential checks (§2). Do not add the two into one number; older figures (916, 1349/126) are superseded.

## 2. Latest automated results (full regression after P4-01, 2026-10-12 00:35–00:38 KST, Claude Code)

All 28 `tests/*_test.gd` suites were run through `tests/Run-QuietTest.ps1` on the P4-01 working tree (committed right after this run). **1435 checks / 0 failures / 0 `SCRIPT ERROR`** (`foundation_test.gd` prints no count). Summary: `validation/20261012-p4-01-regression-summary.log`. This is implementer evidence; the independent task-level review is P4-02.

| Suite | Checks | Result | Log (`validation/`) |
|---|---|---|---|
| `advanced_special_batch_test.gd` | 42 | PASS | `quiet-advanced_special_batch_test-fce5f35483f44d94b407950a4ae389f1.log` |
| `boss_attack_patterns_test.gd` | 61 | PASS | `quiet-boss_attack_patterns_test-b7f760b8044d434886fb387740aba30e.log` |
| `boss_foundation_test.gd` | 63 | PASS | `quiet-boss_foundation_test-bec36a7c4604497d8bb0fa34f2aa20f5.log` |
| `boss_integration_test.gd` | 96 | PASS | `quiet-boss_integration_test-2065721f167349a08e4216611216c420.log` |
| `boss_rewards_test.gd` | 86 | PASS | `quiet-boss_rewards_test-0dbc677a026f440bb7107ed1e6d63804.log` |
| `boss_special_test.gd` | 98 | PASS | `quiet-boss_special_test-1aafa078c696400eb3ccb913461c961e.log` |
| `card_effects_test.gd` | 88 | PASS | `quiet-card_effects_test-c1e590b66b5846279693492e2b76a233.log` |
| `combat_parity_test.gd` | 200 | PASS | `quiet-combat_parity_test-3ec9f4feb1ab41c5ba3af2d1c0ece1ab.log` |
| `comet_enemy_test.gd` | 21 | PASS | `quiet-comet_enemy_test-7a2eb860fab048cc8cc10608e8761356.log` |
| `echo_enemy_test.gd` | 21 | PASS | `quiet-echo_enemy_test-c3c3219cc2ca47b39383beb081126a0e.log` |
| `enemy_combat_test.gd` | 76 | PASS | `quiet-enemy_combat_test-ec28041f2631478d8e368134e7bbdf8f.log` |
| `explosive_enemy_test.gd` | 23 | PASS | `quiet-explosive_enemy_test-493063142d63459ba78fa20fb538cc96.log` |
| `foundation_test.gd` | n/a (0 failures) | PASS | `quiet-foundation_test-1facd5de6ebd4eb382ad2d675e36eb80.log` |
| `hatching_enemy_test.gd` | 22 | PASS | `quiet-hatching_enemy_test-6da1542c9954464bbe021a47ad5bc412.log` |
| `isolated_script_diagnostics_test.gd` | 5 | PASS | `quiet-isolated_script_diagnostics_test-072d547b64194f9f84676175db77b71e.log` |
| `phase1_test.gd` | 155 | PASS | `quiet-phase1_test-880514c8ef414a84b15b629ba944ebb5.log` |
| `phase2_end_to_end_test.gd` (300 s bot: 680 kills, Lv.27, 6 chests) | 9 | PASS | `quiet-phase2_end_to_end_test-88a7a7e2b69a4c61bb50e060c1d69614.log` |
| `phase2_followup_test.gd` | 51 | PASS | `quiet-phase2_followup_test-d2528d740dba418aa242a994107cd68c.log` |
| `phase2_test.gd` | 27 | PASS | `quiet-phase2_test-42a38e4455ae4360986d54f8946d40ae.log` |
| `progression_scaffold_test.gd` | 10 | PASS | `quiet-progression_scaffold_test-18830ff9b6124ef38c37d9c62ed1e695.log` |
| `pulse_core_enemy_test.gd` | 26 | PASS | `quiet-pulse_core_enemy_test-b3c134cf870f4906a07e8e80d79ad22c.log` |
| `ranged_support_batch_test.gd` | 55 | PASS | `quiet-ranged_support_batch_test-bdbf11ad69b4404897918219c615b880.log` |
| `shockwave_enemy_test.gd` | 30 | PASS | `quiet-shockwave_enemy_test-a1443080b224491f9a8a714ee5fea1b2.log` |
| `special_enemies_test.gd` | 28 | PASS | `quiet-special_enemies_test-70a2b2adb53449a1bac929fe7860ef08.log` |
| `special_integration_test.gd` | 70 | PASS | `quiet-special_integration_test-23347e0b55c646219b35e705de6be72b.log` |
| `special_mixed_soak_test.gd` | 18 | PASS | `quiet-special_mixed_soak_test-e5ea7b34c8e1488eadfbb36be4bafe9c.log` |
| `temporal_enemy_test.gd` | 27 | PASS | `quiet-temporal_enemy_test-06a82532f50543cd8f6fc4915b3b0eb3.log` |
| `void_mine_enemy_test.gd` | 27 | PASS | `quiet-void_mine_enemy_test-6bf372981d324eaa812ab75bfc91dce0.log` |

Python differential against `reference/arcade/engine.py` (Python 3.14.5, arcade 3.3.3), all through the quiet runner — **177 checks / 0 failures**, counted separately from the suites above:

| Script | Checks | Result | Log (`validation/`) |
|---|---|---|---|
| `compare_arcade_combat.py` | 54 | PASS | `20261012-p4-01-compare-combat.log` |
| `compare_arcade_boss_attacks.py` | 12 | PASS | `20261012-p4-01-compare-boss_attacks.log` |
| `compare_arcade_boss_special.py` | 35 | PASS | `20261012-p4-01-compare-boss_special.log` |
| `compare_arcade_boss_integration.py` | 25 | PASS | `20261012-p4-01-compare-boss_integration.log` |
| `compare_arcade_boss_rewards.py` | 51 | PASS | `20261012-p4-01-compare-boss_rewards.log` |

Bot runs use high HP / invincibility; they prove loop stability, not difficulty or fairness. The `phase2_end_to_end_test.gd` bot figures changed from 522 kills / Lv.23 to 680 kills / Lv.27 because the source 1% special-chest roll now consumes one RNG value per treasure chest; its 9 assertions are unchanged and pass. `special_mixed_soak_test.gd` was run once at its default settings; the 15/60/120 step matrix was not separately exercised.

## 3. Implementation vs verification by phase

| Phase | Implementation | Automated verification | Human verification |
|---|---|---|---|
| 1 Foundation | Implemented | Passing (phase1, current) | Not recorded |
| 2 Core combat & progression | Mostly implemented (see matrix: death sequence, chest/merge presentation partial) | Passing (phase2 suites, current) | Not recorded — **phase not complete** |
| 3 Special enemies & effects | 25 non-boss kinds have behavior code | Mixed integration and all per-enemy suites passing (current, 23:42) | Not recorded — final visuals/sound pending |
| 4 Boss battles | Spawn/phases/attacks/integration plus tier-7 chest rewards and 4 special cards implemented (P4-01) | All boss suites, `boss_rewards_test` and 4 boss differentials passing (implementer evidence; P4-02 review pending) | Not recorded — boss music and boss codex missing |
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

## 5. Legacy documents

`MIGRATION_STATUS.md`, `FEATURE_MATRIX.md`, `README.md`, and `docs/*.md` (Korean) are the historical record up to 2026-10-11 and remain valid evidence sources. They are **not** canonical for current state after this date. Do not delete them.

## 6. Current task

See `docs/ai/CURRENT_TASK.json` (`P4-01`, `awaiting_verification`). Next: `P4-02` — a fresh Claude Opus 5.5 review context with Codex Sol Medium regression support.
After P4-02: `P4-03` (boss codex and music selection, Opus) and `P2-01` (death sequence, Opus). Astra High runs only at P3-03, P5-02 and P6-03.
Astra High is reserved for three consolidated gates: `P3-03` combat, `P5-02` event meta, and `P6-03` final release.
P0-07 changed test tooling only; gameplay behavior and phase acceptance were not changed.
