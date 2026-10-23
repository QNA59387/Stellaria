# Plan for the 2026-10-23 feedback (see USER_FEEDBACK_20261023.md)

Order: small rule fixes first (each verified by headless tests), then flow, readability, the final boss, perks, looks.
Not in this plan until discussed with the user: per-ship starting upgrades, 플레어 Ember rework, the global damage buff's size.

## Batch A — rule fixes (start now)
1. 타이탄 never offered homing (its 5 pellets converged into one hit).
2. 피어서: shots bounce off the field walls (once at first).
3. Returning shot (돌아오는 탄) perk: damage up to +60% on the way back.
4. Final boss barrier (방벽) health 300.
5. Final boss health lower: 15000 -> 12000 (the user said "too much"; the exact number to confirm).

## Batch B — level-up / perk flow
1. Perk picker pauses the game while open.
2. Several level-ups in a row: the next cards show at once (no live gap).
3. Damage numbers and explosion effects keep animating while paused (no huge number stuck during a pick).

## Batch C — readability
1. HUD panels fade when the ship or an enemy is under them.
2. Card and ship-select texts: short, key numbers coloured, no overlap.
3. Spread upgrades use the ship's own bullet look.

## Batch D — final boss
1. Phase 3 entry: zoom the view out first; a stronger entry motion and title.
2. Rotating laser: no gap; danger lines mark every sweep direction.
3. Remove the pattern that practically needs a dash.
4. Phase 3: the usable area shrinks slowly.
5. "Move to a zone" -> the boss places cover; hide behind it while it charges a terrain collapse.
6. Rock tether laser: an unbroken tether ends with the rock thrown at the player (hard to dodge).
7. Chasing orb: charge 0.5 s, explode, repeat; speed +15%.
8. New phase-3 pattern at half health: mini 절단자 (5000) dashes, splits into two tiny ones (1000), which dash and explode.

## Batch E — perks
1. 패링 perk reworked (nobody picks it).
2. One-more-life and laser perks raised to tier-2 level; the laser must never hurt the player's damage.

## Later (discuss first)
- Per-ship starting upgrades (3 choices each), 플레어 as Ember, 피어서 and others' signature traits, the global damage buff.

## Status (2026-10-23)
- A done (edeaca7), B done (335acc6), C done (13426ae), D done (5983e3a), E done (b8f3eae). Tests: feedback_1023 14/0 and the suites
  touched pass. Not seen on screen yet: the phase-3 title and zoom, the clock fan, 지형 붕괴, thrown rocks, mini cutters, HUD fade.
- Old tests left failing (from the zip's own changes, not these batches): perk_test (old perk-card flow, now the ALT picker) and
  card_effects_test 11 checks (the zip's balance numbers). They need rewriting to the new rules.

## Round 2 (2026-10-23, "everything but the starting upgrades")
- 패링: 0.3 s window blocking almost any hit, 2 s wait, failed parry gives the wait back (0.5 s gap). 최후의 반격 every 120 s.
- 플레어 as Ember (cone of piercing flame tongues that ignite, ~270 px reach). Dopamine pass: base attack 7 -> 10.5 (타이탄's pellets keep 10 -> 5).
- The 12 longest card texts shortened. perk_test and card_effects_test rewritten for the new rules; ship_sim bots take perks as draws.
- Stills (tests/feedback_capture.gd, validation/fb-*.png): Ember cone, phase-3 zoom and title, clock fan (strengthened), 지형 붕괴 shelters,
  mini cutter dash, thrown rock's aim line, HUD fading over a meteor. 18 suites 0 failures.
- Left to discuss: per-ship starting upgrades.
