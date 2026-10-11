# PROJECT_STATE — Stellaria Godot Migration

**Canonical current-state document.** If this file disagrees with any other document, this file wins.
Update it whenever compile, test, runtime, or blocker status changes. Keep it concise.

Planning addendum (2026-10-12 KST, Codex): [MASTER_PLAN.md](MASTER_PLAN.md) now defines the detailed joint plan and exact model assignments.
TASKS.md is synchronized. This documentation-only update does not change the implementation/test baseline below or promote any parity row.
Read-only inspection confirmed a clean working tree before planning, an idle claim, the saved regression summary, and special-card source semantics.

- Last updated: 2026-10-12 00:20 KST
- Updated by: Claude Opus 5.5 via Claude Code (P1-01 source identity and evidence reconciliation; no gameplay changes)
- Project: `Stellaria_Godot_Development`, Godot 4.6.3-stable (official), GDScript, GL Compatibility renderer
- Project root: `C:\Users\김은준PC\Documents\Codex\2026-09-11\new-chat\Stellaria_Godot`
- Original source: Python Arcade *STELLARIA v30.0*. Preserved copy is `reference/arcade/` (read-only reference), 192 files. Provenance verified by SHA-256 on 2026-10-12 (P1-01): all 192 files match `reference/source_manifest.json`, the manifest origin folder `Downloads\Stellaria_v30.0`, and `Downloads\Stellaria_v30.0 (2).zip`. See §4 item 7 for copies that do **not** match. Evidence: `validation/20261012-p1-01-source-identity.log`.

## 1. Snapshot

| Area | Status | Evidence (date/time KST) |
|---|---|---|
| Funplay MCP connection | WORKING (Claude desktop and Claude Code) | `get_project_info` via official MCP from Claude Code, 2026-10-11 23:40. Tool profile `full`, port 8765, editor not playing. |
| Main scene | `res://scenes/main.tscn` (root `MainMenu`, `scripts/ui/main_menu.gd`) | `project.godot` `run/main_scene`; confirmed by `get_project_info`. |
| Autoloads | `App` (`scripts/core/app.gd`), `FunplayMcpRuntimeBridge` (addon) | Funplay `list_autoloads`, 2026-10-11. |
| Compile status | **PASS — 81 GDScript files, 0 errors** | Official Funplay MCP `get_script_errors`, 2026-10-12 after P0-07. |
| Automated tests (latest code) | **PASS — 1349 checks / 0 failures across all 27 `tests/*_test.gd` suites** | Full regression 2026-10-11 23:41–23:43, `validation/20261011-regression-summary.log`. See §2. |
| Automated tests (stale) | None. `boss_attack_patterns_test` re-run 23:41 (61/0) and again in the full regression. | `validation/quiet-boss_attack_patterns_test-9b0dfcb7092345ab82d66ac690fe3825.log` |
| Python differential (`compare_arcade_*.py`) | **PASS — 126 checks / 0 failures across 4 scripts**, quiet runner and unique logs verified | `validation/20261012-p0-07-safe-python-comparison.log`. See §2. |
| Runtime (visual) | Not verified. `get_play_state` 23:40: not playing. Last visual captures are historical (`validation/*.png`). | — |
| Human playtest | **No recorded full human playthrough for any phase.** | — |
| Git working tree | **Repository initialized 2026-10-11** (branch `main`, local only, no remote). Baseline commit `3aee103` = tree unchanged, 930 files. `core.autocrlf=false` set locally. | `git log`, P0-04. |

The old "916 checks" figure is superseded: current totals are 1349 suite checks plus 126 Python differential checks (§2). Do not add the two into one number.

## 2. Latest automated results (full regression, 2026-10-11 23:41–23:43 KST, Claude Code)

All 27 `tests/*_test.gd` suites were run through `tests/Run-QuietTest.ps1` on the tree of baseline commit `3aee103` (last `.gd` edit 13:44, `project.godot` 22:14). **1349 checks / 0 failures / 0 `SCRIPT ERROR`** (`foundation_test.gd` prints no count). Summary: `validation/20261011-regression-summary.log`.

