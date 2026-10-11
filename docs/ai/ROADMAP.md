# ROADMAP — Six Migration Phases

Current status per phase lives in `PROJECT_STATE.md`. This file defines scope and exit criteria only.

Two tracks are kept separate in every phase:
- **Parity**: behavior that exists in the Python Arcade original (`reference/arcade/`). Goal: match it. Deviations are recorded as `DIFFERS_FROM_ORIGINAL`.
- **Godot extension**: behavior that does not exist in the original (user-requested rules, test harnesses, robustness fixes). Recorded as `GODOT_EXTENSION` and never counted toward parity completion.

Agent roles (all phases): Claude Opus — large implementation bundles, cross-system architecture, bulk migration, comprehensive review. Codex Astra — independent verification, Funplay runtime inspection, regression tests, hard localized debugging, surgical fixes. Codex Sol/Terra — mechanical UI wiring, data entry, docs cleanup, small isolated changes. Human — gameplay feel, balance, visual density, input behavior.

A phase is **complete** only when every exit criterion has direct evidence and the human-verification items are signed off in `TASKS.md`.

---

## Phase 1 — Foundation and parity inventory

- **Parity scope**: boot, main menu → run → result → restart/menu loop; movement (keyboard inertia, click-to-move), auto-aim/auto-fire; HP/shield rules; basic meteor ID 0; XP and level-up card choice; pause.
- **Extension scope**: App/RunState/World/Run separation; deterministic test harness; quiet headless runner.
- **Exit criteria**: project opens in Godot 4.6.3 with 0 compile errors; `foundation_test.gd` and `phase1_test.gd` pass; Funplay `get_project_info` succeeds; architecture and parity inventory documented (`ARCHITECTURE.md`, `SOURCE_PARITY_MATRIX.md`); one human run through menu → play → death → result → restart.
- **Dependencies**: none.
- **Recommended**: Claude — architecture/parity reconstruction. Codex Astra — startup, main loop, scene structure, Funplay connectivity, regressions.

## Phase 2 — Core combat and progression

- **Parity scope**: meteor IDs 0–3, treasure ID 24, basic shooters 6/7/8; contact/ranged damage; HP growth over time; XP gems and merging; 126 non-special cards with weighted tier draw (Lv.8 divine unlock, luck); normal chests (tier roll, reveal, confirm); power-up buff drops (`supply`); combo/score; probability (P) and codex (H) screens; death sequence and result screen; basic SFX.
- **Extension scope**: segment (swept) collision for fast bullets/dashes.
- **Exit criteria**: all phase-2 suites pass on current code; card draw probabilities match Python output; a human completes a full 5-minute run without blocking bugs; death sequence either matches the original or is recorded as an accepted difference.
- **Dependencies**: Phase 1.
- **Recommended**: Claude — remaining combat/progression bundles (death sequence, presentation gaps). Codex Astra — collisions, spawning, XP, leveling, cards, UI state, full-run stability.

## Phase 3 — Special enemies and combat effects

- **Parity scope**: special meteors 4, 5, 9, 10, 11, 12, 15–23, 25, 26 (behavior, timings, damage, colors/silhouettes, sounds); shared status effects (burn, slow, gravity, shields); hazard arrays and caps; direct-kill codex unlocks.
- **Extension scope**: ID 19 ten-bullet volley with per-hit summons (user rule); 20-enemy cap including reservations.
- **Exit criteria**: each enemy has a current passing per-enemy test; mixed 25-kind integration passes at 15/60/120 fps; Funplay runtime inspection shows no errors; human confirms readability and visual density with several specials on screen.
- **Dependencies**: Phase 2 damage/effect systems.
- **Recommended**: Claude — enemy families and shared status-effect architecture in cohesive bundles. Codex Astra — per-enemy behavior, hitboxes, timing, visual density, regressions.

## Phase 4 — Boss battles

- **Parity scope**: mid boss ID 13 (spawn at 180 s, 2 phases) and final boss ID 14 (spawn 120 s after mid kill, 3 phases at 67%/34%); normal-spawn lock with boss-owned summons allowed; basic and advanced attacks (cores, tethers, rotating lasers, compression, homing, grid/diagonal/cage rays); health bars; kill rewards including the guaranteed tier-7 special chest; boss codex entries; boss music (`music-boss1/2`); rush ID 26 after final boss.
- **Extension scope**: boss-entry cleanup of leftover hazards; core/body contact ordering.
- **Exit criteria**: boss suites (foundation, attack patterns, special, integration) and Python differential pass on current code with saved logs; special chest is actually received and applied; boss music switches correctly (verified with permission); human completes a run through both bosses.
- **Dependencies**: Phases 2–3; special cards (shared with Phase 5).
- **Recommended**: Claude — remaining boss integration, rewards, codex data, music hooks, cross-system behavior. Codex Astra — phase transitions, boss-only spawning, health bars, attacks, rewards, crash resistance.

## Phase 5 — Event meta systems

- **Parity scope**: participant ID/name entry with Korean IME; detailed run statistics (`badges.run_metrics`); 12 badges × 5 tiers plus special tier and red-order assignment; local score storage with corrupt-file recovery; shared leaderboard client (outbox/retry, `shared_scores.py`) — **never write to the production server during tests**; ranking screen with admin PIN edit/delete; special cards (`special_reroll`, `special_score`, `special_wish`, `special_combo`).
- **Extension scope**: Godot `user://` storage under `Stellaria_Godot_Development` (never touch the Arcade save files).
- **Exit criteria**: data-integrity tests for save/load, missing and corrupted files, repeated players, offline outbox; leaderboard tested only against a test event/endpoint; the next participant can start immediately after saving; human runs the full event flow twice in a row.
- **Dependencies**: Phase 4 rewards; Phase 2 result screen.
- **Recommended**: Claude — persistence, player identification, statistics, leaderboards, badges, special rewards as one coordinated data system. Codex Astra — data integrity, repeated-player flow, corrupted/missing saves, UI wiring.

## Phase 6 — UI, balance, and release verification

- **Parity scope**: tutorial/briefing pages; settings (master/music/SFX volume, mute M); sector music (`music-early/mid/late` 1–2); F3 performance overlay; card tooltips/inventory/cooldown panels (`panels.py`); final meteor/ship visuals and nebula background (`visuals.py`, `render_cache.py`, `space.frag`); resolution scaling (960×540 minimum).
- **Extension scope**: release checklist, export presets.
- **Exit criteria**: full regression suite green; Funplay shows no runtime errors during a scripted run; release checklist complete; human repeated end-to-end playtests approve balance, readability, and presentation; previously reported UI issues do not reproduce.
- **Dependencies**: Phases 1–5.
- **Recommended**: Claude — broad UI cleanup and comprehensive code review. Codex Astra — regression suites, Funplay runtime error inspection, localized fixes, release checklist. Human — playtests and approval.

---

Deferred by user decision until core gameplay parity: detailed visual design, user-supplied assets (including the provided background RAR), sound polish, final balance.
