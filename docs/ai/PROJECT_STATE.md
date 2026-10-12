# PROJECT_STATE — Stellaria Godot Migration

**Canonical current-state document.** If this file disagrees with any other document, this file wins.
Update it whenever compile, test, runtime, or blocker status changes. Keep it concise.

Plan 1.1 (2026-10-12, user decision): **functional-first**. Until the PROTOTYPE milestone only rules, data and plain operable UI are built; sound, copy, effects and appearance come afterwards ([MASTER_PLAN.md](MASTER_PLAN.md) section 1A). The queue has 31 tasks.
TASKS.md is synchronized. This documentation-only update does not change the implementation/test baseline below or promote any parity row.
Read-only inspection confirmed a clean working tree before planning, an idle claim, the saved regression summary, and special-card source semantics.

- Last updated: 2026-10-13 KST (P6-04 closed; PROTOTYPE milestone reached, waiting for the user playtest)
- Updated by: Claude Opus 5.5 via Claude Code
- Project: `Stellaria_Godot_Development`, Godot 4.6.3-stable (official), GDScript, GL Compatibility renderer
- Project root: `C:\Users\김은준PC\Documents\Codex\2026-09-11\new-chat\Stellaria_Godot`
- Original source: Python Arcade *STELLARIA v30.0*. Preserved copy is `reference/arcade/` (read-only reference), 192 files. Provenance verified by SHA-256 on 2026-10-12 (P1-01): all 192 files match `reference/source_manifest.json`, the manifest origin folder `Downloads\Stellaria_v30.0`, and `Downloads\Stellaria_v30.0 (2).zip`. See §4 item 7 for copies that do **not** match. Evidence: `validation/20261012-p1-01-source-identity.log`.

## 1. Snapshot

| Area | Status | Evidence (date/time KST) |
|---|---|---|
| Funplay MCP connection | WORKING (Claude desktop and Claude Code) | `get_project_info` via official MCP from Claude Code, 2026-10-11 23:40. Tool profile `full`, port 8765, editor not playing. |
| Main scene | `res://scenes/main.tscn` (root `MainMenu`, `scripts/ui/main_menu.gd`) | `project.godot` `run/main_scene`; confirmed by `get_project_info`. |
| Autoloads | `App` (`scripts/core/app.gd`), `FunplayMcpRuntimeBridge` (addon) | Funplay `list_autoloads`, 2026-10-11. |
| Compile status | **PASS — 108 GDScript files, 0 errors** | Official Funplay `get_script_errors`, Claude Code, 2026-10-13 after P6-04. |
| Automated tests (latest code) | **PASS — 2192 checks / 0 failures across all 38 `tests/*_test.gd` suites** | `validation/20261013-p6-04-regression-summary.log`. See §2. |
| Automated tests (stale) | None. | — |
| Python differential (`compare_arcade_*.py`) | **PASS — 920 checks / 0 unexpected differences across 12 scripts** (cards: 3 notes; enemies: 6 recorded user-rule differences) | `validation/20261013-p6-04-regression-summary.log`. |
| Runtime (visual) | Not verified. Nothing added on 2026-10-12 has been seen on screen: special chest, reroll, boss codex, bar markers, death overlay, level-up pick lock, result report, ID/name entry, ranking. No music heard. | — |
| Human playtest | **No recorded full human playthrough for any phase.** | — |
| Git working tree | **Repository initialized 2026-10-11** (branch `main`, local only, no remote). Baseline commit `3aee103` = tree unchanged, 930 files. `core.autocrlf=false` set locally. | `git log`, P0-04. |

Current totals are 2192 suite checks and 920 Python differential checks (§2). Do not add the two into one number. Human gates remain open.

## 2. Latest automated results (P3-03, 2026-10-12 KST, Codex)

