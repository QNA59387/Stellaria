# TEST_PROTOCOL

Task-specific gates and model assignments: [MASTER_PLAN.md](MASTER_PLAN.md). Documentation-only tasks use document/diff/JSON checks, not game tests.

Two kinds of evidence, never mixed:
- **Automated verification** — compile checks, headless test suites, Python differential comparisons, Funplay MCP inspection. Can mark logic `VERIFIED`.
- **Human verification** — a person plays and judges feel, balance, readability, visuals, audio, input. Required for anything listed under HUMAN VERIFICATION REQUIRED in `TASKS.md`. Headless results never substitute for it.

Ground rules (from the user, see also `docs/QUIET_TESTING.md`):
1. **Do not disturb the user's foreground applications.** Use the headless, windowless runner whenever one is available. Never steal focus, never close or restart the Godot editor, never kill processes you did not start.
2. **No game audio during tests** unless audio itself is being tested and the user has approved it. Do not change `project.godot` audio settings, system volume, or other apps' settings.
3. **No direct HTTP to the Funplay endpoint.** Use official MCP tools only. If MCP tools are not exposed, say so and do not record MCP results.
4. **Never copy the Funplay auth token** (or any credential) into files, logs, or chat.
5. Each run uses its own log file. Record the log path as evidence.

Engine path used by scripts: `..\.tools\godot-4.6.3\Godot_v4.6.3-stable_win64.exe` (relative to the project root, i.e. under `new-chat\.tools`).

---

## 1. Compile check

Preferred (no window, no process): Funplay MCP `get_script_errors` with defaults (`path: res://`). Pass = `error_count: 0`. Record `checked` count.

Alternative (Codex): headless import — `Godot_v4.6.3-stable_win64.exe --headless --audio-driver Dummy --path <project> --import --log-file <unique log>`.

The message `ERROR: Failed to read the root certificate store` in headless logs is a known Windows environment message; it is not a script error.

## 2. Automated test suites (headless, silent)

Full regression (2026-12-13, MASTER_PLAN_V2 P0-02): `tests/run_all.sh [-j JOBS] [-t TIMEOUT] [PATTERN]` runs every `tests/*_test.gd`
headless with dummy audio, logs each suite under `validation/regress/<time>/`, re-runs each failing suite once alone (passing alone =
FLAKY) and prints a summary table (`summary.txt`). Set `GODOT` to the engine binary (Git Bash on Windows). Baseline on the cloud
Linux runner (Godot 4.6.3, 3 jobs, about 13 min): 137 suites, 5 known failures that predate the plan (event_flow 2, event_meta_gate
2, score_store 3, perf_boss_pixel, special_click 2 -- school-event flows, a store path and two window-only checks).

```
powershell -NoProfile -ExecutionPolicy Bypass -File tests/Run-QuietTest.ps1 -TestScript <suite>.gd [-TimeoutSeconds 120]
```

The runner uses `--headless --audio-driver Dummy`, `CreateNoWindow`, a unique `validation/quiet-<suite>-<guid>.log`, kills only its own process on timeout, and returns exit code 1 if any `SCRIPT ERROR:` appears. `-ExecutionPolicy Bypass` applies to that process only; do not change user/system policy.

Current regression set (expected counts as of 2026-10-11):

| Suite | Checks |
|---|---|
| `foundation_test.gd` | (0 failures expected) |
| `phase1_test.gd` | 155 |
| `phase2_test.gd` | 27 (2026-10-11 baseline log) |
| `phase2_followup_test.gd` | 51 |
| `phase2_end_to_end_test.gd` | 9 |
| `card_effects_test.gd` | 88 |
| `combat_parity_test.gd` | 200 |
| `enemy_combat_test.gd`, `special_enemies_test.gd`, `<kind>_enemy_test.gd`, `ranged_support_batch_test.gd`, `advanced_special_batch_test.gd` | per suite |
| `special_integration_test.gd` | 70 |
| `special_mixed_soak_test.gd` | soak |
| `boss_foundation_test.gd` | 63 |
| `boss_attack_patterns_test.gd` | 61 |
| `boss_special_test.gd` | 98 |
| `boss_integration_test.gd` | 96 |

Report totals without double-counting re-runs. A suite result counts as current only if its log is newer than the last change to any `.gd` file it exercises.

