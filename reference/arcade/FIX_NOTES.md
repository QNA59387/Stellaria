# Phase 6 correction

Supersedes PHASE6_NOTES.md: NumPy object-copy movement is disabled by default.
2,000 iterations for 64/180/240 bullets took 15/43/60 ms scalar versus
134/323/464 ms with array copying. These are not FPS measurements.
Persistent array physics is not implemented. Spatial hashing remains active.

Fixed satellite candidate radius, modal input leakage, missing charger codex
entry and optional native-extension fallback. Legacy test expectations were
updated for the current gameplay, without reverting balance.
Windows .pyd compilation and Windows visual/audio execution remain unverified.
Use start.bat after extracting the entire archive into a new folder.

## Display and balance correction (2026-09-17)

- Letterboxing, render-target size and mouse unprojection now use the actual
  OpenGL screen framebuffer. This fixes clipping on Windows DPI-scaled laptops.
- Resize and F11 transitions rebuild both the scene target and baked nebula at
  the fitted physical resolution; cached text is invalidated at the same time.
- Prism shield radial movement is 25% slower: 26/39/65 -> 19.5/29.25/48.75.
- Treasure meteor lifetime is extended from 5-7 seconds to 7-9 seconds.

## Combat readability correction (2026-09-17)

- Void-mine visuals use the exact 80px damage boundary, a purple/red danger
  field, orange charge core, contracting ring and rotating radial spokes.
- Purification Wave collision, projectile clearing, description and layered
  visual boundary now share one 250px radius.
- Amplification no longer stacks. Affected meteors show purple double rings,
  orbiting particles and an AMP label.
- Meteor bodies use purple-tinted rock with a dark-purple outline; unique type
  colors remain on weapons, warnings, glows and special effects.
- Prism edge HP is reduced by 75% to 2/3/4.5. Angular acceleration changes
  from +5 degrees/s each second to +20 degrees/s each second.
- The tutorial dash demonstration pins the ship to screen center and clears
  residual velocity. Tutorial copy explains combo scoring and shield behavior,
  while highlight rectangles are clamped above the instruction panel.

## Shield and prism curve correction (2026-09-17)

- Base shield recharge is 0.5 per second. Five rarity-scaled Shield Charge
  Circuit cards add 0.2/0.3/0.4/0.6/0.9 recharge per second.
- Experience pickup-radius card values are reduced by exactly 25%: the base
  magnet starts at 10.5 and Vacuum Capture grants 22.5.
- Prism rotation keeps an initial +20 degrees/s² acceleration and adds a small
  cubic term, producing a progressively steeper compound-like speed curve.
