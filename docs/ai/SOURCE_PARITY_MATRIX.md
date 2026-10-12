# SOURCE_PARITY_MATRIX

Original: `reference/arcade/` (STELLARIA v30.0, Python Arcade). Godot: `res://`.
Baseline date: 2026-10-11. Built from code reading, current test logs, and Funplay MCP results. Legacy Korean equivalent: `FEATURE_MATRIX.md`.

Allowed statuses (no others):
- `VERIFIED` — implemented and supported by direct compile, automated test, runtime inspection, or explicit human-playtest evidence. Here, almost always *automated logic* evidence; the "Human" column says whether a person has checked it.
- `IMPLEMENTED_NOT_VERIFIED` — code exists, required verification missing or stale.
- `PARTIAL` — only part of the required behavior exists.
- `NOT_IMPLEMENTED` — no meaningful implementation.
- `DIFFERS_FROM_ORIGINAL` — exists but materially differs.
- `GODOT_EXTENSION` — not in the original.

"Current" evidence = log newer than the last code edit (2026-10-11 13:43). Older logs are cited but do not make a row `VERIFIED`.
Rule: a similarly named script is never evidence by itself.

Note (2026-10-12, P3-03-U1): user rules without a source counterpart: hatchlings and temporal summons are minions (outside the ordinary cap, no count limit, 10 s lifetime by health decay); the sniper aim follows the player until 0.06 s before the shot. These supersede the ceiling of 10 in the next note.

Note (2026-10-12, summon rule): by user decision temporal-hit summons are weakened temporal meteors (40% health, 70% radius, 5-shot volley) under a separate ceiling of 10; this is a user extension with no source counterpart. P3-03 is closed.

Note (2026-10-12, P3-03): automated integration review found/fixed G1 (shockwave collision before player movement/trails). New differential 18/0 and boundary suite 30/0; full regression 35 suites 1842/0, 12 comparators 920/0, MCP compile 103/0. See `P3-03_COMBAT_REVIEW.md` and `validation/20261012-p3-03-regression-summary.log`. No new status promotion: gate remains blocked on explicit resolution of the temporal-cap conflict. Existing cap behavior is not user approval. E3 sniper exception is not source equivalence; visual/human gates remain pending.

Note (2026-10-12, P3-02): findings E1, E2, E4, E5 and note N1 are fixed; `compare_arcade_enemies.py` is strict and reports 214 keys equal apart from five recorded E3 keys (sniper swept collision, user decision). Rows stay unpromoted until the P3-03 gate.

Note (2026-10-12, P3-01): every non-boss kind was compared with the source in `tests/compare_arcade_enemies.py` (214 keys, 187 equal); per-kind results and the open findings E1-E5 are in `docs/ai/P3-01_ENEMY_AUDIT.md`. Section C rows are promoted after P3-02 and the P3-03 gate, not before.

Note (2026-10-11 23:43): the full regression re-ran every suite on current code, including all per-enemy suites cited below as `2026-10-08` (all passed; logs in `validation/20261011-regression-summary.log`). Only the boss basic-attack row was promoted in this pass; section C per-enemy rows keep their status until `P3-01` re-checks each one against the original.

## A. Core loop and player

