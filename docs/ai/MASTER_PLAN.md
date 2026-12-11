# MASTER_PLAN — Stellaria migration and Claude/Codex execution contract

> 2026-12-12: the mobile conversion follows [MASTER_PLAN_V2.md](MASTER_PLAN_V2.md) (Korean; built from the user's messages since
> 2026-12-11, MOBILE_PLAN.md and the repository). This file remains the migration-era contract and history.

Plan version: 1.1, revised 2026-10-12 KST (functional-first revision by user decision; 1.0 finalized the same day). Language: English for both agents.
Owner: the user. Planning update only; no gameplay work is authorized by creating this file.

## 1. Authority, scope, and how to use this plan

Read AGENTS.md, PROJECT_STATE.md, CURRENT_TASK.json, TASKS.md, this file, and TEST_PROTOCOL.md before implementation.
All paths in this document are relative to the Godot project unless stated otherwise.

- MASTER_PLAN.md defines detailed remaining scope, model assignments, dependencies, acceptance checks, and handoff rules.
- ROADMAP.md defines the six original phases and phase exit criteria.
- TASKS.md is the live queue and task status. CURRENT_TASK.json is the active ownership record.
- PROJECT_STATE.md is the authority for observed current implementation/test state, not a replacement for requirements.
- SOURCE_PARITY_MATRIX.md maps original behavior to implementation and evidence.
- HANDOFF_LOG.md is append-only history; ARCHITECTURE.md describes current code.
- Latest explicit user decisions take precedence. Resolve conflicts explicitly, record the decision, and update affected documents together.
- Existing P4-01/P4-02/P4-03/P2-01/P5-01/P5-02/P3-01/P6-01/P6-02/P6-03 IDs retain their meaning.
- The seven-row summary was a remaining-work queue, not a replacement for the six migration phases.
- Do not restart completed phases or rebuild working systems merely because their phase numbers precede Phase 4.
- Do not create a second competing plan or duplicate all acceptance criteria into entrypoint files.

Scope: restore all original gameplay, progression, bosses, event meta, menus, persistence, and operational UI; then complete deferred presentation and release testing.
The requested target is completion before October 30, 2026 (Asia/Seoul). Treat this as a target, not a proven schedule.
Detailed design is deferred until functional parity. It remains required for a claim of fully polished completion.
A local-only event build can be a separately labeled milestone; it is not full parity while the original shared leaderboard is missing.

## 1A. Functional-first revision (user decision 2026-10-12) — takes precedence over later sections

The user wants a working functional prototype first. Sound, text/copy, effects, detail and appearance are applied only after that prototype exists.
Where any later section of this plan asks for presentation work before the prototype, this section wins.

Two tracks:
- FUNCTION (now): rules, state, timing, input, modal flow, data, persistence, statistics, badges logic, ranking logic, and the plain UI needed to operate and test them.
- PRESENTATION (after the prototype): audio (music mixing, missing SFX, volume/mute settings), written copy (tutorial/briefing text, codex descriptions, tooltip wording, Korean spacing polish), effects (damage numbers, reveal animations, vignettes, particles, camera motion), art and layout polish (sprites, backgrounds, card/chest/badge appearance, colors, fonts).

Rules until the prototype milestone:
1. Do not add or polish presentation. A new feature gets the plainest UI that makes it usable and testable: existing labels, buttons and lists, placeholder shapes, no new assets, no new sounds, no animation beyond what a rule's timing requires.
2. Timing that is part of a rule is FUNCTION and is still ported (for example the 2.6 s death sequence, the 1.55 s chest confirm wait, reveal locks that gate input). How it looks or sounds is PRESENTATION.
3. Text shown to the player is limited to what is needed to operate the feature (labels, counts, button names). Longer descriptive copy from the source is recorded as a gap, not ported.
4. Audits (P2-02, P3-01) inspect logic only. They record presentation gaps (colors, silhouettes, sounds, wording) in one list per audit for later tasks and do not open fix work for them.
5. Presentation work already done stays as it is and is not extended: music key selection and the copied tracks, boss codex text, boss bar markers, the death fade overlay, the special-chest sprite fallback. Do not remove it and do not refine it.
6. Reviews and gates before the prototype judge logic. A missing sound, plain layout or placeholder look is not a defect. Unusable or misleading UI (cannot click, cannot tell which option is selected, text overflows so a choice is unreadable) is a functional defect.
7. Human checks before the prototype ask "does it work and can it be operated"; feel, balance, audio and looks are judged after it.

