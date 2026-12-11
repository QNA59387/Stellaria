# Stellaria mobile conversion plan (started 2026-12-11)

Status: planning. Nothing here is implemented yet unless the HANDOFF_LOG says so. User decisions are marked [decided];
proposals waiting for the user are marked [proposal].

## Decisions (user, 2026-12-11)

- [decided] Play currency is called **코인** (coins). About 10 minutes of play on 보통 buys one ship (price 1,000 coins).
  The first finished run guarantees enough for one ship. Premium currency: 보석 (gems); ships can also be bought with gems.
- [decided] Ship levels are per ship (max 30), but skill points are pooled across all ships and the skill tree is shared by
  every ship (Orion 30 + Flare 28 = 58 points). Branches: attack / utility / survival / defence, with special nodes
  (extra perk choice, extra ship start-upgrade, etc.). Reset costs few gems; presets: 1 free, up to 5 bought with rising gem costs.
- [decided] Chests have grades up to 신성 (일반 ~ 신성).
- [decided] Rankings are split by difficulty. Stats can be bought with money, but everything must stay reachable free of charge.
- [decided] Rift events (균열) and zone transitions are in. User examples: infected surge, meteor shower (max-health % damage to
  both the ship and meteors), meteor rush (more, more often, faster).
- [decided] Special 강화 card: tier-scaled odds (plan option A): success/keep/break by current tier
  일반 80/15/5, 희귀 70/22/8, 레어 60/28/12, 에픽 45/40/15, 전설 30/50/20, 신화 15/60/25; 5% double step up to 에픽.
- [decided] Balance baseline is 보통 = the current game. Attack bonuses that scale with max health / shield are too strong late.
- [decided] Remove the ranking admin PIN (client ranking.gd and the worker's PIN path) and every school-event element
  (student ID entry, event badges, event leaderboard wording, admin mode).
- [decided] Prepare every pre-release item: probability disclosure for paid random items, receipt validation on the server,
  ad SDK consent, store rating.
- [decided] Laser perk: the beam needs a hit window of 0.5-1 s (fast 차원 추격자 cross it untouched today).
- [decided] Work order: ship designs first (detailed proposal), then the rest.
- [decided] Codex is no longer used: Claude does everything alone. Some features may be rewritten in C++ (GDExtension) for
  optimisation: hot math kernels only (bullets/collision, meteor separation/AI, geometry builders), game rules stay in GDScript,
  each kernel checked by a differential test against the GDScript version. Sprite baking comes first (bigger win), then
  measurement on a real phone, then C++ for what is still hot.
- Toolchain (checked 2026-12-11): MSVC (VS Build Tools 2026) present; SCons, godot-cpp, Android SDK/NDK not installed; JDK 25
  present but Godot's Android export expects JDK 17. Android export templates for 4.6.3 are installed. Installs need the user's OK.

## Earlier decisions in the same plan (2026-12-11 first message)

Difficulty 쉬움/보통/어려움/불가능 (쉬움+보통 open at first); infected slower on every difficulty; tutorial shown once with a
replay button; only Orion at the start; per-ship levels with traits; achievements (some ships only from achievements);
gem shop + daily shop (6 slots, up to 50% off, one slot always 50%); random base-upgrade roll vs specific (pricier) purchase,
16 base upgrades with level caps; mobile: rewarded ads only (daily gems, double XP next run), no ad after a run, gem packs;
PC: no ads and no purchases, ad rewards free, more gems from play. 3D ship/barrier/XP gems; XP gem tiers by value.

## Queue

0. Bugs: meteor glow polygon flicker (60b81e5 stride regression), off-screen attacks, 차원 추격자 chase-stage contact,
   final-boss mini cutters as real scaled cutters, revive vs 차원 추격자 (+ animation, push, 1 s invulnerability),
   hacked meteors use their own attack on enemies, special-draw reroll (+ immediate count), infected speed.
1. Difficulty + balance (incl. health/shield scaling cap) + 강화 odds + laser afterglow.
2. Mobile base: touch controls/UI, baked sprites, save v2, tutorial once. PIN removal and school cleanup.
3. Meta: coins, unlocks, ship levels, pooled skill tree, chests, achievements, shops.
4. 3D visuals, new ships, rift events, zone transitions, 불가능 boss patterns.
5. Ads/purchases, store prep, PC build split.

## New ships [proposal 2026-12-11]

| Ship | Role | Attribute | Unlock |
|---|---|---|---|
| 루멘 | continuous beam, ramps on one target | 화염 | coins |
| 스웜 | drones, weak main gun | 소환 | coins |
| 그래비톤 | gravity wells, crowd control | 무속성 | coins |
| 미러 | ricochet discs, shield reflect + dash parry | 방벽 | coins |
| 팬텀 | short blades, dash becomes a damaging blink | 전기 | coins |
| 스펙터 | stacks hack marks, hacked meteors as tools | 해킹 | gems (special) |
| 리퍼 | returning scythe, executes low-health meteors | 흡수 | achievement |
| 오라클 | predictive shots, slows nearby enemy shots | 빙결 | achievement |

Details (weapon, trait, three start upgrades, ultimate) are in the 2026-12-11 Claude report; copy them here once approved.