| Feature | Original | Godot | Status | Evidence | Human |
|---|---|---|---|---|---|
| Project boot, main scene, autoloads | `launch.py`, `main.py` `MeteorWindow` | `project.godot`, `scenes/main.tscn`, `scripts/core/app.gd` | VERIFIED | Funplay `get_project_info`, `list_autoloads`, `get_script_errors` 81/0 (2026-10-11) | — |
| Main menu | `main.py` state `menu` | `scripts/ui/main_menu.gd` | PARTIAL | Start/Quit only; no settings, ranking, tutorial entry | No |
| Movement (inertia, keys, click-to-move), bounds | `engine.py` `Player`, `Game.update` | `run_state.gd` | VERIFIED | `phase1_test` 155/0 (13:44) | No |
| Auto-aim / auto-fire | `engine.py` `shot` | `run_state.gd` `fire_bullet` | VERIFIED | `phase1_test` (13:44) | No |
| HP, shield full-block, 10 s lock, combo kept | `engine.py` `hurt` | `run_state.gd` `hurt` | VERIFIED | `phase1_test` (13:44) | No |
| Score, combo multiplier | `engine.py` `combo_multiplier`, `native_accel` | `run_state.gd` | VERIFIED | `phase1_test`, `phase2_end_to_end` (13:44 / 22:15) | No |
| Pause (ESC), give up | `main.py` `pause`, `confirm_give_up` | `run.gd` `_show_pause` | PARTIAL | Pause menu with end-run button; `Q` give-up key not handled | No |
| Death sequence (2.6 s, world at 0.28×, input lock, one result) | `engine.py` `start_death`, `Game.update`, `tick(dying=True)`; `config.py` `DEATH_DURATION` | `run_state.gd` `start_death`, `advance_frame`, `tick`; `card_effects.gd` guards; `run.gd` overlay and input lock | VERIFIED | Logic only. P4-04 review 2026-10-12: every `dying` guard of `Game.tick` read against the diff and the source run in a throwaway script; `death_sequence_test` 58/0, `compare_arcade_death.py` 17/0 (timeline and frame count, 0.28× motion, frozen player clocks, spawning, contact recoil, drones, pickups, revive, intro hold, give-up, fatal contact kill), full regression 1590/0 (`validation/20261012-p4-04-regression-summary.log`). Cross-model combat gate P3-03 still applies. Overlay, slow motion and the hidden ship never seen on screen (HV-01); vignette boxes and camera drift not ported (presentation) | No |
| Draws, healing, fatal tick and input during the death sequence | `engine.py` (a chest or level-up draw opens and the run never ends — reproduced in P4-04; HP can refill; the rest of the fatal frame still moves and fires); `main.py` (ESC pause, H guide and give-up from pause stay available while dying) | `run_state.gd` (no draw opens, HP held at 0, dying rules apply from the moment of death inside the fatal tick); `run.gd` (pause, codex, probability, keys and clicks refused while dying, per `MASTER_PLAN.md` P2-01) | DIFFERS_FROM_ORIGINAL | Deliberate. P4-04 confirmed each difference is implemented completely (`death_sequence_test`, including every card API and the real scene loop). The input lock differs from the source and was not listed as a difference by P2-01 | No |
| Result screen with stat groups/tabs | `main.py` `result_stat_groups`, `draw_result_tabs`, `result_action` | `scripts/meta/report.gd`, `result_flow.gd`, `run.gd` `_render_result` | IMPLEMENTED_NOT_VERIFIED | P5-01: four statistic groups and twelve badge lines equal to the source text (`compare_arcade_meta.py`), TAB/arrow switch, ENTER flow; plain text layout; two no-record exit buttons are a Godot extension | No |
| Fullscreen F11 | `main.py` `toggle_fullscreen` | `app.gd` | IMPLEMENTED_NOT_VERIFIED | Code present; no current test | No |
| Resolution scaling (960×540 min) | `display.py` | `project.godot` stretch `canvas_items` | IMPLEMENTED_NOT_VERIFIED | Historical independent-window check (legacy docs), not re-run | No |

## B. Progression

