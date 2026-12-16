# Balance matrix (P7-01 … P7-03, 2026-12-13)

Claude Duet, branch `claude/master-plan-remaining`. Everything here is measured by a bot; no number in the game was changed
from these results (see "Decisions" below).

## 2026-12-15 additions (24 ships, Claude Duet)

The 24-ship measurement and the proposals are in `BALANCE_REPORT_20261215.md`; this section only lists what changed in the tools.

- The matrix flies each ship's own controls (`Autopilot.play(..., use_mechanics = true)`): 캐슬러 builds towers, 리퍼 and
  발키리 use their right click, 바이러스 / 이클립스 / 크로노스 / 스위프트 / 플라시커 theirs (a table of methods, no branch on the
  ship id). A bare `Autopilot.new()` (versus / co-op bots, ship snapshots) still flies without them.
- 크로노스 counts as a gem ship (target 1.05–1.10) with 제피르, 그래비톤 and 오버라이드.
- New options: `su=none|all|1,2,...` (start upgrade slots; slot runs write `runs/<ship>_<difficulty>_su<n>.json`),
  `mech=0` (no ship controls), `seed_base=` (first seed), `resume=1` (skip jobs whose run file exists, after an interrupted run),
  `tweak=ship:damage|hp:factor,...` (multiply one ship's damage or maximum health for the measurement only; game data unchanged).
- `tools/balance_report.py --base <dir> [--su <dir>] [--random <dir>] [--whatif <dir> ...] --out <md> --json <json>` builds the
  tables of the report (power per difficulty, normal / hard detail, start upgrade deltas, value vs random card policy, the
  tweak trials (repeat `--whatif` for more rounds; each is compared with the base runs of the same seeds), ship control use).
- `measure()` now also returns `start_upgrade`, `mech` (ship control uses) and `owned` (cards and perks at the end);
  `tests/ship_snapshot.gd` skips these three so the P3-01 fixture comparison is unchanged.
- `tools/card_effect_probe.gd` checks whether a weapon card does anything for each ship (dummy target, with and without +2
  shots, and which weapon cards each ship can draw).
- 24 ships × 5 difficulties × 8 seeds × 720 s took 1306 s wall on 4 jobs.

## How to run

```
godot --headless --audio-driver Dummy --path . --script res://tests/balance_matrix.gd -- \
    seeds=6 seconds=720 jobs=4 ships=all difficulties=all out=validation/balance/<stamp> policy=value
```

- One worker process per ship × difficulty (`OS.create_process`, at most `jobs` at once); each writes
  `<out>/runs/<ship>_<difficulty>.json`. The coordinator writes `summary.json` and `table.md`. Exit code 1 when a result is
  missing or a card draw got stuck.
- `ships=` / `difficulties=` take comma lists; `policy=` is `value` (CardValue's advice, the game's own recommendation),
  `random` or `first`.
- 14 ships × 4 difficulties × 6 seeds × 720 s took 646 s wall on 4 jobs.
- `runs/` is not committed (.gitignore); summary.json and table.md are.

## The autopilot (scripts/sim/autopilot.gd)

- `Autopilot.new_run(catalog, ship, difficulty, seed)` builds a run the way run.gd does (setup, difficulty, apply_ship, stamina)
  and seeds `MeteorAI._rng` (it was a static generator nobody seeded, so runs were not repeatable). Same seed, same run.
- `step(s)`: open draws first (level cards by policy, perks by a seeded random pick, specials damage > crit > hp > shield,
  chests take the advised card), else fly: keep away from enemies (200 px, 120 flare, 150 titan, 220 lumen; +60 for short-range
  ships at bosses, 400 for the others), step off predicted shot paths (0.8 s look-ahead), avoid hazard lists (trails, boss
  hazards/marks/fields/zones, mines, rift rocks), drift to the centre, pick up gems (260 px) and ground chests (520 px) when
  nothing is near, keep the last target while it is alive and within 1.6× the nearest, dash when a shot is within 55 px, ultimate
  when charged and 8+ enemies or a boss fight.
- `Autopilot.play(...)` returns per-run figures: alive, time, level, score, kills, mid/final boss kill and time, final reached,
  damage dealt, DPS, damage taken, healed, xp, ultimates, dashes, cards/perks/specials taken, rifts, stuck, wall time.
- Blind spots: it does not use ship-specific mechanics (lumen's beam holding, flare's ring timing, splitter's split shots aimed
  at crowds, swift's right-click parry, graviton's pull, recalls, hack targeting), never chooses where to fight, and dodges
  only by geometry. Ships whose strength is in those mechanics score low here; that says little about real play.

## Power ratio (P7-03 formula)

Per difficulty: `power = 0.35·survival/mean + 0.30·DPS/mean + 0.20·(final kill+0.1)/(mean final kill+0.1) + 0.15·score/mean`,
where the means are over the non-gem ships (gem ships: spectre, phantom, graviton). A ship's power ratio is the mean over the
four difficulties. Targets (MASTER_PLAN_V2 P7-03): gem ships 1.05–1.10, the others 0.95–1.05.

## Baseline 2026-12-13 (validation/balance/20261213-p7-baseline, 6 seeds, 720 s, policy value)

| difficulty | mean survival | final boss kill | mean DPS |
|---|---|---|---|
| 쉬움 | 262 s | 25% | 237 |
| 보통 | 267 s | 20% | 274 |
| 어려움 | 76 s | 0% | 88 |
| 불가능 | 26 s | 0% | 67 |

Power ratio: orion 1.55, piercer 1.51, phantom 1.37, swarm 1.30, titan 1.28, reaper 0.98, mirror 0.96, oracle 0.94,
spectre 0.82, graviton 0.73, lumen 0.71, flare 0.63, swift 0.60, splitter 0.54. Only mirror and reaper are inside their band.

An earlier 4-seed run (before sticky targeting) gave 보통 252 s / 11% and a different order in the middle (titan 264→482 s,
spectre 290→212 s on 보통): with 6 seeds a cell still moves by tens of seconds, so single cells are noise.

## Decisions (left to the user)

- P7-02 보통: the bot's mean is 4.4 min, inside the 4–6 min target; its final-boss kill rate 20% is below the 30% target. The
  target is for a human's first run, and the bot is weaker than a player at hard/impossible (76 s / 26 s) and blind to ship
  mechanics, so 보통 was not retuned from bot data. Proposal: compare with the user's own runs (performance reports) first.
- P7-03: the spread (0.54–1.55) mostly follows how much a ship's damage comes from "point and shoot" (orion, piercer, swarm,
  titan) versus mechanics the bot does not use (splitter, swift, flare, lumen, graviton). No ship value was changed. Candidates
  to check by play: orion and piercer strong on every difficulty; splitter, swift, flare weak even on 쉬움 (median about 3 min).
- Gem ships: phantom is above its band (1.37), spectre and graviton below (0.82, 0.73). PHANTOM-KEEP: phantom's character stays.
- Hack damage formula (3-2 #22 default, applied in P7-02): an ally's hit is multiplied by the hacked meteor's own attack ratio
  (`damage_scale`: difficulty growth, infected ×2 and so on), see `Hack.attack_ratio`. A stronger meteor hacked hits harder;
  spectre's preview DPS (ratio 1) is unchanged.
- CardValue fix: the probe copied no ship multipliers, so every card scored negative for ships with ship mods and the in-game
  recommendation never showed for them; now fixed (`CardValue.probe`).
