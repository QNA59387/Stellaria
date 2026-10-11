# TASKS

Live queue, task status and ownership. Detailed scope and acceptance criteria live in [MASTER_PLAN.md](MASTER_PLAN.md).
Phase exit criteria: [ROADMAP.md](ROADMAP.md). Observed results: [PROJECT_STATE.md](PROJECT_STATE.md).
The original seven-row queue has been expanded without renaming its task IDs. Phase number is not execution order.

## Rules

- One writer in this checkout at a time, including coordination documents. Read CURRENT_TASK.json before editing.
- Claim implementation work with explicit files and acceptance checks; release or transfer on handoff.
- Task statuses: todo, claimed, implementing, awaiting_verification, verifying, blocked, done.
- CURRENT_TASK.json uses complete (not done) when an active task finishes, then idle after release.
- Feature verification status is separate; completing a task does not close a phase or satisfy its human gates.
- Announce task, implementing model/effort and verifying model/effort before each bundle.
- User decision 2026-10-12: when Codex finishes a task, Claude detects it from CURRENT_TASK.json / TASKS.md / HANDOFF_LOG.md, checks the result itself, and continues with its next assigned task without waiting for the user to say so. Codex must therefore record completion in those files before stopping.
- User decision 2026-10-12: every task assigned to a "fresh OPUS review context" is run as a subagent (model Opus) spawned by the implementing Claude session right after it commits; the implementer waits for the review result before starting the next implementation task (same checkout, and the next task depends on the result). Astra High gates stay with Codex.
- User request 2026-10-12: at the end of every task report, in Korean, the next task, which agent/model runs it, what the user has to do, and overall progress (queue tasks done / total, as a percentage).
- Every task report must also state what was changed, exactly which acceptance criteria and phase scope are complete, what remains incomplete or unverified, changed files, and test/MCP/human evidence. Do not use a vague "completed" label.
- Before starting, inspect the latest `HANDOFF_LOG.md` entry and the previous agent's actual diff and evidence. If the active model does not match the task assignment, stop before implementation and tell the user which model to select.
- Verify the active model; this file does not automatically change it. Do not start the next model's work before switching.
- Creating this plan authorizes documentation only. Implementation begins on the user's subsequent instruction to proceed.
- Keep done entries for stable ID/history references, with evidence in HANDOFF_LOG.md.
- Code changes determine regression scope. Reuse valid existing evidence; do not replay all completed work at every handoff.

## Model key

- OPUS: user's requested Claude Opus 5.5 in Claude Code; confirm actual availability/UI label; High effort if offered, otherwise record actual.
- ASTRA-H: Codex GPT-6 Astra / High; reserved for P3-03, P5-02 and P6-03.
- ASTRA-M: Codex GPT-6 Astra / Medium; no default task, use only by explicit user request.
- SOL-M: Codex GPT-5.6 Sol / Medium; routine regression/tooling support.
- TERRA-M: Codex GPT-5.6 Terra / Medium.
- LUNA-M: Codex GPT-5.6 Luna / Medium; optional summaries only, no required implementation or final gate.
- HUMAN: user/tester. Full policy and substitutions: MASTER_PLAN.md section 3.

## Completed baseline

- P0-01 — Coordination setup: done, Claude Opus, per existing handoff.
- P0-02 — Stale/unlogged suites: done, Claude Opus (transferred from Codex by user).
- P0-03 — Regression baseline: done, Claude Opus; Godot 1349 and Python 126 are separate counts.
- P0-04 — Local Git baseline: done, Claude Opus, baseline 3aee103.
- P0-06 — Detailed joint master plan: done after document consistency checks; Codex planning task, no gameplay verification.
- P1-01 — Source identity and baseline evidence: done 2026-10-12, Claude Opus 5.5; snapshot matches manifest by SHA-256, prior logs reused. HV-01 still pending.
- P0-07 — Safe Python comparison execution: done 2026-10-12, Codex Sol Medium; all four comparisons use the quiet runner, 126/0 passed, historical fixed logs preserved.
- P4-01 — Tier-7 boss chests and four special cards: done 2026-10-12, Claude Opus 5.5 (commit 7e36715); accepted by P4-02. Logic only; HV-04 and the P3-03 combat gate still apply.
- P4-02 — Reward task-level review: done 2026-10-12, fresh Claude Opus 5.5 review context; accepted with one localized fix (`run.gd` `_confirm_chest_card`); 28 suites 1462/0, 5 differentials 181/0.

## NOW