| Suite | Checks | Result | Log (`validation/`) |
|---|---|---|---|
| `advanced_special_batch_test.gd` | 42 | PASS | `quiet-advanced_special_batch_test-5846f412751d4f47ac14ca5a78fa3765.log` |
| `boss_attack_patterns_test.gd` | 61 | PASS | `quiet-boss_attack_patterns_test-9b0dfcb7092345ab82d66ac690fe3825.log` |
| `boss_foundation_test.gd` | 63 | PASS | `quiet-boss_foundation_test-f722918144704c3a92cbc1357817913f.log` |
| `boss_integration_test.gd` | 96 | PASS | `quiet-boss_integration_test-e2bda249529c496e8465002dbc809e6b.log` |
| `boss_special_test.gd` | 98 | PASS | `quiet-boss_special_test-a61b81304956459e88f9aea12869a7ff.log` |
| `card_effects_test.gd` | 88 | PASS | `quiet-card_effects_test-5934b0ab211748878dac799025068536.log` |
| `combat_parity_test.gd` | 200 | PASS | `quiet-combat_parity_test-d66e374070994e62a1aa6dddff63d82a.log` |
| `comet_enemy_test.gd` | 21 | PASS | `quiet-comet_enemy_test-2a9a3bddde4f44f7a1115021ea7dc7e5.log` |
| `echo_enemy_test.gd` | 21 | PASS | `quiet-echo_enemy_test-3cbac87b21174313bc95d13e54b0ad59.log` |
| `enemy_combat_test.gd` | 76 | PASS | `quiet-enemy_combat_test-f59ffe10f54842ad8290dd7f49c7e4dc.log` |
| `explosive_enemy_test.gd` | 23 | PASS | `quiet-explosive_enemy_test-a2abcff0b4444ca48111d43b2272e601.log` |
| `foundation_test.gd` | n/a (0 failures) | PASS | `quiet-foundation_test-3ab74c15cc274b73abbcf3cab1dfaad1.log` |
| `hatching_enemy_test.gd` | 22 | PASS | `quiet-hatching_enemy_test-a1e46b51b72646f0873ce8c60f390e23.log` |
| `isolated_script_diagnostics_test.gd` | 5 | PASS | `quiet-isolated_script_diagnostics_test-6ed0e8f5b5ba47c7b0119a3c05a941db.log` |
| `phase1_test.gd` | 155 | PASS | `quiet-phase1_test-ef9a363b126d4031959e7764ec8aa28d.log` |
| `phase2_end_to_end_test.gd` (300 s bot: 522 kills, Lv.23, 6 chests) | 9 | PASS | `quiet-phase2_end_to_end_test-11ee7921a53048e6b572c6bcdcfde711.log` |
| `phase2_followup_test.gd` | 51 | PASS | `quiet-phase2_followup_test-8741a726f1e147e0b2511ed6930bbe53.log` |
| `phase2_test.gd` | 27 | PASS | `quiet-phase2_test-95ac88a34a3841f0ae84e04a9a355218.log` |
| `progression_scaffold_test.gd` | 10 | PASS | `quiet-progression_scaffold_test-beb3b1dd178a4bd7a38120a98fc04a76.log` |
| `pulse_core_enemy_test.gd` | 26 | PASS | `quiet-pulse_core_enemy_test-61e6d44c247a4ad4a39cd0d1d41db20b.log` |
| `ranged_support_batch_test.gd` | 55 | PASS | `quiet-ranged_support_batch_test-3ad7385297434bf8b1ad9c553fc0c3ff.log` |
| `shockwave_enemy_test.gd` | 30 | PASS | `quiet-shockwave_enemy_test-b004214320944cbd89560bc2ad2c5c9c.log` |
| `special_enemies_test.gd` | 28 | PASS | `quiet-special_enemies_test-6c003c16aad848a38e2dca0450518713.log` |
| `special_integration_test.gd` | 70 | PASS | `quiet-special_integration_test-e4a7398ec14a4a1594abe740abfa14e6.log` |
| `special_mixed_soak_test.gd` | 18 | PASS | `quiet-special_mixed_soak_test-a545281d7c164b4ba9711a38b01384af.log` |
| `temporal_enemy_test.gd` | 27 | PASS | `quiet-temporal_enemy_test-f038261d57654e65a987bead7a79f289.log` |
| `void_mine_enemy_test.gd` | 27 | PASS | `quiet-void_mine_enemy_test-963fe12404234e65948e7d33dd88d9e0.log` |

