# TASKS

2026-10-21 SFX R4 B user selection applied to four cues; runtime378/0, pack465/0, other54 WAVs unchanged. Awaiting in-game HUMAN listening; next current Codex scoped tuning. Queue22/31 (71.0%) unchanged. Details SFX_20261021.md.

2026-10-21 latest SFX clean-r3: user feedback implemented; dry differentiated audio, per-entry hover, single tab transition click. Runtime 378/0, pack 455/0, browser65 passed. Awaiting HUMAN listening/independent review; next current Codex scoped adjustment if requested (model/effort not exposed). Overall22/31 (71.0%), no phase closure. See SFX_20261021.md; older measurements below historical.

2026-10-21 user-assigned audio subtask SFX-20261021: production/integration complete, awaiting human listening and independent review. 54 cues / 64 WAVs plus listening catalog; audio 364/0 headless, 366/0 no-window, package 452/0. Full game regression still has the same five pre-existing failures. See [SFX_20261021.md](SFX_20261021.md). Existing queue remains 22/31 (71.0%); no phase promotion.

Latest P6-06 A/B: validation/20261014-background-recede-background-before.png vs -after.png. Background grading only, meteor shader unchanged; user chooses look next. Codex follow-up, effort not exposed;22/31 unchanged.

Latest visual checkpoint: validation/20261014-nebula-fill-game.png; less white highlight, navy/violet shadow and broad weak cool fill. Await user look approval; next current Codex scoped tuning, effort not exposed.22/31 unchanged.

Newest P6-06 capture: validation/20261014-stellar-key-game.png. Star-position-based warm key and reduced lower magenta reflection; user appearance approval next. Current Codex for scoped follow-up (effort not exposed),22/31 unchanged.

Latest P6-06 evidence: 20261014-crater-occlusion-sheet.png / -game-game.png, cavity floor illumination capped while retaining v1 exterior lighting. Shader-only visual mitigation; user review pending. Next current Codex on feedback, queue22/31 unchanged.

Latest appearance evidence: validation/20261014-v1-contrast-game.png (stronger key, deeper shadows, v1 artwork untouched). P6-06 awaits human judgment; next optional tuning current Codex, effort not exposed. 22/31 unchanged.

Current P6-06: v2 rejected; v1 restored and relit only. Use validation/20261014-v1-relit-final-game.png for user judgment. Next requested tuning stays with Codex; no automatic acceptance. Queue22/31, idle.

Newest visual checkpoint: painted v2 reduces small facets and strengthens localized pink/magenta reflection; validation/20261014-painted-v2-game.png is current. Theme 58/0, painted 12/0, MCP 26/0. P6-06 awaits user visual judgment; Codex handles next requested adjustment, effort not exposed. Queue remains 22/31; no automatic phase completion.

Latest P6-06 checkpoint (2026-10-14): painted ordinary sprites installed with separate albedo/normal, three size-class pigments, rotation-safe world lighting and bounded halo. Theme 58/0 and painted lifecycle 12/0; hidden gameplay/crowd/rotation captures in validation/20261014-painted-*. User appearance acceptance remains NEXT. One shared painted silhouette, independent variant artwork still incomplete. No full-suite rerun or queue promotion; 22/31, claim idle. See PROJECT_STATE newest checkpoint.

Live queue, task status and ownership. Detailed scope and acceptance criteria live in [MASTER_PLAN.md](MASTER_PLAN.md).
Phase exit criteria: [ROADMAP.md](ROADMAP.md). Observed results: [PROJECT_STATE.md](PROJECT_STATE.md).
The original seven-row queue has been expanded without renaming its task IDs. Phase number is not execution order.

## Rules

