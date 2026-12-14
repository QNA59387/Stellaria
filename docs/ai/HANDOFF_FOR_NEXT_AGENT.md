# Hand-off for the next coding agent (2026-12-14)

Written by Claude Opus 5.5 (Claude Duet thread) when the owner moved the project to another agent because their Claude usage
limit ran out. Read this first, then `AGENTS.md` / `CLAUDE.md` (project rules), `docs/ai/MASTER_PLAN_V2.md` (the plan, in Korean),
`docs/ai/TASKS.md` (bundle board, top table) and the newest entries of `docs/ai/HANDOFF_LOG.md` (evidence for each bundle).

The owner writes in Korean; reports to them should be in Korean. Docs in `docs/ai/` and code comments are in English.

## 1. Where the code is

| Branch | Head | What it adds |
|---|---|---|
| `main` | 07d60e4 | the owner's last push from their PC (titan perk module written, not wired) |
| `claude/titan-piercer-perks` | 1cff9f9 | 07d60e4 + 12 commits: 타이탄 perks wired (P3-04), 피어서 perks (P3-05), per-ship perk sets (P3-06), P2-02/P2-03 fixes, hacked kinds' own attacks (P1-10), 어려움·불가능 meteors (P4-01/02), kill score formula (P5-01), lift charge (P5-03), XP crystal grades (P5-04) |
| `claude/ship-tuning-hack-rework` | 527d831 | titan-piercer + 7 commits: 루멘, 오라클, 그래비톤, 팬텀, 스펙터 changes, 해킹 and 글리치 rework |
| `claude/master-plan-remaining` | see `git log` (524abb9 + this hand-off commit) | ship-tuning + P0-01/02/03, P6 rifts and zones, P7 autopilot and balance matrix, P3-01 ship modules, P8-02 save v2, P11-01..03 local 대결 against bots, P12-02 협동 rules layer |

Each branch contains the one above it, so **`claude/master-plan-remaining` holds everything** (29 commits over 07d60e4 before
this hand-off). Nothing has been merged into `main`; merging is the owner's call. Git bundles of each branch are also kept outside
the repo (the owner has them).

**On GitHub** the whole line above is pushed as one branch, `claude/project-thread-3jk0w6` (the same commits as
`claude/master-plan-remaining`, plus this note). The other `claude/...` branch names in this table exist only in the bundles;
check out `claude/project-thread-3jk0w6` to continue, and read "`claude/master-plan-remaining`" below as that branch.

## 2. Engine and tests

- Godot **4.6.3 stable** (standard, not .NET). Warnings are errors: a variable inferred from a Variant
  (`var x := dict.get(...)`, `array.max()`) must be typed explicitly or the script fails to load.
- One suite: `godot --headless --audio-driver Dummy --path . --script res://tests/<name>_test.gd` prints
  `NAME checks=N failures=M`. A script error inside a test can make it hang, so run with a timeout.
- Everything: `tests/run_all.sh -j 3` (Linux, or Git Bash on Windows with `GODOT=..\.tools\godot-4.6.3\Godot_v4.6.3-stable_win64.exe`).
  It writes per-suite logs to `validation/regress/<stamp>/`, re-runs each failure once alone (pass alone = FLAKY) and prints a
  summary. About 147 suites, about 6,600 checks.
- In test scripts, reach the autoload with `var App: Node = root.get_node("App")`; the bare `App` identifier does not compile
  there. `--check-only` reports "Identifier not found: App" for game scripts; that is harmless.
- **Known failing suites** (fail on every run in the Linux cloud container, also before any of this work): `event_flow`,
  `event_meta_gate`, `score_store` (their "read-only file" checks; likely because the container runs as root, so read-only files
  stay writable; not checked on Windows), `special_click` (simulated right/left clicks on cards), `perf_boss_pixel`
  (a performance threshold). Treat only other failures as new.