| Feature | Original | Godot | Status | Evidence | Human |
|---|---|---|---|---|---|
| XP requirement, level-up, card modal pauses combat | `engine.py` `xp_requirement` | `run_state.gd` `_check_level` | VERIFIED | `phase1_test`, `phase2_followup` (13:44 / 22:15) | No |
| XP gem tiers and merging | `engine.py` `drop_gem`, `update_gem_merges` | `progression_flow.gd` | VERIFIED | Logic only. `phase2_followup` 51/0 (22:15) | No |
| Level-up pick lock and luck-roulette manual reveal | `main.py` `card_reveal_age`, `cards_ready`, `card_action`, reroll branch (711) | `run.gd` `_cards_ready`, `_needs_reveal`, `_select_card` | VERIFIED | Logic only. P2-04 review 2026-10-12: timing formula, manual reveal, reroll reset, queued level-up, keys 1/2/3, two-card roulette and reroll of a face-down card read against the source and exercised in `card_logic_fixes_test` 63/0 (run scene, incl. the real physics loop). Plain text only; never seen on screen (HV-02); the `animation` speed setting is not ported (P6-08) | No |
| Card draw: tier first, weights, Lv.8 divine, luck | `upgrades.py` `choices`, `tier_probabilities` | `card_rules.gd` | VERIFIED | `phase2_followup`/`card_effects` current; Python comparison per legacy `docs/PHASE2_FOLLOWUP.md` | No |
| 126 non-special card effects | `engine.py` `apply`, `shot`, `tick`, `skill_damage`; `upgrades.py` | `card_effects.gd`, `run_state.gd` | VERIFIED | Logic only. P2-04 review 2026-10-12: `compare_arcade_cards.py` 368/0 against the unmodified source (apply of all 126 cards incl. crit, 239 non-apply keys, notes N1-N3), F1-F7 fixes read against the source and revert-proved, one more fix R1 (leech before the kind-12 kill explosion), full regression 31 suites 1654/0 (`validation/20261012-p2-04-regression-summary.log`). Scope and limits: `docs/ai/P2-02_CARD_AUDIT.md` section 10 (crit and drop chances by reading; no per-enemy-kind interaction, that is P3-01). Cross-model combat gate P3-03 still applies | No |
| Power-up buff drops (9 kinds, `supply`) | `engine.py` `drop_buff`, `collect_buff`, `buff_drop_chance` | `run_state.gd` `active_buffs`, `card_effects.gd` `collect`, `pickups`, `on_kill` | VERIFIED | Logic only. P2-04 review 2026-10-12: 9 kinds, durations, stacking, instant effects, pickup pull/radius/lifetime and the 8-pickup limit equal to the source in `compare_arcade_cards.py` (group E, note N2: collected one tick earlier); drop chance and the luck buff's +3% by reading only. Cross-model combat gate P3-03 still applies | No |
| Normal chests: tier roll, 3 fixed-tier cards, 1.55 s reveal, confirm | `engine.py` `chest_tier_roll`, `open_chest`, `confirm_chest_card` | `run_state.gd`, `progression_flow.gd`, `run.gd` | VERIFIED | Logic only. `phase2_followup`, `phase2_end_to_end` (22:15) | No |
| Chest presentation / art | `assets/ui/chests`, `main.py` | `world.gd`, 7 chest PNGs | PARTIAL | Basic UI; final animation not ported | No |
| Probability screen (P) | `panels.py` `draw_card_probability` | `run.gd` `_show_probability` | IMPLEMENTED_NOT_VERIFIED | Historical capture only | No |
| Codex (H): meteors by direct kill, 126-card catalog | `panels.py`, `main.py` | `run.gd` `_show_codex`, `_show_card_catalog` | PARTIAL | Discovery logic tested in suites; UI not original | No |
| Card inventory, cooldown, buff, tooltip panels | `panels.py` `inventory`, `cooldowns`, `buff_status`, `tooltip` | — | NOT_IMPLEMENTED | — | — |
| Right-click card reroll | `engine.py` `reroll_card`, `main.py` `on_mouse_press` | `run_state.gd` `reroll_card`, `run.gd` `_card_gui_input` | VERIFIED | Logic only. P4-02 review 2026-10-12: source read against the diff, `boss_rewards_test` 113/0, `compare_arcade_boss_rewards.py` 55/0, full regression 1462/0 (`validation/20261012-p4-02-regression-summary.log`). Cross-model combat gate P3-03 still applies. Covers charge use, tier binding, exclusion of shown cards, invalid index/empty pool, refusal in a special draw, reroll of an already selected chest card. The right-click was driven only by a synthetic event; never clicked on screen (HV-04) | No |
| Special cards (4, tier 7): reroll, score ×1.5, wish, combo guard | `upgrades.py` `SPECIAL_UPGRADES`, `special_choices`, `special_stage_text`; `engine.py` `apply_special`, `hurt`, level-up wish | `card_rules.gd` `special_choices`/`special_stage_text`, `run_state.gd` `apply_special`/`_apply_wish`/`hurt` | VERIFIED | Logic only. P4-02 review 2026-10-12: source read against the diff, `boss_rewards_test` 113/0, `compare_arcade_boss_rewards.py` 55/0, full regression 1462/0 (`validation/20261012-p4-02-regression-summary.log`). Cross-model combat gate P3-03 still applies. Score rounding compared exactly for 1206 scores; combo guard on phase/shield/HP/lethal/revive hits; wish ceiling, level gate, kept token, roulette level | No |
| Treasure chest 1% special roll (`SPECIAL_CHEST_CHANCE`) | `engine.py` `chest_tier_roll` | `run_state.gd` `roll_chest_tier` | VERIFIED | Logic only. P4-02 2026-10-12: roll order read against `chest_tier_roll`; statistical check in `boss_rewards_test` (40000 rolls, 300-500 accepted). Included by Claude's recommendation | No |
| Level-up and chest pickup in the same tick | `engine.py` `Game.tick` (the level-up draw overwrites the cards of a chest opened in the same tick, special or ordinary, while the chest flags stay set) | `run_state.gd` `_check_level` (chest draw first, level-up queued until it closes) | DIFFERS_FROM_ORIGINAL | Deliberate: the source loses the chest. P4-02 reproduced the source behavior by running `engine.py` for both chest kinds and confirmed the Godot order in `boss_rewards_test` (state and run scene). P4-02 fixed `run.gd` `_confirm_chest_card`, which hid the queued level-up modal | No |

