# PROJECT_STATE — Stellaria Godot Migration

**Canonical current-state document.** If this file disagrees with any other document, this file wins.
Update it whenever compile, test, runtime, or blocker status changes. Keep it concise.

- Last updated: 2026-10-11 23:40 KST
- Updated by: Claude Opus (coordination setup, no gameplay changes)
- Project: `Stellaria_Godot_Development`, Godot 4.6.3-stable (official), GDScript, GL Compatibility renderer
- Project root: `C:\Users\김은준PC\Documents\Codex\2026-09-11\new-chat\Stellaria_Godot`
- Original source: Python Arcade *STELLARIA v30.0*. Preserved copy is `reference/arcade/` (read-only reference). On 2026-10-11 the user supplied `Stellaria_v30_0.zip`; `main.py`, `engine.py`, `panels.py`, `upgrades.py`, `visuals.py`, `encounters.py`, `badges.py` match the preserved copy by byte size (hashes not compared).

## 1. Snapshot

| Area | Status | Evidence (date/time KST) |
|---|---|---|
| Funplay MCP connection | WORKING | `get_project_info` via official MCP, 2026-10-11 23:3x (Claude). Tool profile `full`, port 8765, editor not playing. |
| Main scene | `res://scenes/main.tscn` (root `MainMenu`, `scripts/ui/main_menu.gd`) | `project.godot` `run/main_scene`; confirmed by `get_project_info`. |
| Autoloads | `App` (`scripts/core/app.gd`), `FunplayMcpRuntimeBridge` (addon) | Funplay `list_autoloads`, 2026-10-11. |
| Compile status | **PASS — 81 GDScript files, 0 errors** | Funplay `get_script_errors` run by Claude, 2026-10-11 ~23:35. |
| Automated tests (latest code) | **PASS — 830 checks / 0 failures across 9 suites run after the last code edit** | `validation/quiet-*.log`, 13:44 and 22:15 runs. See §2. |
| Automated tests (stale) | `boss_attack_patterns_test` (61 checks) last passed 13:39, **before** the last `run_state.gd` edit (13:43). Needs re-run. | `validation/quiet-boss_attack_patterns_test-17c7…log` |
| Python differential (`compare_arcade_*.py`) | Reported 25/25 for boss integration in `docs/PHASE4_BOSS_INTEGRATION.md`; **no log file found** for that run. | Not independently verified. |
| Runtime (visual) | Not verified this session. Last visual captures are historical (`validation/*.png`, up to 2026-10-11 boss captures). | — |
| Human playtest | **No recorded full human playthrough for any phase.** | — |
| Git working tree | **No `.git` directory found** in the project folder or its parent `new-chat` folder. `.gitignore` exists. Version-control state unknown. | `device_list_dir` recursive listing, 2026-10-11. |

The often-quoted "916 checks" equals 830 (above) + 61 (stale boss attack run) + 25 (Python differential without a log). Do not cite 916 as current until the stale and unlogged parts are re-run.

## 2. Latest automated results (after last code edit at 13:43–13:44)

| Suite | Checks | Result | Log time |
|---|---|---|---|
| `combat_parity_test.gd` | 200 | PASS | 13:44 |
| `phase1_test.gd` (incl. 180 s soak: 394 kills) | 155 | PASS | 13:44 |
| `boss_special_test.gd` | 98 | PASS | 13:44 |
| `boss_integration_test.gd` | 96 | PASS | 13:44 |
| `card_effects_test.gd` | 88 | PASS | 13:44 |
| `special_integration_test.gd` | 70 | PASS | 22:15 |
| `boss_foundation_test.gd` | 63 | PASS | 13:44 |
| `phase2_followup_test.gd` | 51 | PASS | 22:15 |
| `phase2_end_to_end_test.gd` (300 s bot: 522 kills, Lv.23, 6 chests) | 9 | PASS | 22:15 |

Bot runs use high HP / invincibility; they prove loop stability, not difficulty or fairness.
Per-enemy suites (`comet_enemy_test.gd`, `ranged_support_batch_test.gd`, `advanced_special_batch_test.gd`, `enemy_combat_test.gd`, etc.) were last run on 2026-10-08 23:55 (`temporal_enemy_test.gd` 2026-10-11 13:21), before later combat and boss changes.

## 3. Implementation vs verification by phase

| Phase | Implementation | Automated verification | Human verification |
|---|---|---|---|
| 1 Foundation | Implemented | Passing (phase1, current) | Not recorded |
| 2 Core combat & progression | Mostly implemented (see matrix: death sequence, chest/merge presentation partial) | Passing (phase2 suites, current) | Not recorded — **phase not complete** |
| 3 Special enemies & effects | 25 non-boss kinds have behavior code | Mixed integration passing (current); per-enemy suites stale | Not recorded — final visuals/sound pending |
| 4 Boss battles | Spawn/phases/basic+advanced attacks/integration implemented | Foundation, special, integration current; attack patterns stale | Not recorded — rewards, boss music, boss codex missing |
| 5 Event meta | **Not implemented** (badges, storage, name/ID, leaderboard, special cards) | — | — |
| 6 UI, balance, release | **Not started** (tutorial, settings, ranking UI, music, final visuals) | — | — |

Detailed per-feature status: `docs/ai/SOURCE_PARITY_MATRIX.md`.

## 4. Known blockers and risks

1. **No version control detected.** Agents cannot use Git to review or revert changes. Ask the user whether a repository exists elsewhere before any large bundle (TASKS: `P0-04`).
2. **Stale boss attack test.** `boss_attack_patterns_test.gd` must be re-run on current code before Phase 4 bundles are built on top of it (TASKS: `P0-02`).
3. **Claude session cannot run shell commands on the user's PC.** Claude can read/write project files and use Funplay MCP, but cannot run `tests/Run-QuietTest.ps1` or Git. Headless test execution belongs to Codex.
4. Python differential scripts need a local Python environment able to import `reference/arcade/engine.py`; their output is not saved to `validation/` (TEST_PROTOCOL §4 asks for this going forward).
5. Stray files: `new_gd_script.gd` at the project root (user-saved shockwave fixture, keep), `*.tmp` files in `tests/` and `scripts/core/` (ignored by `.gitignore`). Do not delete without user approval.
6. `.funplay/skills/funplay-godot-project.md` still says tool profile `core`; the live server reports `full`. Regenerating it is Funplay-owned; harmless.

## 5. Legacy documents

`MIGRATION_STATUS.md`, `FEATURE_MATRIX.md`, `README.md`, and `docs/*.md` (Korean) are the historical record up to 2026-10-11 and remain valid evidence sources. They are **not** canonical for current state after this date. Do not delete them.

## 6. Current task

See `docs/ai/CURRENT_TASK.json` (currently `idle`). Next work: `docs/ai/TASKS.md` → NOW.