Prototype milestone ("PROTOTYPE"): reached when P2-04, P3-03 (Astra gate #1), P5-02 (Astra gate #2), P6-01 and P6-04 are done. Then the user plays the whole loop
(menu → run → cards/chests → both bosses → death → result/statistics → name entry → save → ranking → next participant) and reports what is broken or unusable.
Defects found there are fixed by OPUS before any presentation task starts. The milestone is a checkpoint, not a release: it never means full parity.

Task changes in this revision:
- P6-01 is narrowed to functional operational UI (see section 12). Its former presentation items move to the new task P6-08.
- P6-08 (new, after the prototype): settings and audio controls, tutorial/briefing copy, tooltip and codex copy, damage numbers, F3 overlay, text/layout polish.
- P6-05 (balance), P6-02, P6-06, P6-07, P6-08, P5-03/P5-04 and P6-03 all run after the prototype milestone.
- P4-03's audible part and P2-01's visual part are judged with the presentation tasks (HV-05, HV-07), not before.
- The queue now has 31 tasks (one added).

## 2. Evidence baseline and source selection

At planning time Git status was clean. CURRENT_TASK.json was idle.
PROJECT_STATE.md and saved logs report 1349 Godot checks across 27 suites and 126 Python differential checks on 2026-10-11.
These are separate totals, not a percentage of game completion.
Compile 81/0 and Funplay connection success are recorded Claude evidence, not fresh Codex runs in this planning task.
No complete human playthrough is recorded. Passing logic tests do not establish visual quality or complete parity.

Canonical source: reference/arcade/ plus reference/source_manifest.json.
The manifest identifies the snapshot origin as C:\Users\김은준PC\Downloads\Stellaria_v30.0.
An earlier conversation pointed at outputs/Stellaria_v30.0. Do not silently replace the preserved snapshot with that distribution:
first compare hashes and completeness and record discrepancies. Matching filenames or byte sizes are insufficient.
Source code takes precedence over stale README counts, screenshots, and remembered numeric values unless the user explicitly changed behavior.
Never edit the reference snapshot.

Already-established foundation: main.tscn/MainMenu, App/RunState/World/Run separation, movement/shooting, substantial basic and special combat, boss phases and attacks.
Open work includes reward receipt, special cards, death sequence, comprehensive per-card/buff parity, codex/music, event meta, operational UI, enemy parity review, final presentation and human checks.
Read live state before starting; this paragraph is a planning baseline, not a substitute for status updates.

## 3. Models and tool capabilities

These are project assignments, not claims of benchmark superiority or subscription cost.
Never infer exact Plus/Claude token budgets from percentage limits.
Official model-selection background: https://developers.openai.com/api/docs/guides/model-selection
The available Codex models reported by this host include GPT-6 Astra and GPT-5.6 Sol/Terra/Luna; use the actual model picker, not a guessed newer alias.

Assignment codes used in every task:
- OPUS: Claude Opus 5.5, the user's requested model, in local Claude Code. Confirm the actual UI model label before work.
  Use High effort when available for multi-system implementation; otherwise record the actual exposed effort.
  Availability and cost of this named Claude model have not been verified by this document.
- ASTRA-H: Codex GPT-6 Astra, High reasoning. Reserved for exactly three consolidated gates: combat integration (P3-03), event-meta integration (P5-02), and final release (P6-03).
- ASTRA-M: Codex GPT-6 Astra, Medium reasoning. Not assigned by default; use only if the user explicitly requests a smaller Astra diagnostic.
- SOL-M: Codex GPT-5.6 Sol, Medium reasoning. Quiet regression execution, mechanical tooling checks and bounded UI/input test support.
- TERRA-M: Codex GPT-5.6 Terra, Medium reasoning. Mechanical text/data edits with an explicit mapping and follow-up review.
- LUNA-M: Codex GPT-5.6 Luna, Medium reasoning. Optional summaries/log indexing only; no required implementation or sign-off task is assigned to Luna.
- HUMAN: user/tester, for input feel, audio, visuals and event acceptance.

OPUS is the default for implementation, source audits, task-level review and corrective work because the user prefers its token efficiency.
Use a fresh Opus review context when practical, and use SOL-M to run routine regressions and check evidence.
ASTRA-H is not used after every bundle. It is reserved for the three consolidated gates above; failed gates return major changes to OPUS.
If the requested model is unavailable, report it and agree on an alternative before implementation. Never silently substitute.
The agents cannot assume they changed the active model. Request a UI switch when needed and wait before implementing that task.
Before each bundle, tell the user in Korean:
"Task: <ID/name>. Implementer: <agent/model/effort>. Verifier: <agent/model/effort>. Scope: <short summary>."
After each handoff, state the next task and model.

Before implementation, read the newest `HANDOFF_LOG.md` entry and inspect the previous agent's actual changes and evidence. If the active model cannot be confirmed as the model assigned to the task, stop before implementation and explain which model the user must select.

Claude Code now has shell access according to the current recorded baseline.
Each session checks its own actual file, shell and official Funplay tools. A session without shell may inspect files and MCP,
but must mark shell-dependent checks pending and transfer them; never simulate tool results or bypass missing permissions through execute_code.
Funplay validates editor/runtime state. Shell tools run Git, headless tests, source comparisons and exports. Both are useful.

## 4. Workflow and review gates

Use one writer at a time for this shared checkout, including shared docs. CURRENT_TASK.json is a coordination signal, not an atomic lock.
If another agent holds a claim, stop dependent edits and hand off through the user. Do not automatically message or start another AI.
Work can be divided into checkpoints inside a bundle; do not alternate agents for every small function.

For each implementation bundle:
1. Read the live claim, state, dependency results and relevant original functions. Inspect git status/diff and preserve user changes.
2. Verify model selection, announce it, then claim exact files and acceptance criteria. Add model/effort to notes if schema lacks fields.
3. Implement a cohesive feature group, using source behavior and approved extensions.
4. Run compile and focused tests. Add behavioral edge tests, not tests that only restate the implementation.
5. For shared combat/state/persistence changes, run the full regression and affected Python comparisons at handoff.
6. Save evidence with unique log paths and code revision/diff identity. Record untouched unrelated failures separately.
7. Update affected state, matrix, architecture and task records; hand off as awaiting_verification.
8. For ordinary task-level review, a fresh OPUS context reviews the diff/source while SOL-M runs the documented routine regression when assigned.
9. At the three consolidated gates, ASTRA-H independently reviews all accumulated work since the previous gate. Localized gate fixes may be made there; major redesign returns to OPUS.
10. Release the claim after recording completion or a precise blocker. A handoff may name the next owner without pretending that owner has started.

Task status and feature status are different:
- TASKS: todo/claimed/implementing/awaiting_verification/verifying/blocked/done.
- CURRENT_TASK: idle/claimed/implementing/awaiting_verification/verifying/blocked/complete.
- Matrix: VERIFIED/IMPLEMENTED_NOT_VERIFIED/PARTIAL/NOT_IMPLEMENTED/DIFFERS_FROM_ORIGINAL/GODOT_EXTENSION.
Only promote the behavior actually covered by evidence. Compile success alone proves parse/compile, not gameplay.
Record evidence scope: static, compile, automated logic, runtime, human. Human checks stay pending after automated success.
Ordinary tasks require recorded Opus/Sol review evidence. Cross-model Astra review is required only at P3-03, P5-02 and P6-03.
A phase closes only when its ROADMAP exit criteria and human gates pass; a logic task may close sooner with human checks explicitly pending.

Commits: by user decision of 2026-10-12, Claude (OPUS) commits locally at sensible checkpoints on its own judgment (typically a finished task or a verified checkpoint, never a half-broken tree); Codex commits only when the user requests. Never push, delete user changes, or force-reset to make a test pass.
When uncommitted, record changed paths plus a diff/hash identity in the handoff.
If code has not changed and logs already prove the same check on the same code, do not rerun solely because an AI changed.
Docs-only work requires link/ID/JSON/diff checks, not game execution.

## 5. Quiet testing and regression policy

Use tests/Run-QuietTest.ps1 for existing GDScript suites: headless, Dummy audio, windowless process, timeout, unique log.
Example, from the project root:
    powershell -NoProfile -ExecutionPolicy Bypass -File tests/Run-QuietTest.ps1 -TestScript boss_integration_test.gd -TimeoutSeconds 120
In Codex environments requiring RTK, prefix the invocation with rtk proxy.
Discover suite names from tests/*_test.gd instead of freezing an obsolete count.

Never steal focus from Valorant or another foreground app. Do not start editor Play/Stop, a visible fixture, or audio without the user permitting that session.
Existing permission for quiet tests covers future quiet tests; it is not permission for foreground windows.
Keep the Godot editor open for MCP. Stop only test processes started by the agent.
Do not mute Windows globally or change normal game audio settings to silence tests.
Unique Godot log files are required to prevent concurrent log collisions.
Inspect Python comparison launch behavior before running it; P0-07 fixes known fixed-log/direct-launch paths.
Use official MCP tools, beginning with get_project_info when inspecting live Godot. No raw HTTP fallback.
Missing MCP means MCP checks are blocked, not that all shell work is blocked.

Verification levels:
- During implementation: compile and focused behavioral tests.
- Shared simulation/persistence handoff: full regression plus affected differentials.
- Operational UI: input/modal state tests; approved visual checks for actual layout.
- Presentation: approved screenshots/audio checks plus combat regression if shared drawing/state changed.
- Release candidate: all tests, current Python comparisons, 15/60/120-step soak where supported, human event flow and exported-build smoke test.
Simulation-step sweeps are not a claim of measured rendering FPS. Record actual performance separately.
Never count an invincible bot run as human difficulty approval.

## 6. Default remaining execution order

This order is functional-first (section 1A) and keeps three cross-model integration gates:

Before the prototype (FUNCTION track):
1. P1-01 and P0-07 — done.
2. P4-01 → P4-02 — done.
3. P4-03 and P2-01 → P4-04 fresh OPUS task-level review.
4. P2-02 OPUS card/buff/progression logic audit → P2-03 OPUS logic gap fixes → P2-04 fresh OPUS acceptance.
5. P5-01 OPUS local event meta (records, statistics, save/load, badges, name entry, ranking) with plain UI.
6. P3-01 OPUS enemy logic audit → P3-02 OPUS confirmed fixes → P3-03 ASTRA-H COMBAT GATE #1.
7. P5-02 ASTRA-H EVENT-META GATE #2.
8. P6-01 OPUS functional operational UI → P6-04 fresh OPUS UI/input review.
9. PROTOTYPE milestone: the user plays the whole loop; OPUS fixes what is broken or unusable.

After the prototype (PRESENTATION track and release):
Order set by the user on 2026-10-13 after the prototype playtest: design first, then balance, then the shared leaderboard.
10. P6-08 OPUS settings/audio controls, copy, damage numbers and UI polish.
11. P6-02 OPUS original presentation → P6-06 OPUS user-asset/theme extension → P6-07 fresh OPUS and HUMAN presentation acceptance.
12. P6-05 OPUS plus HUMAN balance rehearsal (after the design work, user decision 2026-10-13).
13. P5-03/P5-04 OPUS shared online leaderboard, after the design and balance work, when a test endpoint is supplied.
14. P6-03 ASTRA-H FINAL RELEASE GATE #3 plus HUMAN event acceptance.

P0-05 documentation cleanup is optional and may run at any idle handoff.
An audit with zero defects closes its conditional fix task as "done — no implementation required", with evidence; do not invent work.
P5 local work can proceed while the online endpoint is blocked. Never call local-only work complete online parity.
Readiness, not phase number, determines which remaining task runs next.

## 7. Foundation closure (Phase 1)

### P1-01 — Confirm source identity and baseline evidence
- Executor: OPUS. Dependencies: recorded P0-01..04 completed.
- Scope: docs/ai, reference manifest/read-only snapshot inspection, Git/log evidence. No gameplay changes.
- Confirm source completeness and hashes for the files needed by the next bundles; external copies are comparison inputs only.
- Check logs against the current code identity; do not repeat the 27-suite baseline if unchanged and sufficient.
- Resolve stale documentation conflicts: old 916 count, old "no Git" claim, old "Claude cannot run commands" assumptions.
- Acceptance: source provenance recorded, callable tool capabilities known for the session, outstanding human gates retained.
- Human gate: HV-01 menu -> play -> death -> result -> restart -> menu.
- Phase 1 is not rebuilt. Its human acceptance remains open until observed.

### P0-07 — Safe Python comparison execution
- Implementer: SOL-M; task-level reviewer: fresh OPUS in P4-02; dependencies: P1-01.
- Inspect tests/compare_arcade_*.py, existing snapshots and quiet runner.
- Make future comparisons use silent/windowless Godot with per-run logs and reliable timeout/exit handling.
- Preserve numeric comparisons and historical evidence; do not overwrite old tracked logs.
- Acceptance: affected comparisons still match, log names unique, no game window/audio, only owned processes terminated.
- This is a small tooling prerequisite, not a new gameplay phase.

## 8. Core combat and progression closure (Phase 2)

### P2-01 — Death sequence parity
- Implementer: OPUS; task-level reviewer: fresh OPUS in P4-04; dependencies: P4-02.
- Source: reference/arcade/engine.py start_death and config.py DEATH_DURATION (currently 2.6).
- Godot candidates: scripts/core/run_state.gd, run.gd, combat/world.gd; tests.
- Port timing, input lock and transition to results. Inspect simulation time vs presentation time rather than scaling all timers blindly.
- Acceptance: one result signal, correct slow-motion duration, no input during terminal transition,
  boss/player simultaneous death settled once, revive behavior matches source, restart restores normal time and state.

### P2-02 — All normal cards, buffs and progression audit
- Executor: OPUS in a dedicated audit pass; dependencies: P4-04.
- Map every one of the 126 normal card IDs to actual effects and meaningful coverage; group shared mechanics without claiming untested variants.
- Cover all 9 buff kinds, stacks/caps, cooldowns, level gates, weighted draws/luck, XP merging, treasure/normal chests,
  HP/shield/combo/score, direct-kill discovery, probability display, basic SFX event triggers.
- Compare actual Python functions with data/source_catalog.json and Godot rules/effects/state.
- Acceptance: per-ID coverage inventory and concrete logic defects; mark deliberate differences explicitly. Presentation gaps (SFX triggers, display wording, missing panels) go into one deferred list and open no fix work before the prototype (section 1A).
- Do not equate 88 assertions in card_effects_test with complete 126-card coverage.

### P2-03 — Fix confirmed core/progression gaps
- Implementer: OPUS; task-level reviewer: fresh OPUS with SOL-M regression support in P2-04; dependencies: P2-02 and P4-04.
- Implement only the audit's confirmed missing/wrong mechanics in cohesive groups.
- Special cards/reroll ownership remains P4-01; event result statistics remain P5-01; inventory/tooltips remain P6-01.
- Acceptance: each audit defect has a source reference and regression case; no double-application, stale buffs, incorrect caps or chance displays.
- Placeholder presentation is acceptable until P6, but action and feedback must be usable.

### P2-04 — Core task-level acceptance
- Executor: fresh OPUS review context with SOL-M regression support; dependencies: P2-03.
- Compile, full affected combat/card/progression regression and source comparison; test card/boss interactions after special rewards.
- Gate: no unresolved core blocker; all 126 normal cards and 9 buffs accounted for with explicit verification scope.
- Human gates: HV-01, HV-02 (a full run including at least five minutes of normal play where feasible).

## 9. Special enemies and effects closure (Phase 3)

### P3-01 — Per-enemy parity audit
- Executor: OPUS in a dedicated audit pass; dependencies: P4-04, P2-04. P5-01 may be implemented before this audit; P5-02 waits until after P3-03.
- Audit all 27 source meteor IDs, distinguishing 13/14 bosses (P4) and basic/treasure kinds (P2) to avoid duplicate implementation.
- Special families: dash/chain; shooters/laser/sniper; amplifier/accelerator; explosive; gravity lens;
  void mine; prism/barrier; pulse core; temporal; comet/trail; hatch; orbit; shockwave; rush.
- Check source movement/timing, damage/hitboxes, tell/recovery windows, burn/slow/homing/explosion effects, spawning and direct-kill unlock.
- Record original colors/silhouettes and sounds in one deferred list only; no presentation fixes before the prototype (section 1A). Detailed artwork closes in P6-02.
- Acceptance: each ID has original and Godot references, passing logic evidence or a concrete defect; no bulk promotion from one mixed test.

### P3-02 — Enemy parity fixes
- Implementer: OPUS; cross-model verifier: ASTRA-H in P3-03; dependencies: P3-01.
- Implement only audit findings, grouped by shared mechanics; avoid unrelated redesign.
- Preserve the approved temporal extension: 10 distinct bullets; initial 1–2 s straight flight;
  sample current player position once at the homing transition and turn smoothly toward that fixed point;
  no continuous retargeting; each hit schedules a meteor after a 0.8 s warning.
- Test five hits => five reservations/summons. If the existing global cap conflicts, record the policy and resolve it explicitly;
  never silently drop hits or silently remove the cap. Existing implementation is not automatic user approval of a conflict.
- Test shield-blocked contacts and death/pause boundaries against source or a documented extension policy.

### P3-03 — Combat integration gate #1
- Executor: ASTRA-H; dependencies: P3-02, P2-04, P4-04, and P5-01 implementation evidence if P5-01 has already changed combat-result data.
- Independently review accumulated Phase 2/3/4 work since the baseline, including special rewards, death, cards/buffs, bosses and every enemy family.
- Per-enemy affected tests + mixed integration, 15/60/120 simulation-step coverage where supported,
  long-run array/reservation limits, modal pause/resume, boss entry cleanup and post-boss return.
- Human gates: HV-03 visual density/dodge readability; confirm temporal bullet distinction and fair warning. These are judged after the prototype with the presentation tasks.
- Logic may pass while visual gate remains pending.

## 10. Boss completion (Phase 4)

### P4-01 — Tier-7 boss chests and four special cards
- Implementer: OPUS; task-level reviewer: fresh OPUS in P4-02 with SOL-M regression support; cross-model combat gate: P3-03; dependencies: P1-01, P0-07.
- Source: engine.py drop_chest/open_chest/choose_chest_card/apply_special/confirm_chest_card/reroll_card;
  upgrades.py SPECIAL_UPGRADES/special_choices/special_stage_text.
- Godot candidates: boss_flow.gd pending_special_rewards, run_state.gd, progression_flow.gd, card_rules.gd, run.gd and tests.
- Convert pending rewards to claimable chests and actual card effects; define queue/terminal settlement from source.
- Tier 7 is the source's separate special category, not simply another ordinary random rarity.
- Four cards, each capped at three stages: special_reroll, special_score, special_wish, special_combo.
- Preserve special-chest behavior: source apply_special allows three picks before closing.
  Do not impose the ordinary single-pick 1.55 s reveal/confirmation flow on special picks merely to reuse UI.
- Score effect multiplies CURRENT score by 1.5 per selection using source rounding, not a permanent future-score multiplier.
- Reroll: one available charge per selection; no reroll inside special draw; ordinary chest reroll stays in the same tier;
  invalid index/empty replacement pool does not consume a charge.
- Wish: up to three cards from the highest eligible available tier, obey level/ownership caps and source stage ceiling.
  Preserve pending token if no eligible pool. A "choose any exact card" redesign requires a new user decision.
- Combo protection: consume only on a source-defined qualifying hit; verify shield interactions.
- Acceptance: cap exhaustion, fewer than three available cards, repeated selections/duplicate input, two boss rewards,
  queued level-up plus chest, terminal/revive/give-up cases, and no lost/double-applied reward.
- Add meaningful special-card tests and source differential fixtures. Persistence and final art belong to later tasks.

### P4-02 — Reward task-level review
- Executor: fresh OPUS review context; SOL-M runs the documented regression/tool evidence where available; dependencies: P4-01 awaiting_verification, P0-07 implementation.
- Review source vs diff, test choice counts/stages/rounding/reroll pools, reward queue and death edges.
- Full regression when shared RunState/progression changed; affected source differential; MCP script/console checks when available.
- Acceptance: task-level evidence recorded and defects corrected or precisely handed back. Final cross-model combat promotion waits for P3-03.
- Visible chest interaction remains a pending human/runtime gate until approved inspection.

### P4-03 — Boss codex and music selection
- Implementer: OPUS; task-level reviewer: fresh OPUS in P4-04; cross-model combat gate: P3-03; dependencies: P4-02.
- Port boss pattern descriptions and direct-kill unlock; derive descriptions and health-bar phase thresholds from shared data.
- Current source thresholds: mid 50%, final 67%/34%; do not restore outdated 70%/35% screenshots.
- One audio-selection path for boss1/boss2 and sector early/mid/late variants; use source timing.
- Handle boss entry/exit, pause, death, menu/restart; no duplicate players or repeated track restart each frame.
- Selection tests are silent/headless; final mixing, mute settings and actual listening belong to P6-01/HV-05.

### P4-04 — Boss/death task-level acceptance
- Executor: fresh OPUS review context with SOL-M regression support; dependencies: P4-03, P2-01. Cross-model combat acceptance waits for P3-03.
- Confirm spawn schedule, two/three phases, basic and unique attacks, cores/tethers/compression/rotating lasers, HP bars,
  intro/pause behavior, reward receipt, death settlement, music keys and codex data.
- Ordinary ambient spawning is prohibited during bosses; intentional boss-owned summons needed for tether mechanics remain.
- Preserve source core-failure behavior (overload per source); do not revive an outdated healing rule.
- Acceptance: boss suites and relevant differentials pass; no new runtime errors in permitted inspection.
- Human gates: HV-04 both bosses' fairness/phase clarity and HV-05 music. Phase 4 remains open while these are pending.

## 11. Event meta completion (Phase 5)

### P5-01 — Local event data and participant flow
- Implementer: OPUS; cross-model event-meta verifier: ASTRA-H in P5-02; dependencies: P4-04, P2-04.
- One cohesive bundle, with checkpoints rather than an unreviewable final diff:
  A. Define an immutable end-of-run record and counters matching badges.py/run_metrics.
  B. Implement local save/load/schema migration and recoverable writes under Godot user://.
  C. Port 12 badge families, five normal grades plus special grade, red orders, threshold math and acquisition order.
  D. Implement result statistics, ID/name input with Korean IME, save confirmation, local ranking and admin flow with plain UI (section 1A): correct data and flow first; the source's tab styling, badge artwork and tooltips are presentation and wait for P6-08/P6-02.
- Follow the original participant-entry timing after reading main.py; support the required event flow after a run.
- Preserve score/survival/level/badge sorting, ties and tooltip meaning from source.
- A run ID prevents double-click save or retries creating duplicate records.
- Interrupted writes, missing/invalid JSON, unknown schema, read-only/full storage should fail visibly without losing an existing valid save.
- Fresh run resets transient combat, timescale, audio, participant draft and modal state; intentional persistent discovery follows source policy.
- Use synthetic participant data; never alter Arcade saves or actual event records.
- Special rewards reuse P4-01; do not implement a second card system.
- Acceptance: restart retains saved results; two different participants play/save/rank consecutively without leakage;
  badge results are deterministic and match boundary cases; save errors remain recoverable.

### P5-02 — Event-meta integration gate #2
- Executor: ASTRA-H; dependencies: P5-01 and P3-03.
- User decision 2026-10-12: Codex reached its usage limit, so this gate is run as a fresh Opus subagent review; cross-model (Astra) verification of P5-01 and of the user combat rules added after P3-03 is done once at P6-03.
- Review schema, record identity, counters, badge thresholds/order, ties, Unicode names, empty/invalid entries,
  IME confirmation, cancel/retry, duplicate submission and failure recovery.
- Test with isolated temporary save paths, including corrupt/missing data; no real-record destructive tests.
- Human gate: HV-06 Korean IME and two consecutive participant flows.
- Acceptance: local event requirements pass, online status stays separate until P5-04.

### P5-03 — Shared leaderboard and outbox
- Implementer: OPUS; task-level reviewer: fresh OPUS in P5-04; final cross-model gate: P6-03; dependencies: P5-02 and a designated test endpoint for live checks.
- Source: shared_scores.py and cloudflare/; inspect API/auth/schema before coding.
- Implement client protocol, persistent outbox, retry/backoff, duplicate protection, rankings, authenticated admin edit/delete as applicable to source.
- Offline-first local play must work with no endpoint. Mock transport covers timeout/retry/malformed response cases before live credentials exist.
- Never send test records to production. Do not deploy/change a backend or grant admin access without explicit user authorization.
- Acceptance: mocked behavior covered; live end-to-end proof on the supplied test service remains blocked until available.

### P5-04 — Shared leaderboard task-level acceptance
- Executor: fresh OPUS review context with SOL-M transport/test support; dependencies: P5-03 and test endpoint. Final cross-model review occurs in P6-03.
- Verify offline queue survives restart, reconnect sync occurs once, ties/identity match server rules,
  unauthorized admin actions fail, authorized test-record updates are reflected consistently.
- Human sign-off for intended event networking/admin behavior; no claim of full parity from mock-only tests.

## 12. UI, balance, presentation and release (Phase 6)

### P6-01 — Functional operational UI (before the prototype)
- Implementer: OPUS; task-level reviewer: fresh OPUS with SOL-M support in P6-04; dependencies: P2-04, P3-03, P5-02.
- Scope is what a player needs to operate the game, with plain UI (section 1A):
  menu entries for play, ranking and codices; ESC/back stack; pause and give-up confirmation; source hotkeys that trigger functions (Q give-up, R ranking, TAB report switch, 1/2/3, P, H);
  card inventory and cooldown/buff status as plain lists; probability screen data; card/meteor/boss/badge codex lists with unlock state;
  scrolling, modal focus and layered input so that exactly one modal receives input; chest and card choices that can be read and clicked;
  F11 fullscreen; minimum 960x540 and logical 1280x720 with no essential control off screen.
- Not in this task (moved to P6-08): tutorial/briefing pages, settings screen and volume/mute, tooltips and descriptive copy, damage numbers, F3 performance display, Korean spacing and layout polish, any new asset or sound.
- Do not claim final styling here.

### P6-08 — Presentation-side UI, copy and audio controls (after the prototype)
- Implementer: OPUS; task-level reviewer: fresh OPUS with SOL-M support, HUMAN for reading and listening; dependencies: PROTOTYPE milestone, P6-04.
- Tutorial/briefing pages and their buttons; settings screen with master/music/SFX volume, mute M and persistent settings;
  tooltips, codex descriptions for all meteors, card description formatting, correct Korean spacing, numbers/percentages and tooltip bounds;
  damage numbers with bounded lifetimes and useful hit feedback; F3 performance display; chest size/layer/rarity color/cropping/reveal usability;
  the death-sequence vignette and other source UI effects not ported earlier; the decision about the existing ambient loop next to the music.
- Acceptance: automated checks for settings persistence and modal/hotkey behavior; permitted screenshots; HUMAN confirms text, tooltips and audio controls.

### P6-04 — UI/input task-level acceptance
- Executor: fresh OPUS review context with SOL-M automated input/settings support; dependencies: P6-01.
- Automated modal/hotkey/settings tests and permitted screenshots; input must reach exactly one topmost modal.
- Reproduce prior unclickable save/exit reports and distinguish editor unsaved-script prompts from in-game buttons.
  An editor prompt is not proof of a gameplay UI defect; isolate it and report separately without altering the addon.
- Check enum/type and shadowing warnings, fix confirmed project warnings where appropriate.
- HUMAN verifies Korean input, scroll/tooltips, window/fullscreen transitions and basic controls.

### P6-05 — Balance and event rehearsal
- Implementer and task-level verifier: OPUS in separate passes; SOL-M runs routine regression; playtest owner: HUMAN.
- Dependencies: PROTOTYPE milestone, P6-04, current functional phase gates. Record human observations before changing balance.
- Tune difficulty, boss HP, normal/special spawns, card frequency, growth and rewards from measured playtest evidence.
- Keep original-value baseline; user-approved tuning becomes a documented difference/extension.
- Collect survival/level/score, failure cause, input issues, and rendering/performance observations for each build.
- SOL-M runs the deterministic regression and frame-step checks defined by OPUS; human decides fairness. P6-03 performs the final Astra review.
- Target at least two complete consecutive participant sessions on the event machine, including save/restart and boss checks.
- Repeat affected human checks after later art/effect changes if readability/performance changes.

### P6-02 — Original presentation restoration (deferred)
- Implementer: OPUS; task-level verifier: fresh OPUS plus SOL-M regression and HUMAN in P6-07.
- Dependencies: PROTOTYPE milestone, P6-08, and the user opening the presentation stage.
- Port original meteor/ship silhouettes and colors, boss phase evolution, nebula/background rendering,
  chest/card/badge appearance and original effect/audio cues from visuals.py/render_cache.py/space.frag/assets.
- Inspect procedural rendering, not just PNGs. Preserve hitbox/tell clarity and intentional visual distinctions.
- Original audio completeness includes missing action/UI cues; quiet automation remains silent.

### P6-06 — User-supplied theme assets and enhanced effects (extension)
- Implementer: OPUS; task-level verifier: fresh OPUS plus SOL-M regression and HUMAN in P6-07.
- Dependencies: P6-02, actual asset inventory and user's theme selection.
- Known supplied archive: C:\Users\김은준PC\Downloads\SBS - Seamless Space Backgrounds - Large 1024x1024.rar.
  Existence/content/license are not verified by this plan; inspect before import.
- Inventory images/audio, intended use, formats, rights, size and import settings.
- Apply coherent backgrounds, UI/meteor/boss visual variants, transitions and richer effects without obscuring gameplay.
- Image/sound generation or editing requires suitable tools; if unavailable record the missing asset instead of claiming creation.
- Cap particles/projectiles/trails, pool/reuse where justified, avoid clipping and test layered transparency.
- Classify user-requested redesign separately from restored original visuals; record deviations explicitly.

### P6-07 — Presentation acceptance
- Executor: fresh OPUS review context with SOL-M regression/performance evidence; HUMAN for art/audio/readability approval. Final cross-model review occurs in P6-03.
- Dependencies: P6-02 and P6-06 (or explicit user deferral of the extension).
- Inspect actual screenshots at target resolutions, boss phase silhouettes, card/chest crop and layer,
  temporal bullet distinction, effects under mixed combat, music transitions and audible levels.
- Record rendering performance on target hardware; headless throughput is not the rendered FPS.
- New visual code must preserve collisions/timing/save behavior; re-run affected tests.
- Human signs HV-03/HV-04/HV-05/HV-07 where presentation changed them.

### P6-03 — Release candidate, export and final acceptance
- Executor: ASTRA-H; HUMAN approves release; OPUS handles any major blocker returned from review.
- Dependencies: P2-04, P3-03, P4-04, P5-02, P5-04, P6-04, P6-05, P6-07, P6-08 and relevant HV sign-offs.
- If the user accepts local-only scope or defers enhanced art, record a named scoped release;
  do not silently remove dependencies or label it full six-phase completion.
- Freeze candidate identity, compile, full regression, source comparisons, quiet soak and known-issue review.
- Export Windows using actual available templates; test exported package separately from the editor.
- Check clean launch, controls, fonts/assets/audio availability, normal saves, restart and offline behavior;
  no dependence on developer absolute paths, debug MCP server, reference snapshot or test fixtures.
- Build must not ship credentials, real participant records, dev logs or source-only test assets.
- Record build location, engine version, revision, test logs, known limitations and recovery instructions.
- No untriaged crash, progression blocker, data-loss defect or broken primary control.
- User performs menu -> run -> cards/chests -> bosses/death -> statistics -> name/save -> ranking -> next participant.
- Completion means all required matrix rows and phase exit criteria have scoped evidence and human gates are signed.

## 13. Bounded maintenance and model substitutions

P0-05 (TERRA-M; review OPUS): condense legacy documents into pointers only if needed.
Preserve historical evidence and protected Funplay sections. Funplay-generated skill refresh uses its supported tool only if requested/needed.
SOL-M may take a bounded UI wiring subtask from P6-01 after OPUS specifies exact interfaces and acceptance checks.
Record that subdivision in TASKS/CURRENT_TASK; it does not silently transfer the parent bundle.
LUNA-M is optional for summaries/indexing; never allocate core combat, persistence, security-sensitive admin flow or final verification to it by default.
Escalate bounded tasks to OPUS by default. Use ASTRA-H outside the three gates only after the user explicitly approves the extra usage.

## 14. Required handoff payload and reusable prompts

Every handoff records task ID, actual agent/model/effort, code identity, changed files, source functions,
commands/MCP calls, log paths, pass/fail counts, unresolved defects, evidence scope, human items, and exact next task/model.
Elapsed time and exposed usage counters may be recorded; never invent hidden token counts or quota-to-token conversions.

The user-facing final report must be in Korean and explicitly state: work performed, the exact completion boundary, incomplete or unverified scope, changed files, test/MCP/human evidence, overall queue progress as done/total and a percentage, the next task and assigned model, and any action required from the user.

Implementation prompt:
"Read AGENTS.md, CLAUDE.md and docs/ai/{PROJECT_STATE.md,CURRENT_TASK.json,TASKS.md,MASTER_PLAN.md,TEST_PROTOCOL.md}.
Use the assigned model for <TASK-ID>. Confirm tools and dependencies, announce the model, claim the files,
implement that bundle, run relevant checks, and hand off with evidence. Preserve quiet testing and approved extensions."

Verification prompt:
"Read the shared documents and <TASK-ID>'s implementation handoff. Use the assigned task-level review model.
For ordinary tasks use a fresh Opus review context and Sol for routine regression; use Astra High only for P3-03, P5-02 or P6-03 unless the user approves extra usage.
Review original source and changes, reuse valid current evidence, close coverage gaps, fix localized defects, and update scoped verification status. Report the next task and model."

## 15. Planning-task validation and limits

This plan must be checked for unique task IDs, valid dependency targets, acyclic dependencies,
coverage of all six phases, explicit model assignments, reachable document links and a consistent idle/claim state.
No gameplay acceptance is upgraded by writing this document.
Planning-time validation is recorded separately in HANDOFF_LOG.md.