## C. Enemies (IDs per `config.py` `METEORS`)

Shared rules — HP growth over time, tracking 0.7×, large-meteor response 0.85, body contact damage 25 — are `VERIFIED` by `combat_parity_test` 200/0 (13:44) with Python `Game.tick` comparison (legacy log). Mixed 25-kind combat is `VERIFIED` by `special_integration_test` 70/0 (22:15). Per-enemy rows below are `IMPLEMENTED_NOT_VERIFIED` when their dedicated suite last ran 2026-10-08, before later combat changes.

| ID | Name | Godot | Status | Evidence | Human |
|---|---|---|---|---|---|
| 0 | 일반 Normal | `run_state.gd`, `enemy_combat.gd` | VERIFIED | `phase1_test` (13:44) | No |
| 1 | 소형 Small | same | VERIFIED | `phase2_*` (22:15) | No |
| 2 | 대형 Large | same | VERIFIED | `phase2_*`, `combat_parity` | No |
| 3 | 분열 Splitter (→ 2× ID 1) | same | VERIFIED | `phase2_*` (22:15) | No |
| 4 | 돌진 Dash | `special_enemies.gd` | IMPLEMENTED_NOT_VERIFIED | `special_enemies_test` 2026-10-08 | No |
| 5 | 연쇄 돌진 Chain dash | `special_enemies.gd` | IMPLEMENTED_NOT_VERIFIED | same | No |
| 6 | 단발 Single shot | `enemy_combat.gd` | IMPLEMENTED_NOT_VERIFIED | `enemy_combat_test` 2026-10-08 | No |
| 7 | 연사 Burst | `enemy_combat.gd` | IMPLEMENTED_NOT_VERIFIED | same | No |
| 8 | 산탄 Shotgun | `enemy_combat.gd` | IMPLEMENTED_NOT_VERIFIED | same | No |
| 9 | 레이저 Laser | `special_enemies.gd` `step_laser` | IMPLEMENTED_NOT_VERIFIED | `ranged_support_batch_test` 2026-10-08 | No |
| 10 | 증폭 Amplifier | `special_enemies.gd` `step_support` | IMPLEMENTED_NOT_VERIFIED | same | No |
| 11 | 가속 Echo/accelerator | `step_echo` | IMPLEMENTED_NOT_VERIFIED | `echo_enemy_test` 2026-10-08 | No |
| 12 | 폭발 Explosive | `step_explosive` | IMPLEMENTED_NOT_VERIFIED | `explosive_enemy_test` 2026-10-08 | No |
| 13 | 성간 파쇄자 Mid boss | `boss_flow.gd`, `boss_special.gd` | PARTIAL | Codex text and music selection reviewed in P4-04, reward logic in P4-02 (logic only); never seen or heard (HV-04, HV-05); details in section D | No |
| 14 | 종말의 관측자 Final boss | same | PARTIAL | Codex text and music selection reviewed in P4-04, reward logic in P4-02 (logic only); never seen or heard (HV-04, HV-05); details in section D | No |
| 15 | 중력 렌즈 Gravity lens | `special_enemies.gd` | IMPLEMENTED_NOT_VERIFIED | `advanced_special_batch_test` 2026-10-08 | No |
| 16 | 공허 지뢰 Void mine | `step_mine_layer`, `step_mines` | IMPLEMENTED_NOT_VERIFIED | `void_mine_enemy_test` 2026-10-08 | No |
| 17 | 프리즘 Prism | `step_prism_enemy`, `intercept_prism` | IMPLEMENTED_NOT_VERIFIED | `advanced_special_batch_test` 2026-10-08 | No |
| 18 | 맥동 성핵 Pulse core | `step_pulse_core` | IMPLEMENTED_NOT_VERIFIED | `pulse_core_enemy_test` 2026-10-08 | No |
| 19 | 시공 도약 Temporal | `step_temporal` | DIFFERS_FROM_ORIGINAL | Teleport/warning match; volley 8→10 + per-hit summons by user rule (see E). `temporal_enemy_test` 13:21 (pre-final edit) | No |
| 20 | 혜성 Comet | `emit_comet_trail` | IMPLEMENTED_NOT_VERIFIED | `comet_enemy_test` 2026-10-08 | No |
| 21 | 부화 Hatching | `hatch` | IMPLEMENTED_NOT_VERIFIED | `hatching_enemy_test` 2026-10-08 | No |
| 22 | 저격 Sniper | `step_sniper`, `fire_sniper` | IMPLEMENTED_NOT_VERIFIED | `ranged_support_batch_test` 2026-10-08 | No |
| 23 | 궤도 Orbit (satellites) | `satellite_position`, `intercept_satellite` | IMPLEMENTED_NOT_VERIFIED | `advanced_special_batch_test` 2026-10-08 | No |
| 24 | 보물 Treasure | `run_state.gd` | VERIFIED | Logic only. `phase2_followup` (22:15) | No |
| 25 | 충격파 Shockwave | `step_shockwave`, `step_waves` | IMPLEMENTED_NOT_VERIFIED | `shockwave_enemy_test` 2026-10-08 | No |
| 26 | 급속 돌진체 Rush (`rush.py`) | `prepare_rush`, `step_rush`; spawn 30 s after final boss | IMPLEMENTED_NOT_VERIFIED | `advanced_special_batch_test` 2026-10-08; spawn timing in `boss_foundation_test` (13:44) | No |
| — | Meteor/ship visuals | `visuals.py`, `render_cache.py` | DIFFERS_FROM_ORIGINAL | `world.gd` minimal procedural shapes | No |
| — | Nebula background | `space.frag`, `render_cache.create_space` | NOT_IMPLEMENTED | Star background only | — |

