# User feedback backlog, 2026-10-23 (record only — not to be built yet)

The user asked for these to be known, not implemented, while the planned work (real GPU measurement, boss body prerender) continues.
Items marked **DISCUSS FIRST** must be designed with the user before any code.

## Direction
- Shift from "skill game" to "dopamine game": a large overall damage buff for every ship; health stays as it is for now.
- Each ship gets a sharper identity: strong, distinct, fun mechanics per ship.

## Ships
- **Per-ship starting upgrade (DISCUSS FIRST)**: at run start, choose 1 of 3 options, different per ship, that strengthen its character. This
  decides how the game is played from here, so it is designed with the user before anything is made.
- **플레어 → Brawl Stars Ember-style attack** (user's idea; asked for an opinion). Design to be agreed.
- **타이탄 + homing bug**: with homing all 5 pellets converge on one point and land as one hit. User wants homing not offered to 타이탄.
- **피어서 buff**: shots bounce off the walls (example of the per-ship trait direction).

## Readability / UI
- The health and other HUD panels hide enemies; when the ship flies under them its position cannot be seen.
- A friend new to games found the screen too busy (the user is unsure about this one).
- Card descriptions too long, some overlap each other; the same on the ship select. Plain white text reads poorly; many lines are not
  understood at a glance (shorter text, highlighted key numbers/colours).
- Spread upgrades (shots in all directions etc.) should take the look of the ship's own bullet.

## Perks
- 패링 perk: nobody takes it.
- Returning shot (돌아오는 탄): damage up to +60%.
- One-more-life perk and laser perk feel weaker than the tier-2 perks; the laser can even hurt.
- Pause automatically while the perk picker is open.

## Level-up flow
- Several level-ups at once: after one pick there is ~0.5 s of live game before the next cards; show the next cards immediately.
- Damage numbers and explosion effects should keep animating while paused (a huge damage number sometimes stays stuck during the pick).

## Final boss
- Health too high: lower it (amount to agree; the user set 15000 before).
- Phase 3 entry: the boss suddenly grows huge and covers the screen — zoom the view out first; a cooler entry motion and title text.
- Rotating laser pattern with a gap in the middle: remove the gap; mark the sweep directions with danger lines and let the player dodge.
- Remove the dash-only pattern (meaning: a pattern hard enough that it practically needs a dash).
- Phase 3: slowly shrink the area the player may use.
- "Move to a zone" pattern → instead the boss places a cover structure; standing behind it blocks the attack; the boss slowly charges and
  attacks with terrain collapse.
- Barrier (방벽) health → 300.
- Rock-to-boss tether laser: if the tether is not broken in time, the boss throws that rock at the player, hard to dodge.
- Chasing orb: instead of hurting every tick, charge 0.5 s then explode, repeat; move speed +15%.
- **New pattern** at half health in phase 3: summons a mini 절단자 (5000 health) that dashes at the player; after its dash it disappears and
  splits into two tiny 절단자 (1000 health each); they dash too and on finishing disappear, leaving an explosion where they end. The explosion
  is the same for both sizes; explosion and dash range scale with size.
