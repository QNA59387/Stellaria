# ARCHITECTURE

Describes the code as it exists on 2026-10-11 (verified by reading the files). Design history and coordinate rules are in `docs/ARCHITECTURE.md` (Korean); where they disagree, this file describes the current code.

## 1. Runtime structure

```
project.godot ── main scene: res://scenes/main.tscn
│
├─ Autoload App (scripts/core/app.gd, PROCESS_MODE_ALWAYS)
│    input map registration, F11 fullscreen, loads data/source_catalog.json,
│    arcade_position()/arcade_vector() coordinate helpers
├─ Autoload FunplayMcpRuntimeBridge (addons/funplay_mcp/runtime/…)  ← addon, do not edit
│
├─ scenes/main.tscn  MainMenu (Control) ── scripts/ui/main_menu.gd
│      "Start" → change_scene_to_file("res://scenes/run.tscn"); "Quit"
│
└─ scenes/run.tscn  Run (Node2D) ── scripts/core/run.gd
       ├─ state: RunState (RefCounted, scripts/core/run_state.gd)   ← all game state & simulation
       ├─ World (Node2D, scripts/combat/world.gd)                    ← drawing only, created in code
       ├─ HUD / modal UI (CanvasLayer + Controls, built in run.gd)
       └─ AudioStreamPlayers (built in run.gd; skipped when DisplayServer is "headless")
```

Each new run instantiates a fresh `run.tscn`; discarding the scene discards all run state. Nothing persists between runs.

## 2. Responsibilities

| File | Size | Role |
|---|---|---|
| `scripts/core/app.gd` | 2 KB | Input actions (move, confirm, cards 1–3, P, H, M, F11, F3, Q, R, TAB, mouse move/reroll), fullscreen toggle, catalog load. `mute_audio` (M), `performance` (F3), `give_up` (Q), `leaderboard` (R), `switch_report` (TAB) and are registered but not handled by any script yet; `reroll_card` (right-click) is handled by `run.gd` since P4-01 (give-up exists as a pause-menu button). |
| `scripts/ui/main_menu.gd` | 2 KB | Menu shell built in code: logo, start, quit. |
| `scripts/core/run.gd` | 16 KB | Scene controller: calls `state.advance_frame()` from `_physics_process`, builds HUD (HP/shield/XP bars, boss bar, effect status), modals (cards, chest reveal/confirm, pause, probability P, codex H, card catalog, result), input routing, SFX. |
| `scripts/core/run_state.gd` | 25 KB | The simulation. Player, enemies, bullets, gems, chests, buffs, hazards as `Dictionary` entries in arrays. `advance_frame` (real-time, ≤0.25 s catch-up, ≤1/60 s steps, boss intro pause) wraps `tick` (pure deterministic step used by tests). Spawning, damage, contacts, level-up, card draw/apply, chest roll/open/confirm, finish. Signals: `cards_requested`, `finished`, `feedback`, `event`, `effect`. |
| `scripts/core/music_director.gd` | 2 KB | Music key selection only (`key_for`, `key_for_state`, `request`); no audio device. `run.gd` owns the one `Music` AudioStreamPlayer, created only outside headless. |
| `scripts/core/card_rules.gd` | 4 KB | Card availability (tier < 7, divine at Lv.8, caps), tier weights with luck, draws; tier-7 `special_choices`, `sample`, `special_stage_text`. |
| `scripts/core/progression_flow.gd` | 2 KB | XP gem merging and normal chest reveal timing. |
| `scripts/combat/card_effects.gd` | 14 KB | Effects of the 126 non-special cards (shots, burn, freeze, drones, orbit, sun/storm/meteor, nova/singularity, gravity, supply buffs, etc.), kill/collect hooks. |
| `scripts/combat/enemy_combat.gd` | 3 KB | Spawn kind roll/weights by elapsed time (normal, shooters 6/7/8, plus 22 and 9 schedules); shooter firing (`fire`, `shot`). |
| `scripts/combat/special_enemies.gd` | 29 KB | Special meteor behaviors (dash 4/5, laser 9, support 10, echo 11, explosive 12, lens 15, void mine 16, prism 17, pulse core 18, temporal 19, comet 20, hatching 21, sniper 22, orbit 23, shockwave 25, rush 26). |
| `scripts/combat/boss_flow.gd` | 12 KB | Boss spawn timeline, normal-spawn lock, phases, basic attack patterns, defeat settlement; drops a tier-7 chest and records it in `pending_special_rewards` (`claimed` flips when opened). |
| `scripts/combat/boss_special.gd` | 9 KB | Advanced boss mechanics: cores/immunity/overdrive, summons/tethers, warp, homing, ray layouts, rotating lasers, compression. |
| `scripts/combat/world.gd` | 24 KB | `_draw()` of everything in RunState (procedural shapes, boss details, flashes, chest textures). |

