# TASKS

Rules:
- One owner per task. Claude and Codex never edit the same task's files at the same time.
- Claim a task in `CURRENT_TASK.json` before changing implementation files; clear or transfer it when handing off.
- Statuses: `todo`, `claimed`, `implementing`, `awaiting_verification`, `verifying`, `blocked`, `done`.
- A task is `done` only with evidence (log path, MCP result, or human sign-off) written in `HANDOFF_LOG.md`.
- IDs: `P<phase>-<nn>`. `P0` = coordination/infrastructure. `HV-<nn>` = human verification.

Owners: `Claude Opus`, `Codex Astra`, `Codex Sol/Terra`, `Human`.

Completed tasks move to `HANDOFF_LOG.md` only. Done so far: `P0-01` coordination setup, `P0-02` stale/unlogged suites re-run, `P0-03` full regression baseline, `P0-04` Git baseline `3aee103` (all 2026-10-11, Claude Opus; P0-02/03 transferred from Codex Astra by user decision).

---

## NOW

_Nothing claimed. `P4-01` is next and waits for user approval._

## NEXT

### P4-01 — Boss rewards: special chest and special cards (first Claude bundle)
- Owner: Claude Opus · Status: todo · Depends on: P0-02 and P0-04 (both done) · needs user approval before claiming
- Scope: the 4 tier-7 card definitions already exist in `data/source_catalog.json` (`upgrades`, tier 7) but no code uses them. Port the behavior of `SPECIAL_UPGRADES` from `reference/arcade/upgrades.py` (`special_reroll`, `special_score`, `special_wish`, `special_combo`, 3 stacks each, stage texts) and `special_choices`; convert `pending_special_rewards` (written in `scripts/combat/boss_flow.gd`) into a real tier-7 chest opening using the original `open_chest`/`choose_chest_card`/`confirm_chest_card` flow (`engine.py`); apply effects (right-click reroll counter, score ×1.5, wish = next draw offers highest allowed tier, combo protection). Handle simultaneous death, duplicate claims, and result-screen settlement. Add a new test suite and a Python differential case.
- Out of scope: persistence, badges, leaderboard (Phase 5); final chest art.
- Acceptance: new suite passes quietly; Python differential matches for chest choices and each effect; `phase2_*`, `boss_*`, `card_effects` suites still pass; `SOURCE_PARITY_MATRIX.md` rows updated to `IMPLEMENTED_NOT_VERIFIED` (Codex promotes to `VERIFIED`).
- Open policy question carried from `docs/SOURCE_AUDIT.md` #3: `special_wish` follows current code (up to 3 cards of highest allowed tier). Do not change without user decision.

### P4-02 — Verify boss rewards bundle (Codex follow-up to P4-01)
- Owner: Codex Astra · Status: todo · Depends on: P4-01 `awaiting_verification`
- Scope: independent review of P4-01 diff; full regression; Funplay `get_script_errors`, `get_console_logs`; runtime inspection of chest state with `query_runtime_node` only if the user permits a play session; edge cases: death in the same tick as the boss kill, revive, quitting with an unopened chest, two bosses' chests in one run.
- Acceptance: evidence logged; matrix rows promoted to `VERIFIED` or tasks opened for defects.

### P4-03 — Boss codex entries and boss music hooks
- Owner: Claude Opus · Status: todo · Depends on: P4-02
- Scope: codex descriptions for ID 13/14 (phase thresholds 50% / 67%·34% shared with health-bar data); music selection matching `main.py` (`boss1`, `boss2`, sector `early/mid/late` + variant by minute) behind a single audio controller that is silent in headless tests.
- Acceptance: unit tests for music key selection; no audio device opened in quiet tests; audible check deferred to HV.

### P2-01 — Death sequence parity
- Owner: Claude Opus · Status: todo · Depends on: P4-01
- Scope: original `start_death` slow-motion sequence (`DEATH_DURATION`) replaces the instant result, keeping simultaneous-death settlement correct.
- Acceptance: tests for timing, input lock, and settlement; matrix row moves off `DIFFERS_FROM_ORIGINAL`.

## LATER

- **P5-01** (Claude Opus) — Event meta data system: run statistics, ID/name entry with Korean IME, local storage with corrupt-file recovery, 12 badges + red orders, ranking screen, shared-leaderboard client with outbox (test endpoint only). Depends on P4-01.
- **P5-02** (Codex Astra) — Verify P5-01: data integrity, repeated players, missing/corrupted saves, offline outbox, UI wiring.
- **P3-01** (Codex Astra) — Re-verify each special enemy against the original after Phase 4 changes; promote matrix rows individually.
- **P6-01** (Claude Opus) — Tutorial/briefing, settings and mute, F3 overlay, card panels/tooltips.
- **P6-02** (Claude Opus) — Final visuals port (`visuals.py`, nebula). Deferred by user until parity is done.
- **P6-03** (Codex Astra) — Release checklist and export.
- **P0-05** (Codex Sol/Terra) — Translate/condense legacy Korean docs into pointers; regenerate the Funplay project skill file only through Funplay.

## BLOCKED

- **Shared leaderboard writes** — blocked until the user provides a test event/endpoint. Production server must never be written by tests.
- **Visual/audio runtime checks** — require explicit user permission each time (see `TEST_PROTOCOL.md` §5).

## HUMAN VERIFICATION REQUIRED

| ID | What | Needed for |
|---|---|---|
| HV-01 | Full run: menu → play → death → result → restart → menu | Phase 1, 2 |
| HV-02 | Survive a full 5-minute run; report blocking bugs, card/chest UI clarity | Phase 2 |
| HV-03 | Readability and visual density with several special meteors at once | Phase 3 |
| HV-04 | Fight both bosses; judge dodge fairness and phase clarity | Phase 4 |
| HV-05 | Boss/sector music switching (audible) | Phase 4, 6 |
| HV-06 | Event flow twice in a row: name entry (Korean IME) → play → save → ranking | Phase 5 |
| HV-07 | Final balance, presentation, and 960×540 / fullscreen checks | Phase 6 |
