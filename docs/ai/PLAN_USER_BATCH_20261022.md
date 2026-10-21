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