- **Sometimes flaky in parallel** (pass alone): `lite_coat`, `spectre`, `theme_render` ("meteor bodies one mesh behind").
- Screenshots without a display: `xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --resolution 1920x1080
  --audio-driver Dummy -s tests/versus_capture.gd` (writes `validation/versus/*.png`; the game's base size is 1280x720).
- Project rules to keep: no edits to `addons/funplay_mcp/`, `reference/arcade/`, `.funplay/`; never copy tokens or credentials;
  never mark anything VERIFIED without direct evidence; changing the Codex wording in AGENTS.md / CLAUDE.md needs the owner's OK.

## 3. What was built most recently (all values are defaults for the owner to check)

### 3.1 Local 대결 against bots (P11-01..03)

Menu `대결 · 봇 상대` → mode and bot level → ship → run. Rules table and reasons: `docs/ai/VERSUS_COOP_D7_20261213.md`.

- Modes 1v1, 1v1v1, 1v1v1v1, 2v2. Parallel fields: every pilot gets its own RunState from one shared seed; bots are the P7
  autopilot stepped at 1/30 s within an 8 ms budget per frame.
- Ends at 10 minutes or when everyone is out. Winner by score; 2v2 adds the two scores. Pilots still flying at the bell get
  +10 points per second survived. No 점수 배율 special in 대결 (the owner asked for this). No start upgrade, no records,
  no ranking, no difficulty unlocks from 대결.
- Sabotage cards replace an ordinary level-up's three cards when chosen (plate under the cards): 적 증원 (spawn gap ×0.6,
  15 s), 가속 (enemy speed ×1.3, 12 s, bosses excluded), 추진기 고장 (move speed ×0.7, 8 s), 사격 방해 (fire rate ×0.75, 10 s),
  엘리트 (2 elites). At most 3 active on one pilot. Target: the leader among the others (both opponents in 2v2).
- Bots: 쉬움 random picks, idles 50%, sabotage 10%; 보통 random, idles 20%, sabotage 20%; 어려움 value picks, no idling,
  sabotage 30%.
- Screens: board top-left, "방해 받는 중" line, watching with fast-forward after your death, result with 다시 대결 / 메뉴로.
- Code: `scripts/mp/versus_rules.gd`, `sabotage.gd`, `versus_match.gd`, `scripts/ui/versus_setup.gd`, `versus_hud.gd`,
  hooks in `scripts/core/run.gd` and `run_state.gd`. Tests: `tests/versus_test.gd` (63), `tests/versus_ui_test.gd` (31).
- Not done: online rooms and friends (P11-04..06) need a Cloudflare Durable Object (cost approval and deploy are the owner's)
  and two devices. Sabotage has no keyboard key yet.

### 3.2 협동 rules layer (P12-02), not playable yet

`scripts/mp/coop_rules.gd` + RunState `coop_pilots` (default 1, so solo is unchanged): level-up draft per pilot that waits for
all, perk window pauses only when every pilot has it open, special cards by vote (ties random, 3 picks per special draw), each
pilot's own kill score, contribution report by damage share. Difficulty per extra pilot: enemy health +60% (bosses too, kill
score unchanged), spawn gap ÷(1 + 0.25). Test: `tests/coop_test.gd` (25).

The playable 협동 needs **P12-01** first: one field with several pilots. The player position is used in about 417 places in
38 files, so it is a large refactor; the plan marks it ★ (full regression plus a fresh-context review).

### 3.3 Score-linked cards (P5-02): wanted, not built