## D. Bosses

| Feature | Original | Godot | Status | Evidence | Human |
|---|---|---|---|---|---|
| Spawn timeline (mid 180 s → final +120 s → rush +30 s), normal-spawn lock, intro pause | `engine.py`, `encounters.py` | `boss_flow.gd`, `run_state.advance_frame` | VERIFIED | `boss_foundation_test` 63/0, `boss_integration_test` 96/0 (13:44) | No |
| Phases (mid 50%; final 67%/34%), health bar, name | `engine.py` | `boss_flow.gd`, `run.gd` | VERIFIED | Logic only. `boss_foundation_test` (13:44) | No |
| Basic attacks (mid triple laser, dash, rings; final 5-pattern cycle) | `engine.py` `Game.tick`, `encounters.mid_triple_laser` | `boss_flow.gd` | VERIFIED | Logic only. `boss_attack_patterns_test` 61/0 and `compare_arcade_boss_attacks.py` 12/0 (2026-10-11 23:41) | No |
| Advanced mechanics (cores, summons/tethers, warp, homing, ray layouts, rotating lasers, compression) | `encounters.py` `boss_special`, `BossCore`, `install_rotating_lasers` | `boss_special.gd` | VERIFIED | `boss_special_test` 98/0 (13:44); Python differential reported in legacy doc | No |
| Simultaneous boss/player death settlement | `engine.py` `finish` | `run_state.gd` | VERIFIED | `boss_integration_test` (13:44) | No |
| Kill reward XP/score/codex | `engine.py` | `boss_flow.defeated` | VERIFIED | Logic only. `boss_integration_test` (13:44) | No |
| Guaranteed tier-7 special chest (drop, contact open, three picks) | `engine.py` `drop_chest`, `open_chest`, `choose_chest_card` | `boss_flow.gd` `defeated`, `run_state.gd` `_open_special_chest`, `run.gd` `_show_special_cards` | VERIFIED | Logic only. P4-02 review 2026-10-12: source read against the diff, `boss_rewards_test` 113/0, `compare_arcade_boss_rewards.py` 55/0, full regression 1462/0 (`validation/20261012-p4-02-regression-summary.log`). Cross-model combat gate P3-03 still applies. Drop, claim flag, contact open, three picks, capped-card replacement, all-capped chest left on the ground, two bosses, death/revive/give-up. Godot also closes a draw when no special stage is left (the source would leave it stuck; unreachable through chests). Modal, reveal lock and chest sprite never seen on screen (HV-04); chest art falls back to a tinted sprite until `chest_special.png` is imported | No |
| Boss codex descriptions (unlocked by direct kill) | `panels.py` `ENEMIES[13/14]` | `boss_flow.gd` `PHASE_THRESHOLDS`, `codex_lines`, `codex_text`; `run.gd` `_show_codex` | VERIFIED | Logic only. P4-04 review 2026-10-12: text equals the source strings (`compare_arcade_boss_codex.py` 8/0), percentages come from the table the phase logic reads, phase starts measured from the source simulation equal Godot (50; 67, 34), `boss_codex_music_test` 62/0, full regression 1590/0 (`validation/20261012-p4-04-regression-summary.log`). Cross-model combat gate P3-03 still applies. Shown as plain lines in the existing codex list; never seen on screen | No |
| Boss health-bar phase markers | `main.py` boss bar (line 1355/1358: lighter tint than the fill) | `run.gd` `boss_markers`, `BOSS_MARKER_COLORS` | IMPLEMENTED_NOT_VERIFIED | P4-03: positions from `PHASE_THRESHOLDS`. P4-04 fixed a defect: the bar was tinted with `modulate`, which also tinted the child markers with the fill colour and hid them on the filled part of the bar; now `self_modulate` plus the source marker tints, with a colour-contrast check in `boss_codex_music_test`. Not promoted: headless layout and colour checks only, never seen on screen (HV-04) | No |
| Boss and sector music selection (`boss1/2`, `early/mid/late` × 2) | `main.py` `on_update`, `set_music` | `scripts/core/music_director.gd`, `run.gd` `_update_music`/`_play_music` | VERIFIED | Selection logic only. P4-04 review 2026-10-12: keys equal the executed source lines for 17 times × 4 enemy sets (differential), priority boss2 > boss1 > sector, boundaries 90 s / 240 s, variant by minute, `early1` on the result and on give-up, unchanged during pause and the death sequence, no restart on an unchanged key, no audio player in headless (`boss_codex_music_test` 62/0, `death_sequence_test`). Not covered by any run: the `AudioStreamPlayer` path itself (created only outside headless; code read only), looping, levels. Differences from the source: no music in the menu (the player belongs to the run scene, so the track also restarts on "restart"), and the older `ambient.wav` loop, which the source never plays, still runs under the music. Never heard (HV-05); volume fixed at source defaults; music files are not imported yet | No |

