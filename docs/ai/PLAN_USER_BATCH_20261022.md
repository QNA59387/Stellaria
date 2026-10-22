# User batch 2026-10-22: plan

The user's list of 2026-10-21 (late), split into bundles that can each be built, tested and judged on their own.
Implementer: Claude Opus 5.5 unless noted. Review: fresh Opus subagent for bundles F and H.
Audio (bundle I) belongs to the parallel SFX task (Codex/GPT, SFX-20261021).

Order: A -> B -> C -> D -> E -> F -> G -> H, with I in parallel. Small, visible fixes first; the two system
changes (Orion rewind, perk gauge) last because they need decisions and balance runs.

## A. Small fixes (one bundle)
| # | Request | Where | Plan | Done when |
|---|---|---|---|---|
| A1 | Never the engine's default font (ship select "보호막 40", "기동형") | main_menu.gd ship select, any Label without a font | Give the root a theme whose default font is the project UI font, so nothing can fall back; then fix the two shown places by hand | Audit script lists no Control drawing with the engine font; stills of ship select |
| A2 | Treasure meteor must not pull shots | card_effects.gd `steer` (treasures within 150 px) | Delete the pull | Test: a shot passing a treasure keeps its line |
| A3 | 연쇄 돌진: longer, sharper points | neon_specials.gd dash meteor (kind 5) | Stretch the tip spikes about 1.6x, narrow their base | Codex and in-game stills |
| A4 | 공허 지뢰 looks awkward | neon_kinds.gd mine | Diagnosis first (see note); then a black gunmetal core with red glowing seams, black spikes with red tips, a blinking red light, no lilac | Stills next to the old look |
| A5 | Burn effect looks wrong | world.gd `_draw_status` burn | Same approach as the ice: fire drawn on the body's own shape (captured polygons), embers rising from its outline, no big circle | Stills on 4 kinds |

Note A4: the current mine mixes lilac crystal shading with red spikes and a glow, so it reads as a crystal, not a
machine. A mine needs hard dark metal and small bright warning lights.

## B. Freeze ultimate stops everything
절대영도 already stops movement, shots and boss attacks, but drawings run on `state.elapsed`, so spins, pulses,
flames and trails keep moving. Add a world clock for enemies (`enemy_time`, frozen while `ult_freeze > 0`) and
draw every enemy, enemy shot, trail and boss pattern view with it. The ship, the player's shots and the UI keep
the real clock. Done when: two stills 1 s apart during the freeze are identical except for the player's things.

## C. Ship shield breaks gradually
Today the bubble has three looks. New: cracks appear one by one as the shield drops (one crack per ~12% lost,
in a fixed order, each growing in over 0.3 s); colour moves smoothly from cyan to amber with the share left; the
rim thins and starts losing pieces below 25%. On break, the pieces fall away over 0.5 s, not at once.
Done when: a strip of stills at 100/80/60/40/20/5/0%.

## D. Light pause
The pause button (and a key, see decisions) no longer opens the ESC panel: the game stops, everything except
the UI is dimmed, and "일시정지" shows in the middle with "계속하려면 ..." under it. ESC still opens the full
panel. Done when: UI test for both paths, still of the light pause.

## E. Ship select: DPS and comparison
Show each ship's DPS (attack x fire rate x shots, from the same rules the game uses). Hovering a stat box shows a
tooltip: the value, the average of all six ships, and a green up arrow (better), red down arrow (worse) or grey
dash (within 5%). "Better" is per stat (a shorter cooldown is better). Done when: test of the averages and
arrows; stills of two hovers.

## F. Orion ultimate: rewind 5 s (Tracer's Recall)
- Rules: a ring buffer of the last 5 s, sampled 20 times a second: position, health, shield, shield lock,
  stamina, dash and parry cooldowns, skill timers. On use: play the rewind, then restore the oldest sample.
  Not restored: score, XP, kills, cards, enemies, the ultimate gauge.