P3-03: fixed G1 (shockwave collision before player movement/trails); new moving-player differential failed 12/18 before the fix and passed 18/0 after it. Full regression now has 35 suites **1842/0**, 12 differentials **920/0**, official MCP compile **103/0**. Report: `docs/ai/P3-03_COMBAT_REVIEW.md`; code identity, commands, complete final outputs and log paths: `validation/20261012-p3-03-regression-summary.log`. All earlier totals/log tables below are historical, superseded by that summary.

The new 30-check boundary suite covers shield/phase/invincible temporal contacts, pause/cards/resume at 15/60/120 FPS, death and boss entry. Existing mixed soak covers two simulated minutes at each of those rates (25 kinds, six hazard collections); 300-second bot loop: 681 kills, level 24, 8 chests. Headless timing is not rendered FPS, balance or human-playtest evidence.

Environment limits: sandboxed Godot logs contain a native root-certificate-store diagnostic; the same new suite outside the sandbox passes without it. Storage differential initially failed to create a temporary subdirectory in the sandbox; approved outside-sandbox retry passed 23/0. No real score records or source files were altered. Editor MCP console error filter returned zero lines; that is separate from test logs.

**Gate remains blocked:** the existing cap discards temporal contacts (18 enemies + 5 hits -> only 2 reservations). MASTER_PLAN P3-02 requires explicit resolution; calling this deliberate in the implementation handoff is not user approval. Awaiting user choice; P3-02 remains awaiting_verification, P3-03 blocked, P5-02 not started.

### Historical evidence (P3-02 and earlier)

P3-02 run: 34 suites, **1812 checks / 0 failures** (new suite `enemy_logic_fixes_test.gd` 65); 11 differentials, **902 checks / 0 failures** (the ten below unchanged in count, plus `compare_arcade_enemies.py` 214 with 5 recorded notes). Per-suite lines and log names of this run are in `validation/20261012-p3-02-regression-summary.log`; the tables below still show the log names of the P5-01 run and are superseded by that file. P3-02 results are implementer evidence; acceptance is the Astra gate P3-03.

All 33 `tests/*_test.gd` suites were run through `tests/Run-QuietTest.ps1` on the P5-01 working tree (committed right after this run). **1747 checks / 0 failures** (`foundation_test.gd` prints no count). Summary: `validation/20261012-p5-01-regression-summary.log`. P5-01 results are implementer evidence; its acceptance is the Astra gate P5-02.