## E. Godot extensions

| Feature | Godot | Status | Evidence |
|---|---|---|---|
| App / RunState / World / Run separation; deterministic `tick` vs real-time `advance_frame` | `app.gd`, `run_state.gd`, `run.gd`, `world.gd` | GODOT_EXTENSION | Architecture |
| Swept (segment) collision for bullets and dashes; satellite/body ordering | `run_state.gd`, `special_enemies.gd` | GODOT_EXTENSION | `combat_parity_test`, `special_integration_test` |
| ID 19: 10-bullet volley, one-time player-position homing, one summon per hit (user rule) | `special_enemies.gd` | GODOT_EXTENSION | `temporal_enemy_test` 13:21 |
| 20-enemy cap includes reservations and boss summons | `run_state.gd` `has_spawn_slot` | GODOT_EXTENSION | `special_integration_test` |
| Boss entry clears leftover hazards/trails/summon reservations | `boss_flow.gd` | GODOT_EXTENSION | `boss_foundation_test` |
| Self-destruct does not unlock codex (score kept) | `run_state.gd` | GODOT_EXTENSION | `special_integration_test` |
| Quiet headless test runner, per-process log files | `tests/Run-QuietTest.ps1`, `Run.ps1` | GODOT_EXTENSION | Used by all current logs |

