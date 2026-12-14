# 대결 · 협동 rules packet (D7, with 3-2 #49-#51) — Claude defaults, 2026-12-13

Status: **not approved**. The user asked (2026-12-13) to build 대결 and 협동. No D7 packet had been approved, so every open rule
below got a Claude default, chosen from the plan's proposals where it had one, and kept in one place in code so a change is one
line. Each line says where the value lives. The user's own earlier decisions (MOBILE_PLAN.md 2026-12-11) are marked **decided**.

## What is built and what is not

| Part | State |
|---|---|
| Local 대결 against bots (P11-02) | built: menu → mode and bot level → ship → match; parallel fields with one seed; board; result |
| Sabotage cards and progress view (P11-03) | built |
| Online rooms, friends, real-time relay (P11-04 … P11-06) | not built: needs the Cloudflare Durable Object (cost approval and deploy are the user's, 3-1 #1) and two devices to test |
| 협동 rules layer (part of P12-02) | built and tested: scripts/mp/coop_rules.gd, RunState `coop_pilots` (enemy health and spawns) |
| Multi-pilot field (P12-01 ★) | built and ★-reviewed (2026-12-14): `scripts/mp/pilot_state.gd`, shared-field `RunState` coordinator, all combat modules targeting nearest alive pilot, `tests/multi_pilot_test.gd` 47/0 |
| Local 협동 game with bots (rest of P12-02) | built and tested (2026-12-14): menu `협동 · 봇과 함께` → `CoopSetup` → ship → shared field (`CoopMatch` ally bots, wingman/revive rendering in `world.gd`, `CoopHud` board/vote/contribution report, `tests/coop_match_test.gd` 43/0) |
| Host network (P12-03/04) | not built: needs server deploy (3-1 #1) and two devices to test |

## 대결 (P11-01 … P11-03)

| Rule | Value | Where |
|---|---|---|
| Modes | **decided** 1v1, 1v1v1, 1v1v1v1, 2v2 | versus_rules.gd `MODES` |
| Who wins | **decided** the higher score | versus_match.gd `standings` |
| Scores | **decided** each player their own; a combo counts only for its player | each field is its own RunState |
| 점수 배율 special | **decided** never offered in 대결 | run_state.gd `available_special_cards` (effect `special_score`) |
| End | 10 minutes of game time, or earlier when everyone is out (plan proposal) | versus_rules.gd `DEFAULTS.time_limit` |
| Survival bonus | a finished run already adds 10 points a second at death; players still flying at the bell get the same, so being out is never worth more | versus_match.gd `_check_end` |
| 2v2 team score | the sum of both players (plan proposal) | `DEFAULTS.team_score` |
| Ties | equal scores share the rank; equal first = draw | versus_match.gd `standings` / `result` |
| Fields | parallel fields: same seed, same difficulty, each player alone in their own (plan A4) | versus_match.gd `create`, run.gd `_start_versus` |
| Ships | the bots never fly the player's ship or each other's (in step with MP-NO-DUPLICATE-SHIP) | versus_match.gd `create` |
| Start upgrade | none in 대결: every pilot starts alike (the bots have none) | run.gd `_ready` |
| Records | a 대결 is never recorded, ranked or used to unlock a difficulty | run.gd `_show_result`, `_physics_process` |
| Pause | pausing holds the bots too (their clock follows the player's game time) | versus_match.gd `advance` |
| Out early | the player watches the rest; fast-forward ×8 (on at first, a button turns it off); 메뉴로 leaves | versus_hud.gd `on_human_out` |

### Sabotage cards (P11-03)

**Decided**: a sabotage card with no tier above the three level-up cards. Default: one card per level-up, shown as a wide plate
under the three cards; taking it uses up that level-up (no card gained). It is offered at ordinary level-ups only, never at a
perk, special, chest or wish draw.

| Card | Effect on the target | Time |
|---|---|---|
| 운석 폭주 | spawn gap ×0.6 | 15 s |
| 가속 교란 | meteors' own time ×1.3 (bosses excluded) | 12 s |
| 추진기 고장 | move speed ×0.7 | 8 s |
| 사격 방해 | attack speed ×0.75 | 10 s |
| 정예 투하 | two elite meteors (haste, shield) arrive at once, if the field has room | — |

- Which card: a fixed walk through the five by level, so it differs from level to level (sabotage.gd `offer`).
- Target: in a free-for-all, the leader among the others (the leader's own card hits the next best); in 2v2 both opponents;
  never a teammate, never a player who is out (versus_match.gd `sabotage_targets`).
- Stacking: the same card again refreshes its time; at most three effects at once, a fourth replaces the one closest to ending
  (sabotage.gd `MAX_ACTIVE`).
- The player sees what hits them under the timer ("방해 받는 중: 사격 방해 4초 · 운석 폭주 9초").

### Progress view (P11-03)

Top-left board, refreshed twice a second (the rate the planned relay would send): mode and time left, team sums in 2v2, then one
row per player by score: name (ship), score, level, health %, 탈락, boss stage (중간 보스 격파 / 최종 보스 전투 / 최종 보스 격파).

### Bots (3-2 #51)

Real simulation (the P7 autopilot), not a score curve: three bots at 30 steps a second cost about 1.3 ms a step on the cloud
machine (a 90 s 2v2 hard match ran in 13.5 s), within an 8 ms budget a frame.

| Level | Card choice | Steering | Takes the sabotage card |
|---|---|---|---|
| 쉬움 | random | idle 50% of frames | 10% of level-ups |
| 보통 | random | idle 20% | 20% |
| 어려움 | by card value | always | 30% |

The bots are weaker than a good player on purpose at 쉬움/보통; 어려움 is the autopilot at full strength (BALANCE_MATRIX: about
4½ minutes on 보통 with 20% final-boss kills). Playtest needed.

### Score-linked cards (P5-02) in 대결

P5-02 (`combo_atk` 연쇄 기세, `score_rate` 점수 가속) is implemented on `claude/project-thread-3jk0w6` (2026-12-14) with the
proposed defaults from `HANDOFF_FOR_NEXT_AGENT.md` section 3.3. The removal of the 점수 배율 special applies to 대결 only,
and the two new score-linked cards remain allowed in 대결 by default (open for user D3/D7 confirmation).

## 협동 (P12-02 rules layer, 3-2 #50)

| Rule | Value | Where |
|---|---|---|
| Level, perk level | **decided** shared by the team (one field, one RunState) | P12-01 |
| Level-up cards | **decided** each pilot their own three; the game goes on when all have chosen | coop_rules.gd `new_draft` / `pick` / `draft_done` |
| Perk window | **decided** pauses only while every pilot has it open | `perk_pause` |
| Special cards | **decided** the team's, by vote; default: one vote per pilot per pick, a special draw keeps its three picks, a tie or no vote is random among the tied | `vote`, `SPECIAL_PICKS` |
| Scores | each pilot their own; a 점수 배율 special counts only for its owner (plan proposal) | `kill_score` |
| Difficulty | per extra pilot: enemy health +60%, spawns +25% (plan proposal); the kill score keeps its one-pilot value | `hp_scale`, `spawn_gap_scale`, RunState `coop_pilots` |
| Contribution | damage, kills, boss damage, revives, hits taken; ranked by damage with each pilot's share | `new_tally` / `add` / `report`, `coop_hud.gd` |
| Downed & revive | downed pilot stays on field (team wipe only if all pilots are downed); an alive teammate staying within `75 px` for `2.5 s` revives them at `50%` HP with `1.0 s` invulnerability & meteor shove (progress decays at `0.5x` if helper leaves) | `run_state.gd` `COOP_REVIVE_*` / `_step_coop_revives` |
| Ally bots | 2..4 pilots, distinct ships; reuses `VersusRules.BOT_LEVELS` (`easy`/`normal`/`hard`); bots prioritize rescuing downed allies (especially the human), dodge shots/hazards, maintain `85 px` spacing, auto-pick level-up cards, and auto-vote specials | `coop_match.gd` |
| Start upgrade & records | none in 협동 (equal footing with bots); co-op runs are not saved to solo ranking or difficulty unlocks | `run.gd` `_ready`, `_physics_process`, `_show_result` |

## What the user is asked to check

1. 10-minute limit and the 2v2 sum.
2. The five sabotage cards, their strength and time, and the leader-targeting rule.
3. Bot levels (쉬움/보통/어려움 as above).
4. No start upgrade in 대결 / 협동.
5. P5-02 score-linked cards (built 2026-12-14): curve/caps and whether allowed in 대결 or solo only.
6. Co-op difficulty +60% health / +25% spawns per extra pilot.
7. Co-op revive defaults (75 px radius, 2.5 s hold, 50% HP, 1.0 s invulnerability) and ally bot strength/feel.

## Confirmed Future Direction (User Decision 2026-12-14 — Do Not Rework Until MP Phase)

- **No gem/ad revive in Co-op or Versus**: Solo revive (10 gems or 1 free ad revive per run) is strictly disabled in both Co-op and Versus (already enforced in `RunState` / `run.gd`).
- **Co-op timed revive**: Downed pilots will automatically revive after a fixed timer (to be tuned alongside or replacing proximity rescue when Co-op is finalized).
- **Versus no time limit + escalating enemy pressure + post-win continue**:
  - Remove the 10-minute match time limit; death = defeat.
  - Amplify enemy scaling over time so matches naturally reach a decisive finish.
  - Even after the opponent dies and victory is decided, allow the surviving player to keep playing if they choose to continue.
- **Online Co-op Host Migration & Pause Policy** (recorded 2026-12-14):
  - If the host leaves mid-match in online co-op, the match must NOT end; host authority migrates to another connected player seamlessly.
  - In online co-op with human teammates, ESC / pause only freezes the shared field when EVERY alive teammate is in pause state (whereas local co-op with bots allows immediate ESC / light pause by the solo human).
- **Random Online Matchmaking (Versus & Co-op)** (recorded 2026-12-14):
  - Estimate and display live queue wait time based on active online players in queue.
  - Match players with similar meta upgrade / ship progression power (upgrade-weighted MMR) for fair Versus & Co-op matches.
- **3D Ship Skin Tier Policy** (recorded 2026-12-14 — do not build skins until 3D migration):
  - Low-tier skins: palette / hull color swaps.
  - High-tier skins: full custom death FX, bullet art, ship 3D mesh/model, and ultimate FX. Only the empty **Ship Skin Box** placeholder UI is present until 3D conversion.