| Suite | Checks | Result | Log (`validation/`) |
|---|---|---|---|
| `advanced_special_batch_test.gd` | 42 | PASS | `quiet-advanced_special_batch_test-9348b855cb5c4dd680ef468a0872f0cd.log` |
| `boss_attack_patterns_test.gd` | 61 | PASS | `quiet-boss_attack_patterns_test-0300834638ad4c598eb731fdd0965a2b.log` |
| `boss_codex_music_test.gd` | 62 | PASS | `quiet-boss_codex_music_test-e73feec17baa459f902ccf2bfcf71378.log` |
| `boss_foundation_test.gd` | 63 | PASS | `quiet-boss_foundation_test-4e01d1089b7f48c3ad9c184a65a57f2a.log` |
| `boss_integration_test.gd` | 98 | PASS | `quiet-boss_integration_test-17870589ec1c47beb5e86659d5ae8a53.log` |
| `boss_rewards_test.gd` | 115 | PASS | `quiet-boss_rewards_test-035e5d0407c7493ea81826cf0d5eedff.log` |
| `boss_special_test.gd` | 99 | PASS | `quiet-boss_special_test-6b785a6dd4264bf69d0a085a54a649df.log` |
| `card_effects_test.gd` | 88 | PASS | `quiet-card_effects_test-179d29944fb14971a9f88ca0a0f2ea4c.log` |
| `card_logic_fixes_test.gd` | 63 | PASS | `quiet-card_logic_fixes_test-4e06780cd7674e2d82fb3473bd2e0408.log` |
| `combat_parity_test.gd` | 201 | PASS | `quiet-combat_parity_test-04cfe78455b7497a9801f01dfac87aad.log` |
| `comet_enemy_test.gd` | 21 | PASS | `quiet-comet_enemy_test-6b86dc4304f2450190ddcd73f4e9ed34.log` |
| `death_sequence_test.gd` | 58 | PASS | `quiet-death_sequence_test-ba49de4b4ee44b97ace86e865aa32281.log` |
| `echo_enemy_test.gd` | 21 | PASS | `quiet-echo_enemy_test-a8dba906bf6d45b7a34da4ec9e85240a.log` |
| `enemy_combat_test.gd` | 76 | PASS | `quiet-enemy_combat_test-6f67b7f0d9334d1eb993a7bcedca3ec2.log` |
| `event_flow_test.gd` | 53 | PASS | `quiet-event_flow_test-9fae6c98d5744983867eceaa7e66e5ba.log` |
| `explosive_enemy_test.gd` | 23 | PASS | `quiet-explosive_enemy_test-22a3c43fc08c4e9689b30604c7235095.log` |
| `foundation_test.gd` | n/a (0 failures) | PASS | `quiet-foundation_test-5dec8f26bd3f40f5adb2c07eb8d81ad8.log` |
| `hatching_enemy_test.gd` | 22 | PASS | `quiet-hatching_enemy_test-d606c9ceb9df478caa74373495536092.log` |
| `isolated_script_diagnostics_test.gd` | 5 | PASS | `quiet-isolated_script_diagnostics_test-9d7eaa3f1c8b47b5bad8dc5f2aa75cc8.log` |
| `phase1_test.gd` | 156 | PASS | `quiet-phase1_test-46233ba9b264428081bb7852c3235535.log` |
| `phase2_end_to_end_test.gd` (300 s bot: 576 kills, Lv.24, 6 chests) | 10 | PASS | `quiet-phase2_end_to_end_test-6fa9c07928924aa5b06077ed1ec998f6.log` |
| `phase2_followup_test.gd` | 52 | PASS | `quiet-phase2_followup_test-ebd9c33eec714e988646ae8a380e6e3c.log` |
| `phase2_test.gd` | 27 | PASS | `quiet-phase2_test-f3b5efcad2264627bcda42056639c0d7.log` |
| `progression_scaffold_test.gd` | 10 | PASS | `quiet-progression_scaffold_test-b499517c994b4fcf9448b51721469aee.log` |
| `pulse_core_enemy_test.gd` | 26 | PASS | `quiet-pulse_core_enemy_test-40542e7452e14d0084a74731fc337851.log` |
| `ranged_support_batch_test.gd` | 55 | PASS | `quiet-ranged_support_batch_test-40a0560f717f414781f03286ffce5deb.log` |
| `score_store_test.gd` | 40 | PASS | `quiet-score_store_test-f2f912d02f3649d280a9bf9a14b51eb4.log` |
| `shockwave_enemy_test.gd` | 30 | PASS | `quiet-shockwave_enemy_test-0c68e4829838436b8791ce6417a357bb.log` |
| `special_enemies_test.gd` | 28 | PASS | `quiet-special_enemies_test-b7df83cb86e2483a9251fca68a2b2abb.log` |
| `special_integration_test.gd` | 70 | PASS | `quiet-special_integration_test-92913296ff4b46a1a5af9f5b2ae61abc.log` |
| `special_mixed_soak_test.gd` | 18 | PASS | `quiet-special_mixed_soak_test-d415dfbba1aa4a8ead31d6d7f7ba1f27.log` |
| `temporal_enemy_test.gd` | 27 | PASS | `quiet-temporal_enemy_test-6a9d44c4b2c9461ea0f60daddc316a44.log` |
| `void_mine_enemy_test.gd` | 27 | PASS | `quiet-void_mine_enemy_test-c674e99401f94c02a4777e27fd204159.log` |

Python differential against `reference/arcade/` (Python 3.14.5, arcade 3.3.3), all through the quiet runner — **688 checks / 0 failures**, counted separately from the suites above:

| Script | Checks | Result | Log (`validation/`) |
|---|---|---|---|
| `compare_arcade_boss_attacks.py` | 12 | PASS | `20261012-p5-01-compare-boss_attacks.log` |
| `compare_arcade_boss_codex.py` | 8 | PASS | `20261012-p5-01-compare-boss_codex.log` |
| `compare_arcade_boss_integration.py` | 25 | PASS | `20261012-p5-01-compare-boss_integration.log` |
| `compare_arcade_boss_rewards.py` | 55 | PASS | `20261012-p5-01-compare-boss_rewards.log` |
| `compare_arcade_boss_special.py` | 35 | PASS | `20261012-p5-01-compare-boss_special.log` |
| `compare_arcade_cards.py` | 368 | PASS | `20261012-p5-01-compare-cards.log` |
| `compare_arcade_combat.py` | 54 | PASS | `20261012-p5-01-compare-combat.log` |
| `compare_arcade_death.py` | 17 | PASS | `20261012-p5-01-compare-death.log` |
| `compare_arcade_meta.py` | 91 | PASS | `20261012-p5-01-compare-meta.log` |
| `compare_arcade_store.py` | 23 | PASS | `20261012-p5-01-compare-store.log` |

`compare_arcade_cards.py` is strict with three recorded notes (N1-N3 of `P2-02_CARD_AUDIT.md`). `compare_arcade_store.py` and the storage/flow suites work only in fresh folders under the OS temp directory and remove them; the project's `user://scores.json` did not exist before or after these runs.
Bot runs use high HP / invincibility; they prove loop stability, not difficulty or fairness. Correction from P3-03: `special_mixed_soak_test.gd` itself iterates 15/60/120 steps per second; the matrix IS exercised by one suite invocation. See latest results above; the older 576-kill bot outcome is historical.

## 3. Implementation vs verification by phase

| Phase | Implementation | Automated verification | Human verification |
|---|---|---|---|
| 1 Foundation | Implemented | Passing (phase1, current) | Not recorded |
| 2 Core combat & progression | Mostly implemented; death sequence ported in P2-01 (chest/merge presentation and result tabs still partial; card/buff/progression logic audited, fixed and accepted in P2-02/P2-03/P2-04) | Passing (phase2 suites, `death_sequence_test` 58/0, death differential 17/0, `card_logic_fixes_test` 63/0, card differential 368/0; P2-01 accepted by P4-04, cards by P2-04, logic only) | Not recorded — **phase not complete** |
| 3 Special enemies & effects | 25 non-boss kinds have behavior code | Mixed integration and all per-enemy suites passing (current, 23:42) | Not recorded — final visuals/sound pending |
| 4 Boss battles | Spawn/phases/attacks/integration, tier-7 rewards, boss codex text and music selection implemented | Rewards reviewed in P4-02, codex text and music selection in P4-04 (logic only; `boss_codex_music_test` 62/0, differential 8/0). Bar markers fixed in P4-04 but not promoted (never seen) | Not recorded — HV-04 (bosses, rewards, bar markers) and HV-05 (music, never heard) pending |
| 5 Event meta | Local part implemented in P5-01 (run statistics, 12 badges, local save, result report, ID/name entry, local ranking, admin rename/delete) with plain UI. Shared leaderboard (P5-03) deferred by the user. | `event_flow_test`, `score_store_test`, meta and store differentials (implementer evidence; Astra gate P5-02 pending) | Not recorded — HV-06 (Korean IME, two participants) pending |
| 6 UI, balance, release | **Not started** (tutorial, settings, ranking UI, music, final visuals) | — | — |

Detailed per-feature status: `docs/ai/SOURCE_PARITY_MATRIX.md`.

## 4. Known blockers and risks

