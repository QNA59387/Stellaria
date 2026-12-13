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
  (Update 2026-12-12, MASTER_PLAN_V2 P0-01: installs are allowed; SCons and godot-cpp have since been installed.)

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

### Agreed ship designs (user review 2026-12-11; "추천대로" for the open questions)

Unlock: coins 루멘/스웜/미러; gem specials 스펙터/팬텀/그래비톤 (105-110% of the others' overall strength); achievements 리퍼/오라클.
Dash cells: 오리온 3, 플레어 3, 스플리터 3, 타이탄 2, 스위프트 4 (5 with 가속 항행), 피어서 3, 루멘 3, 스웜 3, 그래비톤 3, 미러 3,
팬텀 4 (5 with 연속 섬광), 스펙터 3, 리퍼 3, 오라클 3. Every ship gets its own attribute (question open: new attribute card groups
per ship, e.g. 루멘 광휘 / 그래비톤 중력 / 미러 반사 / 팬텀 섬광 / 리퍼 수확 / 오라클 시간 -- confirm before building card lines).

- **루멘** (beam, 화염): a continuous beam on the nearest enemy (range 420, ticks 0.1 s) ramping to +150% over 1.5 s on one target, ramp
  lost on retarget. Trait 과열: 1 s at full ramp ignites (3 s burn). Start upgrades: (1) 분광 3 beams 45% each, ramp x2; (2) 집속 렌즈
  ramp max +250%, half the ramp kept on retarget, +0.3% of the target's max health per second at full ramp; (3) 연쇄 점화: a kill moves
  the beam to the nearest enemy keeping the ramp, overkill carries over, a full-ramp kill bursts (r 80, 100%). Ultimate 태양 렌즈 5 s:
  thick piercing beam, ramp full, turns toward the crowd; ultimate charges 30% faster than other ships. No 레이저 perk.
- **스웜** (drones, 소환): main gun 50% of Orion; 3 drones from the start (max 7). Trait 벌집: kills make 6 s mini drones (max 4).
  (1) 자폭 편대: a drone dives every 10 s (300%), back after 1 s, the blast leaves +15% damage taken for 4 s; (2) 방어 드론 x3: no
  attack, 3 blocks each, rebuilt 6 s later; they intercept incoming shots by body (most urgent shot first, fastest drone to its
  path, one drone per shot, idle ones guard three directions, a 1-block drone takes the lesser threats; not lasers/bodies);
  (3) 여왕벌: no main gun, +2 drones, drone fire rate +10% (no damage bonus). Ultimate 군단 호출 6 s: drones x2, +50% fire rate, a
  final charge.
- **그래비톤** (gravity, 무속성, gem): slow gravity shells (50% of Orion's rate), each makes a 1.5 s singularity (r 110) pulling
  meteors, ticking every 0.25 s; no count limit (hidden safety cap 40). Trait 붕괴: +15% blast per pulled enemy. (1) 사건의 지평선
  r +40%, +1 s; (2) 중력 렌즈 +25% damage taken, shown by a 취약 mark; (3) 중력 증폭: per enemy inside +8% damage, +5% radius,
  +0.15 s (up to 10). Ultimate 블랙홀 5 s on the ship (follows it): non-boss meteors in r 450 spiral in, cannot move or attack and
  do not hurt the ship; at the end up to 500% by time pulled and a push out; bosses only slowed 40%, still attack, take damage.
- **미러** (disc, 방벽): the ship does not shoot; one disc that never disappears: the targeted enemy, then the nearest other enemy,
  bouncing off walls; attack speed = disc speed; shot-count cards are not offered; more discs only from Mirror-only cards (전설 +1,
  신화 +1, 신성 +1 and +30% disc damage). Trait 반사 장갑: shield-blocked shots return to the shooter x3; a shot touched within 0.2 s
  after a dash is parried without shield cost. (1) parry window 0.5 s, a parry refunds a dash cell; (2) 프리즘 원반: a wall bounce
  splits two small discs that vanish after one hit; (3) the disc also blocks enemy shots and is 30% larger, each block stalls it
  0.1 s, no lasers or boss beams. Ultimate 거울 결계 4 s: reflected shots home, lasers reflect too, a ghost disc mirrors the disc
  point-symmetrically about the ship. Ordinary parries and shield reflections reflect lasers as well.
- **팬텀** (blink, 전기, gem; the user's favourite): two short blades (range 300, pierce 1); the dash is a blink that hurts along its
  line (250%) with 0.4 s invulnerability; tier-1 perk 대시 무적 becomes 대시 거리 +40%. Trait 잔상: 1.5 s afterimages draw fire and
  burst. (1) 연속 섬광 +1 cell, a dash kill refunds a cell; (2) 암살: after a dash the next attack crits +100%; (3) 번개 잔상: they
  zap every 0.5 s and also appear every 1.5 s while moving. Ultimate 천 개의 섬광 3 s invulnerable, 12 auto blinks (300%, bosses 3).
- **스펙터** (hacking, 해킹, gem): data shots (80%) stack hack marks, 5 = hacked (not bosses/infected), 2 at once without cards.
  Trait 백도어: a hacked meteor's death fires its own attack once. (1) 봇넷 +2 at once, -30% duration; (2) 과부하 release blast 250%;
  (3) 루트 권한: 5 marks on a boss seal its attacks 3 s and +20% damage taken (once per 30 s per boss), and hacked meteors attack
  40% faster. Ultimate 시스템 장악 5 s: every ordinary meteor hacked, they also fight each other (unhacked first), release blasts
  +50% radius; during it the ship's hits on hacked meteors land 100% at once and the release blast still comes.
- **리퍼** (scythes, 흡수, achievement): thrown scythes stay where they land until recalled (mobile: recall button; PC: left or right
  click), up to 10 on the field (a throw that would pass 10 recalls them all, e.g. 2 thrown with 9 out recalls the 9). Each of throw,
  landing and return deals an instant 30%; damage over time 7.5% every 0.2 s for 3 s (refreshed, never longer); a landed scythe
  keeps refreshing it on enemies in it. Execution: 10% and below; execution cards cap at 60% (others 50%); bosses executed at 10%
  (cap 10%), a boss execution ends that phase like a kill (e.g. final boss phase 3), never the whole boss; an execution heals 1%.
  (1) caps 80% / bosses 20%; (2) an execution charges 1% ultimate; (3) +1% damage to a boss per 1% of its health missing, no cap.
  Ultimate 10 s: left click throws big red execution scythes (3): ordinary enemies executed; bosses take 10% max health (only one
  scythe's % per cast, recommended) plus 300% of a normal scythe's instant and DoT; a landed one fades after 1 s.
- **오라클** (predictive, 빙결, achievement): fast star shots that lead the target. Trait: enemy shots inside r 150 are 50% slower,
  normal speed again outside. (1) every 3 s all enemy shots in r 150 stop and fly back at their shooters (a dead shooter: the enemy
  nearest its death spot); boss shots only stop, returned damage 30% (recommended); (2) 3 hits on one enemy: 75% slow for 1 s, then a
  homing shot (pierces others, not the target) whose hit ends the slow; if the target died it flies to the spot and on off screen;
  (3) 선견: a crit fires the next attack at three predicted spots, piercing, 80% damage. Ultimate 예언의 별: 5 marked enemies
  (bosses too), 1500% each 1.5 s later, their attacks miss while marked.

Per-ship perks: tier 1 is shared (섬광 대쉬 / 궁극 가속; 팬텀: 대시 거리 +40% / 궁극 가속); tiers 2 and 3 differ per ship (table in
the 2026-12-11 report: tier 3 = weapon transform or a revive variant). Hacking (all ships): hacked meteors' hits = 60% of the ship's
attack per second between their shots (x 출력 탈취); damage to hacked meteors stays deferred (10% / 0.25 s, release 150%) except
during 스펙터's ultimate.

### Per-ship perks, tiers 2 and 3 [proposal 2026-12-11, accepted with "추천대로"]

| Ship | Tier 2 A | Tier 2 B | Tier 3 A | Tier 3 B |
|---|---|---|---|---|
| 오리온 | 돌아오는 탄 | 벽 반사탄 | 레이저 (0.5 s afterglow) | 최후의 반격 |
| 플레어 | 불길 지대 (1.5 s fire on the path) | 회오리 불꽃 (every 4th attack 360°) | 용의 숨결 (fire beam, range x2) | 불사조 (revive + burn all) |
| 스플리터 | 연쇄 번개탄 (one chain) | 과충전 (4+4 every 3rd) | 레일건 (piercing rail 140%) | 비상 방전 (revive + 2 s stun around) |
| 타이탄 | 파편 산탄 (2 shards behind a hit) | 돌격 장갑 (dash ram x2) | 요새 포격 (explosive shell r 120) | 불굴 (revive, full shield, 3 s 철벽) |
| 스위프트 | 빙결 반사탄 (bounce, then freeze) | 냉기 궤적 (cold trail) | 얼음 광선 (40% slow beam) | 순간 동결 (2 s ice invuln, revive) |
| 피어서 | 다중 반사 (3 wall bounces) | 흡혈 창 (0.5 hp per pierce) | 차원 창 (screen-wide lance) | 생명 착취 (revive from enemies' health) |
| 루멘 | 광선 분기 (2nd enemy 50%) | 반사 렌즈 (one wall bend, +40% range) | 초신성 (target bursts each 1 s at full ramp) | 일식 (3 s invuln, beam x2, revive 40%) |
| 스웜 | 집중 사격 (+30% on a shared target) | 재활용 (drones back at once) | 모선 (a drone every 2 s, +4) | 군단 희생 (drones sacrificed to revive) |
| 그래비톤 | 연쇄 붕괴 (singularities merge) | 중력 장갑 (shots near the ship -20%) | 쌍성 (two orbiting singularities) | 사건 역전 (black hole at once + revive) |
| 미러 | 분광 반사 (3 light shards on a wall bounce) | 가속 회전 (+speed per hit, max +40%) | 거대 원반 (size +50%, damage +60%) | 거울 부활 (blink to the disc and revive) |
| 팬텀 | 그림자 분신 (afterimage copies attacks 1 s) | 번개 발자국 (1 s shock on the dash path) | 영혼 분리 (decoy + 3 s invisible) | 유령화 (2 s ghost, then revive) |
| 스펙터 | 바이러스 확산 (3 marks to a neighbour on death) | 원격 제어 (hack +50% duration) | 좀비 네트워크 (links between hacked) | 백업 복원 (sacrifice a hacked meteor to revive) |
| 리퍼 | 회전 낫 (landed scythe +30% area) | 피의 계약 (execution heals 3%, -10% max hp) | 낫 폭풍 (15 scythes, recall instant x2) | 죽음 회피 (execute all executable, heal per kill, revive) |
| 오라클 | 예지 회피 (0.3 s slow-mo before a hit, 10 s) | 별의 인도 (+25% on enemies in the zone) | 운명 개변 (zone r 250, 70% slow) | 미래 시야 (rewind 3 s once a run) |

Revives restore 50% health (일식 40%). Rift events kept: 감염 급증, 유성우 (max-health % damage to ship and meteors), 운석 러쉬,
엘리트 침공 (affixes 보호막/가속/흡혈, no 분열), 차원 붕괴 (field -40% for 20 s), 현상금 표적, 시간 가속 (enemy move and attack +30%,
XP/score x2); 암흑 지대 and 중력 폭풍 dropped. Skill tree: full tree = 30 points x number of ships.

## Decisions 2026-12-11 (third round)

- Ship changes: 루멘 (2) max-health damage 3%/s on meteors, 0.5%/s on bosses; ultimate charges 30% faster. 스웜 (3) drone fire rate
  +30%; tier 2: 집중 사격 +50% on a shared target, 재활용 replaced by +5% attack speed per drone; tier 3 모선 replaced by two laser
  drones (infinite range, 1 s afterglow). 그래비톤: with multishot / multi-fire cards a new singularity that touches one merges into
  it -- damage adds (three merged = 300%), radius grows less than linearly; black hole damage scales with the distance between ship
  and meteor (not the time pulled) and pulled meteors take a weak DoT (a share of current health + nn% of the ship's attack).
  미러: shot-count cards add discs (no Mirror-only cards; multishot and multi-fire cards stay); (2) 프리즘 splits on an enemy hit
  (not a wall); (3) the disc blocks one enemy shot every 10 s and shows a shield outline while ready; 분광 반사 damage to be tuned.
  리퍼 (3) +1.5% per 1% of boss health missing; ultimate: left click throws one red execution scythe at a time, the ones not thrown
  within 10 s vanish; over the 10 cap (e.g. 9 out, 9 more thrown) the scythes that would do least where they landed are recalled
  as soon as they land until 10 remain. 플레어 tier 2 B (회오리 불꽃 duplicated a start upgrade) -> fire spreads to nearby enemies
  over a wide radius and spread fire spreads again. 스위프트 tier 2 A 빙결 반사탄: adds one wall bounce; the bounced shot homes on
  the enemy it was fired at (dead: the enemy nearest its death spot) as an ice shot. 피어서 tier 2 A: 2 wall bounces.
  오라클: 운명 개변 r 300, 75%; 별의 인도 +50% damage close to the ship falling to +10% at the zone's edge; 예지 회피: a shot that
  would kill the ship passes through it (60 s cooldown; shots only, not lasers or dashes); (1) triggers when the shield breaks.
- Every ship gets 2 more start upgrades (5 per ship); the skill tree unlocks up to 5.
- Answers: 루멘 ultimate +30% charge yes; attributes = the existing ones (화염, 빙결, ...); hack release blast stays as it is
  (deferred remainder x1.5); 스펙터 ultimate: hits on its hacked meteors land 100% at once AND are deferred as usual (drip and the
  x1.5 release both still happen); mirror ghost disc point-symmetric about the ship; black hole r 450; 리퍼 ultimate: every
  execution scythe deals its 10% boss damage.
- Bugs as the user meant them: meteors (snipers etc.) aimed at the ship from outside the map and never came in -- every meteor must
  enter the map before it acts; a 차원 추격자 turned mid-dash and hit a ship that was not on its path; the revive had no motion.
- Difficulty unlocks: 쉬움/보통 at first, 어려움 after the final boss on 보통, 불가능 after 1,000,000 points on 어려움.
- Score: kill score depends on the enemy's strength and infection, combos count; new cards whose stat grows with combo or score
  (single player too).
- Later (accounts and online): Google Play Games sign-in on Android, Google sign-in on PC, an account number for recovery, account
  change and deletion, account level (earned with ship XP; coins and gems per level, a base-upgrade ticket every 5 levels), Google
  Play achievements, cosmetics (themes, ship skins) for gems. Multiplayer up to 4: rooms (public list), friends, co-op (shared perk
  and game level, the perk window pauses only when everyone opens it, card picks wait for all, different cards per player, special
  cards by vote with ties random, 3 picks kept, no duplicate ships, separate scores, difficulty by player count, contribution report),
  versus 1v1 / 1v1v1 / 1v1v1v1 / 2v2 decided by score (sabotage cards above the level-up cards, opponents' progress visible, no
  score-multiplier specials), bots for co-op and versus. Order: single player and mobile first, then accounts and cloud save, then
  versus (parallel fields), then co-op (host-authoritative).

## Decisions 2026-12-11 (fourth round)

- 스위프트 rework (user, "정확히 읽고"; supersedes the third-round wall-bounce wording of 빙결 반사탄):
  - 빙결 반사탄 (tier 2 A) is a right-click parry: 0.5 s window that blocks every hit; enemy shots within 150 px when it opens and
    shots reaching the ship during it, and any laser touching the ship during it, go back as ice-coloured homing shots (a laser as an
    ice lance) at the enemy that fired them; a dead shooter's shot goes to the living enemy nearest the spot where it died. A hit
    freezes the enemy for 1 s. Numbers chosen by Claude (to tune with the user): 300% attack per shot, 600% per laser, bosses take
    half, at most 12 returns per parry, 2 s wait (0.5 s if nothing was caught). Mobile needs a parry button (touch phase).
  - Frozen enemies (절대영도 and the returned-shot freeze alike) take +100% from the ship's hits instead of +30%; the third hit breaks
    the ice. The ice looks different at 0, 1 and 2 hits (whole crystal / three cracks / split with chunks missing and splinters).
    Breaking: a one-off burst of 150% of the ship's attack, then 40% slower for 3 s ("빙결이 풀리면 그 적은 150%의 피해를 받아
    그리고 3초간 이속 40% 감소" read as a burst; the 3 s belongs to the slow). Ice that melts by itself leaves no burst or slow.
    Cold zones (빙결탄) and 냉기 궤적 only chill: 스위프트's +30% stays for those.
  - 절대영도 (5 s) still stops enemy shots and boss hazards; every enemy is frozen by the rule above and breaks out individually.
  - Other 스위프트 perks as built: 냉기 궤적 (1.5 s trail, 35% slow, 1 s on it freezes for 1 s), 얼음 광선 (beam 110%, 40% slow 1 s,
    0.5 s afterglow), 순간 동결 (fatal hit held off at 50% health, 2 s in ice, then all enemies around freeze 2 s; every 120 s).
- Perks per ship are live in code (Synergy.SHIP_PERKS / pairs_for): all 14 ships have their own tiers 2 and 3 (P3-06, 2026-12-12); 오리온's set is 오리온's alone.
- The whole UI is to be redesigned as well ("전체적인 UI도 변경해야 돼"): every screen, mobile-first; show the user mock-ups first.
- Verification never shows a window, not even briefly: rendering runs only through tests/Run-Hidden.ps1.
- Languages (2026-12-12 user: "언어 변경도 설정해서 할 수 있게 하고 현재 설정 지역에 따라 언어 적용 ... 언어를 제작하지는 말고 기능만"):
  built -- 설정 > 언어 (자동 = device/system region, or a language), locale/<code>.po files are found at start, Korean is the
  source and the fallback, `tools/extract_strings.py` writes locale/stellaria.pot (1,360 texts). No translation yet; composite
  texts need tr() + format strings during the UI redesign; non-Latin scripts need fallback fonts.
- Ships first (2026-12-12 user: "하던거 한다음에 기체 제작 먼저해줘 일단은 테스트로 다 사용 가능하게 해봐"): build the eight new
  ships next, every ship selectable for testing (unlocks come with the meta phase).

## Built 2026-12-12 (new ships as implemented; numbers are Claude's where the user set none)

- Framework: scripts/ships/ship_module.gd (hooks), scripts/ships/modules.gd; every ship is selectable for testing (two-column list;
  unlocks come with the meta phase). 스웜 `0ce4f64`, 루멘 `fd26d6b`, 미러 `d62f921`: as agreed above, numbers in scripts/ships/<id>.gd.
- The original six too (P3-01, 2026-12-13): their guns and traits still run in RunState / ShipKits, but which ship has which rule
  is the module's `const KIT := {...}` (read by id through ShipModules.kit, so CardValue's module-less probes see it too), and the
  bodies that are one ship's (플레어's ignition, 피어서's lance growth, 스플리터's 분열 count, every ultimate and its cast look) are
  module hooks (gun_hit, extra_shots, charged_pull, ultimate, draw_ult_cast). tests/ship_branch_lint_test.gd fails on any ship-id
  comparison outside scripts/ships; tests/ship_snapshot_test.gd holds the before-move numbers (fixture ship_snapshot_p3_01.json).
- 리퍼 (scripts/ships/reaper.gd): a scythe's hit is 1.8x attack (instants 30% each for throw, landing and the way back; bleed 7.5%
  every 0.2 s for 3 s, one bleed per enemy, refreshed, never longer); 1.6 throws a second before cards; lying area r 40 (회전 낫
  x1.3); shot cards add scythes to a throw (up to 10), 연속 사격 throws again at the next enemy. Recall = right click (a left click
  already moves the ship or fires in manual mode; during the ultimate a left click throws an execution scythe). Over the cap: when a
  throw has fully landed, the lying scythes with the fewest enemies in or near them (a boss counts 3, enemies heading in count
  more, the older goes first on a tie) come back until 10 (낫 폭풍 15) remain. Execution line: `exec_base` 10% + the cards, caps
  60% (처형 집행자 80%); bosses, and the boss-like 차원 추격자 and 보물 운석, 10% (20%). A boss execution sets its bar to 0 and the
  usual death path runs (final boss bar 1 -> evolution into phase 3, the last bar -> defeat). An execution heals 1% of maximum
  health (피의 계약 3%, maximum health -10% once). Ultimate 처형의 시간: 10 s, 3 red scythes one click at a time, ordinary enemies
  executed on touch, bosses 10% of maximum health once per scythe plus 300% instants and bleed; a landed one lies 1 s, fades 0.5 s.
  Start upgrades 처형 집행자 / 영혼 수확 (1% ultimate per execution) / 숨통 끊기 (+1.5% per 1% missing, bosses only). 죽음 회피
  recharges in 120 s like the other revive perks.
- Found while building 리퍼: 루멘's beam ticks and 미러's discs did not carry the on-hit cards (미사일, 연쇄, 화상, 처형, 파편 ...)
  and never counted as attacks for hacking (its duration, the 해킹 card's count); both fixed (ShipModule.shot, Hack.on_attack).
- 오라클 (scripts/ships/oracle.gd): RunState's gun at 오리온's damage, shots 1.7x as fast, each turned to meet its target (speed
  read from its last tick's move, at most 1.5 s ahead). Zone r 150: enemy shots at half speed inside. 탄막 역류: shield break ->
  shots in the zone stop 0.35 s, then return homing at 2x their damage (boss shots too). 운명의 족쇄: 3rd hit -> 75% slow (not on
  boss-like enemies) until a homing star (1 s later, 900 px/s) lands: 150% on the target, 60% on enemies it passes; a dead target's
  star flies through the spot and off the field. 선견: after a crit the next volley is three piercing 80% shots at the target's and
  the two nearest enemies' predicted spots. 예언의 별: the five enemies with the most health, 1500% after 1.5 s, their shots pass
  the ship meanwhile. Perks: 예지 회피 (a lethal shot passes, 60 s; a shield that is up takes any hit, so it never counts as
  lethal), 별의 인도 (+50% at the ship to +10% at the zone's edge, linear), 운명 개변 (r 300, 75%), 미래 시야 (once a run, back
  to where the ship was 3 s before, at 50% health).
- 팬텀 (scripts/ships/phantom.gd): blades 0.58x2 a volley (reach 300, pierce 1); blink 160 px (perk +40%), 250% on its line, 0.4 s
  untouchable, 4 cells (+1 with 연속 섬광). Afterimages (1.5 s, at most 6): new enemy shots heading at the ship turn toward the
  nearest one, shots touching one are gone, a 100% burst r 80 at the end. 번개 잔상: 40% zaps within 180 every 0.5 s, an afterimage
  every 1.5 s of walking. 천 개의 섬광: 12 blinks over 3 s through the least-struck nearest enemy (300%, a boss at most 3).
  영혼 분리: on a blink every 12 s, a soul lures every new shot for 3 s and shots pass the ship meanwhile. 유령화: 2 s ghost, then
  50%, every 120 s.
- 그래비톤 (scripts/ships/graviton.gd): own shells (rate 0.55 like ShipKits, 430 px/s, reach 560); a singularity 1.5 s, r 110,
  25% a 0.25 s tick per merged singularity, pulls ordinary meteors (not boss-like) at 130 px/s to 18 px from its middle; every new
  one that touches another merges (damage adds, r0 x sqrt(n) up to 2.5x, time restarts); hidden cap 40. Collapse 85% x stack,
  +15% per pulled enemy. 연쇄 붕괴: the shockwave sets off singularities within 2x the radius (touching ones have merged), +20% a
  step. Black hole: 5 s on the ship, r 450, held meteors (RunState skips their update and their body hits) spiral in at 1.3 rad/s
  and 80 px/s to 46 px, bleed 1% current health + 15% attack every 0.5 s, the end 500% x (1 - distance / 450, at least 0.2) and a
  shove; boss-like meteors 40% slower inside. 쌍성: two r 70 wells orbiting at 115 px.
- 스펙터 (scripts/ships/spectre.gd): data shots 0.92 (80% of 오리온's); a mark a hit, the fifth hacks (Hack.apply), 2 at once
  (hack_slots 1 on top of Hack.limit's 1; 봇넷 +2 and x0.7 length; 원격 제어 x1.5); the hack cards work without the entry card
  (hack_ship). 백도어: 3 ally shots at the nearest unhacked enemies on a hacked meteor's death (its own attack once P1-10 is
  done). Release bursts splash 50% within 90 px (x1.5 radius during the ultimate); 과부하 makes the burst 250%. 루트 권한: 5 marks
  on a boss seal it 3 s with +20% damage taken, every 30 s a boss; hacked meteors' attack clocks run 40% faster. 시스템 장악: 5 s,
  every hackable meteor hacked (hacked_left 999, released at the end), infighting when no unhacked enemy is left, hits on hacked
  meteors land in full and are held too. 좀비 네트워크: each hacked meteor linked to its nearest within 360, 40% every 0.25 s on
  the line. 백업 복원: spends a hacked meteor for a 50% revive, every 120 s.

## Balance 2026-12-13 (P7, Claude Duet; details and the full table in BALANCE_MATRIX.md)

- Measured with the new autopilot (scripts/sim/autopilot.gd) and tests/balance_matrix.gd: 14 ships × 4 difficulties × 6 seeds,
  720 s each. Mean survival / final-boss kill: 쉬움 262 s / 25%, 보통 267 s / 20%, 어려움 76 s / 0%, 불가능 26 s / 0%.
- Changed: the hack damage formula (3-2 #22 default): a hacked meteor's hits are multiplied by its own attack ratio
  (difficulty growth, infected). CardValue now includes ship multipliers (its advice was always negative for modded ships).
- Not changed: 보통 tuning and every ship value. The bot is inside the 4–6 min target on 보통 but below the 30% final-boss rate,
  it is weaker than a person on 어려움/불가능 and blind to ship mechanics, so these wait for the user's own runs. Power ratios
  0.54 (splitter) … 1.55 (orion); gem ships phantom 1.37, spectre 0.82, graviton 0.73.