- Look: about 0.6 s of the ship flying back along its recorded path in reverse, blue afterimages, a clock ring
  spinning backwards, the screen slightly desaturated; a flash on arrival.
- Arrival: 1 s invincible, nearby enemies pushed away (no damage unless decided), enemy shots near the ship removed.
- Done when: tests for the restore and for what is not restored; stills of the rewind and the arrival.

## G. Titan 철벽 요새: charge in percent
During the fortress, show the stored damage as a percentage over the ship (see decisions for what 100% is). The
look grows with it: at 25/50/75/100% more rings, brighter colour, sparks, and at 100% a crackling shell. The
shockwave at the end scales with the same number. Done when: stills at 0/30/60/100%.

## H. Perk gauge (Overwatch-style)
- Replaces the perks at levels 10/20/30. Under the 특전 window a separate gauge fills 0 -> 100; full = choose a
  perk (the same pairs as now), up to 3 times per run.
- Filling: from kills and from damage to bosses (see decisions), tuned so a typical run has perk 1 before the
  mid boss, perk 2 just after beating it, perk 3 after the final boss fight starts or ends.
- Balance: measured with the 300 s end-to-end run and a boss run; the numbers go in the test.
- Done when: rules test, balance numbers written in the handoff, still of the gauge.

## I. Rush sounds (Codex / GPT, SFX task)
The dash meteors' sound is a short "뿅"; wanted a clean "슈욱" whoosh: filtered noise sweep, 0.3-0.4 s, soft
attack, no click. Handed to the SFX owner; Claude does not edit assets/audio/ or tools/audio_pack/.

## Decisions needed from the user
1. D: which key gives the light pause (P? Space is the ultimate)? Recommended: the pause button and P; ESC keeps the panel.
2. F: does the arrival push only, or also deal damage? Recommended: push only.
3. G: what does 100% mean? Recommended: stored damage equal to the ship's maximum health.
4. H: what fills the gauge? Recommended: kills (by meteor score) plus boss damage; perk 1 at about 2 minutes.
5. A4: a reference picture for the mine, if there is one.

## Added 2026-10-22 (second message)
| # | Request | Bundle |
|---|---|---|
| J1 | Black hole feeding effect too fast and out of place: make it calm | A |
| J2 | Crusher: a drifting pebble sometimes gets the aimed outline | A |
| J3 | Final boss bullet-column pattern has a safe gap | K |
| J4 | Titan fortress burst too strong (16,000 by tanking on purpose): cap it without making the ship useless | G |
| J5 | Final boss entering phase 3 covers the whole screen | K |
| J6 | The wide field may be bigger | K |
| J7 | Boss shield plates 1,000 health | K |
| J8 | Final boss phase 3: 5 min limit, then a closing field kills the player and the boss evolves out of reach | K |
| J9 | Mid boss "go to the safe zone" pattern must explain itself to a first-time player | K |
| J10 | Meteor codex: stats only for meteors seen; stats at the current run time | E |

Decisions taken as recommended (user: "a 부터 제작"): P + pause button for the light pause, push only on the
rewind arrival, 100% fortress = max health, perk gauge from kills and boss damage.

## Status 2026-10-22
Done: A (df3d860), B+C (935c610), D (b232793, 6fa8974), E (75fe3de), F (562c38d), G (7b51bbe), H (4c1daaa), review fixes,
J1, J2, J3 (curtain spacing), J7 (plates 1,000), J9 (safe circle explains itself) (35903d9).
Open from K: J5 (phase 3 entry covers the screen), J6 (bigger wide field), J8 (5 min limit in phase 3).
Note: the user found G's cap still too loose (10,000+ late in a run) -> moved to L-ULT below.