P4-01 and P4-02 are done (CURRENT_TASK.json: idle). P4-02 accepted the boss rewards with one localized fix; its changes are uncommitted until the parent Claude session commits them.
Next execution: P4-03 (boss codex and music selection) and P2-01 (death sequence parity), both OPUS. P2-01 note from P4-02: the source opens a chest touched while the ship is dying and then never finishes the run; do not port that.
ASTRA-H runs only at P3-03 combat gate, P5-02 event-meta gate, and P6-03 final release gate unless the user approves extra use.
P1-01 reused the 2026-10-11 baseline (code unchanged); the full baseline was not repeated.

## NEXT / LATER — default order

### P0-07 — Safe Python comparison execution

- Model: SOL-M; fresh OPUS reviews in P4-02
- Status: done 2026-10-12; 126/0 differential checks, unique quiet logs, historical logs unchanged
- Depends on: P1-01 (done)
- Scope and acceptance: MASTER_PLAN.md task P0-07.

### P4-01 — Tier-7 boss chests and four special cards

- Model: OPUS; fresh OPUS reviews in P4-02; P3-03 is cross-model combat gate
- Status: done 2026-10-12; accepted by P4-02. Implementer evidence 28 suites 1435/0, 5 differentials 177/0, compile 83/0 was reproduced by the reviewer on the unmodified commit
- Depends on: P1-01 (done), P0-07 (done)
- Scope and acceptance: MASTER_PLAN.md task P4-01.

### P4-02 — Reward task-level review

- Model: fresh OPUS review context + SOL-M regression support
- Status: done 2026-10-12; accepted with fixes. Reviewer evidence after the fix and added tests: 28 suites 1462/0, 5 differentials 181/0, compile 83/0 (`validation/20261012-p4-02-regression-summary.log`). SOL-M regression support was not used; the reviewer ran the regression itself
- Depends on: P4-01
- Scope and acceptance: MASTER_PLAN.md task P4-02.

### P4-03 — Boss codex and music selection

- Model: OPUS; fresh OPUS reviews in P4-04; P3-03 is cross-model combat gate
- Status: todo
- Depends on: P4-02
- Scope and acceptance: MASTER_PLAN.md task P4-03.

### P2-01 — Death sequence parity

- Model: OPUS; fresh OPUS reviews in P4-04; P3-03 is cross-model combat gate
- Status: todo
- Depends on: P4-02
- Scope and acceptance: MASTER_PLAN.md task P2-01.

### P4-04 — Boss and death integration acceptance

- Model: fresh OPUS review context + SOL-M regression support
- Status: todo
- Depends on: P4-03, P2-01
- Scope and acceptance: MASTER_PLAN.md task P4-04.

### P2-02 — Audit every normal card, buff and progression rule

- Model: OPUS dedicated audit pass
- Status: todo
- Depends on: P4-04
- Scope and acceptance: MASTER_PLAN.md task P2-02.

### P2-03 — Fix confirmed core/progression gaps

- Model: OPUS; fresh OPUS reviews in P2-04 with SOL-M regression support
- Status: todo
- Depends on: P2-02
- Scope and acceptance: MASTER_PLAN.md task P2-03.

### P2-04 — Core task-level acceptance

- Model: fresh OPUS review context + SOL-M regression support
- Status: todo
- Depends on: P2-03
- Scope and acceptance: MASTER_PLAN.md task P2-04.

### P5-01 — Local event data, statistics, identity, badges, ranking and saves

- Model: OPUS; P5-02 is the cross-model event-meta gate
- Status: todo
- Depends on: P4-04, P2-04
- Scope and acceptance: MASTER_PLAN.md task P5-01.

### P3-01 — Per-enemy parity audit

- Model: OPUS dedicated audit pass
- Status: todo
- Depends on: P4-04, P2-04
- Scope and acceptance: MASTER_PLAN.md task P3-01.

### P3-02 — Confirmed enemy fixes and temporal extension checks

- Model: OPUS; P3-03 is the cross-model combat gate
- Status: todo
- Depends on: P3-01
- Scope and acceptance: MASTER_PLAN.md task P3-02.

### P3-03 — Combat integration gate #1

- Model: ASTRA-H
- Status: todo
- Depends on: P3-02, P2-04, P4-04; include P5-01 evidence if it already changed combat-result data
- Scope and acceptance: MASTER_PLAN.md task P3-03.

### P5-02 — Event-meta integration gate #2