- One writer in this checkout at a time, including coordination documents. Read CURRENT_TASK.json before editing.
- Claim implementation work with explicit files and acceptance checks; release or transfer on handoff.
- Task statuses: todo, claimed, implementing, awaiting_verification, verifying, blocked, done.
- CURRENT_TASK.json uses complete (not done) when an active task finishes, then idle after release.
- Feature verification status is separate; completing a task does not close a phase or satisfy its human gates.
- Functional-first (user decision 2026-10-12, MASTER_PLAN.md section 1A): until the PROTOTYPE milestone build rules, data and plain operable UI only. No new sound, copy, effect, asset or appearance work; audits record presentation gaps without fixing them; a missing sound or plain look is not a review defect, unusable UI is.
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
- P4-03 — Boss codex and music selection: done 2026-10-12, Claude Opus 5.5 (commit 8aaef15); accepted with one fix by P4-04 (phase markers were hidden by the bar tint). Logic only; HV-04, HV-05 and the P3-03 combat gate still apply.
- P2-01 — Death sequence parity: done 2026-10-12, Claude Opus 5.5 (commit 1f2f795); accepted by P4-04 with no code change. Logic only; HV-01 and the P3-03 combat gate still apply.
- P4-04 — Boss and death task-level acceptance: done 2026-10-12, fresh Claude Opus 5.5 review context; 30 suites 1590/0, 7 differentials 206/0, compile 88/0.
- P2-02 — Card, buff and progression logic audit: done 2026-10-12, Claude Opus 5.5; 340 source comparisons (322 equal), report `docs/ai/P2-02_CARD_AUDIT.md`, findings F1-F7 handed to P2-03. No gameplay file changed.
- P2-03 — Fixes for audit findings F1-F7: done 2026-10-12, Claude Opus 5.5 (commit 1b63dde); accepted by P2-04. Logic only; HV-02 and the P3-03 combat gate still apply.
- P2-04 — Core task-level acceptance: done 2026-10-12, fresh Claude Opus 5.5 review context; audit and fixes accepted with one more fix (R1 leech order) and harness repairs (R2-R4); 31 suites 1654/0, 8 differentials 574/0, compile 90/0. HV-01 and HV-02 pending.
- P3-01 — Per-enemy logic audit: done 2026-10-12, Claude Opus 5.5; 214 source comparisons (187 equal), report `docs/ai/P3-01_ENEMY_AUDIT.md`. No gameplay file changed.

## NOW

Latest checkpoint: standalone large meteor art sample created by Codex after the user's approval of the art-first workflow. View `validation/20261014-art-v1-comparison.png` (current procedural / proposed PNG). Await user appearance judgment; then build aligned lighting data and variants. No live-game sprite replacement yet. `P6-06_METEOR_ART_SAMPLE.md` has the asset, prompt, clean capture evidence and limits. This supersedes the older visual checkpoint descriptions below.

2026-10-14 Codex follow-up supersedes the waiting description below: the user asked Codex to take over iterative meteor lighting/facet refinement. Implemented and captured in five rounds; ownership now idle. Official MCP compile 118/0, focused theme suite 58/0, final hidden/silent capture clean. Inspect `validation/20261014-codex-rock-final-game.png` and `-sample.png`. User visual acceptance of P6-06 remains pending. Read `P6-06_METEOR_REFINEMENT.md` before continuing; changes are uncommitted. No next-task automatic implementation is authorized by this visual handoff. Queue remains 22/31.

WAITING FOR THE USER (2026-10-14): sixth theme pass per the user's third brief of that day is committed. The user's backdrop picture is applied (`assets/theme/background.png`, 1672x941). Meteors are carved shapes (rim chamfer, inner faces leaning different ways, craters with lip, wall and floor) lit per pixel from the upper right by `shaders/rocklight.gdshader`; six shapes per size in mint, coral and blue-lavender. Screenshots: `validation/20261014-v3-*.png`, the reference sample first (`-v3-sample.png`).
Needed from the user: the verdict on the meteors (colour strength, number of faces, crater depth, small meteors); optionally a backdrop picture of at least 1920x1080.
Then: special kinds and bosses in the same manner if wanted, menu/panels/cards/result styling, the rest of P6-08 (settings and volume, codex copy, damage numbers, F3), P6-07.
Also committed and waiting for the user's look: five event badges, five-tab leaderboard, hands-on tutorial.
Order after the presentation work: P6-05 (balance), P5-03/P5-04 (shared leaderboard), P6-03 (Astra final gate).
The queue has 31 tasks since plan 1.1. 22 of 31 are done.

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
- Status: done 2026-10-12; accepted with fixes by P4-04 (boss-bar phase markers were invisible on the filled part of the bar; fixed in `run.gd`). Implementer evidence 29 suites 1522/0, 6 differentials 189/0, compile 86/0. Open for later tasks: no menu music and the extra `ambient.wav` loop (P6-08/HV-05)
- Depends on: P4-02 (done)
- Scope and acceptance: MASTER_PLAN.md task P4-03.