## F. Event meta, audio, and UI (Phases 5–6)

| Feature | Original | Godot | Status |
|---|---|---|---|
| Participant ID/name entry, Korean IME composition | `main.py` editor, `windows_ime.py` | `scripts/meta/result_flow.gd`, `run.gd` `_render_identity` (Godot `LineEdit`) | IMPLEMENTED_NOT_VERIFIED | P5-01: flow equals `result_action` (differential trace), `event_flow_test` 53/0; the source hand-rolled IME handling is replaced by the engine text field; never typed by a person (HV-06). Plain UI. |
| Run statistics for badges | `badges.py` `run_metrics`, `engine.py` counters | `run_state.gd` counters and `heal`, `scripts/meta/badges.gd` `run_metrics` | IMPLEMENTED_NOT_VERIFIED | P5-01: `compare_arcade_meta.py` 91/0 (counters, metrics, saved record built by executing the `main.py` lines) |
| 12 badges × 5 tiers + special, red orders | `badges.py` | `scripts/meta/badges.gd` | IMPLEMENTED_NOT_VERIFIED | P5-01: tiers at every threshold boundary, formatting, next requirement and red orders equal (`compare_arcade_meta.py`). Shown as text lines; badge artwork is presentation (P6-02). |
| Local score storage with corrupt-file recovery | `storage.py` | `scripts/meta/score_store.gd` | IMPLEMENTED_NOT_VERIFIED | P5-01: `compare_arcade_store.py` 23/0 incl. both directions of file compatibility; `score_store_test` 40/0 (read-only file, interrupted write, damaged file backup). Adds temp-file adoption after an interrupted replace (GODOT_EXTENSION). |
| Shared leaderboard client (outbox, retry, admin update) | `shared_scores.py`, `cloudflare/` | — | NOT_IMPLEMENTED |
| Ranking screen, admin PIN edit/delete | `main.py` `ranking`, `pin` states; `shared_scores.admin_update` (local half) | `scripts/ui/ranking.gd`, `scripts/meta/report.gd` | IMPLEMENTED_NOT_VERIFIED | P5-01: four sort tabs equal to `ranking_rows` (differential), detail view, admin rename/delete in `event_flow_test`. Plain list; no medals, colors or mouse-wheel paging of the source layout. |
| Tutorial / briefing | `briefing.py`, `main.py` `guide_*` | — | NOT_IMPLEMENTED |
| Settings (master/music/SFX), mute M | `main.py` `open_settings`, `settings.json` | — | NOT_IMPLEMENTED |
| Sector music early/mid/late ×2 | `main.py` `set_music` | `music_director.gd` (see section D) | IMPLEMENTED_NOT_VERIFIED |
| SFX | WAV files in `reference/arcade/` | `run.gd` 9 players (ambient, shot, enemy shot, sniper, laser, shield cast, hit, kill, xp) | PARTIAL |
| F3 performance overlay | `performance_monitor.py` | action only | NOT_IMPLEMENTED |
| Damage numbers | `engine.py` `damage_number` | — | NOT_IMPLEMENTED |