- Model: ASTRA-H
- Status: todo
- Depends on: P5-01, P3-03 (per MASTER_PLAN.md task P5-02)
- Scope and acceptance: MASTER_PLAN.md task P5-02.

### P6-01 — Operational UI, tutorial, settings, input and panels

- Model: OPUS; fresh OPUS reviews in P6-04 with SOL-M support
- Status: todo
- Depends on: P2-04, P3-03, P5-02
- Scope and acceptance: MASTER_PLAN.md task P6-01.

### P6-04 — UI/input acceptance

- Model: fresh OPUS review context + SOL-M + HUMAN
- Status: todo
- Depends on: P6-01
- Scope and acceptance: MASTER_PLAN.md task P6-04.

### P6-05 — Balance and event rehearsal

- Model: OPUS + HUMAN; SOL-M routine regression; P6-03 final Astra gate
- Status: todo
- Depends on: P6-04
- Scope and acceptance: MASTER_PLAN.md task P6-05.

### P6-02 — Original presentation restoration

- Model: OPUS; fresh OPUS + SOL-M + HUMAN verify in P6-07
- Status: blocked
- Depends on: P6-04; user opens presentation stage after gameplay parity
- Scope and acceptance: MASTER_PLAN.md task P6-02.

### P6-06 — User-supplied theme assets and enhanced effects

- Model: OPUS; fresh OPUS + SOL-M + HUMAN verify in P6-07
- Status: blocked
- Depends on: P6-02; asset inventory and user theme choice
- Scope and acceptance: MASTER_PLAN.md task P6-06.

### P6-07 — Presentation acceptance

- Model: fresh OPUS review context + SOL-M + HUMAN
- Status: todo
- Depends on: P6-02, P6-06 or explicit scoped deferral
- Scope and acceptance: MASTER_PLAN.md task P6-07.

### P5-03 — Shared leaderboard and persistent outbox

- Model: OPUS; fresh OPUS reviews in P5-04; P6-03 final Astra gate
- Status: todo
- Depends on: P5-02; designated endpoint for live checks
- Scope and acceptance: MASTER_PLAN.md task P5-03.

### P5-04 — Shared leaderboard acceptance

- Model: fresh OPUS review context + SOL-M + HUMAN
- Status: blocked
- Depends on: P5-03; designated test endpoint
- Scope and acceptance: MASTER_PLAN.md task P5-04.

### P6-03 — Release candidate, export and final acceptance

- Model: ASTRA-H + HUMAN; OPUS for major returned defects (final gate #3)
- Status: todo
- Depends on: P2-04, P3-03, P4-04, P5-02, P5-04, P6-04, P6-05, P6-07; HV sign-offs
- Scope and acceptance: MASTER_PLAN.md task P6-03.

### P0-05 — Optional legacy-document pointer cleanup

- Model: TERRA-M; OPUS review
- Status: todo
- Depends on: idle handoff; no active implementation
- Scope and acceptance: MASTER_PLAN.md task P0-05.

## BLOCKED / conditional work

- User decision 2026-10-12: the Cloudflare shared leaderboard (P5-03/P5-04) is deferred until the base game is fully built; do not start it earlier, including mock work, without a new instruction. Live checks additionally require a designated test event/endpoint.
- P5-04 remains blocked until that endpoint is available. No test writes to production.
- P6-02/P6-06 remain deferred until functional parity and the user's presentation-stage instruction.
- Visible play/stop or audible tests require permission for that session; quiet/headless testing may proceed.
- Missing human results do not block unrelated logic work but do block the corresponding full phase/release claim.

## HUMAN VERIFICATION REQUIRED

- HV-01: menu -> play -> death -> result -> restart -> menu (Phases 1/2).
- HV-02: complete run including at least five minutes of normal play where feasible; card/chest clarity (Phase 2).
- HV-03: mixed special-enemy readability, visual density, temporal tell/hit/summon behavior (Phase 3).
- HV-04: both bosses; fairness, phase clarity, boss rewards (Phase 4).
- HV-05: audible boss/sector music transitions and levels (Phases 4/6).
- HV-06: result -> Korean ID/name entry at source-defined stage -> save -> ranking -> next participant, twice (Phase 5).
- HV-07: final balance/presentation, 960x540, fullscreen and event resolution (Phase 6).
- HV-08: shared leaderboard/admin behavior on the test service (Phase 5 online).
- HV-09: exported Windows build on the event machine; start-to-record flow and next participant (Phase 6 release).
- All currently pending unless PROJECT_STATE.md contains later explicit human results.