## 3. Funplay MCP checks

Run in this order before and after implementation work:
1. `get_project_info` — project name, Godot version, main scene, `is_playing_scene`.
2. `get_script_errors` — 0 errors.
3. `get_console_logs` with `severity: error` — no new game errors.
4. `get_play_state` — confirm the editor is not left playing.

Read-only inspection tools (`get_scene_tree`, `list_scripts`, `list_autoloads`, `read_file`) are always allowed. Mutating tools (`edit_script`, `write_file`, `delete_file`, `execute_code`, `set_*`, `save_scene`) only within a claimed task's `files_in_scope`. Do not modify `res://addons/funplay_mcp/`.

## 4. Python differential comparison

`tests/compare_arcade_*.py` compare the preserved original (`reference/arcade/engine.py`) and Godot snapshots.
P0-07 made all four scripts launch Godot only through `Run-QuietTest.ps1`, giving each snapshot a headless, Dummy-audio, windowless process, a GUID log, a bounded wait and owned-process termination.
Run a comparison from the project root with `python -I -B tests/compare_arcade_<name>.py`. A legacy Godot executable argument is harmless but no longer used by the three formerly direct launchers.
Requires local Python able to import the reference. Preserve the generated `validation/quiet-<snapshot>-<guid>.log` path and save a uniquely named comparison summary when recording evidence.
A differential claim without a saved log and code identity is not evidence.

## 5. Runtime / visual verification (needs permission)

Editor Play/Stop and Funplay `enter_play_mode` / `exit_play_mode` / `capture_*` open a game window and can take focus. **Ask the user first, every time.** Until approved, write "visual check deferred". When approved: capture with Funplay, save PNGs under `validation/`, then `exit_play_mode` and confirm `get_play_state` shows not playing. Historical PNGs do not verify later code.

## 6. Crash checks

- Every Godot process gets its own `--log-file` (prevents the shared `user://logs` race that crashed the engine once).
- Treat non-zero exit, timeout, or `SCRIPT ERROR:` as failure.
- Long-run soaks: run at 15, 60, and 120 fps where the suite supports it; check that arrays (bullets, hazards, reservations) stay under their caps.

## 7. Regression procedure (every task)

P3-03 additions: `combat_gate_test.gd` checks protected temporal contacts and pause/card/death/boss boundaries (30 checks); `python -I -B tests/compare_arcade_combat_gate.py` compares moving-player shockwaves and trail damage priority at 15/60/120 FPS (18 keys). Use the quiet runner for the GDScript suite. `special_mixed_soak_test.gd` already contains all three simulation rates; one invocation covers the rate matrix. Never count retained E3 exceptions as exact source equalities or a cap-policy assertion as user approval.

1. Before: section 3 checks when inspecting live Godot; reuse current evidence for unchanged code and run focused baseline checks where gaps exist.
2. After: compile and affected/new suites. Run full regression for shared simulation/persistence changes, independent bundle acceptance, and release; docs-only changes need document checks.
3. Failures are fixed in the same task only if they are inside `files_in_scope`; otherwise open a new task.
4. Record commands, log paths, and counts in `HANDOFF_LOG.md`; update `PROJECT_STATE.md`.

## 8. Human playtest procedure

Run the game normally (F5 in the editor or `Run.ps1`). For each HV item in `TASKS.md` record: date, tester, build/time of last code change, steps, what was observed, pass/fail, and screenshots if useful. Only the human marks HV items as passed; agents copy the result into `HANDOFF_LOG.md` and `PROJECT_STATE.md`.

## 9. Looking at the game without disturbing the human (Windows)

To see a screen (not only test numbers) run a capture script with **no window at all**; nothing can pop up or take focus from a game the human is playing, and the viewport still renders:

`Godot_v4.6.3-stable_win64.exe --path . --no-window --resolution 1280x720 --audio-driver Dummy --disable-vsync -s tests/verify_<x>_capture.gd -- <prefix>`

The script saves PNGs to `validation/` (`root.get_viewport().get_texture().get_image()` after `await RenderingServer.frame_post_draw`). Verified 2026-10-18. Older fallback: `--position 9000,9000` (a real window off the screen; it can still steal focus). Suites stay `--headless`.