Static modules (`boss_flow`, `boss_special`, `card_effects`, `special_enemies`, `enemy_combat`, `card_rules`, `progression_flow`) are `extends RefCounted` with `static func`s taking the RunState `s` as the first argument. RunState `preload`s them.

## 3. Game-state data

- **Static data**: `data/source_catalog.json` (schema 1), extracted from the original — 8 rarities and colors, 7 base card weights, 27 meteors, 130 upgrades (126 normal + 4 tier-7 special), 12 badges, 6 badge tier names/colors. Loaded once by `App.source_catalog`.
- **Run state**: fields on `RunState` (player position/HP/shield, `owned` cards, `enemies`, bullets, `gems`, `gem_merges`, chests, `active_buffs`, `buff_pickups`, hazard arrays, boss state, codex discoveries, `pending_special_rewards`, score/combo/level/elapsed).
- **Coordinates**: Godot y-down. Original Arcade is y-up; conversion `(x, 720 - y)`, velocity `(vx, -vy)`, angle negated (see `docs/ARCHITECTURE.md`). Play rect `Rect2(18, 95, 1244, 601)`. Logical size 1280×720, `canvas_items` stretch, min window 960×540.
- **Physics layers** are named in `project.godot` (player, enemies, projectiles, pickups, hazards) but gameplay collision is computed in RunState, not with physics bodies.

## 4. Combat systems (data flow per frame)

`Run._physics_process` → `RunState.advance_frame` → `tick`:
player movement/aim → auto-fire (`fire_bullet`) → enemy spawn (`enemy_combat.roll_kind`, boss lock) → enemy steps (`special_enemies.step`, `boss_flow.step` → `boss_special.special`) → bullets and swept collisions (prism/satellite interception first) → contacts → card effects tick → gems/merges/buffs → level check (`cards_requested`) → death (`finished`).
`World._process`/`_draw` reads the same state; UI listens to signals.

### Special rewards (P4-01)

`RunState` keeps tier-7 cards in `special_pool`, separate from the 126-card `pool`. A boss kill (`BossFlow.defeated`) or a 1% treasure roll puts a tier-7 chest in `chests`; contact calls `open_chest(7)` → `_open_special_chest`, which sets `special_draw` and offers up to three cards. `apply_special(index)` applies a pick at once (`card_rerolls`, `wish_tokens`, `combo_guards`, or `score` × 1.5 with half-even rounding); after `SPECIAL_PICKS` (3) the draw closes and any queued level-up is drawn. `reroll_card(index)` spends a charge on a level-up or ordinary chest card. `_apply_wish` runs inside `_check_level`; combo protection lives in `hurt`. The reveal lock for special picks (0.35 + 0.22 × (n − 1) + 1.0 s) is presentation state in `run.gd`.

### Death sequence (P2-01)

`hurt` → `start_death` sets `dying`, `death_timer = DEATH_DURATION` (2.6) and `hp = 0`. `advance_frame` then counts `death_timer` down in real time and calls `tick` with the frame time × `DEATH_TIME_SCALE` (0.28, at most 0.25 s of frame time per call); `tick` checks `dying` to freeze run time, player movement, firing, regen, shield, burn and buff timers while enemies, projectiles and kills continue. When the clock reaches zero `finish()` runs once and emits `finished`. `tick` alone never ends a run: tests that drive `tick` directly call `advance_frame` or `finish()` to settle, like the Python scripts do.

## 5. UI flow

Main menu → Run (play) ⇄ level-up cards / chest (modal, simulation paused) ⇄ pause (ESC) → probability (P) / codex (H) / card catalog → death sequence (2.6 s, world at 0.28×, input locked) → result → restart or main menu. Give-up from the pause menu skips the death sequence.
Result: report (badges / statistics) → record entry (ID, name) → saved → menu. Main menu → ranking (R). Not present yet: tutorial/briefing, settings.

