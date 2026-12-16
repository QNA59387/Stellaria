# HANDOFF_LOG

Append-only. Newest entry at the bottom. This is a history, not the current state — `PROJECT_STATE.md` is canonical.
Never paste authentication tokens, passwords, or participant data here.

Template:

```
## YYYY-MM-DD — TASK-ID — Agent

- Objective:
- Completed:
- Files changed:
- Tests performed:
- Results:
- Known issues:
- Not verified:
- Recommended next action:
- Recommended model:
- Git commit or working-tree state:
```

After writing the handoff entry, the user-facing report must state in Korean: what was changed, the exact task and phase completion boundary, what remains incomplete or unverified, changed files, verification evidence, overall queue progress, the next task/model, and any required user action.

History before 2026-10-11 is in `MIGRATION_STATUS.md` and `docs/*.md` (Korean).

---

## 2026-10-11 — P0-01 — Claude Opus

- Objective: Establish file-based Claude/Codex coordination and an evidence-based current state. No gameplay changes.
- Completed: Audited project config, scenes, scripts, tests, validation logs, legacy docs, and the original Python v30.0 source. Created `docs/ai/` (8 files) and `CLAUDE.md`; appended a delimited coordination section to `AGENTS.md`.
- Files changed: `docs/ai/PROJECT_STATE.md`, `docs/ai/ROADMAP.md`, `docs/ai/TASKS.md`, `docs/ai/HANDOFF_LOG.md`, `docs/ai/TEST_PROTOCOL.md`, `docs/ai/ARCHITECTURE.md`, `docs/ai/SOURCE_PARITY_MATRIX.md`, `docs/ai/CURRENT_TASK.json` (new); `CLAUDE.md` (new); `AGENTS.md` (appended section, Funplay block untouched). No `.gd`, `.tscn`, `project.godot`, addon, or reference files changed.
- Tests performed: Funplay MCP `get_project_info` (success), `get_script_errors` (81 files, 0 errors), `list_autoloads`, `get_play_state` (not playing). Read existing `validation/quiet-*.log` results. No headless tests run (this Claude session cannot execute commands on the PC).
- Results: Compile clean. 830 checks across 9 suites passed after the last code edit. `boss_attack_patterns_test.gd` (61) is stale; Python differential (25) has no saved log.
- Known issues: No `.git` found. Per-enemy suites last ran 2026-10-08. Funplay skill file says profile `core` while server runs `full`.
- Not verified: Runtime visuals, audio, human playtests, Python differential results, Git state.
- Recommended next action: Codex Astra runs P0-02 and P0-03; user answers P0-04; then Claude Opus claims P4-01.
- Recommended model: Codex Astra (P0-02/03), Claude Opus (P4-01).
- Git commit or working-tree state: No repository detected; nothing committed.

## 2026-10-11 — P0-02 / P0-03 / P0-04 — Claude Opus (Claude Code, local)

- Objective: Re-verify state from a local shell, create a Git baseline, re-run stale/unlogged checks, and record a full regression baseline. No gameplay changes.
- Completed: P0-04 `git init` (branch `main`) + baseline commit of the unchanged tree. P0-02 `boss_attack_patterns_test.gd` re-run and all four `tests/compare_arcade_*.py` run with saved logs. P0-03 all 27 `tests/*_test.gd` suites run quietly. P0-02/03 were transferred from Codex Astra to Claude Opus by user decision.
- Files changed: `docs/ai/PROJECT_STATE.md`, `docs/ai/TASKS.md`, `docs/ai/SOURCE_PARITY_MATRIX.md`, `docs/ai/HANDOFF_LOG.md`, `docs/ai/CURRENT_TASK.json`; new logs under `validation/`. Three tracked logs (`validation/20261010-boss-differential-godot.log`, `20261011-boss-attack-differential-godot.log`, `20261011-boss-special-differential-godot.log`) were overwritten by the differential scripts, which use fixed log names. No `.gd`, `.tscn`, `project.godot`, addon, or reference files changed.
- Tests performed: Funplay `get_project_info`, `get_script_errors`, `get_play_state` (23:40). `tests/Run-QuietTest.ps1` for every `tests/*_test.gd` (23:41–23:43). `python tests/compare_arcade_{combat,boss_attacks,boss_special,boss_integration}.py <godot>` (23:41).
- Results: Compile 81 files / 0 errors; editor not playing. Suites: 1349 checks / 0 failures / 0 script errors across 27 suites (`validation/20261011-regression-summary.log`). Python differential: 54 + 12 + 35 + 25 = 126 checks / 0 failures (`validation/20261011-compare-*.log`). `phase2_test.gd` now reports 27 checks (TEST_PROTOCOL lists 23 as last known).
- Known issues: Three differential scripts bypass `Run-QuietTest.ps1` and overwrite fixed-name logs. Four empty editor folders (`export_templates`, `feature_profiles`, `script_templates`, `text_editor_themes`) are not tracked by Git.
- Not verified: Runtime visuals, audio, human playtests; soak at 15/60/120 fps separately; per-enemy parity against the original (P3-01).
- Recommended next action: User approves P4-01; Claude Opus claims it in `CURRENT_TASK.json` and implements boss rewards.
- Recommended model: Claude Opus (P4-01), Codex Astra (P4-02 verification).
- Git commit or working-tree state: Baseline `3aee103`; this entry is committed in the following commit on `main`.

## 2026-10-12 KST — P0-06 — Codex (joint planning)

- Objective: Expand the seven-row remaining-work summary into a complete six-phase execution plan with explicit models, dependencies, verification and handoff rules.
- Completed: Created MASTER_PLAN.md; preserved existing task IDs; expanded the board to 25 remaining/conditional tasks. Linked both agent entrypoints, roadmap, state and test protocol. Split local event data from shared-server integration, added comprehensive card/buff and enemy audits, independent acceptance gates, user-asset presentation and export acceptance.
- Files changed: docs/ai/MASTER_PLAN.md (new), TASKS.md, ROADMAP.md, PROJECT_STATE.md, CURRENT_TASK.json, TEST_PROTOCOL.md, HANDOFF_LOG.md, AGENTS.md, CLAUDE.md.
- Models: This documentation task ran in Codex (GPT-6 family); exact selected UI effort was not exposed and is not asserted. Future task assignments explicitly name requested Claude Opus 5.5 (actual availability/effort to confirm), Codex Astra High/Medium, Sol Medium, Terra Medium and optional Luna Medium.
- Source findings used in the plan: Preserved special chest permits three picks; special_score multiplies current score with source rounding; wish respects eligible-tier pools; death duration is 2.6 in the current source. Snapshot manifest origin differs from an earlier suggested distribution path; P1-01 resolves provenance by hashes.
- Tests performed: Read-only Git status was clean before changes. Read source functions and saved regression summary. PowerShell document validation checked 25 unique queue IDs, model fields, known task references, acyclic dependency graph, plan entrypoint links, required file existence and valid idle CURRENT_TASK.json. git diff --check passed.
- Results: Document structure/consistency checks passed. No game test was repeated and no feature was promoted to VERIFIED. Prior Godot 1349 checks and Python 126 checks remain separately attributed to Claude's saved evidence.
- Known issues: Python differential launcher safety/unique logs still require P0-07. Shared-server live checks need a designated test endpoint. Detailed presentation remains deferred.
- Not verified: Fresh runtime, audio, human playthroughs, target-machine performance and exact Claude model availability. Planning cannot establish these.
- Recommended next action: On the user's instruction to start execution, P1-01 focused evidence reconciliation; then P0-07 quiet comparison tooling; then P4-01 boss rewards.
- Recommended model: P1-01 Astra Medium; P0-07 Sol Medium with Astra High review in P4-02; P4-01 requested Claude Opus 5.5; P4-02 Astra High.
- Git commit or working-tree state: Documentation changes are uncommitted. No commit/push, gameplay file edit, Godot launch, audio playback, config/token edit or HTTP endpoint request.

## 2026-10-12 KST — P0-06 amendment — Codex (cost-optimized model allocation)

- Objective: Reduce Astra High usage after the user selected Claude Opus as the default cost-efficient model.
- Completed: Reassigned implementation, source audits and ordinary task-level review to Opus; assigned Sol Medium to routine quiet regression/tooling; reserved Astra High for exactly three consolidated gates: P3-03 combat integration, P5-02 event-meta integration and P6-03 final release.
- Files changed: MASTER_PLAN.md, TASKS.md, ROADMAP.md, PROJECT_STATE.md, CURRENT_TASK.json, HANDOFF_LOG.md, AGENTS.md, CLAUDE.md.
- Review structure: Ordinary review uses a fresh Opus context when practical, with Sol test evidence. Astra failures return major corrective work to Opus.
- Tests performed: Documentation consistency checks, dependency-cycle validation, model-allocation scan and git diff check. No game execution was required for this planning-only amendment.
- Results: Astra High default task count reduced to three gates. Existing feature/test evidence and task IDs are preserved.
- Known limitations: Opus task-level review is less independent than a different-model review. Consolidated Astra gates therefore cover all accumulated work since the previous gate, and human checks remain mandatory.
- Recommended next action: P1-01 with the user's actual Claude Opus model, then P0-07 with Sol Medium.
- Git commit or working-tree state: Documentation changes remain uncommitted; no gameplay files changed.

## 2026-10-12 KST — P1-01 — Claude Opus 5.5 (Claude Code, local)

- Objective: Confirm source identity and that saved baseline evidence still describes the current code. No gameplay changes.
- Agent/model/effort: Claude Code local session, model `claude-opus-5-5`; the effort level is not exposed to the session and is not asserted.
- Completed: SHA-256 comparison of `reference/arcade/` against `reference/source_manifest.json` and four external copies (read-only, zips hashed in memory, nothing extracted or copied). Code-identity check of saved logs. Stale-statement scan of `CLAUDE.md`, `AGENTS.md` and `docs/ai/`.
- Files changed: `docs/ai/PROJECT_STATE.md`, `docs/ai/TASKS.md` (P1-01 done; P5-02 dependency aligned with MASTER_PLAN), `docs/ai/HANDOFF_LOG.md`, `docs/ai/CURRENT_TASK.json`; new `validation/20261012-p1-01-source-identity.log`. No `.gd`, `.tscn`, `project.godot`, addon or reference files changed.
- Commands: `python -I <scratch>/source_identity.py <project> <4 external paths>`; `git diff --stat 3aee103 d063556 -- scripts tests scenes data project.godot addons assets reference`; `git status --short`.
- Results: `reference/arcade/` = manifest (192/192 identical) = `Downloads\Stellaria_v30.0` folder = `Downloads\Stellaria_v30.0 (2).zip`. `Downloads\Stellaria_v30.0.zip` differs in 13 files and lacks 83; `new-chat\outputs\Stellaria_v30.0` differs in 18 files and lacks 120 — both are other builds and are rejected as parity sources. No code difference between `3aee103`, `d063556` and the working tree, so the 1349-check regression and 126-check differential logs were reused without re-running.
- Stale conflicts: the 916 count, the no-Git claim and the Claude-cannot-run-commands claim were already corrected in current docs; the remaining "byte size, hashes not compared" statement in PROJECT_STATE was replaced with the hash result.
- Tool capabilities this session: file read/write, PowerShell and Git Bash, Git 2.54, Python 3.14.5 with arcade 3.3.3, `tests/Run-QuietTest.ps1`, official Funplay MCP tools (last called 2026-10-11 23:40; not re-called for this docs-only task).
- Known issues: the snapshot lacks `cloudflare/` and `leaderboard.example.json` (present only in the origin folder) although P5-03 cites `cloudflare/` as source — needs a user decision before P5-03. `leaderboard.json` and a test `scores.db` in the origin folder were not opened.
- Evidence scope: static (hashes, Git identity). No compile, test, runtime or human evidence was produced or upgraded.
- Human items: HV-01 remains pending; Phase 1 human acceptance stays open.
- Open decision carried forward: the original gives ordinary treasure chests a 1% chance of tier 7 (`SPECIAL_CHEST_CHANCE`); Godot omits it and MASTER_PLAN P4-01 does not say whether it belongs to P4-01 or the P2-02 audit.
- Next task/model: P0-07 (Codex Sol Medium), then P4-01 (Claude Opus 5.5).
- Git commit or working-tree state: uncommitted on top of `d063556`; changed paths are the Codex planning documents plus the files listed above.

## 2026-10-12 KST — User decisions (recorded by Claude Opus 5.5)

- Shared leaderboard: the original shares rankings between computers through Cloudflare. The user will apply it only after the base game is fully built. P5-03/P5-04 are deferred accordingly; the missing `cloudflare/` snapshot files are not needed until then.
- Reporting: every task report must state the next task, its agent/model, the user's required action, and overall progress as a percentage.
- Files changed: `docs/ai/PROJECT_STATE.md`, `docs/ai/TASKS.md`, `docs/ai/HANDOFF_LOG.md`. No gameplay files. Uncommitted.
- Commits (later the same day): Claude commits locally at sensible checkpoints on its own judgment; Codex commits only on request; nobody pushes. `CLAUDE.md`, `MASTER_PLAN.md` section 4 and `PROJECT_STATE.md` updated.
- Automatic continuation: Claude watches the coordination files for Codex task completion, verifies it, and proceeds to its next task without a user prompt. `TASKS.md` rules updated.

## 2026-10-12 KST — Coordination reporting amendment — Codex

- Objective: Make Claude/Codex handoffs explicit about prior-work inspection, exact completion boundaries, evidence and the next assigned model.
- Completed: Added the reporting and model-mismatch stop rules to both agent entrypoints and the shared task, plan and handoff documents.
- Files changed: `AGENTS.md`, `CLAUDE.md`, `docs/ai/TASKS.md`, `docs/ai/MASTER_PLAN.md`, `docs/ai/HANDOFF_LOG.md`.
- Evidence: Documentation diff and whitespace validation only; no gameplay, Godot project, source snapshot or Funplay addon files were changed.
- Completion boundary: The coordination rule update is complete. P0-07 implementation was not started because this session cannot confirm that the active model is the assigned `SOL-M` (Codex Sol Medium).
- Remaining/unverified: P0-07 remains entirely todo; no compile, automated gameplay, MCP runtime or human verification was performed in this documentation-only amendment.
- Next task/model: P0-07 with Codex Sol Medium, followed by P4-01 with Claude Opus 5.5.
- User action: Select Codex Sol Medium before asking to continue P0-07.
- Git state: Changes remain uncommitted; Codex does not commit unless the user requests it.

## 2026-10-12 KST — P0-07 — Codex Sol Medium

- Objective: Make all Python Arcade-versus-Godot comparisons silent, windowless, timeout-bounded and collision-safe without changing their numeric comparisons or historical evidence.
- Previous work inspected: P1-01 handoff, current diff/status, all four `compare_arcade_*.py` scripts, existing snapshots, `Run-QuietTest.ps1`, TEST_PROTOCOL and saved differential logs.
- Completed: Replaced direct Godot launches in combat, boss-attack and boss-special comparisons with `Run-QuietTest.ps1`. Boss integration already used it. All four now receive headless mode, Dummy audio, CreateNoWindow, GUID logs, bounded wait/exit handling and termination limited to the runner-owned Godot process.
- Files changed: `tests/compare_arcade_combat.py`, `tests/compare_arcade_boss_attacks.py`, `tests/compare_arcade_boss_special.py`, `docs/ai/CURRENT_TASK.json`, `TASKS.md`, `PROJECT_STATE.md`, `TEST_PROTOCOL.md`, `HANDOFF_LOG.md`; added `validation/20261012-p0-07-safe-python-comparison.log`. Four new GUID quiet logs were generated.
- Automated evidence: Python syntax compile 4/4. Differentials: combat 54/0, boss attacks 12/0, boss special 35/0, boss integration 25/0; total 126 checks / 0 failures. Three historical fixed-name Godot logs retained identical SHA-256 values before and after.
- Official Funplay MCP evidence: `get_project_info` confirmed Godot 4.6.3/main.tscn/not playing; `get_script_errors` checked 81 GDScript files with 0 errors; error console returned 0 lines; final `get_play_state` was not playing. No direct HTTP was used.
- Completion boundary: Every P0-07 acceptance criterion is satisfied. This closes only the comparison-tooling prerequisite; no gameplay feature, phase exit criterion or human gate was completed.
- Not verified/changed: No visible runtime, audio listening, gameplay balance or human playthrough. No `.gd`, `.tscn`, `project.godot`, original Arcade source or Funplay addon change.
- Next task/model: P4-01, Claude Opus 5.5. It implements tier-7 boss rewards and four special cards; P4-02 later performs fresh Opus review with Sol regression support.
- User action: Switch to Claude Opus 5.5 before starting P4-01.
- Queue progress: 7 of 30 planned tasks done (23.3%).
- Git state: Changes remain uncommitted; Codex did not commit or push.

## 2026-10-12 KST — P4-01 — Claude Opus 5.5 (Claude Code, local)

- Objective: Make boss rewards real: tier-7 chests that can be opened and the four special cards, per `engine.py` and `upgrades.py`.
- Agent/model/effort: Claude Code local session, model `claude-opus-5-5`; the effort level is not exposed to the session and is not asserted.
- Previous work inspected: Codex Sol's P0-07 diff and log were reviewed and the three changed differentials re-run (54/0, 12/0, 35/0) before starting; committed as `725036d`.
- Source functions ported: `chest_tier_roll`, `drop_chest`, `open_chest`, `choose_chest_card`, `apply_special`, `reroll_card`, `hurt` (combo guard), the level-up wish block of `Game.tick`; `special_choices`, `special_stage_text`; `main.py` `card_reveal_age`/`cards_ready`/`card_action` and the right-click handler.
- Completed:
  - Boss kills drop a tier-7 chest at the boss position; the existing `pending_special_rewards` record gains `claimed`, set when the chest opens.
  - Special draw: up to three distinct tier-7 cards, three immediate picks per chest, capped cards replaced, no 1.55 s confirm flow; the chest stays on the ground when every special card is capped.
  - `special_score` multiplies the current score by 1.5 with Python half-even rounding; `special_combo` guards one HP hit with a live combo; `special_reroll` grants a right-click reroll (never in a special draw, same tier in a chest, no charge spent on an invalid index or empty pool); `special_wish` replaces the next level-up draw with up to three cards of the highest available tier in 4..min(6, 3 + stage) and keeps the token when nothing qualifies.
  - Treasure chests roll the source 1% special chance first.
  - UI: special-chest modal with stage texts, pick counter and reveal lock; reroll hint and right-click; HUD lines for unclaimed chests, rerolls, wishes and combo guards; codex card count no longer counts special cards.
- Files changed: `scripts/core/run_state.gd`, `card_rules.gd`, `progression_flow.gd`, `run.gd`, `scripts/combat/boss_flow.gd`, `world.gd`; new `tests/boss_rewards_test.gd`, `tests/boss_rewards_snapshot.gd`, `tests/compare_arcade_boss_rewards.py`, `assets/ui/chests/chest_special.png` (copy of the source file); docs `PROJECT_STATE.md`, `TASKS.md`, `SOURCE_PARITY_MATRIX.md`, `ARCHITECTURE.md`, `HANDOFF_LOG.md`, `CURRENT_TASK.json`. No existing test was edited. No addon, reference or `project.godot` change.
- Commands/MCP: `tests/Run-QuietTest.ps1` for all 28 suites; `python -I -B tests/compare_arcade_<name>.py` for 5 scripts; Funplay `get_script_errors` (83 checked, 0 errors), `get_console_logs` severity error (0 lines), `get_play_state` (not playing).
- Results: new suite `boss_rewards_test.gd` 86/0; new differential 51/0; full regression 1435 checks / 0 failures / 0 script errors; all differentials 177/0. Logs: `validation/20261012-p4-01-regression-summary.log`, `validation/20261012-p4-01-compare-*.log`.
- Decisions and deliberate differences:
  - 1% treasure special roll included on Claude's recommendation; the user was asked three times and did not object. It shifts the RNG stream, so the 300 s bot run now reports 680 kills / Lv.27 instead of 522 / Lv.23 (assertions unchanged).
  - Same-tick level-up plus chest: the source lets the level-up draw overwrite the special cards while `special_draw` stays true (the chest picks are lost and the level-up cards are then routed through `apply_special`). Godot finishes the special draw first and then shows the queued level-up. Recorded as `DIFFERS_FROM_ORIGINAL`; the differential clears the boss gem before the pickup tick so both sides take the ordinary path.
  - `pending_special_rewards` keeps its name and its entries for the whole run so existing boss suites stay valid; "pending" now means `claimed == false`.
  - Not ported here: `high_cards` and other result statistics (P5-01), special-chest reveal animation and sounds (P6), `chest_tier_probabilities` display (P6-01 probability screen).
- Evidence scope: compile and automated logic only. Nothing was run on screen.
- Unresolved / to check in P4-02: no defect known. Reviewer should look at the reveal lock restarting when a capped card is replaced, rerolling an already selected chest card (source allows it), and whether the tinted fallback chest is acceptable until the editor imports `chest_special.png`.
- Human items: HV-04 (boss rewards on screen) pending; visible chest interaction has never been observed.
- Next task/model: P4-02 — fresh Claude Opus 5.5 review context, with Codex Sol Medium running the documented regression. Then P4-03 and P2-01 (Opus).
- Queue progress: 7 of 30 planned tasks done (23.3%); P4-01 is implemented and will count as done once P4-02 accepts it.
- Git state: committed on `main` right after this entry.

## 2026-10-12 KST — P4-02 — Claude Opus 5.5 (fresh review context, subagent)

- Objective: Independent task-level review of P4-01 (commit `7e36715`, tier-7 boss chests and the four special cards). The reviewer did not write the code under review.
- Agent/model/effort: Claude Code subagent, model `claude-opus-5-5`, fresh context; effort level not asserted. Codex Sol Medium regression support was not used; the reviewer ran the regression itself.
- Verdict: **accepted with fixes.** One localized defect fixed, no redesign needed, nothing handed back.
- Inspected: `git diff 725036d 7e36715 -- scripts tests` (all six gameplay files and the three new test files), the P4-01 handoff, `MASTER_PLAN.md` P4-01/P4-02, `TEST_PROTOCOL.md`.
- Source functions compared (read): `engine.py` `chest_tier_roll`, `drop_chest`, `open_chest`, `choose_chest_card`, `apply_special`, `reroll_card`, `confirm_chest_card`, `hurt`, `start_death`, `finish`, `update`, the chest pickup loop and the level-up/wish block of `Game.tick`; `upgrades.py` `SPECIAL_UPGRADES`, `available_cards`, `special_choices`, `special_stage_text`, `choices`; `main.py` `card_reveal_age`, `cards_ready`, `card_action`, the `card_key`/`card_age` update, the right-click branch of `on_mouse_press`, help text near line 1388.
- Source behavior reproduced by running `engine.py` in a throwaway script (not kept): (1) a level-up in the same tick as a chest pickup overwrites the chest cards while `chest_draw`/`special_draw` stay set — for a special chest the level-up cards then go through `apply_special` (stage and stat only, no card side effects), for an ordinary chest the chest is simply lost; (2) `reroll_card` works on an already selected chest card and leaves `chest_selected` and the reveal timer alone; (3) `int(round(score*1.5))` equals the integer half-even formula for 0..5000 and four large values; (4) with fewer than three special stages left the source draw can never close; (5) a chest touched during the death sequence opens a draw and the run then never finishes; (6) a wish at a level divisible by 10 replaces the roulette draw and keeps `luck_roulette` set.
- Commands: `powershell -NoProfile -ExecutionPolicy Bypass -File tests/Run-QuietTest.ps1 -TestScript <suite>.gd -TimeoutSeconds 120` for every `tests/*_test.gd`; `python -I -B tests/compare_arcade_<name>.py` for combat, boss_attacks, boss_special, boss_integration, boss_rewards. Funplay MCP (official tools, read-only): `get_project_info` (Godot 4.6.3, not playing), `get_script_errors` (83 checked, 0 errors, after the fix), `get_console_logs` severity error (0 lines), `get_play_state` (not playing). No HTTP, no play mode, no window, no audio.
- Results:
  - Unmodified commit `7e36715` (00:44–00:46): 28 suites **1435 / 0**, 5 differentials **177 / 0**. The implementer figures are confirmed.
  - After the fix and added tests (00:49–00:50): 28 suites **1462 / 0 / 0 script errors**, 5 differentials **181 / 0**. `boss_rewards_test.gd` 113/0 (was 86), `compare_arcade_boss_rewards.py` 55/0 (was 51). Summary: `validation/20261012-p4-02-regression-summary.log` (per-suite `quiet-*.log` names inside).
  - The new regression check was run once with the fix reverted and failed as intended (`quiet-boss_rewards_test-8ceae148161b459fa51c69f37c40b2bb.log`, 113/1), then passed again with the fix.
- Defects:
  1. **Fixed.** `scripts/core/run.gd` `_confirm_chest_card` (line 334 onward) hid the overlay unconditionally after a chest confirm. When a level-up is queued behind an ordinary chest (same-tick pickup, the case P4-01 documents), `confirm_chest_card()` draws the level-up and rebuilds the modal through `cards_requested`, and the handler then hid it: combat stayed paused with three invisible cards that only the 1/2/3 keys could pick. The line predates P4-01 but is in its file scope and in its acceptance case "queued level-up plus chest"; the special-chest path in `_select_card` already had the correct `cards.is_empty()` check. Fix: hide only when `state.cards.is_empty()`. Regression test added in the run-scene part of `boss_rewards_test.gd`.
  - No defect found in `run_state.gd`, `card_rules.gd`, `progression_flow.gd`, `boss_flow.gd` or `world.gd`.
- Review results by topic (logic only):
  - Special draw: up to three distinct cards, three immediate picks, capped cards replaced with the source rule including the `replacements[0]` duplicate fallback, no 1.55 s confirm, chest stays on the ground when all four cards are capped — matches. Godot additionally closes the draw when no special stage is left; the source would stay stuck. Unreachable through chests (stages are spent three per chest and death ends the run), but it becomes reachable if P5-01 grants special stages another way. Godot also calls `special_choices` on the closing pick, which only shifts the RNG stream.
  - `special_score`: integer half-even formula equals Python for all tested scores; applied to the current score only.
  - `special_combo`: spent only on an HP hit with a live combo; not on phase or shield blocks, not on combo timeout; lethal hit without revive spends a guard and still clears the combo (source `start_death`); with revive the combo is kept.
  - `special_reroll`: refused in a special draw, tier-bound in a chest, pool excludes shown cards, no charge on invalid index or empty pool; rerolling an already selected chest card is allowed exactly as in the source.
  - `special_wish`: ceiling `min(6, 3 + stage)`, minimum tier 4, highest available tier only, level gate for tier 6, token kept when nothing qualifies and spent later, level-up draws only, replaces a luck-roulette draw — matches.
  - Treasure 1% roll comes before the normal weights; boss chests are always tier 7.
  - Bookkeeping: one record and one chest per boss, `claimed` set when the chest opens; no loss or double grant for repeated defeat hook, two bosses, same-tick death, revive, give-up, unopened chest at run end, restart. Give-up cannot be reached from the UI while a draw is open (`_show_pause` refuses), and `finish()` clears the draw if called anyway.
  - Same-tick level-up and chest: the documented `DIFFERS_FROM_ORIGINAL` is accurate and correctly implemented. It applies to ordinary chests as well, which the P4-01 text did not say; the matrix row now says so.
  - UI code: reveal lock `0.35 + 0.22 * (n - 1) + 1.0` s equals `cards_ready`; it restarts when the offered cards change and not otherwise, like the source `card_key`. The source scales the timer by the animation-speed setting, which Godot does not have yet. Keys 1/2/3 go through the same lock.
- Tests added (behavioral):
  - `tests/boss_rewards_test.gd` (+27 checks): ordinary chest plus queued level-up at state level and through the run scene (the fixed defect); reroll of a selected chest card without shortening the confirm wait; kept wish token spent on a later single-card pool; run end during an ordinary chest reveal; two-card special draw; lethal hit with guards; pause refused during a special draw; 1/2/3 keys with the two-card lock, missing third slot, duplicate fallback slot, lock restart on replacement and no restart otherwise, keys ignored after closing.
  - `tests/compare_arcade_boss_rewards.py` and `tests/boss_rewards_snapshot.gd` (+4 checks): `reroll_selected_card`, `reroll_unselected_card_during_reveal`, `score_sweep` (1206 scores through `apply_special`, compared exactly instead of within tolerance), `wish_token_persists`.
- Test quality note: the P4-01 tests exercise behavior and the differential compares real source calls. Still not covered: a treasure meteor kill that actually rolls tier 7 (only the roll function and a hand-placed chest are tested); a boss chest at a position the player cannot reach; anything about how the modal looks.
- Inaccuracies in the P4-01 handoff: none in the figures. Two omissions: the same-tick difference was described for special chests only, and the Godot-only closing condition of `apply_special` was mentioned only in a code comment.
- Files changed (uncommitted; the parent session commits): `scripts/core/run.gd`, `tests/boss_rewards_test.gd`, `tests/boss_rewards_snapshot.gd`, `tests/compare_arcade_boss_rewards.py`, `validation/20261012-p4-02-regression-summary.log` plus new `validation/quiet-*.log` files, `docs/ai/SOURCE_PARITY_MATRIX.md`, `TASKS.md`, `PROJECT_STATE.md`, `HANDOFF_LOG.md`, `CURRENT_TASK.json`. No change to `reference/arcade/`, `addons/funplay_mcp/`, `.funplay/` or `project.godot`.
- Matrix: four P4-01 rows promoted to `VERIFIED` with "Logic only" (boss chest, special cards, reroll, treasure 1% roll); the same-tick row stays `DIFFERS_FROM_ORIGINAL` with corrected wording. The cross-model combat gate (P3-03, Codex Astra High) still applies to all of them.
- Not verified: nothing was seen on screen. The special-chest modal, the reveal lock as experienced, the tier-7 chest sprite (still the tinted fallback until the editor imports `chest_special.png`) and a real right-click on a card button are unobserved; in particular whether a disabled button of a selected chest card still receives the right-click was concluded from engine knowledge, not observed. HV-04 stays pending.
- Notes for later tasks: P2-01 must not port the source behavior of opening a chest during the death sequence (it never finishes the run). The ordinary level-up reveal lock (1.35 s, restarted by a reroll) and the animation-speed scaling are presentation work (P6). P5-01 should keep the `apply_special` closing guard in mind if it grants special stages.
- Next task/model: P4-03 (boss codex and music selection) and P2-01 (death sequence parity), Claude Opus 5.5.
- Queue progress: 9 of 30 planned tasks done (30.0%).
- Git state: P4-02 changes are uncommitted on `main` on top of `7e36715`; nothing was committed, pushed, reset or deleted.

## 2026-10-12 KST — P4-03 — Claude Opus 5.5 (Claude Code, local)

- Objective: Boss codex descriptions and one music-selection path for boss and sector tracks.
- Agent/model/effort: Claude Code local session, model `claude-opus-5-5`; effort level not exposed, not asserted.
- Previous work inspected: the P4-02 subagent review (verdict accepted with one fix). Its `run.gd` fix and added tests were re-run by this session (`boss_rewards_test` 113/0, rewards differential 55/0) and committed as `4cab5d0`.
- Source used: `panels.py` `ENEMIES[13]`, `ENEMIES[14]`; `engine.py` phase conditions (0.5; 0.67 / 0.34); `main.py` music loading (`early/mid/late/boss` × 1, 2), `set_music`, and the selection lines in `on_update`.
- Completed:
  - `boss_flow.gd`: `PHASE_THRESHOLDS` is now the single table read by the phase logic, the HUD markers and the codex text; `codex_lines`/`codex_text` rebuild the source description with percentages taken from that table.
  - `run.gd`: discovered bosses show their description in the codex list; the boss health bar shows a marker per phase threshold.
  - `music_director.gd` (new): `key_for` (final boss → `boss2`, mid boss → `boss1`, else sector `early` < 90 s ≤ `mid` < 240 s ≤ `late` with variant `1 + int(elapsed/60) % 2`), `key_for_state` (result screen → `early1`), `request` (true only on a real change).
  - `run.gd`: one `Music` AudioStreamPlayer, created only outside headless, looped through `finished`, volume at the source defaults (master 0.7 × music 0.35); polled every frame.
  - `assets/audio/music-{early,mid,late,boss}{1,2}.wav` copied from the source (about 20 MB).
- Files changed: `scripts/combat/boss_flow.gd`, `scripts/core/run.gd`, new `scripts/core/music_director.gd`, new `tests/boss_codex_music_test.gd`, `tests/boss_codex_snapshot.gd`, `tests/compare_arcade_boss_codex.py`, eight music files, docs.
- Commands/MCP: `tests/Run-QuietTest.ps1` for all 29 suites; six differentials; Funplay `get_script_errors` (86 checked, 0 errors).
- Results: `boss_codex_music_test.gd` 60/0; `compare_arcade_boss_codex.py` 8/0 (codex strings equal, phase start percentages measured from the source simulation equal, music keys equal to the executed `main.py` lines for 17 times × 4 enemy sets); full regression 29 suites 1522/0/0 script errors; differentials 189/0. Logs: `validation/20261012-p4-03-regression-summary.log`, `validation/20261012-p4-03-compare-*.log`. The regression script was run twice by mistake, so two sets of `quiet-*.log` files exist for this run; the summary lists the second.
- Not done here / known gaps: no audio was played or heard; the music files have no `.import` yet, so a real run stays silent until the editor rescans (`ResourceLoader.exists` guard); mute, volume settings and mixing are P6-01; other meteors' codex descriptions (`ENEMIES` for non-boss kinds) are not in `source_catalog.json` and belong to P6-01; `music-boss.wav`, `music-early.wav` etc. (unnumbered) are not loaded by the source and were not copied; the existing `ambient.wav` loop still plays next to the music, which the source does not obviously do — to be judged at HV-05.
- Evidence scope: compile and automated logic only.
- Human items: HV-05 (music transitions and levels) pending; HV-04 pending.
- Next task/model: P2-01 (death sequence parity), Claude Opus 5.5, same session; then P4-04 as a fresh-Opus subagent reviewing P4-03 and P2-01.
- Queue progress: 9 of 30 planned tasks done (30.0%); P4-03 counts after P4-04.
- Git state: committed on `main` right after this entry.

## 2026-10-12 KST — P2-01 — Claude Opus 5.5 (Claude Code, local)

- Objective: Replace the instant result with the source death sequence.
- Agent/model/effort: Claude Code local session, model `claude-opus-5-5`; effort level not exposed, not asserted.
- Source functions ported: `engine.py` `start_death`, the dying branch of `Game.update`, every `dying` guard of `Game.tick` (run time, buff timers, player movement/invincibility/shield/burn/regen, firing, hostile-shot hit), `hurt`'s dying guard; `config.py` `DEATH_DURATION` (2.6); `main.py` ship visibility (first 0.35 s) and the fade / SIGNAL LOST overlay.
- Completed:
  - `run_state.gd`: `dying`, `death_timer`, `death_pos`, `start_death()`; `advance_frame` runs the death clock in real time and the world at 0.28× (≤ 0.25 s per frame) and calls `finish()` once; `tick` freezes the player-side clocks while dying; `finish()` clears `dying`.
  - `card_effects.gd`: buff timers frozen and hostile shots pass through the wreck while dying.
  - `run.gd`: death fade with "SIGNAL LOST" / "전투기 격추"; keys, clicks, pause, codex and probability refused while dying. `world.gd`: ship hidden after 0.35 s, death flash.
  - Music: unchanged during the sequence, `early1` on the result (P4-03 director).
- Deliberate differences from the source (recorded in PROJECT_STATE §4.11 and the matrix):
  - No chest or level-up draw can open while dying. In the source a draw opened there makes `update` return before the dying branch forever (P4-02 reproduced this for chests; the same applies to a level-up from an XP orb).
  - HP is held at 0 while dying; the source lets leech/regen-style heals raise it (the run ends anyway).
  - The dying rules apply immediately inside the fatal tick. The source passes `dying` as a parameter, so the remaining sub-steps of the fatal frame still run at normal speed with firing and movement; Godot stops them at once.
  - Not ported (presentation, P6-02): eight inset vignette boxes, camera drift toward `death_pos`.
- Existing tests changed (15 assertions in 7 suites plus 2 snapshots assumed `over` right after a lethal hit): `boss_integration_test.gd`, `boss_rewards_test.gd`, `combat_parity_test.gd`, `phase1_test.gd`, `phase2_end_to_end_test.gd`, `phase2_followup_test.gd`, `special_integration_test.gd`, `boss_integration_snapshot.gd`, `boss_rewards_snapshot.gd`. Each now asserts `dying` first and then settles through `advance_frame` (or `finish()`, as the Python side does). Two assertions changed meaning and need reviewer attention: `combat_parity_test.gd` now expects `kills == 1` for a contact-recoil kill in the fatal tick (the source continues the tick; confirmed by `compare_arcade_death.py` `fatal_contact_kill`), and `special_integration_test.gd` no longer claims that the fatal frame cannot spawn enemies (the source keeps spawning while dying) — it now checks "cannot fire or move". The failing list before these edits is in `validation/20261012-p2-01-first-regression-summary.log`.
- Files changed: `scripts/core/run_state.gd`, `scripts/core/run.gd`, `scripts/combat/card_effects.gd`, `scripts/combat/world.gd`; the nine test files above; new `tests/death_sequence_test.gd`, `tests/death_sequence_snapshot.gd`, `tests/compare_arcade_death.py`; docs.
- Commands/MCP: `tests/Run-QuietTest.ps1` for all 30 suites; seven differentials; Funplay `get_script_errors` (88 checked, 0 errors).
- Results: `death_sequence_test.gd` 48/0; `compare_arcade_death.py` 12/0 (timeline at 60 updates/s including the frame count to the result, slow-motion displacement at 60 and 30 updates/s and with long steps, no second death, shot through the wreck, frozen clocks, revive, boss-intro hold, give-up, fatal contact kill); full regression 30 suites 1578/0/0 script errors; differentials 201/0. Logs: `validation/20261012-p2-01-regression-summary.log`, `validation/20261012-p2-01-compare-*.log`.
- Evidence scope: compile and automated logic only. The overlay and the slow motion have never been seen.
- Open questions for the reviewer: whether pause should be possible while dying (the plan says no input during the terminal transition; the source key handler was not checked for this); whether holding HP at 0 hides anything the result screen should show.
- Human items: HV-01 (menu → play → death → result → restart → menu) now includes the death sequence; pending.
- Next task/model: P4-04 — fresh Claude Opus 5.5 review of P4-03 and P2-01 as a subagent; then P2-02 (card/buff/progression audit), Claude Opus 5.5.
- Queue progress: 9 of 30 planned tasks done (30.0%); P4-03 and P2-01 count after P4-04.
- Git state: committed on `main` right after this entry.

## 2026-10-12 KST — P4-04 — Claude Opus 5.5 (fresh review context, subagent)

- Objective: Independent task-level review of P4-03 (commit `8aaef15`, boss codex, bar markers, music selection) and P2-01 (commit `1f2f795`, death sequence). The reviewer did not write the code under review.
- Agent/model/effort: Claude Code subagent, model `claude-opus-5-5`, fresh context; effort level not asserted. Codex Sol Medium regression support was not used; the reviewer ran the regression itself.
- Verdict: **P4-03 accepted with one fix. P2-01 accepted, no code change.** Nothing handed back; no redesign needed.
- Inspected: `git diff 4cab5d0 8aaef15 -- scripts tests`, `git diff 8aaef15 1f2f795 -- scripts tests` (six gameplay files, six new test files, nine edited test files), both implementer handoffs, `MASTER_PLAN.md` sections 4, 5 and tasks P4-03, P2-01, P4-04, `TEST_PROTOCOL.md`.
- Source functions compared (read): `engine.py` `start_death`, `hurt`, `finish`, `heal`, `update`, the whole of `Game.tick` (every `dying` guard, spawning, boss spawn conditions, phase conditions, trails, enemy loop, contact and recoil, drones/orbit/periodic skills, hostile shots, kill loop, chests, buff pickups, gems, level-up); `config.py` `DEATH_DURATION`; `main.py` music loading, `set_music`, `confirm_give_up`, the play branch of `on_update`, the key handler (`ESC`, `H`, `Q`, pause state), ship visibility, the death overlay, the boss bar; `panels.py` `ENEMIES[13]`, `ENEMIES[14]` and the detail pane that draws them.
- Source behavior reproduced by running `engine.py` in a throwaway script (kept outside the project): (1) a chest touched while dying opens a draw and `update` then returns before the dying branch forever (2000 frames, never over); (2) the same for a level-up from an XP orb on the wreck and for a level-up inside the fatal tick; (3) frames to the result: 39 at 15/s, 78 at 30/s, 157 at 60/s, 313 at 120/s, 375 at 144/s, and one 5 s frame ends at once; (4) ordinary spawning continues while dying (two spawns in 120 frames); (5) a contact-recoil kill in the fatal tick is counted (`kills == 1`, `dying`, not `over`); recoil keeps hitting an enemy on the wreck; (6) the rest of a long fatal frame runs at normal speed with movement, fire and run time; (7) leech and a repair pickup raise HP while dying and the result keeps that HP; (8) drones keep firing; (9) invincibility, shield lock and burn are frozen, skill and fire clocks run at 0.28×; (10) `finish` during the sequence settles once and leaves `dying` set.
- Commands: `powershell -NoProfile -ExecutionPolicy Bypass -File tests/Run-QuietTest.ps1 -TestScript <suite>.gd -TimeoutSeconds 120` (300 for the soak) for every `tests/*_test.gd`; `python -I -B tests/compare_arcade_<name>.py` for combat, boss_attacks, boss_special, boss_integration, boss_rewards, boss_codex, death. A temporary probe suite was run through the same runner and deleted. Funplay MCP (official tools, read-only, after the fix): `get_project_info` (Godot 4.6.3, not playing), `get_script_errors` (88 checked, 0 errors), `get_console_logs` severity error (0 lines), `get_play_state` (not playing). No HTTP, no play mode, no window, no audio.
- Results (`validation/20261012-p4-04-regression-summary.log`, per-suite `quiet-*.log` names inside; differential output in `validation/20261012-p4-04-compare-*.log`):
  - Unmodified commit `1f2f795` (01:13–01:15): 30 suites **1578 / 0 / 0 script errors**, 7 differentials **201 / 0**. The implementer figures are confirmed.
  - After the fix and added tests (01:21–01:23): 30 suites **1590 / 0 / 0 script errors**, 7 differentials **206 / 0**. `boss_codex_music_test.gd` 62/0 (was 60), `death_sequence_test.gd` 58/0 (was 48), `compare_arcade_death.py` 17/0 (was 12).
  - The new marker check was run against the committed `run.gd` and failed as intended (`quiet-boss_codex_music_test-957c0d9b004e46e1aef26b282bef678c.log`, 62/2), then passed with the fix.
  - `HEAD` moved to `3810ded` during the review (docs-only plan revision by the parent session); gameplay code is `1f2f795` plus the uncommitted P4-04 diff.
- Defects:
  1. **Fixed (P4-03).** `scripts/core/run.gd` `_update_hud` (line 286 after the fix; line 282 in `8aaef15`): the boss bar was tinted with `boss_health.modulate`. `modulate` also applies to children, and the phase markers are children of the bar, so each marker was drawn in exactly the fill colour and could only be seen once HP had already dropped below it. Source `main.py` lines 1355/1358 draws the markers in a lighter tint than the fill. Fix: tint with `self_modulate` and give the markers the source tints (`BOSS_MARKER_COLORS`). Found by reading (engine semantics), confirmed by the colour check; not seen on screen.
  - No defect found in `run_state.gd`, `card_effects.gd`, `world.gd`, `boss_flow.gd` or `music_director.gd`.
- P2-01 review by topic (logic only):
  - Timing: 2.6 s of real time, world at 0.28×, at most 0.25 s of frame time per update in 1/60 s sub-steps, one `finished`, score settled once — equal to the source at 15/30/60/120/144 updates per second, with long frames, and through the real `_physics_process` loop of the run scene (157 physics frames).
  - Guard by guard against `Game.tick`: frozen in both — run time, buff timers, movement, invincibility, shield lock, burn, regen, shield regen, firing, hostile-shot hits. Continuing in both — spawning (ordinary, rush, treasure; boss entrances depend on the frozen run time), boss timeline and attacks, enemy movement, contact recoil, drones, orbit, storm, periodic skills, trails (the burn counter is set but never ticks), gems and XP, buff pickups, combo timer, kills and score. No unrecorded logic difference found. Presentation only: `world.gd` flashes fade in real time, not at 0.28×.
  - Deliberate differences: all three are real and completely implemented. The source defect behind "no draw while dying" was reproduced (items 1–2 above). Every entry point that can put cards on screen was checked (`_check_level`, `open_chest`, `_open_special_chest`, `_apply_card`, `apply_special`, `reroll_card`, `select_chest_card`, `confirm_chest_card`, `choose_card`); none can run or succeed while dying, and a draw cannot already be open when death starts because `tick` does not run with cards open or while paused. HP is reset to 0 at the end of every dying tick, so leech, creation, treasure and repair heals cannot show; the source result screen shows the healed total, not final HP, so nothing is hidden. Inside the fatal tick the ship stops moving and firing at once.
  - Not stated in the P2-01 handoff: after the fatal sub-step the rest of that frame still advances the world at normal speed (as the source does) with the ship and run clock frozen; only later frames use 0.28×. Irrelevant at 60 updates per second (one sub-step per frame).
  - Revive, give-up, `finish()` during the sequence, restart, boss and player in the same tick (one record, one result), boss intro holding the death clock, pause holding the clock: all correct and covered.
  - Input lock: `_unhandled_input`, `_show_pause` (also reached by the HUD pause button), `_show_probability`, `_show_codex`, card keys and click-to-move are all refused. No stuck state found: a modal or `paused` cannot be active when death starts, and nothing can set them afterwards. **Answer to the implementer's open question:** the source does allow ESC (pause/settings), H (guide) and give-up from the pause menu during the death sequence, and pausing holds the death clock. Godot refuses them because `MASTER_PLAN.md` P2-01 demands "no input during terminal transition". Left as it is and recorded as a deliberate difference in the matrix.
- Judgement of the existing tests edited by P2-01: all legitimate; none hides a regression.
  - `combat_parity_test.gd` (`kills == 1` for a contact-recoil kill in the fatal tick): **confirmed.** The source continues the tick after `start_death`, the recoil kills the enemy and the kill loop counts it (reproduced; also `fatal_contact_kill` in the differential). The old `kills == 0` described the earlier instant-result port.
  - `special_integration_test.gd` (no longer "fatal frame cannot spawn"): **confirmed.** The source spawns before the enemy loop in every tick and keeps spawning while dying (reproduced). The replacement "cannot fire" was weak — that fixture has no target on screen — so a fatal burn tick with a live target was added to `death_sequence_test.gd`.
  - `boss_integration_test.gd`, `boss_rewards_test.gd`, `phase1_test.gd`, `phase2_end_to_end_test.gd`, `phase2_followup_test.gd`: each now asserts `dying`, then settles through `advance_frame` and keeps the original final assertion. `boss_integration_snapshot.gd` and `boss_rewards_snapshot.gd` mirror what their Python sides already did (`finish` when dying; `dying or over`).
- P4-03 review by topic (logic only): codex strings equal `ENEMIES[13]`/`[14]`; percentages come from `PHASE_THRESHOLDS`, the table `BossFlow.step` reads; thresholds unchanged (0.5; 0.67, 0.34) and measured equal to the source simulation. Music keys equal the executed `main.py` lines; priority boss2 > boss1 > sector; boundaries 90 s and 240 s; variant `1 + int(elapsed/60) % 2`; `early1` on the result and on give-up; unchanged during pause and during the death sequence (as in the source, which keeps selecting while dying); one player, `request` only on a real change, nothing created in headless, a missing import leaves the run silent without errors. Audio lifecycle by reading: `stop()` does not emit `finished`, so the loop hook cannot restart a replaced track; `_release_audio` on `_exit_tree` covers scene reload and menu return; no leaked or duplicated music player.
- Differences from the source that remain, not fixed here (presentation track, HV-05/P6-08): (a) the source plays `early1` in the menu and carries it into the run without a restart; Godot has no menu music and restarts the track on each new run because the player belongs to the run scene — moving it to the `App` autoload is a small redesign outside this task; the P4-03 handoff did not list this although the plan names "menu/restart"; (b) the older `ambient.wav` loop, which the source never plays, still runs under the music (the P4-03 handoff did note it).
- Tests added (behavioral):
  - `tests/boss_codex_music_test.gd` (+2): phase markers must differ in drawn colour from the bar fill, for both bosses (the fixed defect).
  - `tests/death_sequence_test.gd` (+10): fatal burn tick with a live target neither fires nor moves; death inside a long frame; buff pickups and XP collected by the wreck without healing; a phase charge picked up while dying is not spent; a level-up earned on the wreck never opens a draw and the run ends in 157 frames; spawning continues; no card API can open or change a draw; the real scene loop reaches the result in about 2.6 s of physics frames despite pause-button and ESC attempts and ends on the result screen with `early1`.
  - `tests/compare_arcade_death.py` and `tests/death_sequence_snapshot.gd` (+5): `spawn_while_dying`, `recoil_while_dying`, `drones_while_dying`, `player_clocks`, `pickup_while_dying`, each compared with the source.
- Still not covered: a death while a boss entrance is pending behind a full enemy list; the non-headless audio path; anything about how the overlay, the slow motion, the markers or the codex list look.
- Inaccuracies or omissions in the implementer handoffs: figures are accurate. Omissions: P4-03 did not mention the missing menu music; P2-01 did not say that the rest of the fatal frame keeps normal world speed, and listed the input lock as an open question rather than as a difference from the source. The comment in `music_director.gd` `key_for_state` ("and in the menu") describes the source, not Godot.
- Files changed (uncommitted; the parent session commits): `scripts/core/run.gd`, `tests/boss_codex_music_test.gd`, `tests/death_sequence_test.gd`, `tests/death_sequence_snapshot.gd`, `tests/compare_arcade_death.py`, `validation/20261012-p4-04-regression-summary.log`, `validation/20261012-p4-04-compare-*.log` plus new `validation/quiet-*.log` files, `docs/ai/SOURCE_PARITY_MATRIX.md`, `TASKS.md`, `PROJECT_STATE.md`, `HANDOFF_LOG.md`, `CURRENT_TASK.json`. No change to `reference/arcade/`, `addons/funplay_mcp/`, `.funplay/` or `project.godot`.
- Matrix: death sequence, boss codex descriptions and music selection promoted to `VERIFIED` ("Logic only" / "Selection logic only", scope stated in each row); the bar-marker row stays `IMPLEMENTED_NOT_VERIFIED` (fixed by reading, never seen); the difference row now also lists the fatal tick and the input lock. The cross-model combat gate (P3-03, Codex Astra High) still applies to all of them.
- Not verified: nothing was seen or heard. The death overlay, the slow motion, the hidden ship, the bar markers, the codex list and every music transition are unobserved; the `AudioStreamPlayer` path never ran. HV-01, HV-04 and HV-05 stay pending.
- Next task/model: P2-02 (card/buff/progression audit), Claude Opus 5.5.
- Queue progress: 12 of 30 planned tasks done (40.0%) — P4-03, P2-01 and P4-04 added to the previous 9. Plan revision 1.1 (commit `3810ded`, made during this review) adds one task, which makes it 12 of 31 (38.7%).
- Git state: P4-04 changes are uncommitted on `main` on top of `3810ded`; nothing was committed, pushed, reset or deleted by the reviewer.

## 2026-10-12 KST — P2-02 — Claude Opus 5.5 (Claude Code, local)

- Objective: Audit the logic of all 126 normal cards, the 9 power-up buffs and the progression rules against the source. Functional-first (MASTER_PLAN 1A): logic only, presentation gaps recorded and not fixed. No gameplay change.
- Agent/model/effort: Claude Code local session, model `claude-opus-5-5`; effort level not exposed, not asserted.
- Previous work inspected: the P4-04 subagent review (P4-03 accepted with one fix, P2-01 accepted). Its fix and added tests were re-run by this session (`boss_codex_music_test` 62/0, `death_sequence_test` 58/0, death differential 17/0) and committed as `cfe7b88` together with the plan 1.1 task-board sync.
- Method: read every source use of a card stat next to the Godot code, then built a differential harness (`tests/compare_arcade_cards.py`, `tests/card_audit_snapshot.gd`) that runs the unmodified source and Godot on the same fixtures.
- Result: 340 comparisons, 322 equal, 18 different. All 126 cards are equal at apply time (stats, HP, shield, stage count, luck multiplier, taken up to their cap). Firing, skills and player stats are equal in every case. The 18 differences reduce to seven findings and five notes; full report with per-effect and per-card tables: `docs/ai/P2-02_CARD_AUDIT.md`. Log: `validation/20261012-p2-02-card-audit.log`.
- Findings handed to P2-03: F1 (medium) `total_damage` accounting (overkill, burn ticks, execute); F2 (low) execute stopped by a second ally shield; F3 (low) chest reveal wait not capped per frame; F4 (medium) level-up draws can be picked without the source reveal lock, luck-roulette manual reveal missing; F5 (low) treasure meteor delayed instead of skipped when the enemy cap is full; F6 (low) homing target of drone shots; F7 (low) player shots live further off screen.
- Not findings (recorded as notes N1-N5): last burn tick clamp, pickup collected one tick earlier, shrapnel mirror at an unreachable rank, orb merge grid anchor, random chances compared by reading.
- Files changed: new `docs/ai/P2-02_CARD_AUDIT.md`, `tests/compare_arcade_cards.py`, `tests/card_audit_snapshot.gd`, `validation/20261012-p2-02-card-audit.log`; docs `PROJECT_STATE.md`, `TASKS.md`, `SOURCE_PARITY_MATRIX.md`, `HANDOFF_LOG.md`, `CURRENT_TASK.json`. No gameplay script changed.
- Commands: `python -I -B tests/compare_arcade_cards.py --report` (runs `card_audit_snapshot.gd` through `Run-QuietTest.ps1`). The full regression was not repeated: no gameplay code changed since the P4-04 run (30 suites 1590/0, 7 differentials 206/0).
- Harness caveat: `compare_arcade_cards.py` exits 0 and prints `failures=18` while the findings are open, so a regression summary that lists every `compare_arcade_*.py` will show that line. P2-03 must make it strict (exit 1 on any difference that is not a recorded note).
- Evidence scope: automated logic and reading. Nothing on screen. Random chances (crit, buff drop) by reading only.
- Not verified: boss-specific card interactions beyond the boss damage bonus; cards in combination with each other beyond the listed pairs; anything visual or audible.
- Human items: none new; HV-02 pending.
- Next task/model: P2-03 (fix F1-F7), Claude Opus 5.5, same session; then P2-04 as a fresh-Opus subagent.
- Queue progress: 13 of 31 planned tasks done (41.9%).
- Git state: committed on `main` right after this entry.

## 2026-10-12 KST — P2-03 — Claude Opus 5.5 (Claude Code, local)

- Objective: Fix the seven logic findings of the P2-02 audit. Functional-first: plain UI only for the pick lock, no presentation work.
- Agent/model/effort: Claude Code local session, model `claude-opus-5-5`; effort level not exposed, not asserted.
- Source references: `engine.py` `skill_damage` 552-565, burn tick 867-868, bullet hit 1238-1258, bullet removal 1283, treasure schedule 825-827, `shot` 663-671, `update` 698-705; `encounters.py` `damage_enemy` 77-98, `break_boss_core`; `main.py` `card_reveal_age`, `cards_ready`, `card_action` 787-814 and the reroll branch at 711.
- Completed:
  - F1 `card_effects.gd` `damage`: the damage statistic takes the full hit (overkill included); burn ticks and executes are not counted; `boss_special.gd` `hit_core` counts the full shot.
  - F2 execute sets `hp = 0` directly, so an ally shield no longer stops it.
  - F3 `run_state.gd` `advance_frame`: at most 0.25 s of a frame counts toward the chest reveal.
  - F4 `run.gd`: level-up cards are locked until 0.3 + 0.55·(n−1) + 1.35 s after the draw appears; luck-roulette cards are face down (`???`) until clicked or selected by key and can be picked 1.35 s after the last reveal; a reroll or a new draw restarts the clock; chest draws keep their select/confirm flow. Hint text and disabled buttons only.
  - F5 treasure meteor: the schedule advances even when the enemy list is full; nothing happens during a boss fight.
  - F6 drone rounds use the player's aim target as homing target.
  - F7 player shots are removed at the source bounds.
  - `tests/compare_arcade_cards.py` is strict (exit 1 on any difference outside `KNOWN_NOTES` N1-N3, and also when a note stops differing) and gained 15 keys for F2, F5, F6, F7.
- Existing tests changed: `boss_rewards_test.gd` and `phase1_test.gd` set `run.card_age` past the lock before a level-up pick (3 places); `boss_special_test.gd` "drone prioritizes core" now checks the firing direction and a new assertion checks the homing target (the old one asserted the pre-fix behavior). The two `compare_arcade_cards` treasure fixtures first compared a state in which no treasure can spawn; they were corrected before the fix was accepted.
- Files changed: `scripts/combat/card_effects.gd`, `scripts/combat/boss_special.gd`, `scripts/core/run_state.gd`, `scripts/core/run.gd`; `tests/compare_arcade_cards.py`, `tests/card_audit_snapshot.gd`, new `tests/card_logic_fixes_test.gd`, `tests/boss_rewards_test.gd`, `tests/phase1_test.gd`, `tests/boss_special_test.gd`; docs including a resolution table in `P2-02_CARD_AUDIT.md`.
- Commands/MCP: `tests/Run-QuietTest.ps1` for all 31 suites; eight differentials; Funplay `get_script_errors` (90 checked, 0 errors).
- Results: `card_logic_fixes_test.gd` 54/0; `compare_arcade_cards.py` 355/0 with notes=3; full regression 31 suites 1645/0/0 script errors; differentials 561/0. Logs: `validation/20261012-p2-03-regression-summary.log`, `validation/20261012-p2-03-compare-*.log`; the run before the test adaptations is `validation/20261012-p2-03-first-regression-summary.log`.
- Not proven by a failing-first run: the new harness keys for F2, F5, F6 and F7 were written after the fixes (they were "by reading" findings). F1 and F3 keys did fail before the fixes (audit log). The reviewer should confirm F2/F5/F6/F7 by reverting each fix.
- Known limits: F2 is reachable only with two or more ally shields, which the source never grants in play. F4's wait is unscaled; the source divides it by the `animation` setting (P6-08). No reveal animation, no card flip. The lock is presentation-side state in `run.gd`; `RunState.choose_card` (used by bots and tests) is not gated, as in the source where the gate lives in `main.py`.
- Evidence scope: compile and automated logic. Nothing on screen; the 2.75 s wait has not been felt by a person.
- Human items: HV-02 should include whether the level-up wait and the luck-roulette reveal are understandable in the plain UI.
- Next task/model: P2-04 — fresh Claude Opus 5.5 acceptance as a subagent; then P5-01 (local event meta), Claude Opus 5.5.
- Queue progress: 13 of 31 planned tasks done (41.9%); P2-03 counts after P2-04.
- Git state: committed on `main` right after this entry.

## 2026-10-12 KST — P2-04 — Claude Opus 5.5 (fresh review context, subagent)

- Objective: independent task-level acceptance of P2-02 (card/buff/progression audit, commit `fa22476`) and P2-03 (fixes F1-F7, commit `1b63dde`). Functional-first: logic only. The reviewer did not write either.
- Agent/model/effort: Claude Code subagent, model `claude-opus-5-5`; effort level not exposed, not asserted. Regression support by Codex Sol was not used; the reviewer ran everything itself.
- Verdict: **audit accepted with repairs to its harness; fixes accepted with one additional fix.** Nothing is handed back.
- Inspected: `git diff fa22476 1b63dde -- scripts tests`; `card_effects.gd`, `run_state.gd`, `progression_flow.gd`, `card_rules.gd`, `run.gd` (modal code), `boss_special.gd` `hit_core`, `special_enemies.gd` `intercept_prism`/`death_explosion`; both harness files; `card_logic_fixes_test.gd`; the three edited suites; `P2-02_CARD_AUDIT.md`; the P2-02 and P2-03 handoffs.
- Source functions compared (read; the starred ones also executed through the harness): `engine.py` `apply`*, `damage`*, `skill_damage`*, `meteor_strike`*, `hurt`*, `finish`, `shot`*, `update`*, `update_gem_merges`*, `tick` (buff timers, movement, firing*, treasure schedule* 825-827, burn tick* 867-868, treasure lifetime/escape 891-897, storm/orbit* 1136-1139, contact recoil 1144-1147, drones* 1148-1156, freeze* and periodic skills* 1157-1185, bullet steering* 1195-1210, bullet hit block* 1214-1283, shot removal* 1284, gravity* 1301-1317, kill loop* 1319-1353, chests, pickups*, gems*, level-up* 1391-1407), `buff_drop_chance`, `drop_buff`, `collect_buff`*, `chest_tier_roll`, `chest_tier_probabilities`*, `open_chest`*, `reroll_card`, `confirm_chest_card`*; `encounters.py` `damage_enemy`*, `break_boss_core`; `prism.py` `intercept`; `upgrades.py` `available_cards`, `rarity_distribution`, `tier_probabilities`*, `choices`; `main.py` card key reset 486-490, key handler 613-615, mouse handler 708-720, `card_reveal_age`, `cards_ready`, `card_action` 787-814.
- Commands: `tests/Run-QuietTest.ps1` for every `tests/*_test.gd`; `python -I -B tests/compare_arcade_<name>.py` for all eight; Funplay MCP `get_project_info`, `get_script_errors` (90 checked, 0 errors, twice), `get_play_state` (not playing). No window, no audio, no play mode.
- Counts before any change (unmodified `1b63dde`): 31 suites 1645/0, 8 differentials 561/0 — the implementer figures are confirmed. Log: `validation/20261012-p2-04-baseline-regression-summary.log`.
- Counts after the review changes: 31 suites **1654/0**, 0 script errors; 8 differentials **574/0** (`compare_arcade_cards.py` 368/0, notes=3). Log: `validation/20261012-p2-04-regression-summary.log` (one line per suite with its quiet log name).
- Revert-proofs (each fix reverted alone in the working tree, then restored; `git diff 1b63dde -- scripts` afterwards showed nothing until R1 was added):
  - F2 (`enemy.hp = 0.0` replaced by `damage(...)`): harness `execute_through_2_shields`, `execute_through_3_shields` fail; suite "execute kills through a remaining ally shield" fails. `execute_through_1_shields` cannot fail (one shield never differed).
  - F5 (old condition with `has_spawn_slot()` restored): harness `treasure_with_20_enemies` fails; two suite checks fail.
  - F6 (drone's own target as homing id): harness `drone_homing_target_is_player_target` fails; two suite checks fail. `drone_without_homing_has_no_target` guards `fire_bullet`, not F6.
  - F7 (old `Rect2(-100,-100,1480,920)`): the four `shot_bounds_*_out` keys fail; five suite checks fail.
- Fix judgement (by reading against the source lines; F1/F3 keys failed before P2-03 per the audit log, not re-run):
  - F1 correct and complete. Every writer of `total_damage` was checked: bullet and skill hits add the full amount with the 1.08 burn bonus; an ally shield adds the absorbed amount; burn ticks, executes, contact recoil and satellite hits add nothing unless a shield absorbs them; `hit_core` adds the full shot and the core break adds `min(boss.hp, 10% max)`; prism edges add `min(edge.hp, damage)`; a boss shielded by a core adds 0; judgment, cataclysm, the `explosion` buff, kind-12 and creation explosions go through `damage()` like `skill_damage`.
  - F2, F3, F6, F7 correct. F7: both sides test the bounds after the collision at the new position, so the swept collision adds no reach beyond one step; drone lifetime and fragments are unaffected.
  - F5 correct for a full list, a boss fight (schedule untouched) and after the final boss. `spawning` is a Godot test switch with no source counterpart.
  - F4 correct: lock time `0.3 + 0.55 (n-1) + 1.35`, roulette reveal by click or key and 1.35 s after the last reveal, reroll and new draw restart the clock, a queued level-up gets its own clock, chest draws are not gated, right-click works during the lock as in the source. No stuck state found: the review added checks for a two-card roulette (the 3 key does nothing, the draw resolves) and for rerolling a face-down roulette card (all cards face down again, draw resolves).
- New findings (`docs/ai/P2-02_CARD_AUDIT.md` section 10):
  - R1, logic, fixed: `run_state.gd` `tick` kill loop applied the kind-12 kill explosion before the leech heal; the source heals first (`engine.py` 1333, then 1352). Harness key `leech_heals_before_kill_explosion` failed before the fix (Arcade `[3.0, False, 1]`, Godot `[0.0, True, 1]`); two suite checks added.
  - R2, audit defect, repaired: `impact_pierce_0/1/2` compared `[0, 0]` on both sides for every rank (fixtures rescaled to 1250 HP by the first tick). The audit's "pierce 7/7 match" had no pass-through evidence. Now meaningful, plus `impact_pierce_3`.
  - R3, audit weakness, repaired: crit was excluded from the apply comparison, so the six crit cards compared no crit value. Every apply row now reports it.
  - R4, audit weakness, repaired: `close()` `abs_tol` 2e-3 tightened to 1e-6; no result changed.
  - R5, coverage added, equal: fragments re-hitting their origin meteor, homing caps 30/45/60 with a steep target, drone rounds inheriting procs and the pierce buff, gravity orb count and cap.
  - R6, R7, notes without a fix: shrapnel at the 180-shot cap; mirrored rotation direction of orbit, drones, gravity orbs and shot fan.
  - Also checked and equal by reading: stat caps at reachable maxima (rate 4x, speed 2.2x, 7 shots, 7 drones, crit 0.8, slow floor 0.3, execute 0.3, homing 60, cascade 4, shrapnel 8, gravity 4, freeze rank 3; orbit uncapped on both sides), buff pickup limit 8, treasure lifetime 7-9 s and escape rule, survival score `int(elapsed) * 10` (the source never calls `finish(True)`), `luck` buff (+3% drop only) versus `luck` stat (draw weights), XP during a modal (no tick runs). Level-up in the same tick as a chest pickup is the recorded deliberate difference of P4-01/P4-02.
- Notes N1-N5: agreed, none needs a fix under the functional-first rule.
- Edited existing tests, judged: `boss_rewards_test.gd` and `phase1_test.gd` only move `card_age` past the new lock before a pick — legitimate. `boss_special_test.gd` replaced an assertion of the pre-F6 behavior with a direction check plus a homing-target check — legitimate, nothing hidden. Changed by this review: `special_integration_test.gd` fixture `leech = 20` -> `3` (R8 in the report); its assertion relied on the non-source order and an unreachable stat.
- Inaccuracies found in the reviewed documents: audit section 6 "pierce 7/7" (three keys vacuous) and "gravity 4/4" (identical for every rank); source line numbers one low for the execute (1258-1259) and the shot removal (1284); the tolerance was not mentioned as a limit. The P2-03 handoff statements checked (one ally shield at most in play, `encounters.py` 159; F1/F3 failing first) hold.
- P2-04 gate: **met.** No unresolved core blocker. All 126 normal cards and 9 buffs are accounted for. Scope: executed against the unmodified source — apply of all 126 cards, behaviour of 40 of the 48 effects, the 9 buffs, progression rules; by reading only — crit chance, buff drop chance, the luck buff's +3%, the draw sampler, revive (covered by other differentials); apply only — `hp`, `heart`, `nebula`, `aegis`, `ruler`; untested — anything on screen, real random streams, cards against each special enemy kind (P3-01), boss interactions beyond the damage bonus, core hits and execute immunity.
- Files changed by the review (uncommitted, for the parent session): `scripts/core/run_state.gd` (R1, 3 lines); `tests/compare_arcade_cards.py`, `tests/card_audit_snapshot.gd`, `tests/card_logic_fixes_test.gd`, `tests/special_integration_test.gd`; docs `P2-02_CARD_AUDIT.md` (section 10), `SOURCE_PARITY_MATRIX.md` (three rows promoted to VERIFIED, logic only), `TASKS.md`, `PROJECT_STATE.md`, `HANDOFF_LOG.md`, `CURRENT_TASK.json`; new logs under `validation/`.
- Not verified: nothing was seen on screen or heard; the 2.75 s wait and the face-down roulette have not been judged by a person. HV-01 and HV-02 stay pending. The cross-model combat gate P3-03 (Codex Astra) still applies to every promoted row. The P2-02 run of 340/322/18 was not re-run at its own commit.
- Observed, not touched: `scripts/core/run.gd790989595.tmp` (ignored by `.gitignore`, already listed in PROJECT_STATE section 4 item 5).
- Next task/model: P5-01 — local event data and participant flow, Claude Opus 5.5.
- Queue progress: 15 of 31 planned tasks done (48.4%).
- Git state: no commit, push, reset or stash by the reviewer; all changes are in the working tree.

## 2026-10-12 KST — P5-01 — Claude Opus 5.5 (Claude Code, local)

- Objective: Local event meta — run statistics, badges, local save, result report, participant entry, local ranking and admin flow. Functional-first: plain lists, buttons and text fields only. Shared leaderboard (P5-03) is out of scope and deferred by the user.
- Agent/model/effort: Claude Code local session, model `claude-opus-5-5`; effort level not exposed, not asserted.
- Previous work inspected: the P2-04 subagent review (audit accepted with harness repairs, fixes F1-F7 accepted, one more logic fix R1). Its changes were re-run by this session (`card_logic_fixes_test` 63/0, `special_integration_test` 70/0, cards differential 368/0) and committed as `e5538ec`.
- Source functions ported: `badges.py` (all); `storage.py` `Scores.load`/`save`; `shared_scores.py` `admin_update` (local half); `engine.py` `heal` and the counters of `hurt`, the kill loop, orb collection, `apply`, `apply_special`; `main.py` `prepare_result`, `result_action`, `save`, `stat_time`, `result_stat_groups`, `ranking_rows`, `row_metric`, `row_badges`, `row_has_special`, the `ranking` key handling and `submit_admin_pin`.
- Completed in three committed checkpoints:
  - A (`6e316bf`): run counters in `run_state.gd` through a `heal()` helper and the hurt/kill/level paths; `scripts/meta/badges.gd`.
  - B (`de2312c`): `scripts/meta/score_store.gd`.
  - C (this commit): `scripts/meta/report.gd`, `scripts/meta/result_flow.gd`, the result report and record entry in `run.gd`, `scripts/ui/ranking.gd`, ranking button and R key in `main_menu.gd`, `App.score_store_path`.
- Flow: run ends → report (badge lines / four statistic groups, TAB or arrows) → ENTER → five-digit ID → ENTER → name (max 12) → ENTER saves under `user://scores.json` and shows the rank → ENTER → main menu. Main menu → ranking (four sort tabs with keys 1-4, record detail, Shift+E → PIN → rename / delete).
- Files changed: the scripts above, `scripts/core/app.gd`, `scripts/combat/card_effects.gd` (two heal call sites); new tests `tests/compare_arcade_meta.py`, `tests/event_meta_snapshot.gd`, `tests/compare_arcade_store.py`, `tests/score_store_snapshot.gd`, `tests/score_store_test.gd`, `tests/event_flow_test.gd`; `tests/phase1_test.gd` (finds the report buttons by text instead of by position); docs.
- Commands/MCP: `tests/Run-QuietTest.ps1` for all 33 suites; ten differentials; Funplay `get_script_errors` (99 checked, 0 errors).
- Results: `compare_arcade_meta.py` 91/0 (counters; tiers at every threshold boundary; formatting; red orders; the saved record built by executing the `main.py` save lines; statistic groups, ranking order and the `result_action` trace obtained by calling the `MeteorWindow` methods on stand-in objects — `main.py` is imported, no window is created); `compare_arcade_store.py` 23/0 (17 damaged or unusual files, saves, corrupt-file backup, and each side loading the other's file); `score_store_test.gd` 40/0; `event_flow_test.gd` 53/0; full regression 33 suites 1747/0; differentials 688/0. Logs: `validation/20261012-p5-01-regression-summary.log`, `validation/20261012-p5-01-compare-*.log`; checkpoint A run: `validation/20261012-p5-01a-regression-summary.log`.
- Data safety: tests use synthetic participants and fresh folders under the OS temp directory, removed at the end; both storage suites assert that the project's real `user://scores.json` is unchanged (it does not exist). The Arcade save was never opened.
- Differences and decisions (also PROJECT_STATE §4.15):
  - Name entry uses the engine `LineEdit` instead of the source's own IME code; behavior under a real Korean IME is unobserved.
  - Two buttons not in the source let a tester leave the report without a record.
  - The admin PIN is the source value, hard-coded.
  - `score_store.gd` adopts a finished temp file when the real file is missing (interrupted replace); the source has no such recovery because `os.replace` is atomic.
  - One-decimal times use Python's rounding of exact halves (`Badges.fixed1`), found by the differential.
  - Not ported: badge artwork, colors, medals, tooltips, mouse-wheel paging, the ranking's badge-requirement popup (presentation); shared leaderboard, outbox and server refresh (P5-03).
- Not proven by a failing-first run: most new checks were written with the code. The reviewer at P5-02 should mutate thresholds, sort keys and the duplicate-id guard to confirm the checks bite.
- Evidence scope: compile and automated logic. Nothing on screen; no person has typed into the fields.
- Human items: HV-06 (Korean IME, two consecutive participants) pending.
- Next task/model: P3-01 (enemy logic audit), Claude Opus 5.5, same session; P5-02 (Astra High) judges P5-01 after P3-03.
- Queue progress: 15 of 31 planned tasks done (48.4%); P5-01 counts after P5-02.
- Git state: committed on `main` right after this entry.

## 2026-10-12 KST — P3-01 — Claude Opus 5.5 (Claude Code, local)

- Objective: Audit the logic of every source meteor kind against the source. Functional-first: logic only, presentation gaps listed and not fixed. No gameplay change.
- Agent/model/effort: Claude Code local session, model `claude-opus-5-5`; effort level not exposed, not asserted.
- Method: read the source spawn function, the per-enemy part of `Game.tick`, `encounters.support`, hazard updates, `rush.py`, `prism.py` next to the Godot handlers; built `tests/compare_arcade_enemies.py` and `tests/enemy_audit_snapshot.gd`. Each of the 25 non-boss kinds runs 8 s at 60 steps per second beside a standing, hittable player in four situations (far, near, slow card, freeze field), sampled every half second, plus per-tick hit timing, spawn frequencies (30 000 rolls at 8 times), spawn stats at 6 times, deaths, support kinds, off-screen removal, shot bounds and the echo wall bounce.
- Result: 214 comparisons, 187 equal, 27 different. Report with per-kind table: `docs/ai/P3-01_ENEMY_AUDIT.md`. Log: `validation/20261012-p3-01-enemy-audit.log`.
- Findings for P3-02: E1 (medium) temporal meteor stops dead during its teleport warning instead of gliding to a halt; E5 (medium) meteors far outside the screen are never removed; E2 (low) satellites, prism hexagons and the temporal teleport offset turn the mirrored way; E4 (low) hostile shot bounds mirrored vertically.
- Decision item E3: sniper shots always hit a standing player (swept collision, a recorded extension); in the source most shots jump over the player. Left for the user.
- Note N1: invincibility after a hazard hit lasts one step longer (order of the countdown).
- Comparison limits (also in the report): loose position tolerance once a meteor sits on the player (ill-conditioned re-aiming), attack timer ignored for kinds that never read it, temporal volley and hatch children excluded, rush compared for its first cycle only, spawn rolls compared as frequencies. The player never moves in these runs.
- Files changed: new `docs/ai/P3-01_ENEMY_AUDIT.md`, `tests/compare_arcade_enemies.py`, `tests/enemy_audit_snapshot.gd`, `validation/20261012-p3-01-enemy-audit.log`; docs `PROJECT_STATE.md`, `TASKS.md`, `SOURCE_PARITY_MATRIX.md`, `HANDOFF_LOG.md`, `CURRENT_TASK.json`. No gameplay script changed.
- Commands: `python -I -B tests/compare_arcade_enemies.py --report`. The full regression was not repeated: no gameplay code changed since the P5-01 run (33 suites 1747/0, 10 differentials 688/0).
- Evidence scope: automated logic and reading. Nothing on screen. Bosses 13/14 were not re-audited (P4 differentials).
- Human items: HV-03 pending (readability with several special meteors).
- Next task/model: P3-02 (fix E1, E2, E4, E5), Claude Opus 5.5, same session; then P3-03, Codex Astra High, started by the user.
- Queue progress: 16 of 31 planned tasks done (51.6%).
- Git state: committed on `main` right after this entry.

## 2026-10-12 KST — P3-02 — Claude Opus 5.5 (Claude Code, local)

- Objective: fix the P3-01 findings E1, E2, E4, E5 and note N1; keep the temporal extension; make the enemy differential strict. Functional-first: logic only.
- Agent/model/effort: Claude Code local session, model `claude-opus-5-5`; effort level not exposed, not asserted.
- Changes: `special_enemies.gd` (temporal glide, mirrored teleport offset and clamp, mirrored prism and satellite angles), `card_effects.gd` (hostile bounds), `run_state.gd` (off-screen removal without credit; invincibility countdown after `step_mines`; a boss entrance in the same tick keeps the 2.5 s grace, as the source spawns the boss after the countdown), `world.gd` (prism body angle).
- Tests: new `tests/enemy_logic_fixes_test.gd` (65/0); `compare_arcade_enemies.py` strict, 214/0 with 5 recorded E3 notes; `tests/temporal_enemy_test.gd` two assertions adapted because they encoded the pre-fix stop and unmirrored aim.
- Regression: 34 suites 1812/0, 11 differentials 902/0 (`validation/20261012-p3-02-regression-summary.log`). Compile: Funplay `get_script_errors`, 101 files, 0 errors.
- Temporal cap policy (deliberate, tested): summon reservations count against the 20-meteor cap; a hit with the cap full reserves nothing; none during a boss fight.
- Not done / open: E3 (sniper swept collision always hits a standing player) left for the user. Nothing was seen on screen. Bosses were not re-audited.
- For the P3-03 verifier: check the tick order around the invincibility countdown (`run_state.gd` tick, after `step_mines`) against `engine.py` update_hazards, player section, boss spawn, and the E5 exemption list.
- Next task/model: P3-03 combat gate, Codex Astra High, started by the user. Then P5-02 (Astra), P6-01 (Opus).
- Queue progress: 16 of 31 done (51.6%); P3-02 counts after P3-03.
- Git state: committed on `main` right after this entry.

## 2026-10-12 KST — P3-03 — Codex — automated pass, policy blocked

- Objective: independent accumulated combat integration review (P2-04, P4-04, P3-02, plus regression of P5-01 counters), functional logic only.
- Model/effort: assigned Codex Astra High; user confirmed proceeding after the model prompt. No independent active-effort field is exposed by the inspection tools.
- Completed: inspected preceding handoffs, actual diffs since `3aee103`, preserved Arcade flow and existing harnesses. Found/fixed G1: `RunState.tick` checked shockwaves before player movement and comet trails; now follows the source order. New moving-player differential failed 12/18 before the fix, passes 18/0. Added 30 boundary checks for protected temporal contacts, 15/60/120 frame pause/cards/resume, death and both boss entrances.
- Files: gameplay `scripts/core/run_state.gd` only; new `tests/combat_gate_snapshot.gd`, `tests/compare_arcade_combat_gate.py`, `tests/combat_gate_test.gd`; review `docs/ai/P3-03_COMBAT_REVIEW.md`; updated PROJECT_STATE, TASKS, SOURCE_PARITY_MATRIX, TEST_PROTOCOL, HANDOFF_LOG, CURRENT_TASK; new validation logs. Existing untracked UID files preserved.
- Tests: all 35 Godot suites **1842/0**, 12 Python comparators **920/0 unexpected differences** (3 card notes and 5 enemy E3 exceptions are not exact equalities). Summary `validation/20261012-p3-03-regression-summary.log` contains raw final outputs, commands, log paths and changed-file Git blob identities. Counts exclude retries, snapshots and compile files.
- Integration: mixed soak at 15/60/120 simulation steps per second, two simulated minutes each, all 25 kinds/six hazard arrays; 300-second bot loop passes. Corrected the old statement that the rate matrix had not run. Synthetic survivability is not balance evidence.
- Official MCP: project/scene/tree inspected; compile 103 files/0 GDScript errors, editor error log 0 lines, not playing, time scale 1. No direct HTTP, GUI Play/Stop, sound, source/addon edit or live participant-record write.
- Environmental diagnostics: sandboxed Godot emitted native root-certificate-store errors; identical 30-check boundary suite outside sandbox passed with no diagnostic. Storage comparison first failed at creating its temp subdirectory; approved outside-sandbox retry passed 23/0. Failed attempts retained. Boundary fixture's first 3 failed assertions incorrectly counted surviving meteors instead of actual summon emissions; fixture corrected without gameplay change.
- BLOCKED, NOT COMPLETE: current cap still drops temporal hits (18 enemies + 5 contacts -> 2 reservations). MASTER_PLAN requires explicit resolution. The user was asked to choose all reservations queued under the live cap (recommended), cap bypass after 0.8 s, or explicit acceptance of dropped contacts. No answer recorded in this handoff. P3-02 remains awaiting_verification, P3-03 blocked, no parity rows promoted. Claude must not treat this as a completed gate or start dependent P6-01.
- Other limits: E3 sniper swept collision remains a documented decision/difference; five exception keys are not exhaustive equality checks. Prior intentional death/chest/cap differences remain. No on-screen/audio/user-playtest evidence; HV gates stay pending.
- Next action/model: user answers temporal-cap policy; Codex Astra High implements/verifies that bounded decision and closes P3-03. Then P5-02, Codex Astra High (not started), followed by P6-01, Claude Opus. Do not redo unchanged successful suites without a relevant code change.
- Queue progress: **16/31 (51.6%)**; task-count progress, not gameplay percentage.
- Git identity: base `c19ae26cd3fd5cdb4c79b0672a0de895683c898e` plus local uncommitted P3-03 edits. No commit or push requested/performed.

## 2026-10-12 KST — P3-03 closed — Claude Opus 5.5 (Claude Code, local), taken over from Codex

- Context: Codex stopped at its usage limit with P3-03 blocked on the temporal-cap policy. The user told Claude to continue. Codex's uncommitted work (G1 fix, combat gate tests, review, docs) was inspected and kept unchanged.
- User decision (in place of the three listed options): ordinary ceiling stays 20; temporal-hit summons are weakened temporal meteors with different health and size; they have their own ceiling of 10.
- Implemented: `run_state.gd` (`SUMMON_CAP`, `SUMMON_HEALTH` 0.4, `SUMMON_SIZE` 0.7, `summoned_count`, `has_spawn_slot`, `queue_temporal_summon`, flagged spawn), `special_enemies.gd` (5-shot volley for summoned meteors). Numbers are implementer defaults.
- Tests: `enemy_logic_fixes_test.gd` 73/0; `temporal_enemy_test.gd`, `special_integration_test.gd`, `special_mixed_soak_test.gd` adapted. Full regression 35 suites 1850/0, 12 comparisons 920/0 (`validation/20261012-p3-03b-regression-summary.log`); Funplay compile 103 files, 0 errors.
- Agent/model/effort: Claude Code local, `claude-opus-5-5`; effort not exposed.
- Not verified: the summon rule has no cross-model review and nothing was seen on screen. Open questions: hatching-meteor children and the separate ceiling; E3 sniper; tuning of 0.4 / 0.7 / 5.
- Next task/model: P5-02 event-meta gate, Codex Astra High when its usage allows, or a fresh Opus subagent review if the user approves the substitution. Then P6-01, Claude Opus.
- Queue progress: 18 of 31 done (58.1%).
- Git state: committed on `main` right after this entry, including Codex's P3-03 files and the Godot `.uid` files.

## 2026-10-12 KST — P3-03-U1 — Claude Opus 5.5 (Claude Code, local)

- Objective: direct user instruction after P3-03: hatchlings and weakened temporal summons leave the ordinary cap, get a 10 s lifetime by health decay and lose their count limit; weakening values at the implementer's discretion; the sniper narrowly misses a moving player with tight timing.
- Agent/model/effort: Claude Code local, `claude-opus-5-5`; effort not exposed.
- Changes: `run_state.gd` (`MINION_LIFETIME`, `is_minion`, `minion_count`, decay and uncredited expiry in the kill loop, `has_spawn_slot` ignores minions, `queue_temporal_summon` only refuses during a boss fight; `SUMMON_CAP` and `summoned_count` removed), `special_enemies.gd` (`hatch` no longer checks the ordinary cap, `SNIPER_LOCK` 0.06 with aim tracking during the warning).
- Tests: `enemy_logic_fixes_test.gd` 89/0 (lifetime, decay plus damage, uncredited expiry, credited kill, hatchlings beside a full list, sniper moving/standing early and late, late start is hit); `hatching_enemy_test.gd`, `temporal_enemy_test.gd`, `special_integration_test.gd`, `special_mixed_soak_test.gd` adapted; `compare_arcade_enemies.py` records `hatch_respects_enemy_cap` as a user-rule difference (6 notes).
- Regression: 35 suites 1866/0, 12 comparisons 920/0 (`validation/20261012-u01-regression-summary.log`); Funplay compile 103 files, 0 errors.
- Incident: the first regression run hung in `special_integration_test.gd` because the suite still called the removed `summoned_count`; the background task was stopped. One headless Godot process started by that run (PID 23980 at the time) could not be ended from this session (permission denied) and may still be idle; the editor was not touched.
- Not verified: no cross-model review, nothing seen on screen. Tuning values (0.4 / 0.7 / 5, lock 0.06 s, uncredited expiry) are implementer choices for the user to judge in play.
- Next task/model: P5-02 event-meta gate, Codex Astra High when its usage allows, or a fresh Opus subagent review if the user approves the substitution. Then P6-01, Claude Opus.
- Queue progress: 18 of 31 done (58.1%).
- Git state: committed on `main` right after this entry.

## 2026-10-12 KST — P5-02 — fresh Opus subagent review (Claude Code, local)

- Decision: the user moved cross-model verification to P6-03 because Codex is at its usage limit; this gate ran as an independent Opus subagent with a fresh context.
- Verdict: PASS WITH FIXES. Findings F1-F7 (two high: ENTER closing the ranking after an admin entry, TAB moving focus on the report; two medium: wrong-typed id/date crashing sort and save, id-less records matched by an empty id; three low: unstable tie order, stale `scores.tmp`, double ESC). All fixed by the reviewer with regression checks; details in PROJECT_STATE item 21.
- Files: `scripts/meta/score_store.gd`, `scripts/ui/ranking.gd`, `scripts/core/run.gd` (report `_input`), new `tests/event_meta_gate_test.gd` (131/0).
- Verified without defect: badge catalogue and thresholds against `badges.py`, counters by reading plus the 91-check differential, record fields, run-id identity and retry, participant isolation, Unicode round trips, test isolation from `user://scores.json`.
- Regression (main session): 36 suites 1997/0, 12 comparisons 920/0 (`validation/20261012-p5-02-regression-summary.log`).
- Not verified: Korean IME composition, mouse clicks, layout, atomicity of replace on real hardware. HV-06 stays open.
- Open for the user: leave-without-record buttons in the event build; no return from the name stage; reset needs both `scores.json` and `scores.tmp` deleted; zero-damage hits in `RunState.hurt`.
- Next task/model: P6-01 functional operational UI, Claude Opus 5.5 (started). Then P6-04, fresh Opus subagent.
- Queue progress: 20 of 31 done (64.5%).
- Git state: committed on `main` right after this entry.

## 2026-10-12 KST — P6-01 — Claude Opus 5.5 (Claude Code, local)

- Objective: functional operational UI before the prototype (plain UI, section 1A).
- Agent/model/effort: Claude Code local, `claude-opus-5-5`; effort not exposed.
- Implemented: tabbed pause panel with nine plain-list tabs (new `scripts/ui/info_panel.gd`, `scripts/ui/panel_view.gd`), give-up confirmation, panel hotkeys and back stack in `scripts/core/run.gd`, menu codex entry and menu keys in `scripts/ui/main_menu.gd`, persistence of discovered meteors in `scripts/core/app.gd`. Details and the list of items left for P6-08 are in PROJECT_STATE item 22.
- Tests: new `tests/operational_ui_test.gd` 72/0 (list content against source formulas, real key presses through the viewport, one modal at a time, persistence in a temporary folder, menu back stack, every panel control inside 1280x720). Full regression 37 suites 2069/0, 12 comparisons 920/0 (`validation/20261012-p6-01-regression-summary.log`); Funplay compile 107 files, 0 errors.
- Kept for older suites: `_show_codex`, `_show_probability`, `_show_card_catalog` and their modal and node names now open the matching tab.
- Not verified: nothing was seen on screen; mouse clicks, scrolling by wheel, readability, F11 and window resizing need the user (HV). `tests/phase2_followup_visual.gd` and `tests/step1_verify.gd` are not part of the regression and were not rerun.
- Next task/model: P6-04 UI/input acceptance, fresh Opus subagent. Then the PROTOTYPE playtest by the user.
- Queue progress: 20 of 31 done (64.5%); P6-01 counts after P6-04.
- Git state: committed on `main` right after this entry.

## 2026-10-13 KST — P6-04 — fresh Opus subagent review (Claude Code, local)

- Scope: acceptance of P6-01 (commit 88d5fdf): one topmost modal per input, mouse reachability, key semantics against the source, list content, settings persistence, warnings, layout.
- Verdict: PASS WITH FIXES. Findings F1-F10 in PROJECT_STATE item 23; nine fixed by the reviewer, F10 (combat-code warnings) left.
- Files: `scripts/ui/main_menu.gd`, `scripts/core/run.gd` (UI/input parts), `scripts/core/app.gd`, `scripts/ui/info_panel.gd` (`lines` renamed `tab_lines`), `scripts/ui/panel_view.gd`, `scripts/ui/ranking.gd`, new `tests/ui_input_gate_test.gd` (123/0). Main session tightened one assertion in `tests/operational_ui_test.gd` (operator precedence).
- Regression (main session): 38 suites 2192/0, 12 comparisons 920/0 (`validation/20261013-p6-04-regression-summary.log`); Funplay compile 108 files, 0 errors.
- Not verified (human): play in the editor without a debugger break, mouse clicks in a real window (windowed, F11, 960x540), wheel scrolling, Korean IME while composing, readability of the 18 px lists.
- Open for the user: ESC during a card or chest choice, auto-pause on focus loss, odds columns, default focus of the give-up confirmation, leave-without-record buttons, combat warnings F10.
- Milestone: PROTOTYPE reached. Next is the user's playtest; then P6-08 (Claude Opus) unless the playtest changes priorities.
- Queue progress: 22 of 31 done (71.0%).
- Git state: committed on `main` right after this entry.

## 2026-10-13 KST — PROTO-U2 — Claude Opus 5.5 (Claude Code, local)

- Context: the user played the prototype loop and reported no problems, then answered four open questions and set the order of the remaining tasks.
- Agent/model/effort: Claude Code local, `claude-opus-5-5`; effort not exposed.
- Implemented: pause panel over card/chest choices with return to the same choice (`run.gd` `_show_panel`, `_resume`, `paused_before_panel`, reveal clocks only advance while the card modal is shown; P/H before the card keys in `_unhandled_input`); auto-pause on `NOTIFICATION_APPLICATION_FOCUS_OUT`; `App.allow_skip_record` (default off) gates the two leave-without-record buttons; minion expiry is an ordinary kill (`run_state.gd`).
- Tests: `operational_ui_test.gd` 91/0 (new cases for all four decisions), `ui_input_gate_test.gd` 123/0 and `boss_rewards_test.gd` 116/0 adapted (ESC/P/H are no longer refused on cards), `phase1_test.gd` and the gate suite switch the trial option on, `enemy_logic_fixes_test.gd` expects credited expiry. Full regression 38 suites 2212/0, 12 comparisons 920/0 (`validation/20261013-u02-regression-summary.log`); Funplay compile 108 files, 0 errors.
- Plan change: order after the prototype is P6-08 → P6-02 → P6-06 → P6-07 → P6-05 → P5-03/P5-04 → P6-03 (MASTER_PLAN section order list, TASKS NOW).
- Not verified: focus loss with a real window, the card return path on screen; no cross-model review. Expired minions now give experience and drops, which can change pacing: to be judged in P6-05.
- Still open: combat-code warnings F10; odds tab columns and meteor codex details (P6-08 scope).
- Next task/model: P6-08, Claude Opus 5.5; reviewer fresh Opus subagent.
- Queue progress: 22 of 31 done (71.0%).
- Git state: committed on `main` right after this entry.

## 2026-10-13 KST — PROTO-U3 (boss health) — Claude Opus 5.5 (Claude Code, local)

- User report: the boss maximum health keeps rising during the fight. Cause: source behaviour (`engine.py` 844-851 rescales all living enemies, bosses included), ported faithfully.
- Change by user decision: `run_state.gd` `_scale_enemy_health` returns for boss kinds 13 and 14. Ordinary meteors unchanged.
- Tests: `boss_special_test.gd` 100/0 (one expectation that encoded the growth corrected; new check that a boss keeps its entrance health over a minute). Full regression 37 of 38 suites passed with 12 comparisons 920/0 (`validation/20261013-u03-regression-summary.log`); `phase2_end_to_end_test.gd` failed on `enemies.size() <= 20`, an assertion that predates the minion rule (minions are outside the ordinary cap); it now counts ordinary meteors and passes alone (10/0). The full run was not repeated after that one-line test change.
- Agent/model/effort: Claude Code local, `claude-opus-5-5`; effort not exposed.
- Discussed, not implemented, waiting for the user: badge reduction (proposal: score, survival, kills, combo, boss defeat; bronze/silver/gold only; statistics keep the other numbers; ranking badge sort changes) and a hands-on tutorial (one-line goals, spotlight, practice mini boss, skip option, tutorial progress not recorded).
- Next task/model: P6-08, Claude Opus 5.5, starting with whatever the user confirms of the two proposals.
- Queue progress: 22 of 31 done (71.0%).
- Git state: committed on `main` right after this entry.

## 2026-10-13 KST — PROTO-U4 (difficulty surge) — Claude Opus 5.5 (Claude Code, local)

- User decision: the 1% per second growth must start when the final boss is defeated; before that the per-minute growth balances the run. The source's fixed 300 s start is treated as a source mistake.
- Changes: `run_state.gd` (`difficulty` third argument, `threat`, `surge_time`), `boss_flow.gd` (sets `surge_time` on the final boss defeat), all combat scripts call `s.threat(growth)`. Snapshots for the source comparisons preset `surge_time = 300.0`.
- Evidence: PROJECT_STATE item 26. Boss health stays fixed at its entrance value (item 25).
- Agent/model/effort: Claude Code local, `claude-opus-5-5`; effort not exposed. No cross-model review; nothing seen on screen.
- Next: P6-08 starting with the badge reduction (five families, three grades, gold with #n), the five-tab leaderboard and the spotlight tutorial, all by user decision of 2026-10-13.
- Queue progress: 22 of 31 done (71.0%).

## 2026-10-13 KST — P6-08 checkpoint A — Claude Opus 5.5 (Claude Code, local)

- Objective (user decision): fewer badges (five families, bronze/silver/gold, boss badge by stage, gold with #n) and a leaderboard with those five tabs instead of separate badge sorting.
- Agent/model/effort: Claude Code local, `claude-opus-5-5`; effort not exposed.
- Changes: `scripts/meta/badges.gd` (event set and helpers after the source port), `scripts/meta/report.gd` (`EVENT_RANK_TABS`, `event_ranking_rows`, `result_stat_groups` event flag), `scripts/meta/result_flow.gd` (event grades and gold orders at save), `scripts/ui/ranking.gd` (five tabs, keys 1-5, no badge picker, row and detail text), `scripts/core/run.gd` (report badge lines), `scripts/ui/info_panel.gd` (badge tab).
- Tests: new `tests/event_badges_test.gd` 36/0; `event_flow_test.gd`, `event_meta_gate_test.gd`, `operational_ui_test.gd` adapted to the five badges. Full regression 39 suites 2255/0, 12 comparisons 920/0 (`validation/20261013-p6-08a-regression-summary.log`); Funplay compile 109 files, 0 errors. The source comparison of the twelve families still passes unchanged (91 checks).
- Not verified: nothing seen on screen; no review yet (the fresh Opus review covers P6-08 as a whole); thresholds are implementer defaults.
- Next: checkpoint B, the tutorial. Queue progress: 22 of 31 done (71.0%).
- Git state: committed on `main` right after this entry.

## 2026-10-13 KST — P6-08 checkpoint B — Claude Opus 5.5 (Claude Code, local)

- Objective (user decision): a tutorial learned by doing, with a spotlight that darkens everything except what matters, ending with a practice mini boss.
- Agent/model/effort: Claude Code local, `claude-opus-5-5`; effort not exposed.
- New: `scripts/ui/tutorial.gd` (six steps), `scripts/ui/spotlight.gd` (shade with holes), `tests/tutorial_test.gd` (52/0). Changed: `scripts/core/run.gd` (tutorial hooks, goal line, holes, leaving without result; the give-up key is marked handled before a scene change), `scripts/core/app.gd` (`tutorial_mode`, key T), `scripts/ui/main_menu.gd` (entry, key, tighter layout).
- Evidence: PROJECT_STATE item 28 and section 1. Full run 39 of 40 suites; `ui_input_gate_test.gd` failed on the menu (fifth entry off screen, focus order) and passed alone after the fix (124/0); three more menu-related suites rerun. 12 comparisons 920/0. Compile 112 files, 0 errors.
- Harness fix: the scratchpad regression script now counts a suite without a summary line as failed (it reported exit 0 for a suite that stopped early).
- Not verified: nothing seen on screen: whether the shade reads well, whether the goal line is noticed, real duration with a person, the feel of the practice boss. No review yet (the fresh Opus review covers P6-08 as a whole).
- Open for the user: should the start entry lead newcomers into the tutorial automatically; step numbers (boss health 350, read time 3 s, move distance 300 px).
- Next: the user looks at badges, leaderboard and tutorial; then the remaining P6-08 items. Queue progress: 22 of 31 done (71.0%).
- Git state: committed on `main` right after this entry.

## 2026-10-13 KST — Space theme, first pass (P6-06/P6-02 scope) — Claude Opus 5.5 (Claude Code, local)

- Request: the user supplied a reference image and four asset archives and asked for that look: top HUD bars, background, more detailed lit meteors, key hints at the bottom right, and buff pickups as potions whose active state is an icon with a clockwise time sweep and a hover text.
- Agent/model/effort: Claude Code local, `claude-opus-5-5`; effort not exposed.
- Assets: archives were unpacked in the scratchpad (separate folders); six images and one font copied into the project; licences and sources in `assets/theme/CREDITS.md`. NULLSIGNAL artwork and SpaceCards were not copied (licence reasons, see PROJECT_STATE item 29).
- New: `scripts/ui/visuals.gd`, `scripts/ui/timer_icon.gd`, `tests/theme_render_test.gd` (35/0), `assets/theme/*`, `assets/fonts/ChakraPetch-SemiBold.ttf`. Changed: `scripts/combat/world.gd` (drawing only), `scripts/core/run.gd` (HUD construction and update), two tests that looked up the pause button by its old text.
- Evidence: PROJECT_STATE section 1 and item 29. 40 of 41 suites in the full run, the 41st fixed in the test and rerun alone; 12 comparisons 920/0; compile 115 files, 0 errors.
- Not verified: appearance. No screenshot was taken (window capture needs the user's permission each time). Colours, sizes and readability are untested by eye; the tooltip delay and the hover area are Godot defaults.
- Next: the user looks at the game; adjust the theme from that feedback, then the menu/panels/cards/result styling and the rest of P6-08. Queue progress: 22 of 31 done (71.0%).
- Git state: committed on `main` right after this entry.

## 2026-10-13 KST — Space theme, second pass — Claude Opus 5.5 (Claude Code, local)

- User feedback on the first pass: not liked. Wanted the blue background of the reference without added stars, meteors in the flat style of a supplied icon, icon hints at the bottom, the reference font.
- Changes: `scripts/ui/visuals.gd` (`background`, flat `rock`, `ellipse`, `TAIL_SPEED`, `ROCK_PINK`), `scripts/combat/world.gd` (rock call), `scripts/ui/timer_icon.gd` (five hint glyphs), `scripts/core/run.gd` (`_key_hint`), `assets/theme/` (new `bg_space.png`, four images removed), two tests (pause button by node name, hint icons).
- Method: an offline PIL preview with the same maths was used to choose the background blend and the crater layout before porting (`validation/20261013-theme-flat-preview.png`).
- Evidence: 41 suites 2343/0, 12 comparisons 920/0 in one run (`validation/20261013-theme-b-regression-summary.log`); compile 115 files, 0 errors.
- Not verified: the game screen. Open: font download needs the user's permission (Orbitron, OFL, from the Google Fonts repository); ship, crystals, potions, shots and the HUD bars keep the first-pass look unless the user asks otherwise.
- Agent/model/effort: Claude Code local, `claude-opus-5-5`; effort not exposed. Queue progress: 22 of 31 done (71.0%).
- Git state: committed on `main` right after this entry.

## 2026-10-13 KST — Visual prototype per the user brief — Claude Opus 5.5 (Claude Code, local)

- Brief (pasted by the user): redesign the backdrop together with three ordinary meteor prototypes as one coherent picture; two backdrop variants; show them in the game with the real ship, shots, crystals and HUD; capture screenshots; stop for approval before touching special enemies or finalising the backdrop.
- Done: PROJECT_STATE item 31. Files: `scripts/ui/visuals.gd` (`background`, `meteor`, `METEOR_SHAPES`, palette constants, Orbitron), `scripts/combat/world.gd` (`ORDINARY_CLASS`, meteor call), `assets/theme/bg_proto_a.png`, `bg_proto_b.png` (replacing `bg_space.png`), `assets/fonts/Orbitron-Bold.ttf`, `Orbitron-Medium.ttf`, `OFL-Orbitron.txt` (Chakra Petch removed), `tests/theme_prototype_capture.gd` (new, windowed), `tests/theme_render_test.gd` (asset names), `assets/theme/CREDITS.md`.
- Capture: one windowed Godot process for a few seconds with Dummy audio, started by this session and ended by itself; the editor was not touched. The user brief asked for the screenshots.
- Evidence: screenshots in `validation/`; 41 suites 2344/0, 12 comparisons 920/0 in one run (`validation/20261013-proto-regression-summary.log`); compile 116 files, 0 errors.
- Agent/model/effort: Claude Code local, `claude-opus-5-5`; effort not exposed.
- STOPPED as the brief requires. Waiting for: backdrop A or B; approval or corrections of the three meteors. Queue progress: 22 of 31 done (71.0%).
- Git state: committed on `main` right after this entry.

## 2026-10-14 KST — Theme third pass, judged insufficient — Claude Opus 5.5 (Claude Code, local)

- Brief: match a final reference image (dark navy space, restrained violet and blue nebula, star in the upper right lighting every meteor, coloured facetted meteors with rim light, hit flash, limited glow, readable when crowded), without changing rules. The user added that the original meteor colours and shape features matter most.
- Done: PROJECT_STATE item 32. Files: `scripts/ui/visuals.gd` (background, ramp, layout, lit_rock, comet, impact; flat rock and prototype shapes removed), `scripts/combat/world.gd` (glow layer, impacts, calls), `assets/theme/bg_nebula.png` (replacing the two prototype backdrops), `scripts/ui/panel_view.gd` (hint text), `tests/theme_render_test.gd` (50 checks), `tests/theme_prototype_capture.gd` (staged scene, crowded scene, frame times).
- Verification: 41 suites 2358/0 and 12 comparisons 920/0 in one run (`validation/20261014-final-regression-summary.log`); compile 116 files, 0 errors; three capture rounds from a hidden window (`Start-Process -WindowStyle Hidden`, Dummy audio, no focus taken), with one round of corrections after looking at the first capture (shadow tones, crater size, star) and one for performance.
- Outcome: the user asked whether the agent thought it resembled the reference; the honest answer was no. An earlier progress message of this session had called it close to the reference; that was an overstatement and is corrected here.
- Blocked: method decision by the user (shader, supplied pictures, or a mix). No further polishing of the current drawing until then.
- Agent/model/effort: Claude Code local, `claude-opus-5-5`; effort not exposed. Queue progress: 22 of 31 done (71.0%).
- Git state: committed on `main` right after this entry.

## 2026-10-14 KST — Theme fourth pass, shaders — Claude Opus 5.5 (Claude Code, local)

- User decision: draw with shaders; the light on the meteors matters most; if the backdrop cannot be done well, replace it with a picture.
- Done: PROJECT_STATE item 33. New: `shaders/meteor.gdshader`, `shaders/space.gdshader`. Changed: `scripts/ui/visuals.gd` (`rock_mesh`, `_corner`, `_lean`, `sparkles`; flat-tone `lit_rock`, `ramp` and the baked backdrop removed), `scripts/combat/world.gd` (Backdrop, Rocks, Seams layers behind the world's own drawing; shader parameters each frame), `tests/theme_render_test.gd` (49 checks: mesh inside the collision radius, outline flagged, same mesh for the same meteor, bloom only toward the star, layers and shaders present), `tests/theme_prototype_capture.gd` (close-up sheet), `assets/theme/` (baked backdrop removed).
- Method: four capture rounds from a hidden window, each looked at and corrected: stars too dense and nebula almost absent; faces washed out and sphere-like; faces made flat and distinct with seams, shadow colours lifted, craters enlarged; seams lightened and left off small meteors.
- Evidence: screenshots in `validation/`; 41 suites 2357/0, 12 comparisons 920/0 in one run (`validation/20261014-shader-regression-summary.log`); compile 116 files, 0 errors; no shader errors in the capture output.
- Agent/model/effort: Claude Code local, `claude-opus-5-5`; effort not exposed.
- Not claimed: equality with the reference. Shortcomings are listed in item 33 and were told to the user.
- Waiting for the user: lighting verdict, medium meteor colour, backdrop shader or picture. Queue progress: 22 of 31 done (71.0%).
- Git state: committed on `main` right after this entry.

## 2026-10-14 KST — Theme fifth pass: fixed backdrop layer, redesigned ordinary meteors — Claude Opus 5.5 (Claude Code, local)

- Brief (user, second version of the day): the shader result is far from the reference; do not tune numbers; investigate, disable the procedural backdrop shader, apply a fixed backdrop picture, remove or disable the meteor mesh and lighting shader, rebuild small, medium and large meteors, and only then add weak starlight and the hit effect. No rule changes.
- Investigation and causes: PROJECT_STATE item 34 (first sentences). No WorldEnvironment, Glow or CanvasModulate exists in the project; the HUD is its own CanvasLayer.
- Disabled or replaced: `shaders/space.gdshader` and `shaders/meteor.gdshader` moved to `shaders/disabled/` with a README (kept, not loaded); `Visuals.rock_mesh`, `layout`, `sparkles`, the backdrop fallback and the seam layer removed from `scripts/ui/visuals.gd` and `scripts/combat/world.gd`.
- New: `scripts/ui/meteor_shapes.gd` (shape sets, palettes, mesh builder), `shaders/starlight.gdshader`, `tests/meteor_sheet.gd` (debug sheet: 18 shapes, light arrow, starlight on/off, collision circles, backdrop on/off). Changed: `scripts/combat/world.gd` (`Backdrop` CanvasLayer, `Rocks` and `Edges` layers, `star_light` switch, drawing of ordinary, special and shaped kinds), `scripts/ui/visuals.gd` (`comet_tail`), `tests/theme_render_test.gd` (56 checks), `tests/theme_prototype_capture.gd` (five pictures and frame times).
- Backdrop: path `assets/theme/background.png`, loaded by `Visuals.texture`, shown by a TextureRect on CanvasLayer -10 with the aspect kept. NOT SUPPLIED YET: the agent cannot generate a picture and the brief forbids drawing a substitute, so the spec and path were reported to the user; until then the layer is plain navy (`validation/20261014-v2-backdrop.png`).
- Meteors: 18 shapes (6 per size), colours, seed handling, starlight values: item 34. Collision: unchanged; shapes are built inside the unit circle and scaled by the collision radius (green circles in `validation/20261014-v2-variants-plain.png`).
- Not done as the brief asked: per-class size ranges, because size drives health and hitbox and the brief also forbids changing those; reported to the user for a decision.
- Verification: 41 suites 2364/0 and 12 comparisons 920/0 in one run (`validation/20261014-v2-regression-summary.log`); compile 118 files, 0 errors; captures from a hidden window with Dummy audio and no focus taken: `validation/20261014-v2-variants-plain.png`, `-variants-lit.png`, `-backdrop.png`, `-game.png`, `-crowd.png`; frame times 1.7 / 4.7 / 11.2 ms (15 meteors / 65 meteors / 65 meteors and 220 hostile shots, vsync off).
- Remaining differences from the reference: no backdrop picture yet; meteors are smaller on screen than in the reference (real gameplay size); faces are flat colours without the soft gradients of the painted reference; special kinds were adapted only by colour and shape set, bosses not reviewed; the debug sheet has no in-game toggle (it is a capture scene).
- Next worker: put the supplied picture at the path above and capture `-backdrop.png` again; apply the user's verdict on the meteors; decide the size ranges with the user; then bosses, menus, panels, cards, result screen and the rest of P6-08.
- Agent/model/effort: Claude Code local, `claude-opus-5-5`; effort not exposed. Queue progress: 22 of 31 done (71.0%).
- Git state: committed on `main` right after this entry.

## 2026-10-14 KST — Theme sixth pass: backdrop picture, carved meteors with directional light — Claude Opus 5.5 (Claude Code, local)

- Brief (user, third version of the day): meteors look flat and smooth; make carved rock with deep craters and dramatic light from the upper right; finish one large sample first and compare base form, directional light and light with bloom at gameplay size and enlarged; then extend to all sizes; keep size ranges, hitboxes and rules. The user also attached the backdrop picture.
- Files: `assets/theme/background.png` (new, from the user's attachment, 1672x941), `scripts/ui/meteor_shapes.gd` (rewritten), `shaders/rocklight.gdshader` (new), `shaders/starlight.gdshader` (removed), `scripts/combat/world.gd` (shader path, base colours, bloom spots from the mesh), `tests/meteor_sheet.gd` (sample and variants modes), `tests/theme_prototype_capture.gd` (sample capture first), `tests/theme_render_test.gd` (56 checks).
- Rendering method: procedural shape sets with a surface direction per vertex and a per-pixel light shader; details and values in PROJECT_STATE item 35.
- Sample first: `validation/20261014-v3-sample.png` was captured and corrected once (lit faces went white, too few faces, only two craters) before the method was extended to the three sizes and to the special round kinds.
- Rotation check: executed. Test: a quarter turn of the meteor turns every point and its surface direction by the same quarter turn, mirrored meteors mirror their directions. Capture: bottom row of the sample sheet, six steps of 60 degrees, the lit side stays in the upper right.
- Other verification executed: 41 suites 2364/0 and 12 comparisons 920/0 in one run (`validation/20261014-v3-regression-summary.log`); compile 118 files, 0 errors; five more captures from a hidden window (variants plain with collision circles, variants lit, backdrop, staged play, crowd); frame times 2.1 / 6.5 / 13.1 ms.
- Not executed: play by a person; a capture during real play (the scenes are staged); bosses.
- Still different from the target: item 35, last sentence.
- Next worker: apply the user's verdict; consider stronger violet and pink in the shadow of large meteors, less regular facets, a simpler small meteor; rework special kinds and bosses only when asked; then menus, panels, cards, result screen and the rest of P6-08.
- Agent/model/effort: Claude Code local, `claude-opus-5-5`; effort not exposed. Queue progress: 22 of 31 done (71.0%).
- Git state: committed on `main` right after this entry.

## 2026-10-14 KST — Codex iterative meteor refinement (P6-06)

- User explicitly transferred refinement from Claude and authorized repeated visual corrections. Codex GPT-6 implemented and verified; effort not exposed. Claude's awaiting-verification claim was taken over for this request and released to idle afterward.
- Changes: irregular clipped facets with per-vertex gradients, thinner and smoothly lit crater walls, deeper lavender/indigo shadows, pink key light and magenta grazing bounce, bounded outside-silhouette halos, mint preservation. Native packed transforms and bounded colour caching reduce CPU draw cost. Background, game rules and colliders unchanged.
- Files: `scripts/ui/meteor_shapes.gd`, `shaders/rocklight.gdshader`, `tests/theme_render_test.gd`, new `tests/Run-MeteorCapture.ps1`, coordination docs and new validation captures/logs. Uncommitted; pre-existing import/UID files preserved.
- Five silent/hidden capture rounds. Final: `validation/20261014-codex-rock-final-*.png` and `.log` (clean). 65 meteors/220 shots: 11.13 ms vs round 3's 16.44 ms, indicative staged measurements. Ordinary 15-meteor scene: 1.61 ms.
- Evidence: theme suite 58/0 (`quiet-theme_render_test-3a84c59e58c54c278833f15a8d76c568.log`), final GPU render clean, official MCP 118 scripts/0 errors, console error query 0 lines, editor remains not playing. Full regressions/differentials not rerun for this rendering-only patch.
- Detailed evidence and limitations: `docs/ai/P6-06_METEOR_REFINEMENT.md`. Not exact painted-reference parity; user visual judgment pending. Next: user views actual capture; further refinement by Codex on request, no automatic special/boss expansion. Queue remains 22/31, no phase promotion.

## 2026-10-14 KST — Review of the Codex meteor refinement — Claude Opus 5.5 (Claude Code, local)

- The user said Codex ran out of tokens and asked for a review. Finding: the Codex round was complete (code, final captures and notes consistent by file times; nothing edited after the final capture) but uncommitted, and Codex had not run the full regression.
- Verified: theme suite 58/0; full regression 41 suites 2366/0 and 12 comparisons 920/0 (`validation/20261014-review2-regression-summary.log`); compile 118 files, 0 errors; a fresh hidden capture with `tests/Run-MeteorCapture.ps1` (`validation/20261014-review-*.png`), 11.37 ms for 65 meteors and 220 shots. The packed-array transform in `MeteorShapes.append` gives the same result as the former per-vertex formula.
- Cleaned (no visual change): four helpers left unused by the Voronoi faces removed from `scripts/ui/meteor_shapes.gd` (`_nearest`, `_arc`, `_add_split_face`, `_lean_of`), its header comment corrected; the new gradient check in `tests/theme_render_test.gd` now covers every inner cell instead of only the first two vertices.
- Reported to the user, not changed: the pink key light and magenta bounce tint all kinds alike, so special kinds lose their identifying colours in a crowd; small mint meteors read grey-blue; up to four wide bloom spots per meteor read as grey haze on the dark backdrop.
- User then compared the reference with a play screenshot. Gaps reported: objects in the reference are about 1.4-1.5 times larger (a gameplay-scale decision for the user); meteors are duller and darker than the reference (shadows go to navy instead of saturated magenta and violet); no soft halo or glowing rim; dark crater floors make coral meteors read like skulls; facets blur at real size; crystals, shots, hit burst and ship are smaller and less bright. Proposed order: scale decision, then brightness and saturation, halo and rim, lighter hexagonal craters, bigger glowing crystals, shots and hit burst.
- Agent/model/effort: Claude Code local, `claude-opus-5-5`; effort not exposed. Queue progress: 22 of 31 done (71.0%).
- Git state: Codex's round and this cleanup committed on `main` right after this entry.

## 2026-10-14 KST — Meteors brighter and drawn larger — Claude Opus 5.5 (Claude Code, local)

- User decision: draw objects somewhat larger (not as large as the reference) and do step 2 (brightness and saturation).
- `scripts/combat/world.gd`: `DRAW_SCALE` 1.18 for meteor drawing and the ship; crystals x1.3, shots longer and x1.3 wider. Hitboxes unchanged (drawing only).
- `shaders/rocklight.gdshader`: shadows go to saturated magenta and violet instead of navy; lit faces and glints brighter.
- Evidence: theme suite 58/0; hidden capture `validation/20261014-bright-*.png`, 11.25 ms for 65 meteors and 220 shots. Full regression not rerun (drawing only; last full run 2366/0, 920/0).
- Open: small mint meteors still read grey-blue; halo/rim glow, crater floors (skull look), hit burst are the next steps.

## 2026-10-14 KST — Meteor halo and edge glow — Claude Opus 5.5 (Claude Code, local)

- Step 3 of the user's list: `MeteorShapes.append` adds one faint halo per meteor in its own colour (radius 1.9 r, alpha 0.22) instead of the grey lower-right haze spot; edge highlights toward the star are brighter and take the meteor's colour. `rocklight.gdshader` pulls small (mint) meteors back toward their base hue.
- Evidence: theme suite 58/0; hidden capture `validation/20261014-halo-*.png`, 10.97 ms for 65 meteors and 220 shots. Full regression not rerun (drawing only).
- Agent's view of the capture: the halo is subtle, edges read brighter; small meteors are better but still more grey-teal than mint. Next: craters (dark floors look like skulls), hit burst, then special kinds' colour identity.

## 2026-10-14 KST — Theme step 4: lighter hexagonal craters — Claude Opus 5.5 (Claude Code, local)

- Craters are six-sided pits with a stronger lip (shade 1.14), wall 0.90 and a lighter floor, so coral meteors no longer read as skulls; crater sizes 0.25/0.23/0.21 (small/medium/large). `shaders/rocklight.gdshader` reduces the magenta bounce and reflected edge on mint so small meteors stay mint.
- Verified: theme suite 58/0; hidden capture `validation/20261014-crater-*.png`, 10.56 ms for 65 meteors and 220 shots. Feel is for the user to judge.
- Next: step 5 (hit burst, crystals, shots). Queue progress unchanged: 22 of 31 (71.0%).

## 2026-10-14 KST — Theme step 4.5: meteors as low-poly balls — Claude Opus 5.5 (Claude Code, local)

- User: meteors should be more angular and read as spheres, with light to match. `scripts/ui/meteor_shapes.gd`: every face is now flat (one surface direction per face, no gradient inside), and faces where a ball would face at its centre plus a small own tilt; inner faces 6/12/18 by size (was 4/8/11); rim faces near edge-on. Crater lip, wall and floor face along the ball at the crater with an outward or inward tilt, so the shader shades the wall nearer the star; craters flatten toward the rim. Floor shade 0.78. Hitboxes and draw size unchanged; shader unchanged.
- `tests/theme_render_test.gd`: the gradient check became "every face flat and facing outward like a ball"; inner face count 5-18; wall tilt threshold 0.5.
- Verified: theme suite 58/0; hidden capture `validation/20261014-sphere-*.png`, 10.47 ms for 65 meteors and 220 shots. Full regression not rerun for this visual-only change. Feel is for the user to judge.
- Queue progress unchanged: 22 of 31 (71.0%).

## 2026-10-14 KST — Theme step 4.6: fewer faces, light across faces, reflected starlight — Claude Opus 5.5 (Claude Code, local)

- User: the reference has few faces and clear colours; a face need not be one colour; reflected starlight is missing. `scripts/ui/meteor_shapes.gd`: inner faces 3/5/7 by size; each corner adds the ball's curve from the face middle (`CURVE` 0.55), so light runs across a face while cuts stay sharp. `shaders/rocklight.gdshader`: a tight specular glint where a face mirrors the star (Blinn, power 90) with a faint wider sheen, a warm sheen on edges turned to the star, and a saturation push (x1.30 from grey).
- Test: inner face count 3-7; faces face outward like a ball and curve across their width. Theme suite 58/0; hidden capture `validation/20261014-shine-*.png`, 10.72 ms. Feel is for the user to judge.

## 2026-10-14 KST — Large meteor art sample — Codex GPT-6

- User approved making one actual art sample first. Built-in image generation produced `assets/theme/meteor_large_art_v1.png` (1254 square RGBA); Godot verified transparent corner/alpha and actual-size rendering.
- New isolated comparison scene `tests/meteor_art_capture.gd`; runner supports `-ArtSample`. Evidence: `validation/20261014-art-v1-comparison.png`, clean `validation/20261014-art-v1.log`, hidden and silent. Current procedural body on left, proposed lit sprite on right. No gameplay changes.
- Full prompt, assessment and limitations: `docs/ai/P6-06_METEOR_ART_SAMPLE.md`. Baked lighting only: no normal map, rotating relighting or live-game replacement claimed. User appearance acceptance is the next checkpoint; then aligned lighting assets and variants. Current Codex can continue on user direction; effort not exposed. Ownership idle, queue 22/31 unchanged. Changes uncommitted.

## 2026-10-14 KST — Painted ordinary meteor integration — Codex

- User approved dense sample facets provisionally, emphasizing spherical angular volume and distinct colors. Added grayscale albedo and approximate generated normal map; new painted_meteors.gd and painted_meteor.gdshader; world.gd drawing integration for ordinary meteors only. World-oriented key light, pink reflected edge, bounded halo, mint/coral/lavender. Gameplay radii/rules unchanged; existing 1.18 visual scale preserved.
- Hidden/silent gameplay and crowd capture: validation/20261014-painted-r1-game.png and -crowd.png; rotation sheet validation/20261014-painted-rotation-sheet.png. Inspected game and rotation sheet. Clean GPU logs; 58/0 theme assertions, 12/0 new lifecycle assertions, official Funplay scripts scan 26/0 and no current error log lines. Quiet tests emit OS certificate-store warning/error; no test failures, exit 0. Full regression not rerun.
- One shared artwork with mirrored/rotated/aspect variants, not six unique art shapes per class. Normal map approximate, dense facets still visible. P6-06 not complete until user visual approval/remaining variant work. Next agent: inspect these captures and user feedback before changing art again. Current Codex can handle scoped tuning; no model switch was performed. English documentation updated, ownership idle, queue 22/31, changes uncommitted.

## 2026-10-14 — Painted v2 simplification and reflection — Codex

- User requested fewer facets and visible reflected light. Built-in image generation produced versioned albedo/normal v2 assets; original v1 preserved. Changed painted_meteors.gd map paths, painted_meteor.gdshader broad light/sphere blend/directional magenta reflection, and world.gd local halo only. No simulation edits. Prompts and limitations in P6-06_METEOR_ART_SAMPLE.md.
- New evidence: validation/20261014-painted-v2-game.png, -crowd.png and -rotation-sheet.png; agent inspected gameplay and rotation captures. Theme 58/0, painted lifecycle 12/0, official MCP scripts 26/0, error log empty, editor not playing. Hidden GPU logs clean; known headless certificate-store message persists, exit 0. Full regression not rerun.
- Facets visibly reduced; pink right-side reflection visible; crater shading softer and generated normals remain approximate. User visual approval and independent shape variants pending. Files uncommitted; ownership idle; P6-06 open; queue 22/31 (71%). Next scoped tuning: current Codex after user feedback, reasoning effort not exposed. Do not auto-promote presentation acceptance.

## 2026-10-14 — Restore v1; lighting only — Codex

- User rejected v2 and explicitly required the r1 artwork plus reference lighting. Restored v1 albedo/normal paths and removed spherical normal blending. No asset generation/edit, no geometry or gameplay changes. Shader adds peach key, violet fill, plane-sensitive magenta bounce. Existing local halo retained. Changes: scripts/ui/painted_meteors.gd, shaders/painted_meteor.gdshader, coordination docs.
- Fixed raw-image export warning by loading imported Texture2D and retrieving images for shared mipmapped textures. Exported build not tested. Final hidden/silent log validation/20261014-v1-relit-final.log clean; gameplay capture inspected. Painted lifecycle12/0 (quiet-painted_meteor_test-0ae5e0ca8dee48369f9ddb5218b6851f.log), MCP scripts26/0. Known certificate-store headless error persists, exit0. Full regression not rerun.
- Human look approval pending; not a claim of exact reference reproduction. Queue22/31(71%), P6-06 open, ownership idle, uncommitted. Next: user checks current capture; current Codex handles requested lighting tuning, effort not exposed. Do not restore rejected v2.

## 2026-10-14 — Stronger faceted contrast — Codex

- User requested stronger illumination and deeper shadows to read more angular. Only shaders/painted_meteor.gdshader changed: shadow base .24 to .13, violet fill reduced, diffuse transition narrowed from [-.15,.72] to [.12,.68], key/sheen strengthened. V1 assets/normals/geometry and gameplay unchanged.
- Hidden/silent validation/20261014-v1-contrast-game.png inspected; GPU log clean. Painted12/0 in quiet-painted_meteor_test-e0e9464032cf4ecb86ee6f94fcd18e27.log; MCP26/0, error log empty. Known headless certificate-store message persists, exit0. No full regression rerun. User appearance approval pending. Claim idle, uncommitted, P6-06 open, queue22/31(71%); next feedback-driven adjustment current Codex, effort not exposed.

## 2026-10-14 — Rotation-dependent crater appearance mitigation — Codex

- User reported some rotations looked convex. Modified only painted_meteor.gdshader: four v1-specific UV regions, gated by darker albedo, cap cavity illumination after lighting. Preserves exterior key/reflection and existing darker detail. Not a physical normal-map repair; artwork and normals unchanged.
- Hidden silent captures validation/20261014-crater-occlusion-sheet.png (3 classes x4 cardinal rotations) and 20261014-crater-occlusion-game-game.png inspected; GPU logs clean. MCP26/0. No headless/full regression rerun because only shader changed. Exact all-angle/mirrored human perception remains unverified.
- Ownership idle; P6-06 open, queue22/31(71%); user judgment next, current Codex for further scoped adjustment, effort not exposed. Uncommitted. Do not claim a reconstructed 3D surface.

## 2026-10-14 — Star-direction warm lighting — Codex

- User required illumination from the upper star rather than a pink under-light. painted_meteors.gd defines fixed backdrop STAR_POSITION=(1190,-100), passes it to shader. Shader obtains meteor centre from MODEL_MATRIX and computes key direction, blends warm orange/peach to cream by facing, heavily reduces magenta lower bounce. world.gd primary halo shares star direction, warm color; lower violet halo reduced. V1 art/normals, rotation and cavity occlusion unchanged; no rules changed.
- Hidden/silent stellar-key game/crowd and stellar-rotation sheet captured; gameplay and sheet inspected. GPU logs clean. Painted12/0, log quiet-painted_meteor_test-8a71b6495ea5445eb145367fd05d478b.log; MCP26/0. Known headless certificate-store error, exit0. Full regression/export not rerun.
- Star coordinate is an art-directed estimate for fixed1280x720 backdrop, not detected from background; no physical light transport or nebula sampling claimed. Human aesthetic and every-angle checks remain pending. Owner idle, P6-06 open,22/31(71%); next user judgment/current Codex tuning, effort not exposed, uncommitted.

## 2026-10-14 — Background color integration — Codex

- User approved reducing the cutout appearance. Only painted_meteor.gdshader changed: less white sheen and key desaturation, slightly broader diffuse transition, navy/violet shadow floor and weak broad cool fill. V1 normals/art, star direction and cavity cap preserved. No game rules changed; no image generation.
- Hidden/silent validation/20261014-nebula-fill-game.png inspected; GPU log clean, MCP26/0. Shader-only task, no full regression rerun. Background fill is art-directed, not measured light sampling; user visual judgment remains pending.
- Shared docs updated, ownership idle, P6-06 open, queue22/31(71%), uncommitted. Next user feedback then current Codex scoped tuning; effort not exposed.

## 2026-10-14 — Recede background; frozen foreground A/B — Codex

- User approved changing background only. Added shaders/background_grade.gdshader and attachment in world.gd: brightness*.72, saturation*.78, mild5-tap smoothing. Warm upper-right region preserved by spatial/color mask. Original image and meteor shader untouched. Not all stars individually masked; small distant stars may soften too.
- Updated theme_prototype_capture.gd to freeze World updates and capture strength0/1 pair with same foreground. Hidden silent validation/20261014-background-recede-background-before.png and -after.png; after inspected. GPU logs clean. No game rules changed. Human approval pending; full regression/export not rerun.
- Shared docs updated, idle, uncommitted, P6-06 open,22/31(71%). Next user compare A/B; current Codex for requested tuning, effort not exposed.

## 2026-10-14 KST — Neon crystal meteors (user choice "plan 2") — Claude Opus 5.5 (Claude Code, local)

- User switched the art direction to neon line art and chose the cut-crystal shape: small, medium and large ordinary meteors share one shape and differ only in size and colour (mint, coral, violet); the neon glow is required. New `scripts/ui/neon_gem.gd`: seven-corner cut outline, a top face with five facet lines, faint fill, bright outline with a near-white core, and three wide soft passes of the outline in the additive Glow layer. Hit flashes the colour toward white.
- `scripts/combat/world.gd`: ordinary kinds draw `NeonGem`; new `USE_PAINTED_METEORS := false` switches off the Codex painted-meteor layer without deleting it (that work is still uncommitted in the tree). Special kinds, comets and bosses are unchanged.
- Verified: theme 58/0, painted 12/0; hidden capture `validation/20261014-neon-*.png`, 13.37 ms for 65 meteors and 220 shots (was about 10.5 ms; the glow passes cost about 2.5 ms, still under 16.7 ms). Full regression not rerun. Look is for the user to judge.
- Not committed: world.gd also holds Codex's uncommitted painted-meteor and background-grade edits that depend on untracked files, so a partial commit would not build. Queue 22/31 (71.0%).

## 2026-10-14 KST — Painted meteors removed; neon crystals tumble in 3D — Claude Opus 5.5 (Claude Code, local)

- User asked to delete Codex's painted-meteor work and to make the neon crystals read as a slowly turning ball instead of a flat outline. Removed (user-approved): `scripts/ui/painted_meteors.gd`, `shaders/painted_meteor.gdshader`, `assets/theme/meteor_large_*`, `tests/painted_meteor_test.gd`, `tests/painted_meteor_capture.gd`, `tests/meteor_art_capture.gd` (with .uid/.import files), their wiring in `world.gd` and switches in `tests/Run-MeteorCapture.ps1`. Kept: Codex's background grade (`shaders/background_grade.gdshader`) and its before/after capture; `docs/ai/P6-06_METEOR_ART_SAMPLE.md` stays as history.
- `scripts/ui/neon_gem.gd` rewritten: one shared slightly irregular dodecahedron, tumbling about a per-meteor tilted axis at 1.5x the meteor's turn (0.45 rad/s). Faces toward the viewer get a faint glass fill lit from the upper right; their edges glow, brighter where the faces catch the light; far edges show faintly. No separate heavy outline. Fills are one fan-triangle batch per meteor; glow is three batched passes per frame.
- Verified: theme 58/0; hidden capture `validation/20261014-neon3d-*.png`, 12.84 ms for 65 meteors and 220 shots. The tumbling motion itself is not visible in still captures; the user should check it in play. Full regression not rerun. Queue 22/31 (71.0%).

## 2026-10-14 KST — Neon crystals: solid pale-violet faces — Claude Opus 5.5 (Claude Code, local)

- User: faces should be pale violet, not see-through, and may change colour with shadow; edges stay neon. `scripts/ui/neon_gem.gd`: front faces are opaque, from `FACE_SHADOW` (deep violet) to `FACE_LIT` (pale lavender) by the star light (lit^1.8), tinted 18% toward the size colour; far edges no longer drawn.
- Verified: theme 58/0; hidden capture `validation/20261014-neonface-*.png`, 13.37 ms. Rotation feel unverified in stills. Queue 22/31 (71.0%).

## 2026-10-14 KST — Neon crystals: size-based line width, no bright joints — Claude Opus 5.5 (Claude Code, local)

- User: line width should follow size (the smallest showed only outline) and joints where two edges meet looked doubled. `scripts/ui/neon_gem.gd`: width = radius*0.05 clamped 0.7-2.2 px, glow passes scaled by radius/30 (0.35-1.2). Inner edges are opaque lines (no alpha stacking); the silhouette is ordered into one closed polyline per meteor, drawn once and glowed with one strip per pass, so corners are no brighter than sides. Glow data is now `{"loops": [...]}`.
- Verified: theme 58/0; hidden capture `validation/20261014-neonline-*.png`, 13.86 ms. Joint brightness judged only at capture resolution; user to confirm in play. Queue 22/31 (71.0%).

## 2026-10-14 KST — Neon looks for 분열, 돌진, 연쇄 돌진 — Claude Opus 5.5 (Claude Code, local)

- User sample sheet: 분열 lilac twin crystal, 돌진 orange arrow crystal with flame shards, 연쇄 돌진 long red crystal with chevrons and shards. New `scripts/ui/neon_specials.gd`: `split` draws two tumbling `NeonGem` crystals (main 0.78r, breaking piece 0.42r) in lilac via a new optional `tint` argument; `dash` draws a flat cut gem pointing along the flight/aim heading, faces lit from the upper right, opaque inner lines (hub spokes on 돌진; keel and three chevrons on 연쇄 돌진), rim in the shared neon glow, and drifting shards (plus flame streaks on 돌진). `world.gd`: kinds 3, 4, 5 use these; dash warning lines unchanged; hitboxes unchanged.
- Verified: theme 58/0; hidden capture `validation/20261014-neonspecial-*.png` (crowd shows all three), 14.33 ms with every kind and 220 shots. Motion of shards not visible in stills. Queue 22/31 (71.0%).

## 2026-10-14 KST — Neon specials quality pass — Claude Opus 5.5 (Claude Code, local)

- User asked for quality close to the sample sheet. `neon_specials.gd` rewritten: dash gems are cut with a table and sloping bevels, lit per face from the star with a gentle gradient and a white flare on the face mirroring it; opaque facet lines; rim drawn as a neon tube with a hot core; bloom spot; 돌진 has five flickering tapered additive flame tongues and shards drifting back; 연쇄 돌진 has filled chevrons pulsing back to front and eight shards streaming along both sides; 분열 adds glowing fragments in the crack. `neon_gem.gd`: the glow queue gained additive triangles and bloom spots; crystals got a specular flare, a hot rim core and a bloom.
- Verified: theme 58/0; hidden capture `validation/20261014-neonhq-*.png`; crowd stress frame 15.83 ms (65 meteors of every kind, 220 shots) — close to the 16.7 ms budget, watch on lower-end GPUs. At real gameplay sizes (radius about 14-20 px) detail is limited compared with the large sample images. Queue 22/31 (71.0%).

## 2026-10-14 KST — Dash meteors: continuous flame, state effects, neon danger lane — Claude Opus 5.5 (Claude Code, local)

- User: the 돌진 trail looked broken; 연쇄 돌진 arrows unclear; add movement effects; the dash warning should be the source game's form, not a thin line; overall quality too low. `neon_specials.gd`: the flame is one wavering ribbon strip (outer and hot core layers, additive) that starts inside the crystal, so it has no gaps; states: charging trembles, brightens and pulls sparks inward; dashing stretches the flame (~2x), leaves three fading rim afterimages and speeds up shards; drifting idles. 연쇄 돌진 chevrons are bold filled arrows with a dark outline and a pulsing glow (faster while dashing). New `charge_lane` ports the source `draw_charge_path` (reference/arcade/visuals.py): bordered corridor of width (r+16)*2, faint fill, chevrons flowing toward the target, pulsing diamond and ring at the start, in neon. `world.gd` uses it instead of the thin line and arc, and passes warning/dash states. Nose glint and stronger face colours.
- New art-review capture `tests/neon_dash_capture.gd` (hidden, silent): `validation/20261014-dash-sheet.png` shows both kinds drifting, charging and dashing at large size.
- Verified: theme 58/0; game capture `validation/20261014-dashfx-*.png`. Crowd stress frame 16.41 ms (every kind, 65 meteors, 220 shots) — at the edge of the 16.7 ms budget; normal play is far lighter, but effects cost should be reviewed (e.g. fewer bloom spots) before P6-03. Full regression not rerun. Queue 22/31 (71.0%).

## 2026-10-14 KST — Nine more neon kinds; flames behind crystals — Claude Opus 5.5 (Claude Code, local)

- User sample sheet "다음 운석 9종" with changes: 방패 with three plates (the six segments joined in pairs, matching the source's three satellites), 지뢰 red, 산탄 with visible gun barrels, 파동 clearer; user said to ignore frame cost for now. Mapping (by source catalog and visuals.py): 방패=궤도 23, 지뢰=공허 지뢰 16, 산탄=8, 광선=레이저 9, 소환=중력 렌즈 15 (green, dotted lens range), 파동=충격파 25, 증폭=10, 프리즘=17, 부화=21. The 소환→15 mapping is an inference; confirm with the user.
- New `scripts/ui/neon_kinds.gd`: each kind is a tumbling NeonGem crystal in its colour plus its parts — shield plates at the real satellite positions with seams, dotted shield range and charge ring; mine spikes, hot pulsing core, red arming blast ring; three gun barrels with muzzles aimed at the player, heating before a shot, flash and pellets after; laser lens emitter with prongs, neon warning and beam; five orbiting mini crystals and dotted pull range; expanding broken ripple rings; aura with circling sparks; nested turning hexagons with corner diamonds; glowing egg pods per remaining hatch and a hatch arc. `world.gd` draws these kinds through it and drops the old overlays they replace (mine warning, laser warning/beam for 9, 10 markers, 15/17/23 overlays, 21 markers and arc, 25 decor rings); the 25 warning is recoloured magenta; gameplay untouched.
- Flame fix (user suggestion): flames now go to a new additive `GlowBack` layer drawn behind the world's own drawing, and start 0.4 r further inside the crystal, so they grow out from under it instead of ending at its rim (`NeonGem.draw_glow_back`, glow keys `back_tris`/`back_colors`).
- Art sheets: `tests/neon_dash_capture.gd` now writes `-dash` and `-kinds` sheets (`validation/20261014-neon9-*.png`).
- Verified: theme 58/0; special_integration 70/0, mixed soak 18/0, isolated diagnostics 5/0, and special_enemies, advanced_special_batch, ranged_support_batch, void_mine, hatching, shockwave suites exit 0; game capture has no errors. Crowd stress frame now 23.0 ms (over budget) — deferred by the user; needs optimisation before P6-03. Queue 22/31 (71.0%).

## 2026-10-14 KST — Special kinds get their own gem bodies; 110-degree shields; smaller chevrons — Claude Opus 5.5 (Claude Code, local)

- User: 연쇄 돌진 chevrons too big (looked detached); the shield meteor has three shields each covering 110 degrees; the nine kinds looked like the ordinary meteor with parts added — the base need not be the ordinary meteor; raise quality, details and effects.
- New `scripts/ui/neon_cut.gd`: shared cut-gem renderer for any silhouette (table, lit bevels with gradients and a specular flare, opaque facet lines, rim light on star-facing edges, neon rim with hot core and glow, twinkling glints, optional pulsing core; `part` option for small attachments without bloom), plus helpers (polygon/star outlines, neon loops, dotted rings, motes).
- `scripts/ui/neon_kinds.gd` rewritten with unique bodies: 방패 octagon core with beating heart and three 110-degree armoured plates (two-tone, ribs, energy spark running along, emitter gem at each satellite); 지뢰 eight-point star gem with blinking core and tip lights; 산탄 hexagonal turret facing the player with three cut barrels and muzzles (heat, flash, recoil, pellets); 광선 long lens gem with fins, crystal lens at the nose, energy streaming in while aiming; 소환 ten-sided gem with a swirling portal and five orbiting mini gems with trails; 파동 twelve-sided disc with throbbing engraved rings and ripples (faster while charging); 증폭 tall rhombus crystal in an aura with rising motes and circling sparks; 프리즘 hexagon gem with nested hexagons, colour split and corner gems; 부화 egg gem with pods, cracks growing with the hatch timer and a glowing arc. 연쇄 돌진 chevrons shrunk and inlaid in the table.
- Shield rule NOT changed: the plates are drawn over 110 degrees, but the rules still block only at the three satellite circles (radius 0.28 r). Ask the user whether blocking should follow the 110-degree plates.
- Verified: theme 58/0, special_integration 70/0; sheets `validation/20261014-neoncut-dash.png`, `-kinds.png`; game capture has no errors. Crowd stress frame 27.7 ms (user deferred performance). Queue 22/31 (71.0%).

## 2026-10-14 KST — Rule changes: 110-degree shield plates, five-drop hatching; mine, shield, shotgun redrawn — Claude Opus 5.5 (Claude Code, local)

- User rules (2026-10-14): the orbit meteor (23) blocks with three shield plates each covering 110 degrees of its orbit (r+18, 0.36 r thick, 10-degree gaps), replacing the small satellite circles; satellite HP and damage are unchanged. The hatching meteor (21) carries five small meteors circling it (orbit 2 r) and drops one every 2 s where it is, five in all (was three at a time every 5.625 s); death still releases two hatchlings. `special_enemies.gd`: `SHIELD_ARC`, `plate_half_width`, `in_plate`, `plate_contact` (segment sampled at half-plate steps), `HATCH_TOTAL`, `HATCH_INTERVAL`, `hatch_orbit_position`, `hatch_at`.
- Art (user): shield plates and shotgun barrels simplified (plain lit plate with one seam; plain barrels with a muzzle glow); 지뢰 is now a naval sea mine (round shell, seam band with rivets, eight contact horns with glowing tips, blinking top lamp); 부화 shows the circling small meteors (the next one flickers before it drops) and a countdown arc; 소환 (중력 렌즈) lost its orbiting gems (now motes spiralling in) so it does not look like 부화.
- Tests updated for the new rules: `hatching_enemy_test.gd` (22/0), `special_integration_test.gd` (70/0, plate or core takes the shot, not both), `advanced_special_batch_test.gd` (43/0, new 110-degree coverage and gap check); `compare_arcade_enemies.py` records the seven affected cases as user-rule differences and the kind-21 spawn timer as 2.0 (214 checks, 0 failures, 13 notes).
- Full regression (`validation/20261014-neonrule-regression-summary.log`): 41 suites, 2367 checks, 0 nonzero exits; differentials 920 checks, the only nonzero exit was the enemy audit before the user-rule update, now 0 failures. Crowd stress frame 25.5 ms (performance deferred by the user). Queue 22/31 (71.0%).

## 2026-10-14 KST — Shield plates 100 degrees; 프리즘, 지뢰, 광선, 산탄 from user samples; names under meteors — Claude Opus 5.5 (Claude Code, local)

- User rule revised: `Special.SHIELD_ARC` 100 degrees (20-degree gaps); tests and the enemy audit comment updated (`advanced_special_batch` 43/0 checks 45-degree inside and 60-degree gap; enemy audit 214 checks, 0 failures).
- `neon_kinds.gd` redrawn after the user's sample images: 지뢰 dark violet 3D crystal ball with two-tone gold cone spikes and drifting gold shards (gold blast range); 광선 large 3D violet crystal with a short ringed emitter cylinder facing the target, glowing bore, beam with white core and specks of light; 산탄 3D pink crystal with one heavy ringed cannon with vent slots, kicking back on a shot with a ray burst and crystal pellets with trails; 프리즘 two bevelled hexagon frames turning with the prism angle around a 3D violet crystal, with floating diamonds. New helpers `_cylinder`, `_floaters`, `_hex_frame`.
- `world.gd`: each special meteor (kind 3 and up, not bosses or hatchlings) shows its catalog name under it in its neon colour with a dark outline (the source labelled kinds 4 and up).
- Verified: theme 58/0, advanced_special_batch 43/0, special_integration 70/0; sheets `validation/20261014-neonfour-kinds.png`; game capture no errors. Crowd stress frame 29.1 ms (performance deferred by the user). Queue 22/31 (71.0%).

## 2026-10-14 KST — 지뢰, 산탄, 광선, 프리즘 unified with the cut-gem style — Claude Opus 5.5 (Claude Code, local)

- User: in the 3x3 sheet, numbers 2, 3, 4 and 8 (지뢰, 산탄, 광선, 프리즘) looked out of place; shards were fine. Cause: their bodies were the tumbling 3D crystal and their barrels a separately drawn side-view cylinder, unlike every other special kind. Now all four use `NeonCut.gem` bodies that face their target (mine: twelve-sided violet gem with golden cut-gem spikes; beam: octagonal gem; shotgun: irregular heptagon gem; prism: hexagonal centre gem), and `_cylinder` builds barrels from cut-gem blocks and an octagonal muzzle cap in the same light. Floating shards kept.
- User also asked what the centre meteor of the sheet is: 중력 렌즈 (kind 15), which the sample sheet called 소환.
- Verified: theme 58/0, special_integration 70/0; sheet `validation/20261014-neonunify-kinds.png`; game capture no errors. Queue 22/31 (71.0%).

## 2026-10-15 Claude Sonnet 5.5 — special meteor redraw + meteor collision (user request)
- scripts/ui/neon_kinds.gd: mine = black large crystal + red rotating 3D spikes; shotgun = single medium crystal + cannon; laser = round shaded ball + cannon; hatcher restored to earlier look; 소환 neon design removed (kind 15 falls back to older drawing, rules unchanged). neon_gem.gd gained optional `palette`. Sheet labels in tests/neon_dash_capture.gd.
- RULE CHANGE (user asked): scripts/core/run_state.gd `_bump_enemies` — meteors push apart and bounce; bosses, treasure, dashers, rushers excluded.
- Evidence: validation/20261015-fix9-kinds.png; enemy_combat 76/0, special_integration 70/0, enemy_logic_fixes 89/0, mixed soak 18/0. Human look/feel pending. Not verified: 소환 fallback in-game, collision feel/balance.

## 2026-10-15 Claude Sonnet 5.5 — neon special meteors, full set (user-directed visual work)
- scripts/ui/neon_kinds.gd now draws 20 kinds (6,7,8,9,10,12-26 except 11): see header of each function. neon_gem.gd gained pose/palette/taper/barrel/spin helpers; neon_specials.gd: dash crystals rebuilt as 3D solids with engraved chevrons.
- RULE CHANGES the user asked for: meteors bump each other (run_state `_bump_enemies`); dash lane/contact width = meteor's own radius (`DASH_MARGIN` 0); 연쇄 돌진 radius 24->14 (data/source_catalog.json); 분열 neon look removed (rules untouched); 소환/중력 렌즈 kind 15 drawn as black hole; comet trail drawn as one ribbon in world.gd.
- Evidence: validation/20261015-everything2.png, 20261015-everything5.gif, 20261015-warp5.gif; headless suites special_integration 70/0, enemy_combat 76/0, boss_foundation 63/0, advanced_special_batch 43/0, combat_gate 30/0. step1_verify has 29 failures that predate this work.
- Not verified: in-game feel (comet trail, teleport, bosses), human approval of every look. validation/anim/ (1.4 GB of frames) is scratch output, not committed.


## 2026-10-15 Claude Sonnet 5.5 - batch 1 of the user's 11 requests (shots, comet, split, mine, orbit, explosive, hatcher, treasure, lens)
- Shots: new `scripts/combat/muzzle.gd` mirrors the drawn barrel tips of 단발/연사/산탄/저격 (kinds 6/7/8/22); `enemy_combat.gd` (`fire`, `shot(..., origin)`) and `special_enemies.gd` `fire_sniper` now spawn the real shot at that muzzle. The drawn pellets/bolts in `neon_kinds.gd` are gone (only a muzzle flash `_flash` remains), so the animation and the bullet are the same object. All hostile shots share one look in `world.gd` (dark halo, magenta body, white core, tail; radius at least 5 drawn).
- Comet: catalog radius 23 -> 15, drawn head 1.5 -> 1.2 body; trail life 4.095 -> 8.0 s (`Special.COMET_TRAIL_LIFE`, used by emit, damage and drawing), shared cap 220 -> 900 (`TRAIL_CAP`). Bug cause found: `NeonKinds.draw_trails` built runs from the shared list in append order, so several comets interleaved and every run broke into 1-point pieces that were skipped; points are now grouped by owner first.
- Split meteor (kind 3): removed from `roll_kind` and the split-on-death code in `run_state.gd` removed. The catalog entry stays (array index), the codex hides undiscovered kinds.
- Void mine (16): `step_mine_layer` never advanced `rotation`; it now spins (`MINE_SPIN` 1.3).
- Orbit (23): the first blocked shot breaks a plate (`hit_satellite` sets it to 0, emits `satellite_break`; `world.gd` `_draw_plate_break` draws flash, ring and shards). No regeneration exists. RULE CHANGE by user request.
- Explosive (12): the six circling chunks are removed. Treasure (24): rainbow rim (`NeonGem` pose `rainbow`). Gravity lens (15): spiral arms, beads, side glows removed, fewer streaks/arcs. Hatcher (21): catalog radius 32 -> 22, body is a pointed crystal, carried shards are pointed crystals, the next one charges with a beam and sparks, a ring-and-ray burst marks each drop.
- Tests changed for the new rules: advanced_special_batch (plate breaks on one shot), comet_enemy (radius, 8 s life, cap 900), hatching_enemy (radius), phase2 (no split meteor, ordinary count excludes minions in the cap check), special_integration (no split children). New: `tests/user_batch1_test.gd` 24/0, capture `tests/batch1_capture.gd`.
- Evidence: all 42 suites run on the final tree except `tutorial_test.gd` (52 checks, 3 failures) - cause isolated, NOT from this batch: it fails with `DASH_MARGIN` 0.0 (the user's earlier 2026-10-15 dash-width rule) and passes 52/0 with 8.5; it needs a decision (adapt the test or the tutorial dasher). Official compile 126 scripts / 0 errors. Captures `validation/20261015-batch1-kinds.png`, `-game-a.png`, `-game-b.png` inspected: three comets all show trails, shots leave the barrels, one plate gone from the orbit meteor.
- Not verified: Python differentials (`compare_arcade_*.py`) were not run - `tests/Run-QuietTest.ps1` expects `../.tools/godot-4.6.3/` which does not exist on this PC (suites were run through a scratchpad copy pointing at the editor's Godot 4.6 exe); comet/hatcher/enemy audits may record new user-rule differences. No git binary on PATH here, so nothing was committed. Feel and look need the user's judgment. Still to do from the 11 requests: none - all implemented; look tuning pending.
- 2026-10-15 follow-up (user: keep the narrow dash rule, fix the tutorial): `tutorial.gd` `_spawn_dasher` now sets the practice dasher's `speed_factor` to 1.0 (full 702 px dash; with the narrow lane and a random factor as low as 0.64 the dash could end short of a player standing still). `tutorial_test.gd`: the boss check accepts extra kills (`>=`; boss attacks can spawn small meteors the pilot kills) and prints its values. `tutorial_test.gd` 52/0 with `DASH_MARGIN` 0.0. The earlier note "tutorial fails, needs a decision" is resolved.

## 2026-10-15 Claude Sonnet 5.5 - batch 2 (bullet looks, comet cap, buff orbs, mid boss phase 2, prism wave)
- Bullets: new `scripts/ui/neon_bullet.gd` with five hostile-bullet looks (0 crystal shard, 1 plasma orb, 2 neon ring, 3 star spike, 4 arrow bolt); `world.gd` uses `BULLET_STYLE` (currently 0) for every hostile shot. The user is to pick one of the five; sample sheet `validation/20261015-bullets.png` (made by `tests/bullet_samples_capture.gd`). Changing the look is one constant.
- Comets: `EnemyCombat.MAX_COMETS` 2; `roll_kind` only offers a comet while fewer than two are alive. RULE CHANGE by user request.
- Buff pickups: `Visuals.potion` replaced by `Visuals.buff_orb` (energy orb, light column, turning frames, orbiting sparks and one white symbol per buff: luck star, explosion burst, repair cross, phase ring, rapid chevrons, triple dots, pierce arrow, overcharge bolt, absorb inward arrows). Rules unchanged (drop chance, pickup).
- Mid boss phase 2 (kind 13): continuous ring 10 -> 6 shots every 1.2 s (was 0.75 s); overdrive 14 -> 8 shots every 0.7 s (was 0.38 s); pattern-2 rings 5 volleys x 17 -> 3 x 12. Constants `MID_*` in `boss_flow.gd`. RULE CHANGE by user request (bosses are easier than the source; item for P6-05). `compare_arcade_boss_*.py` NOT rerun: they may now record differences. Laser patterns untouched.
- Prism wave: `NeonKinds.prism_edge` draws each wave side as a bar of cut blue crystal facets (four lit facets per rhombus, star-facing facets bright, alternating tone), pale rim, blue neon glow and a white glint travelling along it; fades in its last second. Rules (hit, hp, speed) unchanged.
- Tests: `boss_attack_patterns_test.gd`, `boss_special_test.gd` use the new constants; `user_batch1_test.gd` also covers the comet cap. Capture `tests/batch1_capture.gd` extended (prism wave, buff orbs): `validation/20261015-batch2-game-a.png` / `-b.png` inspected.
- 2026-10-15 batch 2 revision (user): bullet = style 3 "네온 링" (`BULLET_STYLE` 2) with a brighter centre dot (pale halo, white-hot pulsing core, own bloom). Prism wave redone: it stays a hexagon, now a 3D band of six separate faces (one per side, each lit by its own facing, a depth wall under it, bright lip, sweeping glossy reflection, sky-blue glow); `NeonKinds.prism_edge(canvas, glow, edge, center, elapsed)`. Captures `validation/20261015-batch3-game-a.png`, `20261015b-bullets.png`. Suites rerun: user_batch1, theme_render, special_integration, advanced_special_batch, special_mixed_soak.
- 2026-10-15 batch 2 revision 2 (user): prism wave faces no longer overlap - each side is a mitred trapezoid (inner corners on the same spokes as the outer ones, shared seams) and `world.gd` draws two passes (all depth walls with `layer` 0, then all faces with `layer` 1). Bullet 3 (neon ring) is back to its original centre (the brighter-centre change reverted) and drawn at `BULLET_SCALE` 0.8 of the hitbox size (hitbox unchanged). Capture `validation/20261015-batch4-game-a.png`.
- 2026-10-15 prism wave spikes: the stars sticking out of every corner of the wave came from the additive bloom loop, a closed outline with sharp turns (face + depth wall); it is now a straight line along the lip only (`prism_edge`). Capture `validation/20261015-batch5-game-a.png`, enlarged `20261015-prism-zoom2.png`. The five small diamonds circling the prism body itself (`_prism`) were left as they are.

## 2026-10-15 Claude Sonnet 5.5 - batch 3: basic level-up card draw animation (user request)
- New `scripts/ui/card_view.gd` (CardView) and changes in `scripts/core/run.gd`. The ordinary level-up draw (not chest, special chest or luck roulette) now shows three face-down cards side by side; a soft STEADY halo in each card's rarity colour sits behind them (no pulsing); holding the mouse over a card (or clicking it, or its number key) turns it over fast (flip 0.32 s) with a reveal: flash, shockwave rings in the rarity gradient, rays, sparks and (tier 3+) tumbling shards, a light sweep over the face, a small shake and rising embers for the high rarities, tier 5+ get slow god-rays. Rarity colours are more vivid with a second colour (gradient face, header and rim).
- Rule change (user request): a card can be chosen once its OWN flip is done (`run._card_pickable`); the source's timed auto-reveal lock (0.3 + 0.55 x i + 1.35 s) no longer applies to the basic draw. `manual_reveals`/`card_age` (already used by the roulette) carry the state, so rebuilding the modal does not restart an animation; the transparent Button over each card keeps click, key, focus and right-click reroll. `run.reveal_card(i)`, `run.reveal_all_cards()` (tests), `run._is_basic_draw()`. Chest, special chest and roulette are unchanged.
- Tests adapted: `card_logic_fixes_test.gd` (new flow, 64/0), `boss_rewards_test.gd`, `phase1_test.gd`, `operational_ui_test.gd`, `ui_input_gate_test.gd` use `reveal_all_cards()` where they skipped the old lock. All 42 suites pass on the final tree; compile 130/0.
- Capture `tests/card_draw_capture.gd` (hidden, silent): `validation/20261015e-cards-a..e.png` inspected (forced tiers 일반 / 에픽 / 신화). Not seen: the real mouse hover in a running game, the other tiers (희귀 레어 전설 신성 스페셜), the chest/roulette/special draws are still the plain buttons.
## 2026-10-15 Claude Sonnet 5.5 - card hover emphasis and aim point (user request)
- `card_view.gd`: once all three cards are turned, the hovered card eases up to 1.16x and brightens, the other two ease down to 0.92x and darken to 45% (5/s easing, z-index raised for the hovered one); the old instant +3% on hover is gone. Whole control is scaled about its centre so glow and effects scale with it.
- New `scripts/ui/aim_point.gd` (mounted in `run.gd`): crosshair at the mouse while playing (no modal, cards, pause or end screen), system cursor hidden then; contracts for an instant when a shot leaves, red and tighter over an enemy. No rule changes; mouse still picks target and destination. Caveat: it hides the OS cursor while playing via `Input.mouse_mode`.
- Evidence: validation/20261015-hover-sheet.png, 20261015-aim-sheet.png; card_logic_fixes 64/0, operational_ui 91/0, ui_input_gate 124/0, tutorial 52/0, phase1 156/0, phase2 27/0, boss_rewards 116/0, user_batch1 27/0. Not verified: feel in a running game with a real mouse.

## 2026-10-15 Claude Sonnet 5.5 - card plate redesign (user request: sharper, new font, rarity colours)
- `card_view.gd`: chamfered plates (cuts 26/9 px, `_cut_points`) instead of rounded boxes; corner marks, inner frame, slanted rarity header, eight rarity pips (lit up to the tier), rarity name in the rarity colour, divider with a gem, owned-count as a bar of cells, SELECT hint in Orbitron; back redrawn to match. Fonts: `assets/fonts/HiKR-ExtraBold.ttf` (copied from reference/arcade, which is untouched) for rarity and card names, Orbitron-Bold for figures; description keeps the default font. Pure drawing; rules and input unchanged.
- Evidence: validation/20261015-cards-redesign.png; card_logic_fixes 64/0, operational_ui 91/0, ui_input_gate 124/0, phase1 156/0, boss_rewards 116/0.

## 2026-10-15 Claude Sonnet 5.5 - calmer card reveal, drum roll for high rarities, rarity-coloured backs (user request)
- `card_view.gd`: the turn is eased (smoothstep), lift 26->12 px, growth 16%->7%, tilt 0.07->0.03, and the post-reveal bounce is gone. Card backs are tinted by rarity (body, rim, diamond, star): 일반 steel, 희귀 green, 레어 blue, 에픽 purple, 전설 gold, 신화 red, 신성 cyan, 스페셜 yellow, richer with rarity.
- Drum roll: `CardView.SUSPENSE` = [0,0,0,0,0.9,1.3,1.7,2.1] s for 전설/신화/신성/스페셜. `run.reveal_card` now sets `manual_reveals[i] = card_age + suspense_time(tier)`, so the flip starts later; until then the card shakes to an accelerating beat, brightens, gets contracting rings and inward sparks, draws in at the last instant, then flips with the usual burst. The card can be chosen only after its flip finishes, as before. RULE-ADJACENT (timing): high rarities take up to 2.1 s longer before they can be picked.
- Evidence: validation/20261015-card-backs.png, 20261015-card-roll.png; card_logic_fixes 64/0, operational_ui 91/0, ui_input_gate 124/0, phase1 156/0, boss_rewards 116/0, user_batch1 27/0. Not verified: the feel with a real mouse and the other draws (chest, roulette, special) which keep their own flow.

## 2026-10-15 Claude Sonnet 5.5 - HUD pass: stamina and dash, screen-edge alerts, shield break (user request)
- RULE ADDITIONS (user): `run_state.gd` `stamina` (100 = five cells of 20), `try_dash` on Q (`dash` action in app.gd; Q is still "give up" inside the pause panel): costs one cell, no cooldown, 0.15 s burst of 1000 px/s along the steering direction (keys, click destination, else toward the mouse), `dash_trail` for a fading cyan trail in world.gd; refills 10/s while moving, 25/s standing still. The shield break now also emits the `shield_break` event.
- HUD: experience bar light green (#9dff7a); bar numbers nudged down 2 px to sit centred; new `stamina_bar.gd` (yellow, five cells) under the shield bar; buff icons moved 20 px down; Q dash hint in the key row (new "dash" glyph). New `edge_alert.gd`: red heartbeat edges under 35% health, cyan flicker under 25% shield, a hard flash when the shield breaks then a dull blue band that brightens as the 10 s recharge nears its end and a pulse when it is back; the shield bar itself refills slowly over the recharge (dull blue warming to cyan). Shield-break sound `assets/audio/shield-break.wav` (synthesised here: crack + falling sweep + shimmer; the source game's file was not in the project) played on the event.
- Evidence: `tests/stamina_dash_test.gd` 12/0 (dash cost, ground covered, no cooldown, five dashes, no dash under a cell, 25/s and 10/s refill, break event); phase1 156/0, card_logic_fixes 64/0, operational_ui 91/0, ui_input_gate 124/0, tutorial 52/0, boss_rewards 116/0, special_integration 70/0, enemy_combat 76/0, user_batch1 27/0.
- Not verified by eye: the edge alerts, the recharge look, the dash trail and the sound in a running game; the bar-number nudge was seen in one capture before the final 2 px value. The user asked (while gaming) that no game windows be opened, so no further captures were taken.

## 2026-10-15 Claude Sonnet 5.5 - chest removal, specials every 10 levels, rush meteor, damage and dash rebalance (user request)
- Dash: 3 cells (60), refill 5/s moving, 12.5/s idle; special card `special_dash` adds a cell (`max_stamina()`).
- Chests: treasure meteor never spawns; a fallen boss drops an experience shower (mid 1.5 level-ups, final 3) plus a claimed reward record; `chest_luck` cards removed from the catalog; chest internals remain as dead code.
- Specials: every 10th level opens one special draw (3 offered, 1 pick, `SPECIAL_PICKS := 1`); 10 new specials (한계 돌파, 광속 사격, 치명 각성, 불굴의 선체, 성벽 방벽, 질주의 숨결, 풍요의 별, 중력 수확, 시간 지연, 재생의 빛); trims: nova_engine 1.0, star_luck 2.0, celestial_luck 1.4, lucky_constellation 0.8, luck 0.6.
- Enemies: kind 11 (accelerating meteor) no longer rolled; 시공 도약 leaps 1 s after appearing; 급속 돌진체 100,000 HP, dash-style warning lane, boss-bar entry, spawns 30/25/20/15/10/5 s apart (5 s minimum); 충격파/폭발 warnings and flashes made thicker/brighter.
- Rules: base damage 7 (small meteor no longer one-shot), thinner opening waves, 연사 rate x0.8, 단발 orbiters removed; XP gems merge faster (0.35 s interval) with a new gem look.
- Tests: full headless suite (soak excluded) green; boss_rewards rewritten (19), ui_input_gate adapted (121/0). Not verified by eye: user is gaming, no windowed run was made - every new visual (lanes, rings, gem, HUD) needs the user's look.

## 2026-10-15 Claude Sonnet 5.5 - attack-power systems, new ship and shots, calmer edge alerts, five UI frames (user request)
- Cards (tier 4, cap 3): 약점 노출 (a hit marks the target 3 s, marked targets take +12%/rank) and 근접 사격 (+18%/rank within 260 px). Pool 126, catalog 140.
- Systems: combo power (+0.5% per combo, cap +25%) and dash link (+30% for 2.5 s after a dash) inside `attack_damage()`; the power orb already existed as the 과충전 buff.
- `edge_alert.gd`: nothing while the shield recharges; steady (no throb/flicker) red band at low HP, steady faint cyan band at a nearly-empty shield, one fading flash on a break.
- `Visuals.ship` and new `Visuals.player_bullet` (plasma lance) redrawn in the neon-cut look; world.gd uses them. Not eye-checked in a running game (user gaming).
- UI frames: validation/20261015-ui-frame-1..5.png and -ui-frames-sheet.png (A corners, B bottom console, C ship-ring arcs, D side rails, E chamfered plates); drawn with Pillow, not in-engine.
- Tests: new `attack_power_test` 11/0; foundation/phase2/explosive adapted; full suite (soak excluded) green.

## 2026-10-15 Claude Sonnet 5.5 - HUD layout (user choice: experience bar from frame A, vitals from B, the rest from E)
- `run.gd`: vitals (HP, shield, stamina) in a chamfered plate bottom centre; experience bar along the bottom edge with "Lv N  x / y" (level label hidden); timer, score/combo and buff/skill icons on chamfered plates (new `scripts/ui/hud_plate.gd`); buff and skill plates only show while icons exist; key hints and the boss line unchanged in place but key hints lifted 20 px. The "special chest N" notice is gone.
- Tests adapted: theme_render (layout, experience text). Not eye-checked in a running game (user gaming): plate sizes and overlaps are known only from rectangles.

## 2026-10-15 Claude Sonnet 5.5 - combo and dash damage bonuses removed (user request)
- `run_state.gd`: `combo_power()` and `dash_link` deleted; attack_damage no longer scales with combo or dash. 약점 노출 / 근접 사격 cards stay. attack_power_test 9/0, explosive_enemy 23/0, stamina_dash 12/0, card_effects 88/0.
- Direction note: the user wants a single-run deck-building roguelike for a school event (one play per person, quick turnover): cards carry synergies with each other and the deck is built from them. Design doc still to write.

## 2026-10-16 Claude Sonnet 5.5 - deck-building step 1: seven card families and synergy cards (user direction)
- New `scripts/combat/synergy.gd`: families 화염/빙결/전기/방벽/소환/흡수/체력 by card effect, set bonuses at 3 and 6 ranks, plus the rules of 13 new synergy cards (불꽃 증폭, 그을린 장갑, 불씨 전이, 동상, 빙결 파쇄, 감전 증폭, 도약 전류, 방벽 공명, 방벽 폭발, 지휘 신호, 군단 결속, 생명 수확, 강건한 몸). Hooks in run_state (attack_damage, regen, shield break, kills, contact damage), card_effects (burn, shock, summons, frost fields, brittle), enemy_combat and special_enemies (shots from burning enemies). Card faces show 〔family〕.
- Not covered: boss shots, hazards and special-enemy pulses are not reduced by 그을린 장갑 (only contact, ordinary shots, snipers).
- Design note: docs/ai/DECKBUILD_DESIGN.md. Tests: synergy_test 25/0; catalog 153, pool 139; full suite (soak excluded) green. Not eye-checked: the tag line on card faces (user gaming).

## 2026-10-16 Claude Sonnet 5.5 - deck-building step 1 (fire): attribute card lines, attribute draw, attribute window
- `scripts/core/card_lines.gd`: line data (six fire lines: 화상 피해, 화상 지속, 점화 범위, 화상 전이 범위, 소각 폭발, 화염 취약), rarity rolled inside the line, per-line limit with the shrinking offer (limit 60, have 58 -> only the smallest), five picks per line, "현재 -> 선택 시" in the description, step lines (+1..+4) supported (no fire line uses them), attribute odds (chosen +25 on a base of 5 per attribute and 40 neutral), and `draw` (group by odds, then entry; old cards keep their rarity weights, a line weighs as much as an average old card).
- `run_state.gd`: `attribute` (default 무속성), `set_attribute`, `attribute_odds`; ordinary level-up draws go through `CardLines.draw`, chests and the roulette keep the tier draw; a picked line stacks into `stats[effect]`.
- Fire rules (`synergy.gd`, `card_effects.gd`): any fire line makes shots ignite; burn damage/time scale with the lines; 점화 범위 ignites neighbours; 화상 전이 범위 and 소각 폭발 on a burning kill; 화염 취약 on hits.
- UI: `scripts/ui/attribute_panel.gd` (E toggles, open at run start, chances under each attribute); key E registered in app.gd. Old cards stay and keep their 〔family〕 marks.
- Tests: card_lines_test 30/0; phase1/phase2_followup adapted; full suite green. NOT done: the other six attributes' lines, the execute notch on enemy health bars, the P-key odds table does not yet include attributes/lines (it still shows the old tier table). Not eye-checked: the attribute window, line cards on the card faces (user gaming).

## 2026-10-16 Claude Sonnet 5.5 - attributes need a source card; 빙결탄, 감전탄; frost and lightning lines
- Rule (user): 화염/빙결/전기 (also 소환, 흡수 - my choice) stay off until a source card is owned (화염탄 = 성운 소이탄/열핵 장전, 빙결 장판 or new 빙결탄, 연쇄 번개 or new 감전탄, 드론/위성, 생체 흡수탄). Until then their card lines and modifier cards (`Synergy.MODIFIER_CARDS`) are not offered; the source cards themselves are. 방벽, 체력, 무속성 are always on. `Synergy.active/card_allowed`; fire lines no longer ignite on their own.
- New cards: 빙결탄 (a hit opens a cold zone; cooldown 0.5 s; an existing shot zone nearby is refreshed) and 감전탄 (a hit chains to 2 enemies, +1 per rank). Catalog 155, pool 141.
- New lines: 빙결 (감속량, 냉기 범위, 냉기 지속, 생성 간격 단축, 냉기 지대 수 [steps], 탄 감속, 한파) and 전기 (연쇄 적 수 [steps], 연쇄 거리, 연쇄 피해, 감전 스턴, 체력 비례 타격). Frost lines also modify the old 빙결 장판 zones; electric lines also modify the old 연쇄 번개. Stun freezes movement and fire (bosses immune); a yellow ring marks stunned enemies.
- Tests: card_lines_test 51/0 (gating, frost zones, chain, stun); full suite green. Not eye-checked: cold zone look, stun ring, the new card faces. Still open: 방벽/소환/흡수/체력 lines, execute notch, P-key odds table.

## 2026-10-16 Claude Sonnet 5.5 - foldable attribute window, special draw like the ordinary draw, treasure meteor back, 방벽 and 체력 lines
- Attribute window: always present as one header strip ("속성 · 화염 [E]") that folds and unfolds on click or E; unfolded it is a 4x2 grid under the score plate (smaller than before); choosing folds it.
- Special draw (every 10th level) now uses the ordinary face-down card draw (hover/click to flip, drum roll, same card faces; title SPECIAL CARD). `_real_chest()` separates the real chest flow; `_show_special_cards` is dead code.
- Removed: the gadget at the end of the sniper meteor's barrel; the box behind the clock.
- Treasure meteor (kind 24) spawns again every 35-50 s with a golden trail (`enemy.trail`, drawn in world.gd) and showers about 1.2 level-ups of experience (no chest). Bosses now shower 2.5 (mid) and 5 (final) level-ups.
- 방벽 lines: 보호막 최대치, 재충전 속도, 재생성 대기 단축, 방벽 공명, 방벽 무적, 반격 파동. 체력 lines: 최대 체력, 풀피 방어, 풀피 공격, 위기 방어, 피격 무적, 거목. Lines may name an `effect`/`stat` different from their id (보호막 최대치 adds to the existing shield stat).
- Tests: card_lines_test 68/0; phase2 and ui_input_gate adapted; full suite green. Not eye-checked: window, trail, special draw face-down look.

## 2026-10-16 Claude Sonnet 5.5 - perks, boss special draws, seekers, absorb lines, new odds
- Odds 25 / 3 / 57 (neutral chosen 79). Perks at levels 10/20/30 (two fixed choices; perk modal `_show_perks`, `state.perk_draw`, `apply_perk`); the level-10 special draw is gone, bosses open special draws through `queue_special_draw` (waits behind an open draw); special draw gets a light show (`CardView` fancy) and longer drum rolls (1.5 / 2.2 / 3.0 / 3.8 s).
- New: 추적 소환수 card, summon lines (8) and absorb lines (5), `Synergy.step_seekers/spawn_seeker`, execution threshold with health-bar notch, perk effects (dash invulnerability, right-click parry, boomerang bullets, split fragments, overload, pulse). Seekers and the parry ring are drawn in world.gd.
- Tests: new perk_test 40/0; card_lines 68/0; foundation/phase2/boss/ui/card_logic tests adapted (levels 10/20/30 are perk levels now; the roulette tests use levels 40/50/60); full suite green. Not eye-checked: perk window, special draw show, seekers, parry ring, execution notches.
- Not built: ships (spec pasted by the user is kept for later), 소환/흡수 are not yet in the odds table of the P key.

## 2026-10-16 Claude Sonnet 5.5 - perks replaced: 벽 반사탄, 레이저, 거울 분신
- Removed 분열탄, 과부하, 충격 펄스. Lv20 pair = 돌아오는 탄 / 벽 반사탄 (`Synergy.bounce_step`, bullets carry `bounce_left`). Lv30 pair = 레이저 (`Synergy.fire_beam`, hit-scan, 70%, procs on the first 12 targets, beams drawn from `state.beams`) / 거울 분신 (`mirror_position`, `_fire_main`, twin drawn in world.gd).
- Tests: perk_test 45/0; full suite green. Not eye-checked: beam look, twin ship, bounce feel.

## 2026-10-16 Claude Sonnet 5.5 - bounce changes
- 벽 반사탄: one bounce, +50% damage after it. 레이저: reflects off the wall once, reflected segment +50% (`Synergy.fire_beam` with `ray_exit` and `_beam_segment`). perk_test 47/0, full suite green. Not eye-checked.

## 2026-10-16 Claude Sonnet 5.5 - Lv30 pair: 레이저 / 최후의 반격; 벽 반사탄 +3 pierce
- `perk_lastword` in `hurt()` (once per run, `last_word_used`); the 거울 분신 pair entry is removed but its code remains dormant. perk_test 49/0, full suite green.

## 2026-10-16 Claude Sonnet 5.5 - ships: data table, start cards, hexagon, selection screen, saving
- New `ships.gd`, `ship_select.gd`; `RunState.apply_ship` (+ `_apply_card_effects` split out of `_apply_card`); `Visuals.ship` takes a style (colours, wing/nose/wide); the world draws the chosen ship; `App.selected_ship` / `remember_ship` (settings.json); records carry `ship`; ranking detail shows it. Details and the computed hexagons: docs/ai/SHIPS.md.
- Tests: ship_test 95/0; menu/ui/phase1/tutorial/card/operational tests adapted (start now opens the selection; start cards count as owned). Full suite green. Visual check pending in this entry's next step.

## 2026-10-16 Claude Sonnet 5.5 - eye checks (the user lifted the window ban) and fixes
- Windowed captures (tests/ship_capture.gd, feature_capture.gd, special_capture.gd, run with a timeout): ship selection for six ships, perk choice, special draw (deal, drum roll, faces), laser with reflection, seekers, cold zone, parry ring. Evidence: validation/20261016-*.png.
- Fixed from what the eyes showed: the special draw never dealt its cards (card_age did not advance for it) - now it does; the ship preview was too large and glowing; "·" and 〔〕 are missing from the menu font (list text and card tags now use "-" and [ ]); a degenerate shard polygon error in CardView at the end of a burst; the perk choice buttons got a styled plate; the selected ship button is highlighted.
- Still unlooked: the laser reflection from a corner case, the stun ring close up, the execute notch, the top HUD plates at 100% scale; they appear in the captures but small.

## 2026-10-16 Claude Sonnet 5.5 - damage indicators
- `scripts/ui/hit_numbers.gd` (model + drawing), `RunState.damaged` signal emitted by `Effects.damage` (tag: crit, burn, shock, blast, seeker, execute, block; lethal flag), crit flag plumbed through `fire_bullet` / `_fire_main` / `fire_beam`. World keeps a `HitNumbers` and a top layer (`z_index 40`). Numbers pop with a squash, rise and fade, merge per enemy within 0.32 s (bump), crits are big gold with a CRIT tag, rays and a ring, kills add a ring and shards, execute says "처형!", shields say "막힘". Orbitron font.
- Tests: hit_numbers_test 17/0, full suite green. Eye check: validation/20261016-dmg-a/b/c.png.

## 2026-10-16 Claude Sonnet 5.5 - ship attributes fixed, read-only attribute window, low-health and target-health damage lines
- Ships: 오리온 체력, 플레어 화염, 스플리터 전기 (감전탄), 타이탄 방벽, 스위프트 빙결 (빙결탄), 피어서 흡수 (생체 흡수탄); no neutral ship; the attribute window buttons are disabled (E shows the chances only).
- New lines: 위기의 힘 / 위기의 속도 (체력: more damage / fire rate the lower the health), 체력 비례 타격 and 거물 사냥 (neutral lines: a share of the target's current health, capped; more damage to high-max-health targets). Tests: card_lines 80/0, ship 108/0, full suite green. Eye check: validation/20261016b-*.png.

## 2026-10-16 Claude Sonnet 5.5 - damage that grows with health and shield
- Lines 강철 환산 (neutral: +% per 100 of max health + max shield) and 보호막 환산 (방벽: +% per 25 of max shield above 25); both in `Synergy.attack_factor`, values 2/3/4/6/8/11/15, limit 60. card_lines_test 83/0.

## 2026-10-16 Claude Sonnet 5.5 - batch 1: targeting outline, Souls-style health, boss presentation
- Target ring on the enemy the ship shoots (`state.target_id`); edge alerts steady with hysteresis (no fading); health regen 0.5/s base with +x/s notes on the bars (`hp_regen_rate`, `shield_regen_rate`).
- Souls-style health: `enemy.ghost` (white part) set in `Effects.damage`, collapsing in `step_ghosts` after 0.55 s; drawn on enemy bars and the boss bar.
- Bosses: mid boss at 120 s with exactly 3000 health, final boss exactly 15000 (`BossFlow.MID_BOSS_*`); new `BossBar` (framed plate, name, epithet, phase, white ghost, hit flash, phase diamonds, opens from the middle), `BossBanner` (arrival, PHASE, 보스 격파 cards), staged death effect, screen shake (`state.shake`), laser/telegraph/bolt effects, mid-boss shards block shots and hurt on touch (`SpecialEnemies.boss_shards`); the boss special draw and level-ups wait for the death sequence (`special_delay`).
- Enemy mix: shotgun without orbiters; shooters and specials appear earlier and more often.
- Tests adapted (unlock times, boss health, regen); suite green. Eye checks: validation/20261016-boss-*.png.

## 2026-10-16 Claude Sonnet 5.5 - batch 2: card icons, perk card draw, balance, XP gems, ship hulls, ultimate system
- Cards: `attr_icons.gd` (badge on the divider + faint animated motif per attribute, 특성 star for perks) replaces the "[화염]" text; perks use the ordinary face-down card draw with the special light show (title "특성 선택", tier label "특성").
- Balance pass: 버프 드롭률 x4, 쉴드 충전 회로 x2; trimmed 궤도 위성 (350%), 우주 폭풍 (60%), 시간 왜곡 (30%), 무한 성운 (+3 bullets, +80% rate), 은하 절대자 (+120%), 천상의 심판 vs bosses (800 / 400).
- XP: grades by value (`Visuals.xp_tier`, `xp_gem`: 5 looks from a plain stone to a rayed gold gem); the bar climbs smoothly and wraps at a level-up (`_step_xp`; headless shows real values).
- Ships: `ship_art.gd` six distinct hulls, drawn 1.3x in play; ultimate SYSTEM: `ultimates.gd` (charge 0.7/s + 1.4 per kill + 25 per boss, Space to fire, neutral placeholder effect), `ultimate_gauge.gd` left of the vitals plate, ship select shows "궁극기 - 효과는 아직 정해지지 않았습니다"; the real effects are to be decided with the user.
- Tests: ship_test 116/0; suite green apart from known random-draw flakiness (card_logic_fixes / ui_input_gate / operational_ui occasionally when the drawn card equals a start card).

## 2026-10-16 Claude Sonnet 5.5 - fixes from the user's screenshots
- Removed the dotted line in front of the sniper muzzle; ship hulls are now painted PNGs (assets/ships/ship_*.png, made by tools/make_ships.py, drawn as a textured quad with code flames; the polygon drawing stays as fallback); cards: badge smaller and the text moved down so they no longer overlap, the electric motif is now tiny flicking sparks instead of a bolt, special/perk draws get a wider gap; the perk tier label reads "특성".
- Ship pictures replaced by the ChatGPT sheet the user chose (tools/ships_from_image.py cuts them out; background removed by border flood-fill; flames are baked in).
- Ship pictures now come from the user's high-resolution images (assets/ships/originals, masters 1024, sprites 1024 with mipmaps; tools/ships_from_masters.py <folder> [size] rebuilds any size; settings.json ship_scale 0.5-2 resizes the ship on screen).

## 2026-10-16 Claude Sonnet 5.5 - ultimates, target silhouette, enemy bars, calmer shield edge
- Ultimates implemented (see ultimates.gd): 재정비 / 태양 폭발 / 번개 폭풍 / 철벽 요새 / 절대영도 (freezes enemies, shots and boss attacks) / 절대 균열 (field at the cast position: -5% max health per 0.25 s down to -50%, -25% for bosses, +1 health per enemy cut per tick). State vars `ult_*`; world draws each; tests/ultimates_test.gd 15/0.
- The target outline follows the enemy's silhouette (`NeonGem.best_rim` captured while the targeted enemy is drawn; polygon fallbacks), thick gold stroke plus a gold tint; the old ring is gone.
- New enemy health bar (`_draw_enemy_bar`): framed gauge as wide as the enemy, green/amber/red, white lost part, quarter ticks, execution notch, numbers when aimed. Shield-low and shield-break edge bands much weaker (0.055 / 0.16 alpha).

## 2026-10-16 Claude — icons, statuses, red target outline, sniper warning
- New `scripts/ui/icons.gd`: buff pickup/HUD icons (9), enemy status marks (burn/slow/stun/exposed), per-ship ultimate emblems in the gauge. Dash cooldown note, buff seconds in the HUD.
- Target outline now red with no dark stroke (no gap), glow added. Sniper warning lane/chevrons/ring, sniper shot afterimage. Shield break throws mild edge chips.
- Evidence: headless suite all exit 0; windowed capture `validation/20261016st-all.png` eye-checked. Not VERIFIED by a human (feel/readability).

## 2026-10-16 Claude — buff overhaul and ultimate casts
- Buffs: luck removed (8 left); names 폭발/수리/무적(was 위상)/가속(was 급속)/다중 사격(was 삼중)/관통/강화 사격(was 과충전)/흡수; repair heals 50%, 강화 사격 +100% damage. Internal keys unchanged.
- Pickups smaller with a soft back light; HUD timer icon: dark sweep now reaches the box corners, drawn under the glyph, frame over it, caption on a dark pill (no colour overlap).
- Ultimate casts: ship-specific 1.2 s looks (`_draw_ult_cast` in world.gd) plus screen-edge vignettes for fire/frost/storm and a guard glow.
- Evidence: all headless tests exit 0 after adapting card_effects/operational_ui/theme_render tests; windowed captures validation/20261016u-*.png, 20261016s2-all.png eye-checked (flare, splitter, pickups). Human feel check pending.

## 2026-10-16 Claude — Overwatch-style ultimate emblems, status looks on the rock
- Ultimate emblems redrawn (`Icons.draw_ult`): angular hex plate, bold white picture per ability (repair shield, sun burst, thunderhead + bolts, fortress shield, snowflake, rift), no round buff badge. Preview tool `tests/ult_icons_capture.gd`.
- Statuses: burn = rock turns red with lava cracks, soft flames/embers (triangles removed); slow = thin ice sheet with frost cracks and glints; stun = yellow arcs round the rock; exposed = red ring arcs.
- Evidence: headless suite exit 0 (card_logic_fixes is the known flaky start-card test, passes on rerun); captures validation/20261016ui.png, 20261016s3-all.png. Human feel check pending.

## 2026-10-16 Claude — single-colour ult emblems, segmented gauge, dash label gone, ship numbers
- Ult emblems are now single white pictures inside the hexagon plate (details cut out). Gauge: 20 segments (5% each), no % text; ready = all gold + a SPACE tag on a dark plate.
- Removed the "대쉬 N칸" note on the stamina bar. Ship select shows a numbers table (`Ships.stat_lines`): max HP, shield, damage, rate, bullets, pierce, move speed, dash cells, regen, shield recharge.
- Evidence: all headless tests exit 0; captures validation/20261016ui2.png, 20261016sh-select-*.png. Human check pending.

## 2026-10-16 Claude — gauge gaps even, percent tag in Orbitron
- Ult gauge segments are polygons with parallel-sided, equal-width gaps (GAP 2.4 px). The tag under the emblem shows the charge in percent in Orbitron Bold (already in assets/fonts) and becomes SPACE when ready.
- Evidence: validation/20261016ui4.png; operational_ui/theme_render/ultimates/ship tests pass.

## 2026-10-16 Claude — gauge gap 1.6 px, exact partial segment
- Gauge gap narrowed (2.4 -> 1.6 px). The last, part-charged segment is now lit by length (43% = 8 whole segments + 3/5 of the ninth) instead of by brightness. Capture validation/20261016ui5.png (43%).

## 2026-10-16 Claude — percent tag was hidden by the skill plate
- Cause: the timed-skill plate (14,632,330x58) is added after the gauge and covered x 300-344 of it, hiding the % tag whenever a timed skill existed. Skill plate/row moved up (y 544, row bottom -122); tag made bigger (54x17, 14 px). theme_render test bound adjusted (y > 540). Not reproduced with an actual skill icon in a capture (skills did not appear in the status capture); logic check only.

## 2026-10-16 Claude — painted ult emblems, timer icon, gauge tag below, tooltips
- Ult emblems are now PNGs (assets/ults, `python tools/ult_icons.py`): orion shield+cross+regen arrows, flare sun burst, splitter thundercloud+3 bolts, titan barrier dome with deflected shots (redone), swift snowflake in a time ring, piercer broken heart in a dashed field ring with plus signs (redone). Drawn inside the hex plate by `Icons.draw_ult`.
- Buff/skill timer icon: elapsed wedge filled with the buff colour (30%), glyph, white hand over the glyph, time on top; red in the last 3 s (buffs only, `urgent`).
- Ult gauge: tag (percent / SPACE, Orbitron) below the ring so it no longer hides the charge; hover tooltip (name, description, charge). Skill plate moved up (y 524) to clear the gauge. Shield "재충전" text uses HiKR and is centred on the bar.
- Not done: copying Noto Sans KR from reference/arcade (10 MB; the original game used HiKR + BMHANNA, both already in assets/fonts). Font recommendations still to be given to the user.
- Evidence: all headless tests exit 0 (theme_render bound adjusted to y > 500); captures validation/20261016h-all.png, 20261016h3.png.

## 2026-10-16 Claude — ult emblems redone after studying the Overwatch set
- Looked at all 55 Overwatch ultimate icons (wiki sheet, viewed in the in-app browser, nothing copied). Rules taken: one white silhouette filling the tile, bold signature object, detail by equal-width cut lines (13/1024), accents (sparks, rings, streaks). `tools/ult_icons.py` rebuilt: orion winged shield+cross+halo, flare curling-flame sun, splitter jagged storm cloud+3 bolts, titan riveted tower shield with castle top+gate+barrier arcs, swift snowflake with a clock heart, piercer shattered disc with cracks and inflowing spiral arrows. All within radius ~474/512; drawn at r*1.85 in the hex plate.
- Evidence: all tests exit 0 (card_logic_fixes is the known flaky one, passes on rerun); validation/20261016o2.png. Human check of readability pending.

## 2026-10-16 Claude — ult emblems made literal (no castle)
- User: no fortress structures, more intuitive, keep the detail. orion = shield+cross with two circling repair arrows; flare = sun with long rays and a flame heart; splitter = storm cloud+3 bolts (kept); titan = big honeycomb-cell shield with a barrier arc (castle removed); swift = snowflake with clock heart (kept); piercer = jagged dimensional rift in a ground-field ellipse with hearts rising. Evidence: validation/20261016p.png, tests exit 0.

## 2026-10-16 Claude — flare emblem simplified, accents trimmed
- User: explosion icon was too much and lacked character. flare = one jagged blast with a bold flame cut out and a smaller flame inside; sparks removed from orion/splitter, piercer down to two hearts. Evidence: validation/20261016q.png. Only PNG assets changed.

## 2026-10-16 Claude — splitter/orion/piercer emblem fixes
- splitter: smooth cloud base, no black outline or vein over the bolts (bolts no longer overlap anything). orion: cross reduced (half-width 70 -> ~104 span). piercer: six tapering life streams curling in from small cores into a central heart (life drain). Evidence: validation/20261016r.png, 20261016s.png. Only PNG assets and tools/ult_icons.py changed.

## 2026-10-16 Claude — boss 1 redo, outline fixes, no start cards, amplified meteors
- 성간 파쇄자: boss shots drawn like every other shot (no trail/halo); always 3 crystal shards (rules `boss_shards` and picture), no flame trails; the core is now a modelled faceted crystal lit from within; phase 2 is an animated evolution (`evo`/`surge` from `phase_flash` 1.5 s: bigger, crimson, spikes, flare arcs, shock rings, white flash). Captures: validation/20261016e-*.png.
- 종말의 관측자: eye redrawn as a light (smooth gradient body, soft red bloom, tapering streaks, flicker). validation/20261016h-1.png.
- Target outline: crystal-silhouette capture is used only for single-crystal meteors; special kinds and bosses get a blob hugging their size (the old code grabbed the biggest orbiting shard/part). Outline colour per ship (`Ships.OUTLINE`).
- Boss bar no longer keeps the epithet (e.g. "거대한 파쇄의 별") through the fight; the "banner repeating" could not be reproduced in a 10 s window test, so the persistent epithet text was the only candidate. Asked the user.
- Start cards removed: their stats are folded into each ship's `mods` (ships.gd), `cards` is []; ship select shows no start cards. ship_test adapted (97 checks).
- Amplified (증폭) meteors: crimson crystal/palette/rim, wash, embers, crimson flash (world.gd BUFFED, neon_kinds draw). Bosses keep their own picture under status effects (icons only).
- Fonts: copied NotoSansKR-VF / NotoSerifKR-VF from reference/arcade to assets/fonts (HiKR and BMHANNA were already there). Someone added Pretendard and switched UI fonts (run.gd, world.gd, card_view, main_menu, theme_render_test) during this session; I left those edits alone. NOTE: with Pretendard-Medium as the run UI font, tests/ui_input_gate_test.gd fails 2 checks ("badge report is on screen", "statistics tab ... on screen") - passes 125/125 with BMHANNAPro. Needs a layout/font-size decision by the font owner.
- Evidence: all other tests exit 0 (ui_input_gate as above). Human feel check pending.

## 2026-10-16 Claude — ornate boss bars, harder charges, corner sweeps, lethal rush
- Boss bar (`scripts/ui/boss_bar.gd`) redrawn after the reference boss-bar packs the user sent: steel groove with ticks, centrepiece over it (crystal gem for 성간 파쇄자 with shards along the groove; horned socket + eye + bat wings for 종말의 관측자; blades for 급속 돌진체), name and phase over the groove. `style` is set in run.gd. Vector drawing, not pixel art (user: pixel not required).
- Boss charges: mid boss 570/850 -> 880/1300, final boss 680 -> 1050; screen shake at the start and while charging.
- Final boss pattern 5 (cycle is now 6): corner sweeps (`BossFlow.start_corner_sweeps/step_corner_sweeps`, `state.corner_sweeps`, drawn by world.gd `_draw_corner_sweeps`): bottom corners first, 2/3/4 corners by phase; 1.4 s warning band, a rush body crosses (kills on touch), then the wiped corner is a danger zone for 3.2 s.
- 급속 돌진체 and sweeps are lethal: `hurt(amount, lethal := true)` skips the shield and sets damage to current HP; invincible time (also dash i-frames), 무적 charges and the 철벽 요새 ult still stop it. tests/lethal_rush_test.gd (8 checks). Adapted tests: boss_attack_patterns (speeds), special_integration (rush now kills), boss_integration and special_mixed_soak (fixtures run invincible).
- Fonts the user listed in Downloads (RiaSans, DungGeunMo, VITRO, bithumb gothic, The Jamsil, KkakdugiDrafting, 에이투지체) are reference only for now; nothing installed or used.
- Known open: tests/ui_input_gate_test.gd fails 2 checks with the Pretendard UI font (see earlier entry).
- Evidence: captures validation/20261016j/k (bars), 20261016m (sweeps). Human feel check pending.

## 2026-10-16 Claude — big batch after the boss-bar round
- Boss title replaying at every skill: `boss_special.gd` emitted "boss" (the arrival event) at each skill cast; now "boss_skill". The epithet-on-bar removal from the previous round was not the cause.
- 급속 돌진체 renamed 절단자 everywhere (catalog, code, tests). It may leave the screen; its bar was already there (style "rush").
- Containment: `run_state._contain_enemies` holds every enemy/boss inside the playfield once it has entered (flag `entered`); exempt: treasure (24) and 절단자 (26). Bounces off the edge.
- Damage numbers: new tags frost/summon, tags added at storm/orbit/nova/freeze/shatter/explosion/barrier/judgment call sites; hit_numbers keeps a carry so per-frame DoT ticks (burn, storm, orbit) add up and show.
- Sniper shot: long tapered streak with bright core, afterimages and glow.
- 흡수 코어 (final boss pattern): modelled crystal (NeonGem) with turning arcs, inflowing streams, a beam with flowing beads to the boss and a hexagon shield on the boss (`_draw_absorb_core`).
- Boss bar: wings/end blades now root at the steel frame end (were floating); name in VITRO Core.
- Fonts: Pretendard dropped from use (files kept). New `scripts/ui/fonts.gd`: 에이투지체 Medium/Bold wrapped in FontVariation (-2/-2 spacing, the font is 24 px tall vs 20 for BM한나) for UI and field labels; VITRO Core for boss names/banner; card titles A2Z Bold; Orbitron numbers. Copied from Downloads into assets/fonts: A2Z-Medium/Bold, VITRO-Core/Pride (RiaSans, DungGeunMo, Jamsil etc. not installed). Default UI size 19.
- 특성 cards: blue with violet (PERK_COLOR/PERK_SECOND), draw show stays in blue-violet hues; no longer the pink of 스페셜.
- Amplifier (증폭): crimson recolour of buffed meteors earlier; now a field with dashed ring, motes and closing spokes, a wave + rays on cast, a beam from the amplifier to each empowered meteor with embers and rising chevrons (`enemy_buff` effect now carries the amplifier position in `to`).
- Boss menace: `_draw_boss_menace` tints the background and presses coloured light in from the edges (grows per phase, breathes, faster while charging), hard flash + edge streaks at a phase change.
- Bullet-count cards in stages: 쌍열 포신 (전설) -> 삼열 포신 (신화, requires the first) -> 사열 포신 (신성, requires the second); `requires` field in the catalog honoured by `CardRules.available`. Catalog now 157 upgrades; tests adapted.
- 맥동 성핵 (kind 18) draws in a fixed pose (no 3D tumbling).
- Display settings: main menu button "화면 설정": 1280x720 / 1600x900 / 1920x1080 / 2560x1440 (only those that fit the screen) + full screen; saved as settings.json "resolution"; applied at start. tests/display_settings_test.gd.
- Found while testing: the transparent click button of a level-up card stretched to its text width and overlapped its neighbours (run.gd `clip_text = true` fixes it); this was the cause of the flaky "three level-up cards on screen" check.
- Mid-boss difficulty: user says it feels like normal escalation (special enemies appear), so nothing changed.
- Evidence: all headless tests exit 0 (new: user_batch_1016b 11, display_settings 10); captures validation/20261016n-*.png (rusher bar, absorbing core, menace). Human feel check pending.

## 2026-10-17 Claude — late batch (all headless; no windows were opened for the second half)
- Target outline / hit flash: crystals drawn while `capture` is on are collected in `NeonGem.captured` and `NeonCut.captured`; a special kind or boss gets the hull of the crystals on its body (world.gd `_drawn_hull`), a single crystal keeps its exact rim. The same shape is filled white for a moment when the meteor is hit (hit_glow). The flash was eyeballed once (gem, 폭발, 맥동 성핵 go white); the hull outline of special kinds was NOT eyeballed - the user then asked for no more windows. Please look at 단발/연사/보스 when aimed.
- Comet trail: a trail without its comet now tapers to a point (neon_kinds.draw_trails). Not eyeballed.
- After the final boss falls living enemies stop growing (`_scale_enemy_health` returns when surge_time >= 0); later spawns use the time at spawn.
- 절단자: max 3 alive (`BossFlow.MAX_RUSHERS`), a bar each (run.gd `rush_bars`). Final boss 30000 HP.
- Laser + several shots already fires one beam per shot (test added). The final boss's turning beams switch off while it winds up or charges and for 0.9 s after (`h.pause`), drawn as a faint dashed line.
- Ships: each has its own bullet speed (velocity mod: orion 0, flare -10%, splitter +20%, titan -20%, swift +35%, piercer +55%). Orion (+22% damage, +45 HP, regen +1.2, shield +15, shield regen +0.6) and titan (+10% damage, +140 HP, shield +60, shield regen +1.4, regen +2) buffed; hexagon totals orion 45.1, titan 42.1 vs 36-41 for the others.
- Odds: other attributes 2% each (neutral 63%); card rarity weights 전설 42, 신화 7, 신성 5 (about 0.5%); level-up needs 1.2x the xp (next_xp 108 at level 1).
- HUD: a running ultimate and the player's burn show as timer icons with a hover tooltip. New 특전 tab in the pause panel lists every perk pair from the start. Card reveal times cut (CARD_REVEAL 0.9 s, special 0.6 s, drum rolls ~40% shorter).
- Tests adapted: boss_foundation (30000), card_lines (2%/63/86), card_logic_fixes (0.9 s), combat_parity (growth rules), operational_ui and ui_input_gate (ten tabs), perk (drum roll), phase1 (xp 108/129), phase2 and phase2_followup (card count and new golden probabilities). New: tests/user_batch_1016c_test.gd (15 checks).
- Memory: the user now wants headless only again (no windowed Godot).

## 2026-10-17 Claude — outline on the rim, longer flash, no XP from summons, comet ghost head, five enemy health bars (headless only)
- Outline and white hit flash now lie exactly on the meteor's own rim: world.gd `_drawn_polys` collects every crystal rim drawn (NeonGem.captured / NeonCut.captured, orbiting parts excluded by reach) and `_draw_target_outline` draws only the outer edges of that union (edges inside another crystal are skipped); flat-polygon kinds use their polygon. Flash lasts FLASH_TIME 0.24 s (was 0.10).
- Summoned meteors drop no experience: `_drop_gem` returns for hatchlings, time summons (`summoned`) and `boss_summoned`.
- Comet death: the earlier taper hack is gone. The world keeps a ghost head at the comet's last position that shrinks to nothing in 0.5 s (`comet_ghosts`, `fades` argument of `NeonKinds.draw_trails`), so the trail narrows smoothly without any sudden change.
- Enemy health bars: `scripts/ui/enemy_bars.gd` has five looks (롤, 금속, 네온, 크리스탈, 가시), divisions per 10 health, larger per 100, heavy per 1000 (unit grows by tens when too dense for 3 px). Chosen in 화면 설정 (gallery of the five samples, `bar_preview.gd`), saved as settings.json "enemy_bar". Default 0.
- Nothing here was seen in a window (the user asked for no Godot windows). Tests: user_batch_1017 (9 checks); theme_render adapted to the longer flash.

## 2026-10-17 Claude — checked by eye in an off-screen window
- User: "너가 확인해". Method (also in memory): `godot --path . --position 9000,9000 --resolution 1280x720 --audio-driver Dummy --disable-vsync -s tests/verify_*_capture.gd -- <prefix>`; nothing appears on the user's screen. Scripts: tests/verify_1017_capture.gd (outlines, five bars, boss flash/outline), verify_gallery_capture.gd (settings gallery), verify_comet_capture.gd.
- Seen and fixed: the game's mouse retargets the aimed meteor (spawn one at a time in captures). Special kinds fit their rim; a boss's heap was not captured (the `_cluster` stones), so only its core got an outline - `_cluster` now feeds NeonCut.captured; the outline now follows each stone's outer edge. Enemy bars were tiny and only showed the 100 divisions: width radius*3.9 (80-190 px), height 11, MIN_GAP 1.8 px, so a ~600 HP meteor shows 10-unit ticks and 100-unit dividers. Comet death: the ghost head now keeps flying on (0.3 x velocity) and thins over 0.4 s, giving a short point instead of a flat end.
- Settings gallery of five bar looks verified; bar preview height 13.

## 2026-10-17 Claude — outline misfits (저격/산탄/광선), perk window with icons
- User picked bar look 1 (롤, the default). Two (really three) outlines did not fit: 저격 (22), 산탄 (8), 광선 (9). Cause: those kinds also have an entry in the old flat `Special.OUTLINES` table, and the shaped-kind branch used that table's polygon instead of what was drawn; and `NeonGem.draw` only captured a crystal when its edge walk succeeded (stretched/pointed bodies fail). Fix: a neon-drawn kind always follows the captured polygons; `NeonGem.draw` captures the convex hull of the projected corners (exact for a convex crystal, also stretched/pointed ones). Seen fitting in an off-screen capture.
- Perk (특전) window: `scripts/ui/perk_panel.gd`, under the attribute window (follows its height), fold/unfold by click or F (`perk_panel` action), three rows Lv.10/20/30 with the two perks as icon buttons: chosen = glowing blue-violet, the sibling not taken = dim, level not reached = locked/dim; hover shows name + description; header "특전 - n / 3 [F]". Icons: `tools/perk_icons.py` -> assets/perks/perk_*.png (dash, parry, boomerang, bounce, laser, lastword), one bold white silhouette each. Eyeballed in the off-screen capture tests/verify_perks_capture.gd.
- Tests: user_batch_1017 now 19 checks (panel position/fold, six slots, icons, tooltip).

## 2026-10-18 Claude — every outline checked, system pointer, game-drawn hover text (off-screen captures)
- All kinds looked at one by one (tests/verify_allkinds_capture.gd, the ship set to the green splitter so the outline stands out, shots off with `fire_timer`): fixed 돌진/연쇄 돌진 (`_drawn_shape`: a kite from the dash crystal's own numbers - the old OUTLINES table polygon was smaller and misplaced) and the prism (hexagon frame, radius body*1.5). The rest follow their crystals (hull of the projected corners / `_cluster` stones). Not seen: 절단자 (it flies away in the fixture; its crystal is a stretched NeonGem body so the hull rule applies), the 공허 지뢰's and 맥동 성핵's spikes are not part of the outline on purpose.
- Pointer: the custom crosshair is off (`AimPoint.USE_CROSSHAIR := false`), the ordinary system cursor is always shown, which is above every window. (The reference game hides the cursor and has no crosshair either; the user asked for the original pointer.)
- Hover text: `scripts/ui/hover_tip.gd` in the App autoload's CanvasLayer 128 (above everything, menus too): shows the hovered control's `tooltip_text` at once beside the pointer, and the name / effect / seconds left of a buff lying on the field when the pointer is within 36 px. The engine tooltip is switched off by `gui/timers/tooltip_delay_sec=3600` in project.godot ([gui] section; ConfigFile comments are `;`, not `#`). Perk slots, ultimate icons, buff icons, the ultimate gauge, skill icons and the ship-select hexagon all use it.
- Tests: user_batch_1017 23 checks (field buff hover text, engine tooltip off, crosshair off). Captures: verify_hover_capture.gd (synthetic mouse motion: the viewport's get_mouse_position lags behind in that fixture, in the real game it does not).

## 2026-10-18 Claude — ESC panel redesigned (off-screen captures of every tab)
- `scripts/ui/panel_backdrop.gd` (hexagon lattice, light sweep, title glow, vignette, corner brackets; added behind the column by `PanelView.set_backdrop`, hidden by `run._clear_modal` for non-panel modals, shown for the give-up confirmation) and `scripts/ui/panel_heading.gd` (VITRO title with a glowing rule and diamond).
- `scripts/ui/panel_view.gd`: tab chips (glow when selected), first tab = six run tiles (time, level, score, kills, combo, hull) + key legend chips instead of the hint text (`PauseSummary`), stats as striped name/value rows (Orbitron values), card lists with a bar in the rarity colour (dim while none owned), other tabs one Label per line (headings / indented sub rows / spacers; METEORS stays one Label for its tests), framed scroll with a styled scrollbar, glowing action buttons (`PanelView.style_action`, also used by the give-up confirmation, whose title is red). Node structure unchanged (modal_column keeps 4 children; PanelTabs / PanelScroll / MeteorCodexScroll / CardCatalogScroll / PanelActions).
- The main menu codex uses the same view, so it got the same look. Capture: `tests/verify_panel_capture.gd` (all ten tabs + give-up). Not looked at: the menu codex on screen, the panel at other resolutions.

## 2026-10-18 Claude — codex pages (meteor / card / buff lists with a page, odds as bars), three tabs removed
- Tabs: `Info.TABS` is now 일시정지, 현재 스탯, 보유 강화, 강화 도감, 운석 도감, 버프 도감, 뽑기 확률 (콤보, 배지 도감, 특전 tabs removed; `Info.combo_lines/badge_lines/perk_lines` stay as plain line builders for the tests; constants COMBO/BADGES/PERKS are gone). The F-key in-game perk window is untouched.
- `scripts/ui/codex_book.gd` (list left, page right; selection by click or keyboard focus; `select_id`, `page_text`): meteors show names only ("???" until killed; the removed split 3 and accelerating 11 meteors are not listed), the page has a slowly turning picture, real numbers (체력 as spawned: bosses 3000/30000, 절단자 100000, others hp x 0.271; 속도 x 0.924; 접촉 피해; 점수) and the skills (`scripts/ui/codex_data.gd`, bosses read `BossFlow.codex_lines`). Cards: common = one grey bar and the name, higher rarities a thicker bar in the rarity colour, their name tinted and the rarity word on the right; the page has rarity and attribute chips, stage pips n/cap and the effect. Buffs: coloured names, the orb (`buff_preview.gd`) and the effect. 
- `scripts/ui/meteor_preview.gd`: the game's own `world.gd` drawing bound to a throw-away `State` holding one meteor, in a SubViewport (new `World.preview` flag: no names, no boss tint). A parent `stage` node does the placing and zoom because World resets its own position every frame. World is loaded with `load()` at run time (a script compiled before the autoloads exist cannot name `App`).
- `scripts/ui/rich.gd`: coloured text (numbers+units gold, `*word*` bold cyan, `~word~` bold red) and a word joiner between Korean syllables, because a RichTextLabel otherwise breaks words in the middle (tests strip U+2060). `scripts/ui/odds_bar.gd` + `PanelView._odds`: rarity bars on the left, attribute bars on the right.
- Removed texts: "카드 수치·중첩 제한은 원본 카탈로그 기준" (card screens) and the odds line about "소스 카드".
- Tests adapted (operational_ui, ui_input_gate, boss_codex_music, boss_foundation, user_batch_1016c; `fits` ignores buttons held in a scroll list); new tests/codex_book_test.gd (24 checks). Captures: tests/verify_panel_capture.gd (validation/20261018-cx-*.png).

## 2026-10-18 Claude — main menu, leaderboard, ship selection and display settings redesigned
- Fonts: nothing falls back to the engine font any more. `Fonts.make_theme(size)` (A2Z body) is the theme of the menu, the ranking and the ship selection; titles use VITRO-Core (`panel_heading.gd`, ship select title), numbers Orbitron, bold UI text A2Z-Bold.
- `scripts/ui/menu_button.gd` (`PlateButton` in the scripts): a button drawn by hand - dark plate with two chamfered corners, a bar on the left, the name in A2Z-Bold, "name / KEY" shows the key as a small cap, breathing glow when hovered/focused (`primary` = the big filled entry, `centred`, `colour`). `text` stays the words; the engine's own text drawing is switched off. Do not set `custom_minimum_size` in its `_init` (the stale minimum clamped later `size` assignments).
- Main menu: the console backdrop (`panel_backdrop.gd`), the logo, a rule, the six entries as plate buttons; the texts "GODOT / 1회차 기반 구축" and "1회차 최소 플레이 루프" are removed (only "F11 전체 화면" stays). Display settings: display-font titles, plate buttons (`_title` helper).
- Leaderboard (`ranking.gd`, `rank_row.gd`): backdrop, title, tab chips, a framed list whose rows are hand-drawn (`RankRow`: place numerals, gold/silver/bronze podium, entry number small + name bold, record in gold with digits in Orbitron, grade medal, "#order" for gold), detail page with four tiles and medal rows (badges) or striped rows (statistics). All APIs and the buttons' `text` are unchanged (`row_buttons`, `row_text`, `detail_lines`, admin buttons "이름 수정"/"삭제"/"삭제 / ENTER"/"취소 / ESC").
- Ship selection: backdrop, VITRO title with a rule, ship list as plate buttons (the role as the key cap, the ship's neon colour), plate Back/Launch (`launch_button` primary), gold numbers.
- Checked off-screen with tests/verify_menu_capture.gd (validation/20261018-mn4-*.png).

## 2026-10-18 Claude — menu without codex/tutorial, settings in the ESC panel, windowless captures
- Main menu: the 도감 and 튜토리얼 entries and their keys (H, ESC, T) and code (`open_codex`, `start_tutorial`, the menu's PanelView hosting) are gone. The tutorial run code (`Tutorial`, `App.tutorial_mode`) stays but nothing in the UI starts it any more; delete it too if the user wants. `tests/verify_menu_codex_capture.gd` removed.
- ESC panel: new last tab "화면 설정" (`Info.SETTINGS`, 8 tabs): window sizes, full screen and the enemy bar looks. `scripts/ui/display_settings.gd` holds the shared parts (`resolution_buttons`, `bar_gallery`; reaches `App` at run time) used by the panel and the menu's display screen (names Resolution_i / FullScreen / Back / BarStyle_i unchanged). After a size choice the panel rebuilds its tab.
- Captures without any window: `--no-window` (Windows) renders the viewport fine and cannot take focus from the user's game; documented in TEST_PROTOCOL.md section 9 and the memory note. Tests adapted (operational_ui, tutorial, ui_input_gate, codex_book).

## 2026-10-18 Claude — report/entry redesign, perk texts, sound tab, 960x540, export preset, showier death
- Modal screens: `scripts/ui/report_style.gd` (heading with an English tag, tiles, chips, medal badge rows, striped stat groups, entry field, step pills, plate buttons) used by the mission report ("임무 결과"), the record entry ("기록 입력" with 학번/이름 steps), the give-up confirmation and the card screens' titles. `run._clear_modal` makes the overlay opaque (0.9 on the card screens) so the HUD no longer shines through, and resets the column separation (the report uses 10). `BadgeList` is now a VBox of rows and `StatGroups` an HBox of four columns (tests read `result_badge_lines()` and the texts of the rows). `scripts/ui/medal.gd` shared with the leaderboard.
- Card screens: titles Korean with an English tag (레벨 업 / 특전 선택 / 스페셜 카드 / 보물 상자 / 행운 추첨 ×10); the help text lists the keys of the cards really on offer (1 / 2 for the perk draw, it said 1 / 2 / 3). The dead `_show_perks` / `_show_special_cards` were removed. The chest UI is unreachable (chests are gone) and was left alone.
- Sound: `App.music_volume/sfx_volume` (settings.json), buses "Music" and "SFX" created in `App._ensure_buses`, the run's players routed to them; new last tab "소리 설정" (`Info.SOUND`, 9 tabs) with two `volume_bar.gd` bars and - / + plate buttons (the arrow keys switch tabs); a short hit sound answers an effects change. Window size 960x540 added at the END of `App.RESOLUTIONS` (saved indexes unchanged), the menus list sizes smallest first.
- Death: `death_overlay.gd` (white flash, red edge light, scanlines, flare line, the title "전투기 격추" glitching in letter by letter with a colour split, a blinking "S I G N A L  L O S T" tag), `world._draw_ship_death` (core flash, four shock rings, chain of small blasts, 18 hull shards, 56 sparks, embers, haze; the ship is whole only 0.1 s), a hard shake (`shake.emit(11, 1)`). Frames: validation/20261018-dt-t*.png (tests/verify_death_capture.gd).
- Export: `export_presets.cfg` (Windows Desktop, embedded pck, tests/validation/docs/reference excluded, output build/Stellaria.exe; `build/` ignored). `--export-release` stops with "no export templates" for 4.6.3 (expected path `..\.tools\godot-4.6.3\editor_data\export_templates\4.6.3.stable\windows_*_x86_64.exe`): the templates need to be installed (editor: Manage Export Templates) before a build can be made.
- Tests: new tests/sound_death_test.gd (11); operational_ui, ui_input_gate, event_flow, codex_book, user_batch_1016c adapted.

## 2026-10-18 Claude — meteor visuals batch (user list with pictures), sound in detail, top of the field, shock wave, cutter trail
- Outlines: the cannon barrels of the shooters (단발/연사/산탄/레이저/저격) are part of the captured shape now (`NeonGem.captured_barrels`, hull of every barrel prism drawn while capturing, taken into `World._drawn_polys` at 3.2x the reach); every other kind was looked at again and fits its crystals. 
- Looks (`neon_kinds.gd`): 맥동 성핵 turns in 3D again (the 2026-10-16 "flat picture" rule is reversed on request; `step_pulse_core` now advances `rotation`); the orbit shield is a slanted armour plate with an energy channel, travelling data pulses, notches and end lamps and no line across its middle; the 폭발 meteor's fissures lie on the crystal (0.80 of its ball), thin out toward the edge instead of vanishing, and sparks circle it with embers leaving; 공허 지뢰 spikes are opaque (`_spike(..., opaque)` fills the whole silhouette first); the comet's white heart is gone; 성간 파쇄자: the flat discs under the stones are replaced by `_radiance` (a soft fan, turning light shafts and a pool of glows), the stones are amethyst and a faceted violet jewel with glints sits in the middle of the setting; 종말의 관측자: the almond eye is now a round glowing eyeball (magenta rim, pink iris with fibres, black vertical slit, glassy highlight, nine dark tendrils over its edge) after the reference picture; 절단자: a smooth three-layer ribbon trail (`push_rush_trail` keeps its last 0.7 s in `enemy.rush_trail`, `_rush_trail` draws it, fading by time) and sparks, replacing the short streak lines.
- Rules: the 충격파 meteor sends two waves per attack, 1 s apart, each lasting 1.4 s (`WAVE_DURATION`, `WAVE_GAP`, `emit_wave`, per-wave `speed`), so two overlap for 0.4 s; the field now starts at y = 22 (`BOUNDS`, `App.PLAY_RECT`; it was 95) so the ship reaches the top; the gravity lens is named 블랙홀 in `data/source_catalog.json`.
- Codex: meteors in the order they appear in a run (`CodexData.APPEARANCE`), previews drawn into a viewport 3x the shown size (sharp on a big window; Godot cannot play GIF, so no GIF files), every meteor zoomed to the body size of the ordinary one (`FIT`, `BOOST`), the name under the buff orb is gone (`draw_pickup(..., with_label)`).
- Settings: the enemy bar is look 1 for good (no choice, no gallery; `App.enemy_bar_style` stays 0), the sound tab has seven kinds (master, music, shot, hit, enemy, shield, ambient) each with its own bus, volume bar, - / + and an on/off switch (`App.SOUND_KEYS`, `volumes`, `muted`, settings.json), medals carry a star and no letters.
- Tests: new tests/user_batch_1018_test.gd (13), sound_death_test (19) rewritten for the seven kinds, others adapted. Captures: verify_rush_capture.gd, verify_allkinds_capture.gd (ship parked at 260,600 so shooters aim).

## 2026-10-18 Claude — WIP checkpoint: fonts, HUD, menu background, rules, model fixes (tests NOT all green)
- Fonts installed (assets/fonts, Korean-capable files only, unused weights deleted): IBM Plex Sans KR Medium/Bold (body, `Fonts.ui/ui_bold`), Black Han Sans (titles, `Fonts.title`), Gmarket Sans Bold (buttons/card names, `Fonts.button`), Audiowide (tags/key caps, `Fonts.tag`), Orbitron (numbers). Text sharpness: the .import files of these fonts use hinting=2 (full) and subpixel_positioning=0, and `gui/theme/default_font_subpixel_positioning=0` (user complaint: the HUD clock looked soft).
- HUD: health/shield as slanted segments, 20 points per segment and a heavy divider per 100 (`seg_bar.gd`); thin green experience bar with a square level tab and no numbers (`xp_bar.gd`); parry timer chip (`parry_chip.gd`); the control-key row (and its pause button) removed; perk text line removed. Enemy bars: unit 5 / tall divider 50 / heavy 500. Menu: nebula picture background (`nebula_backdrop.gd`, `assets/theme/menu_background.png`), filler lines removed on menu, panels, ship select, ranking, report.
- Rules: every experience orb gives x0.7 (`XP_SCALE`), experience cards -40 % (catalog + `card_rules.gd` text), cutter dashes again 2 s after a dash (`RUSH_COOLDOWN`), shock-wave *attack* rules restored to the original (only the meteor's ripple picture changed: ripples stay visible while two overlap), the laser meteor's orbiting satellites removed, observer: eight plates with 10,000 health each that stop only shots passing through them (`eye_plate_*`, `plates`), comet death leaves a tapering trail (`comet_death`, ghost-head code removed).
- Models: 폭발 = tapered spikes and cracks as per-face geometry (`_face_cracks`), no sparks; 성간 파쇄자 = halo behind, sharp upright jewel under the stones, stones shrink in and out smoothly (no popping); observer: constant pupil; black hole: banking, breathing disc, near side bigger; codex previews: ship hidden, zoom table measured to equal lit area (`ZOOM`, tests/measure_preview.gd).
- KNOWN FAILING TESTS (stopped here because of the user's usage limit): phase1_test (orb fixture 108 xp is now 0.7x, needs 155), theme_render_test and ui_input_gate_test and tutorial_test (they use the removed HUD key row / PauseButton / old experience bar), death_sequence_test fixed in code but not re-run, card_logic_fixes_test edited not re-run. Not yet done from the user's list: outline sheet of every meteor, tests for the new rules.

## 2026-10-18 Claude — closing the list: tests green, outlines checked, clean-ups
- Full headless suite green again (59 files incl. user_batch_1018 with 18 checks: plates, comet taper, xp rules, hover tip hidden while paused). Hover tip: field-buff text is hidden while paused / a panel or card screen covers the field. `Button` font = Gmarket Bold in every theme (`Fonts.make_theme`, run theme).
- Pause: one small PauseButton (40 px, bottom right) is kept for the mouse; the rest of the key row stays removed.
- Outlines: contact sheet of 24 kinds (validation/20261018-outline-sheet.png) fits their bodies; 절단자 got its own `_drawn_shape` (arrowhead with the V cut, checked in validation/20261018-ro-crop.png).
- Clean-up: unused fonts removed (Noto Sans/Serif KR 21 MB, HiKR, Pretendard Bold/SemiBold, Orbitron Medium); old captures before 2026-10-17 removed from the tree (kept in git history), new ones of 10-17/18 are git-ignored.
- Not done: export (no templates installed), boss pattern redesign (to be discussed: current patterns are listed in the final report of this session).

## 2026-10-20 Claude — boss redesign planned (no code)
- User picked elements from a pattern survey (souls-likes, bullet hells, raid games) and asked for a free plan. Written to `docs/ai/BOSS_DESIGN.md`: weighted pattern transitions (x2.5 chain bonus, no repeats, heavy -> light), pattern library P01-P10 (mid) and F01-F24 (final), mid boss two phases (same patterns stronger + new ones), final boss two health bars (14,000 + 16,000) with four phases and a transformation, healing crystals after the second bar (5 crystals, 5 % of max health per 2 s each, 10 s, health from recent DPS x 1.6 so the best case heals about 50 %), boss-bar skin per phase, work order W1-W8.
- Nothing implemented; five open questions are listed at the end of the document. Card weights per card power (previous discussion) are unanswered.

## 2026-10-20 Claude (Sonnet 5.5) — boss plan v2 and Opus build prompt (still no code)
- User confirmed: health 15,000 + 15,000, crystal heal per crystal, defaults for the rest, then asked for: an attack animation per pattern, earlier patterns stronger in later phases, fewer overlapping patterns, a GIF per pattern, and the whole thing handed to Opus as md/prompt. Not building (user corrected an early wording slip).
- `docs/ai/BOSS_DESIGN.md` v2: 34 patterns merged to 20, shared phase-up rules (shorter telegraph, wider range, more bullets, colour ramp, stronger shake), per-pattern animation notes, GIF procedure (frame capture with --no-window, Python assembles), work order W1-W9.
- `docs/ai/BOSS_BUILD_PROMPT.md`: the paste-in prompt for Opus plus the current-code facts.

## 2026-10-20 KST — Boss redesign W1: pattern table, selection engine, phase-up scaling — Claude Opus 5.5 (Claude Code, local)

- Per `docs/ai/BOSS_BUILD_PROMPT.md` and `BOSS_DESIGN.md` v2. New `scripts/combat/boss_patterns.gd` (data and rules only, not yet wired into BossFlow — that starts in W3): the 20-pattern table (name, weight light/medium/heavy, base telegraph, radius, count, shake), patterns per boss and phase (mid 13: phases 1-2; final 14: phases 1-4), fixed first pattern per phase, link pairs (x2.5), and `next()` / `choose()`: run RNG only, no same pattern twice, no heavy after heavy, a light pattern 70% after a heavy one, the weak point (#9, the only light) only as that reward, and after it the links of the heavy pattern before it; medium patterns favoured after the weak point. Records `last_pattern`, `pattern_before`, `pattern_phase` on the boss (existing `boss_pattern` counter untouched). Phase-up scaling (design section 2): telegraph x0.88 per phase (floor mid 0.9 s, final 0.7 s), radius +15%/phase (cap +45%), count +20%/phase (clamped to the shot room), shake x(1+0.35(n-1)) capped x2 and time +10%/phase, colour ramp orange -> vermilion -> magenta -> white-hot, pitch -1 semitone/phase.
- Decisions made in this build, open for the user: first patterns of later phases (mid 2: #8, final 2: #1, final 3: #11, final 4: #14; the design fixed only mid 1 = #1 and final 1 = #4); base numbers in the table are placeholders to tune in W3/W5/W6; the final boss phase 3 starts a new set (design section 5 lists only #4, #10, #2 carried over), so "earlier patterns stronger" applies to those three there.
- Verified: new `tests/boss_patterns_test.gd` 32/0 (determinism, rules, measured 70% light-after-heavy and x2.5 link ratios over 20,000-40,000 draws, scaling values and caps); isolated diagnostics 5/0. Nothing in the game changed yet. Queue 22/31 (71.0%).

## 2026-10-20 KST — Boss redesign W2: shared presentation — Claude Opus 5.5 (Claude Code, local)

- New `scripts/combat/boss_fx.gd`: time control (`set_time`, `scale_frame`: slow motion or freeze for real seconds; a stronger effect wins), white flash, charge darkening (`charge`/`end_charge`; edge alpha up to 0.35 and music -6 dB, fading at 4/s), transformation frame (`start_transform`: boss cannot be hurt, hostile shots/hazards/volleys/sweeps cleared, flash, shake, transform pose), body animation slots (`play`, `playing`, `progress`, `pose` -> offset/scale/spin/glow/crack; one pose curve per animation in `_pose_of`, W3 adds one per pattern), and moments: `phase_up` (freeze 0.8 s mid / 0.6 s final, flash, phase_up pose, shake by the phase rules, `boss_roar` event) and `death` (0.6 s at 0.25 speed, flash).
- Wiring: `run_state.gd` holds the presentation fields, advances BossFx each frame in real time and scales the simulated frame (`advance_frame`); `boss_flow.gd` calls `phase_up` on a phase change (replacing the plain 10/0.8 shake) and `death` on a defeat; `card_effects.damage` blocks damage while a boss transforms; `world.gd` applies the pose to the boss body, draws its glow and cracks of light, and draws the edge darkening and flash over the world; `run.gd` lowers the music player by the duck amount.
- Also fixed (not W2): the mid boss's light shafts in `neon_kinds._radiance` crossed themselves and failed to triangulate every frame (144 errors in one capture); corners reordered, 0 errors now.
- Verified: new `tests/boss_fx_test.gd` 23/0; off-screen captures `validation/20261020-boss-w2-{rest,charge,phase-a,phase-b,phase-c,transform,death}.png` inspected (edges darken, flash -> swell -> cracks of light, transform pose, death flash). Full regression `validation/20261020-bossw2-regression-summary.log`: 61 suites, 4,801 checks, 2 nonzero exits, both pre-existing and unrelated (event_meta_gate: test FakeRun lacks `ship_id` read by badges.record_meta; theme_render: two Pretendard fonts removed in an earlier clean-up). Differentials 10 of 12 nonzero; run again at the W1 commit with W2 stashed: identical counts, so none come from W2 (they record earlier user-rule changes and were noted as not run since 2026-10-15).
- Not yet: no pattern drives the charge darkening or plays a pattern animation (W3); the final boss's transformation is only the frame (W4). Queue 22/31 (71.0%).

## 2026-10-20 KST — Boss redesign W3-W8: 20 patterns, transformation, last stand, boss bar, GIFs — Claude Opus 5.5 (Claude Code, local)

- W3/W5/W6 patterns: new `scripts/combat/boss_moves.gd` runs all 20 patterns of BOSS_DESIGN.md v2 (begin = telegraph + charge darkening + body animation, fire, during, finish; rest 1.5 s mid / 1.0 s final) with the phase-up scaling of `boss_patterns.gd`. New state lists `boss_shots` (programmed bullets: curve, stop-and-turn, formation, split; shots carry `owner`), `boss_zones`, `boss_fields`, `boss_safe`, `boss_clones`. `boss_flow.gd`: `_step_patterns` replaces the old mid/final attack cycles (`_step_mid/_final_attacks`, triple laser, MID_* removed), phases mid 2 / final 4 with a phase change at 50 % of each bar, speed x1.18 (x1.28 final phase 2), phase flash. Weak point (#9) multiplies damage in `card_effects.damage`; the arena no longer shrinks (zone collapse #17 replaces it), the clock laser has a real gap.
- W4 transformation: final boss 15,000 x 2 bars (`FINAL_BOSS_HEALTH`, `FINAL_BOSS_BARS`); emptying bar 1 goes through `BossFlow.intercept_death` -> 3 s transformation (invulnerable, sim time in `BossFlow.step`), bar 2 at phase 3.
- W7 last stand: new `scripts/combat/boss_finale.gd`. When bar 2 empties: 5 healing crystals (health = recent DPS x 1.6, min 600, measured when the bar empties), each heals 750 per 2 s for 10 s; all broken -> 3 s stun with x1.5 damage; once only (`finale_done`). Crystals are not kills and do not grow in health.
- W8 boss bar: `boss_bar.gd` per-phase looks (mid phase 2 cracks and flames; final phase 2 red socket and wings, 20 ticks; bar 2 crown and "· 각성" title; phase 4 lightning), bar pips, transformation pieces, crystal sockets, heal flash, fill-on-arrival. Drawing of telegraphs, hazards, the safe-circle darkness and crystals in new `scripts/ui/boss_pattern_view.gd`.
- GIFs (design section 8): `tests/boss_gif_capture.gd` (hidden window off screen) + `tests/boss_gif_make.py` -> 47 GIFs in `validation/boss_gifs/` (git-ignored; first phase and next phase per pattern), sent to the user. Review fixes from the first set: safe circles >= 250 px from the boss, clones kept off the HUD, thinner grid, longer capture for the predicted fan, run resumed if a hidden window pauses.
- Tests: new boss_moves_test 226/0, boss_finale_test 23/0; boss_fx 23/0, boss_patterns 32/0; old boss suites rewritten for the new model (attack_patterns 18/0, foundation 65/0, special 95/0, integration 97/0 and others). Full regression `validation/20261020-boss-w3w8-regression-summary.log`: 63 suites, 4,999 checks, 2 nonzero exits, the same two pre-existing unrelated ones as W2 (event_meta_gate FakeRun ship_id; theme_render missing Pretendard fonts). Differentials: 11 of 12 nonzero; the boss ones differ by design now (attacks 12/12, integration 21/25, codex 3/8, special 11/35) because the arcade boss behaviour was replaced; `boss_attack_snapshot.gd` no longer crashes when no volley is queued; `boss_rewards_snapshot` already crashed at W2 (chests were removed 2026-10-15).
- Open decisions for the user: first patterns of later phases, placeholder numbers in the pattern table, 소환 = gravity-lens mapping, the absorb core is retired. NOT verified: sound, feel, balance — W9 is the user's own play (5+ minutes per boss). Queue 22/31 (71.0%).

## 2026-10-20 KST — Boss polish batch (user requests after the W3-W8 GIFs) — Claude Opus 5.5 (Claude Code, local)

- Patterns: the bosses now share only the weak point (#9). Mid boss 1/2/3/5/9 then +6/7/8; final boss 4/10/19/12/9, +13/14/15, bar 2: 11/16/18/21/22/4/10, +17/20/13/15 (`boss_patterns.gd`, new links, first patterns final 1:4 2:14 3:11 4:22). New final-only patterns in `boss_moves.gd`: #21 유성 낙하 (three waves of falling stars, one per wave on the player, kept inside the arena) and #22 탄막 커튼 (walls of shots from top/left/right, one gap each); body poses p21/p22 in `boss_fx.gd`. Clone spots of #20 on a wide flat ellipse (the real boss no longer lands on the HUD).
- Closing arena: on its second bar the final boss closes the arena in at 5 px/s to radius 520 (phase 3) / 420 (phase 4); it opens again at once in the last stand or when the boss is gone (`boss_special.gd` ARENA_SQUEEZE). Drawn as a wall of light with inward teeth (`BossPatternView.arena_wall`) and a dark void beyond it in the presentation layer (`arena_void`).
- Outline: the aimed-enemy outline (the green line in the ship's colour, always on a boss) traced every stone, so lines ran inside the body; it now follows the merged silhouette only (`world.gd _silhouette`: pieces grown by radius*0.18, merged, nested shapes dropped, shrunk back). The bosses' own stone heaps (`neon_kinds._cluster` with `outline`) also draw only an outer rim. Applies to every aimed meteor.
- Models / phase effects: final boss phase 2 red halo arcs, bar 2 (각성) crown of gold and violet blades and warmer body, phase 4 burning cracks and lightning; every phase change of both bosses adds `_phase_burst` (shock rings, rays, shards, white core). Boss bar per tier (`boss_bar.gd`): halo and light fan behind the frame, energy flowing in the fill with sparks, runes round the frame, heartbeat in the last phase, a sweep on each phase change. Health numbers in Orbitron with thousands commas (`BossBar.grouped`). The status text over the bar ("종말의 관측자 · 4/4 페이즈 · ...") is hidden.
- Effect quality pass: `boss_pattern_view.gd` rewritten on shared layered pieces (glow line, glow ring, rune circle, gradient disc/band, gathering motes, crosshair); every telegraph and hazard redone (embers as flames, pool with rune, zones with gradient and running stripes, marks with crosshair, clones as glitching ghosts, weak point brackets, falling stars).
- HUD health bar: a wide black gap every 100 instead of the white line (`seg_bar.gd`).
- Cards: 방벽 line 상태 이상 차단 (`barrier_ward`): while the shield holds, burn ticks and burning ground/pools do no damage (`Synergy.status_warded`). 무속성 lines: 연속 사격 (`double_tap`, +1 step, limit 2: the same volley again 0.08 s later at 70%), 치명 피해 (`crit_dmg`, crit 200% + value), 집중 사격 (`focus_fire`, +value% per consecutive hit on the same enemy, up to 5).
- Tests: new `user_batch_1020_test.gd` 18/0; boss_patterns (33/0) and boss_integration (100/0) updated to the new design; `ship_sim_test` strong run given real damage/rate (+2/+1) because the new lines shifted its seeded draws (level 18 -> 7 with an unlucky build; now 14 with a perk). New capture tool `tests/boss_batch1020_capture.gd` (stills: closed arena, outlines, HUD bar).
- Evidence: full regression `validation/20261020-batch1020b-regression-summary.log`: 64 suites, 5,987 checks, 2 nonzero exits, both pre-existing and unrelated (event_meta_gate FakeRun ship_id; theme_render missing Pretendard fonts); differentials unchanged in kind (boss ones differ by design). 38 pattern GIFs recaptured (`validation/boss_gifs`, git-ignored; fewer than 47 because the bosses no longer share patterns) and reviewed on contact sheets; stills `validation/20261020-batch-{arena,mid,final1}.png` inspected (closed arena with void, outer-only outline, HUD gap every 100, comma numbers). Compile 78 scripts / 0 errors via Funplay.
- Funplay: the editor serves port 8766 this session; the Claude desktop config URL was pointed to 8766 (backup `claude_desktop_config.json.bak-20261020`). Switch back if the editor returns to 8765.
- NOT verified: feel, balance and sound of the new patterns, the arena speed, the double-shot strength (W9 = the user's play). Queue 22/31 (71.0%).

## 2026-10-21 KST — Visual fixes batch (docs/ai/CLAUDE_VISUAL_FIXES_20261020.md) — Claude Opus 5.5 (Claude Code, local)

Funplay MCP was available (get_project_info / get_scene_info: port 8766, the editor was playing the game and was left alone). No GIFs; stills only (validation/20261021-vf-*.png, git-ignored), all captured hidden off screen.
- Batch 1 (55da621): `_volley` fires from side-by-side muzzles (±9 px) and aims the middle shot(s) at the target's position at firing (odd counts keep one on the centre line; outer shots keep the 0.12 rad fan; straight along the aim under 48 px or when the target is not ahead) -- no extra damage or projectiles. `SegBar.segment_fill`: the last segment holds only the remainder and is drawn narrower, so 70/70, 4/4, 133/133 and overheal fill the bar. Card input gate in run.gd: a choice needs the draw up 0.3 s (`CARD_GATE_DELAY`) and nothing held since it opened (`card_hold_from_open`); card buttons act on the press; chest marking is ungated, its confirm is gated by the hold.
- Batch 2 (3fe5d65): one green target contour (`TARGET_GREEN`, no fill, no white line) built from what is drawn: dash crystals give their drawn hull, spikes, Observer shield plates and crystals, Shredder shards are captured; per-kind reach `TARGET_REACH`; detached parts are traced separately; black hole = shadow merged with its banked disc. No white hit wash on bosses. Observer shield cracks at 75/50/25% of the current bar (`NeonKinds.SHIELD_CRACKS`, proposed default; transformation starts whole). Void-mine spikes deep solid red. Names under every meteor by the data entry's id (ordinary ones too), 13 px shared field font. Enemy bars in the player's slanted-segment style (`EnemyBars.draw_segmented`). XP track pale-green outline, LV tab border stronger.
- Batch 3 (6aceaa9): `CompanionArt` (drone craft facing the target, bladed satellite, gravity orb; drone shots gold diamonds with a dotted trail). Chain lightning drawn as a 0.5 s jagged arc with core, forks and impact sparks on the real chain event only. Comet death adds no points ahead (last point at the place of death, `end`); both trail ends get a rounded cap. Cutter trail starts at its notch, follows the drawn body (shake, codex), breaks at jumps, drawn as plain triangles (69 triangulation errors per capture -> 0). Explosion meteor redesigned (halo, soft flame tongues, embers; arming = squeeze, gather, white seams, final swell). Shockwave idle ripple to 1.55 body radii (the damaging wave keeps its true radius). Rapid-fire flash only within 0.15 s after a real shot (spawn timer 0.8-1.6 s had shown it before any shot, in play too). Codex zoom table cut by measured animated bounds (`tests/vf_preview_bounds.py`, amplifier excepted: only its buff range ring reaches the edge). Buff icons: antialiased fills, scaled line weights, codex picture drawn at 2.5x instead of magnified; multishot heads sized from their shafts.
- Batch 4: same-target stacks counted only on the FIRST enemy a main-gun shot hits (`Synergy.focus_hit`; drone shots, fragments, later pierce victims, chain and burns never count), cleaned up on death (`focus_cleanup`); new 무속성 line 연속 타격 가속 (`focus_rate`, +1/1.5/2/3/4/5/7% fire rate per stack by rarity, limit 10%, 5 stacks) -- new balance defaults. Mark: turning gold/cyan corner brackets and pip rows under the name. Codex 강화 도감 now also lists the card lines, the 스페셜 grade (boss draws only) and the perks (LV 10/20/30 pairs). XP gems back to the source grades 0/10/20/40/80/160/320 and rarity palette (values, pickup, merging unchanged). Pointer: the source's red bracket pointer (main.py on_draw) on its own top layer in every state of a run, system cursor hidden there only. Level-up: a 0.9 s moment (ring, light column, sparkles, LEVEL UP / LV) on real time before a level draw (0.35 s when queued within 1.5 s, any press shortens it and never chooses); only while the frame loop runs.
- Tests: new `visual_fixes_1020_test.gd` 88/0; updated for the new rules: user_batch_1020 (focus), user_batch_1017 (pointer), user_batch_1018 (comet end), ship_test (gem grades), codex_book (card list). Full regression `validation/20261021-vf1021-regression-summary.log` before those updates: 65 suites / 7,007 checks with codex_book and user_batch_1018 failing by design (fixed after, rerun 24/0 and 18/0) and the two pre-existing ones (event_meta_gate FakeRun ship_id, theme_render Pretendard fonts).
- Incident: one capture run used Input.warp_mouse, which can move the real system mouse; removed from the tool right after.
- NOT verified (human): feel of the new aim convergence, the level-up timing, readability of contours/marks at play speed, the explosion redesign, all balance defaults above. Queue 22/31 (71.0%).

## 2026-10-21 KST — Follow-up fixes after the user's review — Claude Opus 5.5 (Claude Code, local)

- 가속 (kind 11) deleted from the code (user request "코드부터 싹 지우고"): its movement (`step_echo`), set-up, drawing, kind lists, contact damage and colour; `IMPLEMENTED_KINDS` now 24. Its data entry in data/source_catalog.json stays only so the other ids keep their places (spawning and the codex already skipped it). Dedicated tests echo_enemy_test.gd / echo_enemy_visual.gd(.tscn) removed; enemy_logic_fixes, enemy_audit_snapshot and special_mixed_soak updated. compare_arcade_enemies now 68 differences (61 + 7 kind-11 items, by design: the source still has it).
- Void-mine spikes: solid and matte (`NeonKinds._matte`, `_spike(... matte)`): lit faces stay red, no white highlight or rim light. Read the user's "불투명하게 하지 말라" together with "광이 나는데 싫어" and the earlier "0% transparency" spec as: not see-through, no shine.
- Sniper: its three floating satellites removed. Explosion meteor: the ring of flame tongues removed (halo, embers, cracks and the arming sequence stay). Cutter: its flame starts at the V notch (it hung free of the body in the codex).
- HUD health bar: the black gap at every 100 is 3 px (1.5x the ordinary 2 px gap), was 7 px.
- Ultimate ready (Overwatch-like): a white flash and two shock rings the moment it fills; while ready light sweeps round the ring, a gold halo breathes, sparks circle it and the SPACE tag glows (`ultimate_gauge.gd`).
- Comet trail: both ends are capped; the head end is its own piece (`_cap_direction`, a half-ellipse 0.8 as long as it is wide, in the ribbon's colour bands) so the ribbon flows into the comet's glow.
- Capture tool: `tests/visual_fixes_capture.gd -- fix1021`; the codex grid mode lists only what the codex lists (CodexData.order). Evidence: validation/20261021-vf-codex-*.png, -fix-*.png (inspected). Regression validation/20261021-fix1021-regression-summary.log: only the 2 pre-existing failures after fixing special_mixed_soak and the enemy snapshot (18/0, 88/0).

## 2026-10-21 KST — User batch B (in progress, paused at the user's request) — Claude Opus 5.5 (Claude Code, local)

Done in code (compile 0 errors; focused suites green: boss_patterns 31/0, boss_moves 167/0, boss_foundation 65/0, boss_integration 100/0, visual_fixes_1020 89 checks; full regression b1021 was still running at the pause -- result in validation/20261021-b1021-regression-summary.log, not yet read):
- Ship shield bubble sized and centred on the drawn hull; ship-select preview no longer bobs; ship-select stats on their own plate, pros/cons/ultimate as coloured rows (no overlap).
- Targeting: nearest by distance to the body's edge (the enemy under the cursor wins at once); new target-mode switch beside the pause button ("mouse" / "ship", App.target_mode in settings.json).
- Void mine: its body no longer adds glow on top of the spikes (that made them look see-through). Sniper satellites gone (earlier). Cutter: barbs, wing prongs, needle nose; trail wider with a haze layer, electric core and embers.
- Screen-wide damage numbers: NOT reproduced (storm and judgment show a number on every enemy in a probe; ultimates not probed) -- ask the user which card.
- 절대 균열: the cut maximum shows as a corrupted violet striped end on enemy bars and the boss bar.
- XP gems: the source sprite model (render_cache.py gem: faint disc, diamond, outer diamond from grade 3) at (5 + 0.7 x grade) x 3.4 px.
- Level-up: the moment plays while the game keeps running (RunState.draw_hold); only the card choice pauses. Dash/ultimate work during it; the old "any press skips" was removed.
- Enemy bars: fixed 76 px, segments per 5 health with a wide black gap per 50 (x10 when thinner than 3 px).
- Observer plates 5,000 each, cracking by their own health; boss-summoned rocks 1,000 health with an armoured model and no name label.
- Final boss: phase 4 removed (PHASES 14:3). Bar 1 empty -> 4.2 s evolution (camera push in, burst, pull out), 50,000-health evolved form (scaled like bar 1), radius x1.6, wings, crown, cracks; the field becomes RunState.WIDE_FIELD (1.5x, camera = viewport canvas_transform; screen overlays use the view rect); boss bar at its grandest (flames, sparks, double gold frame). Phase 3 set merges the old phase 4 and the new #23 구역 절단 (the cutter slicing lanes; boss_slashes). #13 clock laser raises a cover near the ship (boss_cover) that stops the beam.
- Boss kill animation: the fallen body (RunState.last_dead_boss) shakes, cracks with light and swells before the burst.
- Badges: the star on the medal removed.
- Outline sheets of every codex meteor: validation/20261021-outline-sheet-1.png / -2.png (sent to the user for marking odd outlines).
- Tests updated for the new rules (boss patterns/moves/foundation/integration, visual_fixes bar units and plate cracks).
- NOT verified: feel of the evolution/camera, wide-field balance (50,000 hp), #23 and the cover in play, the regression result.

## 2026-10-21 KST — SFX-20261021 production and integration — Codex (current session, model/effort not exposed)

- User-assigned parallel audio task. Preserved Claude's claim and worked in new audio/tool paths; after Claude marked its claim idle, read its handoff and reserved two minimal audio integration points. No gameplay/visual rules changed. No commit by Codex.
- Produced 54 edited cues / 64 PCM16 mono 48 kHz WAVs from official Kenney Sci-fi and Interface CC0 packs, with tonal layers, trimming, EQ, pitch edits, fades and calibrated levels. Max file peak -10 dBFS, 0 clipping; 12-second offline demo peak -12.91 dBFS. Original ZIPs, licenses, SHA-256 provenance and edit recipe retained.
- `assets/audio/sfx/{director,library}.gd` plus WAVs; `project.godot` autoload; `scripts/core/run.gd` SFX construction/release only; `scripts/ui/panel_view.gd` sound preview only. BGM and old audio assets unchanged. Pool 14 voices, per-cue cooldown/caps, priority, SFX-only limiter, live category mute/gain, state hooks, UI and card sounds, cleanup on pause/exit/re-entry. All 28 named audio-event IDs accounted for. No gameplay RNG use.
- User deliverable: `tools/audio_pack/listen/index.html`, individual categorized WAVs and `tools/audio_pack/Stellaria_SFX_20261021.zip` (2,769,570 bytes). Browser opens no audio automatically. All 65 media elements loaded in a muted headless Edge test; search, exclusive playback and stop passed; screenshot inspected.
- Final audio tests: 364/0 headless (`validation/sfx-test-e15c73f982254b769d4a05149f616b67.log`), 366/0 actual renderer/no-window/Dummy (`validation/sfx-test-fb0642f3ba334d75b52017fc71ceedee.log`); pack validation 452/0. Initial test fixture typing/duration and mixer shutdown warnings fixed; final logs have no script/leak errors. Known Windows certificate-store message persists.
- Existing full regression: 64 suites, reconciled 59 pass / 5 pre-existing failing suites, matching Claude's b1021 baseline (boss_codex_music, event_meta_gate, theme_render, user_batch_1018, visual_fixes_1020). Initial sandbox persistence failures passed after test-directory permission; two 30-second timeouts passed with 180-second bounds. Exact rerun logs in SFX_20261021.md. No unrelated test expectations changed. No Python differential rerun.
- MCP unavailable: no MCP result claimed. Human listening, extended live mix/fatigue assessment, fresh independent Opus/Sol review, and exported-build check remain pending. No actual user's settings/records altered; persistence tests only wrote/deleted their dedicated test fixtures.
- SHA256 director: `44682ed734b8226e727aa6cd2a8f64f4dbc1a2c881174bd7954a277bcf95a184`; library: `ce545f7cbe8313d81a0727f7fb46a1b4945b459b7815168da675842858b58537`; build.py: `ebfdb2973c737f08e6cb71430d89ce9a8a38fc2006292aa57bb9d940a0911680`; delivery ZIP: `b615ced9ba46cbfe1668eed5574a5b9ef34c95893a760a2ad6f2b241542684db`.
- Full report: docs/ai/SFX_20261021.md. Production claim released; awaiting user listening. Next HUMAN listens, then Codex adjusts named cues if requested; existing Claude gameplay follow-up remains separate. Overall queue unchanged 22/31 (71.0%); no phase/HV promotion.

## 2026-10-21 KST — Fixes after batch B, outlines, black hole — Claude Opus 5.5 (Claude Code, local)
- 6d19af5: the level-up moment no longer freezes the fight (`tick()` also honours `draw_hold`); final boss codex text has three phases (bar 2 = 진화형); plate tests at 5,000. Regression b1021 failures were these three plus the two pre-existing ones.
- Latest commit: the aimed contour is drawn on its own layer above the additive glow (증폭/절단자 were washed out); captured parts added: orbit plates, the prism's outer frame and its five crystals (the fixed hexagon is gone), `_solid` hulls (시공 도약 crystal), treasure gems (wider reach), the black hole's shadow ring next to its disc outline. Black hole: `feeding` rises while it pulls shots and `spin` accumulates faster (1.6 -> up to 8.6 rad/s), with spiral streaks, bloom and a thicker photon ring. Evidence validation/20261021-outline-fix.png.
- The user confirmed 우주 폭풍 was the card with the damage-number report; the probe shows numbers on every enemy, so treated as solved unless it comes back.
- Not touched: the Codex SFX task files (run.gd, panel_view.gd, project.godot, assets/audio, tools/audio_pack, docs/ai/SFX_20261021.md).

## 2026-10-21 KST — SFX soft-r2 — Codex current session (model/effort not exposed)

- Human feedback: blasts/kills too abrasive and electronic buzzing distracting. Replaced crunchy explosions and resonant weapon/defense/computer/engine sounds with short rounded original pulses; post-saturation low-pass 950/1800 Hz, lower RMS targets, peak cap -18 dBFS. Kill 0.12 s, explosion 0.25 s. Max voices 8 (was 14), mostly one voice per cue and longer retrigger gaps. Persistent ambience never started. BGM, saved settings, simulation and Claude's visuals unchanged.
- Regenerated all 54 cues/64 WAVs, manifests, Korean catalog and ZIP. Kept the previous ZIP as Stellaria_SFX_20261021_before_soft.zip. Mixed preview peak -18.78 dBFS, zero clipping.
- Final no-window/Dummy runtime test 367/0 (`validation/sfx-test-c2c2850c26fe460491dc8e574480d434.log`); pack validation 452/0; muted headless browser loaded 65 media and passed search, exclusive playback and stop. Known certificate-store message only; no MCP tool available. Full regression not repeated for this audio-only pass.
- Claim released, awaiting HUMAN listening; next Codex scoped adjustments if requested. No final comfort/quality claim without user's ears. Restart game for preloaded resources. Queue unchanged 22/31 (71.0%); no commit/phase promotion.

## 2026-10-21 Claude Opus 5.5 - SHIP-FX-1021 (commit bc92c07)
- Shield bubble is now the hostile-shot hitbox while the shield holds (RunState.shield_up / hit_center / hit_radius: 33 x 1.18 x 1.3 x ship_scale, centred 5.5 units ahead); once it breaks, the hull's 8.5 px circle. Only hostile shots (CardEffects.hostile_step) use it; lasers, zones and contact keep the hull circle.
- Bubble look in three stages by shield left (>2/3 cyan lattice + highlights, 1/3-2/3 paler with lost cells and cracks, <1/3 amber broken flickering rim), ripple at the struck point, glass shards on break.
- Stamina gauge: whole gauge flashes white on a dash, spent cell drains as a white ghost.
- Dash: start burst (squashed ring + chevron), streak, ship afterimages (ShipArt "ghost" style), speed lines.
- Engines: live flames from measured nozzles (ShipArt.NOZZLES) under each painted ship, short 0.22 s flame trail (world.engine_trail).
- 성간 파쇄자 core: heartbeat pulse, bright inner seam/heart, four-point flare over the hollow, beat rings, crackling arcs.
- Evidence: validation/20261021-ship-fx.png (capture mode b1022). Tests: 26 related suites pass; visual_fixes_1020 93/0 incl. 4 new bubble-hitbox checks.
- Unverified (human): feel of the bigger shield hitbox in play, flame/trail look at real speed (captures run the sim faster than render), brightness of the crusher core.

## 2026-10-21 — SFX clean-r3 — Codex current session (model/effort not exposed)

- User requested new dash/shoot/tab sounds, responsive codex hover, no dirty propulsion tails, more sonic variety. Added clean_voice.py with six dry synthesis families for all 53 active cues; retained disabled ambience and soft-r2 low levels. No reverb/delay/thruster samples in active cues. 54 library cues / 64 WAVs + demo; -18 dBFS max, demo -18.34 dBFS, zero clipping.
- Audio-only director fix: per-entry hover retriggers without global time gate, single bounded hover voice, guards for same entry/disabled/cards and pool saturation; panel tab index observation handles keyboard/same-modal transitions without extra menu-open sound. Gameplay, BGM, settings and Claude's bc92c07 changes untouched. No commit.
- Changed assets/audio/sfx, tools/audio_pack/{clean_voice.py,build.py,audio_test.gd,verify_pack.py,generated listening/pack reports}, coordination docs. Previous soft-r2 ZIP retained; current ZIP/listen page regenerated.
- Quiet no-window/Dummy run_tests.py --render: 378/0, validation/sfx-test-8d6872cc78d04aabbf891154fdfc25d1.log. Import validation/20261021-sfx-clean-r3-import.log, known certificate-store warning only. verify_pack.py455/0; check_catalog.cjs all65 media load, search/exclusive/stop pass in muted headless browser. Full gameplay regression not rerun for audio-only changes.
- Funplay skill inspected, tools unavailable. Human listening/fatigue, independent review, exported build unverified. See SFX_20261021.md. Released parallel claim; next HUMAN refresh page/restart game, current Codex refines on feedback. Queue22/31 (71.0%); no phase promotion.

## 2026-10-21 Claude Opus 5.5 - ICE-TARGET-1021
- Guided (homing) main-gun shots already in flight retarget to the new target the moment target_id changes (run_state tick); launch angle reset so the turn cap applies from the switch. Test: visual_fixes_1020 95/0 (2 new checks).
- Ice coat on chilled enemies drawn from the captured body polygons (world.ice_shapes, _draw_ice_coat), not a circle; bosses unchanged (icon only).
- Cold zones redesigned (_draw_frost_field): 0.25 s opening, frosted floor, forked cracks, rim shards, mist, snow, glints, 0.5 s fade. Fields now carry "age".
- Evidence: validation/20261021-ice-fit.png (capture mode ice). Related suites (18) pass.
- Assumption: "유도되는 적 반영 안 됨" read as homing shots keeping the old target; the target selection itself was already per tick. Human check needed.

## 2026-10-21 Claude Opus 5.5 - CODEX-DMG-1021 (commit d8bee72)
- Codex: search box (name or attribute) and grade filter on 보유 강화 / 강화 / 운석 (codex_book.gd); tab names without 도감 (강화, 운석, 버프; menu title 정보); attribute shown as an animated badge (attr_badge.gd) on card and line pages. run.gd _input ignores arrows while a LineEdit has focus (only that hunk committed; Codex audio hunks in run.gd / panel_view.gd left uncommitted via git apply --cached).
- Damage record: RunState.damage_book per source key, CardEffects.hit(s, source, ...) at every player damage site; DamageBook groups by attribute and card name (rarities merge by effect key; summons drone/orbit/seeker under 소환, ultimates under 궁극기). Shown left of the pause tiles (damage_report.gd), attributes open to cards.
- Targeting: any enemy whose centre is on screen (the top HUD band no longer excluded). Guided shots keep their original target (the 59f8bcd retarget reverted on user decision). Note: phase2_end_to_end kills rose 1648 -> 1834 with the wider aim area.
- Trails: engine trail 0.5 s world-anchored, dash trail 0.5 s with each afterimage keeping its own heading.
- Void mine (many-piece bodies): ice as one light coat on the silhouette. Comet streaks converge and fade at the old end.
- Tests: codex_book 33/0 (9 new), visual_fixes_1020 96/0, UI and combat suites pass. Evidence: validation/20261021-codex-damage-trail.png.
- Unverified: the user's original "outline appears late" report could not be reproduced in rules (selection is per tick); the top-band exclusion was the only delay found. Human check needed.

## 2026-10-22 Claude Opus 5.5 - USER-BATCH-1022 (A-H, K, batch 3)
Commits df3d860..00832f8 (see git log). Plan and status: docs/ai/PLAN_USER_BATCH_20261022.md.
- Done: A-H bundles; K (no last stand, phase-3 entry toned down, 5-min phase-3 limit with awakening and closing field, field 1.75x, plates 1,000, curtain spacing, safe circle explains itself); batch 3 (enemy shot damage up, wider cutter, linked rocks 100 hp stacking to 20, freeze keeps cannons still and ices everything, crusher outline by size, hatchlings give no charge, comet trail plain 25 and pointed end after death, prism 1/2/3 rings slowing with a range, 신성 from Lv1 at 0.1%, sound rows fixed, manual fire + aim assist, fold-out codex filter, ultimate rework (charge by ship, fortress 10x-50x attack, 절대 균열 100% bursts + echoes, storm bolts, 태양 폭발 buffs + deep red 30% burn), ship kits (gun, shot look, trait per ship), test zone on ship select, per-meteor death bursts, dash gimmicks #24/#25, phase music keys, tooltip fixes, sharpness pass).
- Handed to the SFX owner (Codex/GPT): rush meteors' "슈욱" whoosh, a sound per ultimate, music files for boss1_p2, boss2_p2, boss2_p3, boss2_awake (keys fall back to boss1/boss2 until the files exist).
- Unverified (human): balance of ship kits and traits, perk gauge pace, phase-3 limit, dash gimmicks' difficulty, test zone feel.
- run.gd / panel_view.gd: only Claude hunks committed (git apply --cached); the SFX hunks stay uncommitted for their owner.

## 2026-10-22 — SFX-20261022 — current Codex session (model/effort not exposed)

- Read SFX_REQUEST_20261022 and coordination docs; committed prior SFX-20261021 audio-only assets/tools/Run/panel/autoload changes as3d3f669 before new implementation. Mixed-agent HANDOFF history excluded from that commit. New work is uncommitted for review. No game/graphics change in this pass; concurrent Claude world/enemy-bars/performance edits preserved.
- Made `assets/audio/sfx/02_위험/{enemy_dash,rush}_01..04.wav`: 0.32–0.38s filtered-noise whooshes, soft attack, below main-gun peak/RMS. Shared family max2, private audio RNG ±4% pitch; player dash unchanged. Explicit enemy_dash routing replaces state-based guessing.
- Made `assets/audio/sfx/04_특성스킬/ultimate_{orion,flare,splitter,titan,swift,piercer}_01.wav`: 1.10/1.60/1.25/1.15/1.35/1.70s, rewind/ticks/arrival; boom/fire; thunder; metallic shield; glass freeze; warp/hum respectively. No common ultimate sound duplication. Peak/RMS <= existing boss_phase. All six actual state activations tested.
- Made `assets/audio/music-boss1_p2.wav` (80s144BPM), `music-boss2_p2.wav` (75.789s152), `music-boss2_p3.wav` (68.571s168), `music-boss2_awake.wav` (64s180), with native forward-loop `.import` files. Original compositions, cyclic48-bar/three-section render, relative key-family inference, exact corresponding original RMS match; loop sample seam <.005. Existing MusicDirector gain/code unchanged. 80 other original WAVs SHA256 identical, including existing BGM and B-selected gun/hits. Saved user settings unchanged.
- Code/tools: assets/audio/sfx/{director,library}.gd; tools/audio_pack/{design_1022,compose_boss_1022,inspect_1022,package_1022,verify_1022}.py; updated build/audio_test/verify_pack/check_catalog and generated manifests/reports. Baseline_1022 and verification_1022 contain preservation/implementation hashes. Updated audio architecture/report/state/task docs only beyond the owned audio paths.
- Runtime473/0 (`validation/sfx-test-538c19d110f84c6ebb65efe411d89fac.log`); pack549/0; task158/0. Import2 clean; initial preload import resolved on second pass. Known sandbox Windows certificate-store warning only. Initial no-window fixture inherited a user category mute; fixed test-only in-memory bus isolation with no settings save.
- Required Run-QuietTest suites: sound_death19/0 (`quiet-sound_death_test-7114596d019a4695b5fb986081bff4fe.log`), boss_codex_music68/0 (`quiet-boss_codex_music_test-2874e0c3b24748748f9d2d67842a0105.log`), ui_input_gate119/0 (`quiet-ui_input_gate_test-c1205889a3e7472d9f402821c32bf1d8.log`), operational_ui85/0 (`quiet-operational_ui_test-26f4652bfaf8492fac3d46cd1ae038c0.log`), all under validation/. sound_death initially blocked on its test-only settings file by sandbox; permission rerun passed without editing tests or user settings.
- Listening: tools/audio_pack/listen_20261022/index.html and Stellaria_Audio_20261022.zip (8 whooshes,6 ultimates,4 music,loop previews,base references); full SFX listen/index.html and Stellaria_SFX_20261022.zip. Muted headless browser25/77 media loaded, stop/exclusive/search/gain checks pass. New-page screenshot inspected, no autoplay or audible test.
- Funplay tools unavailable; no MCP claim. HUMAN listening/comfort, independent review and export remain pending; NOT VERIFIED. Scope complete for implementation/automated checks only. Queue22/31 (71.0%) unchanged. Release audio claim as awaiting_verification. Next HUMAN listens/restarts game; current Codex tunes named feedback. See SFX_20261022.md.

## 2026-10-22 Claude Opus 5.5 — performance O12 + O9
- O12 body cache (`87f913b`): 40 mixed 43.8 -> ~21 ms, burning 47.8 -> ~37 ms; 5 regression tests pass; still image checked.
- O9 shot collision grid (`07e4a40`): editor unit check only; regression tests pending (no Godot processes while the user games).
- Next: run combat_parity/combat_gate/boss tests for O9 when allowed; O5, O6.

## 2026-10-23 Claude Opus 5.5 — low-spec settings
- Settings tab: "그래픽 자동/고사양/저사양" and "FPS 표시 켜짐/꺼짐" (settings.json graphics, show_fps). Quality level 3 = whole game at 1280x720 viewport scale (저사양, and auto's floor).
- Headless tests pass (display_settings 11, combat_gate 30, combat_parity 194). Not seen on screen yet; the user tries it on a school PC.

## 2026-10-23 — P5-03 shared leaderboard — Codex (user requested Sol Medium; runtime model not exposed)

- User explicitly lifted the earlier P5-03 deferral. Implemented local-first shared ranking without deploying or touching a real service: optional config, atomic namespaced outbox/cache, restart-safe idempotent uploads, bounded retry/backoff, validated responses, merged/local ranking modes and status/refresh controls.
- Added unconfigured Cloudflare Worker + D1 schema. Per-event token permits read/submit; a separate remote-admin secret is never shipped. Local PIN remains local-only. No production URL, credential, database or participant data was used.
- Automated evidence: shared Godot 13/0, Worker 5/0, existing local store 40/0, event flow 54/0 and UI input 119/0; changed GDScripts parse; scoped diff check clean. Current unrelated Claude work leaves `event_meta_gate_test` with stale FakeRun `ship_id` fixtures and `operational_ui_test` with one stale base-stat expectation; neither was changed to manufacture a green run.
- NOT VERIFIED. Reserved for Astra/human: anti-cheat/threat model, student-id privacy decision, Cloudflare staging creation/secrets/migration, two-client/offline/admin/load acceptance, and final release gate. Full detail: `docs/ai/SHARED_LEADERBOARD_20261023.md`.

## 2026-10-23 — P5-03 Astra audit continuation — Codex GPT-6

- User confirmed Astra; effort not independently exposed. Found and fixed real JSON-number upload/cache rejection, idle GET retry, enqueue during GET, unsafe acknowledgement/write ordering, corrupt queue overwrite, HTTP host spoof/redirect, prototype-token auth bypass and unbounded request body. Preserve rejected400/413/422 records durably without blocking later submissions.
- Local history no longer contaminates shared events; remote deletion tombstones prevent offline retry resurrection. Network updates preserve administrator input. Local award ordinal is not published as global order.
- Final shared37/0, real HTTP two-client7/0, Worker9/0, event_flow54/0, ui_input119/0; score_store40/0 and Arcade store differential23/0. Full diagnostic68 suites:48 pass/20 fail, not a before/after regression attribution. Complete outputs retained in validation/20261023-shared-leaderboard-regression.json.
- Official Funplay project/scene/tree calls confirm expected Stellaria project/MainMenu, port8765; no playing scene, no visible launch. No addon/gameplay/audio changes in this audit, no commit/deployment/real participant transfer.
- NOT VERIFIED/release-ready. Privacy choice, staging account approval, >2000-row category completeness, anti-abuse, real D1/HTTPS/two-PC acceptance and local-save-to-outbox recovery remain. Details and exact evidence: SHARED_LEADERBOARD_ASTRA_REVIEW_20261023.md. Claim released awaiting verification; queue22/31 unchanged.

## 2026-10-23 — P5-03 full public play report — Codex GPT-6 / user-confirmed Astra

- User approved full student-id/name and play records. Added immutable report_groups at result save: result statistics, final ship display values, starting upgrade, cards/special stages, perks and kills by enemy. Captured missing numerical counters, retained orbs on server, validated bounded report structures on both ends. Ranking detail shows extended groups with wrapped text; old rows remain readable with legacy notice.
- Changed shared_run_report.gd (new), result_flow.gd, report.gd, leaderboard_outbox.gd, ranking.gd, cloudflare/worker.mjs/README.md; new shared_run_report test, extended Worker/HTTP tests. No combat/audio/addon edits; no commit.
- Report15/0 (quiet-shared_run_report_test-8b8437c4a57744d691e3594e757c79fe.log), Worker10/0, shared37/0, real HTTP8/0, event_flow54/0, ui_input119/0, event_badges36/0. Full68 rerun48 pass/20 fail: same suite names as preceding audit. Full output/log paths in validation/20261023-full-report-regression.json; do not claim a clean game release.
- Official MCP correct project/MainMenu, metadata compile7/0, error-log lines0, not playing. No visual launch; human layout/IME and real service acceptance pending. Hash identity/evidence and user next steps in SHARED_LEADERBOARD_FULL_REPORT_20261023.md.
- Privacy choice resolved. Next HUMAN logs into Cloudflare and authorizes dedicated staging creation; current Astra handles connection/remaining security acceptance. >2000-row completeness/global badge ordinal/anti-abuse/recovery remain. Queue22/31(71%), no phase promotion. Claim released awaiting verification.

## 2026-10-24 — Claude Opus 5.5 — big feedback round (batches 1–6)
- Commits 0b776e7 (texts/cards), 09dbb3a (combat: collisions, 녹뢰 광선 laser+echo, piercer split, prism pierce, test-zone walls), 678eda4 (experience crystals baked to assets/xp, grade merge, 흡수 drop, pickup blink), 1bd3b50 (bosses: wait for a clear field, attack_rect, laser order, P3 closing field + time plate, shelter visuals, bar ghost/tremble/cut, staged death, 절단자 countdown/5 bars), 45c7081 (A2Z font), 405f877 (성능 기록 profiler -> user://perf/*.txt|json).
- Verified by headless tests (boss_*, phase1, card_*, perk, start_upgrades, ship_sim, ui_input_gate, operational_ui, codex_book, shared_leaderboard, tutorial) and off-screen captures (split shots, ship screen, font). Not verified: feel/balance of the new numbers, the boss death and P3 field in real play, FPS gains (none made yet: waiting for the user's 성능 기록 report).
- Next: the user plays one run with 성능 기록 on and sends the .txt; then optimisation, special-card balance proposal, badges redesign/difficulty, drive exe re-export.

## 2026-10-24 — Codex GPT-6 / user-confirmed Astra — PERF-FLARE-TEXT

- Read user://perf JSON/text without modifying original logs. Main20:16:37: bossP3 102samples40.04FPS, outline_flash4.69ms vs body1.96ms; after470s75samples36.10FPS, cutter loop3.86ms, fields/trails2.59ms. Nested timings/non-combat samples/unmeasured renderer time prevent full attribution. Optimisation PLAN only: outline geometry cache first, cutter batching, field/trail batching plus better isolated timing.
- Changed world.gd flame rendering only: remove duplicate expanding circles and fast ring bands, reduce fills/rim/glow and flutter. Reproduced and fixed full-circle triangulation error using explicit fan. No collision/damage/timing changes.
- text_fit.gd now underlines keyword extent only, not brackets or Korean suffix; hover box follows. Added flare_text_1024_test/probe.
- headless11/0, no-window render12/0 (PNG inspected); start_upgrades64/0, ui_input119/0, combat_parity194/0, combat_gate30/0. Exact logs/hashes in PERF_FLARE_TEXT_20261024.md. Initial fixture preload failure and polygon error fixed; final logs only known certificate-store warning. MCP individual-file diagnostics checked0, so not counted as compile proof; real tests compile changed scripts.
- Correct MCP project, no scene open/not playing. No visible window/audio/settings change, no commit/export. Human eye comfort/full combat visual check pending. Claim released; next user approves performance implementation, current Astra/implementation owner follows prioritised plan. Leaderboard staging still pending; queue22/31(71%) unchanged.

## 2026-10-24 — Codex — CUTTER-SHARED-SYNC and reported combat bugs

- Implemented the user's post-floor cutter rule: unchanged 30/25/20/15/10/5 schedule, first 5-second spawn at 100k, then +50k per successful spawn. A blocked slot does not consume a tier.
- Fixed cross-PC divergence caused by merging PC-local rows/details into the shared list. Shared mode now displays only the server-confirmed cache; outbox remains durable and is shown as unranked pending. Ranking entry refreshes immediately and open views poll remote edit/delete. Live server read: HTTP200/21 rows; this PC held 20 cached rows before refresh.
- Removed the 20-second card auto-pick. Fixed Piercer base + perk bounce from max(1,1) to 2. Fixed laser's hard-coded y=78 wall by using the current arena/tutorial bounds.
- Cutter lethal/revive was tested through the actual swept path and passes: revive charge consumed, full HP, 3 s invulnerability, no death. Thus the observed failure is not reproduced in current source and may be the older EXE; keep human verification open.
- Focused evidence: cutter/shared29/0, reported bugs5/0, auto-pick3/0, shared37/0, HTTP11/0, Worker10/0, boss67/0, lethal8/0, start64/0, ult29/0, input119/0, combat194/0, mixed soak18/0. Funplay core12/combat12/meta8 compile errors0, editor idle/errors0. Full diagnostic72:54 pass/18 pre-existing/stale failures; no claim of clean release. No commit/export/deployment. Details: CUTTER_SHARED_COMBAT_FIXES_20261024.md. Queue22/31(71%) unchanged; next HUMAN tests one new EXE on two PCs.

## 2026-10-24 — Codex — COMBAT-POLISH-20261024

- Boss health loss is now a short 0.3-second white damage indication instead of a persistent collapsing ghost. Only the aimed 절단자 gets one boss bar; it fades when the player passes beneath it.
- Flare flame motion is calmer, its visible emission cadence follows attack speed, returning flame adds one full-damage infinite-pierce pass, and the wall-bounce perk adds a reflected cone using the current arena bounds.
- Current HP is clamped to maximum. The real lethal/cutter path consumes revival and restores full HP with 3 seconds of invulnerability. Parry now triples passive ultimate gain (+200%).
- Prism attacks 0.5 seconds after entering view. 공허 지뢰 is stationary and, on proximity or lethal damage, warns/whitens for one second before one explosion. The former 폭발 meteor is removed from implemented spawn kinds.
- Card draws warn during the final ten seconds and auto-pick at 30 seconds. Fixed the blanket Korean `적` replacement that produced `무운석`/broken suffixes; damage source `chain` is shown as `연쇄 번개`. Evolved 종말의 관측자 health/text is 30,000.
- Quiet evidence: combat_polish_1024 8/0, auto_pick 3/0, advanced_special_batch 44/0, death_sequence 58/0, lethal_rush 8/0, boss_moves 167/0, card_lines 85/0. `user_batch_1016c_test.gd` timed out and is not claimed; its old multi-cutter-bar expectations conflict with the new one-bar rule. Funplay whole-project diagnostics also found stale errors only inside `.claude/worktrees/pensive-volhard-5b322e`, not the active scripts.
- NOT VERIFIED: human judgement of the Flare reflected/returning shape, boss-bar overlap fade, and mine whitening. No visible game launch, audio, export, commit, deployment, or settings change. Performance optimization remains intentionally separate until these behavior changes are accepted.

## 2026-10-24 — Codex — upward ship rebalance

- Kept Swift unchanged and raised the other five ships toward its power budget. Orion gained damage/crit/modest mobility; Flare gained damage/rate/range/survivability; Splitter gained damage/rate/HP/projectile speed; Titan lost its dash penalty and gained damage/rate/projectile speed; Piercer gained damage/rate/mobility/projectile speed.
- Splitter's Lightning Storm now forces every main-gun volley to critical, including the main-gun-derived laser/mirror paths that receive the volley critical flag. Updated the selection description.
- Raised weaker starting upgrades: Orion twin/collapse, Flare focus/chain radius, Splitter refund, all three Titan choices, and Piercer refract/infinite/rift healing. Updated every displayed number with the data.
- Evidence: start_upgrades 65/0, ship_sim 20/0; Funplay active scripts 103 checked/0 errors. A requested but nonexistent `ship_select_test.gd` was not run and is not claimed. Human balance testing remains required; no export/commit.

## 2026-10-25 — Codex GPT-6 / user-confirmed Astra — POST-PLAYTEST-FIXES-20261025

- Analyzed two real performance captures (527.5 s/2,608 samples and 261.9 s/1,298 samples). Primary measured bottleneck is enemy/meteor iteration and drawing; final boss P3 averaged 43.2 FPS with up to 2,712 draw calls. Periodic 140–150 ms stalls also occurred at low entity counts, implicating UI/resource/file spikes in addition to combat load.
- Removed the clearest card-pick stall source: settled cards no longer redraw complex vectors every frame; special rays/arcs/motes were reduced. Full P3 draw-call batching remains a separate optimization batch.
- Implemented the reported combat/UI/card fixes: moving void mine that finishes its current attack before a 1 s white detonation warning; passive ultimate charge +200% replacing active parry; 100% infinite-pierce Flare return; Orion final base attack 25 and 1 s twin-shot attack lock; rarity-only codex; ALT perk selection/test-stat refresh; special-card reverse face/three-stage behavior; cutter targeting, separation, boss marking and +10,000 HP/+1% size/range per late tier; mid boss 5,000 HP; orbit collision 1,000%; Flare card exclusions and incendiary cap 1.
- Cloudflare Worker deployed with 4 MB performance payload support, version `b35b163b-7670-4f8c-b401-59eeb9e2701a6`. Live authenticated leaderboard read returned HTTP 200/65 rows. Future performance sessions queue durably and upload on exit; old captures lack the new run metadata and were intentionally not forged/uploaded.
- Evidence: Funplay final validation of run.gd/card_view.gd/test_zone.gd/ship_select.gd 0 diagnostics; performance cloud queue 0 failures; combat polish 8/0; special balance 28/0; start upgrades 65/0; reported combat bugs 5/0; auto pick 3/0; codex book 34/0; operational UI 85/0; UI input gate 119/0; shared leaderboard 37/0; shared leaderboard HTTP 11/0.
- Exported `Stellaria_1.exe` (139,627,080 bytes, 2026-10-25 15:14:19). HUMAN verification is still required for Flare eye comfort, special-card reverse layout, ALT perk UX, and delayed two-PC leaderboard sync. NOT VERIFIED.

## 2026-10-25 — Codex GPT-6 — post-crash static re-audit

- User reported a memory-read crash and foreground input failure after the previous EXE launch. Prior smoke failed with log-open error/timeout and was terminated; it is NOT launch verification. Driver causation is unproven. No engine/game launch, termination, window interaction, export or deployment in this follow-up.
- Corrected fixed-window boss damage display, special draw replacement/reverse/redraw issues, delayed-perk charge carry, Flare double_tap DPS, card recommendation snapshot/formulas, redundant boss-hit outline capture, and unknown Worker route response. Exact changed paths and unfinished items: STATIC_REAUDIT_20261025.md.
- Local Worker tests: initial 9/10, corrected route then 10/10 using direct Node execution (node --test child spawn was denied). Changed-source diff whitespace check passed. New post_playtest_audit_test.gd covers charge carry/Flare burst/boss window but is NOT RUN. No current GDScript compile/runtime claim. Latest EXE predates these fixes. Queue22/31 unchanged, awaiting verification; next current GPT-6 static audit of F-key reset and conditional stat previews.

## 2026-10-25 — Codex GPT-6 — F-key and card compatibility follow-up

- Retained World render resources on test-zone upgrade resets, clearing effects/body caches and reconnecting only the renderer's state signals. Unified ship attack preview calculations and text; included actual focus/rate/Flare/triple-shot/burst factors. Added effect-based useless-card exclusions and promoted the actual generated double_tap card to legendary with lower draw weight (distinct from catalog double).
- Added ship_card_compatibility_test.gd across six ships, catalog cards and every generated line tier, with finite-state/application and preview assertions. NOT RUN: no Godot/EXE launch authorized after crash. Static whitespace checks only; no measured FPS improvement, compile success, deployment or new EXE claimed. See STATIC_REAUDIT_20261025.md for exact boundary. Queue22/31 unchanged. Next current GPT-6: remaining effect-specific combat checks and crash evidence; engine verification remains deferred.
## 2026-10-26 KST — BGM-INTEGRATION-20261025 — Codex (model/effort not exposed)

- User explicitly selected one normal combat track and three final-boss phase tracks generated with a shared 132 BPM / G-minor design. Imported them reproducibly through `tools/audio_pack/import_user_music.py` as aligned PCM16 stereo loops: 47 bars / 85.455 s / 44.1 kHz / -2 dBFS.
- `music_director.gd`: every ordinary sector key resolves to `music-gameplay.wav`; final-boss awake resolves to phase 3, so the authored set remains exactly three boss movements.
- `run.gd`: two bounded music players; phase changes wait for the next 132 BPM bar and then perform a 1.6 s equal-power crossfade. Same-path sector changes retain the playhead. WAV forward looping is enabled at runtime. SFX/gameplay behavior unchanged.
- Static evidence: Funplay validate_script returned 0 diagnostics for `run.gd`, `music_director.gd`, `boss_codex_music_test.gd`; scoped `git diff --check` passed; four outputs are sample-aligned and peak at -2.00 dBFS, boundary jumps 0.00278–0.01105. Whole-project scan's five errors are confined to a stale `.claude/worktrees/pensive-volhard-5b322e` tree and predate this scope.
- Runtime, audible transition, live boss timing and export verification deferred because the previous crash requires fresh explicit launch authorization. Human listening remains required; status `awaiting_verification`, not VERIFIED. Detailed report: `docs/ai/BGM_INTEGRATION_20261026.md`. Overall queue remains 22/31 (71.0%).
## 2026-10-27 — ROUND1-BOSS-SURVIVAL — Codex Sol light

- User switched from Astra to Sol light and instructed that verification run only once at the end of all production rounds. Exact UI effort is not independently exposed; no tests, Funplay runtime calls, export or visible launch were performed after that instruction.
- Orion basic upgrade 2's third-shot attack lock now excludes mid/final bosses, cutters and boss-marked enemies. Swift's ultimate freezes boss special/pattern advancement, animation clocks, final-boss eye plates and crusher shards together with their collision positions.
- Cutter arrivals now use 30 s to first arrival, then 25/20/15/10/5/5... gaps. The first arrival following a 5-second gap is 110,000 HP and each later successful arrival adds 10,000 HP. A blocked spawn does not consume a tier. The HUD retains the last-targeted living cutter when aim moves to another enemy and separates its HP bar from a countdown-only line.
- Final-boss recovery remains five seconds. Infected roll is 3%. Existing enemies stop receiving max/current-HP rescaling after final defeat; only newly spawned ordinary enemies capture the current threat multiplier, while cutters use their fixed schedule and never receive the 3%-per-second growth.
- Void mines retain proximity/lethal body arming and one-second warning. Infected child mines lose 10% max HP per second as their lifetime clock. Removed the old ordinary-mine path that repeatedly left travelling explosion zones; repeated lethal damage can no longer strand an armed mine at zero HP.
- Files changed for this round: `scripts/core/ship_kits.gd`, `scripts/core/run_state.gd`, `scripts/core/run.gd`, `scripts/combat/boss_flow.gd`, `scripts/combat/boss_fx.gd`, `scripts/combat/special_enemies.gd`, `scripts/ui/neon_kinds.gd`, scoped tests and coordination docs. The working tree already contained extensive user/Claude changes; none were discarded.
- Historical partial evidence from before the defer instruction: new round fixture 145/0, cutter 29/0, boss FX 23/0, boss moves 167/0 and updated void-mine fixture 24/0. These are not the requested final verification. Broad-suite output also contains unrelated/stale failures and is not a clean release claim.
- Status: source implementation complete, `awaiting_verification`; human feel/balance, final regression, runtime inspection and export remain. Overall queue remains 22/31 (71%); next production round proceeds with Sol light when the user requests it, and the user does nothing until the final combined verification/playtest.
## 2026-10-27 — ROUND2-AUDIO-CLEANUP — Codex Sol light

- Produced nine restrained WAV assets for enemy single/rapid/scatter fire, pulse-core fire, overlapping Flare fire, a small black-hole absorption sweep and two non-ultimate ship-special variants. Rebuilt four dash, four rush and one teleport cue with the existing clean-motion recipe, removing the pulsing low-mid engine character.
- Enemy kinds 6/7/8 now emit one distinct cue per attack rather than a generic cue per projectile; the pulse core has its own cue. Flare's cone and omnidirectional ring both use the new overlapping fire sound. Swift acceleration, Splitter's fifth-shot burst and Orion disruption use the restrained ship-special family rather than enemy dash/wave effects.
- Black-hole pull uses a short quiet absorption cue at a tighter cadence. Card flip returns to the base/original library stream; hover is now allowed over card buttons while card presses remain protected from duplicate click layers.
- Overall BGM level changed from 0.245 to 0.196 linear gain. `music-boss1*` receives an additional 0.90 factor so page one is slightly below page two, including correct per-stream gain during equal-power crossfades. Existing page-one phase files and selection routing remain in place.
- Boss pattern start audio is selected by action family (laser, dash, wave, blast, gravity or teleport), replacing the repeated generic `boss_skill` siren for the main pattern scheduler. Pattern timing and damage were not changed.
- Changed source: `scripts/combat/enemy_combat.gd`, `scripts/combat/special_enemies.gd`, `scripts/combat/boss_moves.gd`, `scripts/core/run_state.gd`, `scripts/core/run.gd`, `scripts/core/music_director.gd`, `assets/audio/sfx/director.gd`, `assets/audio/sfx/library_overrides.gd`, `tools/audio_pack/build_clean_combat_cues.py`; plus generated WAVs in `assets/audio/sfx/09_generated_light/`.
- No tests, Funplay calls, runtime launch, listening acceptance or export were performed, per the user's final-only verification instruction. The first system Python render attempt lacked NumPy; the bundled workspace Python then completed asset production. This is production evidence only, not audio-quality verification.
- Status `awaiting_verification`; queue22/31 (71%) unchanged. Next is production round 3 with Sol light. User action: request/confirm continuation; listening and combined verification remain postponed until the final round.
## 2026-10-27 — ROUND3-TEST-PERK-WINDOW — Codex Sol light

- `PerkPicker.reset_context()` now closes the picker and clears readiness, choices, hover, tier, animation, prompt visibility and card visibility. `TestZone.choose()` invokes it before replacing the preview state whenever the observed ship changes, preventing a previous ship's pair or open panel from surviving even one refresh frame.
- `PerkPicker.occlusion_rect()` exposes either the closed prompt rectangle or the open selection band. TestZone transforms that rectangle through the picker's position/scale and applies the same 0.3 overlap alpha and recovery speed used by its copied in-game HUD when the preview ship crosses it.
- The compact test preview no longer draws the bottom `[1] [2]...` instruction line; the full in-game picker retains it.
- Changed files: `scripts/ui/perk_picker.gd`, `scripts/ui/test_zone.gd`, and coordination docs. Gameplay perk effects, selection costs, card balance and other UI were not changed.
- Per user instruction, no tests, Funplay runtime inspection, capture, visible launch or export were run. Status `awaiting_verification`; queue22/31 (71%) unchanged. Next is production round 4 with Sol light; user action is only to confirm continuation, with all visual/runtime verification held for the final pass.
## 2026-10-27 — ROUND4-CARD-PERK-CATALOG — Codex Sol light

- Raised condition-dependent full-health, shield-present, missing-health, repeated-target and burning-target card values by roughly 1.25x from their prior values. Missing-health cards now explicitly say they ramp linearly until 70% HP is missing and reach the displayed full bonus at 30% current HP or below. Removed `%p` notation from line and special-card text.
- Applied the user's exact conversion direction: 강철 환산 and 방벽 환산 calculate per 10 combined durability/shield; 강철 환산 starts at 2% for common. 거목 now calculates per 25 maximum HP. Runtime formulas and catalogue text use the same divisors.
- When the laser perk transforms projectiles into infinite-speed/infinite-pierce beams, further pierce, homing and projectile-speed cards are removed from subsequent offers for every ship, including Flare.
- Catalogue composition is re-sorted by actual rarity after ordinary cards, line cards and specials are combined; perks follow the rarity groups and unusable entries remain in their final section. Common rows now display `일반`; right-side rarity/owned text reserves space for the scrollbar.
- An attribute-line entry page now shows only the selected row's rarity/value and owned count rather than presenting all seven values as if one card granted them all. Perk rows/pages use first/second/third gauge selection wording and no longer claim LV 10/20/30 gates.
- The revival perk's existing `last_word_used` latch already enforces one activation per run; no second system was added. Existing three-stage special-card state/application code was retained because the available recorded request does not provide a newer concrete replacement value to apply safely.
- Changed files: `scripts/core/card_lines.gd`, `scripts/combat/synergy.gd`, `scripts/core/card_rules.gd`, `scripts/core/run_state.gd`, `scripts/ui/codex_book.gd`, `scripts/ui/info_panel.gd`, and coordination docs.
- No tests, Funplay inspection, capture, launch or export were run by explicit user request. Status `awaiting_verification`; queue22/31 (71%) unchanged. Next is round 5/final combined inspection and verification under the model the user selects; user action is to confirm continuation.
## 2026-10-27 KST — Claude 중단 작업 본체 통합 및 밸런스 진단 — Codex Sol medium

- 별도 Claude worktree의 작업 `Fix two pre-existing failing test suites`는 실제로 커밋 `b9d000c`까지 완료됐지만 본체 `main`에는 합쳐지지 않았음을 확인했다. 거대한 오래된 worktree 커밋을 cherry-pick하지 않고 검증된 테스트 변경만 수동 통합했다.
- `tests/event_meta_gate_test.gd`: FakeRun에 현재 RunState 계약의 `ship_id` 기본값을 추가. 결과 `EVENT_META_GATE checks=131 failures=0`, `validation/quiet-event_meta_gate_test-14b2ea5352b441c092f53a55aeb27821.log`.
- `tests/theme_render_test.gd`: 삭제된 Pretendard SemiBold/Bold 검사를 현재 `fonts.gd` 역할 6종 검사로 교체. 이후 현재 월드 렌더러가 요구하는 buff pickup `age`가 테스트 픽스처에 없어 중단되는 것을 재현하고, 해당 테스트 데이터에 `age: 0.0`을 추가했다. 결과 `THEME_RENDER checks=63 failures=0`, `validation/quiet-theme_render_test-7930091c2e70463ba5e9259555f4c5ab.log`.
- 밸런스는 수정하지 않고 현재 계산기를 진단 실행했다. 기체 보고서 `validation/quiet-ship_report-5f4b0712a82144b1a8be4d0e683b1677.log`, 카드 보고서 `validation/quiet-card_report-a1188f3d0796498bb6871462e1259e29.log`. 자동 모델상 Swift/Piercer 기본 단일 DPS가 낮고, orbit 계열은 동급 대비 매우 높으며 일부 조건/시너지 카드는 현재 상태에서는 0점으로 측정되어 실제 발동 상태별 후속 평가가 필요하다.
- `special_mixed_soak_test.gd`는 이미 삭제된 공허 지뢰 이동 폭발 장판 `mine_zones`를 필수 위험 컬렉션으로 세던 낡은 기대를 제거했다. 15/60/120 FPS에서 각각 시뮬레이션 120초를 완주하고 전체 23종·잔존 위험 5종·상한/유한성/일시정지를 검증해 18/0. 증거 `validation/quiet-special_mixed_soak_test-733d20e3e9da40a5b19432a13ab551d6.log`.
- 구현·검증 모델: Codex GPT-5.6 Sol, 사용자 선택 medium. 전체 ROUND5 검증 claim은 계속 유지한다.
## 2026-10-27 KST — 밸런스·스페셜 문구·감염 색 후속 — Codex Sol medium

- 기체 기본 화력 격차 완화: Orion weapon damage 1.35→1.15, Swift 0.55→0.80, Piercer 1.3→2.3, Titan 시작 rate 보너스 0.40→0.25. 같은 계산기의 단일 DPS는 Orion 115.8→98.7, Swift 35.4→51.5, Piercer 42.3→74.9, Titan 80.0→71.4. Flare/Splitter는 유지했다. Piercer의 높은 군중값은 기본 관통 역할을 반영한다.
- 궤도 위성 직접 충돌이 설명 250%와 달리 실제 1000%였던 오류를 `ORBIT_HIT 10.0→2.5`로 일치시켰고 카드 가치 모델도 동일하게 교정했다. 평균 평가: orbit 71.8→20.2, eternal_orbit 203.3→48.7, celestial_orbit 400.7→91.3.
- `data/source_catalog.json`에 남은 스페셜 치명 카드 `%p`를 `%`로 수정하고 치명타 확률/피해를 별도 줄로 분리했다. `CardRules.SPECIAL_STAGES`의 공격력/공격 속도와 치명타 확률/피해도 각각 별도 줄로 분리했다. CardText가 `대쉬`/`대시`를 이동 계열 색으로 표시한다. `rg '%p' data/source_catalog.json scripts` 결과 0건.
- 감염 색: 돌진/연쇄 돌진의 고정 주황 팔레트에 보라 override를 전달한다. 감염 혜성은 몸체, 후방 결정, 짧은 광선과 발광을 보라 팔레트로 바꾸고, 생성되는 모든 혜성 트레일 점에 감염 상태를 보존하여 긴 피해 트레일과 끝 cap까지 보라색으로 렌더한다.
- Funplay `validate_script`: 변경 GDScript 10개 모두 diagnostics 0. 자동 증거: card_effects 87/0, card_lines 85/0, special_enemies 28/0, special_integration 64/0, theme_render 63/0. 새 ship report `validation/quiet-ship_report-6f2b99415edd455da4d102fadebdfacc.log`; 새 card report `validation/quiet-card_report-da870cad23714c9d998ebe9903efcbec.log`.
- 감염 보라 팔레트의 실제 색감은 자동 구조/렌더 테스트만 통과했으며 사람 눈의 최종 런타임 확인은 아직 필요하다. 전체 ROUND5 claim은 계속 유지한다.

## 2026-10-27 KST — 부화 위성·성간 파쇄자 궤도 및 역할 기반 기체 재점검 — Codex Sol medium

- 감염된 부화(kind 21)는 실제로 10회 소환/재장전하지만 그림은 일반형 `HATCH_TOTAL=5`를 사용하던 불일치를 수정했다. 감염형은 `INFECTED_HATCH_TOTAL=10`과 현재 남은 charge를 기준으로 위성 10개를 균등 배치하고 소환할 때 하나씩 줄어든다. 일반형의 5개/2초 규칙은 변경하지 않았다.
- 성간 파쇄자 주변의 가장 작은 운석 9개가 각기 다른 각속도로 돌아 장시간 뒤 한쪽에 모이던 공식을 공통 각속도 + `TAU/9` 고정 위상으로 변경했다. 반지름 차이는 유지하되 각도 분포는 계속 균등하다.
- 이전 기체 변경이 기본 화력 수치 중심이었던 점을 인정하고, 단일/군중/EHP/속도/대쉬 및 고유 조건을 함께 재점검했다. 현재 보고서는 Orion 98.7/98.7, Flare 93.9/89.5, Splitter 59.4/101.0, Titan 71.4/71.4(EHP 404), Swift 51.5/51.5(속도 1.46·대쉬 4·빙결 대상 +30%), Piercer 74.9/149.8(관통 성장)이다. 이 역할 분포를 훼손하는 추가 수치 평준화는 하지 않았고, Piercer 설명을 실제 역할인 다수전 강점/흩어진 소수전 약점으로 바로잡았다.
- 프로젝트 실측 총량은 약 4.015 GB. 주원인은 `validation` 2.447 GB(그중 `boss_gifs` 1.995 GB), `.git` 623 MB, `.claude/worktrees` 285.2 MB, `tools/audio_pack` 165.5 MB, 루트 Windows export 2개 약 262.7 MB, `assets/audio` 111.1 MB, `.godot/imported` 63.7 MB이다. 사용자는 이유만 요청했으므로 삭제/정리는 하지 않았다.
- 검증: Funplay `validate_script` (`neon_kinds.gd`, `ships.gd`) diagnostics 0; `theme_render_test` 63/0; `ship_report` 정상 실행. `hatching_enemy_test`의 소환 관련 검사는 통과했으나 이번 변경과 무관한 XP 기대값 2건이 현재 규칙과 불일치해 전체 20/22이며 임의 수정하지 않았다. 감염 부화 10개와 장시간 궤도 모양은 사람 눈 런타임 확인이 남아 있다.

## 2026-10-27 KST — 감염 돌진 본체 색 수정 및 기체 전체 밸런스 감사 — Codex Sol medium

- 사용자 화면에서 감염 돌진 운석의 트레일만 보라색이고 결정 본체는 주황색인 현상을 재확인했다. `NeonSpecials.dash`가 override 색을 불꽃/발광에는 사용하면서 `_crystal` 호출에서 `colour_of(chain)`으로 원래 색을 다시 강제한 것이 원인이었다. 본체도 최종 `colour`을 사용하게 변경했다.
- `world.gd`가 모든 감염 운석 위에 별도로 그리던 보라색 원과 원형 발광을 제거했다. 감염 여부는 본체 팔레트와 트레일 자체로만 구분한다.
- 사용자 지시에 따라 밸런스 수치는 추가 변경하지 않았다. 기본 무기/기체 보정, 기체별 3종 시작 업그레이드, 공용 특전 6종, 궁극기 충전율과 일반전/보스전 코드를 함께 감사했다. 핵심 문제는 공용 `궁극 가속`이 자동 충전 3배와 0.5초 전방위 방어/2초 쿨 패링을 동시에 가진 점, 레이저가 다탄수 기체에서 중복 이득을 얻고 Piercer 고유 탄환 정체성을 지우는 점, 일부 시작 업그레이드가 일반전 또는 보스전에서 사실상 무효가 되는 점이다. 상세 평가는 사용자 보고에 제공한다.
- Funplay 진단: `neon_specials.gd`, `world.gd` diagnostics 0. `special_enemies_test` 28/0. `theme_render_test`는 기능 검사는 진행됐으나 기존 메테오 통합 mesh 점수 기대 `>600`에 477로 1건 실패(62/63); 감염 원 제거/색 전달과 직접 관련 없는 오래된 렌더 수량 기준으로 분류하고 임의 수정하지 않았다.

## 2026-10-27 KST — 사용자 지정 기체·기본 업그레이드 밸런스 패치 — Codex Sol medium

- 플레어: 시작 체력 80, 이동 속도 185. `전방위 화염`은 현재 화염에 맞는 적 수마다 모든 대상 피해가 +10%씩 증가한다.
- `궁극 가속`: 자동 궁극기 충전 +200%(총 3배)만 유지하고 기존 능동 패링/방어 동작을 제거했다. 숨겨져 있던 패링 UI는 이미 비표시 상태였다.
- 스플리터: 기본 치명타율 10%, 공격 입력 속도 초당 1.7회. 매 입력은 같은 피해의 두 발을 0.07초 간격으로 발사한다. `분열` 주기는 일반 1+1 공격 세 번 뒤 네 번째 입력에서 4+4발이며 반복된다. 기존 연속 사격 카드는 이 내장 후속탄 이후 70% 후속 사격을 추가한다. 카드 가치/기체 미리보기 모델도 평균 발수 3.5발/입력으로 갱신했다.
- 타이탄: `철벽 요새` 6→3초, 고유 궁극기 충전 배율 0.9→2.5. 방벽 파괴로 자동 발동하는 `비상 요새`는 1.5→1초이며 충전 배율을 사용하지 않는다. 3초 동안 0.2초마다 들이받으면 기존 1000%가 아니라 약 600% 충전까지 도달하는 것이 현재 의도된 결과다.
- 오리온 `집중 교란`: 세 번째 주포가 기본 피해 150%를 먼저 적용한 뒤 확정 치명타(x2), 공격 봉쇄 반경 50→75. 즉 기본 치명 배율에서 최종 300% 탄이다.
- 스위프트 `광속 콤보`: 선택 시 모든 기본 피해 x0.9 패널티. 피어서 `굴절 분열`: 분열탄 각 175→150%.
- 검증: 변경 GDScript 7개 Funplay diagnostics 0. `start_upgrades_test` 68/0, `perk_test` 52/0, `ultimates_test` 29/0. 갱신된 기본 역할 모델은 Splitter single 55.7/crowd 94.6, Flare EHP 123/speed 0.88. `ship_test`의 새 기체 규칙 검사는 통과했으나 기존 App 설정 저장/재읽기 2건은 별도 환경 문제로 남아 있다.
- 후속 밸런스 관찰점(수치 미변경): 타이탄이 궁극 가속까지 고르면 수동 궁 충전이 킬 제외 약 9.5초가 되어 3초 무적의 이론상 가동률이 높다. 전방위 화염은 대상 수 무제한 선형 증가라 10마리 +100%, 20마리 +200%가 되므로 실제 혼잡전에서 상한 필요 여부를 판단해야 한다.
- 2026-10-27 KST — Codex GPT-5.6 Sol, user-selected medium effort (exact UI effort not independently exposed), ROUND5-FINAL-VERIFICATION-20261027 follow-up. Corrected the latest balance interpretation: Titan `CHARGE_RATE` returned to 0.90 and blocked fortress damage is stored at 2.5x; Orion 집중 교란 is 200% final including guaranteed crit; Flare 전방위 화염 is +5% per attacked enemy. Reworked infection presentation to deep purple (`#7418d6`) with navy/near-black faces and matching dark comet/trail gradients, including the ordinary-meteor body path that previously ignored infection colour. Changed: `scripts/core/ultimates.gd`, `scripts/core/run_state.gd`, `scripts/core/start_upgrades.gd`, `scripts/combat/world.gd`, `scripts/ui/neon_kinds.gd`, focused assertions in `tests/start_upgrades_test.gd` and `tests/ultimates_test.gd`, plus state docs. Evidence: five directly changed implementation scripts individually validated by official Funplay at 0 diagnostics; final focused quiet tests `start_upgrades_test` 68/0 (`validation/quiet-start_upgrades_test-e35c383e6a6f4947a234b1280f6c8cc4.log`), `ultimates_test` 29/0 (`validation/quiet-ultimates_test-ffc8e379cb2e47de9ed68740fb435908.log`), `theme_render_test` 63/0 (`validation/quiet-theme_render_test-632d5d5b178d482bb9ba897ce28a435b.log`), and ship role report (`validation/quiet-ship_report-51cf38b389134097a62eea5b09dc00d5.log`). Full-project Funplay scan still reports five pre-existing errors only under the unrelated `res://.claude/worktrees/pensive-volhard-5b322e/` copy; live console error query is empty. Human visual and balance acceptance pending; no tutorial implementation was started—options were requested for design review only.
- 2026-10-27 KST — Cursor-only expedited follow-up by user request. `scripts/ui/aim_point.gd` now draws a larger hollow reticle with a fixed white inner stroke and a GPU screen-sampling outer stroke that averages nearby pixels, uses their complement, and falls back to near-black/white when complementary luminance contrast is insufficient. `scripts/ui/main_menu.gd` adds the same AimPoint on a top CanvasLayer, replacing the native pointer in menus as well as gameplay. No validation or game launch was performed because the user explicitly requested an immediate unverified implementation under the remaining usage limit.
- 2026-10-27 KST — Codex follow-up batch 1 from the user's consolidated queue. Implemented: `levelup_fx.gd` lower-foot gradients/crossing lances/floor glow; `card_view.gd` animated redraw cadence 30→60 Hz; new tier-7 `성핵 충전` card in `source_catalog.json` with cumulative +15/+40/+70% gain through `run_state.gd::add_ult`; `궁극 가속` automatic-only bonus +200→+150% (total passive multiplier 3.0→2.5). Updated `card_rules.gd`, `synergy.gd` and focused assertions. Evidence: changed scripts Funplay validation 0 diagnostics; `perk_test` 52/0 (`validation/quiet-perk_test-d4c4d0222ff346a58302efc24f3a0cac.log`). New assertions also passed in `special_balance_1024_test` and `combat_polish_1024_test`; each suite retains one unrelated pre-existing failure respectively for stale Titan base stats and stale void-mine warning behavior (`validation/quiet-special_balance_1024_test-36df6215f649446caced005d6e320cae.log`, `validation/quiet-combat_polish_1024_test-b3131e9ee1404f1e832c1a4a8d81c42e.log`). Human visual/card-feel acceptance pending. Next queue bundle: rarity/reveal/special-card audio and card preview/replacement/reroll UI behavior.
- 2026-10-27 KST — Codex follow-up batch 2. Card reveal audio uses the legacy flip timbre with ascending fixed pitch for all eight tiers. 전설/신화/신성/스페셜 add an accelerating roll stopped exactly at reveal, followed by the existing high-tier sting. Special RMB preview cycles every stage (e.g. owned stage 1: 2→3→1), performs a full turn, uses a desaturated informational face, and the purchase face shows the actual next effect plus current→after values including shield regeneration. Capped one-off special replacements replay their own face-down deal/reveal. Level reroll is now one button below each card, consumes one shared use, and preserves that card's exact rarity; remaining uses appear below. Changed: `card_rules.gd`, `run_state.gd`, `run.gd`, `card_view.gd`, SFX director/overrides, generated roll WAV/source, and focused assertion. Evidence: six changed GDScripts Funplay diagnostics 0; `card_effects_test` 87/0 (`validation/quiet-card_effects_test-84df0a117fee4e23a7c0062be921e85f.log`), `ui_input_gate_test` 119/0 (`validation/quiet-ui_input_gate_test-832ddcdc707049178047ae12cfdebaa0.log`). The new same-rarity assertion passed; `special_balance_1024_test` remains 33/1 only due its pre-existing stale Titan 0.4-rate expectation (`validation/quiet-special_balance_1024_test-67473d361cf44becb99360cdd12da96d.log`). Human listening/live visual acceptance pending; no export/commit.
- 2026-10-27 KST — Codex follow-up batch 3. Shielded and unshielded play now share one hull-centred collision radius, scaled with the drawn ship and slightly inset from it; the former 33 px forward shield-bubble collision was removed. Converted hostile bullets, enemy bodies/sweeps, boss lasers/zones/rings/slashes/marks/teleports, mines, comet trails, cutter dashes and orbit plates from mixed hard-coded 8.5/bubble paths to the shared state API. Shockwaves now hold at maximum range for exactly 1 s, then fade for 0.55 s with hit detection disabled during the fade. ESC current stats removed obsolete chest appraisal and added shield recharge delay, dash count, ultimate-gain bonus, projectile speed/size and bounce. Owned/card-catalog rows now append live current→next values when supported and a current accumulated value fallback otherwise. Changed seven implementation scripts plus focused tests. Evidence: all changed scripts Funplay diagnostics 0; special enemies 32/0 (`validation/quiet-special_enemies_test-48c7343840494a5bbfa3301dc4346817.log`), visual fixes 106/0 (`validation/quiet-visual_fixes_1020_test-95d36145d1ca420592d5181a87f9f355.log`), boss moves 167/0 (`validation/quiet-boss_moves_test-c499a428f748405c8e7c62a241f15879.log`), operational UI 85/0 (`validation/quiet-operational_ui_test-41c5599b81034484a5ee70a0ff43c808.log`). Human feel/visual acceptance pending; no export/commit.
- 2026-10-27 KST — Codex follow-up batch 4. Orion 집중 교란 now uses a dedicated clean, low-pitched derivative of the normal gun cue. A double-tap follow-up copies the exact special-projectile indices of its source volley, so the third-shot disrupt projectile is no longer replaced by an ordinary follow-up. Its area interruption now also affects bosses for exactly 0.5 s: movement remains available, while warning/dash/laser state and owned active pattern objects are stopped immediately. Rewind snapshots now retain aim, velocity and dash state; while Orion holds a ready ultimate the world draws a translucent ship at the five-second destination plus a sparse dotted route with brighter dash samples. Changed `run_state.gd`, `ship_kits.gd`, `ultimates.gd`, `world.gd`, SFX director/overrides, and focused test assertions. Evidence: six changed scripts official Funplay validation 0 diagnostics; `start_upgrades_test` 72/0 (`validation/quiet-start_upgrades_test-8907c25933ee4d7b9f495f4192be6bb0.log`), `ultimates_test` 29/0 (`validation/quiet-ultimates_test-271cb7a1f93642ec9ecf61dcb7156c9c.log`). Human visual/listening acceptance remains pending. Estimated remaining consolidated work: four bundles including final verification.
- 2026-10-27 KST — Codex follow-up batch 5, final-boss bundle. Restored the final boss's phase-1/2 body to the user's latest 15,000 health while preserving phase 3 at its independently tuned 30,000. Reworked the 4.2-second transition into three explicit beats: an apparent execution with whitening/cracking/tremor, an abrupt motionless interruption, then a rupture and awakened phase-3 expansion/title. Existing dedicated `boss2_p3` routing and audio asset were confirmed by test rather than rebuilt. Added a `final3` CPU-profile fixture. That runtime inspection exposed a per-frame error from batch 4's Orion preview (`ultimate_ready` did not exist); corrected it to `ult_ready`. After correction the headless phase-3 sample completed without script errors at ~7.28 ms wall/~7.63 ms script-process per frame, although headless GPU numbers and human gameplay feel remain non-authoritative. Evidence: changed implementation/test scripts official Funplay diagnostics 0; boss moves 167/0 (`validation/quiet-boss_moves_test-e84b2882f71d424db2f1aabe74392a3f.log`), boss foundation 67/0 (`validation/quiet-boss_foundation_test-373f5468128d401a8d23bc30578d73c0.log`), boss integration 100/0 (`validation/quiet-boss_integration_test-5c4dee5d5c6141d79cb43731a103b88e.log`), boss codex/music 70/0 (`validation/quiet-boss_codex_music_test-f1a473e552c54dd4906730c460bf67b2.log`), profile `validation/profile-final3-fixed-20261027.log`. Estimated remaining consolidated work: three bundles including final verification.
- 2026-10-27 KST — Codex follow-up batch 6, card audit. `완전무결` now has the requested 90% accumulated cap in both offer data and the actual full-health hit calculation (formerly independently clamped to 50%). Removed `피의 대가` from new offers because it was an exact duplicate of `벼랑 끝 분노`; legacy `blood_price` stats remain calculated so old saves retain their effect. Low-health attack/rate descriptions now state the exact linear rule (each 1% missing health applies 1/70 of the displayed maximum, full at 30% HP), and same-target damage/rate descriptions state that the cap is five accumulated hits. Existing implementations were confirmed for same-rarity per-card reroll, three-stage special totals/current→after display, immediate epic/legendary/mythic wish grants, replacement animations and upgrade availability filtering. The earlier idea of a guaranteed category containing a card-tier upgrade/permanent extra-choice card is not present in the recorded implementation and has no exact approved values, so it was not invented. Explosion cards inherit their source bullet/attack damage, and orbit/drone/seeker summons explicitly scale from `attack_damage()` plus summon modifiers. Evidence: changed scripts official Funplay diagnostics 0; card lines 88/0 (`validation/quiet-card_lines_test-4171f5b909144e60a59ac6668ae024dd.log`), card effects 87/0 (`validation/quiet-card_effects_test-83999c5c100a44fea083c751517ab2b6.log`), special balance 33/0 after updating its stale Titan 0.4 expectation to the current 0.25 (`validation/quiet-special_balance_1024_test-1748af95db5f4c809233032605954cdc.log`), UI input 119/0 (`validation/quiet-ui_input_gate_test-c08ac54e312649d1bc4519678b223d16.log`), codex 34/0 (`validation/quiet-codex_book_test-7e8c81ad88804baa81827a35290b9bd4.log`). Estimated remaining consolidated work: two bundles including final verification.
- 2026-10-28 KST — Codex follow-up batch 7, audio/sniper bundle. The sniper now stops tracking for the requested final 0.10 s (formerly 0.06 s) and emits a dedicated warning event whose concise lethal-warning timbre is mixed 5 dB below the general lethal warning. ESC pause now changes boss/gameplay music to the calm legacy early movement immediately; the main menu uses the same calm loop at a lower level, and a rapid resume cancels an in-progress pause crossfade instead of finishing the stale transition. Rebuilt the zero-install listener as a 133-file Korean catalogue with gameplay names and technical paths, including `오리온 기본 공격 증폭` and `저격 운석 발사`. Changed implementation: `special_enemies.gd`, SFX director/overrides, `music_director.gd`, `run.gd`, `main_menu.gd`; generator/output and focused assertions. Evidence: all eight affected GDScripts/test scripts individually pass official Funplay validation with 0 diagnostics; boss/codex/music 71/0 (`validation/quiet-boss_codex_music_test-71e42710b56644a39e6ac9dc22f4eb04.log`); existing special-enemy suite 32/0 (`validation/quiet-special_enemies_test-c4553dd97b094cf4a1a505bd5e465c95.log`); generated listener contains 133 WAVs and scoped diff check passes. `enemy_logic_fixes_test` and `ranged_support_batch_test` still fail on eight/five pre-existing stale expectations outside this bundle (removed ordinary slots/summon decay and later amplifier/laser-width balance); their sniper path ran without a sniper-specific failure, but those suites are not claimed passed. Whole-project Funplay scan still reports only five stale `.claude/worktrees/pensive-volhard-5b322e` errors. Historical editor console also contains repeated polygon-triangulation errors; no new visible run was started and editor remains stopped. Human listening and pause/menu feel remain pending. Estimated remaining consolidated work: one final verification/report bundle.
- 2026-10-28 KST — Codex GPT-5.6 Sol medium lightweight integration check before Opus 5.5 deep verification. Active `res://scripts` scan: 103 scripts/0 diagnostics. Quiet focused suites: card effects 87/0, starting upgrades 72/0, ultimates 29/0, boss/codex/music 71/0, special enemies 32/0, UI input gate 119/0, operational UI 85/0. `combat_polish_1024_test` initially had one stale assertion expecting a full 1.00 s warning after already simulating 0.01 s; aligned the assertion with the actual 0.99 s remaining time and it passes 8/0 (`validation/quiet-combat_polish_1024_test-1cb758f6caf64c24910b75618b185d74.log`). Visible Funplay runtime checks opened both main and run scenes: runtime bridge healthy, main menu created `MenuMusic` and `AimPoint`, run created HUD/world/two music players, live FPS snapshots 229–240/Editor performance 130–145, and fresh console errors 0. Final-boss P3 no-window profile exposed three zero-area prism death polygons at `meteor_deaths.gd:70`; guarded the terminal 2% fade so collapsed hexagons are not submitted. Theme/render then passed 63/0 (`validation/quiet-theme_render_test-12f5e882bfb340528ba8d60ec13d5726.log`). Re-profile produced no polygon/script/resource errors and measured 13.93 ms wall, 2.72 ms render CPU, 2.62 ms GPU, 0.22 ms simulation, 1,359 draw calls (`validation/profile-final3-light-fixed-20261028.log`), versus the pre-fix sample's 16.75/3.38/3.27 ms and 1,418 calls. This is one local sample, not proof that all boss hitching is solved. Editor restored to `main.tscn` and stopped; active scripts remain 0 diagnostics. Deep all-suite, long-soak, all-ship, audio-listening and final acceptance remain assigned to Opus 5.5.
- 2026-10-28 KST — Codex Sol medium, 핵심 스페셜 보장/튜토리얼 사전 설계. Funplay로 Godot 4.6.3 편집기 연결과 정지 상태를 확인하고 실제 카탈로그·추첨 경로를 재검사했다. 사용자가 지정한 세 핵심 종류 중 현재 구현된 것은 `special_reroll`뿐이며, 카드 등급 상승과 영구 선택지 +1은 카탈로그·효과 코드에 존재하지 않고 승인된 단계/수치도 없다. 두 효과를 임의로 발명하지 않았으며 구현 파일은 변경하지 않았다. `docs/ai/SPECIAL_GUARANTEE_AND_TUTORIAL_PLAN_20261028.md`에 세 카드 보장 알고리즘, 상한/교체/결정성 예외, 검증 항목과 출격 준비+실전 튜토리얼의 화면 틀·모든 미세 단계·HP 1 안전장치·상단 건너뛰기·속성/기본 업그레이드 시험장·미니 보스·저장 격리·완료 조건을 확정했다. 신규 두 카드의 정확한 동작 확인 후 구현을 재개해야 하므로 테스트는 실행하지 않았다.
- 2026-10-28 KST — Codex Sol medium, 포신/후속탄 및 튜토리얼 프로토타입. `쌍열 포신`과 생성형 전설 `이중 격발`에 각각 동급 전설 카드 대비 1.5배 가중치를 적용했고, 스플리터에서도 이중 격발이 계속 구매 가능함을 명시적으로 검증했다. 이중 격발 후속 사격은 오리온 집중 교란 특수탄을 더 이상 복제하지 않으며 첫 특수탄만 남는다. 기존 스플리터 고유 0.07초 후속 사격과 카드 후속 사격의 연속 구조는 유지했다. 메뉴에 `튜토리얼 체험 / T`를 추가하고, 기체 선택 화면에 3페이지 준비 안내(역할·속성, F 기본 업그레이드/ALT 특전/SPACE 궁극기 시험, 기록 비저장)를 연결했다. 선택 기체와 시험장 기본 업그레이드가 튜토리얼 런에 적용되고, 기존 9단계 이동→사격/경험치→카드→대쉬→회피→궁극기→보호막/체력→특전 설명→미니 보스 흐름을 실제 메뉴에서 시작할 수 있다. 튜토리얼 피해는 체력 1에서 멈추며, 건너뛰기 버튼은 상단 우측(점수판 아래)으로 옮겼다. Funplay 변경 스크립트 진단 0; 집중 테스트 `card_lines` 90/0, `start_upgrades` 72/0, `tutorial` 53/0, `operational_ui` 87/0. Funplay 실제 1280×720에서 준비 안내와 실전 첫 단계를 캡처했고 새 콘솔 오류 0; 캡처는 `validation/tutorial-prototype-20261028.png`, `validation/tutorial-run-prototype-20261028.png`. 현재는 방향 확인용 프로토타입이며 단계별 고급 연출·속성 패널 직접 조작·특전 실선택·완료 저장 버전 관리는 상세 계획의 후속 품질 작업으로 남는다.

## 2026-10-28 KST — ROUND6 단계형 포신·조준점·Claude 인수인계 — Codex GPT-5.6 Sol medium

- 구현 모델/노력: Codex GPT-5.6 Sol, 사용자 지정 medium. 다음 독립 검증 모델: Claude Opus 5.5 High 권장. 실제 모델 선택은 Claude 실행 시 사용자가 확인해야 한다.
- `쌍열 포신`과 `이중 격발`을 각각 전설→신화→신성 3회 획득선으로 완성했다. 전설/신화는 탄 1발 추가, 신성은 2발 추가여서 최종 +4발이다. 사용자의 “피해 감소율 70→50”은 추가 탄 실피해 30%→50%→100%로 해석했고, 승급 시 기존 추가 탄에도 최신 단계 배율이 일괄 적용된다.
- 기존 고정 1.5배를 제거하고 family(`barrel`, `double_tap`)×등급(전설/신화/신성)별 독립 pity를 적용했다. 해당 등급에서 목표가 나오지 않을 때 +0.1배씩, 10회 누락 시 최대 2.0배다. 아직 잠긴 신화/신성도 같은 등급 제시가 발생하면 내부 miss가 누적되고, 실제 목표가 offer에 등장한 family/tier만 초기화된다.
- 카드 후속 사격은 원래 탄 수와 현재 단계 피해 배율을 따르되 `_volley(..., allow_special=false)`로 발사한다. 따라서 오리온 교란탄, 스위프트 가속탄, 스플리터 고유빔, 거울탄 등 파생 특수탄은 두 번 발사되지 않는다. 사용자 설명에서 불필요한 `0.07/0.08초` 문구를 제거했다.
- 조준점은 ±12px/두꺼운 흰색 구조에서 ±9px/5px 암 구조로 줄였다. 고정 암색 3.2px 윤곽, 1.25px 대비색, 작은 중심점으로 바꾸고 fragment별 화면색 샘플 대신 조준점 중심의 5지점 평균을 한 번 사용한다. 빨강/주황 위에서는 청록, 초록 위에서는 자홍, 파랑/보라 위에서는 황금색을 선택해 흰색 고착과 지글거림을 줄였다. 코드/회귀 검증은 됐지만 실제 난전 가독성은 인간 확인 전까지 VERIFIED가 아니다.
- `docs/ai/OPTIMIZATION_AUDIT_20261028.md`에 최종 보스 3페이지 기준 실제 병목, MultiMesh/RenderingServer, redraw 분리, prewarm, allocation/pool, 공간 분할, UI 캐시, 저해상도 glow, culling/LOD와 예상 효율·7단계 적용 순서를 기록했다. 이번 작업에서는 최적화 코드를 적용하지 않았다.
- 글리치는 사용자의 요청대로 구현하지 않았다. `docs/ai/CLAUDE_FULL_HANDOFF_AND_GLITCH_PROMPT_20261028.md`에 일요일 이후 코드/증거 복원 순서, 전체 게임 변경 이력, 글리치의 전체 offer 기준 1% 보정식 `q=0.01/E`, 수치형 구조화, -20~+30%, 실효 0 제외, 복합 효과별 화살표/UI, 저장·리롤·결정성·성능·테스트 기준을 상세히 작성했다. 구현 전에 영웅 등급 의미, 분포, 효과별/카드별 roll, 전용 업그레이드 수치, 적용 범위/리롤 규칙의 5가지를 사용자에게 확인해야 한다.
- 자동 증거: `card_lines_test` 96/0 (`validation/quiet-card_lines_test-f87c94a1986f42efb00020f4294a16ea.log`), `start_upgrades_test` 75/0 (`validation/quiet-start_upgrades_test-e877a0c9f9834eb9b0ebfda6d9d44e89.log`), `card_effects_test` 87/0 (`validation/quiet-card_effects_test-9c071edd321649c3a586ae0eeb7e987e.log`), `special_balance_1024_test` 33/0 (`validation/quiet-special_balance_1024_test-35433ddbda43423f9b07fc06a6279803.log`), 최신 조준점 후 `operational_ui_test` 87/0 (`validation/quiet-operational_ui_test-d48a7f026dd341f58e2379bfdf297e92.log`). Funplay active `res://scripts` 103개와 `res://tests` 176개 진단은 각 0 오류였다.
- `ship_test`는 98개 검사를 실행했으나 기존 설정 저장/재읽기 2건과 오래된 Titan 250% 충전 기대 1건으로 3실패(`validation/quiet-ship_test-c3f8a259b435476ca95a0e0df31c7ff9.log`)했다. 최신 카드 변경 실패로 분류하지 않았고 전체 통과로 과장하지 않는다.
- 변경 파일(이번 최종 범위): `scripts/core/card_lines.gd`, `scripts/core/run_state.gd`, `scripts/core/card_value.gd`, `scripts/core/ships.gd`, `scripts/ui/aim_point.gd`, `data/source_catalog.json`, `tests/card_lines_test.gd`, `tests/start_upgrades_test.gd`, `docs/ai/OPTIMIZATION_AUDIT_20261028.md`, `docs/ai/CLAUDE_FULL_HANDOFF_AND_GLITCH_PROMPT_20261028.md`, 협업 상태 문서. 작업 트리에는 이전 Claude/Codex/사용자 변경이 대량 공존하므로 폐기·reset하지 않는다.
- 정확한 완료도: 단계형 포신/후속탄 로직과 집중 자동 검증은 완료, 조준점 코드와 회귀는 완료하되 인간 시각 확인 대기, 최적화는 감사/계획만 완료, 글리치는 프롬프트만 완료하고 구현 0%. 전체 큐는 22/31(71%) 그대로다. 다음은 사용자가 프롬프트를 Claude Opus 5.5 High에 전달하고 5개 결정을 답한 뒤, Opus가 전체 독립 회귀와 글리치 구현을 진행하는 것이다.

## 2026-10-28 KST — 글리치 확률·변동 폭 및 위험·보상 카드 프롬프트 보강 — Codex GPT-5.6 Sol medium

- 구현 코드는 변경하지 않고 Claude 전달 프롬프트만 보강했다. 글리치는 여전히 구현 0%다.
- 극성 가중치와 실제 변동 폭을 분리했다. 상승 30/감소 20은 정규화 후 실제 60%/40%이며, 선택된 뒤 상승은 +5~+40%, 감소는 -5~-30%에서 굴린다. 절댓값 1~4% 결과는 금지하고, 현재 해석상 5 이상은 정수 1% 단위다.
- 상승·감소 양쪽 최소 폭을 함께 +10 올리는 양날의 검 카드를 명시했다. 기본 범위는 5→15가 되며, 상승에서는 약한 보너스를 제거하지만 감소에서는 약한 패널티도 제거한다. 상한 침범 방지와 현재→적용 후 표시를 요구했다.
- 추가 설계 후보로 불안정 증폭, 낙관적 과부하, 역경의 대가, 글리치 범람, 진폭 압축, 극성 반전, 고장 난 안전장치를 넣었다. 각 카드는 등장률·극성 확률·최소/최대 폭 중 장점과 단점을 동시에 건드리며, 정확한 수치/등급/cap은 사용자 승인 전 Claude가 임의 확정하지 않도록 했다.
- 문서 검증만 수행했으며 게임 테스트는 불필요하다. 상태는 Claude Opus 5.5 독립 검증/글리치 구현 대기인 `awaiting_verification`, 전체 큐 22/31(71%) 그대로다.

## 2026-10-28 KST — 글리치 5%·영웅 카드·선택 기반 pity 프롬프트 보강 — Codex GPT-5.6 Sol medium

- 글리치 일반 카드 전체 목표율을 1%에서 5%로 변경했다. 적격 비율 `E`에 대한 조건부 부착률은 `q=0.05/E`이며, 영웅 글리치 카드들은 이 통계에서 제외한다.
- 글리치 획득 카드와 모든 관련 업그레이드는 영웅 등급의 무작위 후보이며 일반 5% 판정을 받지 않는다. 대신 자체 수치 효과에 상승/감소 글리치 변조가 항상 적용된 상태로 등장하도록 프롬프트에 명시했다.
- 영웅 글리치 카드와 `쌍열 포신`/`이중 격발` 단계 모두 동일한 독립 가중치 규칙을 사용한다. 해당 등급에서 미등장할 때 +0.1배, 최대 2.0배, 등장했으나 선택하지 않으면 1.0배로 초기화한다. reset은 offer 생성 시가 아니라 선택/건너뛰기 결과 확정 뒤 commit한다.
- 기존 포신 구현은 offer 등장 시점에 reset하는 구조일 수 있으므로 최신 선택 기반 규칙에 맞춘 코드 변경이 아직 필요하다. 이번에는 사용자 요청대로 Claude 프롬프트와 협업 기록만 갱신했고 게임 코드는 수정하지 않았다.
- 영웅의 등급표 내 위치/색/사운드/기본 등장률, reroll을 미선택으로 볼지, 복합 카드 roll 공유 방식은 여전히 구현 전 확인 항목이다. 전체 큐 22/31(71%), 상태 `awaiting_verification` 유지.

## 2026-10-28 KST — 글리치 등급 해석 정정 — Codex GPT-5.6 Sol medium

- 사용자가 말한 “영웅”은 신규 등급이 아니라 기존 `에픽`을 뜻한다. 직전 문서에서 신규 영웅 tier의 위치/색/사운드/기본 등장률을 확인해야 한다고 적은 것은 Codex의 오해였다.
- Claude 프롬프트를 전부 정정했다. 글리치 획득 카드와 관련 업그레이드는 기존 에픽 pool에서 다른 에픽과 무작위로 등장하며, 기존 에픽 보라색·등급 사운드·기본 등장 규칙을 그대로 사용한다. 신규 rarity는 만들지 않는다.
- 전체 5% 통계에서는 지정된 에픽 글리치 획득/업그레이드만 제외하고, 글리치 계열이 아닌 기존 에픽 수치형 카드는 다른 일반 수치형 카드와 동일하게 대상이 된다.
- 남은 결정은 reroll의 미선택 처리, 복합 효과 roll 공유 방식, 위험·보상 카드별 단계/수치/cap이다. 구현 코드는 변경하지 않았고 상태/큐는 `awaiting_verification`, 22/31(71%) 그대로다.

## 2026-10-28 KST — 글리치 업그레이드·복합 극성·숨은 가중치 정정 — Codex GPT-5.6 Sol medium

- 글리치 업그레이드 카드에는 글리치 계열 표식/밑줄/시각 효과만 항상 붙는다. 업그레이드 자체 효과에 상승·감소 증폭을 roll하지 않으며 원래 수치를 그대로 사용한다. 직전 문서의 “업그레이드 자체도 100% 변조” 해석을 폐기했다.
- 복합 수치형 카드는 카드 전체당 극성을 한 번만 roll한다. 각 수치의 변동 폭은 같은 극성 범위 안에서 달라질 수 있지만 한 카드에 상승/감소가 섞이지 않는다.
- 최대 2.0배까지 오르는 miss 가중치는 완전히 숨은 내부 보정이다. 카드/HUD/툴팁/도감에 해당 문구나 게이지를 추가하지 않는다.
- 글리치는 게임의 대표 빌드가 아니라 에픽에서 선택적으로 진입하는 보조 랜덤 시스템이다. 일반 빌드의 카드 공간과 성능을 과도하게 잠식하지 않도록 Claude 프롬프트를 정정했다.
- 구현 코드는 변경하지 않았다. 남은 미확정은 reroll의 미선택 처리와 위험·보상 카드별 단계/수치/cap이며 상태/큐는 `awaiting_verification`, 22/31(71%) 그대로다.

## 2026-10-28 KST — 해킹 신성 전파·시각 피드백 설계 추가 — Codex GPT-5.6 Sol medium

- 구현 없이 Claude 전달 프롬프트에 신규 해킹 속성 설계를 추가했다. 기본은 전설 해금, 공격 5회마다 전용 보라 해킹탄, 공격 5회 지속/5회 재사용, 보스 면역, 동시 1명, 적 원래 피해 + 플레이어 공격력 30%다.
- 일반 직접 해킹탄은 현재 해킹 수가 최대치 이상이면 발사/충전 소비를 하지 않는다. 신화 최대 대상 강화는 권장 1→2명이며, 신성 전용 도탄·폭발로 발생한 전파는 이 최대치를 초과할 수 있다. 초과 상태에서는 수가 다시 직접 발사 최대치 아래로 내려갈 때까지 새 해킹탄이 막힌다.
- 신성 시작안은 최대 3회/420px 도탄과 160px 범위 전원 해킹 폭발이다. 두 장 조합 시 각 유한 도탄 충돌이 폭발할 수 있지만 동일 대상 재선택과 무한 연쇄는 금지한다. 수치는 플레이테스트 조정값으로 표시했다.
- 해킹 순간 scan/회로 격자/glitch 파편/끊어진 육각 pulse, 유지 중 진보라+남색/검정 본체와 전자적 표식, 보라색 아군 총구·탄환·trail, 종료 pixel 수축을 요구했다. 해킹 종료 후에도 이미 발사된 보라 탄환은 적만 공격한다.
- 공격 중단 시 횟수 기반 지속이 무한해지는 악용은 미해결이다. 사용자 규칙을 임의 변경하지 않고 안전 상한 또는 정지 행동 제한을 구현 전에 확인하도록 기록했다. `무한 성운의 권능`은 +3탄 삭제, 공격 속도 +120%/이동 속도 +50% 시작안을 함께 기록했다. 코드/테스트는 변경하지 않았고 queue22/31(71%) 유지.

## 2026-10-28 KST — 해킹 피해 단계·빙결 상한·피어서/소환 회복 설계 추가 — Codex GPT-5.6 Sol medium

- 해킹 추가 피해 강화는 합산이 아닌 최종 수치 `30% → 50% → 75%`로 확정해 Claude 전달 프롬프트에 반영했다.
- 현재 공용 빙결 장판 상한이 `8 + frost_count`인 것을 확인했다. 기본 속성의 초반 과성능을 줄이기 위해 `1 + frost_count`로 바꾸되, 다중 결빙 등 명시적인 상한 강화는 유지하도록 설계했다.
- 피어서의 처치 추적 소환체는 기존 추적체 효과를 그대로 기본 지급하지 않는다. 시작안은 주포/관통탄 직접 처치에만 생성, 최대 2기, 수명 4초, 공격력 100%, 자체 처치로 기본 패시브 재귀 생성 금지이며 수치는 플레이테스트 조정 후보로 표시했다.
- 모든 소환체·소환수가 직접 막타를 낸 경우 체력 1을 회복하는 공용 패시브를 추가하도록 정리했다. 정확한 판정을 위해 적에게 마지막 유효 피해 출처를 사망까지 보존해야 하며, 우선 숨은 쿨타임이나 회복 상한은 넣지 않고 실제 초당 회복량을 측정하도록 했다.
- 구현 코드와 런타임 테스트는 변경하지 않았다. 상태/큐는 `awaiting_verification`, 22/31(71%) 그대로다.

## 2026-10-28 KST — Claude 실행 프롬프트 범위 축소·피어서 기존 추적체 내장안 확정 — Codex GPT-5.6 Sol medium

- 사용자의 최신 지시에 따라 이전 Claude 전달본을 삭제하고 `CLAUDE_FULL_HANDOFF_PROMPT_20261028.md`로 다시 작성했다. 보류된 두 선택 시스템은 새 실행용 프롬프트와 `CURRENT_TASK.json`의 실행 지시에서 완전히 제외했다. 과거 설계 이력은 handoff history에만 남는다.
- 피어서는 축약된 새 추적체가 아니라 현재 `추적 소환수` 카드가 제공하는 생성 효과 전체를 기본 패시브로 그대로 재사용한다. 외형, 수명, 피해, 상한, 최대 세대 연쇄와 관련 소환 강화의 상호작용도 동일해야 한다.
- 피어서 런에서는 해당 생성 카드만 일반/fixed rarity/reroll/wish/시험장 offer에서 제외하고, 다른 소환 강화 카드는 계속 등장하게 했다. 문자열 이름이 아닌 카드 id/effect/capability로 필터링하고 한 처치당 생성 함수가 중복 호출되지 않도록 요구했다.
- 기존 추적체가 공격력 150%, 기본 상한 6, 최대 3세대 연쇄를 갖는 점을 고려해 피어서 본체 주포 피해의 시작 하향안을 현재 대비 15%로 기록했다. 이는 사용자 확정 수치가 아니라 10/15/20% 비교 측정을 위한 시작값이며, 소환체 피해까지 의도치 않게 이중 하향되지 않도록 분리 측정을 요구했다.
- 공용 빙결 장판 상한 `1 + frost_count`와 소환체 직접 막타 체력 1 회복 요구는 유지했다. 게임 구현과 런타임 검증은 하지 않았고 queue는 22/31(71%), `awaiting_verification` 그대로다.

## 2026-10-28 KST — 빙결 상한·피어서 추적체·소환 막타 회복 실제 구현 — Codex GPT-5.6 Sol medium

- 직전 사용자 지시의 “제작”을 문서 작성으로 오해한 것을 정정하고 실제 코드를 구현했다. 보류된 두 선택 시스템은 건드리지 않았다.
- `Synergy.zone_limit()`의 기본값을 8→1로 낮춰 동시 장판 상한을 `1 + frost_count`로 만들었다. 기존 다중 결빙 강화와 근접 장판 refresh 경로는 유지된다.
- 피어서 `mods`에 `seeker=1`을 넣어 기존 `추적 소환수` 카드의 공격력 150%, 기본 상한 6, 수명 4초, 최대 3세대 연쇄 및 관련 강화 경로를 그대로 재사용했다. `ShipKits.excluded()`가 피어서에서 seeker ID/effect를 막아 일반·고정 등급·reroll 등 공통 후보 경로에서 생성 카드가 다시 나오지 않는다.
- 피어서 본체 창의 weapon damage만 `2.3 × 0.85`로 낮춰 직접 피해를 15% 하향했다. 추적체는 `attack_damage()` 기반이라 이 하향이 소환체에 이중 적용되지 않는다. 기체 특성 설명에도 처치 추적체를 추가했다.
- `CardEffects.damage()`가 실제 최종 피해 출처를 적에게 저장하고, 사망 시 출처가 `drone/orbit/seeker`이면 체력 1을 한 번 회복한다. 이전에 스치기만 한 소환체가 나중의 주포 막타를 가로채지 않으며 만피 초과 회복은 기존 `heal()`이 차단한다.
- 검증: Funplay scripts 103/0; `card_lines_test` 96/0; `perk_test` 54/0; `ship_card_compatibility_test` 2779/0; 메인 씬 play-mode smoke에서 console error 0. `ship_test`는 101 checks 중 이번 신규 피어서 검사가 통과했고, 기존 설정 저장 2건과 오래된 타이탄 충전 기대 1건만 실패했다. 변경 파일은 `scripts/combat/synergy.gd`, `scripts/combat/card_effects.gd`, `scripts/core/ship_kits.gd`, `scripts/core/ships.gd`, 세 집중 테스트와 협업 문서다. queue22/31(71%), 상태 `awaiting_verification`.

## 2026-10-28 KST — Claude 후속 해킹 타깃·아군 피해 규칙 보강 — Codex GPT-5.6 Sol medium

- 게임 코드는 바꾸지 않고 `CLAUDE_FULL_HANDOFF_PROMPT_20261028.md`의 후속 해킹 구현 절에 타깃 규칙을 추가했다.
- 유도탄·추적 소환체·도탄의 최근접 대상이 해킹 상태이고 그 주변 숨은 회피 반경 안에 비해킹 적이 있으면 비해킹 적을 우선한다. 사용자가 든 50px는 예시일 뿐 확정값이 아니며, 시각적 범위 표시는 금지했다.
- 해킹된 적은 다른 해킹 적을 의도적으로 표적 삼지 않지만 관통·폭발·빗나간 탄환 등 우발 공격이 닿으면 체력은 정상 감소한다. 표적 우호 판정과 실제 피해 면역을 분리하도록 명시했다.
- 화면 내 유효 적이 전부 해킹되면 해킹된 적 AI의 새 공격과 예약 공격을 멈추고, 비해킹 적 등장/해킹 해제 시 재탐색한다. 이미 발사된 보라 탄환과 플레이어 직접 사격은 중단하지 않는다.
- 문서 전용 변경이며 런타임 테스트는 수행하지 않았다. 기존 구현 상태와 queue22/31(71%)는 그대로다.

## 2026-10-28 KST — 추적체 동시 상한 제거·타이탄 오류 교정 — Codex GPT-5.6 Sol medium

- 추적 소환수의 동시 수량 제한을 제거했다. `spawn_seeker()`는 더 이상 배열 크기나 `seeker_max`를 검사하지 않으며, 사용자가 별도로 제거하라고 하지 않은 최대 3세대 연쇄 제한은 유지한다.
- 동시 상한 증가가 무의미해져 `사냥 무리(seeker_max)` 카드 줄을 `CardLines`와 제한/가치/속성 매핑에서 제거했다. 기존 저장 데이터에 수치가 남아도 생성 수에 영향을 주지 않는다.
- 타이탄 실패를 조사한 결과 게임 로직은 최신 사용자 정정대로 `CHARGE_RATE titan=0.90`, 막은 피해 저장 `FORTRESS_STORE_MULTIPLIER=2.5`로 정상이며 `ultimates_test`도 250% 저장을 검증하고 있었다. `ship_test` 한 줄만 폐기된 250% 게이지 충전을 기대했으므로 10초 기대값을 `1.4 × 0.90 × 10 = 12.6%`로 교정했다. 게임 수치는 바꾸지 않았다.
- 검증: Funplay scripts 103/0, card lines 96/0, perk 54/0, ultimates 29/0, ship-card compatibility 2755/0. `ship_test`는 101 checks 중 타이탄 실패가 사라졌고 이번 작업과 무관한 설정 저장/재읽기 2건만 남았다. queue22/31(71%), 상태 `awaiting_verification`.

## 2026-10-28 KST — 엔진 성능·카드 밸런스 텔레메트리와 조합 감사 — Codex GPT-5.6 Sol medium

- 기존 `PerfRecorder`를 확장하고 `balance_telemetry.gd`를 추가했다. 설정에서 `성능 기록`을 켠 판은 반초 단위로 logic/GPU/frame time, draw call, render object/primitive, static memory/peak, object/resource/node/orphan 수와 적·탄·추적체·장판·위험물 수를 한 JSON에 기록한다. p50/p95/p99 frame time과 FPS 1% low도 계산한다.
- 모든 보유 카드에 획득 시점, 보유 시간, 복사 수, 효과 key, 기록 피해를 남기고, 조건형은 획득 후 조건 충족 시간 비율과 평균 조건 강도를 기록한다. 현재 명시 조건은 풀피, 저체력/잃은 체력, 보호막 유지, 동일 대상 스택, 260px 근접, 보스 존재, 화상 적 존재, 빙결 장판 존재다. 나머지는 unconditional/event로 구분한다. 카드 쌍별 동시 보유 시간도 저장한다.
- TXT 보고서에는 기존 느린 구간/상위 병목/스파이크 외에 조건 카드 충족률·평균 강도·기록 피해를 추가했다. JSON에는 원시 샘플, 엔진 모니터, 카드 행과 조합 시간이 모두 남는다. 기본 경로는 `user://perf`; 테스트는 workspace validation으로 리디렉션한다. 폴더 생성과 절대 경로 저장을 고쳐 실제 JSON/TXT persistence를 검증했다.
- `card_pair_ship_perk_audit_test.gd`는 여섯 기체에서 적용 가능한 일반 카드 쌍 43,329개를 실제 순차 적용하고 finite/HP/stat/preview 상태를 검사했다. 모든 기체 × 없음/3개 기본 업그레이드 × 특전 쌍 504개도 검사했으며 0 failure다. 이는 정적 결함 감사이지 수치 밸런스 승인 증거는 아니다.
- 증거: balance telemetry 0 failure, pair audit 43,329+504/0, perf JSON/TXT 저장 통합 통과, Funplay scripts 104/0, 메인 runtime console error 0. performance cloud queue test는 feature 진입 전 sandbox 밖 테스트 config 생성이 거부되어 실패했으며 로컬 보고서에는 영향이 없다. 다음은 사용자가 집에서 `성능 기록`을 켜 장시간 여러 기체/빌드로 플레이하고 생성된 JSON들을 전달하는 것이다.

## 2026-10-28 KST — FROST-PIERCER-SUMMON-REVIEW — Claude Opus 5.5

- Independent review of Codex's frost cap / Piercer seeker / summon kill-heal. Frost `1 + frost_count`, Piercer `seeker=1` + exclusion via `available_cards()` (normal, fixed tier, reroll, wish all pass through it), single `spawn_seeker` entry, lance `2.3*0.85` with seekers on `attack_damage()` (no double nerf): correct.
- Defect fixed: execute, Piercer/echo ultimate drains and enemy self-destructs zeroed HP without updating `last_damage_source`, so an earlier summon hit got the +1 heal. They now stamp the executing shot's source / "ult" / "self". perk_test 56/0 (two new checks).
- Aim point (user request): no dark outline, corners 2 px adaptive colour, centre dot fixed white. Captures validation/20261028-review2-aim-sheet.png (dark, light meteor, infected, impact). White dot is weak over very light meteors; human check pending.
- Probe tests/piercer_balance_probe.gd (no cards, stationary): Piercer single DPS 62.4 vs Orion 91.6; seekers ~10% of damage in 10/30/60 crowds, clear 24.8 s vs 27.8 s without them. 15% stays a start value; user to choose 10/15/20.
- Passing: card_lines 96, card_effects 87, ultimates 29, special_enemies 32, ship 101, ship_card_compat 2755, special_balance 33, start_upgrades 75, operational_ui 87, tutorial 53, auto_pick 3, pair audit 43329+504. ui_input_gate FAILS/timeouts in main-menu ranking entry checks (not touched in this review; Codex working-tree menu/ranking changes).
- Not done: summon-heal HPS at 30/60/120 FPS, menu aim capture, section 10 hacking (later task).

## 2026-10-28 KST — Claude 전체 인수인계 프롬프트 복원 — Codex

- 사용자가 `CLAUDE_FULL_HANDOFF_PROMPT_20261028.md`에 해킹·글리치가 빠졌다고 지적해, 과거 축소 과정에서 누락된 전체 설계를 최신 결정 기준으로 복원했다.
- 글리치는 기존 에픽 등급, 전체 목표 5%, 적격 비율 보정, 상승/감소 60/40, +5~40%/-5~30%, 복합 카드 단일 극성, 글리치 업그레이드 자체 수치 비변조, 숨은 +0.1배~2배 pity와 미선택 후 reset을 명시했다. 위험·보상 카드의 정확한 수치는 사용자 승인 전 미확정으로 유지했다.
- 해킹은 전설 해금, 공격 횟수 기반 5회 쿨타임/5회 지속, 보스 면역, 기본 최대 1명, 적 원래 피해+플레이어 공격력 30→50→75%, 신화 최대치 증가, 신성 도탄·폭발 전파와 제한 초과, 보라 진영 탄환·시각 효과, 기존 숨은 비해킹 표적 우선 규칙을 하나의 전체 사양으로 합쳤다.
- 일요일 이후 요청을 카드/기체/보스/UI·오디오·튜토리얼·성능 네 묶음의 감사 체크리스트로 추가했다. Claude는 요약만 보고 수정하지 않고 실제 코드와 공유 문서를 읽은 뒤 각 항목을 VERIFIED/부분/미구현 등으로 분류해야 한다.
- 문서 전용 변경이며 게임 코드와 테스트는 변경하지 않았다.
- 2026-10-28 Claude: user delegated the Piercer cut; set to 10% (2.3*0.90). Single DPS 66.1 (Orion 91.6), seekers ~10% in crowds. ship 101/0.

## 2026-10-28 KST — GLITCH + HACK implementation — Claude Opus 5.5

- ui_input_gate 119/0 (menu gained 튜토리얼 체험; test timing). Staged-gun pity now resets on offer settle, not on appearance; rerolls do not reset (user decision).
- 글리치 (scripts/core/glitch.gd): epic 글리치 회로 + 증폭기(+2%/stage, cap 5), 상승 편향(+10%, cap 2), 진폭 하한(+10, cap 2) — start values, user go-ahead. Glitch rolled once per offer into a copied card; 5% target via q=p/E per offer; 60/40; whole display units only. Card shows "+N% ▲/▼", animated skin, purple 글리치 plate under the card. Risk-reward 7 cards and the "감소 확률 증가" card NOT built (user: later). glitch_test 20/0 (share 4.94%).
- 해킹 (scripts/combat/hack.gd): new attribute group 해킹 at fixed 5% from 무속성; legendary entry + upgrades (지속 +2, 필요 -1 min 2, 출력 30/50/75, 다중 접속 mythic +1, 연쇄 침투/논리 폭탄 divine). Counts trigger pulls (Flare: one per fire period). No real-time cap (user: attacks never stop). Bosses, cutters, treasure immune. Special meteors hold still while hacked; shooters (6/7/8) turn on enemies. HACKED_ALLY_AVOID_RADIUS 90 (hidden). hack_test 22/0.
- Regression passing: card_lines, card_effects, ui_input_gate, operational_ui, auto_pick, codex_book, phase1, ship_card_compat, special_balance, start_upgrades, perk, event_flow, glitch, enemy_combat, special_enemies, special_integration, ship, pair audit. combat_parity_test FAILS on kind 0/1 growth checks — looks stale vs Codex ROUND1 spawn-only growth, not investigated.
- Not done: section 13 full audit table; summon-heal HPS measurement; hacking/glitch human feel and balance.

## 2026-10-28 KST — 09_generated_light 청감 피로도 리마스터 — Codex

- 사용자가 직접 지목한 16개 generated-light WAV를 보존 원본에서 다시 처리했다: 블랙홀 붕괴/루프, 보스 격파/레이저/스킬, 카드 roll, 화염, 적 피격, 감염 3종, 지뢰, 곡사체, 일반/치명 경고, 충격파.
- 공통 peak 감소만 하던 이전 패스를 파일 용도별 peak/RMS 목표로 교체했다. 반복 cue는 RMS 0.0032~0.0048, 주요 cue는 0.0052~0.0075 범위를 사용하고, 90 Hz 이하 rumble, 7.2 kHz 이상 fizz, 피로한 2.8/5.6 kHz 대역을 부드럽게 감쇠했다. 블랙홀 loop는 전체 길이와 seam을 보존했다.
- `generated_light_comfort_metrics.json`에 각 원본/결과/프로파일 지표를 기록하고 전체 한국어 리스너 133개 WAV 목록을 재생성했다.
- 증거: 처리 16/16, Python compile 성공, Funplay 오디오 GDScript 3개 진단 0, Godot console error 0. 무음 SFX 통합 테스트는 487 checks 중 현재 card reveal routing과 맞지 않는 기존 `card_flip` 기대 1건만 실패했으며 이번 WAV 변경과 무관하다. 최종 음질과 상대 음량은 사용자 청취 확인 대기다.

## 2026-10-28 KST — 블랙홀·보스 격파 3종 완전 재설계 — Codex

- 사용자가 세 음원의 문제는 음량이 아니라 음원 전체 설계라고 확정해 기존 생성 소스를 폐기하고 `blackhole_collapse_01`, `blackhole_loop_01`, `boss_defeated_01`을 처음부터 합성했다.
- 붕괴음은 집중된 흡입 sweep과 단일 저역 충격, loop는 정확한 정수 주기 partial로 만든 1.2초 seamless 공간음, 격파음은 찢어지는 broadband distortion 없이 저역 충격과 짧은 상승 확인음으로 구성했다.
- 실제 게임의 `blackhole_loop`도 기존 `blackhole_absorb_clean_01` 대신 새 `blackhole_loop_01`을 사용한다. 리스너 URL에는 WAV mtime query를 붙여 같은 파일명의 브라우저 캐시 문제를 제거했다.
- 증거: 세 파일 생성 성공, Python compile 성공, Funplay 오디오 GDScript 3/0, console error 0. 최종 청감은 사용자 확인 대기다.
- 2026-10-28 Claude later: Piercer walls/laser/boomerang/refract fixes (piercer_walls 8/0), Flare ring area visible again, Flare flame sound is a generated seamless loop (tools/sfx_gen/flame_loop.py; listening pending), Orion rewind preview reworked, test-zone summon animation, aim point bigger/outlined, combat_parity_test updated to the staged difficulty model (187/0). Section 13 audit: docs/ai/AUDIT_SECTION13_20261028.md.
## 2026-10-28 KST — Discord 카드·보스 UI 제보 교정 — Codex

- 카드가 아직 뒷면인데도 개별 새로고침·등급 상승 버튼을 누를 수 있던 입력 결함을 막았다. 실패와 파괴 결과는 반드시 앞면으로 남아 결과와 카드 내용을 읽을 수 있고, 성공으로 교체된 카드만 새 공개 애니메이션을 재생한다.
- 30초 자동 선택의 마지막 10초는 HUD 갱신에 덮이지 않는 고대비 경고와 남은 시간을 표시한다.
- 스페셜 현재→선택 후 표시에 XP·수집 반경·궁극기 충전량·운석 감속의 실제 누적 수치를 추가했다. `풍요의 별` 첫 단계는 이제 `현재 100% → 130%`다.
- `공허 처형탄`은 세 장이 무엇을 올리는지 `15% → 20% → 25%`로 명시했고, `뇌격 분쇄`의 긴 문장을 두 줄로 줄였다. 보스 도착과 생성 사이의 0초 구간은 `중간/최종 보스 접근 중`으로 표시한다.
- 창·오디오 없이 검증: Funplay 변경 스크립트 진단 0, `reported_ui_bugs_test` 5/0, `auto_pick_test` 4/0, `card_lines_test` 97/0, `ui_input_gate_test` 119/0. 감염 프리즘의 방패가 본체 보라색을 가리는 정도와 보스 체력바 등장 연출의 실제 가독성은 사용자 시각 확인 대기다.
- 변경 파일: `scripts/core/card_rules.gd`, `scripts/core/run.gd`, `scripts/combat/boss_flow.gd`, `scripts/core/card_lines.gd`, `data/source_catalog.json`, `tests/auto_pick_test.gd`, `tests/reported_ui_bugs_test.gd` 및 협업 문서. 전체 큐는 기존 22/31(71%)로 유지된다.
## 2026-10-28 KST — Discord 카드 새로고침·보스 레이저 후속 — Codex

- 전설 새로고침이 오래 걸린 원인은 카드 확률이 아니라 교체 카드가 마우스 재진입을 기다린 뒤 전설 suspense까지 다시 재생한 UI 상태였다. 교체 카드는 짧은 등장 후 자동으로 뒤집히며, 등급 상승 성공으로 교체된 카드에도 같은 규칙을 적용했다.
- 카드 아래 개별 새로고침·등급 상승 버튼 두 개를 카드 중앙 기준 x=61/127로 정렬했다. 하단은 전체 새로고침 버튼이 아니므로 `개별 새로고침 총 N회 남음`으로 명확히 표시한다. 실제 카드 화면에는 전체 제시를 교체하는 버튼이 없다.
- 최종 보스 레이저 예고는 가는 직선을 없애고 실제 충돌 폭과 같은 반투명 위험 통로, 양쪽 밝은 경계선, 진행 chevron으로 표시한다. 판정과 공격 수치는 바꾸지 않았다.
- 성공/실패/파괴 로직 재검증: 4,000회 중 2,428/993/579로 60/25/15 허용 범위, 성공 한 등급 상승·파괴 선택 불가·전부 파괴 시 새 제시 통과. `special_core_test` 11/0, `reported_ui_bugs_test` 5/0, `boss_moves_test` 167/0, `boss_attack_patterns_test` 20/0, Funplay 진단 0. 창 없는 검사만 수행했고 시각 체감은 사용자 확인 대기다.
## 2026-10-28 KST — 스페셜 카드 전체 정합성 후속 — Codex GPT-5

- 사용자 승인으로 활성 스페셜 카드 16종의 실제 적용값과 카드 표기를 다시 맞췄다. `치명 각성`은 공통 기본 치명타 5%와 기본 치명타 피해 200%를 포함한 실제 전투값을 표시한다. 선택 재구성·등급 상승·선택지 확장·점수·소원·콤보·대쉬·비상 복구도 더 이상 일반적인 단계 문구를 쓰지 않고 각자의 실제 현재→선택 후 상태를 표시한다.
- `소원 성취`가 방금 지급한 카드의 정확한 이름을 카드에 표시하도록 마지막 지급 정보를 보존한다. 감사 중 의심했던 단계형 카드 `line_picks` 누락은 재현되지 않았다. 소원 후보는 확장 단계형 카드가 아니라 카탈로그 카드이므로 규칙을 임의로 넓히지 않았다.
- `선택 재구성`의 카탈로그·단계 문구를 동일 등급 카드 1장 새로고침과 공유 횟수로 통일하고, 실제 UI에서 사용되지 않던 전체 카드 재추첨 메서드와 래퍼를 제거했다. 기존 개별 새로고침은 등급 유지와 1회 소비를 그대로 보장한다.
- 검증: Funplay `get_script_errors` 183/0, 오류 콘솔 0, 플레이 중 아님. 무창·Dummy audio 회귀는 special core 15/0(등급 상승 4,000회 포함), special balance 36/0, UI input 119/0, operational UI 87/0, card effects 87/0. 실제 카드 화면의 글자 배치·가독성은 사용자가 플레이할 때 확인해야 한다.
- 변경 범위: `data/source_catalog.json`, `scripts/core/card_rules.gd`, `scripts/core/run_state.gd`, `scripts/core/run.gd`, `tests/special_core_test.gd`, 기존 미추적 `tests/special_balance_1024_test.gd`, 공유 상태 문서. 전체 큐는 기존 22/31을 유지하며 병렬 카드 UI 작업은 `awaiting_verification`이다.

## 2026-10-28 KST — 감염 팔레트·레벨업 광기둥·전설 예고음·처형 후속 — Codex GPT-5

- 사진에서 색이 유지되던 감염 산탄·지뢰·블랙홀·레이저·시공 도약을 조사했다. 공통 감염색 이후 각 렌더 함수가 고정 분홍/주황/청색 팔레트를 다시 적용하던 것이 원인이었다. 몸체를 `#430769`, 그림자를 `#020107/#190329` 계열로 낮추고 각 특수체의 광원·원반·포신·글리치 잔상까지 감염 전용 흑자주색으로 분기했다.
- 레벨업 광기둥의 중심 폴리곤이 기체 높이에서 끝나던 부분을 62~72px 아래까지 이어지는 투명 꼬리로 바꿨다. 외곽 발광뿐 아니라 흰 중심광도 함께 페이드되어 방패 위 수평 절단선이 남지 않는다.
- 전설 이상 카드의 예고음은 `age < start` 분기 안에 `age >= start` 공개 로직이 잘못 중첩돼 공개 전환이 절대 실행되지 않던 것이 원인이었다. 형제 분기로 고치고, 2.3초 동안 간격이 서서히 좁아지는 부드러운 저역 펄스와 아주 약한 상승음을 새로 합성했다. peak 0.11로 카드 뒤집기/고등급 확정음보다 뒤에 위치시키고 한국어 리스너를 134개 파일로 재생성했다.
- 전설 카드 `공허 처형탄`을 `처형`으로 복원했다. 최대 획득은 3회에서 2회로 줄이고 처형 기준은 25%→50%, 최종 하드캡 50%로 변경했다. 기존 `exec_pct` 보너스도 최종 50%를 넘지 않는다.
- 검증은 사용자 실행 장면을 중지·재시작·포커스·캡처하지 않고 수행했다. Funplay 전체 GDScript 283/0, 오류 콘솔 0; `visual_fixes_1020_test` 106/0, `special_enemies_test` 32/0, `perk_test` 56/0, `reported_ui_bugs_test` 5/0. 별도 오디오 통합 스크립트는 기능 설정 없이 직접 실행하면 기존 전제 때문에 초반 실패하므로 현재 증거로 사용하지 않았다. 실제 화면 색감·광기둥 자연스러움·청감은 사용자 확인 대기다.
## 2026-10-29 KST — 가중치 카드 제시 등급 보호 — Codex (current session; model/effort not exposed)

- 숨은 miss 가중치를 쓰는 `쌍열 포신` 계열, `이중 격발`, 에픽 글리치 카드가 일반 카드 제시에 포함되면 그중 가장 낮은 등급을 해당 제시의 등급 상한으로 삼는다. 예를 들어 전설 가중치 카드와 신성 카드가 함께 뽑히면 신성을 제거하고 전설 이하 후보로 채운다. 에픽 글리치 카드가 있으면 다른 후보도 에픽 이하로 제한된다.
- 더 높은 카드가 먼저 추첨된 뒤 가중치 카드가 나오는 순서도 동일하게 처리한다. 제거된 후보는 pity 누락 계산에 남지 않으며, 카드 라인의 내부 등급 추첨도 같은 상한을 적용한다. 가중치 카드가 없는 일반 제시, 고정 등급 상자/룰렛, 스페셜 제시는 기존 확률을 유지한다.
- 구현/검증은 현재 Codex 세션(모델·effort UI 비노출)으로 진행했다. 창과 오디오를 사용하지 않았다. `card_lines_test` 98/0 (`validation/quiet-card_lines_test-971049b84ce84b9bb4150a267a19f53b.log`), `glitch_test` 20/0 (`validation/quiet-glitch_test-42f3544eb0d543faac860a2eec6aad34.log`), `phase2_followup_test` 50/0 (`validation/quiet-phase2_followup_test-93de2c3ab4a24e46b20a1da50ac89367.log`), Funplay scripts 110/0. 실제 선택 체감은 사용자 플레이 확인 대기다.

## 2026-10-29 KST — 가중치 카드 제시 등급 보호 범위 정정 — Codex

- 사용자 정정에 따라 글리치 계열 전체가 아니라 최초 획득 카드 `glitch_core`만 등급 보호를 건다. `glitch_rate`, `glitch_up`, `glitch_floor`는 자체 숨은 가중치를 유지하더라도 신성 등 상위 선택지를 억제하지 않는다.
- 해킹은 최초 해킹탄 해금 카드 `hack_core`에만 등급 보호를 추가했다. 지속·필요 공격·출력·최대 대상·신성 도탄/폭발 등 모든 후속 해킹 강화는 보호 대상이 아니다. 포신·이중 격발 단계 보호는 유지한다.
- 무창 검증: card lines 100/0 (`validation/quiet-card_lines_test-aaef8e4ea9e040d1bd80f8a3f00e423c.log`), glitch 20/0 (`validation/quiet-glitch_test-c1231149c8c5419287c47268c9fe4034.log`), hack 22/0 (`validation/quiet-hack_test-5943953ea98b4674bc2a76f7dc2a2ac2.log`). 변경 스크립트 Funplay 진단 0.

## 2026-10-29 — CARD-CONFLICT-AUDIT — Codex GPT-6 (effort not exposed)

- 공통 card_compatible을 일반/고정 등급 추첨과 available_cards에 적용하여 리롤·등급 상승·소원 우회 제거. 생성형 카드도 콜백으로 검사. 단순 cap=1 배제 대신 실제 해금 중복만 차단하여 가산형 공속/행운/드론 카드 복구.
- 추적 소환수/드론/군단 결속/도약 전류의 실제 소비자 선행조건, 처형·치명·드론·공속·이속·보급·감속 상한, 완전히 무효한 복합 성운 카드와 스페셜 감속을 검사한다. 치명 각성처럼 유효한 보조 효과가 있는 스페셜은 유지.
- 레이저의 오리온 교란 플래그 소실 수정 및 실제 귀환/반사 연동 설명 정정. 유사 카드 13묶음은 CARD_CONFLICT_AUDIT_20261029.md에 기록, 삭제하지 않음.
- 최신 무창 증거: card_conflict 15/0 (quiet-card_conflict_test-52bba1425fc24844a7561f6d6e2f4d14.log), card_lines 100/0 (quiet-card_lines_test-2558b1d5cebc426ca37bb4bab93ff5bb.log), card pair 37,286 + ship/start/perk 504, 실패 0 (quiet-card_pair_ship_perk_audit_test-767f367ff2654510be60e5e1a7fb2470.log). 모두 validation/ 아래. Funplay scripts 110/0.
- 작업 중 관련 회귀도 통과: start upgrades 75/0, perk 56/0, special core 16/0 (4,000회 등급 상승 포함), card effects 87/0, ultimates 29/0, ship/card 2,731/0. 마지막 후보 콜백 변경 전 실행한 회귀는 해당 시점 증거이며, 최종 변경 뒤에는 위 집중/조합 검사를 재실행했다.
- 수정: run_state.gd, card_lines.gd, synergy.gd, tests/card_conflict_test.gd 및 공유 문서. 이번에 확인한 충돌 수정 완료, 실제 플레이와 모든 시간적 조합의 무결성은 미보장. 관련 phase 전체 완료로 승격하지 않음. 다음 사용자 판단은 유사 카드 통합 여부. 전체 diff 검사에서 별개 tests/guide_capture.gd의 기존 공백 경고 발견, 변경하지 않음.

## 2026-10-29 KST — 운석·보스 표시명 일괄 변경 — Codex

- 사용자와 정한 간결한 표시명을 적용했다: 중형, 연속 돌진, 강화, 별의 파괴자, 우주의 지배자, 지뢰, 성운 포격, 차원 이동, 소환, 방패, 차원 추격자. 나머지 승인된 이름은 기존 값이 이미 일치해 유지했다.
- 카탈로그만 바꾸면 남는 하드코딩을 함께 교정했다. 최종 보스 각성 문구, 차원 추격자 등장 배너·체력바·접근 카운트다운, 도감 설명, 결과/랭킹, 성능 기록과 오디오 리스너가 동일한 이름을 사용한다. 내부 운석 ID와 전투 동작은 변경하지 않았다.
- 검증: source catalog JSON parse 성공, Funplay 전체 GDScript 183/0, operational UI 90/0, codex book 34/0, boss integration 100/0, shared run report 15/0, `git diff --check` 통과. 오래된 `step1_verify.gd`는 현재 도감 구조와 이미 맞지 않아 39개 중 30개 실패했으며 이번 증거에서 제외하고 해당 파일 변경은 되돌렸다. 창·플레이·오디오는 실행하지 않아 실제 화면 가독성은 사용자 확인 대기다.

## 2026-10-29 KST — 경험치 결정체 5단계 시안 — Codex

- 이미지 생성 스킬과 현재 `assets/xp/xp_0..4.png`를 참고해 5단계 경험치 결정체 시트 `assets/xp/xp_tiers_v2.png`를 새로 제작했다. 원본의 세로 마름모, 흰 면 분할선과 은색→초록→파랑→보라→금색 단계를 유지하고 단계별 불꽃·궤도·측면 결정 장식을 강화했다.
- 기존 게임용 5개 이미지는 덮어쓰지 않았다. 시안 승인 후 개별 스프라이트 분리·소형 크기 가독성 조정·게임 연결이 필요하다.
- 사용자 피드백에 따라 v3를 추가 제작했다. `assets/xp/xp_tiers_v3.png`는 1단계부터 비대칭 내부 면과 광물 질감을 넣고, 단계가 오를수록 중앙 결정 자체가 측면 성장→군집→다중 가지→왕관형 금빛 군집으로 변한다. 주변 장식은 보조 요소로 낮췄으며 기존 v2와 게임용 개별 파일은 보존했다.
- 사용자가 이미지 방향을 AI 느낌이 강하고 과하다고 판단해 3D 모델로 전환했다. Blender 없이 표준 GLB를 생성하는 `tools/generate_xp_crystals.py`와 `assets/xp3d/xp_crystal_0..4.glb`를 추가했다. 단일 비대칭 원석에서 시작해 중앙 다면체의 비율·면 수가 변하고 작은 측면 결정이 군집을 이루는 저폴리 구조이며, 궤도 장식·베이크 광원은 없다. Funplay에서 5개 모두 `Node3D + MeshInstance3D`로 정상 import됐다. 기존 2D 경험치 렌더는 아직 유지한다.
- 후속 피드백으로 군집형 중심을 폐기하고 원본의 길쭉한 상하 양끝 결정 실루엣으로 재구성했다. 단계가 오르면 본체 면 수와 길이가 조금씩 증가하고, 본체에 붙은 작은 결정 및 주위 부유 마름모가 추가된다. `validation/xp3d_ingame_preview.png`는 실제 게임 크기 30/36/42/48/54 px로 전장 캡처에 합성한 비교이며, 게임 코드에는 아직 연결하지 않았다.
- 최종 피드백에 맞춰 중앙 본체를 사각뿔 두 개를 밑면끼리 붙인 단순한 팔면체 하나로 다시 축약했다. 원본보다 위·아래 길이만 소폭 늘리고 붙은 군집 장식은 모두 제거했으며, 상위 단계에만 작은 부유 파편을 최소한으로 남겼다. 색상·발광·오프라인 프리뷰 조명을 밝게 조정하고 같은 전장 배경에서 실제 크기 합성을 재생성했다. 활성 2D 스프라이트 교체는 아직 하지 않았다.

## 2026-10-29 KST — PERF-CPU 1단계: 물리 붕괴 방지·계측 보강 — Codex

- 사용자가 저프레임 슬로모션 trade-off를 확인하고 승인해 `physics/common/max_physics_steps_per_frame=2`를 적용했다. 정상 60 FPS에서는 규칙이 바뀌지 않고, 밀린 물리 틱이 한 프레임에 최대 두 번만 처리되어 느린 프레임이 추가 물리 몰아치기를 부르는 악순환을 제한한다.
- 기존 성능 기록에 `run_pre`, `hud_update`, `tutorial_update`, `world_process`, 전체 `run_physics`를 추가했다. 보고서는 중첩된 전체 시간을 이중 계산하지 않고 엔진의 `physics_ms`와 `process_ms`에서 이미 측정한 항목을 제외한 `미계측 물리 처리`, `미계측 UI·엔진 처리`를 별도로 표시한다. 계측이 꺼졌을 때 추가 시계 호출은 하지 않는다.
- 검증: Funplay GDScript 112/0, `perf_record_check` 저장·새 섹션·설정값 확인 통과, `operational_ui_test` 90/0, `boss_moves_test` 167/0, headless 프로젝트 로드 성공. headless CPU smoke는 일반 약 6.7ms process, 군중 약 8.6ms, final3 약 3.6ms였지만 드로우콜/GPU가 0이므로 목표 노트북 렌더 성능 근거로 사용하지 않는다.
- 완료 범위는 안전장치와 진단 기반까지다. 최종 보스 3페이즈와 일반 구간의 실제 최적화, 외형 저감 모드, 목표 노트북 60 FPS 검증은 아직 완료하지 않았다. 다음 단계는 새 EXE로 목표 환경의 성능 기록을 받은 뒤 큰 항목부터 수정하는 것이다.

## 2026-10-29 KST — 창 없는 요구사항 묶음 — Claude Opus 5.5

- Memory: headless 10-min runs grow 87 -> ~300 MB but stay flat while paused; no script container grows (state/run/world/app, deep byte sizes). Not a leak in game data and not the lag cause; engine-side growth unresolved (needs a debug build profiler).
- Fixed boss_flow.gd `shake.emdit` typo (every boss charge frame errored) -- left uncommitted because that file carries Codex's uncommitted work.
- Commits: a50326b curtain -> laser walls; 6fe7e53 Orion disruption shot stays a shot under laser + special stages stack; 0943dd5 name (2-4 Korean syllables, optional) / student ID (grade 1-3, class 01-30, number 01-50); 135634d shockwave fades its last 0.5 s, gone at reach; 79ea7f1 killed mines untargetable, no numbers, shots pass; 9e9707a Flare: no shot cards / on-hit shot effects / 다중 사격; 91324f7 underlined terms never white, 체력 높은 운석, glitch real change + grey %; a6fa8ea codex underlines + hover; c8e7bd2 special preview stages, right-click 등급 상승, green frame, labelled cells; cb0feda WASD / arrow key slots; be11298 picker gap flash.
- Not visually verified (no windows allowed today): laser curtain look, green frame, 교체/등급 상승 cells, codex hover tooltips, glitch row. Still open: tutorial overhaul, special card acquisition animation, card_lines.gd 체력 높은 운석 text is in the uncommitted Codex file.

## 2026-10-29 KST — PERF-CPU 이어받기 — Claude Opus 5.5

- Finished Codex Astra's uncommitted drawing micro-optimizations (6c44fef) after render/boss/visual tests and an on-screen check; the physics catch-up cap (2) the working copy had dropped is kept.
- Bench tool tests/perf_bench_check.gd (window off-screen): draw calls empty 309, crowd of ~15 ~790, final boss p3 ~1030. Batching meteor names on a layer did not change draw calls. The separate render thread (thread_model=2) helped a little but Godot flags it as crash-prone: not adopted.
- Key finding: the school PC record shows quality 0 for the whole run at ~27 ms frames; the auto controller works (steps to 3), so that PC most likely had 그래픽 = 높음. Samples now record the graphics setting.
- Next: find what the final boss adds (~720 draw calls) with a per-section draw-call breakdown; confirm the school PC's graphics setting.

## 2026-10-30 KST — 해킹 타기팅·중간 보스 긴급 수정 — Codex

- 사용자 지시에 따라 성능 최적화를 멈추고 긴급 오류를 우선했다. Godot 편집기의 미저장 `boss_flow.gd` 208행 앞에 들어간 `S`가 결국 디스크에도 반영된 것을 확인하고 제거했다. 이 문자 때문에 `boss_flow.gd` preload가 실패해 중간 보스 패턴 루프와 `run_state.gd` 의존 컴파일이 연쇄 실패했다.
- 기존 해킹 사격형(6/7/8)은 원래 발사 패턴을 보라색 아군탄으로 전환하는 방식을 유지한다. 그 외 근접·특수 운석은 해킹 중 1.2초마다 가장 가까운 살아 있는 비해킹 적에게 보라색 아군탄을 발사한다. 화면에 공격할 비해킹 적이 없으면 발사를 보류한다.
- `hack_debt`의 남은 총 피해를 계산하는 함수를 추가했다. 남은 예약 피해가 현재 체력 이상인 해킹 적은 다른 유효 대상이 있으면 기본 자동 조준·유도/후속 대상 선택에서 제외하며, 다른 적이 전혀 없을 때만 계속 공격한다.
- 검증: hack 25/0, hack debt 5/0, enemy combat 76/0, special integration 64/0, combat gate 30/0, boss moves 167/0. `boss_flow.gd`, `hack.gd`, `run_state.gd`와 두 해킹 테스트는 Funplay 진단 0. 메인 씬 재시작 후 runtime console error 0. EXE는 내보내지 않았다.
- 목표 노트북 60 FPS는 아직 보장할 수 없다. 최신 실제 렌더 프로브에서도 일반 360도 화염 구간 p95가 18.67 ms로 16.7 ms를 넘었고, 목표 Iris Xe는 현재 측정 PC보다 느리다. 성능 작업은 본 긴급 수정 동안 중지 상태다.

## 2026-10-30 KST — 전방위 화염·귀환·벽 반사 전용 최적화 — Codex

- 최대 70개 화염 puff의 개별 `draw_line`/`draw_circle` 호출을 하나의 triangle batch로 합쳤다. 8각형 머리와 굵은 사각 꼬리로 기존 불꽃 혀 실루엣·색·페이드·귀환 방향·벽에서 접힌 꼬리를 유지한다.
- 고공속 화염은 가득 찬 배열에서 `pop_front`와 새 Dictionary 생성을 반복하지 않고 기존 70개 항목을 순환 재사용한다. puff 진행도 역순 인덱스 삭제로 바꿔 `duplicate/erase` 비용을 없앴다. 실제 피해는 기존 연속 범위 틱을 그대로 사용한다.
- 전방위 화염에서도 `벽 반사탄`이 작동한다. 각 5도 방향은 첫 벽까지 진행한 뒤 남은 사거리만 한 번 반사되며, 반사 경로에 닿으면 +50%다. `돌아오는 탄`의 100% 귀환 재타격과 동시에 있으면 두 효과가 함께 적용된다. 일반 부채꼴의 반사 전용 +50% 규칙도 유지했다.
- 반사/레이저 fan segment는 피해 틱마다 한 번만 만들고 모든 적이 공유한다. 전방위 반사 시각의 여러 quad와 끝 테두리도 각각 한 batch로 묶었다.
- 실제 렌더 비교(현재 RTX 5070): 일반 전방위 draw calls 1,441.9→782.9(-45.7%), 최종 3페이즈 전방위 1,237.1→415.3(-66.4%). 최종 3페이즈 p95 14.12→13.98ms. 일반 전방위 p95는 19.01ms, 귀환+반사 동시 조합은 19.38ms라 안정적 60 FPS는 아직 아니다.
- 검증: flare perf 7/0, reported combat 9/0, perk 56/0, flare laser 5/0, flare text 11/0, visual fixes 106/0, post-playtest audit 통과. `flame-cone.png`, `flame-ring.png` 재캡처, 관련 스크립트 진단 0, Funplay 메인 런타임 오류 0. EXE는 내보내지 않았다.
## 2026-10-30 KST — 일반 전투 hot-path 추가 최적화 — Codex

- 기존 공간 격자의 `_grid_list`를 탄환 충돌 후보에 그대로 재사용해 탄환 및 관통 반복마다 `enemies + boss_cores`를 할당하던 경로를 제거했다. 유한 사거리 화염은 벽 반사를 포함해 원래 사거리 원 밖의 적을 광선별 검사 전에 제외한다. 레이저는 무한 사거리라 이 broad-phase를 적용하지 않는다.
- 전방위 화염 고리, 피해 숫자·파편, 보스 사망 효과·대시 잔상·타격/스킬 효과는 매 프레임 `duplicate()` 후 값 검색 `erase()`를 쓰지 않고 역순 인덱스로 갱신·삭제한다. 운석 표시명은 kind별로 캐시한다.
- 불타는 운석 코트의 균열과 윤곽선을 색/두께별 multiline으로 묶었다. 직접 갱신 프레임과 캐시 재생 프레임 모두 동일한 선분을 그리되 개별 polyline 제출 수를 줄였다.
- 같은 렌더 프로브 실행 계열에서 일반 전방위 드로우콜은 786.5→720.1(-8.4%), 상태 효과 그리기 CPU는 1.657→1.379ms(-16.8%)였다. 최종 3페이즈는 약 415 draw calls와 p95 14.5ms, 일반 전방위는 p95 약 20.7ms로 측정 변동 속에서도 16.7ms를 넘는다. 목표 i5-1135G7/Iris Xe의 고정 60 FPS는 아직 보장하지 않는다.
- 검증: flare perf 7/0, flare laser 5/0, hit numbers 17/0, reported combat 9/0, enemy combat 76/0, combat gate 30/0, render batch 541/0, visual fixes 106/0. 관련 3개 스크립트 Funplay 진단 0, 메인 씬 런타임 콘솔 오류 0. 전체 스크립트 진단의 6개 오류는 `res://.claude/worktrees/clever-faraday-b977b5/` 아래 오래된 격리 테스트뿐이며 현재 프로젝트 파일 오류가 아니다.
- 수정 파일: `scripts/core/run_state.gd`, `scripts/combat/world.gd`, `scripts/ui/hit_numbers.gd`, 공유 상태 문서. EXE는 내보내지 않았다. 다음 큰 병목은 일반 전투 `sec_prisms_enemy_loop` 약 5.6ms, 그 안의 body/cache 약 2.2ms와 status 약 1.4ms, glow 약 1.1ms다. 추가 큰 폭 개선은 코트/운석을 별도 유지 캔버스나 MultiMesh로 옮기는 구조 변경 및 목표 노트북 실측이 필요하다.
## 2026-10-30 KST — 전체 게임 최적화 묶음 2 — Codex

- 사용자의 지시에 따라 화염 전용 최적화는 중단하고 모든 전투에 공통인 운석 렌더 경로를 다뤘다.
- 같은 프레임에 등장한 운석들이 이후에도 같은 프레임마다 캐시 캔버스를 한꺼번에 갱신하던 문제를 ID별 위상으로 분산했다. 첫 표시는 즉시이며 본체 이동·회전과 평균 갱신 주기는 유지된다. 일반 운석과 감염 운석 모두 적용되고, 단일 대상인 보스 캐시는 건드리지 않았다.
- 적 루프는 본체 종류와 관계없이 매 프레임 11개의 삼각함수 기반 임시 외곽점을 만들고 있었다. 평상시 캐시/네온/메시 본체에는 쓰이지 않으므로 조준 윤곽·피격 윤곽·상태 코트를 새로 캡처하는 프레임에만 생성한다. 프리즘·부화체·고유 외곽선처럼 실제 매 프레임 도형을 쓰는 종류는 기존 경로를 유지한다.
- 동일 렌더 quick-probe 계열 방향성 비교: 혼합 전투 `world` 2.74→2.45ms, `body` 0.59→0.41ms, `enemy loop` 1.46→1.25ms, 평균/최대 프레임 대기 12.43/55.14→12.20/48.75ms. 두 실행의 적 수가 50/48로 달라 통제 벤치마크로 보지는 않는다.
- 검증: `perf_render_batch_test` 541/0, `visual_fixes_1020_test` 106/0, `enemy_combat_test` 76/0, `world.gd` Funplay 진단 0. EXE는 내보내지 않았다. 다음 묶음 후보는 공통 glow 합성, 최종 보스 hazard/overlay 및 목표 노트북 새 실측이다.
## 2026-10-30 KST — 고정 성능 병목 진단 — Codex

- 사용자의 요청에 따라 추가 최적화를 멈추고 병목 확정에 집중했다. `tests/perf_bottleneck_probe.gd`를 추가해 빈 전장/일반40/혼합40/최종3/최종3+적탄55 및 종류별 동일 20마리를 고정 개수로 비교할 수 있게 했다.
- 프레임 제한을 매 프레임 해제하고 종류별 워밍업 30프레임 뒤 120프레임의 wall-clock 평균/P95/P99, GPU, draw calls, primitives, render objects와 World 세부 계측을 기록한다. 빠른 무제한 실행에서 실제 wall-clock과 맞지 않는 Godot 누적 process/physics 모니터는 판정 출력에서 제거했다.
- 종류별 P95: 일반 0/1/2는 3.33/3.24/2.97ms, 프리즘 9.16ms, 블랙홀 7.83ms, 황금 운석 7.78ms, 소환 7.46ms, 방패 6.99ms, 차원 이동 6.21ms, 충격파 5.60ms. GPU는 모두 0.08~0.11ms였다.
- 결론: GPU나 일반 운석 수가 아니라 특정 특수 운석의 메인 스레드 CanvasItem/GDScript 렌더 제출이 일반 구간의 확정 병목이다. 프리즘은 23,994 primitives(일반 중형 8,528), 블랙홀·소환·방패·황금 운석은 cached-body painter와 glow 비용이 특히 컸다.
- `docs/ai/PERF_BOTTLENECK_20261030.md`에 결과, 한계와 다음 최적화 순서를 기록했다. 진단 스크립트 Funplay 오류 0. 이번 단계에서 게임 동작·렌더 구현은 더 수정하지 않았고 EXE도 내보내지 않았다.

## 2026-10-30 KST — Claude Opus 5.5 session summary (for Codex, who takes the boss-pattern texture work)

- Perf (measured, commits 8547192..7e827c0): frame time follows triangle count (CPU vertex work; GPU ~0.1 ms). TriBatch batches painter shapes; special meteors -17..-40%; game logic tick -20% (sweep-and-prune bumping, hoisted enemy-shot work, steering every 0.45 s); boss bar/glow/rings trimmed (worst boss frames 18-22 -> 12.5-18 ms). Probes: tests/perf_bottleneck_probe.gd (-- kinds), tri_trace_check.gd, sim_probe_check.gd, boss3_live_check.gd, boss_prims_check.gd.
- Next perf step handed to Codex: bake static boss-pattern visuals (rings, discs, telegraph lines) and boss-bar ornaments into textures, keep the motion; expected -20..30% boss frames.
- Gameplay/UI this session: hacked meteors pay hits over 10 s + release burst; infected 레이저/저격 boundless (shield stops once; 철벽 요새 stores 1000%); mini mines = plain mine 40% smaller with violet spikes; 새로고침/강화 icon cells, yellow/green frames along the card's cut corners, guards so animations are never cut; 등급 상승 renamed 강화 in player text; card/hover text consistency (live numbers, 광역 피해 per card, colours, underlines everywhere incl. codex/owned tab); perk panel = attribute panel size; guide pages playable (card page: picking swaps that card).
- Still uncommitted in the working tree (mixed with Codex's own earlier edits): scripts/combat/boss_flow.gd (`shake.emdit` -> `emit` fix), scripts/core/card_lines.gd (체력 높은 운석 text), synergy.gd, report.gd, codex_data.gd and two tests.
- Waiting on the user: infected balance direction (data: tests/infected_balance_check.gd), 차원 이동 "second attack", ultimate effects, real laptop run.

## 2026-10-30 KST — 최종 보스 3페이즈 텍스처 레이어 최적화 — Codex

- 사용자 요청대로 최종 보스 3페이즈를 고정/단순 변형/실시간 변형으로 나눴다. 고정 몸체·홍채·촉수, 회전 고리·왕관, 호흡 날개, 궤도 장갑을 네 SVG 텍스처로 분리하고, 동공 추적·파손 균열·각성 균열·타기팅 윤곽·페이즈 섬광은 실시간 도형으로 유지했다. 1·2페이즈 기존 렌더러는 건드리지 않았다.
- 고정 무제한 프로브: final3 평균/P95/P99 3.100/4.142/4.574→1.576/2.009/2.260ms, primitives 11,864→7,186, draw calls 243→205. 적탄 55개 포함은 3.354/4.528/6.228→1.784/2.035/2.336ms, primitives 12,340→7,634.
- 캡처 `validation/observer-p3-opt-3a.png`, `observer-p3-opt-3b.png`에서 고정 이미지 레이어와 움직이는 동공·균열·장갑을 확인했다. 보스 통합 100/0, 이동 167/0, 패턴 31/0, 피날레 2/0, 테마 렌더 63/0. `neon_kinds.gd` Funplay 진단 0, 메인 런타임 콘솔 오류 0.
- 수정: `scripts/ui/neon_kinds.gd`, `assets/boss/observer_p3_{core,aura,wings,plate}.svg`, 성능/공유 상태 문서. EXE는 내보내지 않았다. 목표 i5-1135G7 + Iris Xe의 실전 60 FPS와 최종 외형 승인은 아직 별도다.

## 2026-10-30 KST — 회전 레이저 부채꼴 경고 — Codex

- 회전 레이저 발사 전에 13개의 굵은 방사선을 동시에 그리던 경고를 제거했다. 이 표현은 여러 직선 레이저가 한 번에 발사되는 것처럼 보였다.
- hazard의 실제 시작 각도·회전 부호·arc를 그대로 사용해 하나의 저명도 부채꼴, 실선 시작 경계, 점선 끝 경계, 외곽 호와 방향 화살표, 카운트다운 충전 호를 그린다. 공격 중 레이저와 충돌·피해·지속시간은 건드리지 않았다.
- `validation/clock-laser-warning-sector.png`를 실제 `run.tscn`에서 캡처했다. boss moves 169/0, boss patterns 31/0, boss integration 100/0, theme render 63/0. `world.gd`, 이동 테스트와 캡처 fixture Funplay 진단 0. EXE는 내보내지 않았다.

## 2026-10-30 KST — 잃은 체력 조건 카드 표시 분리 — Codex

- 조사 결과 공격력 카드 `벼랑 끝 분노`와 공격 속도 카드 `벼랑 끝 질주`의 실제 효과·카드 데이터는 이미 분리돼 있었다. 문제는 두 카드가 공유하는 `잃은 체력` 툴팁이 플레이어가 현재 보유한 `crisis_atk/crisis_rate` 누적값을 동시에 읽어 공격력 카드에도 공격 속도를 표시한 것이었다.
- 각 카드의 회색 줄과 카드 문맥 툴팁을 해당 선택의 `잃은 체력 1%당 증가량` 및 `체력 30% 이하 최대 증가량`으로 변경했다. 공격력 카드는 공격력만, 공격 속도 카드는 공격 속도만 표시하며 `현재 0% → 55%` 같은 누적 스탯 문구는 없다. 밸런스 수치·조건 공식·등장 확률은 바꾸지 않았다.
- 검증: card lines 104/0, card conflict 16/0, codex terms 79/0, reported UI 5/0; `card_lines.gd`, `card_text.gd`, 테스트 Funplay 진단 0. `operational_ui_test`는 이번 변경과 무관한 `체험 선택 후 두 버튼 복귀` 한 항목이 두 번 동일 실패(89/90)했다. EXE는 내보내지 않았다.

## 2026-10-30 KST — 감염 운석 패치·도감 관리자 모드·랭킹 정리 — Claude Opus 5.5

- 감염 지뢰: 체력 = 최종 보스 처치 5초 뒤 기준 1000 (`INFECTED_MINE_HP / 2.3 × difficulty_scale`), 미니 지뢰는 깔린 자리 고정. 감염 단발: 큰 탄이 기체 150px 안에서 8발로 분열. 감염 연사: 3발마다 1발 예측 조준. 감염 산탄: 0.6초 뒤 잠시 멈췄다 기체 쪽으로 되돌아옴. `tests/infected_growth_check.gd`(모든 감염 종류의 최종 후 3%/s 성장, 지뢰 1000, 미니 고정), `tests/infected_buff_check.gd` 통과.
- 도감: 입력 칸 없이 1128 입력 시 관리자 모드 토글(`App.admin_mode`), 테스트 소환은 관리자 모드에서만 표시.
- 랭킹: 같은 학번+이름은 한 항목(최신 기록이 표시), 프로필 `지난 기록 N` 탭에서 모든 기록 열람, 관리자 수정/삭제는 그 참가자의 모든 기록에 적용. 결과 화면 `기록 남기지 않기` 버튼 상시 표시. `tests/ranking_profile_test.gd` 10/0.
- 사용자 요청으로 공유 서버 랭킹 81행을 게임 클라이언트의 관리자 PIN 경로로 수정 1건 확인 후 전부 삭제(82/82 성공, 남은 행 0). 이 PC 로컬 scores.json과 서버 캐시는 user://backup_20261030/ 으로 이동(백업 보존). 학교 PC 등 다른 PC의 로컬 파일은 건드리지 못함.
- 회귀: infected_all 102/0, boundless 4/0, enemy_combat 76/0, special_enemies 30/0, combat_gate 30/0, mixed_soak 18/0, ranged 55/0, advanced 43/0, event_flow 52/0, event_meta 133/0, ui_input_gate 118/0, shared_leaderboard 37/0, codex_book 37/0. EXE 재내보내기(Stellaria.exe 10-30 09:37).

## 2026-10-30 KST — Codex 중단 작업 확인·도감 관리자 모드 종료 — Claude Opus 5.5

- Codex가 남긴 `operational_ui_test` 1건 실패(“체험 선택 후 두 버튼 복귀”)는 카드 텍스트와 무관하고, Claude가 같은 날 결과 화면 버튼을 `기록 남기지 않기`로 바꾼 데서 온 오래된 기대값이었다. 테스트(operational_ui, phase1)를 새 규칙으로 갱신: operational_ui 90/0, phase1 167/0. Codex의 잃은 체력 카드 표시 수정은 card lines 104/0, card conflict 16/0, codex terms 79/0으로 정상(작업 트리, 미커밋 — Codex 소유).
- 도감 관리자 모드는 도감을 닫거나 다른 탭으로 옮기면 꺼진다(`codex_book._exit_tree`). codex_book 38/0.
- 최종 보스 후 체력 3%/s 성장은 생성 시점에만 적용됨을 확인(`_scale_enemy_health`가 surge 이후 조기 반환). infected_growth_check에 “살아 있는 운석은 체력이 그대로, 10초 뒤 생성분만 강함” 검사 추가. EXE 재내보내기(10-30 09:43).

## 2026-10-30 KST — 대형 요청 일부 구현, 사용량 소진으로 중단 — Claude Opus 5.5

완료(테스트 통과: hack 25/0, hack_debt 5/0, card_lines 104/0, lift_reroll 10/0, event_flow 52/0; 화면 확인 안 함, EXE 미내보내기):
- 해킹: 감염체 해킹 불가; 해킹된 운석은 플레이어를 보거나 쫓지 않고 가장 가까운 적과 거리 유지·조준(`Hack.steer_hacked`, world `hack_look`); 돌진·연속 돌진·혜성 정지; 증폭은 기체로 와서 10초 강화(공격력·최대 체력 +30%, 이동 +15%, HUD 아이콘); 지뢰는 적에게 날아가 자폭; 소환은 적을 들이받는 해킹 부화체 생성; 아군 탄 그림 개선; 피해 0.25초마다 10%, 해제 시 남은 피해 150% 폭발; 해킹 설명 문구 갱신.
- 랭킹 상세 통계가 서버 갱신마다 맨 위로 튀던 문제(변경 없으면 다시 그리지 않음 + 스크롤 유지), "이름 수정" 글자 잘림(가운데 정렬 버튼 글자 자르지 않음).
- 소환체 없을 때 총사령관·지휘 강화 카드 제외.
- 보스바가 타이머 가림: 타이머 z_index 5, 보스바 14px 아래로.
- 감염 차원 이동 탄: 1초간 40% 속도 후 240%로 돌진, 그리기 경량화.
- 스페셜 카드 못 뒤집을 때 흔들림 + 빨간 테두리/금지 표시; 고등급 카드 잔불 애니메이션이 다른 카드 호버 시 멈추던 문제.
- 참고: GPT 수정 도구(zip)는 실행하지 않고 내용만 참고.

남은 일(다음 담당):
1. 튜토리얼 체험 화면 A안(가로로 넓혀 그림 칸 채우기, guide_zone/test_zone BOX 인스턴스화).
2. 마지막 튜토리얼 페이지 도감을 클릭 가능하게(인게임 ESC 패널처럼), 탭은 운석·강화만; "강화" 탭/보유 강화 등 → "카드"/"보유 카드" 이름 변경(카드 등급 '강화'와 혼동 금지).
3. 위 변경들의 실제 화면 확인(보스 3페이즈 타이머, 해킹 동작, 거부 애니메이션), 전체 회귀, EXE 내보내기와 zip 3분할.

## 2026-10-30 KST — 튜토리얼 가로 체험·실제 도감 — Codex

- `TestZone`의 고정 BOX/VIEW/CENTRE를 기본값을 갖는 인스턴스 치수로 바꾸고, `GuideZone`에서만 588px 폭과 비례한 넓은 카메라를 준다. 기체 선택의 기존 308×308 체험은 호출하지 않아 그대로다. 더미·기체·벽·DPS·HUD·궁 게이지 유무 중앙 정렬·특전 패널은 모두 새 좌표계를 사용한다.
- 마지막 튜토리얼 페이지는 정적 캡처 대신 실제 `PanelView`/`CodexBook`을 임시 `RunState`와 전체 관측 목록으로 띄운다. 탭은 운석·카드 두 개뿐이고 검색·필터·스크롤·항목 선택이 작동한다. 튜토리얼 `CodexBook`은 1128 관리자 입력과 테스트 소환을 무시하며 실제 런/저장 상태를 바꾸지 않는다.
- 플레이어용 목록 명칭은 `보유 강화`/`강화`에서 `보유 카드`/`카드`로 바꿨다. 스페셜 카드 등급 상승의 강화, 강화 N회, ▲, `card_can_lift`, 운석 kind 10 강화는 건드리지 않았다.
- 증거: `validation/guide/03.png`, `05.png`, `11.png`은 `--no-window --audio-driver Dummy` 캡처로 직접 확인했다. codex_book 38/0, operational_ui 90/0, ui_input_gate 118/0, card_lines 104/0, hack 25/0, hack_debt 5/0, lift_reroll 10/0, phase1 167/0, event_flow 52/0. Funplay UI 진단 0; 전체 6개 오류는 기존 `.claude/worktrees/...` 테스트다.
- 완료 범위는 튜토리얼 A안/실제 도감/용어와 무음 자동 회귀다. 보스 3페이즈 타이머, 해킹 각 유형의 실제 화면, 스페셜 거부, 랭킹 화면의 장시간 상호작용 캡처는 전용 fixture가 필요해 아직 미확인이다. EXE는 내보내지 않았다.

## 2026-12-11 KST — 모바일 전환 0단계 버그·밸런스 — Claude Opus 5.5 (단독, Codex 사용 중단)

- 사용자 결정: Codex 사용 중단(Claude 단독), C++(GDExtension) 최적화 허용, 다운로드 허용. 기획·결정은 `docs/ai/MOBILE_PLAN.md`.
- Codex 미커밋 잔여물(절단자→차원 추격자 문구, 테스트·사운드 도구 등)을 검토해 커밋(703a8d8)으로 보존.
- 수정·구현(모두 커밋):
  - 운석 글로우가 윤곽 점을 하나씩 건너뛰어 안쪽 오각형이 깜빡이던 문제(제 10-30 최적화 회귀) 수정.
  - 기체 자체 공속·공격력·이동·탄속 보정을 카드 칸과 분리(`ship_rate/damage/speed/velocity`, `rate_scale()` 등): 모든 기체의 카드 %가 100%에서 시작, 카드 +10%가 모든 기체에 같은 비율.
  - 감염체 이속 1.3→1.05, 감염 추격 0.8배. 몸 전체가 화면 안일 때만 공격. 차원 추격자는 경고 돌진으로만 피해(몸통 접촉 없음, 화면 밖 대기).
  - 부활(부활 카드·최후의 반격): 무적 1초, 반경 340 적 밀쳐내기, 빛기둥 연출. (부활 자체는 원래 동작함 — 재돌진에 다시 맞아 죽은 것)
  - 최종 보스 구역 절단: 그려지는 축소 차원 추격자 몸체 크기로 피격(일반 피해).
  - 피어서 궁극기 보스 체력바 보라색(배치 그리기에 덮이던 문제 + 흰 잔상 제외).
  - 레이저 특전 잔광 0.5초(지나가는 적 1회 피해, 이미 맞은 적 제외).
  - 체력·보호막 크기 비례 공격력 4종을 합산해 최대 +100%.
  - 스페셜 뽑기 새로고침(↻/R, 레벨업 새로고침 횟수 공유).
  - 해킹: 피해 = 내 공격력 × 0.6 × 사격 간격(초) × 출력 탈취, 해킹 레이저는 보라 레이저, 돌진·연속 돌진·혜성은 적에게 돌진, 감염체 해킹 불가.
  - 스페셜 강화 확률 안 A(등급별, 에픽까지 대성공 5%).
- 검증: 관련 테스트 전부 통과(ship 101/0, card_lines 105/0, special_core 23/0, hack_tools 7/0, laser_afterglow 5/0, special_reroll 7/0, boss_moves 169/0, boss_integration 100/0, enemy_combat 76/0, perk 57/0 등). 화면 캡처로 깜빡임 외 항목(보스바 보라색, 스페셜 새로고침 칸, 해킹 레이저·돌진) 확인.
- 남은 일: 난이도 4단계, 신규 기체 8종(스웜→루멘→미러→리퍼→오라클→팬텀→그래비톤→스펙터), 기체별 특전, 균열·구역 전환, 메타(코인·레벨·스킬트리·상자·상점·업적), 학교 요소·랭킹 PIN 제거, 모바일 조작·최적화(이미지 굽기, C++), 광고·결제.

## 2026-12-11 KST — 난이도 4단계·랭킹 PIN 제거 — Claude Opus 5.5

- 난이도(`scripts/core/difficulty.gd`): 쉬움/보통/어려움/불가능. 보통=기존. 쉬움: 강한 운석 -40%, 감염 없음, 보스 60%, 차원 추격자 50%. 어려움: 운석 체력·피해 +30%, 이동 +15%, 공격 주기 -20%, 강한 운석 1분 일찍, 돌진 속도 +25%·거리 +30%, 보스 +50%, 감염 확률 2배·체력 +50%, 차원 추격자 최대 10·간격 2초. 불가능: 소형·중형·대형 없음, 감염 처음부터, 예측 조준·빠른 판단, 보스 2배. 쉬움·보통만 열림, 최종 보스 처치로 다음 난이도 해금(App.unlocked_difficulties, settings.json). 기체 선택 화면 왼쪽 아래에서 선택. 테스트 difficulty_test 13/0.
- 미구현(다음): 어려움의 운석별 고유 특성 강화(산탄 탄 수 등), 불가능 보스 페이즈 +1·신규 패턴(차원 추격자 소환·즉사기·무적+패링).
- 랭킹 관리자 PIN·Shift+E 관리 화면·도감 1128 관리자 모드(테스트 소환) 제거. 클라이언트는 PIN을 보내지 않고, 워커 코드는 토큰만 허용하도록 수정. 워커 배포는 Cloudflare 로그인이 없어 미실행(사용자 `npx wrangler login` 후 `npx wrangler deploy`, 남은 `ADMIN_PIN` 시크릿은 `npx wrangler secret delete ADMIN_PIN`).
- 기체 합의안·기체별 특전·균열 목록을 `docs/ai/MOBILE_PLAN.md`에 기록.
- 다음: 신규 기체(스웜부터), 기체별 특전 구조. 미결: 기체별 "전용 속성(새 카드 묶음)"을 만들지 여부.

## 2026-12-11~12 KST — 스위프트 빙결 개편·빙결 반사탄 패링·기체별 특전 구조 — Claude Opus 5.5

- 사용자 요청(13:59): 빙결 반사탄 = 우클릭 패링, 튕긴 탄·레이저는 쏜 적에게 유도(죽었으면 사망 위치에서 가장 가까운 적), 얼음색, 맞은 적 1초 빙결; 궁(절대영도) 빙결 추가 피해 30%→100% 대신 3발 맞으면 풀림, 0/1/2발 그림이 달라야 함, 반사탄 빙결도 같음, 풀리면 150% 피해 + 3초 이속 -40%.
- 구현:
  - `scripts/combat/freeze.gd`(신규): 적별 빙결(`freeze_time`, `freeze_hits`), 빙결 중 함선 타격 ×2, 3번째 타격에 파쇄(공격력 150% 즉시 피해 + 3초 40% 감속), 저절로 녹으면 파쇄·감속 없음. 절대영도는 적마다 얼리고(시전 중 새로 나온 적 포함, 깨진 적은 같은 시전에 다시 얼지 않음) 궁이 끝나면 그 얼음도 녹음. 적 탄·보스 장판 정지는 그대로. 냉기 지대·궤적의 둔화(+30%)는 유지.
  - `scripts/combat/parry.gd`(신규): 0.5초 패링(모든 피해 차단), 열 때 반경 150 안의 적 탄과 창 안에 닿는 탄·레이저를 얼음 유도탄(레이저는 얼음 창)으로 쏜 적에게 반환. 탄 300%·레이저 600%(보스 절반), 패링당 최대 12발, 대기 2초(아무것도 못 막으면 0.5초). 적 탄에 `owner`(발사자 id)를 붙이고 사망 위치를 기억(`fallen`).
  - `scripts/ships/swift.gd`(신규, 기체 모듈 첫 사례): 냉기 궤적(1.5초, 35% 감속, 1초 머물면 1초 빙결), 얼음 광선(빔 110%, 1초 40% 감속, 잔광 0.5초), 순간 동결(치명 피해를 막고 체력 50%로 2초 얼음 속 무적·이동/사격 불가 → 주위 적 2초 빙결 + 부활 밀쳐내기, 120초마다).
  - 기체별 특전 구조: `Synergy.SHIP_PERKS`/`pairs_for`/`all_perks`; 1단계 공용, 2·3단계는 기체 전용이 있으면 그것, 없으면 오리온 것. 특전 패널·정보창·도감·피해 기록·결과 보고가 기체별 목록을 읽음.
  - 입력: 우클릭 `parry` 액션(전투 중, 특전 보유 시). HUD 패링 칩 표시. 사운드 매핑(파쇄=crystal_break, 순간 동결=freeze, 노바=nova). 특전 아이콘 SVG 4개.
  - 그래픽(world.gd): 빙결 적은 얼음 결정에 갇힌 모습으로 0타(온전)/1타(균열 3)/2타(쪼개짐·조각 낙하·깜빡임) 구분, 보스는 얼음 고리, 해동(감속)은 얇은 서리막과 별도 아이콘, 얼음 유도탄·얼음 창·얼음 광선·냉기 궤적·순간 동결 육각 블록·파쇄/결빙 연출.
- 해석 메모: "빙결이 풀리면 150%의 피해를 받아"는 파쇄 순간 공격력 150% 1회 피해로 구현("3초간"은 감속에만). 수치(패링 300%/600% 등)는 첫 값.
- 검증: `tests/swift_freeze_test.gd` 56/0. 전체 헤드리스 회귀 109개 묶음 — 오늘 앞서 바뀐 규칙(진입 우선·벽 봉쇄, 체력 비례 공격력 7.2%, 기체 탄속 분리)과 어긋난 옛 테스트 5개를 현재 규칙으로 고쳐 통과(card_logic_fixes 44/0, enemy_logic_fixes 89/0, synergy 25/0, user_batch_1016c 15/0, feedback_1023 19/0), special_click은 창이 필요한 테스트라 숨김 데스크톱에서 0 실패, perf_boss_pixel은 렌더 전용 SKIP. 숨김 데스크톱 캡처 `validation/swift-ice.png`로 단계별 얼음·반사탄·광선·궤적·순간 동결 확인(창 표시 없음).
- C++: godot-cpp(4.5 브랜치, 4.6.3 호환) 디버그 라이브러리 빌드, 시험 확장 DLL을 Godot에서 로드·호출 확인(`../.tools/gdext-template`). VS 2026 Community 인스턴스 오인·한글 경로 응답 파일 문제 해결법은 메모리에 기록.
- 독립 검토(Ultracode 워크플로: 리뷰어 4명 + 반박 검증 6건, 6건 모두 확인) 반영:
  - 일반 보스 레이저(조준·격자·방사·방패판)도 패링 시 얼음 창으로 반환(전에는 회전·시계·연결 레이저만).
  - 빙결이 속도를 지우지 않음(얼음이 녹거나 깨지거나 궁이 끝나면 원래 속도 복원): 돌진 중 언 차원 추격자·보물 운석이 영구 정지하던 문제.
  - 순간 동결: 얼음 속에서는 즉사 공격 포함 어떤 피해도 받지 않음, 반동·속도 0, 사망 시 얼음 해제, 최종 보스 좁아지는 영역의 체력 감소도 멈춤; 노바가 다 얼리므로 밀쳐내기 생략.
  - 기체 선택 화면·궁극기 툴팁·특성 문구를 새 규칙으로(+30%는 냉기 위 적, 언 적은 2배).
  - 얼린 보스는 예약 공격·광선·표식·순간이동이 멈춤; 절대영도 중 얼음이 깨진 보스는 궁이 끝날 때까지 패턴·돌진을 시작하지 않음.
  - 얼음 광선 한 번 발사 = 한 발(벽 반사 구간이 같은 적을 다시 깨지 않음), 12번째 이후·잔광도 빙결 규칙 적용.
  - 반사 빙결탄도 다른 얼음 위에서는 +100%와 균열(자기가 깬 얼음은 다시 얼리지 않음); 사망 위치는 16초 보관(개수 제한 64 → 시간 기준); 해킹된 아군은 반사·궤적·광선 감속 대상에서 제외; 죽은 지뢰는 절대영도 중 정지.
  - 냉기 궤적 판정은 틱마다 적 몸 전체로 한 번(`on_trail`)만 하고 감속·+30%·그림이 같이 씀.
  - 그리기: 얼음 결정을 프레임당 3회 그리기 호출로 묶음(전에는 적 1마리당 23~44회), 체력바·상태 아이콘을 얼음 위로, 저사양(품질 3) 몸체를 뒤 레이어로 옮겨 얼음이 가려지지 않음, 얼음 효과 전용 목록(다른 효과를 밀어내지 않음), 언 사격 운석의 포신 방향 고정.
  - 게임 안내 체험 구역의 특전 패널이 고른 기체의 특전을 표시.
- 검증: swift_freeze 71/0(검토 수정 확인 15개 추가), 전체 헤드리스 회귀 108개 통과(special_click은 숨김 창 0 실패, perf_boss_pixel 렌더 전용, enemy_logic_fixes 병렬 실행 1회 실패는 단독 4회 재실행 모두 통과 — 이번 변경과 무관한 간헐 실패로 판단), 숨김 데스크톱 캡처 `validation/swift-ice.png`·`swift-ice-q3.png`(저사양에서도 얼음 표시) 확인. `tests/Run-Hidden.ps1`는 ` -- ` 뒤 사용자 인자가 있어도 `--log-file`을 엔진 옵션 자리에 넣도록 수정.
- 남은 일: 모바일 패링 버튼(터치 단계); 다른 기체 전용 특전(플레어·스플리터·타이탄·피어서, 이후 신규 8기); 사용자 체감 확인(패링 수치·150% 해석); 저사양에서 냉기 코팅이 안 보이는 기존 동작(코팅 캐시가 실제 몸체 그림에서 만들어짐).

## 2026-12-12 KST — 불가능 해금·안내 1회·언어 설정·신규 기체 1~4(스웜·루멘·미러·리퍼)·마스터 플랜 v2 — Claude Opus 5.5

- 사용자 요청: "하던거 한다음에 기체 제작 먼저해줘 일단은 테스트로 다 사용 가능하게 해봐", "언어 변경도 설정해서 … 기능만", "튜토리얼은 한번만 보여주고 따로 버튼으로 다시 볼 수 있게", 불가능 = 어려움 100만 점.
- 커밋:
  - `90d2f2d` 불가능은 어려움에서 1,000,000점을 넘기면 열림(최종 보스 처치 조건 대신).
  - `9a9bad1` 게임 안내는 첫 게임 시작에서 한 번(settings.json guide_seen), 메뉴 '게임 안내 / T'로 다시 보기.
  - `2f9d69c` 설정 > 언어: 자동(기기·시스템 지역) 또는 locale/ 안의 언어, 한국어가 원본·대체 언어, `tools/extract_strings.py`가 locale/stellaria.pot(1,360개) 생성. 번역은 아직 없음.
  - `0ce4f64` 기체 모듈 구조(`scripts/ships/ship_module.gd` 훅, `modules.gd`), 선택 화면 2열, 모든 기체 선택 가능 + 스웜(드론 3, 벌집, 자폭 편대·방어 드론·여왕벌, 군단 호출, 특전 4).
  - `fd26d6b` 루멘(사거리 420 지속 광선, 1.5초에 +150%, 과열, 분광·집속 렌즈·연쇄 점화, 태양 렌즈, 특전 4).
  - `d62f921` 미러(사라지지 않는 원반, 반사 장갑·대쉬 후 패링, 패링·프리즘·방패 원반, 거울 결계, 특전 4; 레이저 훅 `catch_shot`/`on_laser`).
  - 이번 커밋: 리퍼(`scripts/ships/reaper.gd`) — 낫이 떨어진 자리에 남음, 던질 때·착지·회수 때 즉시 30%, 3초 출혈(0.2초마다 7.5%, 갱신만), 우클릭 회수, 필드 10개(넘으면 다 떨어진 뒤 효율 낮은 낫부터 회수: 9+9 → 8개 회수 확인), 처형(10% + 카드, 상한 60%/보스 10%, 보스는 체력 칸 종료 → 최종 보스 진화), 처형 회복 1%, 시작 업그레이드 처형 집행자·영혼 수확·숨통 끊기, 궁 처형의 시간(10초, 좌클릭 붉은 낫 3개, 일반 적 즉시 처형, 보스 낫마다 최대 체력 10% + 300%), 특전 회전 낫·피의 계약·낫 폭풍·죽음 회피. 공용: `Effects.execute`, `Synergy.execute_line/execute_cap`(기체별 처형 상한, 다른 기체는 보스 처형 없음 그대로), ShipModule `ship_action`(우클릭)·`field_click`(좌클릭)·`on_execute`·`shot()`.
  - 함께 고친 버그: 루멘 광선과 미러 원반이 적중 카드(미사일·연쇄·화상·처형·파편 등)를 싣지 않아 효과가 없었고, 해킹의 공격 횟수에도 잡히지 않았음 → 둘 다 반영.
- 마스터 플랜 v2: 사용자 메시지 원문 전체를 체크리스트 272개로 뽑아 저장소와 대조·비평한 계획을 `docs/ai/MASTER_PLAN_V2.md`로 보관(MASTER_PLAN.md에서 연결). 1단계 = 신규 기체 8종.
- 해석·선택(사용자 확인 대상): 회수는 우클릭만(좌클릭은 이동·수동 사격에 쓰임; 궁 중 좌클릭은 처형 낫). 처형의 시간·처형 집행자·영혼 수확·숨통 끊기라는 이름과 낫 피해 1.8배·초당 1.6회·범위 40은 Claude 값. 보물 운석·차원 추격자는 보스와 같은 처형 상한, 붉은 낫으로 즉시 처형되지 않음.
- 검증: `tests/reaper_test.gd` 51/0(착지·즉시 피해 수치, 출혈 15틱·3초 상한, 회수 피해, 9+9 → 8 회수와 적이 있는 낫 유지, 단발 11개 → 10개, 연속 사격, 처형 10%·회복 1%, 상한 60/80%·보스 10/20%, 다른 기체 50%·보스 0, 중간 보스 처치, 최종 보스 1칸 → 진화 3페이즈, 영혼 수확 1%, 숨통 끊기 +75%, 궁 3개·일반 적 처형·보스 10%·착지 1초 소멸·10초 뒤 소멸, 특전 4종, 관통·유도 카드 제외). 전체 헤드리스 회귀 115개 묶음: 알려진 두 개(special_click 헤드리스 전용, perf_boss_pixel 렌더 전용) 외 통과. 숨김 데스크톱 캡처 `validation/ship-reaper.png`(붉은 처형 낫·출혈 장판·기체 그림) 확인.
- 남은 일: 오라클 → 팬텀 → 그래비톤 → 스펙터, 공용 규칙(부활 체인·차원 추격자 경로 잠금, P1-04), 명단 마감(P1-12: 선택 화면 수치 훅, 하드코딩 목록 정리); 모바일 회수 버튼(터치 단계); 사용자 체감 확인.

## 2026-12-12 KST — 리퍼 검토 수정·오라클 — Claude Opus 5.5

- 리퍼 독립 검토(새 컨텍스트 서브에이전트) 반영 `aba7e48`: 출혈 목록 중복(2배속 출혈) 수정, 해킹된 아군이 Effects.impact로 처형되던 문제(모든 기체) 수정, 해킹되는 순간 출혈 중지, 낫 판정에 공격 탄 공간 격자 사용·낫별 효율 캐시(성능), 다중 사격 버프가 리퍼·루멘·미러에도 적용, 회수 효과음, 사망 연출 중 처형 회복 없음, 처형 낫 10%에 화상 보너스 미적용, 보스급(차원 추격자·보물) 체력바 처형 눈금, 처형 설명에 기체별 상한. 덤: `director.gd`에서 주석에 묻혀 소리가 안 나던 "boss"/"boss_skill" 복구(2f9da1e 이후), 특수 카드 획득 효과의 0 크기 불꽃 다각형 경고 방지.
- 설계 보관: `DIFFICULTY_BOSS_SPEC_20261212.md`(어려움·불가능 잔여, 4단계), `SHIP_PERKS_OLD4_SPEC_20261212.md`(플레어·스플리터·타이탄·피어서 특전, 3단계).
- 오라클(`scripts/ships/oracle.gd`): RunState 기본 총(오리온 피해) + 별탄(탄속 1.7배)이 대상의 이동(지난 틱 위치 차)을 읽어 만나는 지점으로 쏨. 특성 예지 영역: 반경 150 안 적 탄 50% 감속(밖에서는 원래 속도). 시작 업그레이드 탄막 역류(보호막이 깨질 때 영역 안 적 탄 정지 → 0.35초 뒤 쏜 적에게 탄 피해 2배로 반환, 보스 탄 포함), 운명의 족쇄(같은 적 3회 적중 → 75% 감속, 1초 뒤 유도 별탄: 다른 적은 관통하며 60%, 대상 150%, 맞아야 감속 해제; 대상이 죽으면 그 자리를 지나 화면 밖으로; 보스급은 감속 없음), 선견(치명타 후 다음 공격 = 예측 지점 3곳 관통 80%). 궁 예언의 별(체력 상위 5 적 표식, 1.5초 뒤 1500%, 표식 동안 그 적의 탄은 빗나감). 특전 예지 회피(죽을 탄 통과, 60초)·별의 인도(영역 안 +50%→가장자리 +10%)·운명 개변(r 300, 75%)·미래 시야(판당 1회 3초 전 자리로, 체력 50%).
- 공용 훅: ShipModule `shaped`(이제 RunState.fire_bullet이 실제로 호출), `shot_zone`, `shot_misses`, `on_shield_break`; Freeze.time_scale에 일반 감속(`slow_until`/`slow_power`); 반환탄 모양 "oracle_return", 별탄 모양 "oracle".
- 해석·선택(사용자 확인 대상): 탄막 역류 반환 피해 2배·정지 0.35초, 별탄 피해 150%/60%, 운명의 족쇄 보스 감속 제외, 선견의 3곳 = 대상 + 가장 가까운 두 적의 예측 위치, 미래 시야 체력 50%, 시작 업그레이드 이름(탄막 역류·운명의 족쇄)은 Claude 값.
- 검증: `tests/oracle_test.gd` 34/0, ship 156/0, reaper 56/0, lumen·mirror·swarm·swift_freeze 통과. 숨김 캡처 `validation/ship-oracle.png`(표식·족쇄·영역·별탄), `validation/ship-select.png`(11기 2열 목록) 확인.
- 다음: 팬텀 → 그래비톤 → 스펙터.

## 2026-12-12 KST — 오라클 검토 수정·팬텀 — Claude Opus 5.5

- 오라클 독립 검토 반영 `4d9a823`: 운명의 족쇄 별탄이 목표 주위를 맴돌며 영원히 못 맞히던 문제(목표 영구 감속, 죽은 자리 주위 무한 비행) → 180px 안에서는 직진, 죽은 자리를 지나면 직진 이탈, 비행 최대 2초(그 뒤 즉시 명중), 해킹된 목표도 명중. 예지 회피가 무적 충전·체력 카드로 막힐 피격에도 쿨을 쓰던 문제 → `RunState.would_kill`(hurt와 같은 순서). 탄막 역류 한 번에 최대 30발, 통과한 탄은 0.6초 뒤 다시 판정, 선견이 다중 사격 탄을 세 지점에 나눠 보내고 추가 탄은 각자 대상 id, 탄마다 쏜 대상(aim_id)을 기억해 연속 사격 후속탄도 올바른 대상을 예측, 별탄 판정에 격자 사용.
- 팬텀(`scripts/ships/phantom.gd`, 보석 기체): 짧은 칼날 두 자루(사거리 300, 1번 관통, 0.58×2). 대쉬 = 순간이동(160px, 지나간 선의 적에게 250%, 0.4초 무적), 대쉬 4칸(special_dash). 특성 잔상(1.5초, 기체를 노린 새 적 탄이 잔상으로 꺾이고 닿은 탄은 사라짐, 끝에 100% 폭발, 최대 6개). 시작 업그레이드 연속 섬광(+1칸, 순간이동 처치 시 1칸 환급)·암살(순간이동 뒤 1초 안 첫 공격 확정 치명 + 100%)·번개 잔상(잔상이 0.5초마다 180 안 적에게 40% 번개, 이동만 해도 1.5초마다 잔상). 궁 천 개의 섬광(3초 무적, 0.25초마다 순간이동 12번, 300%, 덜 맞은 적부터, 같은 보스 최대 3번). 특전 1단계 대시 거리 +40%(섬광 대쉬 대체)/궁극 가속, 2단계 그림자 분신(1초 안의 잔상이 함께 공격)·번개 발자국(순간이동 길 1초 전기, 0.25초마다 40%), 3단계 영혼 분리(떠난 자리 영혼이 3초간 모든 적 탄을 끌고 그동안 탄이 기체를 지나감, 12초마다)·유령화(2초 유령 후 50% 부활, 120초).
- 공용: ShipModule `bonus_cells`(RunState.max_stamina), `near()`(공격 탄 격자 조회). 캡처 스크립트 `dash` 옵션.
- 해석·선택(사용자 확인 대상): 칼날 피해 0.58×2(보석 기체 105~110% 목표, 순간이동 피해 별도), 순간이동 거리 160, 잔상의 "적 공격을 끈다" = 기체를 향한 새 탄을 잔상으로 꺾고 닿은 탄을 지움, 잔상 폭발 100%·반경 80, 번개 잔상 40%·180, 영혼 분리 발동 조건(순간이동 시, 12초마다)과 "투명" = 적 탄이 기체를 지나감, 시작 업그레이드 이름은 사용자 표의 것.
- 검증: `tests/phantom_test.gd` 29/0, ship 167/0, perk·oracle·reaper·mirror·lumen·swarm·swift_freeze 통과. 숨김 캡처 `validation/ship-phantom.png`(칼날 2개·잔상·번개 발자국·대쉬 4칸) 확인.
- 다음: 그래비톤 → 스펙터.

## 2026-12-12 KST — 팬텀 검토 수정 (사용 한도로 중단) — Claude Opus 5.5

- 팬텀 독립 검토 반영: 튜토리얼 대쉬 단계가 팬텀에서 멈추던 문제(RunState.dashes 카운터, tests/tutorial_dash_test.gd 9/0), 궁극기 보스 3회 제한을 피해에도 적용, 사망 중 궁극기 중지, 통과 탄 0.6초 뒤 재판정, 화면 밖 적은 궁극기 대상 제외, 유령화·루멘 일식 종료 시 회복한 체력 유지, 순간이동은 다음 틱에 실행(보스 등장·페이즈 정지 중 입력이 세계를 건너뛰지 않음), 잔상-적 탄 판정 캐시(성능), 그림자 분신 대상 1회 조회·aim_id·칼날별 위치, 시작 업그레이드 선택 뒤 대쉬 칸 가득. phantom 38/0, 기체 테스트 전부 통과.
- 남은 일: 그래비톤(모듈·테스트 초안 `docs/ai/drafts/graviton_*_draft.gd.txt`, 엔진 훅 필요: RunState 적 루프·몸통 충돌에 `held_until` 건너뛰기, world 취약 표시), 스펙터, 오라클 탄막 역류 반환 3배(플랜 3-2 #13), 루멘 궁 충전 기준(#1), 미러 궁 조정(#8), P1-04 공용 규칙, P1-12 명단 마감, 이후 플랜 순서.

## 2026-12-12 KST — 그래비톤 — Claude Opus 5.5

- 사용자: "기체들부터 제작해". 보관한 초안(`docs/ai/drafts/`)으로 그래비톤 구현(`scripts/ships/graviton.gd`, 보석 기체, 무속성).
- 무기: 자체 중력탄(오리온의 절반 연사, 430px/s, 사거리 560), 적에 닿거나 쏜 지점에서 특이점(1.5초, 반경 110, 0.25초마다 25%, 운석을 가운데로 당김, 보스급은 당기지 않음, 숨은 상한 40). 합체(사용자 문구 그대로, 모든 새 특이점): 닿는 특이점에 합쳐져 피해 합산(3개 = 300%), 반경 r0×√n(최대 2.5배), 시간 갱신. 특성 붕괴: 끝날 때 85% 폭발 + 끌어당긴 적마다 +15%.
- 시작 업그레이드 사건의 지평선(+40% 반경, +1초)·중력 렌즈(안의 적 받는 피해 +25%, 나온 뒤 1초, 약점 노출 표시)·중력 증폭(안의 적마다 피해 +8%·반경 +5%, 끌어당긴 적마다 +0.15초, 최대 10). 궁 블랙홀(5초, 기체를 따라다님, 반경 450 일반 운석을 나선으로 붙잡음: 이동·공격·몸통 피해 없음, 0.5초마다 현재 체력 1% + 공격력 15%, 끝에 가까울수록 최대 500% + 밀쳐냄, 보스급은 40% 감속만). 특전 연쇄 붕괴(붕괴 충격파가 반경 2배 안의 특이점을 연쇄로 터뜨림, 단계마다 +20%)·중력 장갑(반경 150 적 탄 -20% 속도)·쌍성(기체 둘레 특이점 2개 상시)·사건 역전(치명 피해 → 즉시 블랙홀 + 50% 부활, 120초).
- 공용: RunState 적 루프와 몸통 충돌이 `held_until`인 적을 건너뜀(붙잡힌 적), 취약(`vuln_until`) 적에 약점 노출 표시(스웜 자폭 편대도 해당).
- 해석·선택: 연쇄 붕괴는 "닿으면 합체" 규칙 때문에 닿는 범위로는 절대 발동하지 않아 충격파 범위를 반경 2배로 둠(Claude 값, 플랜 3-2 #18 대체안의 보완). 블랙홀 종료 피해 = 가까울수록 강함(#19), 지속 피해 1%+15%(#20)는 플랜 기본값. 특이점 틱 25%·붕괴 85%·탄속·사거리는 Claude 값(보석 기체 105~110% 목표).
- 검증: `tests/graviton_test.gd` 27/0, ship 178/0, perk·phantom·oracle·reaper·mirror·lumen·swarm·swift_freeze·enemy_logic_fixes 통과. 숨김 캡처 `validation/ship-graviton.png`(블랙홀 나선·특이점·쌍성·취약 표시) 확인.
- 다음: 스펙터(마지막 신규 기체).

## 2026-12-12 KST — 그래비톤 검토 수정 — Claude Opus 5.5

- 그래비톤 독립 검토 반영: (1) 한 곳에 계속 쏘면 합체가 끝없이 이어져 특이점이 영구화되고 피해가 무한히 커지던 문제 → 합체는 '층'으로: 겹친 동안만 피해 합산(3개 = 300%), 각 층은 자기 1.5초가 끝나면 자기 몫만큼 붕괴, 마지막 층과 함께 사라짐(연속 공급 시 최대 약 3~4층). 붕괴의 +15%는 그 층이 있는 동안 끌어당긴 적(최대 10). (2) 틱·붕괴·쌍성·블랙홀 피해에 치명타, 4번째 틱과 붕괴는 Effects.impact로 적중 카드 적용. (3) 블랙홀·특이점이 보스 소환 바위·회복 결정·돌진 중인 적을 끌지 않고, 블랙홀은 멀리서 공격하는 운석(블랙홀 운석·지뢰·프리즘)을 붙잡지 않음 — 기체 옆으로 끌려와 고리·폭발로 기체를 치던 문제. (4) 붙잡을 때 하려던 공격(경고·레이저·돌진) 취소, 놓을 때 0.8초 대기 — 놓자마자 바로 앞에서 레이저가 다시 나가던 문제. (5) 지뢰를 폭발 반경 안에 붙잡던 문제(지뢰 제외로 해결). (6) 붙잡는 동안 해킹된 적은 놓고 끝 피해에서 제외. (7) 혜성 꼬리가 놓을 때 기체를 가로지르던 문제. (8) 쌍열 포신 추가 탄이 100%로 들어가던 문제(그래비톤·리퍼). 사건 역전은 열린 블랙홀도 다시 시작하고 부활 밀쳐내기 사용(플랜 P1-04 규칙).
- 검증: graviton 36/0(검토 검사 9개 추가), reaper·ship·perk·phantom·oracle·mirror·lumen·swarm 통과.
- 알려진 불안정 테스트: enemy_logic_fixes의 "during the warning it decelerates" 검사가 단독 실행에서도 가끔 실패(이번 변경 전부터, 기체 변경과 무관).

## 2026-12-12 KST — 스펙터 (신규 기체 8종 완료) — Claude Opus 5.5

- 스펙터(`scripts/ships/spectre.gd`, 보석 기체, 해킹): RunState 총의 데이터탄(오리온의 80%), 맞힐 때마다 해킹 표식(적 위 5칸 표시), 5개면 해킹(Hack.apply; 보스급·감염 제외), 카드 없이 동시 2마리. 해킹 카드(장기 점거·다중 접속·출력 탈취 등)는 진입 카드 없이도 효과(`hack_ship`). 특성 백도어: 해킹된 채 죽으면 가까운 적에게 아군탄 3발. 시작 업그레이드 봇넷(동시 +2, 지속 -30%)·과부하(해제 폭발 150% → 250%)·루트 권한(보스 표식 5개 → 3초 공격 봉인 + 받는 피해 +20%, 보스마다 30초에 1번; 해킹된 운석 공격 속도 +40%). 해제 폭발은 주위 90 안의 적에게 50% 튐(궁 중 반경 1.5배). 궁 시스템 장악(5초, 보스 아닌 모든 운석 해킹·새로 온 적도, 해킹 안 된 적이 없으면 서로 공격, 그동안 해킹된 적에게 준 피해는 즉시 100% + 지연·해제 폭발 유지, 끝나면 모두 해제). 특전 바이러스 확산(표식·해킹 운석이 죽으면 가까운 적에 표식 3)·원격 제어(지속 +50%)·좀비 네트워크(해킹된 운석끼리 선, 선 위 적 0.25초마다 40%)·백업 복원(해킹된 운석 하나 희생해 50% 부활, 120초).
- 공용 훅: ShipModule `hack_slots`·`hack_length_factor`·`hack_burst_factor`·`hack_through`·`hack_infighting`·`on_hack_release`; Hack.limit/length/release/allowed가 기체를 반영, `Hack.ally_target`(궁 중 상호 공격), Effects.damage가 `hack_through`일 때 지연과 함께 즉시 피해.
- 해석·선택(사용자 확인 대상): 백도어는 고유 공격 대신 아군탄 3발(플랜 P1-10 '해킹 고유 공격'이 완성되면 그 공격으로 교체), 해제 폭발의 범위(90, 50%)는 사용자가 말한 "해킹 폭발의 범위"를 위해 새로 둔 값, 데이터탄 80%·좀비 네트워크 40%는 Claude 값. 해킹 속성의 카드 뽑기 비중(해킹 5% 고정)은 그대로.
- 검증: `tests/spectre_test.gd` 23/0, hack·hack_debt·hack_tools, ship 189/0, perk·graviton·reaper·phantom·oracle 통과. 숨김 캡처 `validation/ship-spectre.png`, 표식·해킹 그림 `validation/spectre-marks.png`, 선택 화면 14기(`validation/ship-select.png`) 확인.
- 신규 기체 8종 모두 시험용으로 선택 가능. 다음: 스펙터 독립 검토 → 1단계 보강(오라클 반환 3배·루멘 궁 충전 기준·미러 궁 조정 등 플랜 3-2 기본값) → P1-04 공용 규칙 → P1-12 명단 마감 → 플랜 순서.

## 2026-12-12 KST — 1단계 보강(플랜 3-2 기본값) — Claude Opus 5.5

- 미러 거울 결계(#8): 4초 전체 무적 제거 → 닿는 적 탄·레이저만 평소의 2배로 유도 반사하고 피해 없음, 몸통 충돌은 받음. 이를 위해 레이저 처리 3곳(특수 운석 레이저, 보스 레이저 2종)이 ShipModule.on_laser의 반환값(true = 기체가 받아 처리)을 보고 피해를 생략.
- 오라클 탄막 역류 반환 피해 2배 → 3배(#13).
- 루멘 궁 충전: "다른 기체보다 빠르게"를 문자 그대로 — 가장 빠른 다른 기체(오리온 1.30) × 1.3 = 1.69(#1).
- 스웜 집중 사격: 기체+드론뿐 아니라 드론끼리 1초 안 같은 적도 +50%(#5, 여왕벌은 주포가 없어 발동 못 하던 문제).
- 검증: mirror 20/0, lumen 20/0, swarm 25/0, oracle 44/0, ship 189/0, swift_freeze 71/0, ultimates 29/0, boss_foundation·boss_integration·boss_special·flare_laser·laser_afterglow 통과.

## 2026-12-12 KST — 차트 보강·명단 계약 테스트·P1-04 공용 규칙 — Claude Opus 5.5

- 선택 화면 차트(P1-12): ShipModule.preview_dps로 드론(스웜 25→91)·순간이동(팬텀 75→99)·해킹 아군(스펙터 57→87) 반영, 루멘 차트용 무기값을 평균 증폭 광선(1.4→1.76)으로. `tests/ship_roster_test.gd` 339/0(14기 모두 모든 표·훅, 신규 8기 모듈·전용 특전·시작 업그레이드, 대쉬 칸 표).
- P1-04 차원 추격자 경로 고정: `SpecialEnemies.rush_locked`(경고·돌진 단계). 오리온 역행 충격파가 밀지 않음, 넉백 카드가 돌진 방향을 꺾지 않음(돌진 중에는 속도를 다시 계산하지 않아 넉백이 경로를 바꾸던 문제), 봉인이 경고 시간을 자르지 않고 돌진만 봉인 끝까지 미룸(전에는 봉인 직후 1틱 만에 돌진). `tests/cutter_lock_test.gd` 7/0.
- P1-04 부활 규칙: 모든 부활은 밀쳐내기(순간 동결도 밀친 뒤 빙결, 플랜 3-2 #3), 부활 직후 무적은 정확히 1초(피격 무적 카드로 늘지 않음; 일식·유령화·순간 동결 고유 무적은 그 앞에 따로). `tests/revive_rules_test.gd` 23/0(부활 카드·최후의 반격·미러·리퍼·오라클·그래비톤·스웜·스펙터·스위프트).
- 미처리(UI 개편 때): 튜토리얼 속성 슬라이드와 게임 안내 체험 구역의 기체 목록은 원래 6기 그대로(속성 설명용 예시라 동작 문제 없음).
- 검증: swift_freeze 71/0, ultimates 29/0, lethal_rush 8/0, cutter_shared_sync 29/0, card_logic_fixes, perk, ship 189/0, 신규 기체 테스트 전부 통과. enemy_logic_fixes는 기존 간헐 실패 1건(단독 3회 연속 통과).

## 2026-12-12 KST — P2-01 난이도·카드 버그 — Claude Opus 5.5

- 쉬움 차원 추격자 체력: 생성 때 곱한 난이도 배율(0.5)을 최종 보스 뒤 등장 코드가 100,000+성장분으로 덮어써 사라지던 버그 → 배율 유지. difficulty_test가 실제 등장 경로(BossFlow.advance)로 확인(50,000/100,000).
- 등급 상승 대성공: 두 등급 위 후보가 없으면 '실패'가 되던 문제 → 한 등급 위 성공으로. `tests/upgrade_fallback_test.gd`(난수를 미리 읽어 대성공 굴림을 찾아 검사) 4/0.
- 거목·강철 환산 카드 설명: "현재 합계 +X% → +Y%"와 "합계 최대 +100%" 표시.
- 남김: 불가능에서 일반 운석(kind 0/1/2)이 나오는 경로(부화체·보스 운석·해킹 소환·피날레 결정) 대체는 4단계 난이도 사양(DIFFICULTY_BOSS_SPEC)과 함께.

## 2026-12-12 KST — 플레어 특전 (3단계 P3-02) — Claude Opus 5.5

- 플레어 전용 2·3단계 특전(보관 사양 SHIP_PERKS_OLD4_SPEC 기반, `scripts/ships/flare.gd` — 원래 기체라 특전만 모듈에, 화염 자체는 RunState 그대로): 불길 지대(화염이 덮은 40px 칸이 1.5초 불탐, 위의 적은 0.2초마다 화염 피해의 40%/초 + 점화, 최대 400칸), 들불(0.5초마다 불타는 적이 240 안의 적에게 불을 옮김, 옮은 불은 3초간 화염 피해의 35%/초, 최대 3세대, 화염이 막 닿은 적·기억 중인 적 제외), 용의 숨결(원뿔 대신 사거리 2배 줄기, 피해 150%, 노즐 30px에서 길이당 0.1px씩 넓어짐, 전방위 화염이면 8줄기, 태양 폭발 중 2배 굵기, 화면 표시도 줄기 모양), 불사조(치명 피해 → 50% 부활, 적 탄 전부 제거, 모든 적 5초간 초당 공격력 400% 화상, 120초).
- 훅: RunState 화염(사거리·피해 배율·판정·분사 방향·매 틱 알림), world 바닥 층(`draw_ground`)과 줄기 그림(`jet_shapes`).
- 단순화(사양 대비): 빠르게 지나가는 적의 줄기 통과 판정(이전 틱 이동선 검사)은 생략, 바닥 칸은 삼각형 묶음 대신 원 두 개로 그림(최대 400칸, 불꽃 혀는 32칸까지).
- 검증: `tests/flare_perks_test.gd` 23/0, ship·perk·flare_laser·flare_perf·flare_text_1024·ship_roster 통과. 숨김 캡처(불길 지대+들불, 용의 숨결 줄기) 확인.
- 다음: 스플리터 → 타이탄 → 피어서 특전, 그 뒤 오리온 대체(fallback) 제거(P3-06).

## 2026-12-12 KST — 스플리터 특전 (P3-03) — Claude Opus 5.5

- `scripts/ships/splitter.gd`(원래 기체: 특전만 모듈에): 연쇄 번개탄(주포 탄의 첫 명중이 240 안의 가장 가까운 다른 적에게 70% 번개, 명중 효과 포함, 탄마다 1번, 같은 일제사격의 탄은 서로 다른 이웃으로), 과충전(분열이 4번째 대신 3번째마다, 삼중 분열이면 그 공격만 4발씩; 그 공격의 탄은 130%·크기 1.4배·조준점으로 모임), 레일건(탭마다 탄 대신 레일 한 발 = 대체한 탄 수 × 140%, 4배 속도(최대 3000), 모두 관통, 처음 12명만 명중 효과), 비상 방전(50% 부활 + 다음 틱에 반경 450 적 탄 제거, 적 600% + 2초 강한 기절(갱신 자체를 멈춤), 보스는 공격 중단 + 2초 봉인, 차원 추격자는 돌진 포기, 바로 옆 적은 60px 밖으로).
- 훅: ShipModule `volley`(RunState._volley가 탭마다 물음), `burst_every`/`mark_pull`(ShipKits.extra_shots), 탄 `proc_cap`(명중 효과 상한), 적 루프의 `stun_hold`(강한 기절), 탄 모양 "splitter_rail".
- 부활 밀쳐내기는 P1-04 규칙대로 포함(사양은 밀쳐내기 없음).
- 검증: `tests/splitter_perks_test.gd` 22/0, ship·perk·ship_roster·card_logic_fixes·start_upgrades·special_balance_1024 통과. 숨김 캡처(레일·연쇄 번개) 확인.

## 2026-12-12 KST — 스펙터 검토 반영 — Claude Opus 5.5

- 새 맥락 검토(서브에이전트) 결과의 확인된 버그 7건과 낮은 확신 항목 일부를 고쳤다.
- 궁극기 끝 해제 폭발이 1.5배 반경을 못 쓰던 문제: 해제 루프 동안 `_ending` 표시로 135px 적용.
- 자기 해제 폭발로 죽은 해킹 운석도 '해킹된 채 죽음'으로 처리(`hack_died`): 백도어·바이러스 확산이 가장 흔한 죽음에서 빠지던 문제.
- 백업 복원: 지뢰가 아닌 해킹 운석을 먼저 희생하고, 지뢰를 쓰면 터지지 않게 처리(부활 직후 지뢰 폭발 피해 제거). 이미 터지려는 지뢰는 고르지 않음.
- 해킹탄을 바꾸는 카드(고속 침투·연쇄 침투·논리 폭탄)는 해킹 회로 없이 스펙터에게 나오지 않음. 해킹 회로를 얻으면 함께 나옴.
- 루트 권한 공격 속도 +40%: 해킹 운석 각자의 공격 시계(아군 사격, 돌진 휴식, 레이저, 소환 부화, 단발·연사·산탄의 공격)에 적의 시간 기준으로 적용(`Hack.attack_rate` / ShipModule `hack_attack_rate`). 쓰지 않는 `attack` 시계를 깎아 해제 순간 공격하던 누수 제거.
- 해킹이 기체 속성일 때(스펙터) 카드 확률: 해킹 25%, 다른 속성 각 2%, 무속성 나머지(61%). 다른 기체는 그대로(해킹 5%). 사용자 확인 필요 항목으로 보고.
- 루트 권한 봉인에 `seal_length` 설정(봉인 고리가 처음부터 가득).
- 공통 버그: 보스가 예고(telegraph) 중에 봉인되거나 공격이 끊기면 그 패턴이 곧바로 발사되던 문제. 봉인 분기와 `ShipKits._interrupt_attacks`가 보스 패턴을 취소(`BossFlow._cancel_move`). 오리온 시간 붕괴·스플리터 비상 방전·스펙터 루트 권한 공통.
- 궁극기 뒤: 해제된 운석의 공격은 0.8~1.6초 뒤부터(동시 일제 공격 방지), 궁 전에 해킹돼 있던 운석은 남은 해킹 시간을 돌려받음, 궁 마지막 틱에 부화한 운석도 해제, 서로 싸울 때 보물 운석은 목표에서 제외.
- 해제 폭발의 주변 피해가 해킹된 아군에게는 일반 명중처럼 보류됨(궁 끝 해제 때만 즉시, 연쇄 증폭 방지).
- 미처리(보고만): 궁 중 150마리 규모의 n² 목표 탐색 비용(현재 상한 20~30마리에서는 문제없음), 감염 운석 등 기존 해킹 공통 동작.
- 검증: `tests/spectre_test.gd` 43/0(새 검사 14개는 수정 전 코드에서 실패 확인), `tests/splitter_perks_test.gd` 23/0(비상 방전이 예고 중 보스 패턴을 취소), 전체 회귀 126개 중 알려진 2건(perf_boss_pixel 렌더 전용, special_click 헤드리스 전용)과 병렬 부하에서 1회 흔들린 meteor_ai_test(단독 8/0) 외 통과.

## 2026-12-12 KST — 플레어 검토 반영 + 공통 성능 — Claude Opus 5.5

- 새 맥락 검토(서브에이전트) 결과 반영.
- 불길 지대: 400칸 상한에서 화염 아래 칸이 더 켜지지 않던 버그(8줄기+태양 폭발에서 조준 쪽 먼 칸이 끝까지 안 켜짐) → 화염 아래 칸은 항상 갱신, 상한을 넘으면 남은 시간이 가장 적은 '뒤에 남은 칸'부터 꺼짐. 숨김 캡처로 화면 끝까지 켜지는 것 확인.
- 들불: 화염이 닿으면 번진 불(층)과 기억이 끝나고 0세대 불씨가 됨(사양대로, 화염과 겹치는 추가 피해 제거).
- 불사조: 부활 효과(적 탄 제거, 전체 화상)를 hurt() 안이 아니라 다음 틱에 실행(비상 방전과 같은 방식), 중복 revive_burst 제거, 전용 불꽃 고리 그림.
- 성능(플레어): 칸 깔기에서 화염 모양을 한 번만 계산(용의 숨결 줄기는 틱마다 한 번 캐시해 피격 판정·그림이 공유), ignite가 적마다 attack_damage()를 부르지 않음, 들불 한 번의 계산을 출처 세대 미리 계산·id 비교·제곱 거리로, 바닥 그림을 칸마다 원 2개(최대 800 드로우콜) → 삼각형 배치 1개 + 불꽃 혀 선 묶음 1개.
- 공통 성능: `Synergy.count`(카드 계열 단계)가 명중마다 전체 카드 풀을 돌던 것을 보유 카드·풀이 바뀔 때만 다시 세도록 캐시(attack_damage() 약 30µs → 4.5µs), 화상 처리에서 burn_scale을 적마다가 아니라 틱마다 한 번.
- 측정(헤드리스 CPU, 이 PC, 운석 150개): 링+용의 숨결+불길 지대+태양 폭발 프레임 평균 8.9→4.0ms, p95 19.3→7.7ms; 일반 링 평균 4.0→3.0ms; 칸 깔기 3.0→0.6ms; 들불 한 번 6~10→1.7ms. 목표 노트북 실측은 아직.
- 피해 패널 분류: 불길 지대·들불·불사조(화염), 연쇄 번개탄·비상 방전(전기), `wall` 이름(벽 충돌).
- 보고만(미처리): 링+용의 숨결 조합의 피해 배율(기존 '덮은 적 수 × 5%' 규칙이 줄기의 넓은 범위와 곱해짐, 사람 판단 필요), 빠른 적이 틱 사이에 줄기를 통과하는 판정, 바닥 접촉 0.2초 간격 판정, 부활 충전 HUD 칩(모든 부활 특전 공통 미구현).
- 검증: flare_perks 27/0(새 검사: 상한 초과 시 오래된 칸부터 꺼짐, 화염 접촉이 번진 불 종료, 불사조 다음 틱), flare_laser 5/0, flare_perf 7/0, flare_text_1024 11/0. 전체 회귀 126개 중 알려진 2건(perf_boss_pixel, special_click)과 병렬 부하 흔들림 2건(enemy_logic_fixes, theme_render — 단독 63/0) 외 통과.

## 2026-12-12 KST — 중단 지점: GitHub 업로드 — Claude Opus 5.5

- 사용자 요청으로 여기서 멈추고 GitHub에 올림(이후 Claude Duet으로 이어 제작).
- 진행 중이던 일: P3-04 타이탄 특전. `scripts/ships/titan.gd`는 사양(`docs/ai/SHIP_PERKS_OLD4_SPEC_20261212.md` 타이탄 절)대로 작성만 했고 아직 연결 안 됨(modules.gd 미등록, 테스트 없음, 실행 확인 안 함).
- 남은 연결 순서: (1) `scripts/ships/modules.gd` SCRIPTS에 "titan"; (2) `Synergy.SHIP_PERKS["titan"]` 20/30 (사양의 설명 문구); (3) RunState 접촉 처리: 대쉬 들이받기 직후 `ship_module.on_ram(enemy, ram)`, 철벽 요새 충전(+40%)은 0.2초 간격이 지났을 때만(기존 버그: 대쉬 중 매 틱 충전); (4) RunState 탄 루프: `burst` 탄은 victim 분기 맨 앞에서 `ship_module.shot_burst(bullet, victim, 접촉점)` 후 삭제, life_max 분기에서는 `shot_burst(bullet, {}, bullet.pos)` 후 삭제; ShipModule 기본 훅 `on_ram`, `shot_burst` 추가; (5) `scripts/ui/ship_shots.gd`에 'titan_shell' 모양; (6) `Ultimates.activate` 타이탄 분기: 요새가 이미 켜져 있으면 3초로 연장·흡수량 유지·`fortress_half = false`(불굴·비상 요새 중 재시전); (7) `tests/titan_perks_test.gd`(사양의 테스트 목록); (8) 숨김 캡처 확인 후 커밋.
- 사용자 결정 대기: 대쉬 들이받기 적마다 3회 제한(사양 권장이지만 기본 게임 변경) — 지금 코드는 제한 없이 돌격 장갑만 '2배'.
- 그다음: P3-05 피어서 특전 → 스플리터·타이탄·피어서 묶음 검토(서브에이전트) → P3-06(오리온 특전 대체 제거, 14기 특전 중복 검사).
- 로컬에만 있는 브랜치 `claude/pensive-volhard-5b322e`(b9d000c, 다른 세션의 오래된 테스트 2개 수정)는 main에 합쳐지지 않았고 올리지 않았음.

## 2026-12-12 KST — P3-04 타이탄 특전 연결·테스트 (Claude Duet) — Claude Opus 5.5

- 이어서 작업한 곳: Claude Duet 클라우드 세션(리눅스, Godot 4.6.3 헤드리스). 브랜치 `claude/titan-piercer-perks`.
- 연결(지난 항목의 순서 1~6): `modules.gd`에 "titan"; `Synergy.SHIP_PERKS["titan"]`(파편 산탄·돌격 장갑 / 요새 포격·불굴, 사양 문구와 note); RunState 접촉 처리에서 대쉬 들이받기 직후 `ship_module.on_ram`, 철벽 요새 충전은 0.2초 간격이 지났을 때만(대쉬 중 매 틱 40% 충전되던 기존 버그 수정); 탄 루프의 `burst` 탄 분기(접촉 시·life_max 도달 시 `shot_burst` 후 삭제); ShipModule 기본 훅 `on_ram`·`shot_burst`; `ship_shots.gd` 'titan_shell' 모양; `Ultimates.activate` 타이탄 분기는 요새가 이미 켜져 있으면 3초로 연장·흡수량 유지·`fortress_half=false`(불굴·비상 요새 중 재시전, 비상 요새 35% 버스트 버그 수정).
- 대쉬 들이받기 제한(사용자 결정 대기): `RunState.dash_serial`(대쉬마다 +1), `RAM_DASH_HITS = 3`, `RAM_CAP_EVERY_SHIP = false`. 지금은 기본 게임 그대로(제한 없음)이고 돌격 장갑의 추가 피해만 적마다 대쉬당 3회까지. 사용자가 '모든 기체 3회'를 고르면 상수 하나만 true로.
- `titan.gd` 수정: 타입 추론 오류 2곳(`amount`, `splash`를 float로 명시), on_ram의 3회 제한.
- 검증: `tests/titan_perks_test.gd` 60/0(쌍 구성, 파편 산탄 10, 돌격 장갑 13, 요새 포격 14, 불굴 8). 변이 확인: on_hit·on_ram·_throw·volley·shot_burst·save_from_death를 각각 무력화하면 3~9개씩 실패. 전체 회귀 127개(`*_test.gd`): 새 실패 없음. 실패 4개는 수정 전 main(07d60e4)에서도 같음 — event_flow·event_meta_gate·score_store(읽기 전용 파일 고정물: 이 환경은 root라 읽기 전용이 안 막힘), perf_boss_pixel(렌더 전용). lift_reroll_flow는 4개 병렬 부하에서 멈췄고 단독 10/0(벽시계 대기).
- 확인 못 함: 화면 캡처(이 환경에는 Run-Hidden.ps1/숨김 데스크톱이 없음), 학교 노트북 프레임.

## 2026-12-12 KST — P3-05 피어서 특전 + 스플리터·타이탄·피어서 묶음 검토 (Claude Duet) — Claude Opus 5.5

- 브랜치 `claude/titan-piercer-perks`(Claude Duet 클라우드 세션, Godot 4.6.3 헤드리스).
- `scripts/ships/piercer.gd`(원래 기체: 특전만 모듈에, 창 자체는 RunState·ShipKits 그대로), 사양(`SHIP_PERKS_OLD4_SPEC_20261212.md` 피어서 절)대로:
  - 다중 반사: 창의 벽 반사 1회 → 2회(+1, 드론 탄 제외), 반사마다 ×1.5(두 번이면 ×2.25), 반사 섬광. 무한 관통이 반사 ×1.5를 지우던 기존 버그 수정(`launch_damage × bounce_gain`에서 다시 계산). 굴절 분열과 함께면 첫 벽에서 조각 2개, 창은 한 번 더 반사. 탄 수명 6초 + 남은 반사당 2초. 넓은 최종 보스 필드에서도 두 번째 반사.
  - 흡혈 창: 창이 적에 닿을 때마다 체력 +1(초당 6까지, 체력이 가득하면 보호막 +1, 깨진 보호막 잠금 중에는 없음). 파편(src)·드론 탄·해킹 운석·보스 코어(id<0) 제외, 굴절 조각·차원 창 빔·균열 포함. 사양 메모대로 표의 0.5 대신 1(사용자 결정 목록).
  - 차원 창: 주포가 빔(130%), 적을 지날 때마다 ×1.15(최대 ×3, 무한 관통이면 1 + 0.3k, 최대 4.5배), 지나간 자리는 1초 동안 균열(들어온 적에게 한 번), 균열 최대 24개, 처음 12명만 명중 카드. 관통·유도·탄속·탄 크기 카드 제외. 다중 반사면 3구간.
  - 생명 착취: 치명 피해 → 50% 부활, 다음 틱에 반경 450 적 탄 제거, 적마다 최대 체력 25%를 공격력 6~40배 사이로(보스·차원 추격자는 4%, 최대 40배) 흡수, 해킹 운석 제외, 120초.
  - 훅: ShipModule `extra_bounces`·`on_bounce`·`lance_hit`; Synergy fire_beam/_beam_segment/_add_beam/_afterglow/bounce_step/refract_pieces; 탄 모양(벽을 칠수록 보라→분홍→흰분홍, 흡혈 창은 붉은 심), 균열 그림(모양은 구간마다 한 번 계산해 저장), 효과음 매핑, 피해 패널(흡수·생명 착취).
- 묶음 검토(새 맥락 서브에이전트, 사양·코드 대조) 반영:
  - 비상 방전: 대쉬 중 기절한 운석이 기절 동안 옛 돌진선으로 기체를 다시 때리던 버그(부활 직후 사망까지 가능) → 기절 중 접촉선을 현재 위치로. 부활 밀쳐내기는 유지(사용자 규칙 P1-04 '모든 부활은 밀쳐냄'; 사양의 '밀쳐내기 없음'과 다름 — 결정 목록). 밀친 힘은 기절 중 미끄러짐으로만 쓰고 빠르게 멈춤(기절 끝에 발사되지 않음, 다음 항목 참고).
  - 연쇄 번개탄: 번개가 옮겨 간 적을 탄의 명중 기록에 넣고 관통 1을 돌려줌(관통 탄이 같은 적을 두 번 때리던 문제).
  - 과충전: 분열 효과음이 3번째마다, 그 공격의 탄은 코 앞 6px 간격 다발(두 포구에서 겹쳐 2발처럼 보이던 문제), 전용 모양 `splitter_charged`, 포구 섬광.
  - 레일건: 12명 이후 일반 피해에도 빙결 규칙(Freeze.on_hit/after_hit).
  - 성능: 균열 그림 캐시, _afterglow는 상자 검사를 사전 조회보다 먼저, 피어서 창 색 표 상수.
  - 검토에서 '의도된 것'으로 확인: 대쉬 들이받기 3회 제한(사용자 결정 대기), 해킹 적에게 요새 포격 직격은 지연 피해로 처리.
- 검증: `tests/piercer_perks_test.gd` 60/0(쌍, 다중 반사 13, 흡혈 창 13, 차원 창 12, 생명 착취 13). 변이 확인: extra_bounces·shaped·lance_hit·growth·limit_rifts·save_from_death·_drain을 각각 무력화하면 2~10개씩 실패. `tests/splitter_perks_test.gd` 31/0(새 검사 9개: 번개 기록, 해킹·불가시 제외, 효과음 주기, 다발 간격, 밀쳐내기, 대쉬 기절, 차원 추격자 이탈) — 수정 4건을 각각 되돌리면 1~2개씩 실패. 전체 회귀 129개: 새 실패 없음. 실패는 기존 환경 4개(event_flow·event_meta_gate·score_store: root라 읽기 전용 고정물이 안 막힘, perf_boss_pixel: 렌더 전용)와 무작위로 흔들리는 enemy_logic_fixes(수정 전 main에서도 같은 검사가 가끔 실패).
- 확인 못 함: 화면 캡처, 학교 노트북 프레임(헤드리스 CPU: 운석 40개 + 차원 창·다중 반사·연사 카드 1.4ms/프레임).
- 미구현(사양 공통 항목, 모든 부활 특전 공통): 공용 Revive 도우미, HUD 부활 충전 칩, 특전 아이콘 16개, MOBILE_PLAN 표 행.
- 사용자 결정 목록(코드는 현재 값 유지): 대쉬 들이받기 3회 제한을 모든 기체에(지금은 돌격 장갑만), 흡혈 창 1(표는 0.5), 스펙터 카드 확률 해킹 25%, 링+용의 숨결 배율, 연쇄 번개탄 이름, 레일이 파편·장갑에 막히는지, 파편 산탄 조준, 신경 마비·번개 폭풍도 강한 기절로 할지.

## 2026-12-12 KST — P3-06 특전 마감 (Claude Duet) — Claude Opus 5.5

- 브랜치 `claude/titan-piercer-perks`(Claude Duet 클라우드 세션, Godot 4.6.3 헤드리스).
- 오리온 대체 제거: `Synergy.PERK_PAIRS` 삭제. `SHARED_PERKS`(섬광 대쉬·궁극 가속, 1티어 공용) + `SHIP_PERKS`(14기 모두 20·30티어, 팬텀만 10티어 자기 것) + `DEFAULT_PERK_SHIP = "orion"`. `pairs_for(ship)`은 빈 id만 오리온으로 읽고, 표에 없는 기체는 push_error 후 빈 사전(다른 기체가 오리온 특전을 받지 않음). `all_perks()`는 공용 + 14기 세트.
- 도감: 팬텀의 첫 특전(사거리)이 '모든 기체에 같습니다'로 나오던 문제 → 공용 여부를 `SHARED_PERKS`로 판정.
- 레이저+잔광 설명에 '0.5초 잔광' 추가(실제 LASER_LINGER와 맞춤). 최후의 반격 주석: 판당 1회(재충전 상수는 3-2 #2 결정 전까지 보존).
- 검토(새 맥락 서브에이전트) 반영:
  - 비상 방전 기절 중 미끄러짐: 운석의 원래 속도까지 미끄러져 보물 운석 경로가 사라지고 돌진하던 운석이 기체 쪽으로 미끄러지던 문제 → 부활 직전 속도를 적어 두고 '밀쳐내기로 더해진 속도만' 미끄러지게(`stun_slide`, 빠르게 감속 `STUN_SLIDE_BRAKE` 6). 기절이 끝나면 원래 속도로 돌아감. 미끄러짐 경계는 `play_rect()`(상단 HUD 띠 제외)와 반지름 0.6, 벽에 닿은 축은 0으로, 들어온 운석만.
  - 테스트 공백(타이탄 무적 대기 중 검사 없음, 스웜·스펙터 조건 미충족으로 빈 검사, 연출은 3종만, 체력은 ≥로만, 재충전 시간 미고정) → `revive_rules_test` 전면 재작성.
- 검증: 새 `tests/perk_sets_test.gd` 680/0(공용 쌍, 14기 × 10/20/30티어 2개씩, 1티어 공용(팬텀 예외), 2·3티어 id 기체 간 중복 없음, 오리온 전용 id는 오리온만, 3티어 = 무기 변형 1 + 부활형 1, 빈 id = 오리온, 기체마다 특전 선택·획득·결과 보고·피해 기록이 자기 세트를 읽음). `revive_rules_test` 135/0(부활형 14종 표: 체력 비율·지연·밀쳐내기·연출·1초 무적·재충전/판당 1회, 부활 카드, 순간 동결 빙결) — 변이(그래비톤 _revived 제거, 일식 30%, 불굴 재충전 10초)를 각각 잡음. `splitter_perks_test` 34/0(멀리 있던 운석 속도 유지, 돌진 운석이 기체로 미끄러지지 않음). `codex_book_test` 37/0(팬텀 도감), `card_pair_ship_perk_audit_test` 기체마다 자기 세트로 0 실패, ship_roster 339/0. 전체 회귀: 새 실패 없음(기존 환경 4개 + special_click 2는 main과 같음, ui_input_gate는 4개 병렬 부하에서 특수 상자 시점이 밀려 멈췄고 단독 2회 117/0).
- 남은 것(사용자 판단·그림 작업): 특전 아이콘은 59개 중 10개만 파일이 있음(오리온·스위프트·공용) — 나머지 49개는 선택 화면에서 아이콘 없이 글만. 그래비톤 사건 역전은 부활 직후 블랙홀이 반경 450 운석을 다시 끌어와 밀쳐내기를 지움(설계 질문). 도감은 지금 기체의 세트만 보여 줌.
- 확인 못 함: 화면 캡처, 학교 노트북 프레임.

## 2026-12-12 KST — P2-02 최종 보스 구역 절단 실체화 (Claude Duet) — Claude Opus 5.5

- 브랜치 `claude/titan-piercer-perks`.
- 패턴 #23 구역 절단: 그림(World가 칼날 머리에 가짜 kind 26을 그리던 것) 대신 컷마다 실제로 축소된 차원 추격자(kind 26) 개체(`mini_cutter = "slash"`).
  - 차선 경고가 보이기 시작할 때(slash.start) 차선이 들어오는 화면 가장자리 안쪽(몸 반지름 절반)에 나타나 차선 방향을 보고 멈춰 있다가, 원래 컷 시각·속도 그대로 그 차선만 따라 돌진하고 반대편 밖으로 나가면 사라짐. 패턴 시간·속도·피해(damage ×1.2)·컷 수는 그대로.
  - 판정 = 보이는 몸: 이번 틱에 지나간 구간(이전 위치→현재 위치)과 함선 판정원이 몸 반지름(그려진 크기 ÷ 1.18 = 칼날 반지름 × 0.85, 예전 판정과 같은 크기) + 함선 반지름 안이면 컷마다 1회 일반 피해(보호막이 있으면 보호막이 받음, 즉사 아님). 지나간 자리(흉터)는 더 이상 피해 없음.
  - 차선 경고 띠 폭을 몸 폭으로(예전에는 흉터 폭 115라 몸(지름 약 220)이 띠 밖까지 닿았음).
  - 제거: 컷이 끝나면, 보스가 없어지면(BossFlow가 mini_cutter 전부 제거), 패턴이 끊기거나 boss_slashes가 비면(SpecialEnemies.step이 매 틱 `BossMoves.keeps_cut` 확인).
- 재사용 규칙: `BossSpecial.make_cutter`(체력 1, 조준·피해 불가, 탄은 막음, 보스 소환, 밀리지 않음)를 반체력 미니 절단자와 함께 씀.
- 버그 수정(발견): 반체력 미니 절단자가 `spawn_enemy`의 kind 26 준비(prepare_rush)로 화면 밖 먼 곳(예: x −950)에 놓여, 조준 0.85초 동안 안 보이고 돌진 첫 틱에 '밖'으로 판정돼 바로 사라졌음(작은 절단자 2개도 같음). 이제 부른 자리(보스 아래)에 나타나 화면 안에서 돌진.
- 검증: `boss_moves_test` 182/0(새 검사 13개: 컷마다 실제 개체 1개, 체력 1·조준 불가·보스 소환·판정 반지름, 화면 안에서 등장, 경고 중 정지·차선 방향, 차선 위로만 이동·화면 가로지름, 패턴 끝 제거, 몸 안쪽 4px 1회 피해·보호막 먼저, 바깥 4px 무피해, 대기 중 탄 막고 피해 없음, slashes 비우면 제거, 보스 사라지면 제거, 미니 절단자 등장 위치·화면 안 돌진·작은 절단자 화면 안). 변이 확인: 미니 위치 복원 제거·판정을 칼날 반지름으로·keeps_cut 제거 → 6개 실패. feedback_1023 19/0. 전체 회귀: 새 실패 없음.
- 확인 못 함: 숨김 캡처(이 환경에는 렌더링 없음), 보스 중 프레임.

## 2026-12-12 KST — P2-03 스위프트 마감 확인 (Claude Duet) — Claude Opus 5.5

- 브랜치 `claude/titan-piercer-perks`. 코드 변경 최소.
- 우클릭 충돌: 새 `tests/swift_right_click_test.gd`(25개, 실제 입력을 viewport로 보냄). 스위프트+빙결 반사탄으로 확인: 전투 중 필드 우클릭 = 패링(이동 안 함), 레벨업 연출 중(카드 배분 전, 전투 진행) 우클릭 = 패링이고 대기 중인 카드는 그대로, 카드가 뜬 뒤 카드 위 우클릭 = 등급 상승 / 교체 / 스페셜 다음 단계 미리보기(패링 안 열림), 카드 밖 우클릭 = 아무것도 안 함(전투가 멈춰 있으므로 패링도 없음).
  - 발견·수정: 카드가 막 뜬 순간(0.3초, CARD_GATE_DELAY)이나 카드가 뜰 때부터 버튼을 누르고 있던 경우에도 카드 위 우클릭이 바로 등급 상승·교체를 했음. 전투 중 패링을 연타하던 우클릭이 카드를 올리거나 깨뜨리거나 바꿀 수 있었음. 이제 왼쪽 클릭 선택과 같은 문(`card_gate_open()`)을 우클릭 카드 동작에도 적용(`run.gd _card_gui_input`). 모든 기체에 해당하지만 0.3초 뒤에는 예전과 같음. 변이 확인: 문 제거 → 3개 실패.
- 저사양 냉기 코팅: 품질 3(가벼운 몸체)에서는 결정체를 그리지 않아 코팅 모양을 읽을 그림이 없어서, 코팅이 몸체(7각 돌, 반지름×1.18)보다 작은 11각 덩어리(반지름×0.76~1.0)로 안쪽에 그려졌음. 이제 코팅(그리고 같은 모양을 쓰는 맞은 순간 흰 번쩍임·조준 윤곽선)이 가벼운 몸체의 테두리 그대로(`World._lite_rim`, `_lite_drawn`). 보스·보스가 부른 운석·회복 결정은 예전처럼 자기 그림을 따름. 새 `tests/lite_coat_test.gd`(34개, 헤드리스에서 World._draw가 실제로 돎): 일반 3종과 특수 7종 코팅이 테두리와 같은 꼭짓점·거리, 보스가 부른 운석은 아님, 품질 0은 결정체 그림. 변이 확인: 테두리 사용 제거 → 17개 실패. 코팅 색·두께는 그대로(저사양에서 여전히 옅게 보이면 다음에 조정, 화면 확인 필요).
- 파쇄 '150% 1회 피해' 해석과 패링 수치(300%/600%/보스 절반/12발/2초)는 바꾸지 않음: 사용자 체감 확인 대상(3-2 #23).
- 전체 회귀: 새 실패 없음(기존 event_flow 2, event_meta_gate 2, score_store 3, perf_boss_pixel, special_click 2만).
- 확인 못 함: 저사양 화면에서 코팅이 실제로 잘 보이는지(숨김 캡처 없음).

## 2026-12-12 KST — P1-10 해킹 고유 공격 7종 (Claude Duet) — Claude Opus 5.5

- 브랜치 `claude/titan-piercer-perks`. `scripts/combat/hack.gd` 중심.
- 남은 7종이 보라 일반탄 대신 자기 공격으로 해킹 안 된 적을 공격(함선은 절대 안 맞음, 적대탄 없음). 한 번 공격의 값은 현행 규칙 그대로 `ally_hit(공격 간격)`(함선 공격력 × 0.6 × (1+해킹 출력) × 초), 시계는 `attack_rate`(루트 권한)로 빨라짐.
  - 블랙홀(15): 반경 200(성장 비율 반영) 안의 적을 끌어당김(가운데로 갈수록 빠름, 120~300px/s; 보스·보물·절단자 제외), 1초마다 끌린 적 전체에 일제 피해 `ally_hit(1.0)`. 해킹 중에는 함선을 끌지 않고 경험치도 먹지 않음(`step_support`).
  - 프리즘(17): 4초마다 보라 육각 고리 2겹(아군 고리, `emit_prism`의 ally 경로) — 지나가는 적을 자름(한 번 시전 = 한 일제), 함선 탄은 통과(`intercept_prism`이 아군 고리 무시), 함선은 안 맞음.
  - 성운 포격(18): 3.4초마다 반경 190 맥동 + 12발 고리탄, 모두 한 일제.
  - 차원 이동(19): 3초마다 가장 가까운 적 150px 옆으로 순간이동 후 그 적을 향한 10발 고리탄(한 일제). 적대 버전의 밀쳐내기는 뺌(제 표적을 고리 밖으로 날려 버려서).
  - 저격(22): 0.805초 조준(마지막 0.1초 고정) 후 빠른 탄 1발 `ally_hit(2.52)`. 아군탄 판정을 이동 구간 판정으로 바꿈(프레임당 ~70px 이동해도 안 빠짐).
  - 방패(23): 2초마다 가장 가까운 적에게 판 1장 `ally_hit(2.0)`. 해킹된 방패는 해킹된 운석만, 해킹 안 된 방패는 해킹된 운석을 보호하지 않음.
  - 충격파(25): 4초마다 보라 충격파(반경 275), 지나가는 적마다 1회, 함선 무피해(`step_waves` ally 경로, World가 보라색으로 그림).
- 다중 대상 규칙(Claude 값, `AREA_EXTRA` 0.25): 한 번의 공격이 여러 적에 닿으면 첫 적이 몫 전부, 다음 적부터 25%씩, 적마다 1회(`volley`/`volley_hit`/`strike`). 기존 레이저·돌진·지뢰도 같은 규칙으로(가까운 순). 일반 아군탄은 그대로 1발 1적.
- 거리 유지: 범위형은 공격이 닿는 거리까지 다가감(`keep_range`: 블랙홀 110, 프리즘 90, 성운 포격 110, 충격파 160, 저격 380, 나머지 220).
- 스펙터 백도어(P1-11 재사용): 해킹된 채 죽은 운석이 자기 공격을 즉시 1번(`Hack.final_attack`; 프리즘·블랙홀은 주인이 사라지면 고리·인력이 남을 수 없어 사거리 안 적에게 한 일제로). 자기 공격이 없는 종류는 예전 일반탄 3발.
- 검증: `hack_tools_test` 54/0(새 검사 45개: 7종 각각 적 피해·함선 무피해·일반탄 없음·적대탄 없음, 블랙홀이 적을 끌고 함선·경험치는 그대로, 프리즘 고리를 함선 탄이 통과, 충격파 1고리 1회, 방패 편 가르기, 일제 100/25/25/0, 성운 포격 3마리 = 1.5몫, 레이저 3마리 = 1.5몫·가까운 적이 가장 큼, 백도어가 자기 공격). 변이 확인: AREA_EXTRA 1.0 → 3개, 7종을 TOOL_KINDS에서 뺌 → 9개, 블랙홀 해킹 분기 제거 → 2개, 방패 편 가르기 제거 → 2개 실패. spectre 43/0, hack 25/0, hack_debt 5/0. 전체 회귀: 새 실패 없음(기존 event_flow 2, event_meta_gate 2, score_store 3, perf_boss_pixel, special_click 2; theme_render는 4개 병렬 부하에서 1회 실패, 단독 63/0).
- 확인 못 함: 숨김 캡처(`tests/hack_capture.gd`는 렌더링이 필요한데 이 환경에는 없음), 보라 충격파·보라 프리즘 고리가 실제로 잘 구분되는지, 해킹 운석 여러 마리일 때 프레임.


## 2026-12-12 KST — P4-01 어려움·불가능 운석 특성 (Claude Duet) — Claude Opus 5.5

- 브랜치 `claude/titan-piercer-perks`. 표는 `scripts/core/difficulty.gd` `KIND_TRAITS`(어려움·불가능) / `KIND_TRAITS_BASE`(쉬움·보통 = 예전 그대로), 읽기는 `Difficulty.kind_value(s, key)`. 값은 모두 Claude 값(2026-12-12), 불가능은 어려움 이상.
- 종류별 특성(보통 → 어려움 → 불가능):
  - 돌진(4): 연달아 돌진 1 → 2 → 3번(사이 0.3초 경고). 연속 돌진(5): 돌진 사이 정지·경고 0.45 → 0.38 → 0.34초.
  - 단발(6): 탄속 ×1.25 / ×1.4. 연사(7): 3발마다 / 2발마다 함선 진행 방향 조준(감염은 원래대로 3발마다). 산탄(8): 5 → 7 → 9발(같은 0.16rad 간격, 계획의 +2).
  - 레이저(9): 지속 0.9 → 1.13 → 1.26초, 굵기 ×1.2 / ×1.35(판정과 그림 같이; `laser_width_mult`, `laser_full`). 증폭(10): 충전 3 → 2.4 → 1.95초.
  - 블랙홀(15): 함선 흡인 ×1.3 / ×1.5(감쇠가 커서 여전히 빠져나갈 수 있음). 지뢰(16): 폭발 반경 80 → 100 → 112(감염 150 → 187.5 → 210).
  - 프리즘(17): 쌓는 고리 상한 3 → 4 → 5(감염 5 그대로). 성운 포격(18): 고리탄 24 → 32 → 36(고른 간격). 차원 이동(19): 10 → 14 → 16발.
  - 혜성(20): 선회 ×1.3 / ×1.5. 소환(21): 품은 소형 5 → 6 → 7(`hatch_total`; 그림·집중도 같은 수). 저격(22): 탄속 ×1.25 / ×1.4.
  - 방패(23): 판 3 → 4 → 5장. 판이 겹치지 않게 한 판의 호를 `shield_arc` = min(100°, 360°/판 수 × 0.85)로 좁힘(4장 76.5°, 5장 61.2°: 깰 판이 늘고 가림 비율은 비슷). 감염 9장은 그대로.
  - 충격파(25): 0.7초 간격으로 1 / 2번 더(감염의 연속 파동과 같은 방식, 보통 반경). 차원 추격자(26): 돌진 사이 쉬는 시간 2 → 1.6 → 1.3초.
  - 감염 개체는 자기 수(판 9장, 부화 10발, 프리즘 5겹, 산탄 18줄, 성운 11발, 차원 이동 12발, 충격파 3번)를 그대로 두고 배율(속도·시간·반경)만 같이 받음.
- 3-2 #43: 어려움 돌진이 이동 속도(×1.15)와 겹쳐 ×1.44로 달리던 것을 `dash_speed_mult = dash_speed / speed`로 고침 → 돌진 속도는 정확히 ×1.25(불가능 ×1.35), 길이 ×1.3(×1.4). `difficulty_test`의 길이 검사도 새 식에 맞춤.
- 검증: 새 `tests/difficulty_traits_test.gd` 93/0(모든 특수 종류에 특성이 있음, 표의 순서, 종류마다 실제 코드로: 돌진 속도·길이·연속 수, 산탄 5/7/9, 단발·저격 탄속, 연사 3번째 조준, 성운 32/36 고른 고리, 차원 이동 14/16, 레이저 시간·가장자리 판정, 증폭, 블랙홀 흡인, 지뢰 반경, 프리즘 고리 4/5, 혜성 선회, 소환 6번째 투하, 방패 판 수·안 겹침·막힘, 감염 방패 9장, 충격파 1/2/3, 추격자 휴식), `difficulty_test` 15/0. 변이 확인: 돌진 수정 되돌림 → 4 실패, 방패 간격 되돌림 → 1 실패.
- 확인 못 함: 실제 체감(3-3 사람 판단), 숨김 캡처(렌더링 없음), 방패 5장·성운 36발일 때 저사양 프레임.

## 2026-12-12 KST — P4-02 불가능 운석 AI 전술 (Claude Duet) — Claude Opus 5.5

- 브랜치 `claude/titan-piercer-perks`. `scripts/combat/meteor_ai.gd`(포위·회피), `scripts/combat/special_enemies.gd`(협공). 불가능(`ai` > 1)에서만 켜짐(`MeteorAI.tactics_on`), 값은 Claude 값.
  - 포위: 일반 추격형(chase) 운석이 함선에서 230px보다 멀면 함선 둘레 8구역 중 자기 구역과 양옆 중 가장 빈 곳으로 돌아 들어감(함선이 향하는 구역은 1.5만큼 더 비어 있다고 봄, 옆 구역으로 옮기는 비용 0.35). 230px 안에서는 곧장 추격.
  - 탄 회피: 0.6초 안에 맞을 함선 탄(260px 안)이 있으면 탄의 진로에서 비켜나는 방향에 가중치 2.0(맞기 직전일수록 큼). 판단 주기(불가능 약 0.25초)에 한 번씩.
  - 협공: 돌진(4)이 첫 경고를 시작하면 함선 반대편(100° 이상 벌어진 곳)에서 1.2초 안에 돌진할 준비가 된 돌진 1마리가 같이 경고를 시작해 양쪽에서 동시에 들어옴.
  - 해킹된 운석은 전술을 쓰지 않음. 감염 운석의 '세게 추격'은 그대로.
- 검증: 새 `tests/meteor_ai_tactics_test.gd` 21/0(불가능에서만 켜짐, 붐비는 쪽에서 빈 쪽으로 돌아감, 혼자면 제 방향, 함선 진행 방향 차단, 230px 안 추격, 탄 회피 4가지 경우, steer를 통해 불가능 60번 중 약 46번 비켜남·어려움 16번, 반대편 돌진만 협공·같은 편·준비 안 된 돌진 제외, 어려움 협공 없음, 봇 생존). 변이: 협공 호출 제거 → 1 실패, 회피 제거 → 1 실패. 기존 `meteor_ai_test` 8/0.
  - 봇 판(150 체력, 3판 평균, 처음 카드 선택, 가까운 적·탄에서 멀어지며 계속 사격): 어려움 약 49~91초, 불가능 약 23~31초 → 불가능이 더 짧음(계획의 검사). 불가능에서 전술을 끈 판과의 차이는 이 봇·표본으로는 잡음 범위라 측정되지 않음(정직하게 기록).
- 전체 회귀: 새 실패 없음(기존 event_flow 2, event_meta_gate 2, score_store 3, perf_boss_pixel, special_click 2만; 새 테스트의 회피 횟수가 무작위라 한 번 흔들려서 AI 난수를 고정하고 기준을 기대값 46/16에 맞춤).
- 확인 못 함: 실제 손맛(사람 판단), 운석이 많을 때 회피 계산 비용(판단마다 함선 탄 전체를 훑음; 60 FPS 예산은 실기기 확인 필요).

## 2026-12-12 KST — 해킹된 적 전 종류 자기 공격 점검 (은찬 님 요청, Claude Duet) — Claude Opus 5.5

- 요청(2026-12-12): "해킹된 적 모두가 자신의 공격을 쓰는지 확인 … 소중대 운석은 몸통 박치기, 부화는 감염된 부화체가 적 공격, 프리즘은 적만 공격, 적 탄환에 프리즘 부숴지는 거, 레이저나 탄환 다". 해킹 가능한 19종을 코드로 하나씩 확인하고 고침. (감염 운석은 2026-10-30 규칙대로 해킹 불가 그대로.)
- 고친 것(`scripts/combat/hack.gd`, `special_enemies.gd`, `card_effects.gd`, `run_state.gd`):
  - 소형(1)·중형(0)·대형(2): 보라색 기본탄 대신 몸통 박치기(`Hack._ally_ram`). 가장 가까운 해킹 안 된 적에게 자기 속도 ×2.4(최소 110의 ×2.4)로 달려가 부딪히면 한 번 맞히고(값은 해킹 규칙대로 박치기 사이 시간의 몫: 소형 1.0초·중형 1.4초·대형 2.0초, `RAM_PERIOD`, Claude 값), 적을 조금 밀고(140 × 질량비 0.5~1.5) 튕겨 나왔다가 다시 옴. 탄은 안 쏨.
  - 연속 돌진(5): 2.6초마다 짧은 돌진 한 번이라 400px 떨어진 적에 닿지 못하던 것을 자기 연쇄처럼 0.2초 쉬고 0.45초 조준하고 다시 돌진하도록(`ALLY_CHAIN_REST`, Claude 값). 해킹 돌진의 밀치기는 닿은 적만(반경 +4): 넓게 밀면 짧은 돌진 앞의 적이 맞기 전에 밀려 나갔음.
  - 프리즘(17): 해킹되면 그 전에 쏜 적대 고리가 바로 사라짐(전에는 함선을 계속 때렸음). 보라 고리는 적의 탄환에 맞으면 그 변이 부서지고 탄이 멈춤, 적 레이저·충격파 고리는 지나가는 변을 모두 부숨(`shot_breaks_ally_prism`, `beam_breaks_ally_prism`, `ring_breaks_ally_prism`). 해킹 프리즘이 없으면 계산 없음.
  - 방패(23): 해킹된 방패의 판이 함선에 닿으면 함선이 맞던 것 수정(몸체처럼 안 맞음).
- 이미 맞게 되어 있던 것(테스트로 확인): 돌진·혜성 돌진, 단발·연사·산탄 자기 탄 모양(산탄은 한 번에 여러 발, 연사는 단발보다 자주), 레이저, 증폭(함선 강화), 블랙홀, 지뢰, 성운 포격, 차원 이동, 소환(새끼가 모두 해킹 상태로 나와 적에게 박치기), 저격, 방패 판 던지기, 충격파.
- 검증: 새 `tests/hack_every_kind_test.gd` 146/0(19종 전부: 적에게 피해·함선 무피해·적대탄 없음·기본탄 없음, 박치기 횟수·한 번 몫·밀림·크기 순서, 해킹된 동료는 안 박음, 소환 새끼 해킹 여부, 프리즘 4가지, 탄 모양 3가지, 방패 판). `hack_test`의 "해킹 비사격형은 기본탄" 검사를 "박치기라 기본탄 없음"으로 바꿈. 변이: 프리즘 적대 고리 제거·탄 차단·방패 판 수정을 각각 되돌림 → 4 실패. hack_test 25/0, hack_tools_test 54/0, hack_debt 5/0, spectre 43/0, shockwave 31/0, laser_afterglow 5/0, hatching_enemy 22/0.
- 전체 회귀: 새 실패 없음(기존 event_flow 2, event_meta_gate 2, score_store 3, perf_boss_pixel만; theme_render는 혼자 돌리면 통과). `enemy_logic_fixes`의 시공 도약 감속 검사가 운석 조종(MeteorAI)의 무작위 때문에 세 번에 한 번꼴로 실패하던 것(이번 변경 전 3b56c89에서도 같음을 확인)을 그 검사 동안만 조종을 끄도록 고침 → 4번 연속 89/0.
- 확인 못 함: 박치기·연속 돌진 연쇄의 손맛과 화면(렌더링 없음), 값(박치기 주기·밀기)은 Claude 값.

## 2026-12-12 KST — P5-01 처치 점수 (Claude Duet) — Claude Opus 5.5

- 브랜치 `claude/titan-piercer-perks`. 새 `scripts/core/score_rules.gd`, `run_state.gd`(`spawn_enemy`가 체력 비율을 적어 두고 `_record_defeat`가 새 규칙으로 계산).
- 규칙 `[SCORE-KILL-STRENGTH, SCORE-KILL-INFECTED, SCORE-COMBO]`: 처치 점수 = 기본 점수(카탈로그) × 강도 × 감염 배율 × 콤보 배율(그대로). 점수 배율 스페셜은 예전처럼 `add_score`에서 곱함. 모두 Claude 값.
  - 강도 = √(체력 비율 × 공격 비율), 0.5~40으로 자름. 체력 비율 = 처음 나올 때 체력 ÷ 카탈로그 체력(크기 0.8~1.2, 시간 성장 ×1→×2, 난이도 enemy_hp 1/1.3/1.6·boss_hp·cutter_hp·감염 infected_hp) × 증폭 강화를 받았으면 1.3. 공격 비율 = 죽을 때의 공격 시간 성장(×1→×1.35, 최종 보스 뒤 초당 +3%) × 난이도 공격 배율(1/1.3/1.5). 감염의 자체 ×10 체력·×2 공격은 강도에서 빼고 감염 배율 ×3으로 따로 줌(경험치 ×2보다 높게).
  - 대략: 보통 0:00 ×1, 3:30 ×1.64, 어려움 3:30 ×2.13, 불가능 ×2.55, 보통 최종 보스 1분 뒤 ×4.6, 5분 뒤 ×16.
  - `ScoreRules.enabled = false`면 예전 규칙(기본 × 콤보) — 비교 측정용.
- 검증: 새 `tests/score_rules_test.gd` 26/0(체력·공격 비율, 시간 성장 ×1.643, 난이도별 비율, 최종 보스 뒤 성장, 죽을 때 공격 성장, 보스·추격자, 증폭, 감염 ×3·같은 강도, 어려움 감염 infected_hp, 콤보 값 그대로, 예전 규칙, 실제 처치 한 번의 점수).
- 100만 점(어려움에서 불가능 해금, 사용자 값, 안 바꿈) 측정: `tests/score_scale_probe.gd`(sim.gd 봇, 무적, 15분, 처치는 사람보다 훨씬 적음 — 15분에 600~1000마리).
  - 어려움 오리온 시드 1: 예전 규칙 15분 27.6만 점 → 새 규칙 109만 점(14분 99.7만). 시드 2: 새 규칙 11분에 125.5만. 타이탄 시드 3(최종 보스 못 잡음): 15.4만. 보통 오리온 시드 2: 12분 105만, 15분 249만.
  - 무적 아닌 봇은 어려움에서 80~90초에 죽음(약 2만 점).
  - 판단: 예전 규칙에서는 100만 점이 무적 봇 15분의 3.6배라 사실상 닿지 않는 값이었고, 새 규칙에서는 "어려움에서 최종 보스를 잡고 몇 분 더 버티기"쯤의 목표가 됨 → 의미 있는 기준으로 남음. 사람은 봇보다 처치가 많아 더 일찍 닿을 수 있음(실제 판 기록으로 다시 보기, P7-02).
- 확인 못 함: 사람 판의 실제 점수(봇이 약함), 순위표의 예전 점수와 새 점수가 섞이는 문제(행사 순위는 새 판끼리 비교되도록 행사 단위로 나뉘어 있는지 확인 필요 — 이번에 손대지 않음).

## 2026-12-12 KST — P5-03 강화 연출 (Claude Duet) — Claude Opus 5.5

- 브랜치 `claude/titan-piercer-perks`. `scripts/ui/card_view.gd`, `scripts/core/run.gd`, `scripts/core/run_state.gd`, `assets/audio/sfx/director.gd`.
- `[CARD-ENH-FX]` 등급 상승(강화) 연출, Claude 값:
  - 충전 시간이 강화 전 카드 등급에 따라 길어짐: 일반 0.8초(예전 그대로) · 희귀 0.9 · 레어 1.05 · 에픽 1.25 · 전설 1.5 · 신화 1.8초(`CardView.LIFT_CHARGE_BY_TIER`). 강화마다 자기 충전 시간을 `upgrade_fx.charge`로 들고 다니고, 카드 잠금(`_cards_busy`)·그림이 모두 이 값을 씀.
  - 게이지: 성공·대성공은 꾸준히 끝까지 참. 실패·파괴는 처음엔 성공보다 빨리 오르다가 93%에서 멈칫(충전의 78% 지점) → 매달린 뒤 18%까지 떨어지며 선이 빨갛게 변함 → 빨강/검정 번쩍임(`CardView.lift_gauge`).
  - 결과 소리가 클릭하자마자 나서 결과를 미리 알려 주던 것을 번쩍임 순간으로 미룸(`RunState.upgrade_sound_deferred`, 실행 화면만; `run._sound_lift`). 모든 카드가 부서져 새로 뽑히면 곧바로, 충전 도중 새 제안으로 바뀌면 그때 한 번.
  - 대성공(`card_upgrade_jackpot`)은 소리 연결이 없어 조용했음 → 성공과 같은 `divine` 소리로 연결.
- 검증: 새 `tests/lift_fx_test.gd` 33/0(등급별 시간표, 성공 게이지 단조 증가·끝까지, 실패·파괴 게이지가 끝에 닿지 않음·93% 근처 정점·늦은 정점·떨어짐·처음엔 더 빠름·매달림, 실제 실행 화면에서 한 번 강화: 등급에 맞는 충전 시간, 충전 중 소리 없음, 충전이 끝날 때 결과 소리 한 번, 충전+번쩍임+지움 뒤 카드 풀림). `lift_reroll_flow_test`의 고정 1.7초 대기를 그 강화의 길이에 맞춤(10/0). special_core 23/0, upgrade_fallback 4/0.
- 확인 못 함: 숨김 캡처 연속 프레임(이 환경은 렌더링 없음 — 사람 눈 확인 필요), 소리 타이밍의 체감.


## 2026-12-12 KST — P5-03 보충: 강화 연출 캡처 확인 (Claude Duet) — Claude Opus 5.5

- 이 환경에서 `xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . --script res://tests/…`로 렌더링이 됨(Mesa llvmpipe). 확인 방법: `tools/bake_xp.gd`로 xp_4를 다시 구우면 원본과 최대 2/255 차이.
- 새 숨김 캡처 `tests/lift_fx_capture.gd` → `validation/lift_fx_frames.png`(티어 3 카드, 충전의 20·50·75·90·99·110% 지점, 위 줄 성공 / 아래 줄 실패). 눈으로 확인: 성공은 선이 꾸준히 오르고 초록 번쩍임, 실패는 끝 가까이까지 올랐다가 빨간 선으로 떨어지고 빨간 번쩍임. P5-03의 "캡처 미확인"은 이것으로 닫힘(소리 타이밍 체감은 여전히 사람 확인).

## 2026-12-12 KST — P5-04 경험치 7등급·곡선 (Claude Duet) — Claude Opus 5.5

- 브랜치 `claude/titan-piercer-perks`. `scripts/ui/xp_art.gd`, `tools/bake_xp.gd`, `assets/xp/xp_5.png`·`xp_6.png`(+.import), `scripts/combat/world.gd`, `scripts/core/run_state.gd`.
- `[XP-TIER-LADDER]` 7등급: 단위 1~5 일반 · 6~15 희귀 · 16~40 레어 · 41~100 에픽 · 101~250 전설 · 251~600 신화 · 601+ 신성(`XpArt.UNIT_CUTS`, 앞 5단계는 예전 그대로).
- `[XP-TIER-LOOK]` 신화 = 진분홍 Color8(255,64,112) + 바깥 가는 원과 빛살 8개, 신성 = 청록 Color8(64,255,236) + 둘레의 네 갈래 별빛 6개와 오른쪽 아래 두 번째 반짝임(2D, Claude 값). `tools/bake_xp.gd 5 6`으로 두 장만 구움(인자 없이 돌리면 전부). 크기는 전설까지 예전 그대로, 신화·신성은 조금씩 더 큼. 숨김 캡처 `tests/xp_grades_capture.gd` → `validation/xp_grades_field.png`(전장 위 7등급 나란히, 눈으로 확인).
- `[XP-DROP-GROWTH, XP-REQ-GROWTH]` 곡선(3-2 #40 "5분마다 처치당 경험치 ×1.5, 요구량도 같이", Claude 값): 처치당 경험치와 레벨 요구량을 같은 비율로 키우면 레벨업 속도는 그대로이고 바뀌는 건 수정 하나에 담기는 '단위'뿐이라, 경험치 값·요구량 식(`next_xp`)은 그대로 두고 일반 처치 수정의 단위를 5분마다 ×1.5로 키움(`RunState.xp_unit()`을 1.5^(시간/300)으로 나눔: 0분 ×1, 5분 ×1.5, 10분 ×2.25, 15분 ×3.375). 그래서 레벨업 속도는 예전과 같고, 후반 수정이 더 높은 등급으로 보임. 감염 ×2 단위·보스 수정 소나기(값 ÷ 그때 단위)도 같은 단위를 따름. 성장 배율은 `xp_unit_growth`(측정용 static var).
- 검증: 새 `tests/xp_tiers_test.gd` 39/0(7단계 구간, 색 7개 서로 다름, 그림 파일·world 연결, 0/5/10/15분 단위 ≈1/1.5/2.25/3.375, 경험치 값 그대로, 감염 ×2, 초반은 일반, 요구량 식 그대로, 보스 소나기 단위, 합치기 모의: 같은 80개가 0분 에픽 → 15분 신화 → 25분 신성).
- 등급 분포 측정(`tests/xp_grade_probe.gd`, sim.gd 무적 봇, 나온 수정을 등급별로 한 번씩 셈, [일반,희귀,레어,에픽,전설,신화,신성]):
  - 보통 오리온 12분 시드 2: 지금 [812,80,18,4,2,0,0] / 예전 [889,19,6,2,0,0,0]. 시드 1: [222,4,2,0,0,0,0]. 어려움 루멘 시드 3: [266,6,5,3,0,0,0]. 시드 4: [319,20,8,1,0,0,0].
  - 배율을 올려 본 것: ×2.0 시드 2 [1001,123,32,4,4,0,0], ×2.5 시드 2 [337,324,67,11,7,0,0](시드 4는 봇이 14레벨에 막힘).
  - 판단: ×1.5에서 희귀·레어·에픽은 확실히 늘고 전설은 드물게, 신화·신성은 봇 판에서는 안 나옴(봇은 자석 범위 안의 수정을 바로 먹어 합쳐질 틈이 적음 — 사람 판에서는 더 나올 수 있음). 3-2 #40 기본값 그대로 두고 열린 결정으로 남김.
- 전체 회귀 137개: 새 실패 없음(기존 event_flow 2, event_meta_gate 2, score_store 3, perf_boss_pixel, special_click 2만; ui_input_gate·lift_reroll_flow 통과).
- 확인 못 함: 사람 판에서 신화·신성이 실제로 보이는지, 15분 넘는 판의 체감.

## 2026-12-13 KST — 기체 5종 조정, 스펙터 해킹 개편, 글리치 개편 (Claude Duet) — Claude Opus 5.5

- 브랜치 `claude/ship-tuning-hack-rework`(바탕 `claude/titan-piercer-perks` 1cff9f9). 은찬 님 요청(2026-12-13 01:49). 항목마다 커밋. 값은 모두 Claude 값(플레이 확인 전).
- `[LUMEN-PRISM-SHARED]` 루멘 분광(su_lumen_prism): 적이 셋보다 적으면 남는 광선이 같은 적에게 겹침(적 1마리 = 45% 광선 3개 = 135%, 2마리 = 2+1). `scripts/ships/lumen.gd` `_shared`, 시작 업그레이드 문구. lumen_test 25/0.
- `[ORACLE-PENTAGON]` 오라클 예언의 별: 체력 높은 적 5마리를 이은 오각형. 안쪽 800%, 선(꼭짓점 포함) 위 +700%(폭 16, 꼭짓점은 두 선이라 1500%). "모서리에 걸친"을 선 위로 읽음. 해킹된 적 제외. `scripts/ships/oracle.gd`. oracle_test 54/0.
- `[GRAVITON-SLOW-HEAVY]` 그래비톤: 중력탄 2.5초에 한 발(예전 약 0.91초), 착탄 300%, 틱 40%, 붕괴 135%. 단일 대상 화력은 비슷하게 맞춤(키트 rate 0.2, damage 6.95). graviton_test 39/0.
- `[PHANTOM-DAGGERS]` 팬텀: 기본 공격 = 단검 4개를 0.07초 간격으로 던지고 0.5초 쉼, 단검마다 3번 튕김(튕길 때 75%, 260 안의 다음 적), 단검 47%. 공격 속도가 간격과 쉬는 시간을 같이 줄임. 궁극기 = 0.075초마다 점멸 40번 × 90%(총량 예전과 같음), 보스는 최대 10번. phantom_test 47/0.
- `[SPECTRE-GRENADE-VIRUS]` 스펙터 전면 개편(`scripts/ships/spectre.gd` 머리말에 규칙 정리):
  - 해킹 유탄: 초당 1.2발, 약 340/초로 출발해 멀리 갈수록 느려짐, 사거리 400, 반지름 10, 초당 3.0 rad 유도(목표가 죽거나 해킹되면 260 안의 가장 가까운 비해킹 적). 적에 닿거나 사거리 끝에서 멈추면 폭발: 맞은 적 100% + 반경 70(탄 크기 배율 최대 1.5배까지 따라감)에 50%. 유도·관통 카드는 스펙터에게 안 나옴.
  - 1타 = 바이러스(영구, 이동·공격 시간 30% 느려짐 `Freeze.VIRUS_SLOW`, 그 적이 쏜 탄도 쏠 때 30% 느림 `ShipModule.shot_slow_owners`), 2타 = 해킹. 해킹이 풀린 뒤에도 바이러스가 남아 다음 1타에 다시 해킹. 해킹 중에는 바이러스 감속 없음.
  - 동시 해킹 5마리(봇넷 +3 → 8마리, 지속 -30%), 해킹 지속 = 내 공격 3번(약 2.5초). 보스·보물·추격자·감염체는 바이러스·해킹 없음. 루트 권한은 보스에 2타로 봉인.
  - 바이러스 확산 특전: 바이러스나 해킹이 걸린 운석이 죽으면 가장 가까운 적에게 1타.
  - 그림: 유탄(어두운 둥근 탄, 도는 초록 고리, 빨라지는 신관 불빛), 폭발(흰 번쩍임·초록 육각 충격·보라 고리), 바이러스 = 끊어진 초록 고리.
  - 미리보기 화력: 87.2 → 125.8(아군 5마리 몫이 큼, 직접 화력은 예전의 약 90%). 너무 세면 유탄 피해나 해킹 지속을 낮출 것.
  - spectre_test 66/0(새로 씀), hack 25/0, hack_debt 5/0, hack_every_kind 146/0, hack_tools 54/0, ship_roster 339/0, revive_rules 135/0, card_lines 105/0, ship_card_compatibility 6389조합/0, card_pair_ship_perk_audit 86224쌍/0, perk_sets 680/0.
  - 열린 결정 "스펙터 해킹 카드 25%": 이번에 안 바꿈. 2타 해킹·동시 5마리로 해킹이 쉬워졌으니 15%쯤으로 낮추는 것도 고려(사용자 결정).
- `[GLITCH-REWORK]` 글리치: 카드 5장 중 1장꼴(GLITCH_TARGET 0.05 → 0.20, 예전 사용자 값 5%를 바꿈), 증폭기 +5% ×4, 상승 편향 +15%, 하락 카드를 고르면 다음에 나오는 글리치는 모두 상승(`RunState.glitch_owed`, `Glitch.picked`). 글리치 회로 문구 짧게(렌더링으로 넘침 확인). glitch_test 24/0.
- `[HACK-CLARITY]` 해킹 설명·표시(구조 그대로): 해킹 툴팁을 ①아군 기간 ②쌓인 피해 0.25초마다 10% ③풀릴 때 150% 폭발로 정리, 해킹된 운석 둘레에 남은 공격 횟수 고리, 머리 위 쌓인 피해 막대, 함선 아래 "해킹 n/m". `scripts/combat/world.gd` `_draw_hack`, `scripts/ui/card_text.gd`, 해킹 카드 "명" → "마리".
- 렌더링 확인(xvfb): 유탄·폭발·바이러스 고리·카운트다운 고리·해킹 카운터·글리치 카드 그림에 스크립트 오류 없음, 겹침 고침.
- 확인 못 함(플레이 필요): 스펙터 세기(아군 5마리), 유탄 사거리 400의 체감, 그래비톤 2.5초 간격의 손맛, 팬텀 단검 튕김의 화력, 오라클 오각형이 좁을 때, 글리치 20%가 너무 잦은지.
- 전체 회귀 137개(3개씩 동시 실행): 새 실패 없음. 기존 실패 event_flow 2, event_meta_gate 2, score_store 3, perf_boss_pixel, special_click 2만. lite_coat는 동시 실행 중 1개 실패했으나 혼자 다시 돌리니 34/0(타이밍).
- 코드 보관: GitHub 쓰기가 막혀 있어 `/mnt/project-files/stellaria/stellaria-claude-ship-tuning-hack-rework.bundle`(바탕 07d60e4 필요, 앞 묶음 `stellaria-claude-titan-piercer-perks.bundle`의 커밋 포함).

## 2026-12-13 — P0-01, P0-02, P6-01 … P6-05 — Claude Opus 5.5 (Claude Duet thread)

- Objective: the user's "keep building the plan's remaining items within the limit" (2026-12-13), in MASTER_PLAN_V2 order, on
  branch `claude/master-plan-remaining` (on top of `claude/ship-tuning-hack-rework`). Push to GitHub is refused for this session
  (the Claude GitHub app has no access to the repo), so the work travels as a git bundle in the project files.
- Completed:
  - P0-02: `tests/run_all.sh` (parallel headless regression, per-suite logs in validation/regress/<stamp>/, one solo re-run marks
    FLAKY, summary table). Baseline 137 suites, the 5 known failures (event_flow, event_meta_gate, perf_boss_pixel, score_store,
    special_click).
  - P0-01: the bundle board at the top of TASKS.md; stale unlock comments (difficulty.gd, difficulty_test.gd); MOBILE_PLAN note
    that installs are allowed. MASTER_PLAN.md already points to V2; no full English copy of V2 was made. AGENTS.md / CLAUDE.md
    Codex wording still waits for the user (3-1 #12).
  - P6-01: D4 values in `docs/ai/RIFTS_ZONES_D4_20261213.md` (3-2 #37/#38 defaults; Claude values).
  - P6-02..05: `scripts/combat/rifts.gd` (table, timing, rules, zones), `scripts/ui/rift_view.gd` (looks), hooks in RunState
    (step before spawning, spawn gap/cap, infected surge roll, rush speed, enemy time scale, XP and kill score x2, kill and
    body-hit hooks), EnemyCombat.roll_kind zone weights, BossBanner.play_rift + run.gd events rift_start / zone_change,
    DamageBook key rift_shower, report rows 균열 사건 / 균열 보상 (대기).
- Files changed: scripts/combat/rifts.gd (new), scripts/ui/rift_view.gd (new), scripts/core/run_state.gd, scripts/combat/enemy_combat.gd,
  scripts/combat/world.gd, scripts/ui/boss_banner.gd, scripts/core/run.gd, scripts/ui/damage_book.gd, scripts/meta/report.gd,
  tests/rift_test.gd (new), tests/rift_capture.gd (new), tests/run_all.sh (new), docs.
- Tests performed: rift_test 67/0 (includes a 330 s ticked run with rifts and a zone change); full `tests/run_all.sh -j 3`:
  138 suites, the same 5 known failures; spectre_test failed once in parallel ("virus covers 70% of the way" 0.57) and passed
  alone 4 times (seeded, spawning off, rifts inactive there) -> treated as a parallel-load flake. Hidden-window captures
  (xvfb, tests/rift_capture.gd) of 유성우 warnings, 차원 붕괴 zone with the HUD line, elites + bounty with the banner: looked at.
- Known issues: every number is a Claude default for playtest (list in the D4 doc). Bounty coins and the elite chest are only
  recorded (rift_rewards) until P8-04 / P8-10. The rift banner sits where the boss-approach label is for its 2.6 s.
- Not verified: how the rifts feel in real play; balance with rifts on (P7 measures with them).
- Recommended next action: P7-01 autopilot + balance matrix, then P7-02/03; P0-03 code (no deploy); P3-01.
- Recommended model: Opus.
- Git commit or working-tree state: branch claude/master-plan-remaining, bundle
  /mnt/project-files/stellaria/stellaria-claude-master-plan-remaining.bundle (base 07d60e4). The :1886 PIN worker deploy is
  still unconfirmed from here (the user's step).


## 2026-12-13 — P7-01 … P7-03 autopilot, balance matrix, hack formula — Claude Opus 5.5 (Claude Duet thread)

- Objective: MASTER_PLAN_V2 7단계 within the user's "keep building within the limit" (2026-12-13); balance values are Claude's
  to propose, the user decides.
- Completed:
  - P7-01: `scripts/sim/autopilot.gd` (repeatable bot: seeds MeteorAI._rng; card / perk / special / chest policies; shot-path and
    hazard dodging, gem and chest pick-up, sticky targeting, dash and ultimate rules) and `tests/balance_matrix.gd` (one worker
    process per ship × difficulty, JSON per cell, summary.json + table.md, power ratio formula). Docs: BALANCE_MATRIX.md.
  - P7-02: hack damage formula 3-2 #22 default — `Hack.attack_ratio(e)` (the meteor's `damage_scale`) multiplies every ally hit
    (`ally_hit` / `ally_damage` / `make_ally` take the meteor; spectre backdoor too). 보통 not retuned (bot 267 s mean, inside
    4–6 min; final kill 20% < 30% target) — waits for the user's runs.
  - P7-03: power ratios recorded (orion 1.55 … splitter 0.54; gem ships phantom 1.37, spectre 0.82, graviton 0.73). No ship value
    changed; candidates listed in BALANCE_MATRIX.md.
  - Fix: `CardValue.probe` now copies ship_rate / ship_damage / ship_speed / ship_velocity and `evaluate` compares like with like;
    before, every card scored about -17 for ships with ship mods, so the in-game card advice never showed for them.
- Files changed: scripts/sim/autopilot.gd (new), tests/balance_matrix.gd (new), tests/autopilot_test.gd (new),
  tests/hack_attack_ratio_test.gd (new), scripts/combat/hack.gd, scripts/ships/spectre.gd, scripts/core/card_value.gd,
  validation/balance/20261213-p7-baseline/{summary.json,table.md}, .gitignore (runs/), docs.
- Tests performed: autopilot_test 17/0 (determinism, a 260 s titan run reaches and kills the mid boss, policies, matrix maths);
  hack_attack_ratio_test 8/0; hack_tools 54/0; tests/verify.gd TOTAL_FAILS 7 before and after the CardValue change (old script,
  "카드 추천 계산" passes). Matrix: 336 runs, 0 missing, 0 stuck, 646 s wall.
- Known issues: the bot ignores ship-specific mechanics and is weaker than a person on 어려움/불가능; 6 seeds still leave tens of
  seconds of noise per cell.
- Not verified: whether the hack ratio feels right in play (an infected meteor hacked now hits twice as hard).
- Recommended next action: P0-03 client code (no deploy), then P3-01.
- Recommended model: Opus.
- Git commit or working-tree state: branch claude/master-plan-remaining; bundle as in the entry above.

## 2026-12-13 — P0-03 server · ranking v2 (code only, no deploy) — Claude Opus 5.5 (Claude Duet thread)

- Objective: MASTER_PLAN_V2 P0-03 within the user's "keep building within the limit" (2026-12-13). Deploying the worker needs
  the user's Cloudflare login (3-1 #1), so nothing was deployed and no secret or token was touched.
- Completed:
  - Worker: `SHIP_IDS` (14) shared by score and performance validation; `difficulty` validated (easy / normal / hard /
    impossible, default normal) and stored in its own column; `GET /scores?difficulty=` (400 on an unknown value); the GET answer
    also lists `ships` and `difficulties`. `cloudflare/migrations/0002_difficulty.sql`, schema.sql, README (deploy order,
    compatibility both ways, resend path, nickname wording).
  - Game: `Badges.record_meta` stores the run's difficulty (a run object without one records normal); ranking.gd difficulty chips
    (opens on App.difficulty, D cycles, empty list names the difficulty, newest record per nickname within each difficulty,
    past records name their difficulty); report detail "기록 / 닉네임 / 난이도", 플레이어 for a nameless row.
  - Result flow: the five-digit student ID step is removed (result_flow.gd, run.gd); one required nickname field. The user's
    2026-10-29 name rule (2–4 whole Korean syllables) is kept for the nickname — loosening it is a user decision.
  - Shared client: the unused admin helpers (admin token file reading, can_admin, admin_change, admin_finished, PATCH/DELETE
    queue) and tests/leaderboard_admin_live.gd are gone. Outbox: `difficulty` must be a known id; `requeue_refused_ships` puts a
    400-refused record of a non-original ship back in the queue once when the server's GET lists that ship (`resent` persisted
    in the outbox file, a second refusal stays held). The old worker sends no list, so nothing is resent before the deploy.
  - Arcade parity tool: event_meta_snapshot.gd keeps the Arcade "ID name" join for its record comparison and drops the
    difficulty field there; compare_arcade_meta.py no longer compares the result_action trace (the flow departs on purpose).
- Files changed: cloudflare/worker.mjs, cloudflare/schema.sql, cloudflare/migrations/0002_difficulty.sql (new),
  cloudflare/README.md, scripts/meta/{badges,report,result_flow,leaderboard_outbox,shared_leaderboard_client}.gd,
  scripts/core/run.gd, scripts/ui/ranking.gd, tests/rank_difficulty_test.gd (new), tests/{event_flow,event_meta_gate,
  ui_input_gate,shared_run_report}_test.gd, tests/event_meta_snapshot.gd, tests/result_screens_check.gd,
  tests/compare_arcade_meta.py, tests/shared_leaderboard_worker_test.mjs, tests/leaderboard_admin_live.gd (deleted).
- Tests performed: node worker tests 13/0 (14 ship ids, difficulty validation / default / filter, GET lists ships, admin PIN
  403); rank_difficulty_test 34/0; event_meta_gate 119 checks, 2 failures and event_flow 41 checks, 2 failures — the same
  read-only-file fixtures that fail when tests run as root (they failed before this change too); ui_input_gate 117/0,
  shared_leaderboard 36/0, shared_http 11/0, ranking_profile 7/0, shared_run_report 15/0, event_badges 36/0,
  reported_ui_bugs 5/0. Full regression (`tests/run_all.sh -j 3`, validation/regress/20261213-045415): 141 suites, 6261
  checks, failed only the 5 known suites (event_flow, event_meta_gate, perf_boss_pixel, score_store, special_click).
- Known issues: the nickname rule is the old Korean-name rule; records from before this change show as 보통.
- Not verified: the real worker with the migration (needs `wrangler dev` with a local D1 or the deploy); the ranking chips by eye.
- Recommended next action: the user's deploy (D1 export backup -> migration 0002 -> `npx.cmd wrangler deploy` -> /health and a
  GET); then P3-01.
- Recommended model: Opus.
- Git commit or working-tree state: branch claude/master-plan-remaining; bundle as in the entries above.

## 2026-12-13 — P3-01 the original six ships into modules (no behaviour change) — Claude Opus 5.5 (Claude Duet thread)

- Objective: MASTER_PLAN_V2 P3-01 within the user's "keep building within the limit" (2026-12-13): no code outside scripts/ships
  asks which ship flies; the six original ships (오리온, 플레어, 스플리터, 타이탄, 스위프트, 피어서) behave exactly as before.
- Completed:
  - Each module may define `const KIT := {...}`, the traits the shared code reads by ship id (ShipModules.kit, cached;
    RunState.kit_flag / kit_value; ShipKits.traits(s) for any object with a ship_id, so CardValue's module-less probe copies
    see them). Keys: focus, rewind_preview, twin_disrupt (오리온); flame_gun, ult_burst, no_buffs (플레어); extra_taps, full_taps,
    tap_gap, storm, burst_cue, double_pull (스플리터); heavy_hull, hurt_rush, hurt_rush_time (타이탄); chill_damage,
    kill_stamina (스위프트); ult_boss_lock (피어서); hack_how (스펙터); excluded_effects / excluded_ids (플레어, 타이탄, 피어서 —
    ShipKits.EXCLUDED is gone).
  - New ShipModule hooks with no-change defaults: extra_shots (스플리터's 분열 count), charged_pull (과충전), gun_hit (플레어's
    ignition, 피어서's lance growth and 무한 관통), draw_ult_cast (each cast look, moved out of world._draw_ult_cast). The six
    ultimates are module `ultimate()`s; Ultimates.activate keeps 역행 only for a run with no ship applied.
  - New scripts/ships/orion.gd; swift.gd extends ShipModule (its statics renamed step_ice / stasis_save, still called for every
    ship as before). run.gd's "orion" fallbacks use Ships.DEFAULT. tests/visual_fixes_capture.gd switches the module with the id.
  - tests/ship_snapshot.gd + ship_snapshot_test.gd + fixture ship_snapshot_p3_01.json (taken on the unmoved code, f6b3cf4):
    stats, preview metrics, ultimate text, start upgrades, perk pairs, excluded cards, stamina, drones, and a seeded 100 s
    autopilot run per ship × start upgrade plus two 60 s runs with every tier's first / second perk.
  - tests/ship_branch_lint_test.gd: fails on ship_id compared with a non-empty literal, ==/!= or `in [...]` with a ship id
    literal, or a `match` on ship_id (or a local set from it) anywhere in scripts/ outside scripts/ships; empty allowlist;
    12 self-test samples. Run against the pre-move code it finds 45 branches; now 0.
- Files changed: scripts/core/{run_state,ship_kits,ultimates,card_value,ships,run}.gd, scripts/combat/{world,freeze,card_effects}.gd,
  scripts/ui/card_text.gd, scripts/ships/{modules,ship_module,orion (new),flare,splitter,titan,swift,piercer,spectre}.gd,
  tests/ship_branch_lint_test.gd (new), tests/visual_fixes_capture.gd, docs/ai/{TASKS,MOBILE_PLAN}.md.
- Tests performed: ship_snapshot_test 101 checks, 0 failures (all 98 entries equal to the pre-move fixture); ship_branch_lint 16/0.
  Full regression (`tests/run_all.sh -j 3`, validation/regress/20261213-052457): 143 suites, 6378 checks, failed only the 5 known
  suites (event_flow, event_meta_gate, perf_boss_pixel, score_store, special_click).
- Known issues: art keyed by design or shot style (ship_art.gd, ship_shots.gd, Icons colours, perk and stat tables) stays in
  shared tables by id; that is data, not a branch on the flying ship, and the lint does not flag it.
- Not verified: the six cast looks by eye after the move (moved line for line: `draw_*` -> `canvas.draw_*`); visual_fixes_capture
  was parse-checked, not run. The ★ fresh-context review the plan asks for was not run (usage limit).
- Recommended next action: P8-02 save v2.
- Recommended model: Opus.
- Git commit or working-tree state: branch claude/master-plan-remaining; bundle as in the entries above.

## 2026-12-13 — P8-02 save v2 (profile.json) — Claude Opus 5.5 (Claude Duet thread)

- Objective: MASTER_PLAN_V2 P8-02 / A2 within the user's "keep building within the limit" (2026-12-13).
- Completed:
  - scripts/meta/profile_store.gd: user://profile.json as {schema 2, revision, updated_at, device_id, data, sha256}; the hash is
    sha256 of `data` as sorted full-precision JSON (data is normalised through JSON first, so int / float round trips match).
    Save = temp file, read back and verified, the good profile copied to .bak1 (.bak1 -> .bak2 -> .bak3, the oldest dropped; a
    damaged profile is not kept as a backup), then rename over the profile. Load = the profile, else the newest good backup.
    `from_settings` builds v2 data from settings.json's guide_seen / unlocked_difficulties / ship (marked migrated_from).
  - App: profile_path (user://profile.json; "" headless = in memory, like `discovered`), profile / profile_revision /
    profile_device / profile_source. load_settings reads the profile (else migrates, writes it at once; a profile recovered from a
    backup is written back as the next revision) and takes selected_ship, unlocked_difficulties and guide_seen from it with the
    same checks as before. remember_ship, unlock_difficulty and remember_guide_seen write the profile, never settings.json. The
    chosen difficulty and every device setting stay in settings.json; its old progress keys are left untouched (read only when
    no profile exists — a later version can drop them).
  - tests/save_v2_test.gd (+ fixture tests/fixtures/settings_v1.json); ship_test now points its ship-choice check at a temp
    profile.
- Files changed: scripts/meta/profile_store.gd (new), scripts/core/app.gd, tests/save_v2_test.gd (new),
  tests/fixtures/settings_v1.json (new), tests/ship_test.gd, docs/ai/{TASKS,HANDOFF_LOG,PROJECT_STATE}.md.
- Tests performed: save_v2_test 41/0 (envelope fields, round trip incl. full-precision floats and nesting, hash ignores key order
  and int/float, revision 1..5 with backups 4/3/2 and no fourth, hand-edited data -> backup 1, cut-off JSON -> backup 1, all files
  bad -> nothing loaded, a save cut off in the temp file or after the backup rotation leaves the last good profile and the next
  save works, migration from the fixture through App writes revision 1 and leaves settings.json byte-identical, later choices go
  to the profile only, profile wins over settings.json on the next load, a broken profile is recovered from its backup and written
  back as revision 3, unknown ship / difficulty / non-bool guide flag are dropped, no path = nothing written); ship_test 189/0,
  difficulty 15/0, operational_ui 94/0, ui_input_gate 117/0, locale 16/0, display_settings 11/0.
  Full regression (`tests/run_all.sh -j 3`, validation/regress/20261213-053954): 144 suites, 6419 checks, failed only the 5 known
  suites; spectre_test and theme_render_test failed once in parallel and passed alone (theme_render: "meteor bodies one mesh
  behind", a render-timing check, passed alone twice).
- Known issues: the profile holds only the three moved keys until the meta phase adds coins and the rest (P8-03 onward); no
  cloud sync yet (A3).
- Not verified: a real start on the user's PC (the first start writes user://profile.json next to settings.json); Windows rename
  over an existing file is what settings.json already relied on.
- Recommended next action: the user's decisions listed in the thread report (D1-D8 packets, deploy, Codex wording).
- Recommended model: Opus.
- Git commit or working-tree state: branch claude/master-plan-remaining; bundle as in the entries above.

## 2026-12-13 — P11-01 … P11-03 대결 against bots — Claude Opus 5.5 (Claude Duet thread)

- Objective: the user asked (2026-12-13 05:55Z) whether 대전 / 협동 were built and, if not, to build them. No D7 packet was
  approved, so the open rules got Claude defaults (plan proposals where given), listed in docs/ai/VERSUS_COOP_D7_20261213.md.
- Completed:
  - scripts/mp/versus_rules.gd (modes, 10-minute limit, 2v2 sum, bot levels 쉬움 / 보통 / 어려움), scripts/mp/sabotage.gd (five
    cards: 운석 폭주, 가속 교란, 추진기 고장, 사격 방해, 정예 투하; at most three effects, refresh on repeat),
    scripts/mp/versus_match.gd (parallel fields with one seed; bots stepped up to the player's game time within 8 ms a frame;
    sabotage delivery to the leader among the others or both 2v2 opponents; board rows; standings with shared ranks; end at the
    limit or all out; the 10-a-second survival bonus for those still flying at the bell).
  - RunState: match_mode, sabotage effects (spawn gap, meteor time, move speed, attack speed), can_sabotage / take_sabotage
    (in place of an ordinary level-up's cards), no `special_score` special in 대결. Autopilot: dt per step and a `lazy` share.
  - Screens: menu entry 대결 · 봇 상대 → scripts/ui/versus_setup.gd (mode, bot level) → ship screen → run; run.gd starts the match
    (no start upgrade, nothing recorded or unlocked), scripts/ui/versus_hud.gd (top-left board, "방해 받는 중" line, sabotage plate
    under the level-up cards, watching with fast-forward after a death, result with 다시 대결 / 메뉴로).
  - tests/ui_input_gate_test.gd: DOWN from 게임 시작 now reaches 대결, then 랭킹.
- Tests performed: versus_test 63/0, versus_ui_test 31/0 (menu flow, shared seed, board rows, sabotage plate and delivery, death
  → watching with no record, result at the bell, the bell with the player alive), ui_input_gate 118/0 after the menu change.
  Full regression validation/regress/20261213-063009: 146 suites, 6513 checks, failed the 5 known suites + ui_input_gate (the
  menu order, fixed above). Stills: tests/versus_capture.gd (xvfb) → validation/versus/*.png, looked at for overlap.
- Known issues: sabotage has no key (mouse / touch only); bots do not use ship-specific controls (as in P7).
- Not verified: playtest of the sabotage strength, bot levels and the 10-minute length; a real-device look.
- Recommended next action: the user's D7 check; P12-01 multi-pilot field.
- Recommended model: Opus.
- Git commit or working-tree state: branch claude/master-plan-remaining.

## 2026-12-13 — P12-02 협동 rules layer — Claude Opus 5.5 (Claude Duet thread)

- Objective: the 협동 half of the user's 2026-12-13 ask, as far as it can go before the multi-pilot field (P12-01).
- Completed: scripts/mp/coop_rules.gd — per-pilot level-up draft that waits for everyone, perk pause only when all have it open,
  special vote (most votes, ties and no votes random among the tied, three picks per special draw), personal kill score with
  the owner's multiplier only, contribution tally and report (damage share). RunState `coop_pilots` (default 1): enemy health
  ×(1 + 0.6 per extra pilot, bosses included, kill score unchanged) and spawn gap ÷(1 + 0.25 per extra pilot).
- Tests performed: coop_test 25/0. With coop_pilots 1 the spawn gap factor is exactly 1.0 and the health branch is skipped.
- Not done and why: P12-01 (one RunState with several pilots; ~417 uses of the player position in 38 files; the plan marks it ★
  with a full regression and a fresh-context review) — so no playable 협동 yet; P12-03/04 need the server and two devices.
- Recommended next action: P12-01 as its own bundle, after the user's D7 / 3-2 #50 check.
- Git commit or working-tree state: branch claude/master-plan-remaining.

## 2026-12-14 — Hand-off to the next agent — Claude Opus 5.5 (Claude Duet thread)

- Objective: the owner's 2026-12-14 message: their Claude limit is used up and they are moving Stellaria to another agent, so
  everything done so far goes to GitHub with notes another agent can pick up from.
- Completed: docs/ai/HANDOFF_FOR_NEXT_AGENT.md (branches and what each holds, engine and test commands, known failing and flaky
  suites, the latest builds with their default values, the proposed P5-02 design, decisions D1-D9 and the ship-branch values,
  playtest items, what is left, the owner's own steps). VERSUS_COOP_D7 and TASKS updated: P5-02 score-linked cards are wanted
  (owner, 2026-12-13) but not built. PROJECT_STATE lines for P12-02 and this hand-off.
- Not done and why: P5-02 score-linked cards: stopped before any code when the owner moved the project; design in the hand-off.
- Tests performed: full regression `tests/run_all.sh -j 3` (validation/regress/20261214-015707) on 524abb9: 147 suites,
  6539 checks, failed only the 5 known suites (event_flow, event_meta_gate, perf_boss_pixel, score_store, special_click), no flaky.
- Recommended next action: P12-01 multi-pilot field (★) or P5-02, after reading HANDOFF_FOR_NEXT_AGENT.md.
- Git commit or working-tree state: branch claude/master-plan-remaining (docs-only commit on top of 524abb9).

## 2026-12-14 — P5-02 score-linked cards — Antigravity (Gemini 4 Neon, High)

- Objective: Implement MASTER_PLAN_V2 P5-02 score/combo-linked cards (`combo_atk`, `score_rate`) using the proposed defaults in `docs/ai/HANDOFF_FOR_NEXT_AGENT.md` section 3.3, verify full headless regression on Windows, and commit cleanly on `claude/project-thread-3jk0w6`.
- Completed:
  - `scripts/combat/synergy.gd`: Added named constants `COMBO_ATK_MAX_COMBO := 100.0`, `SCORE_RATE_MAX_SCORE := 300000.0`, `SCORE_RATE_LOG_SCALE := 15000.0`, helpers `combo_part()`, `score_part()`, `score_rate()`, and wired `combo_atk` into `attack_factor()`.
  - `scripts/core/run_state.gd`: Wired `Synergy.score_rate(self)` into `rate_scale()`.
  - `scripts/core/card_lines.gd`: Added two neutral (`무속성`) rarity lines — `combo_atk` ("연쇄 기세", `[15, 23, 34, 47, 66, 90, 125]`, cap `300`) and `score_rate` ("점수 가속", `[10, 15, 22, 30, 42, 58, 80]`, cap `200`), registered both in `KEEP_LIMIT`, and added card notes in `make_card()`. Allowed in 대결 by default.
  - `scripts/core/card_value.gd`: Copied `score` in `probe(s)` so `CardValue.evaluate` scores `score_rate` accurately against live run score.
  - `scripts/ui/card_text.gd` & `scripts/ui/card_view.gd`: Added `콤보`/`점수` term highlights, general hover tooltips, card-specific `explain_on` tooltips, and hid redundant bottom notes on card fronts (matching `crisis_atk`/`crisis_rate`).
  - `scripts/meta/balance_telemetry.gd`: Tracked `combo_atk` and `score_rate` condition activity and strength.
  - `tests/card_lines_test.gd` & `tests/balance_telemetry_test.gd`: Added unit tests covering curves, caps, notes, hover tooltips, `CardValue.evaluate`, and telemetry.
  - `tests/fixtures/ship_snapshot_p3_01.json`: Regenerated with `ship_snapshot_test.gd -- write` after confirming zero ship stat regressions (only seeded `/sim/` card draws shifted due to the 2 new neutral card lines + Windows `%.1f` half-away-from-zero formatting on 4 static text fields).
- Files changed: `scripts/combat/synergy.gd`, `scripts/core/card_lines.gd`, `scripts/core/card_value.gd`, `scripts/core/run_state.gd`, `scripts/meta/balance_telemetry.gd`, `scripts/ui/card_text.gd`, `scripts/ui/card_view.gd`, `tests/balance_telemetry_test.gd`, `tests/card_lines_test.gd`, `tests/fixtures/ship_snapshot_p3_01.json`, `docs/ai/HANDOFF_LOG.md`, `docs/ai/PROJECT_STATE.md`, `docs/ai/TASKS.md`, `docs/ai/VERSUS_COOP_D7_20261213.md`, `docs/ai/CURRENT_TASK.json`.
- Tests performed:
  - Ran `Godot_v4.6.3-stable_win64_console.exe --headless --audio-driver Dummy --path . --import` once to populate local `.godot/imported/` cache for `xp_5.png`/`xp_6.png`.
  - Full headless regression `tests/run_all.sh -j 6 -t 180` (`validation/regress/20261214-112206`): 147 suites, 6,559 checks; only pre-existing `perf_boss_pixel_test.gd` and `special_click_test.gd` failed (`theme_render_test.gd` FLAKY in parallel, passed solo; `event_flow`, `event_meta_gate`, `score_store` all passed on Windows), plus `ship_snapshot_test.gd` prior to fixture refresh.
  - Re-ran `tests/ship_snapshot_test.gd` after fixture update: `SHIP_SNAPSHOT checks=101 failures=0`.
  - Focused checks: `card_lines_test.gd` 123/0, `codex_terms_test.gd` 81/0, `balance_telemetry_test.gd` 0 failures, `card_effects_test.gd` 0 failures, `versus_test.gd` 63/0.
- Results: Automated logic and full regression pass with 0 new failures.
- Known issues: None.
- Not verified: Human feel/balance playtest of `combo_atk`/`score_rate` numbers and curve (D3) and whether they should stay enabled in 대결 (D7).
- Recommended next action: P12-01 multi-pilot field (★) — the main remaining code bundle not blocked on user design packets.
- Recommended model: Gemini 4 Neon (High) / Claude Opus.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6` (local `AGENTS.md`/`CLAUDE.md` kept unstaged as requested).

## 2026-12-14 — P12-01 multi-pilot field (★) — Antigravity (Gemini 4 Neon, High)

- Objective: Implement MASTER_PLAN_V2 P12-01 multi-pilot shared field so 2..4 pilots share one `RunState` field (enemies target nearest alive pilot; independent per-pilot HP/shield/cards/score/revive/contribution; solo 1-pilot behavior unchanged), complete a fresh-context ★ review, and pass full headless regression.
- Completed:
  - `scripts/mp/pilot_state.gd`: Per-pilot state model (`PilotState`) mirroring `RunState`'s hitbox (`HULL_HIT * HULL_DRAW * ship_scale`), ship mods, card effects, shield regen (`Synergy.shield_regen_bonus`), ult charge (`ult_gain`), score multiplier, dash/stamina, and per-tick input packet (reusable for local bots and future P12-03 host networking).
  - `scripts/core/run_state.gd`: Added `setup_coop()`, `is_multi_pilot()`, `alive_pilots()`, `nearest_pilot()`/`nearest_pilot_pos()`/`nearest_pilot_vel()`, `hurt_pilot()`, circle/segment/exact-segment/outside-circle/polygon multi-pilot hazard helpers, `pull_all_pilots()`, `constrain_all_pilots()`, `_step_wingmen()`, `_fire_wingman_volley()`, `_activate_wingman_ultimate()`, `_resolve_wingman_contacts()`, `_step_coop_revives()` (defaults: `COOP_REVIVE_RADIUS = 75.0`, `COOP_REVIVE_TIME = 2.5`, `COOP_REVIVE_HP_RATIO = 0.5`, `COOP_REVIVE_INVULN = 1.0`), team-wipe death check, and full `CoopRules` wiring (`coop_draft` waiting for all pilots, `coop_perk_paused()`, `cast_coop_special_vote()`/`resolve_coop_special_vote()`, `coop_report()`).
  - Combat modules (`meteor_ai.gd`, `enemy_combat.gd`, `special_enemies.gd`, `boss_flow.gd`, `boss_moves.gd`, `boss_special.gd`, `card_effects.gd`): Routed enemy steering/aiming/leading/boss patterns to nearest alive pilot, switched moving/expanding hazards to per-pilot hit sets in multi-pilot mode, attributed bullet/core damage and kills to `active_pilot_id`, and routed buff pickups to the collecting pilot.
  - Fresh-context ★ review (independent research subagent) caught 21 concrete defects (single-player prism hitbox clamp, missing `HULL_DRAW` on `PilotState`, `ult_gain` typo, shield regen/lock & `shield_scale`/`heart` formulas, `pilot0_downed` guards, remaining `boss_moves`/`special_enemies`/`card_effects`/`meteor_ai` targeting & per-pilot hazard sets, `coop_draft` sync/destroyed-card guard, kill ult double-grant); all 21 were fixed and covered by unit tests.
  - `tests/multi_pilot_test.gd`: 47 checks covering solo parity, 3-pilot setup, nearest-alive targeting, independent hostile hits, wingman firing/score/contribution, shared XP & `coop_draft`, perk pause, special vote, downed proximity revive & team wipe, and ★ review regression cases.
- Files changed: `scripts/mp/pilot_state.gd` (new), `tests/multi_pilot_test.gd` (new), `scripts/core/run_state.gd`, `scripts/combat/card_effects.gd`, `scripts/combat/meteor_ai.gd`, `scripts/combat/enemy_combat.gd`, `scripts/combat/special_enemies.gd`, `scripts/combat/boss_flow.gd`, `scripts/combat/boss_moves.gd`, `scripts/combat/boss_special.gd`, `docs/ai/HANDOFF_LOG.md`, `docs/ai/PROJECT_STATE.md`, `docs/ai/TASKS.md`, `docs/ai/CURRENT_TASK.json`.
- Tests performed:
  - Focused: `tests/multi_pilot_test.gd` 47/0, `tests/coop_test.gd` 25/0, `tests/boss_moves_test.gd` 182/0, `tests/special_enemies_test.gd` 30/0, `tests/ship_branch_lint_test.gd` 16/0.
  - Full headless regression `tests/run_all.sh -j 6 -t 180` (`validation/regress/20261214-114911`): 148 suites, 6,606 checks, 0 new failures (`ship_snapshot_test` 101/0; only pre-existing `perf_boss_pixel_test.gd` and `special_click_test.gd` failed; `swift_right_click_test.gd` FLAKY in parallel, passed solo).
- Results: Automated logic, 1-pilot snapshot parity, ship-branch lint, and ★ review fixes all pass.
- Known issues: Wingmen currently use standard weapon volleys (`_fire_wingman_volley`) and a generic ultimate burst/guard rather than full per-ship `ShipModule` instances; playable local co-op UI/bot match/world rendering comes in the next P12-02 bundle.
- Not verified: Visual playtest of multi-pilot combat and co-op revive tuning (`COOP_REVIVE_RADIUS = 75`, `COOP_REVIVE_TIME = 2.5 s`, `COOP_REVIVE_HP_RATIO = 0.5`).
- Recommended next action: Build playable local 협동 with bots (`scripts/mp/coop_match.gd`, world wingman rendering, `coop_setup.gd`, `coop_hud.gd`, menu & `run.gd` wiring, `tests/coop_match_test.gd`).
- Recommended model: Gemini 4 Neon (High) / Claude Opus.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6` (local `AGENTS.md`/`CLAUDE.md` kept unstaged).

## 2026-12-14 — P12-02 playable local 협동 (with ally bots) — Antigravity (Gemini 4 Neon, High)

- Objective: Complete playable local 협동 on top of `P12-01` multi-pilot field so the user can launch 2..4-pilot co-op with ally bots directly from the main menu, see teammates and downed-revive rings on the shared field, draft level-up cards & vote on specials together, and view the end-of-match contribution report.
- Completed:
  - `scripts/mp/coop_match.gd`: Ally bot controller (`CoopMatch`) for 2..4 pilots with distinct ships (`MP-NO-DUPLICATE-SHIP`), difficulty-tiered bot policies reusing `VersusRules.BOT_LEVELS` (`easy`/`normal`/`hard`), hazard/bullet dodging, ally spacing (`ALLY_SPREAD = 85 px`), high-priority downed-teammate rescue (`REVIVE_PRIORITY_PULL = 3.4`, prioritizing human Pilot 0), automatic co-op card draft picks, automatic co-op special voting (`human_vote_special`), and `run_headless()` test harness.
  - `scripts/combat/world.gd`: Rendered wingman ships (`_draw_coop_wingmen`) with dash trails, ally rings, compact shield bubbles, name tags, HP/shield bars, and downed ghost hulls + revive proximity rings & live progress arcs (`_draw_downed_pilot`) for both Pilot 0 and wingmen. Zero overhead when single-pilot (`not state.is_multi_pilot()`).
  - `scripts/ui/coop_setup.gd` & `scripts/ui/coop_hud.gd`: Menu setup screen (`2인`/`3인`/`4인 협동` + `쉬움`/`보통`/`어려움` ally bots, live enemy HP/spawn scaling note) and in-run HUD (top-left team board, downed-revive notice banner, special-vote readout banner, and end-of-match contribution report from `state.coop_report()` with damage share, boss damage, kills, revives, hits taken, personal score, and replay/menu actions).
  - `scripts/core/app.gd`, `scripts/ui/main_menu.gd`, `scripts/core/run.gd`: Wired `App.coop`, added `협동  ·  봇과 함께` main menu entry, wired `_start_coop()`, pre-tick `coop_hud.step(dt)`, co-op `perk_picker` pause policy (`state.set_pilot_perk_open`), special vote resolution on human pick, and skipped solo start-upgrades / difficulty unlocks / ranking saves in co-op.
  - `tests/coop_match_test.gd` (43 checks) & `tests/ui_input_gate_test.gd` (updated menu DOWN traversal for the new `협동` button; 119/0).
- Files changed: `scripts/mp/coop_match.gd` (new), `scripts/ui/coop_setup.gd` (new), `scripts/ui/coop_hud.gd` (new), `tests/coop_match_test.gd` (new), `scripts/combat/world.gd`, `scripts/core/app.gd`, `scripts/core/run.gd`, `scripts/ui/main_menu.gd`, `tests/ui_input_gate_test.gd`, `docs/ai/HANDOFF_LOG.md`, `docs/ai/PROJECT_STATE.md`, `docs/ai/TASKS.md`, `docs/ai/VERSUS_COOP_D7_20261213.md`, `docs/ai/CURRENT_TASK.json`.
- Tests performed:
  - Focused: `tests/coop_match_test.gd` 43/0, `tests/ui_input_gate_test.gd` 119/0, `tests/multi_pilot_test.gd` 47/0, `tests/ship_branch_lint_test.gd` 16/0, `tests/versus_test.gd` 63/0.
  - Full headless regression `tests/run_all.sh -j 6 -t 180` (`validation/regress/20261214-120048`): **149 suites, 6,650 checks, 0 new failures, 0 flaky** (only pre-existing `perf_boss_pixel_test.gd` and `special_click_test.gd` failed).
- Results: All co-op gameplay, bot rescue, draft/vote, UI integration, ship-branch lint, snapshot parity, and full regression checks pass.
- Known issues: Wingman ships use standard weapon volleys & generic ultimate bursts rather than full per-ship `ShipModule` instances; co-op UI is a plain first version awaiting the P8-00/01 redesign.
- Not verified: Human visual/feel playtest of co-op bot AI, revive ring readability, enemy HP/spawn scaling, and D7 defaults.
- Recommended next action: User playtests `P5-02`, `P11`, and `P12-01/02` and approves/adjusts defaults (D3, D7) or provides design packets (D1, D2, D5, D6) / deploys Cloudflare worker & Durable Object for online features (`P0-03`, `P11-04..06`, `P12-03..04`).
- Recommended model: User playtest & decisions next; then Claude Opus or Gemini 4 Neon (High) for the next unblocked bundle.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6` (local `AGENTS.md`/`CLAUDE.md` kept unstaged).

## 2026-12-14 — P3-08..10 start upgrades 4·5 & core ship reworks — Antigravity (Gemini 4 Neon, High)

- Objective: Implement user-approved D1 packet: 5 core ship reworks (Piercer seeker straight-flight on target death, Swarm Focus drone-only, Mirror base ult 3 ghost discs, Reaper base red scythe boss cut 5%, Graviton unified merge lifetime + simultaneous size/damage cap `MERGE_CAP=6.0` + rapid-spin collapse) plus all 28 new Start Upgrades (4th unlocked at ship Lv.10, 5th at Lv.20) across all 14 ships, and update the Start Upgrade Picker & Ship Select slots to 5 cards.
- Completed:
  - Core hooks & combat plumbing: `scripts/ships/ship_module.gd` (19 new default hooks), `scripts/core/start_upgrades.gd` (28 new entries with `unlock_level` 10/20 + `UNLOCK_LEVELS`/`unlock_level_of`/`unlocked`), `scripts/core/run_state.gd` (`last_attacker_id`, `hurt` attacker attribution, fatal-hit intercept before stasis, cap enforcer & HP-card sanitizer for Mirror SU5, volley/dash/shield/hack hooks), `scripts/combat/synergy.gd` (Piercer seeker target lock & straight flight), `scripts/combat/freeze.gd`, `scripts/combat/meteor_ai.gd` (BeeDrone random wander for non-bosses), `scripts/core/ultimates.gd`, `scripts/combat/card_effects.gd`, `scripts/combat/hack.gd`, `scripts/combat/special_enemies.gd`, `scripts/core/ships.gd`.
  - All 14 ship modules updated with SU4 & SU5 (`orion`, `flare`, `splitter`, `titan`, `swift`, `piercer`, `swarm`, `lumen`, `mirror`, `reaper`, `oracle`, `phantom`, `graviton`, `spectre`).
  - UI: `scripts/ui/start_upgrade_picker.gd` (5-card layout, keys `1..5`, Lv.10/Lv.20 lock badges), `scripts/ui/start_upgrade_slots.gd` (`[Lv.10]`/`[Lv.20]` badges).
  - Tests: New `tests/start_upgrades_v2_test.gd` (170/0), updated `tests/start_upgrades_test.gd` (75/0), `tests/ship_roster_test.gd` (355/0), `tests/swarm_test.gd` (25/0), `tests/reaper_test.gd` (56/0), `tests/graviton_test.gd` (40/0), and refreshed `tests/fixtures/ship_snapshot_p3_01.json` (126 entries -> `ship_snapshot_test` 129/0).
- Files changed: `scripts/ships/*.gd` (all 15 files), `scripts/core/{run_state,ships,start_upgrades,ultimates}.gd`, `scripts/combat/{card_effects,freeze,hack,meteor_ai,special_enemies,synergy}.gd`, `scripts/ui/{start_upgrade_picker,start_upgrade_slots}.gd`, `tests/{start_upgrades_v2_test,start_upgrades_test,ship_roster_test,swarm_test,reaper_test,graviton_test}.gd`, `tests/fixtures/ship_snapshot_p3_01.json`, `docs/ai/{HANDOFF_LOG,PROJECT_STATE,TASKS}.md`, `docs/ai/CURRENT_TASK.json`.
- Tests performed:
  - Focused: `start_upgrades_v2_test` 170/0, `start_upgrades_test` 75/0, `ship_roster_test` 355/0, `ship_branch_lint_test` 16/0, `swarm_test` 25/0, `reaper_test` 56/0, `graviton_test` 40/0, `mirror_test` 20/0.
  - Full regression `tests/run_all.sh -j 6` (`validation/regress/20261214-143459`): 148/150 passed with 0 new failures (`meteor_ai_test` 8/0 and `spectre_test` 66/0 passed solo; only pre-existing `perf_boss_pixel_test` & `special_click_test` failed) + `ship_snapshot_test.gd` solo `SHIP_SNAPSHOT checks=129 failures=0` (180.7 s).
- Results: All 28 Start Upgrades, 5 core ship reworks, 5-slot picker UI, ship-branch lint, and full 150-suite regression pass with 0 new failures.
- Known issues: `ship_snapshot_test.gd` now simulates 126 cases (180.7 s solo on Windows); use `run_all.sh`'s default `-t 600` (not `-t 180`).
- Not verified: Human feel/balance playtest of the 28 new Start Upgrades and 5 core ship reworks.
- Recommended next action: Implement Bundle B.1 Meta Progression Backend (`P8-03..15`) and Bundle B.2 D6 Mobile-Game-Style Lobby UI (`P8-00/01`).
- Recommended model: Gemini 4 Neon (High).
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6` (local `AGENTS.md`/`CLAUDE.md` kept unstaged).

## 2026-12-14 — P8-03..15 meta progression backend — Antigravity (Gemini 4 Neon, High)

- Objective: Implement the full PC single-player Meta Progression Backend (`P8-03..15`) on top of Save v2 (`profile.json`) with zero impact on headless baseline/snapshot runs.
- Completed:
  - Added 8 modular pure-GDScript meta scripts under `scripts/meta/`: `economy.gd`, `meta_progression.gd`, `base_upgrades.gd`, `skill_tree.gd`, `chests.gd`, `achievements.gd`, `daily_shop.gd`, `meta_profile.gd`.
  - Wired `App` (`save_meta`, `ship_level`, `is_ship_unlocked`, `meta_run_mods`, `settle_solo_run`, `unlock_all_ships := DisplayServer.get_name() == "headless"`), `RunState.apply_meta_mods()` (`hp`, `shield`, `damage`, `rate`, `crit`, `crit_dmg`, `shield_regen`, `speed`, `xp`, `magnet`, `dash`, `ult`, `perk`, `dmg_reduce`), `CardEffects.damage()` (`boss_dmg`), and `Run` (meta mods on solo launch, real ship level gating SU4/SU5 in `StartUpgradePicker`, end-of-run meta settlement & compact reward strip).
  - Added `tests/meta_system_test.gd` (69 checks including a 15-day F2P progression simulation verifying ship Lv.20+, 35,000+ coins, 2,400+ gems, and Reaper/Oracle unlocks with $0 spent).
- Files changed: `scripts/meta/{economy,meta_progression,base_upgrades,skill_tree,chests,achievements,daily_shop,meta_profile}.gd` (new), `tests/meta_system_test.gd` (new), `scripts/core/{app,run_state,run}.gd`, `scripts/combat/card_effects.gd`, `docs/ai/{HANDOFF_LOG,PROJECT_STATE,TASKS,CURRENT_TASK}.*`.
- Tests performed: `meta_system_test` 69/0, `save_v2_test` 41/0, `ship_branch_lint_test` 16/0, `ui_input_gate_test` 119/0.
- Results: All focused suites pass with 0 failures and 0 ship-branch lint violations.
- Known issues: None.
- Not verified: Full 151-suite regression (will run together after Bundle B.2 UI redesign) and human balance feel.
- Recommended next action: Implement Bundle B.2 D6 Mobile-Game-Style Lobby UI (`P8-00/01`) with live floating ship, large center Battle tab, Minecraft Nether Star gem icon, and all meta tabs/modals.
- Recommended model: Gemini 4 Neon (High).
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6` (local `AGENTS.md`/`CLAUDE.md` kept unstaged).

## 2026-12-14 — P8-00/01 D6 mobile-style lobby UI — Antigravity (Gemini 4 Neon, High)

- Objective: Implement the user-approved D6 Mobile-Game-Style Lobby UI (large elevated center Battle tab in 5-tab bottom bar, 2 currencies Coins + Minecraft Nether Star Gems, glowing hexagon portal with live floating selected ship, scanline launch button, quick-icon rails, and full Base Upgrades / Skill Tree / Hangar / Daily Shop & Themes / Chests / Achievements UI), visually inspect all screens via hidden desktop capture, and pass full 152-suite regression.
- Completed:
  - `scripts/ui/lobby_theme.gd`: UI component kit (5 active themes, golden Coin icon, Minecraft Nether Star 8-ray crystalline Gem icon with shimmer, notched Ticket icon, glowing neon `HexPortal` with live floating `Visuals.ship`, and `ScanlineButton` with glowing scanlines and crisp top-layer text).
  - `scripts/ui/main_menu.gd`: Full lobby shell preserving every `ui_input_gate_test` / `foundation_test` contract (`open_button` = `"게임 시작  /  ENTER"`, `entries` inside `1280x720`, explicit DOWN focus chain `open_button -> 대결 -> 협동 -> 랭킹`, hotkeys `R`/`T`/`ENTER`/`ESC`).
  - Interactive sub-tabs & modals: `scripts/ui/tab_base_upgrades.gd` (16-stat 4x4 grid + random coin/ticket draw + legal probability disclosure modal), `scripts/ui/tab_skill_tree.gd` (4 branches × 10 nodes + 5 presets + 10-gem reset), `scripts/ui/tab_hangar.gd` (14 ships + coin/gem/ach unlocks + Lv.1..30 XP bar + 5 Start Upgrade slots w/ Lv.10/20 unlock status), `scripts/ui/tab_shop.gd` (6-slot daily shop w/ 50% OFF highlight + targeted gem upgrades + 5 UI themes + PC free daily rewards), `scripts/ui/modal_chests.gd`, `scripts/ui/modal_achievements.gd`.
  - Visual verification via `tests/Run-Hidden.ps1` + `tests/lobby_capture.gd` (6 screens captured on RTX 5070 Vulkan; caught and fixed `ScanlineButton` text layering and `HexPortal` ship framing, re-captured and verified clean).
  - Added `tests/lobby_ui_test.gd` (22 checks).
- Files changed: `scripts/ui/{lobby_theme,tab_base_upgrades,tab_skill_tree,tab_hangar,tab_shop,modal_chests,modal_achievements}.gd` (new), `scripts/ui/main_menu.gd`, `tests/{lobby_ui_test,lobby_capture}.gd` (new), `docs/ai/{HANDOFF_LOG,PROJECT_STATE,TASKS,CURRENT_TASK}.*`.
- Tests performed:
  - Full headless regression `tests/run_all.sh -j 6 -t 360` (`validation/regress/20261214-150028`): **152 suites, 6,956 checks, 0 flaky** (only pre-existing `perf_boss_pixel_test`, `special_click_test`, plus `foundation_test` which expected `"게임 시작"` prefix on `open_button` -> fixed immediately).
  - Re-ran after 1-line button text fix: `foundation_test` PASS (0 failures), `ui_input_gate_test` 119/0, `lobby_ui_test` 22/0, `meta_system_test` 69/0, `ship_branch_lint_test` 16/0, `operational_ui_test` 94/0, `theme_render_test` 63/0.
- Results: All automated tests, ship-branch lint, snapshot parity (`129/0`), and hidden visual captures pass cleanly.
- Known issues: None.
- Not verified: Human live playtest of the lobby flow and balance feel; remaining unapproved PC single-player design packets are `P4-03..05` (D2 Impossible Bosses) and `P8-09` (D8 84 Ship Level Traits).
- Recommended next action: User reviews screenshots & playtests Bundles A & B, then approves D2 (Impossible Bosses) / D8 (84 Ship Level Traits) if desired.
- Recommended model: User review & playtest next; then Gemini 4 Neon (High) or Claude Opus.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6` (local `AGENTS.md`/`CLAUDE.md` kept unstaged).

## 2026-12-14 — P4-03..05 impossible bosses & P8-09 84 ship level traits — Antigravity (Gemini 4 Neon, High)

- Objective: Complete the final two remaining PC single-player bundles (`P4-03..05` Impossible Bosses and `P8-09` 84 Ship Level Traits) so every non-online, non-mobile feature in `MASTER_PLAN_V2` is implemented, tested, and committed on `claude/project-thread-3jk0w6`.
- Completed:
  - **Bundle C.1 (`P4-03..05` Impossible Bosses)**:
    - `scripts/combat/boss_patterns.gd`: Added separate `IMP_PATTERNS` (`#26 차원 추격자 소환`, `#27 공허 무적 결계`, `#28 공허 소멸`), `IMP_PHASE_PATTERNS`, and `IMP_FIRST` without altering base Easy/Normal/Hard tables.
    - `scripts/combat/boss_flow.gd`: Added `is_impossible()`, `max_phases()`, `phase_thresholds()` (+1 phase on Impossible: Mid Boss 3 phases at 66%/33%, Evolved Final Boss 4 phases at 50%), and `imp_invuln` timer decay.
    - `scripts/combat/boss_special.gd`: Checked `imp_invuln` inside `shielded()` and added `spawn_imp_cutter()` for warning-locked summoned `kind 26` cutters.
    - `scripts/combat/boss_moves.gd`: Implemented `#26` (2..3 cutters), `#27` (8s invuln + 3 pink parryable resonance orbs), `#28` (3.2s cyan sanctuary safe zone + lethal hit outside respecting revives), plus Impossible telegraph ×0.85 and rest ×0.78 scaling.
    - `scripts/core/run_state.gd`: Added universal dash-parry `try_dash_parry(from_pos, to_pos)` usable by all 14 ships (including Phantom blink & Swift parry), reflecting pink orbs to shatter `imp_invuln`, deal 6% boss max HP, expose 3.5s weak window, and refund 1 dash cell.
    - `scripts/combat/world.gd`: Rendered glowing pink parryable resonance orbs and hexagonal boss invulnerability barrier with prompt.
    - `tests/impossible_boss_test.gd` (57/0, verifies all 14 ships dash-parry).
  - **Bundle C.2 (`P8-09` 84 Ship Level Traits)**:
    - `scripts/meta/ship_traits.gd`: 14 ships × 6 milestones (Lv.5/10/15/20/25/30) = 84 unique thematic level traits (data-driven dict, Lv.1..4 empty parity).
    - `scripts/meta/meta_profile.gd`: Stacked `ShipTraits.active_mods()` into `run_mods()`.
    - `scripts/ui/tab_hangar.gd` & `tests/lobby_capture.gd`: Added `[시작 업그레이드 (5종) | 레벨 특성 6종 (Lv.5~30)]` toggle in Hangar and visually verified via hidden capture (`validation/lobby_6_hangar_traits.png`).
    - `tests/ship_traits_test.gd` (367/0).
- Files changed: `scripts/combat/{boss_patterns,boss_flow,boss_special,boss_moves,world}.gd`, `scripts/core/run_state.gd`, `scripts/meta/{ship_traits,meta_profile}.gd`, `scripts/ui/tab_hangar.gd`, `tests/{impossible_boss_test,ship_traits_test,lobby_capture}.gd`, `docs/ai/{HANDOFF_LOG,PROJECT_STATE,TASKS,CURRENT_TASK}.*`.
- Tests performed:
  - Focused: `impossible_boss_test` 57/0, `ship_traits_test` 367/0, `boss_patterns_test` 31/0, `boss_moves_test` 182/0, `boss_integration_test` 100/0, `meta_system_test` 69/0, `lobby_ui_test` 22/0, `ship_branch_lint_test` 16/0.
  - Full headless regression `tests/run_all.sh -j 6 -t 360` (`validation/regress/20261214-151336`): **154 suites, 7,380 checks, 0 new failures** (only pre-existing `perf_boss_pixel_test`, `special_click_test`; `spectre_test` passed solo 66/0; `ship_snapshot_test` 129/0).
- Results: All PC single-player features (excluding online multiplayer servers & mobile porting) are complete, tested, and visually verified.
- Known issues: None.
- Not verified: Human live playtest of Impossible Bosses & 84 Ship Level Traits balance feel.
- Recommended next action: User playtests the completed PC single-player build on `claude/project-thread-3jk0w6` and adjusts any feel/balance numbers, or starts online server deployment (`P0-03`/`P10`/`P11-04..06`/`P12-03..04`) / mobile porting (`P9`/`P13`).
- Recommended model: User playtest next; then Gemini 4 Neon (High) / Claude Opus (High) alternating per bundle.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6` (local `AGENTS.md`/`CLAUDE.md` kept unstaged).

## 2026-12-14 — P8-09 rework (ship Lv.0..30 single-stat progression, level-up rewards & 14-ship mechanical upgrades) — Antigravity (Gemini 4 Neon, High)

- Objective: Rework ship level progression per user request: default `Lv.0`, raise exactly ONE playstyle-matched stat per level-up (instead of all stats at once), award small Coins & Nether Star Gems on every level-up plus Base Upgrade random tickets at milestone levels, and upgrade all 14 ships' level traits with tangible mechanical & ultimate upgrades (e.g., Phantom 4->5 dagger volley, Splitter 4->5 burst, bonus dash stamina cells, perk/ult upgrades).
- Completed:
  - **Lv.0..30 Single-Stat Rotation & Level-Up Rewards (`scripts/meta/meta_progression.gd`, `economy.gd`, `meta_profile.gd`, `chests.gd`, `achievements.gd`)**:
    - Changed ship starting level from `1` to `0` (`SHIP_MIN_LEVEL := 0`, `SHIP_MAX_LEVEL := 30`): `Lv.0` yields `0 SP` and empty stat mods (100% baseline/snapshot parity); `Lv.1..30` yields `1..30 SP` (`14 × 30 = 420 SP` exact match to skill tree).
    - Added `SHIP_STAT_ROTATION` (14 ships, each cycling 4..5 playstyle-tailored stats) and `level_stat_step(ship_id, lv)` so every level-up increases strictly ONE stat.
    - Added `level_up_reward(new_lv, pc_mode)`: every level-up grants `40 + 12*lv` Coins + `scale_gems(5 + int(lv/5)*3)` Gems; every 5th level (`Lv.5/10/15/20/25/30`) adds `+80` bonus Coins, `+10` base Gems, and **Base Upgrade Ticket (`+1`, `+2` at Lv.30)** directly inside `add_ship_xp()`.
  - **14-Ship Real Mechanical & Ultimate Upgrades (`scripts/meta/ship_traits.gd`, `run_state.gd`, `ultimates.gd`, `freeze.gd`, `synergy.gd`, `scripts/ships/*.gd`)**:
    - Reworked all 84 ship level traits (`Lv.5/10/15/20/25/30`) so every ship gets 3 real mechanical/ultimate upgrades (`Lv.5`, `Lv.15`, `Lv.30`) + 3 playstyle stat traits (`Lv.10`, `Lv.20`, `Lv.25`), including: Orion (+1 dash cell, Rewind wave +50% dmg/+1s seal, 50% start ult), Flare (+18% flame reach, ult +2.5s/+25%, 50% start ult +1 dash), Splitter (+25% perk, **4->5-shot burst**, ult +1.5s/+35%), Titan (**+1 dash cell**, -25% shield-break lock, fortress +1.5s/+300% cap), Swift (**+1 dash cell**, shatter 150%->210%, ult +1.5s & 50% start ult), Piercer (**+1 base pierce**, seeker +35%, ult +1.5s & +5% boss cut), Swarm (**+1 starting drone**, +30% perk/+20% drone rate, ult +2s/+100% charge), Lumen (+18% beam reach, -25% ramp/+20% perk, ult +2s/+35%), Mirror (+35% reflect, +1 dash & +0.15s parry, ult +1.5s & **+1 ghost disc**), Reaper (**field cap 10->12**, +4% execute line, **+1 red scythe & +2% boss cut**), Oracle (+25% slow zone, +30% perk/+20% ult, ult +35% & 50% start ult), Phantom (**+1 blink cell**, **4->5 dagger volley**, **ult 40->52 blinks & +25% dmg**), Graviton (+20% singularity radius, +25% velocity/+25% perk, black hole +1.5s/+100px/+35%), Spectre (**hack cap 5->6**, +25% perk/+20% grenade range, ult +2s/+40% burst).
  - **UI & Visual Verification (`scripts/ui/tab_hangar.gd`, `scripts/core/run.gd`)**:
    - Hangar now previews the exact next level's single stat gain, `+1 SP`, and Coin/Gem/Ticket rewards, plus `[기체 강화]`/`[궁 강화]`/`[마스터리]` tags in the traits list.
    - Run result screen Meta Reward strip displays ship level-up tickets when earned.
    - Visually verified updated hidden desktop captures (`validation/lobby_3_hangar.png`, `validation/lobby_6_hangar_traits.png`) on RTX 5070 Vulkan.
- Files changed: `scripts/combat/{freeze,synergy}.gd`, `scripts/core/{run,run_state,ultimates}.gd`, `scripts/meta/{achievements,chests,economy,meta_profile,meta_progression,ship_traits}.gd`, `scripts/ships/{flare,graviton,lumen,mirror,oracle,phantom,piercer,reaper,ship_module,spectre,splitter,swarm,swift,titan}.gd`, `scripts/ui/tab_hangar.gd`, `tests/{meta_system_test,ship_traits_test}.gd`, `docs/ai/{HANDOFF_LOG,PROJECT_STATE,TASKS,CURRENT_TASK}.*`.
- Tests performed:
  - Focused: `meta_system_test` 73/0, `ship_traits_test` 393/0 (live combat verification of Phantom 5-dagger/52-blink, Splitter 5-burst, Titan +1 dash & +1.5s fortress, Swarm +1 drone, Reaper 12 cap & +1 red scythe, Spectre 6 hack slots, Orion 50% start ult, Mirror +1 ghost disc), `lobby_ui_test` 22/0, `ship_branch_lint_test` 16/0, `start_upgrades_v2_test` 170/0, `reaper_test` 56/0, `graviton_test` 40/0, `swarm_test` 25/0.
  - Full headless regression `tests/run_all.sh -j 6 -t 360` (`validation/regress/20261214-153941`): **154 suites, 7,410 checks, 0 new failures** (only pre-existing `perf_boss_pixel_test`, `special_click_test`; `spectre_test` passed solo 66/0; `ship_snapshot_test` 129/0).
  - Hidden desktop render capture (`tests/lobby_capture.gd`, RTX 5070 Vulkan): `LOBBY_CAPTURE_OK`.
- Results: All 154 suites (0 new failures), ship-branch lint, snapshot parity (129/0), and visual captures pass cleanly.
- Known issues: None.
- Not verified: Human live playtest of the reworked Lv.0..30 single-stat curve, reward pacing, and mechanical trait upgrades.
- Recommended next action: User playtests the completed build on `claude/project-thread-3jk0w6` and shares balance/feel feedback, or starts online server deployment / mobile porting.
- Recommended model: User playtest next; then Gemini 4 Neon (High) / Claude Opus (High).
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6` (local `AGENTS.md`/`CLAUDE.md` kept unstaged).

## 2026-12-14 — P8-09 v2 (168 special upgrades on non-5 & 5-multiple levels, level-scaled diverse stats, solo gem/ad revive & MP direction) — Antigravity (Gemini 4 Neon, Medium)

- Objective: Expand ship level progression with non-multiple-of-5 special upgrades (avoiding stereotyped pure-defense rotations like Titan), scale single-stat gains upward with level, add solo-only death revive (10 gems / 1 free ad revive per run; blocked in Co-op & Versus), and record the user's confirmed future direction for Co-op & Versus.
- Completed:
  - **Level-Scaled Diversified Single Stats (`scripts/meta/meta_progression.gd`)**: Added `level_step_scale(lv) = 1.0 + 0.025 * (lv - 1)` (`1.00x` at Lv.1 -> `1.725x` at Lv.30) and diversified all 14 ships' `SHIP_STAT_ROTATION` so every ship blends offense, utility, and durability (e.g., Titan rotates `damage`, `hp`, `rate`, `shield`, `crit_dmg`).
  - **168 Special Level Upgrades (`scripts/meta/ship_traits.gd`, `scripts/combat/card_effects.gd`, `scripts/core/run_state.gd`)**: Added 6 non-multiple-of-5 special upgrades (`Lv.3, 8, 12, 18, 22, 27`) per ship alongside `Lv.5..30` (14 × 12 = 168 total), backed by 7 new combat hooks: `bonus_shots` (+1 main-gun shot), `close_dmg` (+% within 260px), `far_dmg` (+% at >=420px), `first_hit_dmg` (+% vs >=90% HP), `low_hp_dmg` (+% vs <=35% HP), `dash_atk` (+% atk for 2s after dash), and `kill_ult` (+ult on kill).
  - **Solo Death Revive (`scripts/meta/economy.gd`, `scripts/core/run_state.gd`, `scripts/core/run.gd`)**: Added `Economy.buy_revive()` (10 gems), `RunState.revive_offered` / `revive_from_death("gem"|"ad")` (full HP/shield + hostile clear + 2.0s invuln + meteor shove; 1 ad revive per solo run; strictly disabled in Co-op & Versus), and the solo revive modal in `run.gd`.
  - **Hangar UI & MP Direction (`scripts/ui/tab_hangar.gd`, `docs/ai/VERSUS_COOP_D7_20261213.md`)**: Made the 12-item special upgrade list scrollable with cyan/green distinction, added next-level special unlock preview, visually verified via `lobby_6_hangar_traits.png`, and recorded the user's future Co-op (timed auto-revive) & Versus (no time limit, escalating enemy pressure, post-win continue) direction in `VERSUS_COOP_D7_20261213.md`.
- Files changed: `scripts/combat/card_effects.gd`, `scripts/core/{run,run_state}.gd`, `scripts/meta/{economy,meta_progression,ship_traits}.gd`, `scripts/ui/tab_hangar.gd`, `tests/{meta_system_test,ship_traits_test}.gd`, `docs/ai/{VERSUS_COOP_D7_20261213,PROJECT_STATE,TASKS,HANDOFF_LOG}.md`, `docs/ai/CURRENT_TASK.json`.
- Tests performed:
  - Focused: `meta_system_test` 84/0, `ship_traits_test` 749/0, `lobby_ui_test` 22/0, `death_sequence_test` 58/0, `ui_input_gate_test` 119/0, `ship_branch_lint_test` 16/0.
  - Full headless regression `tests/run_all.sh -j 6 -t 360` (`validation/regress/20261214-160705`): **154 suites, 7,777 checks, 0 new failures, 0 flaky** (only pre-existing `perf_boss_pixel_test`, `special_click_test`; `ship_snapshot_test` 129/0).
  - Hidden desktop render capture (`tests/lobby_capture.gd`, RTX 5070 Vulkan): `LOBBY_CAPTURE_OK`.
- Results: All automated tests, snapshot parity, and hidden visual captures pass cleanly.
- Known issues: None.
- Not verified: Human live playtest of the 168 special upgrades, level-scaled stat curve, and solo continue prompt flow.
- Recommended next action: User playtests the build on `claude/project-thread-3jk0w6` and adjusts balance/feel as needed, or begins online server deployment / mobile porting.
- Recommended model: Gemini 4 Neon (Medium) for balance tweaks/UI adjustments; Claude Opus (High) for online server or major new architecture.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6` (local `AGENTS.md`/`CLAUDE.md` kept unstaged).

## 2026-12-14 — P8-09 v3 (bespoke 14-ship strength special upgrades, zero close/far overlap, Funplay MCP live check) — Antigravity (Gemini 4 Neon, High)

- Objective: Redesign all 168 ship level special upgrades (`14 ships x 12 levels`) per user feedback so every ship amplifies its own signature mechanics with zero awkward mismatches (remove Flare `bonus_shots`, remove Titan `dash_atk`, forbid any ship from holding both `close_dmg` and `far_dmg`, and give Titan ramming damage + shield-ult counterplay alongside close-range & extra-shot firepower).
- Completed:
  - **Bespoke 14-Ship Special Upgrade Table (`scripts/meta/ship_traits.gd`)**:
    - Enforced zero `close_dmg + far_dmg` overlap on every ship, zero `bonus_shots` on Flare, zero `dash_atk` on Titan.
    - Wired bespoke mechanics into `card_effects.gd`, `ship_kits.gd`, `ultimates.gd`, `run_state.gd`, `synergy.gd`, and 11 ship modules (`flare`, `titan`, `swift`, `swarm`, `lumen`, `mirror`, `reaper`, `oracle`, `phantom`, `graviton`, `spectre`):
      - Orion (focus wait 3s->2s, focus atk +15%, post-rewind 2s 50% guard), Flare (flame cone +30%, burning target +20%, burn duration +1.5s, base flame +20%), Splitter (ult bolts 3->4), Titan (ramming dmg +50%/+60%, shield absorb -> +4 ult, +1 main shot, close +16%), Swift (chilled/frozen target +18%, shatter up to 250%), Piercer (+2 pierce total, velocity +30%, far +40%), Swarm (drone rate +15%/+20%, 5 starting drones, summon scale +25%), Lumen (ramp max +30%, burning target +20%, pure long-range), Mirror (disc size +22%, +1 base disc, disc speed +25%, reflect +75%, pure close-range), Reaper (bleed +35%, recall dmg +40%, execute 17%), Oracle (slow zone +12% slow), Phantom (dagger bounces 3->4, bounce retention 75%->95%), Graviton (singularity time +0.5s, collapse burst +35%, tick DPS +30%, pure long-range), Spectre (hack duration +25%, hack release burst +30%, pure long-range).
  - **Verification**:
    - Live Funplay MCP `get_project_info` & `get_script_errors(res://scripts)`: **170 scripts checked, 0 errors**.
    - Focused suites: `ship_traits_test` **781/0** (enforces zero close+far overlap, zero Flare `bonus_shots`, zero Titan `dash_atk`, and tests every bespoke combat hook live), `meta_system_test` **84/0**, `ship_branch_lint_test` **16/0**, `start_upgrades_v2_test` **170/0**, `reaper_test` 56/0, `graviton_test` 40/0, `swarm_test` 25/0, `mirror_test` 20/0, `phantom_test` 47/0.
    - Full headless regression `tests/run_all.sh -j 6 -t 360` (`validation/regress/20261214-165202`): **154 suites, 7,809 checks, 0 new failures** (pre-existing `perf_boss_pixel_test`, `special_click_test`; `ship_sim_test` passed solo 44/0; `theme_render_test` passed solo 63/0; `ship_snapshot_test` 129/0).
    - Hidden Vulkan capture (`tests/lobby_capture.gd`): `LOBBY_CAPTURE_OK`, verified updated `lobby_6_hangar_traits.png`.
- Files changed: `scripts/combat/{card_effects,synergy}.gd`, `scripts/core/{run_state,ship_kits,ultimates}.gd`, `scripts/meta/ship_traits.gd`, `scripts/ships/{flare,graviton,lumen,mirror,oracle,phantom,reaper,spectre,swarm,swift,titan}.gd`, `tests/ship_traits_test.gd`, `docs/ai/{PROJECT_STATE,TASKS,HANDOFF_LOG}.md`, `docs/ai/CURRENT_TASK.json`.
- Known issues: None.
- Not verified: Human live playtest of the bespoke 14-ship progression feel.
- Recommended next action: User playtests the build on `claude/project-thread-3jk0w6` and shares balance/feel feedback, or starts next feature/MP/mobile step.
- Recommended model: Gemini 4 Neon (Medium) for tuning/UI tweaks; Gemini 4 Neon (High) for multi-file feature work.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6` (local `AGENTS.md`/`CLAUDE.md` kept unstaged).

---

## 2026-12-14 — META-OVERHAUL-V2 + 3-NEW-SHIPS + LIVE-BUGFIXES — Antigravity Gemini 4 Neon

- Objective: Execute the user-approved `meta_overhaul_plan.md` plus all live playtest bugfixes, QoL upgrades, cosmetic/social shells, and 3 brand-new ships (`nova_core`, `valkyrie`, `eclipse`, deferring their start upgrades & bespoke perks per user request) continuously through full verification.
- Completed:
  - **Batch 1 (Live Playtest Bugs & QoL)**: Fixed `Lv.0` start upgrade lock (`UNLOCK_LEVELS=[0,0,0,10,20]`), Orion starting HP (`195/195` at sortie start via `apply_ship`), giant co-op wingman bullets (`radius <= 5.0`), TestZone Reaper RMB recall, 1% VolumeBar precision & fractional segment rendering, 2-slot keybinds + Mouse 4/5/Wheel + per-action & full reset, all-time pause Codex, in-run abort on all pause tabs & light pause, Lumen ultimate width `26 -> 44`, FPS/Co-op HUD overlap fix.
  - **Batch 2 (Economy, Milestones, System Menu `≡`, Shop Deals, Card Hooks)**: Rebalanced coin rate (`38/m`, Coin ships `1500C/120★`, Gem ships `600★`, Gem-ship-only 400★/₩1,990 flash deal), 3-node difficulty milestone tracks (`mid_boss -> final_boss -> 1,000,000`), Easy Mid/Final free coin-ship vouchers, Special Deals & Passes (Starter `180★/₩1,990`, 3x Speed `450★/₩4,900` synced to Skill Tree, 2x Coins all modes `750★/₩7,900`, All Ships `1,000★/₩9,900`, Ad-Free hidden on PC), Mailbox & Patch Notes inside rounded `≡` System Menu, Hangar full `Lv.1~30` growth table, per-draw Destruction Shield toggle & in-game `×1/×2/×3` speed toggle.
  - **Batch 3 (5×5 Adjacent-Unlock Base Upgrade Grid)**: 25-tile 5×5 matrix (`base_upgrades.gd`, `tab_base_upgrades.gd`), center `#13 atk` starts Red Lv.1, 4-dir orthogonal Orange frontier rules for both random draw and inline targeted Gem buy, full-tile hover tooltips (`MOUSE_FILTER_IGNORE`), level-scaled increments (`+8%/lv`), Tile `#3` exclusively unlocks & levels `nova_core` (combat XP locked in `meta_progression.gd`).
  - **Batch 4 (76-Node Interactive Constellation Skill Tree)**: 4 radiating branches (72 SP nodes + 4 permanent branch-end 60★ Gem capstones), custom `_draw()` neon edges, drag-pan/wheel-zoom, elemental masteries, 2x/3x speed (3x auto-synced with shop pass), 4 level-up cards, 4 special cards, no common cards, upgradeable per-draw destroy shield (Lv.1..3), 5 presets & 10★ SP reset.
  - **Batch 5 (Themes, Profile, Season Pass, Codex, Chat/Social)**: 10 UI themes including `christmas_eve` full-screen falling snow (`theme_atmosphere.gd`) + live preview + 3D Ship Skin Box placeholder, Player Profile modal (lifetime stats, Overwatch-Drive-style gradient nameplates, profile cards), 20-tier Season Pass (Free + 350★ Premium), Lobby Codex modal, collapsible Global Lobby Chat & In-Game Co-op/Versus Chat (`chat_box.gd`), Friends & Party modal (`modal_social.gd`).
  - **Batch 6 (3 New Ships & Rebalanced Achievements)**: Added `nova_core` (hold-charge/smart-auto penetrating laser, full-charge bullet interception, still haste, 3s shrinking ult + 1% inverse-distance ticks + inward pull + 1s blackout + nuke + no-dash/hit-cancel), `valkyrie` (low HP high armor -28% DR, 180° axe cleave, 4 enemy marks/axes, max 8 player axes, aim-assist crit throw, 3s fast-cycle ult), `eclipse` (instant Light↔Dark toggle + 0.5s lock + 3s ramp + dynamic bullet acceleration, Light 0.2s trail + burn, Dark 3-target S-curve piercing shots, cross-mark U-turn & 3-chain combos, 4s extending Eclipse ult w/ persistent chaining zones). Rebalanced achievements: Reaper 10,000 kills, Valkyrie Normal+ Mid Boss, Oracle Normal+ Final Boss, Eclipse Impossible Final Boss. Recorded online host-migration, all-players pause, MMR matchmaking, and 3D skin tier rules in `docs/ai/VERSUS_COOP_D7_20261213.md`.
- Tests performed: Funplay `get_script_errors(res://scripts)` = 183/0; hidden Vulkan captures (`tests/lobby_capture.gd` visually inspected across Battle, 5×5 Grid, 76-node Skill Tree, Shop); full regression across 155 suites + focused re-verification (`new_ships_and_meta_v2_test` 33/0, `meta_system_test` 94/0, `ship_roster_test` 427/0, `perk_sets_test` 824/0, `ship_traits_test` 781/0, `start_upgrades_v2_test` 170/0, `ship_branch_lint_test` 16/0, `lobby_ui_test` 22/0, `ui_input_gate_test` 119/0, `operational_ui_test` 94/0, `sound_death_test` 19/0, `lumen_test` 25/0, `ultimates_test` 29/0, `multi_pilot_test` 47/0, `lite_coat_test` 34/0, `spectre_test` 66/0, `ship_snapshot_test` updated & verified).
- Known issues: Only pre-existing `perf_boss_pixel_test.gd` and `special_click_test.gd` remain as known headless/perf failures.
- Not verified: Human live playtest feel of `nova_core`, `valkyrie`, `eclipse` and economy pacing.
- Recommended next action: User playtests the 3 new ships, 5×5 grid, 76-node skill tree, Christmas theme, and shop pacing, then approves bespoke Start Upgrades & Perks for `nova_core`, `valkyrie`, and `eclipse`.
- Recommended model: Gemini 4 Neon (Medium/High).

## 2026-12-14 — WORKSHOP-ROOMBROWSER-QOL — Antigravity Gemini 4 Neon (Medium)

- Objective: Implement keybind conflict warnings without auto-swap, tiered mobile IAP gem packs with increasing bonus %, Overwatch Workshop-style custom mode (base mode solo/coop/versus, stat multipliers, custom clickable HUD buttons, ECA rules, STW1 code export/import), and public/unlisted multiplayer room browser shell across Custom/Versus/Co-op.
- Completed:
  - `scripts/core/app.gd` & `scripts/ui/controls_settings.gd`: Removed cross-action key auto-swap, added `key_conflicts()`, and rendered live duplicate warning banner & red highlights.
  - `scripts/meta/daily_shop.gd` & `scripts/ui/tab_shop.gd`: Added 6-tier `MOBILE_GEM_PACKS` (₩1,500 100★ up to ₩99,000 6,600+3,630★ +55%) with PC-only guard and mobile shop UI.
  - `scripts/meta/workshop.gd`, `scripts/ui/modal_workshop.gd`, `scripts/core/run.gd`: Built full sandboxed Workshop engine, editor modal, and live in-run execution (global multipliers, event/periodic ECA rules, clickable custom HUD action buttons with cooldowns, STW1 Base64 code sharing).
  - `scripts/ui/modal_room_browser.gd`, `scripts/ui/main_menu.gd`, `scripts/ui/versus_setup.gd`, `scripts/ui/coop_setup.gd`: Wired Public/Unlisted Room Browser into Custom, Versus, and Co-op flows.
- Files changed: `scripts/core/app.gd`, `scripts/ui/controls_settings.gd`, `scripts/meta/daily_shop.gd`, `scripts/ui/tab_shop.gd`, `scripts/meta/workshop.gd`, `scripts/ui/modal_workshop.gd`, `scripts/ui/modal_room_browser.gd`, `scripts/ui/main_menu.gd`, `scripts/ui/versus_setup.gd`, `scripts/ui/coop_setup.gd`, `scripts/core/run.gd`, `tests/workshop_and_qol_test.gd`, `tests/move_keys_test.gd`, `docs/ai/*`.
- Tests performed: `workshop_and_qol_test.gd`, `move_keys_test.gd`, `lobby_ui_test.gd`, `meta_system_test.gd`, `ship_branch_lint_test.gd`, Funplay `get_script_errors(res://scripts)`.
- Results: `workshop_and_qol_test` ALL PASS, `move_keys_test` 5/0, `lobby_ui_test` 22/0, `meta_system_test` 94/0, `ship_branch_lint_test` 16/0, Funplay `get_script_errors` 0 non-worktree errors across 183 scripts.
- Known issues: None new.
- Not verified: Full `tests/run_all.sh` sweep and real online backend (deferred per user).
- Recommended next action: User approval of 4 ship renames (Reaper/Phantom/Spectre/Valkyrie) and Start Upgrades + Perks + Level Traits design for `nova_core`, `valkyrie`, and `eclipse`, then implement in code.
- Recommended model: Gemini 4 Neon (High) for implementing the 3 new ships' 15 start upgrades + 12 perks + 36 level traits; Medium for simple ship display-name renames.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6`.

## 2026-12-14 — RENAMES-NEW3-PERKS-TRAITS — Antigravity Gemini 4 Neon (High)

- Objective: Apply approved ship renames (팬텀 -> 제피르, 스펙터 -> 오버라이드; keep 리퍼 & 발키리), implement all 12 bespoke perks (Tier 20 A/B + Tier 30 A weapon variant + Tier 30 B 120s revive) and all 36 level special upgrades (Lv.3..30) for `nova_core`, `valkyrie`, and `eclipse`, while deferring their Start Upgrades 1..5 for rebalanced user approval.
- Completed:
  - `scripts/core/ships.gd`: Updated display names for `phantom` ("제피르") and `spectre` ("오버라이드") while preserving internal IDs.
  - `scripts/combat/synergy.gd` + `scripts/ships/{nova_core,valkyrie,eclipse}.gd`: Implemented 12 bespoke perks including 3 Tier-30 B 120s revives (`perk_nova_core_30b` 항성 재점화, `perk_valkyrie_30b` 발할라의 서약, `perk_eclipse_30b` 황혼의 장막) wired through `save_from_death()` + `s._revived()`.
  - `scripts/meta/ship_traits.gd` + ship modules: Added 36 bespoke level special upgrades (total 204 across all 17 ships) with live combat hooks (`s.meta_trait(...)`).
  - Updated `tests/revive_rules_test.gd` (all 17 ships), `tests/ship_traits_test.gd` (204 traits), and `tests/new_ships_and_meta_v2_test.gd` (renames + Tier 30 A weapon variants).
- Files changed: `scripts/core/ships.gd`, `scripts/combat/synergy.gd`, `scripts/meta/ship_traits.gd`, `scripts/ships/nova_core.gd`, `scripts/ships/valkyrie.gd`, `scripts/ships/eclipse.gd`, `tests/revive_rules_test.gd`, `tests/ship_traits_test.gd`, `tests/new_ships_and_meta_v2_test.gd`, `docs/ai/*`.
- Tests performed: `revive_rules_test.gd`, `perk_sets_test.gd`, `ship_traits_test.gd`, `new_ships_and_meta_v2_test.gd`, `ship_roster_test.gd`, `meta_system_test.gd`, `codex_book_test.gd`, `phantom_test.gd`, `spectre_test.gd`, `ship_branch_lint_test.gd`, Funplay `get_script_errors(res://scripts)`.
- Results: All 10 suites 100% PASS (0 failures, 0 script errors across 183 scripts).
- Known issues: None.
- Not verified: Start Upgrades 1..5 for `nova_core`, `valkyrie`, `eclipse` (intentionally deferred pending user review of rebalanced proposal).
- Recommended next action: User approval of rebalanced Start Upgrades 1..5 for `nova_core`, `valkyrie`, `eclipse`, then implement them in `start_upgrades.gd` and the 3 ship modules.
- Recommended model: Gemini 4 Neon (High) for implementing the 15 Start Upgrades with full combat mechanics & tests.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6`.

## 2026-12-14 — NEW3-START-UPGRADES-15 — Antigravity Gemini 4 Neon (High)

- Objective: Implement all 15 user-approved Start Upgrades (1..5 each) for `nova_core`, `valkyrie`, and `eclipse`, plus Valkyrie base rework (HP 60, shield-active -30% DR, no-CD orbiting-axe-consuming throw, pierce exclusion), Eclipse base trail rebalance (10% -> 20% with SU2), `perk_eclipse_30a` deduplication, and `BossFlow.begin` pre-boss auto-detonation hook (excluding dimensional rusher kind 26).
- Completed:
  - `scripts/core/ships.gd`: Valkyrie base HP set to 60 (`hp: -40.0`) and updated description.
  - `scripts/core/start_upgrades.gd`: Registered all 15 Start Upgrades across `nova_core`, `valkyrie`, and `eclipse` (85 total across 17 ships).
  - `scripts/ships/ship_module.gd` & `scripts/combat/boss_flow.gd`: Added generic `on_boss_spawning(kind)` hook called right before real mid/final bosses (`13`/`14`) spawn, never for dimensional rusher (`26`).
  - `scripts/ships/nova_core.gd`, `scripts/ships/valkyrie.gd`, `scripts/ships/eclipse.gd`, `scripts/combat/synergy.gd`: Implemented all 15 Start Upgrades + Valkyrie base rework + Eclipse base trail & `perk_eclipse_30a` updates.
  - `tests/new_ships_and_meta_v2_test.gd` & `tests/start_upgrades_v2_test.gd`: Expanded coverage to all 17 ships and all 15 new start upgrades.
- Files changed: `scripts/core/ships.gd`, `scripts/core/start_upgrades.gd`, `scripts/combat/synergy.gd`, `scripts/ships/ship_module.gd`, `scripts/combat/boss_flow.gd`, `scripts/ships/nova_core.gd`, `scripts/ships/valkyrie.gd`, `scripts/ships/eclipse.gd`, `tests/new_ships_and_meta_v2_test.gd`, `tests/start_upgrades_v2_test.gd`, `docs/ai/*`.
- Tests performed: `new_ships_and_meta_v2_test.gd`, `start_upgrades_v2_test.gd`, `start_upgrades_test.gd`, `revive_rules_test.gd`, `perk_sets_test.gd`, `ship_traits_test.gd`, `ship_roster_test.gd`, `ship_branch_lint_test.gd`, Funplay `get_script_errors(res://scripts)`.
- Results: All 8 suites 100% PASS (`new_ships_and_meta_v2` 67/0, `start_upgrades_v2` 194/0, `start_upgrades` 75/0, `revive_rules` 162/0, `perk_sets` 824/0, `ship_traits` 940/0, `ship_roster` 442/0, `ship_branch_lint` 16/0), Funplay `get_script_errors` 0 errors across 183 scripts.
- Known issues: None.
- Not verified: Live playtest feel check by user.
- Recommended next action: User playtest of all 3 new ships' start upgrades/perks/traits, or move to next priority (e.g. online multiplayer backend, 3D ship conversion, or audio/BGM pass).
- Recommended model: Gemini 4 Neon (Medium) for tuning/polish/UI tweaks; High for 3D ship pipeline or online server architecture.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6`.

## 2026-12-15 — BGM-MP-RULES-CPP-SCAFFOLD — Antigravity Gemini 4 Neon (High)

- Objective: Upgrade BGM with 4 new tracks & MusicDirector routing (plus Lyria 3.5 script), implement new Versus/Co-op rules (no time limit + escalation + continue-after-win; 12s auto-revive + multi-human pause gating + host migration), and create a clean Godot 4.6 C++ GDExtension optimization scaffold + GDScript bridge + Claude blueprint.
- Completed:
  - BGM: Synthesized 4 seamless stereo WAV tracks (`assets/audio/music-{lobby,christmas,versus,boss_impossible}.wav` via `tools/synth_bgm_tracks.py`), added `tools/generate_lyria_bgm.ps1`, wired `scripts/core/music_director.gd` & `scripts/ui/main_menu.gd`.
  - Versus Rules: `scripts/mp/versus_rules.gd`, `scripts/mp/versus_match.gd`, `scripts/ui/versus_hud.gd`, `scripts/ui/versus_setup.gd`, `scripts/core/run_state.gd` — default `time_limit=0.0`, post-60s HP/damage/spawn escalation, decisive `"elimination"` win, and `"계속 이어하기 (솔로 생존)"` button.
  - Co-op Rules: `scripts/mp/coop_rules.gd`, `scripts/mp/pilot_state.gd`, `scripts/core/run_state.gd`, `scripts/ui/coop_setup.gd` — 12.0s automatic timed revive alongside 2.5s proximity revive, `can_pause()` multi-human pause gate, and `migrate_host()` disconnect resilience.
  - C++ GDExtension Scaffold: `native/stellaria_fast/` (`SConstruct`, `stellaria_fast.gdextension.template`, `src/register_types.{h,cpp}`, `src/combat_accel.{h,cpp}`), `scripts/core/native_accel.gd` graceful bridge, `docs/ai/CPP_OPTIMIZATION_BLUEPRINT.md` for Claude handoff.
- Files changed: `assets/audio/music-{lobby,christmas,versus,boss_impossible}.wav`, `tools/synth_bgm_tracks.py`, `tools/generate_lyria_bgm.ps1`, `scripts/core/music_director.gd`, `scripts/ui/main_menu.gd`, `scripts/mp/versus_rules.gd`, `scripts/mp/versus_match.gd`, `scripts/ui/versus_hud.gd`, `scripts/ui/versus_setup.gd`, `scripts/mp/coop_rules.gd`, `scripts/mp/pilot_state.gd`, `scripts/core/run_state.gd`, `scripts/ui/coop_setup.gd`, `scripts/core/native_accel.gd`, `native/stellaria_fast/*`, `docs/ai/CPP_OPTIMIZATION_BLUEPRINT.md`, `tests/bgm_mp_native_test.gd`, `docs/ai/*`.
- Tests performed: `bgm_mp_native_test.gd`, `versus_test.gd`, `versus_ui_test.gd`, `coop_test.gd`, `coop_match_test.gd`, `multi_pilot_test.gd`, `lobby_ui_test.gd`, `ship_branch_lint_test.gd`, Funplay `get_script_errors(res://scripts)`.
- Results: Funplay 183/0 errors; see test results in commit summary.
- Known issues: None.
- Not verified: Compiling C++ DLL (intentionally left as clean scaffold for Claude + `godot-cpp` 4.6 build) and Lyria 3.5 API generation (requires `GEMINI_API_KEY`).
- Recommended next action: Claude handoff for visual design polish, full verification sweep, and optional C++ GDExtension compilation (`docs/ai/CPP_OPTIMIZATION_BLUEPRINT.md`).
- Recommended model: Claude Opus (for design/verification/C++ hot-path migration) or Gemini 4 Neon (Medium) for quick tweaks.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6`.


## 2026-12-15 — PLAYTEST-FIXES-THEME-CODEX-PROFILE-VALKYRIE — Antigravity Gemini 4 Neon (Medium)

- Objective: Resolve user playtest crashes and UI/gameplay feedback: full-tab live UI theme preview with auto-reset on tab leave and bespoke animated atmospheres per tier, fix lobby Codex crashes and rebuild on in-game `CodexBook`, add Drive Nameplate & Profile Card live preview to `ModalProfile`, tighten Valkyrie basic cleave range and boost base damage, verify sortie launch stability, and measure ship Lv.0->Lv.30 grind time.
- Completed:
  - Live UI Theme Preview & Bespoke Atmospheres: `scripts/meta/daily_shop.gd`, `scripts/ui/lobby_theme.gd`, `scripts/ui/theme_atmosphere.gd`, `scripts/ui/tab_shop.gd`, `scripts/ui/main_menu.gd` — live full-lobby theme preview via `LobbyTheme.preview_theme_id` (including Christmas BGM preview), auto-reset on leaving Shop tab or theme subtab, fixed 86px top preview strip overlap, and 8 distinct animated atmospheres (`snow` with string lights & hills, `aurora`, `solar`, `matrix`, `frost`, `petals`, `crimson`, `royal`) while keeping budget themes color-only.
  - Lobby Codex Crash Fix & `CodexBook` Rebuild: `scripts/ui/modal_codex.gd` — removed null-state `Info.tab_lines` & nonexistent `ship.color` crashes; rebuilt on actual in-game `CodexBook` (`METEORS`, `CARDS`, `BUFFS`) plus a matching two-pane 17-ship Upgrade Codex tab.
  - Profile Cosmetic Live Preview: `scripts/meta/player_profile.gd` (`styled_name_for`), `scripts/ui/modal_profile.gd` — live top banner mix-and-match preview (`미리보기` / `미리보기 해제`) plus inline Drive gradient and card swatches.
  - Valkyrie Cleave Tuning: `scripts/ships/valkyrie.gd`, `scripts/core/start_upgrades.gd` — `CLEAVE_RANGE` `215 -> 128px`, `CLEAVE_DMG` `1.45 -> 1.95`, `su_valkyrie_twin` `1.10+1.10 -> 1.35+1.35`.
  - Regression Tests: `tests/new_ships_and_meta_v2_test.gd` — updated Valkyrie distances and added regression checks for `LobbyTheme.preview_theme_id`, `ModalCodex` all 4 tabs, and `ModalProfile` preview.
- Files changed: `scripts/meta/daily_shop.gd`, `scripts/meta/player_profile.gd`, `scripts/ships/valkyrie.gd`, `scripts/core/start_upgrades.gd`, `scripts/ui/lobby_theme.gd`, `scripts/ui/theme_atmosphere.gd`, `scripts/ui/tab_shop.gd`, `scripts/ui/main_menu.gd`, `scripts/ui/modal_codex.gd`, `scripts/ui/modal_profile.gd`, `tests/new_ships_and_meta_v2_test.gd`, `docs/ai/*`.
- Tests performed: Funplay `get_script_errors(res://scripts)`, `new_ships_and_meta_v2_test.gd`, `lobby_ui_test.gd`, `codex_book_test.gd`, `meta_system_test.gd`, `start_upgrades_v2_test.gd`, `ship_branch_lint_test.gd`, plus headless `scenes/main.tscn` & `scenes/run.tscn` launch smoke check across Orion/Valkyrie/Nova Core/Eclipse.
- Results: Funplay 187/0 errors; `new_ships_and_meta_v2_test` 73/0, `lobby_ui_test` 22/0, `codex_book_test` 37/0, `meta_system_test` 94/0, `start_upgrades_v2_test` 194/0, `ship_branch_lint_test` 16/0; sortie smoke check PASS.
- Known issues: None.
- Not verified: Visual live playtest by user on desktop.
- Recommended next action: User playtest of updated lobby previews, CodexBook modal, Profile previews, Valkyrie melee feel, and decision on whether to adjust ship Lv.0->Lv.30 XP curve; then Claude handoff for visual polish/C++ GDExtension build.
- Recommended model: Claude Opus (for visual design polish, full verification, C++ hot-path migration) or Gemini 4 Neon (Medium) for XP/balance tweaks.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6`.


## 2026-12-15 — LOBBY-CODEX-PANELVIEW-UNIFY — Antigravity Gemini 4 Neon (Medium)

- Objective: Replace the custom lobby codex wrapper with the exact in-game `PanelView` + `PanelBackdrop` + `PanelHeading` + `CodexBook` system (adding `Info.SHIPS` directly into `CodexBook`), and fix opaque `NebulaBackdrop` hiding theme background colors during live theme preview.
- Completed:
  - `scripts/ui/info_panel.gd`, `scripts/ui/codex_book.gd`, `scripts/ui/panel_view.gd`, `scripts/ui/modal_codex.gd`: Added `Info.SHIPS` ("기체 업그레이드") and `CodexBook._ship_page()` natively; reduced `modal_codex.gd` to a thin host directly running `PanelView.fill()` with `PanelBackdrop`, `PanelHeading`, `PanelTabs`, `CodexBook`, and ESC / Left / Right navigation.
  - `scripts/ui/main_menu.gd`: Stored `_nebula` reference and applied theme-aware `_apply_nebula_tint(pal)` so previewed/equipped theme backgrounds and animated atmospheres are immediately visible across the entire screen.
- Files changed: `scripts/ui/info_panel.gd`, `scripts/ui/codex_book.gd`, `scripts/ui/panel_view.gd`, `scripts/ui/modal_codex.gd`, `scripts/ui/main_menu.gd`, `tests/new_ships_and_meta_v2_test.gd`, `docs/ai/*`.
- Tests performed: Funplay `get_script_errors(res://scripts)`, `new_ships_and_meta_v2_test.gd`, `codex_book_test.gd`, `lobby_ui_test.gd`, `operational_ui_test.gd`, `ui_input_gate_test.gd`, `ship_branch_lint_test.gd`.
- Results: Funplay 187/0 errors; all 6 suites PASS.
- Known issues: None.
- Not verified: Live visual check by user in Godot desktop window.
- Recommended next action: User visual verification of unified PanelView lobby codex & tinted theme preview; clarify if any other prompt item remains unaddressed.
- Recommended model: Gemini 4 Neon (Medium) for quick tweaks; Claude Opus (High) for visual design polish, full verification, and C++ GDExtension build.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6`.


## 2026-12-15 — PLAYTEST-BALANCE-VALKYRIE-ECLIPSE-SUPERNOVA-CARDS — Antigravity Gemini 4 Neon (Medium)

- Objective: Apply user's hands-on playtest feedback across Valkyrie, Eclipse Dark mode, Nova Core -> Supernova rename & rebalance, `fire_spread` cap 1, rotating satellite buff, and removing card auto-pick timeout.
- Completed:
  - Valkyrie (`scripts/ships/valkyrie.gd`, `scripts/ships/ship_module.gd`, `scripts/core/run.gd`): Added `KIT.excluded_effects`; slowed base player orbit (`2.6 rad/s`) with continuous per-axe collision; enlarged player axes during Ult (`1.55x`, 34px hit / 40px block); added `ship_action_held` for hold-RMB auto-throw; auto-aim nearest living enemy when RMB isn't near an enemy; reworked enemy-attached orbiting axes to scale radius with meteor size (`r + max(24, 0.45r)`), spin fast (`5.4 rad/s`), skip damaging host, and generously slash nearby other enemies (28px hit, 0.72x dmg).
  - Eclipse (`scripts/ships/eclipse.gd`): Added `KIT.excluded_effects`; kept Light untouched; buffed Dark mode (`DARK_DMG 0.85->1.35`, `DARK_RATE 1.45->1.75`, `DARK_BASE_SPEED 560->660`, `DARK_COMBO_BONUS 1.60->1.85`, `RAMP_MIN 0.38->0.55`, hitbox `10->16px`, added 68px 45% AoE dark pulse, and allowed multiple Dark shots to focus onto a single target on distinct curved arcs when fewer enemies exist).
  - Supernova (`scripts/ships/nova_core.gd`, `scripts/core/ships.gd`, `scripts/core/ultimates.gd`, `scripts/core/ship_kits.gd`, `scripts/core/start_upgrades.gd`, `scripts/meta/base_upgrades.gd`, `scripts/ui/tab_base_upgrades.gd`, `scripts/meta/mailbox.gd`): Renamed display name to `슈퍼노바`; excluded `pierce` via `KIT.excluded_effects`; tuned base damage (`4.80->4.15`); slowed ult charge rate 100% (`0.85->0.425`); nerfed SU2 intercept ult gain (`0.8%->0.5%`); changed shrink timer to `5.0s` (SU5 `2.5s`) and boosted supernova nuke (`24x atk + 35%/10% max HP`).
  - Cards & UX (`data/source_catalog.json`, `scripts/combat/card_effects.gd`, `scripts/combat/world.gd`, `scripts/core/run.gd`): Capped `fire_spread` legendary card to `1`; buffed rotating satellites (`ORBIT_HIT 3.5`, `ORBIT_GAP 0.35`, `ORBIT_SPEED 3.8`, `ORBIT_HIT_R 22`, plus hostile bullet interception); disabled card auto-pick timeout (`CARD_AUTO_PICK_ENABLED = false`).
- Files changed: `scripts/ships/{ship_module,valkyrie,eclipse,nova_core}.gd`, `scripts/core/{ships,ultimates,ship_kits,start_upgrades,run}.gd`, `scripts/combat/{card_effects,world}.gd`, `scripts/meta/{base_upgrades,mailbox}.gd`, `scripts/ui/tab_base_upgrades.gd`, `data/source_catalog.json`, `tests/{auto_pick_test,new_ships_and_meta_v2_test}.gd`, `docs/ai/*`.
- Tests performed: Funplay `get_script_errors(res://scripts)`, `new_ships_and_meta_v2_test`, `auto_pick_test`, `card_effects_test`, `start_upgrades_v2_test`, `ship_roster_test`, `ship_branch_lint_test`, `codex_book_test`, `meta_system_test`.
- Results: Funplay 187/0 errors; all 8 suites verified.
- Known issues: `shrapnel` (성간 파편탄) intentionally left un-nerfed pending user choice among concrete nerf options presented in report.
- Not verified: Live playtest feel by user.
- Recommended next action: User chooses `성간 파편탄` nerf option and playtests reworked Valkyrie/Eclipse/Supernova.
- Recommended model: Gemini 4 Neon (Medium) for `성간 파편탄` nerf/tuning; Claude Opus (High) for visual design polish, full verification, and C++ GDExtension build.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6`.


## 2026-12-15 — SPECIAL-UPGRADE-ODDS-REBALANCE — Antigravity Gemini 4 Neon (Medium)

- Objective: Rebalance the Special Card `강화` (`special_upgrade`) odds so low tiers nearly always upgrade with frequent 대성공 (+2 tiers), break rates are reduced across all tiers, and Legendary -> Mythic -> Divine chained chance lands at ~10%.
- Completed:
  - `scripts/core/run_state.gd`: Updated `UPGRADE_ODDS` (`95/5/0`, `90/8/2`, `78/17/5`, `60/32/8`, `40/48/12`, `25/60/15` -> `0.40 * 0.25 = 10.0%` Legendary->Divine) and added tier-scaled `UPGRADE_DOUBLE_BY_TIER` (`[0.35, 0.25, 0.15, 0.08, 0.0, 0.0]`) + `upgrade_double(tier)`.
  - `scripts/core/run.gd` & `scripts/ui/card_text.gd`: Updated live hover tooltip and codex/term explanation to display exact per-tier success, break, and 대성공 rates.
  - `tests/special_core_test.gd`: Updated Monte Carlo 대성공 check to read `s.upgrade_double(tier)`.
- Files changed: `scripts/core/run_state.gd`, `scripts/core/run.gd`, `scripts/ui/card_text.gd`, `tests/special_core_test.gd`, `docs/ai/*`.
- Tests performed: Funplay `get_script_errors(res://scripts)`, `special_core_test.gd`, `upgrade_fallback_test.gd`, `lift_fx_test.gd`, `codex_terms_test.gd`.
- Results: Funplay 187/0 errors; all 4 suites PASS.
- Known issues: None.
- Not verified: Live playtest feel by user.
- Recommended next action: User decision on `성간 파편탄` nerf option or next playtest pass.
- Recommended model: Gemini 4 Neon (Medium) for tuning; Claude Opus (High) for design/verification/C++ build.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6`.


## 2026-12-15 — ZEPHYR-ULT-MARKS-PATH-CRIT — Antigravity Gemini 4 Neon (Medium)

- Objective: Enhance Zephyr (`phantom.gd`) ultimate `천 개의 섬광` to leave 10 glowing marks along its ultimate positions, draw glowing dash trajectory lines, and deal guaranteed critical damage to enemies on or inside the enclosed path lines.
- Completed:
  - `scripts/ships/phantom.gd`: Added `ult_marks` (10 glowing star sigils placed at cast origin + evenly spaced blink positions), `ult_path_lines` (glowing electric dash lines lingering `1.8s` past ult end), `_ult_hull` (`Geometry2D.convex_hull` enclosed region), `_step_ult_path()` dealing guaranteed crit ticks (`0.30s` cadence, `55%` atk × crit multiplier, `tag="crit"`) to any enemy on a path line or inside the enclosed polygon, plus full canvas rendering.
  - `scripts/core/ships.gd`: Updated Zephyr ultimate description.
  - `tests/phantom_test.gd`: Added checks verifying 10 marks, non-empty path lines, and guaranteed crit ticks for an enemy inside the enclosed polygon even when `crit = -1.0`.
- Files changed: `scripts/ships/phantom.gd`, `scripts/core/ships.gd`, `tests/phantom_test.gd`, `docs/ai/*`.
- Tests performed: Funplay `get_script_errors(res://scripts)`, `phantom_test.gd`, `ship_roster_test.gd`, `ship_branch_lint_test.gd`.
- Results: Funplay 187/0; `phantom_test` 49/0, `ship_roster_test` 442/0, `ship_branch_lint_test` 16/0.
- Known issues: None.
- Not verified: Live visual feel by user.
- Recommended next action: User playtest of Zephyr's new ultimate path & crit zone; decide on `성간 파편탄` nerf option.
- Recommended model: Gemini 4 Neon (Medium) for tuning; Claude Opus (High) for visual design polish, full verification, and C++ GDExtension build.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6`.


## 2026-12-15 — REVIVE-INVULN-3.5S-AND-STEEL-CONVERT — Antigravity Gemini 4 Neon (Medium)

- Objective: Give generous post-revive invulnerability & shield-lock/hazard cleanup on ad/gem revive so players never die immediately upon reviving, and remove the +100% cap on `강철 환산` (`body_scale`) while significantly reducing its per-10 values.
- Completed:
  - `scripts/core/run_state.gd` & `scripts/core/run.gd`: Updated `revive_from_death()` to grant `3.5s` invulnerability, clear `shield_lock = 0.0`, refill `stamina = max_stamina()`, clear `player_burn_ticks`, `hostile`, and `boss_shots`, and note `3.5초 무적` on the revive modal.
  - `scripts/combat/synergy.gd`, `scripts/core/card_lines.gd`, `scripts/ui/card_text.gd`: Split `Synergy.body_scale_bonus()` out of the `+100%` `SIZE_BONUS_CAP` (uncapped), lowered `body_scale` values from `[2, 3, 4, 6, 8, 11, 15]` (limit 120) to `[0.3, 0.5, 0.8, 1.2, 1.7, 2.3, 3.2]` (limit 20), and updated card notes/tooltips.
  - `tests/card_lines_test.gd`: Updated `강철 환산` assertions to verify uncapped scaling beyond +100% and smooth scaling at the new smaller values.
- Files changed: `scripts/core/run_state.gd`, `scripts/core/run.gd`, `scripts/combat/synergy.gd`, `scripts/core/card_lines.gd`, `scripts/ui/card_text.gd`, `tests/card_lines_test.gd`, `docs/ai/*`.
- Tests performed: Funplay `get_script_errors(res://scripts)`, `card_lines_test`, `death_sequence_test`, `revive_rules_test`, `codex_terms_test`, `meta_system_test`.
- Results: Funplay 187/0; all 5 suites PASS.
- Known issues: None.
- Not verified: Live playtest feel by user.
- Recommended next action: User playtest of ad/gem revive safety and uncapped `강철 환산` scaling.
- Recommended model: Gemini 4 Neon (Medium) for tuning; Claude Opus (High) for visual design polish, full verification, and C++ GDExtension build.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6`.


## 2026-12-15 — REVIVE-1CAP-SKILLTREE-VERTICAL-IMPOSSIBLE — Antigravity (Gemini 4 Neon Medium)

- Objective: Cap solo continue revives to 1 total per run, rebuild the Skill Tree UI into 4 clean vertical branch tabs, shorten 차원 추격자 warning duration fairly on Hard/Impossible, and harden Impossible difficulty against maxed-meta facetanking.
- Completed:
  1. Solo revive cap (`scripts/core/run_state.gd`, `scripts/core/run.gd`): Added `total_continue_revives()`, restricted `can_offer_continue()`, `can_ad_revive()`, and `revive_from_death()` to `< 1` total revive (gem OR ad), updated revive prompt subtitle (`총 1회 부활` + `3.5초 무적`).
  2. 4-Tab Vertical Tech Skill Tree (`scripts/ui/tab_skill_tree.gd`): Replaced single zoom/pan constellation canvas with 4 dedicated branch tabs (`attack`, `utility`, `survival`, `defense`), topological prerequisite-depth top-to-bottom layout, orthogonal neon parent->child lines, `152x58` readable Korean tech cards, smooth vertical scroll, 5 presets, SP reset, and right-side inspector.
  3. 차원 추격자 warning duration (`scripts/core/difficulty.gd`, `scripts/combat/special_enemies.gd`): Added `rush_warn` trait (`normal: 1.0` -> `1.35s`, `hard: 0.78` -> `1.05s`, `impossible: 0.65` -> `0.88s`, hard floor `0.75s`).
  4. Impossible anti-facetank overhaul (`scripts/core/difficulty.gd`, `scripts/core/run_state.gd`): Raised `impossible` multipliers (`enemy_hp: 3.4`, `boss_hp: 4.5`, `cutter_hp: 2.5`, `infected_hp: 2.2`, `enemy_damage: 2.8`, `speed: 1.35`, `cooldown: 0.60`, `rush_rest: 0.55`) and added minimum hit damage floor `maxf(amount, (max_hp + max_shield) * 0.14)` in `RunState.hurt()` so maxed meta stats cannot tank hits without dodging/parrying.
- Files changed: `scripts/core/difficulty.gd`, `scripts/combat/special_enemies.gd`, `scripts/core/run_state.gd`, `scripts/core/run.gd`, `scripts/ui/tab_skill_tree.gd`, `tests/meta_system_test.gd`, `tests/score_rules_test.gd`, `tests/difficulty_test.gd`, `tests/difficulty_traits_test.gd`, `tests/lobby_ui_test.gd`, `docs/ai/PROJECT_STATE.md`, `docs/ai/HANDOFF_LOG.md`, `docs/ai/CURRENT_TASK.json`.
- Tests performed: Funplay `get_script_errors(res://scripts)` + 9 focused headless suites (`meta_system_test`, `score_rules_test`, `difficulty_test`, `difficulty_traits_test`, `impossible_boss_test`, `lobby_ui_test`, `new_ships_and_meta_v2_test`, `death_sequence_test`, `revive_rules_test`).
- Results: 187 scripts 0 errors; 9/9 suites PASS (94+26+16+96+66+26+83+58+162 = 627 checks, 0 failures).
- Known issues: Full `tests/run_all.sh` not re-run for this small scoped pass; user design decisions pending on (a) new elemental attribute (`중력/시공`), (b) difficulty curve / post-boss endless ramp, and (c) 5x5 Base Upgrades matrix coin pricing formula.
- Not verified: Live visual inspection of the new 4-tab vertical Skill Tree in Godot window (verified headless 1280x720 containment in `lobby_ui_test`).
- Recommended next action: Await user decision on the 3 design questions (attribute, difficulty scaling, base-upgrade pricing) and implement approved adjustments.
- Recommended model: Gemini 4 Neon (Medium) for pricing/balance tweaks; Gemini 4 Neon (High) if adding a full new attribute across `card_lines.gd` + synergies + codex.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6` (clean except untouched local `AGENTS.md`/`CLAUDE.md` and untracked `.uid`/`.import`/`validation/`).


## 2026-12-15 — SHADOW-GRAVITY-5DIFF-HYBRID-PRICING — Antigravity (Gemini 4 Neon Medium)

- Objective: Add Eclipse-exclusive Shadow (`그림자`) and Gravity (`중력`, Graviton/Supernova) attributes with 10 real combat cards, expand difficulty to 5 distinct tiers by inserting Tier 4 Nightmare (`악몽`) below Tier 5 Impossible (`불가능`) with post-boss compounding surge, and apply the hybrid unlocked-tile + gentle draw-step coin pricing & 2x orange frontier weight to the 5x5 Base Upgrade matrix.
- Completed:
  1. New Attributes (`그림자` & `중력`): Registered `EXCLUSIVE_GROUPS` in `card_lines.gd` (0% odds for non-matching ships, 25% when chosen, existing odds 100% unchanged), added 5 Gravity lines (`grav_pull`, `grav_radius`, `grav_crush`, `grav_slow`, `grav_charge`) and 5 Shadow lines (`shadow_mark`, `shadow_combo`, `shadow_veil`, `shadow_echo`, `shadow_reap`), wired all 10 into `synergy.gd`, `card_effects.gd`, `eclipse.gd` (removed forced burn on Dark/Light), `graviton.gd`, `nova_core.gd`, `attribute_panel.gd`, and `card_text.gd`.
  2. 5-Tier Difficulty (`easy` / `normal` / `hard` / `nightmare` / `impossible`): Added `nightmare` (early infected, plain meteor weight 0.30, boss telegraph 0.90/rest 0.85, 8% min-hit floor, 12 cutters/0.95s warn, 2.0x coins, 1.65x XP, 3 milestones) and upgraded `impossible` to Tier 5 (3.6x HP, 4.8x boss, 15 cutters, 14% min-hit floor, 3.0x coins, 2.1x XP). Unlock path: Normal->Hard->Nightmare (final boss), Nightmare 1M->Impossible. Added post-60s compounding surge `pow(1.012, dt - 60)` after final boss in `run_state.gd`. Updated `economy.gd`, `meta_progression.gd`, `chests.gd`, `achievements.gd`, `rifts.gd`, `leaderboard_outbox.gd`, `ship_select.gd`, `main_menu.gd`.
  3. 5x5 Base Upgrades Hybrid Pricing & Max-Out Time Audit (`base_upgrades.gd`): Changed coin cost to `40 + (unlocked_count - 1) * 15 + drawn_levels * 3` and gave orange frontier tiles 2.0x draw weight (legal probability disclosure updated). Monte Carlo audit showed all-max total coin cost dropped from 1,504,230 C to 401,518 C (-73%).
- Files changed: `scripts/core/ships.gd`, `scripts/core/card_lines.gd`, `scripts/combat/synergy.gd`, `scripts/combat/card_effects.gd`, `scripts/ships/eclipse.gd`, `scripts/ships/graviton.gd`, `scripts/ships/nova_core.gd`, `scripts/ui/attribute_panel.gd`, `scripts/ui/card_text.gd`, `scripts/core/difficulty.gd`, `scripts/core/run_state.gd`, `scripts/combat/enemy_combat.gd`, `scripts/combat/boss_moves.gd`, `scripts/combat/rifts.gd`, `scripts/meta/economy.gd`, `scripts/meta/meta_progression.gd`, `scripts/meta/chests.gd`, `scripts/meta/achievements.gd`, `scripts/meta/leaderboard_outbox.gd`, `scripts/meta/base_upgrades.gd`, `scripts/ui/ship_select.gd`, `scripts/ui/main_menu.gd`, `tests/card_lines_test.gd`, `tests/difficulty_test.gd`, `tests/score_rules_test.gd`, `tests/meta_system_test.gd`, `docs/ai/PROJECT_STATE.md`, `docs/ai/HANDOFF_LOG.md`, `docs/ai/CURRENT_TASK.json`.
- Tests performed: Funplay `get_script_errors(res://scripts)` + 15 focused headless suites (`card_lines`, `codex_terms`, `difficulty`, `difficulty_traits`, `impossible_boss`, `score_rules`, `meta_system`, `new_ships_and_meta_v2`, `lobby_ui`, `ship_roster`, `graviton`, `ship_branch_lint`, `codex_book`, `ui_input_gate`, `operational_ui`).
- Results: 187 scripts 0 errors; 15/15 suites PASS (0 failures).
- Known issues: Full `tests/run_all.sh` not re-run for this pass; live playtest recommended for 5-tier balance feel and new Shadow/Gravity cards.
- Not verified: Live rendered playthrough of Nightmare/Impossible and Shadow/Gravity card feel in Godot window.
- Recommended next action: User playtest of Eclipse (Shadow), Graviton/Supernova (Gravity), 5-tier difficulties (especially Nightmare & post-boss surge), and Base Upgrade draw pacing; adjust XP/coin rates if user wants shorter or longer max-out times.
- Recommended model: Gemini 4 Neon (Medium) for tuning/UI polish; Gemini 4 Neon (High) for major new features.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6`.


## 2026-12-15 — ECLIPSE-DARK-LIGHT-NIGHTMARE1M-PRO-PASS — Antigravity (Gemini 4 Neon Medium)

- Objective: Rename Eclipse's Shadow attribute to Dark (`어둠`) and add an Eclipse-exclusive Light (`빛`) attribute (5 new cards) so only Eclipse uses `어둠·빛`, change Tier 4 Nightmare (`악몽`) unlock to 1,000,000 score on Hard, and add the paid 3rd-track Pro Season Pass (`프로 시즌 패스`) with exclusive rewards and 3-column modal UI.
- Completed:
  1. Eclipse Exclusive `어둠·빛`: Renamed `그림자` -> `어둠`, added 5 Light cards (`light_beam`, `light_ramp`, `light_flare`, `light_pierce`, `light_ward`) wired into `eclipse.gd` & `synergy.gd`, added `CardLines.DUAL_ATTR` (`어둠 15% + 빛 15%` for Eclipse only; `0%` for all other ships), updated `attribute_panel.gd` (12 exact 4x3 cells) and `card_text.gd`.
  2. Tier 4 Nightmare Unlock (`difficulty.gd`): Changed `unlocks_after("hard")` to `""` and `unlocks_by_score("hard", 1000000)` to `"nightmare"` (keeping `nightmare` 1M -> `"impossible"`).
  3. Pro Season Pass (`season_pass.gd`, `modal_season_pass.gd`, `player_profile.gd`): Added 3rd track `pro` (Mobile ₩14,900 / PC 900★, 550★ upgrade if Premium owned) with auto-Premium unlock, +5 instant tiers, Epic/Legendary/Mythic/Divine Pro Chests, 2x Coin-Ship Vouchers, and Pro-exclusive cosmetics (`card_pro_celestial`, `drive_pro_eclipse`). Rebuilt modal to 3 side-by-side tracks.
- Files changed: `scripts/core/ships.gd`, `scripts/core/card_lines.gd`, `scripts/combat/synergy.gd`, `scripts/ships/eclipse.gd`, `scripts/ui/attribute_panel.gd`, `scripts/ui/card_text.gd`, `scripts/core/run_state.gd`, `scripts/core/difficulty.gd`, `scripts/meta/player_profile.gd`, `scripts/meta/season_pass.gd`, `scripts/ui/modal_season_pass.gd`, `tests/card_lines_test.gd`, `tests/difficulty_test.gd`, `tests/new_ships_and_meta_v2_test.gd`, `docs/ai/PROJECT_STATE.md`, `docs/ai/HANDOFF_LOG.md`, `docs/ai/CURRENT_TASK.json`.
- Tests performed: Funplay `get_script_errors(res://scripts)` + 8 focused headless suites (`card_lines`, `codex_terms`, `codex_book`, `difficulty`, `new_ships_and_meta_v2`, `lobby_ui`, `ship_roster`, `ship_branch_lint`).
- Results: 187 scripts 0 errors; 8/8 suites PASS (0 failures).
- Known issues: None.
- Not verified: Live visual inspection of the 3-column Pro Season Pass modal in Godot window.
- Recommended next action: User playtest of Eclipse (`어둠·빛`), Nightmare unlock/balance, and Pro Season Pass modal.
- Recommended model: Gemini 4 Neon (Medium).
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6`.


## 2026-12-15 — UNIFIED-50TIER-PRO-PASS-AND-QUESTS — Antigravity (Gemini 4 Neon Medium)

- Objective: Merge Premium & Pro tracks into a unified 50-tier Pro Pass (`프로 패스`) purchasable with 2,000 Gems or Cash (₩14,900), paying exact 1,000★ gems across 50 tiers, granting +10 instant tiers and +50% Pass XP, plus Daily (4 standard + 2 high-value Pro) and Weekly (6 standard + 4 high-value Pro) Pass Quests.
- Completed:
  1. Unified 50-Tier Pro Pass (`scripts/meta/season_pass.gd`): Merged Premium into Pro (`pro: bool`, auto-migrating old `premium` saves), expanded to 50 tiers (`MAX_TIER=50`), verified Pro gems sum to exact `1,000★` (`total_pro_gems() == 1000`), added `PRO_GEM_COST=2000`, `PRO_KRW_PRICE=14900`, `PRO_INSTANT_TIERS=10`, `PRO_XP_MULT=1.5` applied to run & quest XP.
  2. Pass Quests (`scripts/meta/season_pass.gd`, `scripts/meta/meta_profile.gd`): Implemented `DAILY_QUESTS` (4 standard + 2 high-value Pro) and `WEEKLY_QUESTS` (6 standard + 4 high-value Pro) with automatic daily/weekly reset, `record_run_quests()` hooked into `MetaProfile.settle_run()`, individual & bulk claim (`claim_quest`, `claim_all_quests`), and badge integration in `unclaimed_count()`.
  3. 2-Tab Season Pass Modal (`scripts/ui/modal_season_pass.gd`): Rebuilt modal with `[🎁 보상 트랙 (50티어) | 📋 패스 퀘스트]` tabs, dual purchase buttons (`2,000★` & `₩14,900`), progress tracking, and 1280x720 containment.
- Files changed: `scripts/meta/season_pass.gd`, `scripts/meta/meta_profile.gd`, `scripts/ui/modal_season_pass.gd`, `tests/new_ships_and_meta_v2_test.gd`, `tests/lobby_ui_test.gd`, `docs/ai/PROJECT_STATE.md`, `docs/ai/HANDOFF_LOG.md`, `docs/ai/CURRENT_TASK.json`.
- Tests performed: Funplay `get_script_errors(res://scripts)`, `new_ships_and_meta_v2_test`, `meta_system_test`, `lobby_ui_test`.
- Results: 187 scripts 0 errors; `new_ships_and_meta_v2_test` 90/0, `meta_system_test` 94/0, `lobby_ui_test` 28/0.
- Known issues: None.
- Not verified: Live visual inspection of the 50-tier & Quests tabs in Godot window (verified headless 1280x720 fit).
- Recommended next action: User playtest of the 50-tier Pro Pass & Quests flow.
- Recommended model: Gemini 4 Neon (Medium).
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6`.


## 2026-12-15 — GEM-ECONOMY-REBALANCE-990-9900 — Antigravity (Gemini 4 Neon Medium)

- Objective: Set Pro Pass cash price to ₩9,900, re-anchor Mobile Gem Packs from ₩990 (cheapest) through ₩9,900 (은하 보석 금고) to ₩59,900, align PC Special Deals gem prices, audit all gem inflation faucets, and rebalance all 7 gem sources to match the 100★ = ₩990 anchor.
- Completed:
  1. Store & Pro Pass Pricing (`season_pass.gd`, `daily_shop.gd`): Pro Pass `₩9,900` / `2,000★` (exact `1,000★` Pro track return preserved). Mobile Gem Packs: `₩990`(100★), `₩2,900`(320★), `₩5,900`(710★), `은하 보석 금고 ₩9,900`(1,300★), `₩29,900`(4,200★), `₩59,900`(9,000★). Special Deals PC gem costs aligned (`250★`/`600★`/`1,000★`/`1,300★`).
  2. 7 Gem Faucets Rebalanced (`chests.gd`, `economy.gd`, `meta_progression.gd`, `achievements.gd`, `mailbox.gd`, `season_pass.gd`): Chest gems reduced ~5-7x (`1-2★`..`25-38★`), `PC_GEM_RATE` `1.5->1.2`, `DAILY_FREE_GEMS` `25->15`, Ship Level-up gems `~415->~95★/ship`, Milestones `1,910->750★`, Achievements `1,085->460★`, Mailbox `80->40★`, Free Pass `400->200★`.
- Files changed: `scripts/meta/season_pass.gd`, `scripts/meta/daily_shop.gd`, `scripts/meta/chests.gd`, `scripts/meta/economy.gd`, `scripts/meta/meta_progression.gd`, `scripts/meta/achievements.gd`, `scripts/meta/mailbox.gd`, `tests/meta_system_test.gd`, `tests/workshop_and_qol_test.gd`, `docs/ai/PROJECT_STATE.md`, `docs/ai/HANDOFF_LOG.md`, `docs/ai/CURRENT_TASK.json`.
- Tests performed: Funplay `get_script_errors(res://scripts)` + 4 suites (`meta_system`, `new_ships_and_meta_v2`, `workshop_and_qol`, `lobby_ui`).
- Results: 187 scripts 0 errors; 4/4 suites PASS (0 failures).
- Known issues: None.
- Not verified: Live playtest feel of the tighter gem cadence over a multi-day session.
- Recommended next action: User playtest of chests, shop pricing, and gem pacing.
- Recommended model: Gemini 4 Neon (Medium).
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6`.


## 2026-12-15 — CHEST20-5LVGEMS-STARS-29ACH-30DAYPASS — Antigravity (Gemini 4 Neon Medium)

- Objective: Cap Divine boss chest gems at 20, move ship level-up gems strictly to every 5 levels, add 1..3 star milestones per difficulty starting at 30/50/100 gems, expand achievements to 29, preserve F2P daily/mail/free-pass gems so gem ships stay attainable, and add 30-day automatic Season Pass cycle resets.
- Completed:
  1. Chest Gem Cap (`chests.gd`): `TIER_TABLE` gems tuned cleanly to `[1,2]`..`[15,20]` (Divine max 20).
  2. Ship Level-Up Gems (`meta_progression.gd`): Gems only on Lv.5/10/15/20/25/30 (`12/16/20/24/28/35★`), 0 gems on non-5-multiples.
  3. Difficulty Star Milestones (`economy.gd`, `main_menu.gd`): 1..3 stars per difficulty (`difficulty_stars`, `total_stars` 0..15) displayed in Battle lobby (`★★★`, `총 별 ★X/15`) with gentle escalating gem milestones (`30/50/100` on Easy up to `60/100/180` on Impossible).
  4. 29 Permanent Achievements + F2P Faucets Preserved (`achievements.gd`, `economy.gd`, `mailbox.gd`, `season_pass.gd`): Added 12 new achievements (total 29, tracking `nightmare_clears` & `total_stars`), preserved `DAILY_FREE_GEMS=25` (PC 30), Mailbox `80★`, Free 50-tier Pass `400★`.
  5. 30-Day Season Pass Auto-Reset (`season_pass.gd`, `modal_season_pass.gd`): Rolling 30-day cycle (`current_cycle`, `days_remaining`) resets `xp`/`pro`/`claimed_free`/`claimed_pro` automatically every 30 days and displays countdown in modal header.
- Files changed: `scripts/meta/chests.gd`, `scripts/meta/meta_progression.gd`, `scripts/meta/economy.gd`, `scripts/meta/mailbox.gd`, `scripts/meta/achievements.gd`, `scripts/meta/season_pass.gd`, `scripts/ui/main_menu.gd`, `scripts/ui/modal_season_pass.gd`, `tests/meta_system_test.gd`, `tests/new_ships_and_meta_v2_test.gd`, `docs/ai/PROJECT_STATE.md`, `docs/ai/HANDOFF_LOG.md`, `docs/ai/CURRENT_TASK.json`.
- Tests performed: Funplay `get_script_errors(res://scripts)` + 4 suites (`meta_system`, `new_ships_and_meta_v2`, `workshop_and_qol`, `lobby_ui`).
- Results: 187 scripts 0 errors; `meta_system_test` 96/0, `new_ships_and_meta_v2_test` 92/0, `workshop_and_qol_test` PASS, `lobby_ui_test` 28/0.
- Known issues: None.
- Not verified: Live visual inspection of lobby difficulty stars and season countdown header.
- Recommended next action: User playtest of the final economy, star milestones, and 30-day Pro Pass.
- Recommended model: Gemini 4 Neon (Medium).
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6`.


## 2026-12-15 — ZEPHYR-SU-REWORK-AND-RANKING-NICKNAME — Antigravity (Gemini 4 Neon Medium)

- Objective: Rework Zephyr (`phantom`) Start Upgrades 1, 2, and 4 (distance/damage on SU1, all attacks within 1.0s crit+100% on SU2, move afterimage decoy lure to SU4 restricted to nearby shots closer to the afterimage) and allow Korean, English, and digits (2..12 chars) in ranking nicknames.
- Completed:
  1. Zephyr (`scripts/ships/phantom.gd`, `scripts/core/start_upgrades.gd`): Added `+30%` blink reach & `+40%` blink slash damage to SU1 (`su_phantom_chain`), expanded SU2 (`su_phantom_assassin`) from first volley to ALL attacks within `1.0s` after blink, moved normal afterimage shot lure/absorb into SU4 (`su_phantom_cross`) gated to shots closer to the afterimage than the ship within `360px` (`perk_phantom_split` soul unchanged).
  2. Ranking Nickname (`scripts/meta/result_flow.gd`, `scripts/core/run.gd`): Expanded `NAME_LIMIT` to 12 and allowed completed Hangul (`가-힣`), English (`A-Z`, `a-z`), and digits (`0-9`) in `valid_name()` and UI placeholders/hints.
- Files changed: `scripts/ships/phantom.gd`, `scripts/core/start_upgrades.gd`, `scripts/meta/result_flow.gd`, `scripts/core/run.gd`, `tests/phantom_test.gd`, `tests/ui_input_gate_test.gd`, `docs/ai/PROJECT_STATE.md`, `docs/ai/HANDOFF_LOG.md`, `docs/ai/CURRENT_TASK.json`.
- Tests performed: Funplay `get_script_errors(res://scripts)`, `phantom_test`, `ui_input_gate_test`, `start_upgrades_v2_test`.
- Results: 187 scripts 0 errors; `phantom_test` 54/0, `ui_input_gate_test` 120/0, `start_upgrades_v2_test` 194/0.
- Known issues: None.
- Not verified: Live playtest feel of Zephyr's updated SU1/SU2/SU4.
- Recommended next action: Await user selection among the proposed new ship concepts & unlock tiers.
- Recommended model: Gemini 4 Neon (Medium) for tuning; Gemini 4 Neon (High) if implementing new ships.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6`.

## 2026-12-15 — SHIPS-20-ROSTER — Antigravity (Gemini 4 Neon Medium)

- Objective: Implement 3 new playable ships (`bastion`, `virus`, `chronos` — expanding roster from 17 to 20 ships, excluding Railstar, Solaris, and Crimson) and introduce a luxury high-priced coin ship tier (`10,000C` / `6,000C`) excluded from free coin-ship vouchers.
- Completed:
  - Created `scripts/ships/bastion.gd` (turret deployment max 4/6, electric fence links 340/450px, Ultimate `궤도 요새화` piercing railguns + 2.5x superheated fences, SU1..5, Tier 20/30 perks including 120s revive).
  - Created `scripts/ships/virus.gd` (Data Pulse Malware stacks 1..5/7 working on bosses, kill contagion spread, Right-Click `강제 실행` screen-wide detonation, Ultimate `제로데이 붕괴` reverse-hacking all hostile bullets into allied homing shards, SU1..5, Tier 20/30 perks + 120s revive).
  - Created `scripts/ships/chronos.gd` (20Hz 7s ring buffer, 3s Past Clone sync fire, Right-Click `시간 도약` position swap + frost novas, Ultimate `시간 역행 루프` 3s+6s clones + non-boss enemies smoothly rewinding over 0.5s to 1.0s-ago position WITHOUT healing HP while pulling fired bullets back & erasing them, SU1..5, Tier 20/30 perks + 120s revive).
  - Registered all 3 ships across `modules.gd`, `ships.gd`, `ship_kits.gd`, `ultimates.gd`, `start_upgrades.gd` (15 new start upgrades), `synergy.gd` (12 new perks), `ship_traits.gd` (36 new level traits -> 240 total), `meta_progression.gd`, `economy.gd` (`bastion` 10,000C/450★ `voucher_ok: false`, `virus` 6,000C/300★ `voucher_ok: false`, `chronos` 600★), `icons.gd`, `ship_art.gd` (custom vector silhouettes), `assets/audio/sfx/director.gd`, `ship_select.gd`, and `tab_hangar.gd` (scrollable 20-ship roster grid + voucher gating).
  - Added functional combat unit test `tests/ships_20_roster_test.gd` and updated roster-count tests (`ship_roster_test.gd`, `ship_traits_test.gd`, `perk_sets_test.gd`, `revive_rules_test.gd`, `meta_system_test.gd`).
- Files changed: `scripts/ships/bastion.gd` (new), `scripts/ships/virus.gd` (new), `scripts/ships/chronos.gd` (new), `scripts/ships/modules.gd`, `scripts/core/ships.gd`, `scripts/core/ship_kits.gd`, `scripts/core/ultimates.gd`, `scripts/core/start_upgrades.gd`, `scripts/combat/synergy.gd`, `scripts/meta/ship_traits.gd`, `scripts/meta/meta_progression.gd`, `scripts/meta/economy.gd`, `scripts/ui/icons.gd`, `scripts/ui/ship_art.gd`, `scripts/ui/ship_select.gd`, `scripts/ui/tab_hangar.gd`, `assets/audio/sfx/director.gd`, `tests/ships_20_roster_test.gd` (new), `tests/ship_roster_test.gd`, `tests/ship_traits_test.gd`, `tests/perk_sets_test.gd`, `tests/revive_rules_test.gd`, `tests/meta_system_test.gd`, `docs/ai/PROJECT_STATE.md`, `docs/ai/HANDOFF_LOG.md`, `docs/ai/CURRENT_TASK.json`.
- Tests performed: Funplay `get_script_errors(res://scripts)` + 12 headless Godot 4.6.3 test suites.
- Results: Funplay `get_script_errors` = **0 errors** in `res://scripts`. All 12 headless suites passed (**3,421 checks / 0 failures**): `ship_roster_test` 535/0, `ship_branch_lint_test` 16/0, `ship_traits_test` 1099/0, `perk_sets_test` 968/0, `revive_rules_test` 189/0, `start_upgrades_v2_test` 218/0, `meta_system_test` 98/0, `ships_20_roster_test` 21/0, `new_ships_and_meta_v2_test` 92/0, `lobby_ui_test` 28/0, `codex_book_test` 37/0, `ui_input_gate_test` 120/0.
- Known issues: None introduced.
- Not verified: Full `tests/run_all.sh` and live visual playtest of the 3 new ships in Godot editor.
- Recommended next action: User playtest of Bastion, Virus, and Chronos (feel, numbers, electric fence & rewind visuals) and tune values as desired.
- Recommended model: Gemini 4 Neon (Medium) for tuning/UI tweaks; Gemini 4 Neon (High) for major new systems or multiplayer backend.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6` (pending commit step).

## 2026-12-15 — CASTLER-TOWERS-ECONOMY-BAG — Antigravity (Gemini 4 Neon Medium)

- Objective: Overhaul Castler (`bastion`) into an 8+4 multi-tower Dual-Ultimate siege ship with Solo 30% slowmo darkened Build Mode, apply the 3-tier coin ship pricing (`1,500C` × 7 / `3,000C` × 2 / `10,000C` × 1) with `1,500C` voucher auto-sell, create a unified `🎒 가방` inventory modal, and compile the comprehensive Wednesday Claude Master Prompt (including intuitive visual Workshop overhaul spec).
- Completed:
  - Castler (`scripts/ships/bastion.gd`) & polymorphic hooks (`ship_module.gd`, `run.gd`, `run_state.gd`, `world.gd`): weak main gun (`0.34`), 1 starting regular tower + 1 every 60s (max 8; 5 types `gun/frost/zone/chain/heal`, spam allowed), 4 permanent Ultimate towers (3 types `inferno` 1→6.5x Clash Royale ramp / `emp` Clash Royale Zap interrupt / `bunker` bullet destroy + non-stacking 0.5x shield lock & 2.5x shield regen), Right-Click Build Mode (Solo 30% slowmo, MP 100%, darkened spotlight overlay, Left-Click place blocking click-move, hover Right-Click delete & 100% refund, ESC & top button cancel without opening pause menu), Mouse Wheel / `V` Dual Ultimate toggle (`궤도 요새화` buff + Ult-only nearest-neighbor Electric Fences <-> `궁 포탑 건설` preserving ult charge on cancel).
  - Coin ship price tiers & `1,500C` voucher auto-sell (`economy.gd`, `season_pass.gd`, `meta_profile.gd`, `tab_hangar.gd`): `mirror`/`virus` = `3,000C/200★`, `bastion` = `10,000C/450★`, 7 standard coin ships = `1,500C`; automatic `1,500C` coin conversion whenever all 7 `1,500C` ships are owned.
  - Unified Bag Inventory modal (`scripts/ui/modal_bag.gd`, `scripts/ui/main_menu.gd`): accessible from top bar across all tabs, 5 tabs (`전체/소모품·상자/패스·혜택/꾸미기/기체`) with live badge count and direct use/open/equip actions.
  - Created `docs/ai/CLAUDE_WEDNESDAY_PROMPT.md` with complete inventory of all implemented features and detailed Workshop visual overhaul spec for Wednesday Claude.
- Files changed: `scripts/ships/bastion.gd`, `scripts/ships/ship_module.gd`, `scripts/core/run.gd`, `scripts/core/run_state.gd`, `scripts/core/ships.gd`, `scripts/core/ship_kits.gd`, `scripts/core/start_upgrades.gd`, `scripts/combat/world.gd`, `scripts/meta/economy.gd`, `scripts/meta/season_pass.gd`, `scripts/meta/meta_profile.gd`, `scripts/ui/ship_select.gd`, `scripts/ui/tab_hangar.gd`, `scripts/ui/modal_bag.gd` (new), `scripts/ui/main_menu.gd`, `tests/ships_20_roster_test.gd`, `tests/meta_system_test.gd`, `tests/lobby_ui_test.gd`, `docs/ai/CLAUDE_WEDNESDAY_PROMPT.md` (new), `docs/ai/PROJECT_STATE.md`, `docs/ai/HANDOFF_LOG.md`, `docs/ai/CURRENT_TASK.json`.
- Tests performed: Funplay `get_script_errors(res://scripts)` + `validate_script(modal_bag.gd)` + 12 headless Godot 4.6.3 test suites.
- Results: Funplay `get_script_errors` = **0 errors**, `modal_bag.gd` = **0 errors**. All 12 headless suites passed (**3,445 checks / 0 failures**): `ships_20_roster_test` 37/0, `meta_system_test` 99/0, `lobby_ui_test` 35/0, `ship_roster_test` 535/0, `ship_branch_lint_test` 16/0, `ship_traits_test` 1099/0, `perk_sets_test` 968/0, `revive_rules_test` 189/0, `start_upgrades_v2_test` 218/0, `new_ships_and_meta_v2_test` 92/0, `codex_book_test` 37/0, `ui_input_gate_test` 120/0.
- Known issues: None introduced.
- Not verified: Full `tests/run_all.sh` and live visual playtest of Castler Build Mode & Bag modal in Godot editor.
- Recommended next action: Hand off `docs/ai/CLAUDE_WEDNESDAY_PROMPT.md` to Wednesday Claude for intuitive Workshop overhaul, visual polish, and C++ GDExtension compilation.
- Recommended model: Claude Opus / Gemini 4 Neon (High) for Wednesday Workshop overhaul & C++ build; Gemini 4 Neon (Medium) for quick tuning.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6`.

## 2026-12-15 — 24-SHIP-EXPANSION-POISON-FIRE-CANCEL — Antigravity Gemini 4 Neon Medium

- Objective: Expand the roster from 20 to 24 ships (`colossus`, `seraphim`, `venom`, `flasker` at `3,000C / 200★`, `voucher_ok: false`), rework Fire burn to fixed `0.5s` pure Max-HP ticks, introduce the exclusive non-stacking `독` (Poison) attribute (fast `0.15s` current-HP ticks + 5 exclusive cards), add universal `SPACE` mid-ultimate cancel (including Titan immediate burst and Seraphim immediate detonation), and enforce 100% Zephyr ultimate invulnerability.
- Completed:
  - Reworked `card_effects.gd` burn to fixed `0.5s` ticks of pure Max-HP proportional damage (no attack scaling, boss `0.2x`), and added non-stacking `apply_poison()` with `0.15s` base Current-HP ticks + haste hooks (`poison_haste_until`, `poison_ult_haste_until`) and 5 exclusive Poison cards (`synergy.gd`, `card_lines.gd`, `attribute_panel.gd`, `card_text.gd`, `world.gd`).
  - Added `overhealth` + `add_overhealth()` on `RunState` and `PilotState` (absorbed before HP, displayed in `run.gd`), `ult_active()` / `cancel_active_ultimate()` with `0.35s` Space cancel grace on `RunState` & `ShipModule`, Venom fog flee AI (`fog_flee_until`) in `RunState`, `ship_size_scale()` in `world.gd`, and 100% Zephyr ultimate invulnerability in `phantom.gd`.
  - Implemented 4 full ship modules (`colossus.gd`, `seraphim.gd`, `venom.gd`, `flasker.gd`) registered in `modules.gd` and all 12 core/meta/UI/SFX tables (`ships.gd`, `ship_kits.gd`, `ultimates.gd`, `start_upgrades.gd`, `synergy.gd`, `ship_traits.gd` 288 traits, `meta_progression.gd`, `economy.gd`, `icons.gd`, `ship_art.gd`, `director.gd`, `ship_select.gd`).
  - Updated `docs/ai/CLAUDE_WEDNESDAY_PROMPT.md` to reflect all 24 ships + Fire/Poison + universal Space cancel + Zephyr invuln.
- Files changed: `scripts/ships/{ship_module,modules,phantom,nova_core,colossus,seraphim,venom,flasker}.gd`, `scripts/combat/{card_effects,synergy,world}.gd`, `scripts/core/{run_state,run,ships,ship_kits,ultimates,start_upgrades,card_lines}.gd`, `scripts/mp/pilot_state.gd`, `scripts/meta/{ship_traits,meta_progression,economy}.gd`, `scripts/ui/{attribute_panel,card_text,icons,ship_art,ship_select}.gd`, `assets/audio/sfx/director.gd`, `tests/{ships_24_roster_test,ship_roster_test,ship_traits_test,perk_sets_test,revive_rules_test,meta_system_test,card_effects_test}.gd`, `docs/ai/{PROJECT_STATE,HANDOFF_LOG,CLAUDE_WEDNESDAY_PROMPT}.md`, `docs/ai/CURRENT_TASK.json`.
- Tests performed: Funplay MCP `get_script_errors(res://scripts)` (195 files) + 14 focused headless Godot test suites.
- Results: Funplay MCP **195/195 scripts · 0 errors**; all 14 headless suites passed (**4,174 checks / 0 failures**, including `ships_24_roster_test` 36/0, `ship_roster_test` 655/0, `ship_traits_test` 1311/0, `perk_sets_test` 1161/0, `revive_rules_test` 225/0, `meta_system_test` 99/0, `start_upgrades_v2_test` 250/0, `card_effects_test` 87/0, `card_lines_test` 127/0, `phantom_test` 55/0).
- Known issues: None new.
- Not verified: Live visual playtest of the 4 new ships & Poison/Fire feel (for user playtest).
- Recommended next action: User playtest of the 24 ships (Colossus/Seraphim/Venom/Flasker + Fire/Poison + Space ult cancel) or Wednesday Claude session using `docs/ai/CLAUDE_WEDNESDAY_PROMPT.md`.
- Recommended model: Gemini 4 Neon Medium for playtest balance tweaks; Claude Opus High on Wednesday for Visual Workshop overhaul & C++ GDExtension polish.
- Git commit or working-tree state: Committed on `claude/project-thread-3jk0w6` (not pushed, `main` untouched).

## 2026-12-15 — FOUR-SHIP-START-UPGRADES-FINISH — Claude

- Objective: Finish the start-upgrade work for Colossus (user request 11:11) and Seraphim / Venom / Flasker (13:14) that Antigravity had coded at `e8143ae` but stopped before docs and commit; make every in-game description match behaviour.
- Completed:
  - Checked each requested item against the code at `e8143ae`: Colossus SU1-5, Seraphim SU2/SU3/SU5, Venom draft and Flasker SU3/SU4 were in. Fixed the gaps below.
  - Flasker: `ship_action()` override now runs `right_click()` (the game's right-click path never called it, so the catalyst detonation did nothing in real play); SU2 overlap multiplier `1 + 0.20 x (overlap - 1)` per puddle (2.4x / 4.2x as described, was 2.8x / 4.8x); SU3 domino order is a nearest-neighbour chain from the ship; SU1 puddle slow 20%.
  - New `CardEffects.apply_slow(s, enemy, power, duration)` (stronger slow wins, equal power extends). Venom SU3 mark 20%, SU4 boss 35%, SU5 fog overlap 45%; Seraphim SU3 afterglow 25% (all were the 40% chill or the 50% rewind slow, unlike their text).
  - Seraphim: SU4 shot heal = the damage the shot would have dealt (x `HOSTILE_SCALE` for regular shots, boss shots unscaled), no heal while dying / downed / boundless shots; removed an undocumented -30% damage-taken cut during sanctuary; "no pierce cap" wording in `ships.gd`, `ship_kits.gd`, `ship_select.gd` and the 30A perk in `synergy.gd`.
  - Colossus: SU5 guaranteed crit during the ult also scales the shock wave and the SU2 still pulse (`_crit_scale()`).
- Files changed: `scripts/combat/{card_effects,synergy}.gd`, `scripts/core/{ships,ship_kits,start_upgrades}.gd`, `scripts/ships/{colossus,seraphim,venom,flasker}.gd`, `scripts/ui/ship_select.gd`, `tests/ships_24_roster_test.gd`, `docs/ai/{PROJECT_STATE,HANDOFF_LOG}.md`, `docs/ai/CURRENT_TASK.json`.
- Tests performed: headless Godot 4.6.3 Linux import (0 script errors); focused suites; full `tests/run_all.sh` on the new tree compared with a full run on `e8143ae`.
- Results: `ships_24_roster_test` 63/0 (11 new checks: Flasker right click through `ship_action`, SU2 2.4x/4.2x ratio, SU1 20% slow; Venom SU3 20% slow and slow-helper rules; Seraphim SU4 x1.4 / boss heal and no hidden cut; Colossus SU5 crit waves); `start_upgrades_v2_test` 250/0, `start_upgrades_test` 75/0, `card_effects_test` 87/0, `ship_branch_lint_test` 16/0, `codex_terms_test` 87/0. Full `tests/run_all.sh` (159 suites) compared with a full run on `e8143ae`: the same 17 suites fail before and after with identical check and failure counts (`autopilot`, `boss_codex_music`, `card_logic_fixes`, `combat_parity`, `event_flow`, `event_meta_gate`, `glitch`, `hit_numbers`, `perf_boss_pixel`, `rank_difficulty`, `save_v2`, `score_store`, `ship_test`, `special_click`, `special_integration`, `synergy`, `titan_perks`); `ship_snapshot_test` already hit the 600 s timeout on `e8143ae`; no new failures (`ship_sim_test` failed once on a Valkyrie kill count in the parallel run and passed 74/0 alone, so it is a flaky sim, not this change).
- Known issues: Flasker SU4 ult refund has no cap (the draft said max 24%; Antigravity removed it after "4번도 이제 제작해") - needs the user's word. Seraphim SU5 refund is uncapped up to the 100% gauge.
- Not verified: live playtest feel of the four ships; the Wednesday Claude prompt was not rewritten here (another task writes it last).
- Recommended next action: user playtest of Flasker right-click detonation and the new slow values; balance measurement of the four ships.
- Git commit or working-tree state: pushed to `claude/project-thread-3jk0w6` (user OK 2026-12-15 08:25Z); `main` untouched.


## 2026-12-16 — SHIP-BALANCE-24-AND-ROADMAP — Claude (Duet)

- Objective: Measure all 24 ships headless on the same seeds / difficulties / card policy (user request 2026-12-15 08:12 "기체별 밸런스를 측정해줘"), write the balance report with proposals only (numbers are the user's call), and one current roadmap.
- Completed:
  - `scripts/sim/autopilot.gd`: optional ship controls (`mechanics`, on in `play()`, off for a bare `Autopilot.new()` so versus / co-op bots and ship snapshots are unchanged) through a method table (no ship-id branch); 리퍼 throws its red scythes during 처형의 시간; `new_run(..., start_upgrade, tweak)`; `measure()` adds `start_upgrade`, `mech`, `owned`.
  - `tests/balance_matrix.gd`: `su=`, `mech=`, `seed_base=`, `resume=`, `tweak=` options. `tools/balance_report.py` (tables, start-upgrade deltas, value vs random, what-if rounds, `--package` with recomputed means). `tools/card_effect_probe.gd` (which weapon cards do nothing per ship). `tests/ship_snapshot.gd` skips the three new measure fields.
  - Runs: base 24 ships × 5 difficulties × 8 seeds (960), start upgrades 1–5 (720), random card policy (288), what-if rounds (756), reaper re-measure after the bot fix (82), final proposal package 18 ships × 3 difficulties × 8 seeds (432). 0 stuck, 0 missing.
  - `docs/ai/BALANCE_REPORT_20261215.md` (results, causes, proposals with the package result, start upgrades, card dependence, dead cards, tool limits, raw data), `docs/ai/ROADMAP_20261215.md` (done / in progress / next by priority / user decisions / user-only steps), `docs/ai/BALANCE_MATRIX.md` additions.
- Files changed: `scripts/sim/autopilot.gd`, `tests/{balance_matrix,ship_snapshot}.gd`, `tools/{balance_report.py,card_effect_probe.gd}`, `docs/ai/{BALANCE_MATRIX,BALANCE_REPORT_20261215,ROADMAP_20261215,PROJECT_STATE,HANDOFF_LOG}.md`.
- Tests performed: `ship_branch_lint_test` 16/0; `autopilot_test` 17/1 (the mid-boss chest check fails the same on e8143ae); `ship_snapshot_test` at bae4883 219/181 (fixture predates 24 ships) and the same failure list after this change (orion/reaper/valkyrie re-run; the 36 extra failures before the skip were only the new measure fields).
- Results: see the report. Strongest (easy–hard mean): seraphim 1.60, venom 1.59, eclipse 1.52, colossus 1.46, orion 1.44, valkyrie 1.43 (target 0.95–1.05). Weakest: splitter 0.39, lumen 0.47, swift 0.51, flare 0.56, chronos 0.57 (gem ship, target 1.05–1.10), reaper 0.59, spectre 0.63 (gem). With the report's proposed values applied to 18 ships at once the spread goes from 0.39–1.60 to 0.69–1.47 and 18 of 24 ships land in 0.85–1.20 (7 before).
- Known issues: what-if trials on 6 seeds move ±0.2; venom / eclipse / valkyrie / colossus base power has ±0.3 standard error (hard runs vary). The bot does not use 캐슬러's ultimate tower or plan 크로노스 routes. Raw JSON is in `/mnt/project-files/stellaria/balance/` (Duet project folder), not in git.
- Not verified: feel and real-player strength; no balance number in the game was changed.
- Recommended next action: user picks numbers from report section 3 and a dead-card policy (section 6); then apply, re-run the same seeds, rewrite the ship snapshot fixture.
- Git commit or working-tree state: pushed to `claude/project-thread-3jk0w6`; `main` untouched.