23. P6-04 (fresh Opus review of P6-01, verdict PASS WITH FIXES): ten findings, nine fixed. High: F1 ENTER on the menu ranking also started the game because the covered menu buttons kept focus (menu entries are now hidden under the ranking and codex); F2 `set_input_as_handled` was called after `change_scene_to_file`, a script error on ENTER to the main menu from a saved result and on ENTER to start (a likely cause of the earlier 'frozen/unclickable' reports, since the editor debugger pauses on it; hypothesis, not reproduced in the editor). Medium: F3 the HUD pause button could take keyboard focus under modals; F4 menu ENTER ignored the focused entry; F5 ENTER gave up even with focus on cancel; F6 ESC in the ID/name field ended editing. Low: F7 failed settings write was not retried; F8 magnet row format; F9 shadowing/integer-division warnings. Not fixed: F10 three warnings in combat code (`card_effects.gd` 240, 251; `run_state.gd` 847). Every modal button answered a real mouse click in the headless viewport. New suite `tests/ui_input_gate_test.gd` (123 checks: one action per key press in every modal, mouse reachability, worst-case layout inside 1280x720, settings file cases). Differences from the source that stay for a user decision: ESC does not open the panel during a card or chest choice; no auto-pause when the window loses focus; P opens the odds tab during play; menu ENTER starts without the briefing; the odds tab lacks the '10배 카드' and '보물 상자' columns; the meteor codex lacks damage, HP range and mass.
22. P6-01 (implemented, not yet reviewed): the pause screen is the source's tabbed panel with plain lists (`scripts/ui/info_panel.gd` content, `scripts/ui/panel_view.gd` builder): 일시정지, 현재 스탯 (with running buffs and skill cooldowns), 보유 강화, 강화 도감, 운석 도감, 버프 도감, 콤보, 배지 도감, 뽑기 확률. Keys: ESC opens/closes, ENTER closes, LEFT/RIGHT/TAB switch tabs (an addition; the source switches by mouse only), P opens the odds tab and H the meteor codex, Q on the panel asks to give up and Q/ENTER confirms, ESC cancels. The panel is refused while cards, a chest, the death sequence or the result own the screen. The main menu has a 도감 entry (H or ESC, as the source's menu ESC) over a fresh ship, and ENTER starts the game. Discovered meteors persist in `user://settings.json` (`App.settings_path`, key `discovered`, other keys kept; headless runs do not write unless a test sets the path). Not ported in this task: the 설정 tab with sliders and the 섹터 정보 tab, the source's P toggle while cards are shown, the H guide pages, tooltips, colours (P6-08). The old pause button that ended the run without asking is replaced by the confirmation.
21. P5-02 (fresh Opus review, verdict PASS WITH FIXES): seven defects fixed. F1 the ENTER that confirmed the admin PIN or a rename also closed the ranking; F2 TAB/arrows on the report moved button focus instead of switching tabs; F3 a record with a non-string id/date crashed sorting and saving (such a file now takes the damaged-file path: warning, backup, fresh file); F4 records without an id were matched by an empty id (silent non-save, mass delete); F5 fully tied records were not in a stable order; F6 a failed replace left `scores.tmp` that could later be adopted; F7 ESC needed two presses in the PIN/rename fields. New suite `tests/event_meta_gate_test.gd` (131 checks). Open for the user: keep or hide the two leave-without-record buttons in the event build; no way back from the name stage to the ID stage (as in the source); to reset the ranking both `scores.json` and `scores.tmp` must be deleted; `RunState.hurt` ignores zero-damage hits where the source would count them. Not verified: Korean IME composition, mouse clicks, layout (HV-06).
20. User rules of 2026-10-12, second answer (P3-03-U1; they replace the ceiling of 10 in item 19 and close E3): (a) Minions = hatching-meteor children (`hatchling`) and weakened temporal summons (`summoned`). They do not use the 20 ordinary slots, have no count limit, and lose `max_hp / MINION_LIFETIME` (10 s) per second on top of player damage. A minion whose time runs out disappears without kill credit, score, codex entry or drops (implementer choice, so that waiting is not rewarded); one killed by the player counts normally. Neither appears during a boss fight. (b) Weakening of summons stays at 40% health, 70% radius, 5-shot volley (left to the implementer by the user). (c) Sniper: the aim follows the player during the warning and locks `SNIPER_LOCK` = 0.06 s before the shot; shot speed and swept collision are unchanged. A player who keeps moving across the line of fire is missed, one who stands still or starts moving only when the shot is fired is hit (tested early and late in a run). These are deliberate differences from the source; E3 is no longer an open decision. Not yet seen on screen: feel and tuning are for the prototype playtest.
19. Temporal summon rule (user decision 2026-10-12, replaces the cap policy in items 17 and 18): a temporal shot that touches the player reserves a *weakened* temporal meteor (`summoned = true`): 40% health and 70% radius of an ordinary roll, and its own volley has 5 shots instead of 10 (`RunState.SUMMON_HEALTH`, `SUMMON_SIZE`, `SpecialEnemies.SUMMONED_BULLET_COUNT`; the user gave no numbers, so these are implementer defaults to tune after the prototype). Summoned meteors plus pending reservations have a separate ceiling of 10 (`SUMMON_CAP`); they do not use the 20 ordinary slots and ordinary spawning ignores them, so up to 30 meteors can be alive. A hit beyond the ceiling of 10 reserves nothing; nothing is reserved during a boss fight and a boss entrance clears reservations. Hatching-meteor children (kind 21) still use the ordinary 20 as in the source: the user's word '부화체' was read as the summoned meteors; confirm if hatch children should also move to the separate ceiling.
18. P3-03: G1 fixed (shockwaves now resolve after movement and comet trails, matching the source). All final automated checks pass, but temporal-cap policy awaits the user; do not close the gate or promote P3-02 yet. Choose preserve-all queued summons under a live cap, explicit cap bypass, or explicit acceptance of dropping contacts. See `P3-03_COMBAT_REVIEW.md`. The older item 17 describes current code, NOT approved policy. E3 sniper swept-collision difference remains recorded.