## 6. Persistence and event meta (P5-01)

| File | Role |
|---|---|
| `scripts/meta/badges.gd` | Pure port of `badges.py`: run metrics, tiers, formatting, red orders, and the record fields of `main.py` `save()`. |
| `scripts/meta/score_store.gd` | Local records: `load_rows`, `save` (duplicate run-id guard, corrupt-file backup, temp file read back before it replaces the real file), `admin_rename`, `admin_delete`. One object per use; no cache. |
| `scripts/meta/leaderboard_outbox.gd` | Optional shared-ranking configuration, atomic namespaced upload queue/cache, restart recovery, run-id deduplication and local/remote/pending merge. |
| `scripts/meta/shared_leaderboard_client.gd` | Non-blocking HTTP upload/refresh state machine with response validation and bounded retry/backoff. Disabled when `user://leaderboard.json` is absent. |
| `scripts/meta/report.gd` | Text and ordering for the result and ranking screens (`result_stat_groups`, `ranking_rows`, `stat_time`). |
| `scripts/meta/result_flow.gd` | State of the result screen: stats pages → 5-digit ID → name → save → menu, with the 0.25 s double-ENTER guard. |
| `scripts/ui/ranking.gd` | Ranking screen opened from the main menu (button or R): five event tabs, record detail, local/shared source control, local PIN rename/delete. |

`RunState` owns the run counters (`healed`, `damage_taken`, `shield_absorbed`, `hits_taken`, `phase_blocks`, `combo_breaks`, `xp_gained`, `kills_by_kind`, `rush_kills`, `high_cards`, boss kill times, `run_id`, start/end time). Every heal that the source counts goes through `RunState.heal`.
The record file is `App.score_store_path` (`user://scores.json` by default; tests point it at a temp folder). Rows are a JSON list in the source's format: `id`, `name`, `score`, `time`, `date`, plus level, play times, damage, kills, healed, card counts, badge metrics, `badges` and `badge_orders`.
Shared ranking is local-first: `ScoreStore.save` finishes before `ResultFlow` queues the same row. `App` owns the optional client, and the ranking screen can show merged event rows or this-PC rows. `cloudflare/` is a deployable-but-unconfigured Worker/D1 implementation; there is no committed endpoint or secret. Local PIN administration never receives the remote admin secret. Never read or write the Arcade game's save files or production leaderboard.

## 7. Tests and tooling

- `tests/*_test.gd` — headless `SceneTree` scripts printing `<SUITE> checks=N failures=M` (or `PASS (...)`).
- `tests/*_visual.gd/.tscn`, `*_snapshot.gd` — visual fixtures and JSON snapshots for differential tests.
- `tests/compare_arcade_*.py` — run original `reference/arcade/engine.py` and the Godot snapshot, compare values.
- `tests/Run-QuietTest.ps1` — the only sanctioned headless runner (windowless, silent).
- `tools/snapshot_source.py` — source snapshot/manifest (`reference/source_manifest.json`).
- `validation/` — logs and screenshots (evidence). `docs/`, `reference/`, `tools/`, `validation/` contain `.gdignore`.

## 8. Do-not-touch areas

`addons/funplay_mcp/` (third-party addon), `reference/arcade/` (original source of truth), `.funplay/` (Funplay-generated), `.godot/` (cache).

## 9. SFX update (2026-10-21; supersedes historical Run SFX description above)

`StellariaAudio` autoload (`assets/audio/sfx/director.gd`) owns a bounded 8-voice SFX pool with persistent ambience disabled, reading existing category mute/gain settings and feeding an SFX-only limiter bus into Master. Run delegates SFX setup/release; it still owns Music unchanged. The adapter observes four state signals, progression/drone edges, card reveal timestamps and button actions without changing simulation. `library.gd` explicitly preloads all edited WAVs for export dependency discovery. Generation, provenance, listening catalog and quiet test tooling live under `tools/audio_pack/`. See SFX_20261021.md for historical verification and remaining human acceptance.

2026-10-22: explicit `enemy_dash` separates enemy launches from player `dash`; it and `rush` share a two-voice group with a private audio RNG (±4% pitch). Six `ultimate_<ship>` events replace the shared ultimate event/effect sound. Four new boss phase WAVs use native forward-loop import settings, selected by the existing MusicDirector; no changes to selection code or user gain. See SFX_20261022.md. Human audio acceptance and export are pending.