### P2-01 — Death sequence parity

- Model: OPUS; fresh OPUS reviews in P4-04; P3-03 is cross-model combat gate
- Status: done 2026-10-12; accepted by P4-04 without code changes. Implementer evidence 30 suites 1578/0, 7 differentials 201/0, compile 88/0 was reproduced by the reviewer on the unmodified commit
- Depends on: P4-02 (done)
- Scope and acceptance: MASTER_PLAN.md task P2-01.

### P4-04 — Boss and death integration acceptance

- Model: fresh OPUS review context + SOL-M regression support
- Status: done 2026-10-12; P4-03 accepted with one fix, P2-01 accepted. Reviewer evidence after the fix and added tests: 30 suites 1590/0, 7 differentials 206/0, compile 88/0 (`validation/20261012-p4-04-regression-summary.log`). SOL-M regression support was not used; the reviewer ran the regression itself. HV-01, HV-04, HV-05 pending
- Depends on: P4-03, P2-01
- Scope and acceptance: MASTER_PLAN.md task P4-04.

### P2-02 — Audit every normal card, buff and progression rule

- Model: OPUS dedicated audit pass
- Status: done 2026-10-12 (audit report with seven findings)
- Depends on: P4-04
- Scope and acceptance: MASTER_PLAN.md task P2-02.

### P2-03 — Fix confirmed core/progression gaps

- Model: OPUS; fresh OPUS reviews in P2-04 with SOL-M regression support
- Status: done 2026-10-12; accepted by P2-04 (every fix read against the source; F2/F5/F6/F7 keys revert-proved)
- Depends on: P2-02
- Scope and acceptance: MASTER_PLAN.md task P2-03.

### P2-04 — Core task-level acceptance

- Model: fresh OPUS review context + SOL-M regression support
- Status: done 2026-10-12; accepted with one more fix (R1) and harness repairs (R2-R4, `docs/ai/P2-02_CARD_AUDIT.md` section 10). Reviewer evidence: 31 suites 1654/0, 8 differentials 574/0, compile 90/0 (`validation/20261012-p2-04-regression-summary.log`). Human gates HV-01 and HV-02 still pending
- Depends on: P2-03
- Scope and acceptance: MASTER_PLAN.md task P2-04.

### P5-01 — Local event data, statistics, identity, badges, ranking and saves

- Model: OPUS; P5-02 is the cross-model event-meta gate
- Status: awaiting_verification since 2026-10-12; implementer evidence: 33 suites 1747/0, 10 differentials 688/0, compile 99/0
- Depends on: P4-04, P2-04
- Scope and acceptance: MASTER_PLAN.md task P5-01.

### P3-01 — Per-enemy parity audit

- Model: OPUS dedicated audit pass
- Status: done 2026-10-12 (audit report with four fix findings and one decision item)
- Depends on: P4-04, P2-04
- Scope and acceptance: MASTER_PLAN.md task P3-01.

### P3-02 — Confirmed enemy fixes and temporal extension checks