1. Version control: resolved by P0-04 (local Git, baseline `3aee103`). No remote; nothing is pushed. Claude commits locally at sensible checkpoints (user decision 2026-10-12); Codex commits only on request.
2. Stale boss attack test: resolved by P0-02 (61/0 on current code).
3. Claude Code (local) can run `tests/Run-QuietTest.ps1`, Python and Git. The cloud/desktop Claude session still cannot; it is limited to file access and Funplay MCP.
4. Python differential fixed by P0-07: all four `compare_arcade_*.py` scripts use `Run-QuietTest.ps1`, which supplies headless/Dummy-audio/windowless execution, GUID logs, bounded waits and owned-process termination. The 2026-10-12 run passed 126/0 and preserved the old fixed-name logs byte-for-byte.
5. Stray files: `new_gd_script.gd` at the project root (user-saved shockwave fixture, keep), `*.tmp` files in `tests/` and `scripts/core/` (ignored by `.gitignore`). Do not delete without user approval.
6. `.funplay/skills/funplay-godot-project.md` still says tool profile `core`; the live server reports `full`. Regenerating it is Funplay-owned; harmless.
7. Source copies (P1-01, hashes): `Downloads\Stellaria_v30.0.zip` (13 differing files incl. `engine.py`, `upgrades.py`, `main.py`, `config.py`; 83 missing) and `new-chat\outputs\Stellaria_v30.0` (18 differing files incl. `engine.py`, `upgrades.py`, `main.py`, `storage.py`; 120 missing) are **different builds**. Never use them as parity sources; `reference/arcade/` stays canonical.
8. The preserved snapshot does not contain `cloudflare/` (`worker.mjs`, `schema.sql`, migrations) or `leaderboard.example.json`, which exist only in the origin folder. `MASTER_PLAN.md` P5-03 names `cloudflare/` as source. User decision 2026-10-12: the Cloudflare shared leaderboard (sharing rankings between computers) is applied only after the base game is fully built, so P5-03/P5-04 stay last before release and nothing is needed from `cloudflare/` until then; how to provide those files is decided when P5-03 opens. The origin folder also holds `leaderboard.json` and a `leaderboard-test-*/scores.db`; agents did not open them and must not copy them into the project.
9. Evidence identity: the 2026-10-11 logs (1349/126) describe commit `d063556` code; P4-01 changed gameplay code, so §2 now lists the 2026-10-12 run on the P4-01 tree.
14. P2-02/P2-03/P2-04 result: the P2-02 audit (340 executed comparisons, seven logic findings F1-F7, five notes) and the P2-03 fixes were accepted by the P2-04 fresh review. Each F2/F5/F6/F7 regression key was proved by reverting its fix. The review found one more logic difference and fixed it (R1: the leech heal now lands before the kill explosion of a kind-12 meteor, as in the source), and three weaknesses of the audit harness, all repaired (R2 `impact_pierce_*` compared nothing, R3 crit value not compared at apply, R4 tolerance too wide for small values); two further differences are recorded without a fix (R6 shrapnel at the 180-shot cap, R7 mirrored rotation direction). `compare_arcade_cards.py` now has 368 keys and passes with N1-N3 differing by design. Verification scope and limits: `docs/ai/P2-02_CARD_AUDIT.md` section 10. Random chances (crit, buff drop) are verified by reading only; nothing was seen on screen; HV-01 and HV-02 stay pending.
17. P3-02 (implemented, not yet gate-verified): E1 the temporal meteor now glides to a halt during its teleport warning; E2 satellite orbits, prism hexagons and the temporal teleport offset are mirrored into y-down space (the teleport clamp is x 35..1245, y 100..685); E4 hostile shots live from 50 px above to 40 px below the screen; E5 meteors more than 150 px beside or 100 px below the screen are removed without credit (kinds 11, 13, 14, 26 exempt); N1 the invincibility countdown runs after mine zones and boss hazards in the same tick, and a boss entrance in that tick keeps its full 2.5 s grace as in the source. `compare_arcade_enemies.py` is now strict (exit 1 on any difference outside five recorded E3 keys). Temporal summon cap policy (deliberate): reservations count against the 20-meteor cap, a hit that finds the cap full reserves nothing, and nothing is reserved during a boss fight. Open user decision E3: sniper shots always hit a standing player (swept collision); unchanged. Two older assertions that encoded the pre-fix behavior were adapted in `tests/temporal_enemy_test.gd`.
16. P3-01 audit result: enemy logic matches the source in 187 of 214 executed comparisons (25 non-boss kinds in four situations, spawn schedule and stats, deaths, support kinds). Findings: E1 temporal meteor stops dead during its teleport warning (medium), E5 meteors far outside the screen are never removed (medium), E2 three rotations turn the mirrored way (low), E4 hostile shot bounds mirrored vertically (low). Decision item E3: sniper shots always hit a standing player because of Godot's swept collision, while most source shots jump over the player. `tests/compare_arcade_enemies.py` exits 0 while these are open, so its keys are not in the pass/fail totals of section 2.
15. P5-01 notes: (a) the record file is `user://scores.json` (Godot's app data folder of this project); it uses the source's row format, and the source `storage.py` reads a Godot-written file and vice versa (differential), but the Arcade game's own save is never opened. (b) The admin PIN of the ranking screen is the source value, hard-coded in `scripts/ui/ranking.gd` as in `main.py`; anyone who can read the project can read it. (c) Not in the source: the report has "기록 없이 다시 출격" and "기록 없이 메인 메뉴" buttons so the loop can be tested without filling the ranking; the source only lets a participant leave through the record entry. The user should decide whether the event build keeps them. (d) Name entry uses a Godot `LineEdit`, which handles Korean IME composition itself; this has not been tried by a person (HV-06). (e) Saved rows keep exactly the fields the source saves; the ranking detail shows 0 for counters the source never stored locally (damage taken, shield absorbed, hits, XP, orbs) — same as the source.
12. Editor import (observed 2026-10-12 17:17): `.import` files now exist for the eight music tracks and `chest_special.png`, so a real run will play music and draw the source special-chest sprite. Neither has been heard or seen.
13. Open user decision from P4-04: the source allows ESC/pause, the guide and give-up during the death sequence (pausing holds the death clock); Godot refuses all input there because MASTER_PLAN P2-01 says so. Kept as a recorded difference unless the user wants source behavior.
11. P2-01 decisions and known differences (details in `HANDOFF_LOG.md`): during the death sequence no chest or level-up draw can open (the source opens one and then never ends the run); HP is held at 0 (the source lets leech/regen refill the bar while dying); the dying rules apply from the moment of death inside the fatal tick (the source finishes the current frame's remaining sub-steps at normal speed); pause, codex and probability screens are refused while dying. The source overlay vignette (eight inset boxes) and camera drift toward the wreck are not ported (P6-02).
12. P4-04 findings (details in `HANDOFF_LOG.md`): (a) fixed — the boss health bar was tinted with `modulate`, which also tinted its child phase markers with the fill colour, so a marker was invisible until HP had already fallen below it; `run.gd` now uses `self_modulate` and the source marker tints; (b) the source lets the player pause (ESC), open the guide (H) and give up from the pause menu during the death sequence; Godot refuses all input there, following `MASTER_PLAN.md` P2-01 — a deliberate difference that P2-01 had left as an open question; (c) the rest of the fatal frame still advances the world at normal speed (as in the source) while the ship and the run clock stop at once; (d) music: the source plays `early1` in the menu and keeps it running into the run; Godot has no menu music and restarts the track on every new run because the player belongs to the run scene, and the older `ambient.wav` loop (never played by the source) still runs under the music — both left for the presentation track (P6-08, HV-05); (e) `world.gd` hit/skill flashes fade in real time during the 0.28× death sequence (presentation only).
10. P4-01 decisions and known differences (details in `HANDOFF_LOG.md`): (a) the source 1% special-chest roll for treasure chests is included, on Claude's recommendation with no objection from the user; (b) when a level-up and a chest pickup fall in the same tick the source overwrites the special cards with the level-up draw while the special-draw flags stay set — Godot instead finishes the special draw and then shows the queued level-up, so no reward is lost (`DIFFERS_FROM_ORIGINAL`, deliberate); (c) `high_cards` and other result statistics are left to P5-01; (d) `assets/ui/chests/chest_special.png` was copied from the source but the editor has not imported it yet, so the tier-7 chest is drawn with the tinted divine sprite until the editor rescans.
11. P4-02 findings (details in `HANDOFF_LOG.md`): (a) fixed — `run.gd` `_confirm_chest_card` hid the modal of a level-up queued behind an ordinary chest, leaving the game paused with invisible cards; (b) the same-tick difference in item 10(b) also covers ordinary chests, and the source behavior was reproduced by running `engine.py`; (c) Godot closes a special draw when no special stage is left, where the source would stay stuck (unreachable through chests, relevant if P5-01 grants special stages another way); (d) for P2-01: the source opens a chest touched during the death sequence and then never ends the run — do not port that; (e) the ordinary level-up reveal lock of `main.py` `cards_ready` (1.35 s, restarted by a reroll) does not exist in Godot and belongs to the presentation tasks.

## 5. Legacy documents

`MIGRATION_STATUS.md`, `FEATURE_MATRIX.md`, `README.md`, and `docs/*.md` (Korean) are the historical record up to 2026-10-11 and remain valid evidence sources. They are **not** canonical for current state after this date. Do not delete them.

## 6. Current task

See `docs/ai/CURRENT_TASK.json`. P6-04 is closed, so the PROTOTYPE milestone is reached: the next step is the user playing the whole loop (menu, run, cards, bosses, death, record, ranking). No agent task is claimed. After the playtest: P6-08, P6-05, P6-02, P6-06, P6-07, P5-03/P5-04, P6-03. 22 of 31 queue tasks are done.
Astra High is reserved for three consolidated gates: `P3-03` combat, `P5-02` event meta, and `P6-03` final release.
P0-07 changed test tooling only; gameplay behavior and phase acceptance were not changed.