Python differential against `reference/arcade/engine.py` (Python 3.14.5, arcade 3.3.3), 23:41 — **126 checks / 0 failures**, counted separately from the suites above:

| Script | Checks | Result | Log (`validation/`) |
|---|---|---|---|
| `compare_arcade_combat.py` | 54 | PASS | `20261011-compare-combat.log` |
| `compare_arcade_boss_attacks.py` | 12 | PASS | `20261011-compare-boss_attacks.log` |
| `compare_arcade_boss_special.py` | 35 | PASS | `20261011-compare-boss_special.log` |
| `compare_arcade_boss_integration.py` | 25 | PASS | `20261011-compare-boss_integration.log` |

P0-07 re-ran all four comparisons on 2026-10-12: **126 checks / 0 failures**. All four now launch snapshots through `Run-QuietTest.ps1`; the run produced four GUID-named quiet logs, and SHA-256 proved the three historical fixed-name Godot logs were unchanged. Consolidated evidence: `validation/20261012-p0-07-safe-python-comparison.log`.

Bot runs use high HP / invincibility; they prove loop stability, not difficulty or fairness. `special_mixed_soak_test.gd` was run once at its default settings; the 15/60/120 fps matrix of TEST_PROTOCOL §6 was not separately exercised.

## 3. Implementation vs verification by phase

| Phase | Implementation | Automated verification | Human verification |
|---|---|---|---|
| 1 Foundation | Implemented | Passing (phase1, current) | Not recorded |
| 2 Core combat & progression | Mostly implemented (see matrix: death sequence, chest/merge presentation partial) | Passing (phase2 suites, current) | Not recorded — **phase not complete** |
| 3 Special enemies & effects | 25 non-boss kinds have behavior code | Mixed integration and all per-enemy suites passing (current, 23:42) | Not recorded — final visuals/sound pending |
| 4 Boss battles | Spawn/phases/basic+advanced attacks/integration implemented | Foundation, attack patterns, special, integration and 3 boss differentials current | Not recorded — rewards, boss music, boss codex missing |
| 5 Event meta | **Not implemented** (badges, storage, name/ID, leaderboard, special cards) | — | — |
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
9. Evidence identity (P1-01): no file outside `docs/ai/`, `AGENTS.md`, `CLAUDE.md` and `validation/` differs between baseline `3aee103`, commit `d063556` and the working tree, so the 2026-10-11 regression (1349) and differential (126) logs still describe the current code. They were reused, not re-run.

## 5. Legacy documents

`MIGRATION_STATUS.md`, `FEATURE_MATRIX.md`, `README.md`, and `docs/*.md` (Korean) are the historical record up to 2026-10-11 and remain valid evidence sources. They are **not** canonical for current state after this date. Do not delete them.

## 6. Current task

See `docs/ai/CURRENT_TASK.json` (released to `idle` after P0-07). `P1-01` and `P0-07` are done. Next: `P4-01` (Claude Opus 5.5).
`P4-01` is followed by `P4-02` (fresh Opus review context with Sol regression support). Astra High runs only at P3-03, P5-02 and P6-03.
Astra High is reserved for three consolidated gates: `P3-03` combat, `P5-02` event meta, and `P6-03` final release.
P0-07 changed test tooling only; gameplay behavior and phase acceptance were not changed.