- Model: OPUS; P3-03 is the cross-model combat gate
- Status: done 2026-10-12 (accepted at P3-03; the cap policy was replaced by the user's summon rule)
- Depends on: P3-01
- Scope and acceptance: MASTER_PLAN.md task P3-02.

### P3-03 — Combat integration gate #1

- Model: ASTRA-H
- Status: done 2026-10-12. Codex Astra review + G1 fix (`P3-03_COMBAT_REVIEW.md`); blocker resolved by the user's summon rule, implemented by Claude Opus (35 suites 1850/0, 12 comparisons 920/0). The summon rule itself has implementer evidence only.
- Depends on: P3-02, P2-04, P4-04; include P5-01 evidence if it already changed combat-result data
- Scope and acceptance: MASTER_PLAN.md task P3-03.

### P5-02 — Event-meta integration gate #2

- Model: ASTRA-H
- Status: done 2026-10-12 as a fresh Opus subagent review (user decision; Astra verification moved to P6-03). Seven defects fixed, `tests/event_meta_gate_test.gd` 131/0.
- Depends on: P5-01, P3-03 (per MASTER_PLAN.md task P5-02)
- Scope and acceptance: MASTER_PLAN.md task P5-02.

### P6-01 — Functional operational UI (menus, back stack, hotkeys, plain lists, input focus)

- Model: OPUS; fresh OPUS reviews in P6-04 with SOL-M support
- Status: done 2026-10-13 (accepted at P6-04)
- Depends on: P2-04, P3-03, P5-02
- Scope and acceptance: MASTER_PLAN.md task P6-01 (narrowed in plan 1.1; presentation items moved to P6-08).

### P6-04 — UI/input acceptance

- Model: fresh OPUS review context + SOL-M + HUMAN
- Status: done 2026-10-13, fresh Opus subagent review, PASS WITH FIXES (`tests/ui_input_gate_test.gd` 123/0). Human checks of mouse, IME, scrolling and fullscreen stay open.
- Depends on: P6-01
- Scope and acceptance: MASTER_PLAN.md task P6-04.

### PROTOTYPE milestone (checkpoint, not a task)

- Reached when P2-04, P3-03, P5-02, P6-01 and P6-04 are done. HUMAN plays menu → run → cards/chests → both bosses → death → result → name entry → save → ranking → next participant and reports what is broken or unusable; OPUS fixes those before any task below starts.

### P6-08 — Presentation-side UI, copy and audio controls

- Model: OPUS; fresh OPUS review with SOL-M support + HUMAN
- Status: blocked (after the PROTOTYPE milestone)
- Depends on: PROTOTYPE milestone, P6-04
- Scope and acceptance: MASTER_PLAN.md task P6-08.

### P6-05 — Balance and event rehearsal

- Model: OPUS + HUMAN; SOL-M routine regression; P6-03 final Astra gate
- Status: blocked (after the PROTOTYPE milestone)
- Depends on: PROTOTYPE milestone, P6-04
- Scope and acceptance: MASTER_PLAN.md task P6-05.

### P6-02 — Original presentation restoration

- Model: OPUS; fresh OPUS + SOL-M + HUMAN verify in P6-07
- Status: blocked
- Depends on: PROTOTYPE milestone, P6-08; user opens presentation stage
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
- Depends on: P2-04, P3-03, P4-04, P5-02, P5-04, P6-04, P6-05, P6-07, P6-08; HV sign-offs
- Scope and acceptance: MASTER_PLAN.md task P6-03.

### P0-05 — Optional legacy-document pointer cleanup

- Model: TERRA-M; OPUS review
- Status: todo
- Depends on: idle handoff; no active implementation
- Scope and acceptance: MASTER_PLAN.md task P0-05.

## BLOCKED / conditional work

- P3-03: temporal contacts at the 20-meteor ceiling are dropped by current code (18 live + 5 contacts -> 2 reservations). User must choose preserve-all queued spawns, bypass the live cap, or explicitly accept dropping contacts. Do not silently choose, mark the gate done, start P5-02, or let Claude start dependent P6-01 before resolution.

- User decision 2026-10-12: the Cloudflare shared leaderboard (P5-03/P5-04) is deferred until the base game is fully built; do not start it earlier, including mock work, without a new instruction. Live checks additionally require a designated test event/endpoint.
- P5-04 remains blocked until that endpoint is available. No test writes to production.
- P6-08, P6-05, P6-02, P6-06 and P6-07 wait for the PROTOTYPE milestone (plan 1.1, functional-first); P6-02/P6-06 additionally need the user's presentation-stage instruction.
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
