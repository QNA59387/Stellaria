# BGM integration — 2026-10-26

## Scope

- User-selected normal gameplay track plus final-boss phases 1/2/3.
- Audio-only integration; no combat, visuals, balance, save or SFX behavior changed.
- No editor play, game executable, export or audible automated run was performed.

## Imported sources

The reproducible import is `tools/audio_pack/import_user_music.py`. It prepares
all four 132 BPM / 4/4 files with the same sample count: first 48 source bars,
one full bar overlapped with the opening, 47-bar result, normalized to -2 dBFS.

- `music-gameplay.wav` — normal combat
- `music-boss2.wav` — final boss phase 1
- `music-boss2_p2.wav` — final boss phase 2
- `music-boss2_p3.wav` — final boss phase 3 and awakened continuation

All outputs: PCM16 stereo, 44.1 kHz, 85.455 seconds, 3,768,545 frames.

## Playback behavior

- Ordinary early/mid/late keys resolve to one continuous gameplay stream, so
  the sector key change no longer restarts the same authored track.
- Final-boss phase changes wait for the next 132 BPM bar boundary, then use a
  1.6-second equal-power crossfade between two `AudioStreamPlayer`s.
- WAV streams are duplicated at runtime with forward looping enabled.
- `boss2_awake` resolves to phase 3, preserving exactly three boss movements.

## Evidence and boundary

- Funplay `validate_script`: `run.gd`, `music_director.gd`, and
  `boss_codex_music_test.gd` each returned 0 diagnostics.
- `git diff --check` passed for the text files in scope.
- Static WAV audit: all four tracks sample-aligned; peaks exactly -2.00 dBFS;
  boundary sample jumps 0.00278–0.01105.
- Whole-project Funplay scan reports five errors only under a stale
  `.claude/worktrees/pensive-volhard-5b322e` tree; none point to this task.
- Human listening, phase timing in live combat, and exported-build import are
  **not verified**. They require a fresh user-authorized runtime check.

## SFX production direction

Keep the existing pooled `StellariaAudio` director. Generate only missing or
rejected cue families, then register stable event IDs in `library.gd`; do not
create an unbounded player per event. Use 3–4 variants for frequent events,
one authored cue for unique state transitions, mono 48 kHz PCM16 for world
one-shots, and stereo only for UI/non-positional ambience. Normalize frequent
cues below rare/critical warnings and preserve voice caps/cooldowns.