The owner confirmed on 2026-12-13 that they want cards whose stats grow with the current combo or score (also in solo). No code
was written. Proposed design (Claude's, not approved):

- Two new 무속성 rarity lines in `scripts/core/card_lines.gd` `LINES`, following `crisis_atk` (rarity values by 일반..신성, a
  limit, unit %):
  - `combo_atk` "combo → attack": values `[15, 23, 34, 47, 66, 90, 125]`, limit 300; full effect at combo 100, linear below.
  - `score_rate` "score → fire rate": values `[10, 15, 22, 30, 42, 58, 80]`, limit 200; full at about 300,000 points, perhaps
    log-shaped (bot runs on 보통 reach about 22k at 1.5 min, 145k at 4.5 min, 430k at 6.5 min).
- Hooks: `Synergy.attack_factor` (scripts/combat/synergy.gd, next to the `crisis_atk` line) and the fire-rate path
  (`RunState.rate_scale()`, like `Synergy.crisis_rate`). Card text notes as for crisis_atk in `card_lines.gd` (~line 223),
  `scripts/ui/card_text.gd` (~line 463) and `card_view.gd` (~line 635); a tag in `Synergy.TAGS`; balance telemetry in
  `scripts/meta/balance_telemetry.gd`. Keep the two thresholds as named constants. Combo resets when the player is hit
  (combo timer 2.5 s), which makes `combo_atk` a no-hit reward.
- Open for the owner: the values, and whether these cards may appear in 대결 (Claude's lean: yes; only the 점수 배율 special was
  asked out).

## 4. Decisions waiting on the owner

From MASTER_PLAN_V2 section 2 (design packets) and the branch reports:

- **D1** start upgrades 4·5 (28 kinds) → P3-07..10.
- **D2** 불가능 boss patterns → P4-03..05.
- **D3** score-linked cards (wanted; values above) → P5-02.
- **D4** rift and zone numbers: built with Claude values, `docs/ai/RIFTS_ZONES_D4_20261213.md`; playtest.
- **D5** economy table (prices, rewards, chests, upgrade tree, levels, caps) → P8-03..15.
- **D6** UI mock-ups, screen direction, controls → P8-00/01 and every later screen.
- **D7** 대결 rules and sabotage cards: built with the defaults in 3.1; the check list is at the end of the D7 doc.
- **D8** ship level traits (84) → P8-09.
- **D9** 3D ships and XP look → P9.
- From the ship branches: 타이탄 dash-ram limit 3 hits per enemy; 스펙터 hack card 25% (Claude suggested about 15%); 스펙터
  strength (preview 87 → 126); 글리치 base chance now 20% (was the owner's 5%); 플레어 ring + 용의 숨결 combo strength.

## 5. Playtest items

- Rift values (D4); hack damage ratio; balance on 보통: the autopilot averages 4 min 27 s (inside the target) but kills the final
  boss 20% of the time against a 30% target (`docs/ai/BALANCE_MATRIX.md`).
- 대결: sabotage strength and time, bot levels, the 10-minute length.
- Save v2: the first start on the owner's PC writes `user://profile.json` next to settings.json (migration from settings.json).
- Not reviewed by a fresh context although the plan asks for it (★): P3-01 ship modules, P8-02 save v2.

## 6. Left in the plan

- Can be built now: P12-01 multi-pilot field (★), then the playable 협동; P5-02 once the values are settled (or with the
  proposal above as defaults).
- Waits on the owner's decisions: P3-07..10 (D1), P4-03..05 (D2), P8-00..15 (D5, D6), P8-09 (D8), P9 (D9).
- Waits on the owner's own steps: P0-03 worker deploy, P11-04..06 and P12-03/04 (server), P9/P10/P13 (phones, accounts, stores).

## 7. The owner's own steps

- Ranking worker (P0-03, code done, not deployed): in `cloudflare/` — export a D1 backup, apply
  `cloudflare/migrations/0002_difficulty.sql`, run `npx.cmd wrangler deploy`, then check `/health` and a GET
  (`cloudflare/README.md`). Until then the game talks to the old worker. No agent should handle the Cloudflare login or tokens.
- Online 대결 / 협동: approve the Durable Object cost, deploy.
- Merge `claude/master-plan-remaining` into `main` when happy.
