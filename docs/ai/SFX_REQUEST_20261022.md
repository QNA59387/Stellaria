# SFX request 2026-10-22 (for the SFX owner, Codex/GPT)

Read first: AGENTS.md, docs/ai/CURRENT_TASK.json, docs/ai/SFX_20261021.md (your soft-r2 pass), this file.
Claim the task (SFX-20261022) in CURRENT_TASK.json before editing. Same rules as SFX-20261021: you own `assets/audio/sfx/`,
`tools/audio_pack/`, the audio construction/release part of `scripts/core/run.gd`, the volume preview in `scripts/ui/panel_view.gd`
and the audio autoload. Do not edit gameplay or visuals. Keep the user's volume settings and the existing BGM.
Your SFX-20261021 changes are still uncommitted: commit them first (Claude committed only its own hunks of run.gd / panel_view.gd).

## 1. Rush meteors: a clean "슈욱" whoosh (replaces the current "뿅")
- Event: `enemy_dash` (new 2026-10-22; the 돌진 / 연쇄 돌진 meteors launching). The player's own dash keeps `dash`.
  The 절단자's run-in is `rush` and can share the family, a little heavier.
- Character: filtered noise sweep, 0.30-0.40 s, soft attack (no click), falling or rising band-pass, light air at the end,
  nothing tonal or "cartoon". Clean, not harsh: keep it under the shot sounds in level.
- Several of these can fire close together: 3-4 variations, voice-limited (at most 2 at once), slight random pitch (+-4%).

## 2. One sound per ultimate
- Events: `ultimate_orion`, `ultimate_flare`, `ultimate_splitter`, `ultimate_titan`, `ultimate_swift`, `ultimate_piercer`
  (new 2026-10-22, fired right after the shared `ultimate`; play only the per-ship one, or layer it over a soft shared cue).
- What each one does on screen (match the feel):
  - orion 역행: the ship flies back along its last 5 s (0.6 s), a clock ring spins backwards; arrival flash + push. Reverse/rewind
    whoosh with a ticking clock texture, ending in a soft impact.
  - flare 태양 폭발: a huge blast over the whole screen that sets everything burning. Deep boom + fire roar tail.
  - splitter 번개 폭풍: 3 s of branching lightning strikes. A thunder crack to start (the strikes themselves can reuse a short zap).
  - titan 철벽 요새: 6 s invulnerable shell that charges up, then a shockwave. Heavy metallic shield-up; the shockwave already uses `blast`.
  - swift 절대영도: everything freezes for 5 s. Glassy freeze sweep, crystalline high shimmer, then silence-like hush.
  - piercer 절대 균열: a violet rift that cuts max health and bursts enemies. Dark warping pull, low hum.
- Length 0.8-1.8 s each, peak level close to the current `boss_phase` sound, not louder.

## 3. Music: four new boss phase tracks
- Files (WAV like the others): `assets/audio/music-boss1_p2.wav`, `music-boss2_p2.wav`, `music-boss2_p3.wav`, `music-boss2_awake.wav`.
- The game already selects them (scripts/core/music_director.gd, Claude); until a file exists the boss's base track plays.
  - boss1_p2: mid boss, second phase. More drive than boss1, same key family.
  - boss2_p2: final boss, second phase. Denser than boss2.
  - boss2_p3: the evolved final boss (wide field, 5-minute limit). The biggest track: heavier, faster.
  - boss2_awake: after 5 minutes the boss awakens and a closing field kills the player. Urgent, distorted, a countdown pulse.
- Loopable, about 60-120 s, mastered to the existing music level (VOLUME 0.7 x 0.35 in music_director.gd).

## Done when
- The audio tests pass (your audio/pack tests) and `tests/Run-QuietTest.ps1` on sound_death_test.gd, boss_codex_music_test.gd,
  ui_input_gate_test.gd, operational_ui_test.gd.
- Handoff in docs/ai/HANDOFF_LOG.md with the files made; human listening stays pending (do not mark VERIFIED).