## Batch 3 (user message 2026-10-22, third). To be sorted with the user before building.
### L-BOSS: bosses and patterns
1. Final boss: killing it once goes to phase 3; the healing-crystal last stand that still appears then must go. Phase 3's death ends the fight.
2. Pattern #23 (cutter): the cutter bigger, harder to dodge.
3. Enemy shot damage too low, no tension: raise it.
4. More patterns you must dash through; fewer pure bullet patterns; more gimmicks.
5. Mid boss rock-and-laser pattern (#8): rocks 100 health, stackable up to 20.
6. Every boss and every phase its own music track.
7. Shooters and snipers turn to face the ship during 절대영도 (must stay still).
8. A crusher satellite sometimes loses its outline (J2 again, still happens).
### L-AIM: manual fire
1. A manual mode: left click fires (hold = keep firing) at the enemy under the mouse inside an aim-assist radius; that enemy gets the outline.
2. Turning manual on unlocks the slot beside it: aim assist On/Off (default On). Off: no assist, but the outline stays on an enemy under the cursor.
3. The aim cursor disappears while picking a grade (codex filter).
### L-ULT: ultimates
1. Ultimate charge per ship by its value.
2. 피어서 (절대 균열): can cut to 100%; at 100% the enemy bursts and dies, with its own colour; a purple swirling burst and another effect.
3. A meteor that dies with max health stolen leaves an afterimage sized by the meteor, 10 s; a meteor touching it loses 30% max health over 3 s, once per meteor.
4. 절대영도: everything visibly freezes (an ice effect on all).
5. 번개 폭풍: richer bolts (branches, detail), not single plain lines.
6. A sound for every ultimate (SFX owner).
7. 태양 폭발: attack and move speed buffs while it lasts; its fire deeper red and a current-health burn worth 30% of current health in total.
8. 철벽 요새: the percentage still reaches 10,000+ late; base the % and cap on something that keeps it in check.
### L-SHIP: ships
1. Per ship: shot colour, trail and shape; big ships (타이탄) bigger shots with a bigger hitbox; 타이탄 faster shots.
2. A trait per ship (e.g. 타이탄 faster when hit, 플레어 longer burns when hitting burning enemies, 스위프트 stamina on kill).
3. A different weapon per ship (e.g. 타이탄 shotgun, 스위프트 rapid taps, 피어서 a Brawl Stars mage-like shot that starts slow and accelerates).
4. Ship select: a test zone (sketch: preview top left, test zone below it, stats on the right) with a dummy to shoot, move and try the ultimate.
5. Contact damage reduction for tanky ships, so 타이탄 can ram on purpose.
### L-ENEMY: meteors
1. Every meteor its own death burst with its character.
2. 공허 지뢰: back to the earlier crystal design, but spikes as triangular pyramids or a different colour layout (the sea-mine version is rejected).
3. Comet: the glitch at the trail's end happens when a comet dies (still there).
4. Hatchlings give no ultimate or perk charge.
5. Comet trail: plain damage about 20-30, not fire.
6. Prism: shots vanish past a set distance; first attack 1 hexagon, second 2, third on 3 (now 3 from the start); fast at first, slowing down.
### L-UI
1. The health/vital bar: move it higher or replace it with particles.
2. The marker in the first picture (a heart-like badge on the left of the HUD): hovering shows nothing; explain what it is.
3. The 가속 buff tooltip flickers a lot (may be because the game was running during the build).
4. Codex filter: a fold-out like the attribute / perk windows beside the list: grades (일반, 희귀 ...) with checkboxes, and under them attributes with checkboxes, all in their colours.
5. 신성 from level 1 at 0.1%; the other odds rebalanced to fit.
6. Sound settings: a - button is missing (only +); off must show 0% (or dim the bar) and come back to the old value when on; the on/off button glows like "on" when off; clicking the number sets it in steps of 1.
7. Sharpness pass at 1920x1080 (user 2026-10-22): the base stays 1280x720 (canvas_items already draws at the window's size);
   find small text, 1 px lines and low-resolution pictures in 1920x1080 captures and fix them (minimum font size, line widths, assets).
