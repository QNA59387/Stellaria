# 어려움·불가능 잔여 사양 (불가능 보스 +1 페이즈, 최종 보스 시련 3종, 운석 특성 강화)

> 2026-12-12 보관 (Claude): 설계 3안(읽기 쉬움·도전·구현 용이) + 심사로 만든 최종 구현 사양. 마스터 플랜 v2의 4단계에서 구현한다. 아직 구현 전이며 저장소 파일은 이 문서 외에 바뀌지 않았다. 원문은 영어로 작성됐다.

## Summary

Final buildable spec for the four pieces not yet built:
- per-meteor trait buffs (어려움 and 불가능)
- one more boss phase on 불가능
- nastier 불가능 patterns
- the final boss's three trials: #26 차원 추격자 소환, #27 차원 단절, #28 절대 장벽

Repo: C:/Users/김은준PC/Documents/Codex/2026-09-11/new-chat/Stellaria_Godot. All paths below are relative to it. No repo file was edited.

Which design it builds on:
- Base: the challenge design (most faithful and most fun). It keeps the user-seen pink parry and the 흘려내기 lure, stages the trials as set pieces, and its probes found two real bugs.
- From the readable design: its fairness rule and its trial mechanics.
- From the build design: trait keys copied at spawn, its reuse ideas and its performance bounds.
- Challenge twists that are too much to read at once on a phone are dropped.

FIVE RULES
1. 쉬움 and 보통 play exactly as today.
   - Every change hangs off new Difficulty keys, or off t_* keys that only 어려움/불가능 spawns carry.
   - The 보통 tables stay untouched, so the existing test suites stay green: PHASES, PHASE_THRESHOLDS, PATTERNS, PHASE_PATTERNS, FIRST, CODEX_PHASES.
2. No warning ever gets shorter than on 보통. Difficulty comes from count, coverage, prediction and follow-ups. A predicted aim is always drawn where it will hit.
3. Rule and drawing change together. Every trait that changes a hit area also changes the drawing that shows it.
4. A boss can always be hurt again. The barrier times out, pauses the awakening clock, and ends on awakening or death.
5. Seals and freezes pause a boss attack. They never skip its warning.

NEW Difficulty KEYS
All four rows need them: Difficulty.value() indexes the row directly, so a missing key crashes.
- 'trait': 0 / 0 / 1 / 2. Meteor trait tier.
- 'boss_heat': 0 / 0 / 0 / 1. The 불가능 boss rules.
- 'boss_shot': 1 / 1 / 1 / 1.1. Boss shot speed.
- 'awaken': 1 / 1 / 1.25 / 1.5. Recommended; confirm with the user.

NEW FILES
- scripts/combat/meteor_traits.gd: TRAITS {kind: {key: [hard, impossible]}} and apply(s, e), plus dash_aim().
  - apply() is called once at the end of RunState.spawn_enemy, just before enemies.append.
  - It is skipped for bosses, 24, 26 and infected spawns.
  - It writes t_<key> on the meteor. Every consumer reads e.get('t_<key>', today's constant).
- scripts/combat/boss_heat.gd: power_of, HEAT_PHASE_PATTERNS, HEAT_FIRST, the scripted trial marks, pool guards, caps and codex lines.
- scripts/combat/boss_rift.gd: #26 and #27.
- scripts/combat/boss_barrier.gd: #28, the deflect and the lure.
- RunState gets preloads for these, plus:
  - move_speed() = 210 * speed_scale() * ShipKits.speed_factor(self)
  - deflect_until, dash_from, deflect_refunded
  - boss_sever, barrier_returns
- Built ship speeds in px/s:
  - 플레어 185 (the slowest)
  - 타이탄 189 (2 dash cells)
  - 스플리터 210, 미러 210
  - 스웜 221, 루멘 221
  - 오리온 231
  - 피어서 242
  - 스위프트 307
- The ship hit radius is 13 px. A dash is 150 px in 0.15 s.

CORRECTIONS TO THE THREE DESIGNS (checked in code)
- The 불가능 unlock at 1,000,000 points on 어려움 is already built (difficulty.gd IMPOSSIBLE_SCORE, unlocks_by_score).
- 'cooldown' never shortens 연속 돌진's chain: attack 0.45 equals its lead, so each re-aim starts at once.
- A 0.35 s lead, or a 0.5 lead share, never hits a ship flying straight: it crosses the lane before the charge. Only aiming at the impact point changes the dodge.
- 4 plates of 80° close 방패's ring: in_plate adds about 5° of bullet margin per side. 72° plates keep today's open angle.
- #2's embers and wall bounce never run in play. BossFlow._step_patterns returns while e.dash > 0, so during() never sees a dash.
- Caps of 0.6-0.7 x ship speed on #16 are weaker than 보통 for 플레어.
- director.gd line 48: a trailing comment swallows the 'boss' and 'boss_skill' EVENT_MAP entries.

## Trait buffs (어려움 / 불가능)

- **kind**: 0; **name**: 중형; **hard**: Built table only: health and contact damage x1.3, speed x1.15, attacks 25% more often, strong kinds 60 s earlier. It has no skill of its own to strengthen.; **impossible**: Never rolled (no_plain, built). Boss parts that use this body still appear: the mid boss's #8 link rocks. See risks.; **hook**: None. TRAITS has no row for kinds 0/1/2. EnemyCombat.roll_kind already drops them on 불가능.
- **kind**: 1; **name**: 소형; **hard**: Built table only.; **impossible**: Never rolled. Plain 소환's hatchlings were the last 소형 bodies on 불가능; they become mini 돌진 (see kind 21).; **hook**: None for the kind itself; see kind 21.
- **kind**: 2; **name**: 대형; **hard**: Built table only.; **impossible**: Never rolled (no_plain, built).; **hook**: None.
- **kind**: 4; **name**: 돌진; **hard**: Built: charge speed x1.25 and length x1.3 (dash_speed_mult / dash_time_mult). The 0.85 s lane is unchanged.; **impossible**: Built x1.35 / x1.4, plus 예측 돌진.
- When the warning starts, the lane locks onto where a ship flying straight will be when the charge arrives.
- aim = ship + ship velocity * 0.9 * min(1.3, 0.85 + distance / dash_speed(e)), clamped into play_rect().
- The lane is drawn there for the full 0.85 s.
- Turning, stopping or dashing dodges it; flying straight does not. A still ship gets the plain aim.
- 연속 돌진 and hatchlings keep the plain aim.; **hook**: TRAITS[4] = {lead: [0.0, 0.9]}.
- special_enemies.gd step(), branch `elif e.attack <= lead and inside and e.screen_time >= 0.15:`: replace `e.aim = s.player` with `e.aim = MeteorTraits.dash_aim(s, e, lead)`.
- dash_aim() returns s.player when t_lead is 0.
- world.gd's lane (NeonSpecials.charge_lane from e.pos toward e.aim, length dash_length(e)) already draws it.
- **kind**: 5; **name**: 연속 돌진; **hard**: Built x1.25 / x1.3 only. Its chained 0.45 s warnings stay. 'cooldown' never touches the chain.; **impossible**: Built x1.35 / x1.4. No lead: a lead re-aimed every 0.45 s would be unreadable.; **hook**: None.
- **kind**: 6; **name**: 단발; **hard**: A heavier, faster slug: shot radius 5 to 7 px, shot speed x1.2.; **impossible**: Radius 8 px and speed x1.3, plus the built 80% lead, plus strafing (see AI).; **hook**: TRAITS[6] = {shot_speed: [1.2, 1.3], shot_radius: [7.0, 8.0], strafe: [0, 1]}.
- enemy_combat.gd shot(), non-infected: `speed *= float(e.get('t_shot_speed', 1.0))`; for kind 6, `radius = float(e.get('t_shot_radius', 5.0))`.
- shot_speed() applies the same factor, so the lead math stays exact.
- world.gd draws by bullet.radius.
- **kind**: 7; **name**: 연사; **hard**: Shots x1.15 faster. Its fire rate already rises x1.25 through 'cooldown'.; **impossible**: Shots x1.3 faster. Every 4th trigger fires a 3-shot fan (±0.14 rad). Strafes.; **hook**: TRAITS[7] = {shot_speed: [1.15, 1.3], fan_every: [0, 4], strafe: [0, 1]}.
- shot() / shot_speed() as for kind 6.
- fire(), plain non-hacked kind 7: `e.fan_count = int(e.get('fan_count', 0)) + 1`; when fan_every > 0 and fan_count % fan_every == 0, also shot(angle - 0.14) and shot(angle + 0.14).
- The infected 연사's rapid_count is a separate key.
- **kind**: 8; **name**: 산탄; **hard**: 5 to 7 pellets with the same 0.16 rad step (cone ±0.48 rad).; **impossible**: 9 pellets (±0.64 rad), and it strafes in its 190-310 px band. A 185 px/s ship 250 px away still clears the cone sideways within the pellets' flight time.; **hook**: TRAITS[8] = {extra_pellets: [2, 4], strafe: [0, 1]}.
- fire(), plain branch: `var half := 2 + int(e.get('t_extra_pellets', 0)) / 2; for i in range(-half, half + 1): shot(s, e, angle + i * 0.16, origin)`. On 보통 this gives today's five.
- shot() still refuses shots at the 240 cap.
- **kind**: 9; **name**: 레이저; **hard**: Thicker and longer. Hit half-width 7 to 10 px (plus the 13 px hull); drawn beam 11 to 16 px. Fires for 1.1 s instead of 0.9 s. The 0.85 s aim warning is unchanged.; **impossible**: Half-width 12 (drawn 19 px), fires for 1.3 s, and while firing turns toward the ship at up to 0.25 rad/s.
- That is about 110 px/s at 450 px, slower than every ship: moving escapes it, standing still does not.
- It strafes between shots.; **hook**: TRAITS[9] = {laser_half: [10.0, 12.0], laser_time: [1.1, 1.3], track: [0.0, 0.25], strafe: [0, 1]}.
- special_enemies.gd step_laser(): `e.laser = 0.08 if infected else float(e.get('t_laser_time', LASER_DURATION))`.
- `muzzle_half_width := ... else float(e.get('t_laser_half', 7.0))`.
- Inside `if e.laser > 0:`, before the hit test, rotate e.aim about e.pos toward s.player by at most t_track * global_dt.
- neon_kinds.gd _beam(): `beam_width := body * 0.50 if infected else 11.0 * float(enemy.get('t_laser_half', 7.0)) / 7.0`. The fade divides by float(enemy.get('t_laser_time', Special.LASER_DURATION)).
- **kind**: 10; **name**: 강화; **hard**: Field 250 to 300 px. A buffed meteor gets +40% health (was +30%) and +20% speed (was +15%).; **impossible**: Field 350 px, +50% / +25%. Recasts every 2.4 s. BUFF_PERIOD (3.0 s) is not e.attack, so 'cooldown' never shortened it.; **hook**: TRAITS[10] = {buff_radius: [300.0, 350.0], buff_hp: [0.40, 0.50], buff_speed: [0.20, 0.25], buff_period: [3.0, 2.4]}.
- special_enemies.gd step_support() amplifier loop: the plain buff period, the BUFF_RADIUS test, BUFF_HP, BUFF_SPEED and the buff_cast radius read amplifier.get('t_...', CONST).
- world.gd 강화 field (`var field_r ... else Special.BUFF_RADIUS`) reads t_buff_radius.
- MeteorAI.AMP_REACH (520) already covers 350.
- **kind**: 15; **name**: 블랙홀; **hard**: Reach x1.15 (200 to 230 px) for gems and pull. Plus a pull you can feel: the ship drifts toward it at up to 45 px/s x pull ratio (strongest at the core, 0 at 1.25 x reach). Today's pull nets only about 4.9 px/s at 120 px, because player_knock decays 1600 px/s² in the same tick. Scaling it would change nothing.; **impossible**: Reach x1.3 (260 px), drift up to 70 px/s x ratio. All black holes together never drift the ship more than 0.35 x its own move speed. No drift while dashing.; **hook**: TRAITS[15] = {lens_reach: [1.15, 1.3], drift: [45.0, 70.0]}.
- step_support() lens loop: `absorb_radius := LENS_RADIUS * growth_scale * float(lens.get('t_lens_reach', 1.0))`.
- After the player_knock line: `if s.dash_time <= 0.0 and drift > 0: var d := minf(drift_left, drift * pull_ratio * dt); s.player = s.player.move_toward(lens.pos, d); drift_left -= d`.
- drift_left starts each tick at 0.35 * s.move_speed() * dt and is shared by all lenses.
- neon_kinds.gd lens rings (its three Special.LENS_RADIUS uses) multiply by t_lens_reach.
- **kind**: 16; **name**: 지뢰; **hard**: Blast 80 to 100 px. It still arms at 80 px, and the 1.0 s white fuse is unchanged. 플레어 leaves the blast in about 0.3 s from the arming spot.; **impossible**: Blast 120 px.; **hook**: TRAITS[16] = {blast: [100.0, 120.0]}.
- special_enemies.gd mine_blast_radius(): the plain return becomes float(e.get('t_blast', MINE_RADIUS)).
- The warning ring (neon_kinds _mine), hack.gd and the mine_burst effect already call mine_blast_radius.
- The arming test in step_mine_layer (`<= MINE_RADIUS`) stays 80.
- **kind**: 17; **name**: 프리즘; **hard**: The first cast already sends 2 hexagon rings, up to 4 per cast (보통: 1, 2, then 3). Reach 430 to 470 px; this only matters for the outer tiers.; **impossible**: Up to 5 rings per cast, reach 520 px. Its 10 s timer is e.attack, so 'cooldown' already shortens it. It strafes.; **hook**: TRAITS[17] = {ring_cap: [4, 5], ring_bonus: [1, 1], range: [470.0, 520.0], strafe: [0, 1]}.
- emit_prism(): `ring_count := 5 if infected else mini(int(e.get('t_ring_cap', 3)), int(e.prism_casts) + int(e.get('t_ring_bonus', 0)))`.
- The owned-edge cap becomes `60 if infected else 6 * int(e.get('t_ring_cap', 3))`.
- Stamp edge.range on each edge. step_prisms(): `max_range := float(edge.get('range', PRISM_RANGE)) * (1.3 if infected else 1.0)`.
- The global 216-edge cap and the 2-prism limit stay.
- **kind**: 18; **name**: 성운 포격; **hard**: Ring of 24 to 28 shots. Close pulse 190 to 215 px. The 0.9 s warning is unchanged.; **impossible**: 32 shots, pulse 240 px, and the ring curves as it spreads (0.35 rad/s, one direction per volley). The curve shows in the shots themselves. Standing in a gap no longer works: move with it.; **hook**: TRAITS[18] = {pulse_shots: [28, 32], pulse_radius: [215.0, 240.0], curve: [0.0, 0.35], strafe: [0, 1]}.
- New SpecialEnemies.pulse_radius(e). step_pulse_core(): the `< PULSE_RADIUS` hit and the pulse_core effect use it.
- fire_pulse_volley(), plain: `count := int(e.get('t_pulse_shots', PULSE_BULLET_COUNT))`, angle `i * TAU / float(count)` (today it divides by the constant).
- When t_curve > 0, each shot gets `curve_rate = t_curve * sign`, with sign drawn from s.rng once per volley. Effects.hostile_step already applies curve_rate.
- world.gd's pulse circle and arcs and neon_kinds' lerpf(ball, Special.PULSE_RADIUS, ...) read pulse_radius(enemy).
- **kind**: 19; **name**: 차원 이동; **hard**: Landing volley 10 to 12 shots.; **impossible**: 14 shots. Summoned copies keep 5. The 1.0 s warning and the landing circle are unchanged.; **hook**: TRAITS[19] = {volley: [12, 14]}. fire_temporal_volley(): `var count := 12 if infected else (SUMMONED_BULLET_COUNT if e.get('summoned', false) else int(e.get('t_volley', TEMPORAL_BULLET_COUNT)))`.
- **kind**: 20; **name**: 혜성; **hard**: Trail lasts 10 s instead of 8 s. Steering 0.85 to 1.0.; **impossible**: Trail 12 s, steering 1.15, and it aims a full 0.4 s ahead of the moving ship (보통: half that). TRAIL_CAP 900 still bounds the trails.; **hook**: TRAITS[20] = {trail_life: [10.0, 12.0], turn: [1.0, 1.15], comet_share: [0.5, 1.0]}.
- step(), comet branch: `comet_turn := 2.125 if infected else float(e.get('t_turn', 0.85))`.
- emit_comet_trail() and comet_death(): each point stores `life = total = float(e.get('t_trail_life', COMET_TRAIL_LIFE))`.
- Two places divide by trail.get('total', COMET_TRAIL_LIFE) instead of the constant. Otherwise a 12 s point would hit and draw 22% wider.
  - run_state.gd trail loop: `sqrt(life / SpecialEnemies.COMET_TRAIL_LIFE)`
  - neon_kinds.gd trail: `life / Special.COMET_TRAIL_LIFE`
- meteor_ai.gd comet role: COMET_SHARE becomes float(e.get('t_comet_share', COMET_SHARE)).
- **kind**: 21; **name**: 소환; **hard**: Carries 6 circling 소형 (5 today). Drops still come every 2 s (shortened by 'cooldown'), and focus regain stays 0.7 s.; **impossible**: Carries 6, and every hatchling is a mini 돌진 instead of a 소형, so no 소형 body appears (as the user asked).
- Mini 돌진: kind 4 at 0.7 size, 40% of a 돌진's health, 0.6 x contact damage.
- It is a hatchling: 3 s life, inside MINION_CAP 10.
- It uses the plain aim (no lead) and charges once along the usual 0.85 s lane.
- This covers the satellite drops and the two hatchlings it leaves on death.; **hook**: TRAITS[21] = {hatch_total: [6, 6], charger: [0, 1]}.
- special_enemies.gd: new hatch_total(e) and _make_hatchling(s, parent, at).
- _make_hatchling spawns kind 4 when t_charger is set, else kind 1: radius x0.7, max_hp = hp x0.4, damage_scale x0.6, hatchling = true, erase t_lead.
- hatch_total(e) is used in step() (the _hatcher_focus call and `< HATCH_TOTAL`) and in hatch_orbit_position().
- hatch_at() and hatch() call _make_hatchling.
- neon_kinds.gd satellites (`var total := ... HATCH_TOTAL`) and world.gd (`int(enemy.hatch_count) < Special.HATCH_TOTAL`) read hatch_total(enemy).
- The infected hatcher keeps its own children (see risks).
- **kind**: 22; **name**: 저격; **hard**: Shot x1.2 faster. The 0.805 s warning line and the 0.10 s lock are unchanged.; **impossible**: Shot x1.35 faster, plus a follow-up.
- Right after each shot it re-aims with a fresh full warning (0.805 s, same 0.10 s lock) and fires once more.
- A ship that stopped to dodge the first shot must move for the second.
- It strafes between cycles.; **hook**: TRAITS[22] = {shot_speed: [1.2, 1.35], follow: [0, 1], strafe: [0, 1]}.
- fire_sniper(), non-infected: `speed *= float(e.get('t_shot_speed', 1.0))`.
- step_sniper(), plain branch, after fire_sniper: `if int(e.get('t_follow', 0)) > 0 and not bool(e.get('followed', false)): e.followed = true; e.aim = s.player; e.warning = SNIPER_WARNING; s.event.emit('warning_sniper')`.
- Set e.followed = false where a new cycle starts.
- The infected sniper_chain path is untouched.
- **kind**: 23; **name**: 방패; **hard**: +1 plate: 4 plates 90° apart, each 72° wide (today: 3 plates of 100°).
- 4 plates of 80° would close the ring: in_plate adds about 5° of bullet margin per side, so today's 20° gaps are about 10° open, and 72° plates keep that.
- Ally shield reach 100 to 120 px.; **impossible**: 4 plates of 72° that each take 2 hits (the infected rule). Reach 140 px. Recasts every 1.6 s (2.0 today).; **hook**: TRAITS[23] = {plates: [4, 4], plate_arc: [deg_to_rad(72.0), deg_to_rad(72.0)], plate_hits: [1, 2], guard_radius: [120.0, 140.0], guard_period: [2.0, 1.6]}.
- MeteorTraits.apply resizes e.satellites to t_plates entries: 2.0 each when t_plate_hits >= 2, else 55 * threat(0.18).
- satellite_position(), non-infected: `slot * TAU / float(satellites.size())`.
- in_plate(): SHIELD_ARC becomes plate_arc(e) = float(e.get('t_plate_arc', SHIELD_ARC)).
- hit_satellite(): subtract `1.0 if infected or int(contact.enemy.get('t_plate_hits', 1)) > 1 else value`.
- step_support() orbit loop: SHIELD_RADIUS and SHIELD_PERIOD become t_guard_radius and t_guard_period, also for the shield_cast radius.
- neon_kinds.gd plate arcs (Special.SHIELD_ARC) and guard ring (Special.SHIELD_RADIUS) read the same keys.
- **kind**: 24; **name**: 보물; **hard**: None (a reward meteor).; **impossible**: None.; **hook**: None. MeteorTraits.apply skips kind 24.
- **kind**: 25; **name**: 충격파; **hard**: Ring reach 275 to 330 px. The 1.0 s warning is unchanged, and a dash still crosses a ring safely.; **impossible**: Reach 380 px, plus an echo ring 0.7 s after the first. The echo is visible for its whole 2.4 s travel. The infected meteor's 3 rings of 1800 px are untouched.; **hook**: TRAITS[25] = {wave_reach: [330.0, 380.0], echo: [0, 1]}.
- emit_shockwave(), plain: `limit := float(e.get('t_wave_reach', WAVE_RADIUS))`.
- step_shockwave(), after a plain emit: `if int(e.get('t_echo', 0)) > 0: e.wave_bursts = 1; e.wave_burst_timer = 0.7`.
- The burst call `emit_shockwave(s, e, true)` must become `emit_shockwave(s, e, bool(e.get('infected', false)))`. Today it hard-codes the 1800 px ring.
- world.gd's warning circle and arcs (Special.WAVE_RADIUS) read t_wave_reach.
- The 24-wave cap stays.
- **kind**: 26; **name**: 차원 추격자; **hard**: Built: up to 10 at once, at least 2 s apart. The 1.35 s locked lane and lethal dash are unchanged.; **impossible**: Same as 어려움. The final boss's summoned cutters are the separate #26 pattern.; **hook**: None (BossFlow.max_rushers and cutter_gap are built). MeteorTraits.apply skips kinds 13, 14, 24, 26 and infected spawns.
- **kind**: -1; **name**: AI (not a meteor id): every plain meteor on 불가능; **hard**: Unchanged. The user asked for stronger AI on 불가능 only.; **impossible**: On top of the built x1.8 decision rate and 80% shot lead:
1. The steering softmax is sharper: temperature 0.28 / sqrt(ai) = 0.21.
2. Ranged kinds circle-strafe once inside their band instead of idling. This covers 단발, 연사, 산탄, 레이저, 저격, 성운 포격 and 프리즘. The side flips every 2.5 s.
3. The per-kind aims: 돌진 at the impact point, 혜성 with full lead, and 저격's follow-up shot.
No warning is shortened.; **hook**: meteor_ai.gd steer():
- `_softmax_pick(scores, RANDOMNESS * (0.6 if infected else 1.0) / sqrt(float(s.Difficulty.value(s, 'ai'))))`. With ai = 1.0 the other difficulties are unchanged.
- In the 'ranged' branch, when int(e.get('t_strafe', 0)) > 0 and absf(dist - want) < 30.0:
  - goal = pos + out_dir.orthogonal() * side * 120.0
  - pace = 0.6
  - side = 1.0 if (int(e.id) + int(s.elapsed / 2.5)) % 2 == 0 else -1.0
- This draws nothing from an RNG, so seeded runs stay reproducible.

## Extra phase on 불가능

Scope: 불가능 only. BossFlow.begin stamps boss.heat = int(Difficulty.value(s, 'boss_heat')) right after spawn_enemy. 어려움 keeps 보통's phases; its bosses only get the built health x1.5, as the user asked.

THRESHOLDS (fractions of the current bar)
- 별의 파괴자 (20,000 health on 불가능):
  - phase 2 at 66.7%, phase 3 at 33.3% (6,667 health per phase)
  - the bar shows two diamonds (run.gd already creates two PhaseMarker nodes)
- 우주의 지배자 (60,000 + 100,000):
  - bar 1 unchanged: phase 2 at 50%
  - the evolved bar 2 is phase 3 from 100%, and the new phase 4 below 50%
  - on 불가능 the 50% mini cutter is not called; phase 4 and its opener take that beat

CODE (scripts/combat/boss_flow.gd)
PHASES, PHASE_THRESHOLDS and CODEX_PHASES stay, because the tests read them.
- New constants:
  - HEAT_PHASES := {13: 3, 14: 4}
  - HEAT_MARKS := {13: {1: [0.667, 0.333]}, 14: {1: [0.5], 2: [0.5]}}
- New accessors:
  - heat(e) = int(e.get('heat', 0)).
  - phases_of(e): HEAT_PHASES when heated, else PHASES.
  - marks_of(e): HEAT_MARKS[kind][bar] when heated; else PHASE_THRESHOLDS[kind] if kind == 13 or bar == 1, else [].
  - hud_marks(e): marks_of(e) for kind 13; [0.5] for kind 14. The bar-2 diamond means the mini cutter on 보통 and phase 4 on 불가능.
  - can_hurt(s, e): the existing boss gate (shielded / transforming / last stand / awakened) plus BossBarrier.up(e).
- step(): replace the line `if int(e.phase) in [1,3] and int(e.phase) < PHASES[...] and e.hp <= e.max_hp*PHASE_THRESHOLDS[...][0]:` with:
  - var first := 3 if int(e.kind) == 14 and int(e.get('bar', 1)) >= 2 else 1
  - var marks := marks_of(e)
  - var k := int(e.phase) - first
  - if int(e.phase) < phases_of(e) and k >= 0 and k < marks.size() and e.hp <= e.max_hp * float(marks[k]):
  - The body is unchanged: attack 0.6, speed x1.18 (x1.28 for final 1 to 2), phase_flash.
  - On 보통 every transition stays identical (the tests prove it).
- step(): while e.sealed, skip _step_patterns (see the seal fix in risks).
- _cancel_move(): also calls BossRift.cancel(s, e) and BossBarrier.cancel(s, e).
- intercept_death(): when heated, set e.mini_cutter_called = true. Always set e.awaken_at = AWAKEN_TIME * float(Difficulty.value(s, 'awaken')).
- _phase_three_clock() and time_left(): read e.awaken_at; p3_time does not advance while BossBarrier.up(e).
- status_text(): uses phases_of.
- run.gd boss bar: bar.phases = BossFlow.phases_of(boss); bar.marks and the PhaseMarker loop use BossFlow.hud_marks(boss).
- boss_bar.gd already prints 'PHASE IV' and has the phase-4 frame.
- boss_special.gd: ARENA_SQUEEZE := {3: 420.0, 4: 420.0}. Without key 4, the arena reopens at 400 px/s in phase 4.
- codex_lines(kind, impossible_open := false): when 불가능 is unlocked, appends:
  - 13: '3단계 (33% 이하 · 불가능): 3연속 돌진 · 앞 패턴 강화'
  - 14: '2단계 시작 (불가능): 절대 장벽' and '4단계 (막대 2 · 50% 이하 · 불가능): 차원 단절 · 차원 추격자 소환 · 절대 장벽'

PHASE CONTENT
- Mid boss phase 3 '임계':
  - pool = phase 2's [1, 2, 3, 5, 9, 6, 7, 8] (HEAT_PHASE_PATTERNS[13][3])
  - opener #2 as a 3-charge chain (see nastier_patterns)
  - runs at power 4: counts x1.6, radii x1.45, rest 1.02 s
  - telegraphs stay at phase 3 (0.9 s floor)
  - phase-up as usual: 0.8 s freeze, roar, flash, shell crack, speed x1.18, enemy shots cleared
  - colour turns white-hot (COLOUR_RAMP[3], from the real phase); music stays boss1_p2
- Final boss phase 2 on 불가능: opens with #28 절대 장벽, the teaching barrier on the normal-size field.
- Final boss phase 3: #26 joins the pool.
- Final boss phase 4 '차원 지배':
  - pool = phase 3's + #26 (HEAT_PHASE_PATTERNS[14][4] = [11, 16, 18, 21, 22, 4, 10, 17, 20, 13, 15, 23, 26])
  - opener #27 차원 단절
  - scripted: #28 at ≤ 30% and #27 at ≤ 10% of bar 2
  - power 5: counts stay capped at x1.6, rest 0.60 s, #22 gap 98 px, spiral turn 3.96 rad/s
  - phase-up: 0.6 s freeze, roar, the PHASE IV banner, speed x1.18
  - the arena stays at 420; music stays boss2_p3
- boss_patterns.gd also gets HEAT_FIRST := {13: {1: 1, 2: 8, 3: 2}, 14: {1: 4, 2: 28, 3: 23, 4: 27}}.

TIME LIMIT (recommended; confirm with the user)
- The evolved form awakens at AWAKEN_TIME x 'awaken': 300 / 300 / 375 / 450 s.
- Bar 2 is 75,000 on 어려움 and 100,000 on 불가능. At 300 s that needs 250 / 333 DPS (보통: 167). With the knob it is 200 / 222 DPS.
- Barrier time is paused on top of that.
- tests/awaken_budget_test.gd reports the margin before the values are locked.

## Nastier 불가능 patterns

Scope: 불가능 only (boss.heat = 1).

ENGINE: power = phase + 1 (from the challenge design, with the build design's caps)
- boss_moves.gd: new power_of(e) = int(e.phase) + int(e.get('heat', 0)).
- begin() sets e.move_n = power_of(e). These then read int(e.move_n) instead of phase_of(e):
  - action_time() and finish() (the rest)
  - every _plan_* function, and _safe_count
- phase_of(e) stays the real phase and still drives:
  - the telegraph: Patterns.telegraph(id, kind, int(e.phase))
  - colour(e) and the sound pitch
- So 불가능 never shortens a warning. Counts, sizes, speeds, follow-ups and rests run one phase ahead, while each warning is the one 보통 shows in that phase. The floors stay: 0.9 s mid boss, 0.7 s final boss.
- boss_patterns.gd count(): uses mini(phase, COUNT_PHASE_CAP = 4), so at most x1.6 the base row. 보통 tops out at x1.4 and is untouched. radius() is already capped at x1.45.
- New BossMoves.spiral_arms(n) = mini(5, 2 + (n - 1)), used by _spiral_step and by BossPatternView.telegraph case 4, so the picture matches the shots.
- BossFlow._shot(): speed *= Difficulty 'boss_shot' (1.1 on 불가능).
- Boss damage is not scaled; that was not requested.
- On 보통 power == phase, so every number below stays as today (snapshot test).

FAIRNESS CAPS (불가능; tested for every ship)
- #15 따라오는 장판: speed ≤ 0.9 x s.move_speed(). Otherwise it would be 224 / 250 / 276 px/s; 보통 P3's 224 already outruns 플레어 (185) and 타이탄 (189).
- #16 중력 우물: pull ≤ 0.9 x move_speed (otherwise 192 / 216 px/s).
  - 보통 P3's 168 leaves 플레어 17 px/s to escape, and 0.9 keeps that margin.
  - 0.6-0.7 caps would make 불가능 easier than 보통.
- #7 (mid boss) and #17 (final boss): the safe circle, and one of the two shelters, are placed within reach.
  - Reach = distance ≤ (0.8 x move_speed - drift) x the time from reveal to detonation, inside the arena and the storm.
  - 24 tries, else the nearest candidate.
  - Today #17's shelters can land outside the squeezed arena, and #7's circle can be about 870 px away.
- #22 curtain gap ≥ 96 px (the ship needs 26).

MID BOSS 별의 파괴자
Numbers read 보통 P1/P2, then 불가능 P1/P2/P3 (power 2/3/4).
- #1 조준 레이저: 3/5 lasers become 5/5/6; width 28/32 px becomes 32/36/41.
  - Twist (Elden Ring-style delayed follow-up): every line fires once more 0.6 s after the last laser. The lines stay drawn as waiting lasers, which world.gd numbers.
  - Hook: _aimed_lasers adds one echo beam per line with delay 0.10 + 0.45 x (count - 1) + 0.6; action_time(1) += 0.6.
- #2 돌진 (also the phase-3 opener): 880/950 px/s becomes 950/1021/1091.
  - Twist: a chain of 2 charges in phases 1-2 and 3 charges in phase 3.
  - Between charges the boss stops and re-aims for 0.7 s: the lane follows the ship for 0.4 s, then locks for 0.3 s and is drawn brighter. A sidestep after the lock works.
  - No wall bounce: that leg would have no lane.
  - Embers last 3.0 s each, radius 31/35/39 px.
  - Hooks:
    - fire(2) sets e.chain_left on the first charge.
    - during(2): once e.dash <= 0 and chain_left > 0, chain_left -= 1; e.warning = e.warning_total = 0.7; e.erase('move_left'). The loop then runs windup and fire again.
    - windup() keeps aiming at the ship during a chain only while warning > 0.3.
    - BossPatternView.telegraph case 2 already draws while warning > 0.
    - finish() erases the chain keys.
    - New BossMoves.dash_tick(s, e, step), called from BossFlow.step's dash block, drops embers every 0.05 s of dash. Today's dead _dash_embers logic moves there.
    - dash_tick is active when heat > 0 or EMBERS_ALL (false until the user decides).
- #3 정지·전환 링: 16/19 shots become 19/22/26; stops [0.7] or [0.6, 1.5] by power; pause 0.51/0.43/0.37 s.
  - Twist (Touhou aimed restart): at the last stop every shot turns white, and when it moves again it flies straight at where the ship is at that moment. Move after the flash.
  - Hook: _stop_ring adds 'aim_restart': true. In BossMoves.steer 'stop_turn', on the last stop set colour = white-hot; on release set velocity = direction to s.player x held speed instead of the ±30° turn.
- #5 표시 폭발: 5/6 marks become 6/7/8 (cap 8); radius 80/91/101 px; they go off 0.44/0.39/0.34 s after the telegraph.
  - No tracing: a traced 101 px mark would outrun 플레어.
- #6 AoE 연속 (P2-P3): outer reach 294 px becomes 333/371.
  - Twist: a cross 96/104 px wide follows the ring 0.77/0.68 s later.
  - Hook: _aoe_shapes(e) returns ['ring', 'cross'] for the mid boss when heated. _zone_shape already draws crosses.
- #7 안전한 원 (P2-P3): 132 px for 2.64 s becomes 116 px for 2.32 s, then 102 px for 2.04 s.
  - In phase 3 the circle drifts at 50 px/s, bouncing in today's clamp box. Placement obeys the reach rule.
  - Hook: _plan_safe candidate loop.
- #8 소환체 연결 (P2-P3): 4 then 5 rocks; bursts of 12/14 shots; cap 20.
- #9 약점 노출: 2.25 s at x1.65, 2.03 s at x1.80, 1.82 s at x1.95. A shorter, harder punish window.
- Rest: 1.32 / 1.16 / 1.02 s.

FINAL BOSS 우주의 지배자
Numbers read 보통 P1/P2/P3, then 불가능 P1/P2/P3/P4 (power 2/3/4/5).
- #4 나선: arms 3/4/5/5; turn up to 3.96 rad/s; up to 71-83% small fast shots.
  - Twist (Touhou reversal): at 1.2 s, halfway through, the spin reverses and sweeps the arms back.
  - Hook: _spiral_step's final-boss branch uses t' = 2.4 - t once t > 1.2.
- #10 예측 조준 부채꼴: 9/11/13 shots become 11/13/14/14; spread up to 1.44 rad.
  - Twist (Gungeon double tap): 0.4 s later a second fan of count - 2 shots at the newly predicted point. A faint wedge shows 0.25 s before it.
  - Hooks: fire(10) sets e.fan_again = 0.4; during(10) fires _predicted_fan once more; action_time(10) goes from 0.4 to 0.8; BossPatternView.hazards draws the wedge.
- #19 방패 사격 (P1-P2): 2/3 plate lasers become 3/5.
- #12 추적 분열구 (P1-P2): 8/10 pieces become 10/11; turn 1.56/1.82 rad/s.
- #13 시계 레이저 (P2-P4): 1.50/1.69 rad/s becomes 1.69/1.89/2.08; width 47/52/52 px. The 1.1 s warning fan is unchanged.
- #14 레이저 격자 (P2): 7 columns become 8; 6 rows, 0.39 s apart, 26 px wide.
- #15 따라오는 장판 (P2-P4): radius 104/116/116 px; speed capped.
- #11 도형 탄막 (P3-P4): 5 shapes of 130 px; spin 1.76/1.98 rad/s.
- #16 중력 우물 (P3-P4): pull capped; plate bursts every 0.16 s (count 19).
- #17 지형 붕괴 (P3-P4): numbers unchanged (2 shelters, 2.6 s charge), plus the reach rule.
- #18 모서리 쓸기 (P3-P4, lethal): 3 corners become 4. The 1.4 s warning and the 3.2 s void are unchanged.
- #20 분신 (P3-P4): 3 clones become 5; the real boss's bursts are 16/18 shots.
- #21 유성 낙하 (P3-P4): 7 stars per wave become 8; radius 93 px; waves 0.51/0.45 s apart.
  - Twist: each wave's ship-star follows the ship until its circle appears, 1.1 s before landing. Today all three waves use the ship's spot at the cast, so one step dodges them all.
  - Hooks: _plan_meteors sets trace on k == 0; BossMoves.advance moves traced zones to s.player (clamped into the arena room) while age < shown.
- #22 탄막 커튼 (P3-P4): 3 walls become 4; gap 109/98 px (floor 96); speed x1.14 / x1.22.
- #23 구역 절단 (P3-P4): 7 cuts become 8, 167 px wide.
  - Twist: the last two cuts pass through the ship's position at the moment each is shown, at least 2 s before it cuts.
  - Hooks: _plan_slashes sets trace on k >= count - 2; _advance_slashes re-centres from/to on s.player while age < start.
- Rest: 0.88 / 0.77 / 0.68 / 0.60 s.

CONSIDERED AND DROPPED
- From the challenge design: the scissors clock, the sliding curtain gap, the cracked shelter, pincer orbs, a 4th meteor wave, 40-shot double rings and the new mid-boss #29. Too much to read at once on a phone, or extra scope.
- From the readable design: tracing the mid boss's #5 marks. Unfair to 185 px/s ships.
- From the build design: #2's wall bounce. Dead code path, and an unwarned leg.

## Final boss trials (#26 차원 추격자 소환, #27 차원 단절, #28 절대 장벽)

SCHEDULE (불가능 final boss, boss.heat = 1)
- Phase 2 opener (bar 1 at 50%, normal-size field): #28 절대 장벽. This is the teaching barrier; the bar-1 fight has no clock.
- Phase 3 (evolved, wide field): opener #23 as on 보통; #26 joins the random pool.
- Phase 4 (bar 2 ≤ 50%):
  - opener #27 차원 단절, a spell-card moment
  - #26 stays in the pool
  - scripted: #28 at ≤ 30% of bar 2, and #27 again at ≤ 10%

Scheduling rules:
- Openers come from HEAT_FIRST.
- HP-mark trials come from BossHeat.forced(s, e), which BossFlow._step_patterns consults before BossPatterns.next. The chosen trial is recorded in last_pattern / pattern_before.
- A trial fires at the next pattern slot, after the running pattern and its rest.
- If one burst of damage passes several marks, only the lowest fires; the others are dropped.
- #28 never comes after the awakening, and at most twice per fight.
- #27 is skipped if no rift spot exists. As the phase-4 opener it is then replaced by #22.
- #27 and #28 never come from the random engine.
- #26 is HEAVY with a 28 s cooldown from its end. It is also blocked while any of these is live (BossHeat.pool filters; the pool is never empty):
  - a corner sweep in its warn or dash stage
  - a slash, or a curtain or wave wall
  - a #21 star that has not landed
  - a rift cutter

DATA
- BossPatterns.EXTRA_PATTERNS, kept out of PATTERNS so boss_patterns_test's 25-pattern check holds:
  - 26: ['차원 추격자 소환', HEAVY, 1.3, 100.0, 2, 10.0]
  - 27: ['차원 단절', HEAVY, 1.2, 140.0, 1, 16.0]
  - 28: ['절대 장벽', HEAVY, 1.2, 0.0, 3, 8.0]
- name_of, weight_of, telegraph, radius, count and shake read row(id). choose() uses known(id).
- Trial telegraphs and counts are fixed; they are not phase-scaled.
- choose() gets an optional trailing pool parameter, so old test calls keep working.

SHARED
- Each trial shows a cast bar under the boss bar: its name and a draining fill. The trial sets e.cast, run.gd reads it and passes it to BossBar.
- Each trial has its own body pose in BossFx._pose_of (p26 / p27 / p28) and its own sound.
- New state: s.boss_sever (at most one entry), s.barrier_returns, and the rift cutters in s.enemies.
  - Cleared by BossSpecial.clear() and BossFlow.defeated(). The defeated() filter also drops rift_cutter.
  - On a phase change, _cancel_move calls BossRift.cancel and BossBarrier.cancel.
- Lethal hazards never overlap: #26 is HEAVY and guarded, and #27 clears the field at its call-out.
- New sound events in director.gd EVENT_MAP:
  - rift_gate: infected_rift_form
  - sever_tick: warning_lethal
  - sever: explosion
  - barrier_up: shield_cast
  - deflect: parry
  - barrier_crack: crystal_break
  - barrier_break: shield_break

#26 차원 추격자 소환 (boss_rift.gd): the user-seen '2 full-size 차원 추격자'

Telegraph (1.3 s):
- The boss rears back with its eye plates spread like a crown and its eye red (p26).
- For each cutter, a red gate opens just outside the field edge where it will enter: a 240 px slit of red light with sparks, growing through the telegraph.
- Cast bar; sounds boss_roar + rift_gate; heavy-pattern edge darkening.

Action:
- The boss holds still and fires nothing (special_lock).
- Cutter A starts at once, cutter B 1.1 s later.
- Each run:
  1. GATE, 0.6 s: the entry glows.
  2. WARN, 1.35 s (RUSH_WARNING): the lane locks through the ship's position at the warn start. It is drawn by world.gd's kind-26 lane, lengthened to the far field edge for rift cutters. Sound: warning_lethal.
  3. DASH at RUSH_SPEED (4200 px/s) along the lane until the cutter is radius + 20 px past the far edge of s.field. This takes at most 0.67 s, even across the 2240 x 1260 field. Rush ribbon (push_rush_trail), rush sound, shake 14.
  4. The far gate swallows it.
- Phase 3: one run each, 2 lethal passes, action 4.2 s.
- Phase 4: two runs each, 4 passes, action 7.2 s. A second run re-enters from a new gate 0.4 s after leaving.
- finish removes any leftover cutter with a puff; it is not a kill.

Bodies:
- Made with s.spawn_enemy(gate, 26), then set:
  - rift_cutter = boss id, boss_summoned, untargetable, entered
  - max_hp = hp = 1, radius 100
  - during WARN, velocity = lane direction x RUSH_SPEED (the lane drawing reads it); the body does not move until DASH
- SpecialEnemies.step returns at once for rift_cutter, as it already does for mini_cutter.
- These skip rift cutters: BossFlow.rushers, current_rusher and rusher_count, codex discovery, and RunState._keeps_path.
- Contacts already skip kind 26. Player shots stop on the body (the untargetable branch).

Lethal hit:
- The swept segment from the old to the new position, within radius + hit_radius (113 px), calls s.hurt(75 * s.threat(0.12), true), once per pass. This is exactly the survival cutter's rule.
- A shield does not stop it. Invincibility, the parry window, 철벽 요새, 무적 charges and revives do.

Lanes:
- Entries are computed from s.field. Never route these through prepare_rush or step_rush: they assume 1280 x 720 and would start or 'exit' a cutter inside the wide field.
- Each new lane is at least 40° from every live lane, and preferably at least 40° from the ship's heading. Up to 24 rerolls, then accept.

Counterplay:
- Half a lane is 113 px. The slowest ship (185 px/s) needs 0.61 s of the 1.35 s, plus the 0.6 s gate glow.
- One perpendicular dash (150 px) always clears a lane, so even the 2-cell 타이탄 is safe.
- Short invulnerability windows cover the 0.05 s pass: 섬광 대쉬 (0.3 s), 미러's dash parry (0.2 s), 팬텀's blink (0.4 s), 스위프트's parry (0.5 s).
- Seals pause the cutters and never zero their warning. 절대영도 freezes them. Ultimates._cut cannot touch them.
- Mobile: a lane is 226 world px, which is 129 screen px at the evolved zoom. The gate glows at the screen edge first, with warning_lethal; optional 30 ms vibration at each warn start.

Hooks:
- BossMoves begin / fire / finish for 26 call BossRift.plan_cutters / release / dismiss.
- BossRift.step_cutters(s, dt) runs from BossSpecial.advance, after step_mini_cutters.
- BossPatternView.rift_gates() draws the gates.

#27 차원 단절 (boss_rift.gd): the instant kill

Call-out (telegraph 1.2 s):
- Every hostile shot and boss hazard list is emptied: hostile, boss_hazards, pending_boss_volleys, corner_sweeps, boss_shots, boss_zones, boss_fields, boss_safe, boss_clones, boss_marks, boss_slashes, boss_cover, boss_waves, boss_rings.
- Rift cutters and mini cutters vanish with a temporal_depart puff.
- The boss rises with a violet-red glow (p27).
- The name '차원 단절' slams in at the top, 64 px, reusing world.gd's evolution title block: a Touhou spell-card declaration.
- At the rift spot a vertical tear opens and widens to the full rift: cyan-white rim, a calm starfield inside.
- The screen edges begin to bleed red. BossFx.charge(s, 4.2) darkens the edges and ducks the music -6 dB.
- Cast bar; sounds boss_roar + rift_gate.

Flood (3.0 s):
- Everything outside the rift floods red: alpha 0.15 rising to 0.6, with red stripes sweeping inward.
- It reuses safe_overlay's 64-wedge geometry with a 4000 px reach, so the wide field's far corners are covered.
- Big 3 / 2 / 1 digits inside the rift.
- A dashed arrow from the ship to the rift while the ship is outside.
- The ship's outline ring is red outside the rift and cyan inside.
- sever_tick on each whole second.
- The boss holds still, fires nothing, and can be hurt.

Cut:
- White-red flash 0.4 s, a diagonal white slash across the screen, shake 16, hitstop BossFx.set_time(0.15, 0.2), sound sever.
- For HOLD 0.6 s, on every tick, if the ship's centre is farther than RIFT_RADIUS - 4 from the rift centre:
  - skip if s.ult_fortress > 0 or s.ice_stasis > 0 (so nothing is stored)
  - otherwise call s.hurt(s.max_hp + s.shield + 1.0, true)
- hurt() then applies invincibility, the parry window, 무적 charges and revives as usual.
- Too short to cover 0.6 s (the ship dies): a dash's 0.3 s, a parry's 0.5 s, 미러's 0.2 s, 팬텀's 0.4 s.
- Survives, once:
  - ultimates that make the ship invulnerable for 1 s or more (역행's arrival, 철벽 요새, 거울 결계, 천 개의 섬광)
  - 3 무적 charges
  - 순간 동결
  - revives (부활, 최후의 반격, 일식, the 미러 and 리퍼 revives)
- Survivors hear divine. The rift closes in 0.4 s (teleport). The boss staggers for 1.2 s: crack pose, attack = 1.2 + rest.

Placement (BossRift.rift_spot; draws only from s.rng):
- RIFT_RADIUS 140 world px (80 screen px at the evolved zoom).
- 24 angles around the ship, at 280 to min(460, 0.8 x move_speed x 3.0) px. That is 444 px for 플레어 and 460 for the others.
- A spot is accepted only if all of these hold:
  - inside player_bounds() shrunk by RIFT_RADIUS + 20
  - inside the arena while it is below 700: |p - CENTER| ≤ boss_arena_radius x field_k - RIFT_RADIUS - 30
  - inside the storm as it will be at the cut: storm radius - RIFT_RADIUS - 60
  - at least boss radius + 160 from the boss
  - the straight path from the ship stays boss radius + 40 clear of the boss
  - outside s.touch_zones (empty on PC)
- Take the accepted spot nearest 380 px. If none, retry at 180-280 px. If still none, skip.
- Only one rift ever exists at a time.

Fairness:
- Worst case: 460 - 140 = 320 px. For 플레어, 304 px at 185 px/s = 1.64 s.
- Add 0.5 s of reaction: 2.1 s of the 4.2 s from the first cue.

Hooks:
- begin(27) calls BossRift.plan_sever, or swaps to #22.
- BossRift.sever_step(s, dt) runs from BossFlow.advance_attacks, so 절대영도 and a frozen boss pause it; seals pause it too.
- s.boss_sever = {owner, pos, radius, t, stage: 'tear' | 'flood' | 'hold' | 'close'}.
- BossPatternView.sever_overlay(c, s) is drawn first in world._draw_boss_presentation.
- A boss death or a phase change removes the rift without a cut.

#28 절대 장벽 (boss_barrier.gd)
References: Cuphead's pink parry, Sekiro's posture break, Gungeon's blank, Furi's shields.

Telegraph (1.2 s):
- The eight eye plates fold in (p28).
- A hexagonal shell forms round the body, dashed while forming and solid once up. Radius 1.45 x boss radius: 94 px on bar 1, 151 px on bar 2.
- Cast bar '절대 장벽'; sounds barrier_up + boss_roar; edge darkening.

Up for BARRIER_TIME 14.0 s (boss time: a seal, 절대영도 or the phase freeze pauses it):
- The boss holds still and takes no damage:
  - CardEffects.damage's boss gate adds BossBarrier.up(e) and shows a grey 'block' at most every 0.25 s (burns included)
  - Ultimates._cut skips the boss before counting a cast
  - Freeze.freeze ignores it; otherwise returned ice would freeze it and stall the salvos
  - reaper.gd _open() returns false
- p3_time does not advance.

Fire:
- First salvo 0.6 s after the shell is up, then every 1.5 s: 9 salvos.
- Each salvo:
  1. One orb from the shell toward the ship, if fewer than 2 orbs are alive. It is made first; at the 240-shot cap, the oldest non-orb hostile shot is evicted, so an orb always spawns.
  2. A ring of 16 shots in the boss's phase colour at boss shot speed, minus the 3 nearest the ship's direction. That leaves a 90° lane for the orb.

Orb:
- A hostile shot {deflect: true, radius 11, speed 180 px/s fixed, homing_timer 3.0, damage = BossMoves.damage(s, e, 1.0), colour ORB_PINK (1.0, 0.35, 0.85)}.
- homing_timer uses hostile_step's built-in 1.4 rad/s turn.
- Look:
  - a filled hot-pink sphere, drawn at radius 16 (24 on the wide field, at least 13 screen px)
  - white core, pink halo, a slowly turning 6-dash ring
  - not a hollow neon ring (ordinary shots) and not a four-point star (the infected 시공 도약 rift shot)
- While any orb is within 220 px, a pink dashed ring of DEFLECT_REACH radius shows round the ship. It brightens as the orb nears and flashes white while an orb is inside it ('press now').

튕겨내기 (every ship):
- RunState.try_dash, before ship_module.on_dash:
  - sets s.deflect_until = elapsed + 0.2 and s.dash_from = player
  - returns every orb within DEFLECT_REACH (56 px) at once
- During the window, Effects.hostile_step returns an orb whose step passes within 56 px of the ship, or of the dash line from dash_from to the player (this covers blinks). This check runs before Parry.catch, ship_module.catch_shot and the hull test.
- Effective timing at 180 px/s: from about 0.35 s before contact until contact, in any dash direction.

스위프트's 빙결 반사탄:
- Parry.send_back hands deflect orbs to BossBarrier.returned(s, shot, 'parry'), before the MAX_RETURNS check.
- So the 150 px press reach and the 0.5 s catch both count, with no dash cell needed.
- Contract: every other return mechanic (미러's dash parry and shield reflect, 오라클's return pulse) calls BossBarrier.returned too.

흘려내기 (no stamina):
- An orb that has been at least 40 px outside the shell and is at least 0.6 s old cracks the shell when it touches it.
- Put the shell between you and a homing orb. BossBarrier.step checks the orbs each tick.

Return:
- A returned orb becomes a pink-white comet in s.barrier_returns, homing on the boss at 1,100 px/s. Nothing intercepts it.
- Reaching the shell is one crack: a crack decal per crack, a pip on the boss bar, barrier_crack, shake 6.
- If the shell is gone when it arrives, it fizzles.
- A dash or parry deflect also gives:
  - BossFx.set_time(0.12, 0.25), but none within 0.4 s of the last
  - flash 0.06 and a parry_flash at the contact point
  - the deflect sound
  - Input.vibrate_handheld(35) on Android
  - the dash cell back (+20 stamina, once per dash)
  - invincible ≥ 0.3 s

Break (3 cracks):
- The shell bursts into 8 satellite_break shards. BossFx.set_time(0.4, 0.25), flash 0.3, shake 14, sounds barrier_break + boss_roar.
- The boss's hostile shots are cleared; orbs and bolts are removed.
- Groggy for 5 s:
  - e.weak = 5.0 and e.weak_mult = 1.5, so the existing weak point takes x1.5 damage with its bracket visuals
  - special_lock 5.0, attack 5.5, pose p9
- Then the pattern finishes.

Timeout (14 s):
- The shell fades quietly (shield_break). Orbs are removed and bolts in flight fizzle. No groggy; the fight goes on.
- It can never be a dead end: the clock is paused, the barrier ends on awakening or death, there are at most 2 per fight, and the timeout always comes.

These must leave orbs alone:
- the gravity-well loop in Effects.hostile_step
- skills() nova and singularity (filter s.hostile instead of clearing it)
- 스웜's _step_guards
- 그래비톤's pulls (planned)

Hooks:
- BossMoves begin / fire / during / finish for 28 call BossBarrier.plan / raise / step / finish. step runs from during(28); setting e.move_left = 0 ends the pattern.
- BossBarrier.advance_returns runs from BossFlow.advance_attacks.
- RunState: const BossBarrier preload; vars deflect_until, dash_from, deflect_refunded.
- world.gd hostile loop: an orb branch before NeonBullet.draw.
- BossPatternView.barrier_shell() inside hazards(), plus the ship's reach ring.
- BossBar.barrier = cracks, or -1 when there is no barrier, for the pips.

COUNTERPLAY BY SHIP (dash cells; speed in px/s)
- 오리온 (3; 231, 266 in 집중):
  - Cutters by sidestep or dash; the rift by flying.
  - 역행's 1 s arrival invulnerability covers the hold only if timed; the 5 s rewind may drop the ship outside.
  - Barrier by dash or lure. Its seals pause a trial but never cancel it.
- 플레어 (3; 185, the slowest): the rift reach is sized to it (444 px). A lane needs 0.61 s of 1.35 s. The flame never touches orbs.
- 스플리터 (3; 210): 번개 폭풍's +30% speed helps reach the rift. Dash or lure.
- 타이탄 (2; 189):
  - 철벽 요새 blocks a cutter pass and survives the cut, storing nothing.
  - The refund keeps both cells; the lure needs none.
  - The fortress blocks orb hits but returns nothing.
- 스위프트 (4, or 5 with 가속 항행; 307):
  - Its parry blocks a cutter pass, but not the 0.6 s cut. 순간 동결 survives the cut.
  - 절대영도 freezes lanes, the flood and the barrier, buying time.
  - Dashing next to a frozen orb returns it. The right-click parry returns orbs from 150 px with no cell.
- 피어서 (3; 242): 절대 균열 does nothing to a shell and counts no cast. Save it for the 5 s groggy.
- 루멘 (3; 221): 일식 survives the cut. The beam ignores orbs. Dash.
- 스웜 (3; 221): 방어 드론 never take orbs. Dash.
- 미러 (3; 210):
  - Its dash parry (0.2 s, 0.5 s with upgrade 1) returns orbs and blocks a cutter pass.
  - Its shield reflect returns orbs. 거울 결계 survives the cut.
- 리퍼 (3): its boss execution is blocked while the boss is shelled; scythes ignore orbs; its revive survives the cut.
- 그래비톤 (3, planned): singularities and its 블랙홀 never pull orbs, rift cutters or a shelled boss.
- 팬텀 (4, or 5 with 연속 섬광, planned):
  - The blink's 0.4 s passes a cutter but not the cut; 천 개의 섬광 survives it.
  - The blink line catches orbs.
- 스펙터 (3, planned): 루트 권한's seal pauses a trial, never breaks it.
- 오라클 (3, planned): its slow field widens the window, and its returns route through BossBarrier.returned. 예지 회피 does not apply to the cut or to cutters.

MOBILE (landscape touch)
- No new button: deflecting is the dash button. 스위프트 also uses its planned parry button.
- The dash button's rim glows pink when an orb is within 220 px and flashes when an orb is inside the reach.
- While a barrier holds, a touch dash snaps toward the nearest orb within ±60° of the stick, or toward the nearest orb when there is no stick input.
- A one-time hint '대쉬로 튕겨내기' shows over the first orb until the first success, saved in settings. It teaches a new mechanic once, so it is not filler.
- The rift has its arrow and digits and avoids the touch zones. Cutter gates glow at the screen edge.
- The numbers are the same as on PC: rankings are split by difficulty, not platform.

## Risks

- Awakening budget (decide with the user). On 불가능 the evolved bar is 100,000 health (어려움: 75,000) against AWAKEN_TIME 300 s. That needs 333 DPS (250), against 보통's 167. The spec adds Difficulty 'awaken' 1 / 1 / 1.25 / 1.5 (375 / 450 s, so 200 / 222 DPS) and pauses the clock during barriers; tests/awaken_budget_test.gd reports the margin. Without it, the 불가능 final boss can become one that can never be finished.
- Orb colour (check in the visual pass). The spec keeps the user-seen pink and makes it unmistakable by shape: a filled sphere 2.2x the size, a white core and a turning dash ring. Context helps too: no meteors fight beside a boss, and the boss's own fire is red-vermilion in P2 and white-hot in P4, the only phases with a barrier. The readable design argued for gold and the build design for green, because every meteor shot is a pink neon ring (NeonBullet.PINK), the infected 시공 도약 shot is a violet four-point star, and green means 안전 지대. One constant (ORB_PINK) switches it if the captures show confusion.
- Pre-existing bug, fixed here; whether 보통 gets the fix is the user's call. #2 돌진's embers and wall bounce never run in play. BossFlow._step_patterns returns while e.dash > 0, so BossMoves.during and _dash_embers never see a dash; the challenge design's probe found boss_fields stays 0. The spec moves them into BossMoves.dash_tick, called from BossFlow.step's dash block. It is on for 불가능 only (EMBERS_ALL = false) until the user decides whether 보통 should get its embers back.
- Pre-existing fairness bug, fixed on every difficulty (confirm). While a seal is active (역행's 2 s, or 집중 교란's 0.5 s through ShipKits._interrupt_attacks), the enemy loop zeroes the boss's warning every tick while its move stays set, so the pattern fires on the next tick with no telegraph. A sealed mini cutter dashes at once the same way. Fix: a seal pauses a boss's pattern loop (e.sealed; BossFlow.step skips _step_patterns) and pauses boss-summoned cutters, never zeroing their warning. _interrupt_attacks cancels an ordinary pattern with BossFlow._cancel_move instead. Trials 26-28 are paused, never cancelled.
- Hard-coded screen geometry the trials must not reuse:
- SpecialEnemies.prepare_rush / step_rush: 1280x720 entries and exits.
- BossMoves._advance_safe: clamps every safe circle to 160..1120 x 170..640 on every tick.
- safe_overlay: a 2000 px reach, and a multi-circle grid that is screen-only and costs 3,200 draw_rect calls.
- world.gd: the 1800 px kind-26 lane.
#26 and #27 have their own field-aware code, and only one rift exists at a time.
- Instant-kill rules (confirm). The 0.6 s hold means dash, parry and blink invulnerability do not save a ship outside the rift. Ultimates, 3 무적 charges, 순간 동결 and revives do. This matches 철벽 요새's text ('아무것도 나를 해치지 못하고'); the awakening storm is harsher, because it zeroes everything. Edge case: the invulnerability from a burn tick just before the cut could cover the hold.
- Missing gate today: Ultimates._cut changes a boss's maximum health directly and ignores the transforming, awakened and last-stand gates. It could also kill a 1-hp cutter that stays in its zone for 3.25 s. The spec gates only the barrier and the rift cutters; gating the other states would change 보통. reaper.gd _open() gets the barrier check. Any future direct health change must call BossFlow.can_hurt.
- Literal 불가능 rules (confirm):
- Infected meteors start after a built 30 s grace, while the user said 처음부터.
- The infected 소환 still releases 소형 children.
- The mid boss's #8 link rocks use the 중형 body; they are boss parts.
- Plain 소환's hatchlings become mini 돌진.
- Existing tests pin the 보통 tables: boss_patterns_test (25 patterns, no PHASE_PATTERNS[14][4]), boss_moves_test (PHASES[14] == 3) and boss_codex_music_test (one threshold and one codex block per phase). All 불가능 data therefore lives in parallel tables and accessors (HEAT_PHASE_PATTERNS, HEAT_FIRST, HEAT_MARKS, EXTRA_PATTERNS), and none of those tests change.
- Concurrent work: another session is building the new ships. scripts/ships/reaper.gd is untracked, and run_state.gd, card_effects.gd, ship_kits.gd, mirror.gd, lumen.gd and ship_module.gd are modified. Build this after that work lands. Hooks are named by function, not line number. The deflect bookkeeping in try_dash must run before ship_module.on_dash.
- Sound: in assets/audio/sfx/director.gd, line 48 ends with a comment that swallows the 'boss' and 'boss_skill' EVENT_MAP entries, so those events play nothing today. The build design found this. Fix it together with the seven new mappings.
- Performance on the target laptop (i5-1135G7 / Iris Xe, 60 FPS):
- Counts are capped at x1.6 and spiral arms at 5.
- The 240-shot cap holds; orbs evict the oldest ordinary shot.
- The flood is one 128-polygon overlay.
- At most 2 orbs, 3 bolts and 2 rift cutters.
- 불가능 meteors add shots: 9-pellet 산탄, the curving 32-shot 성운 포격, 5-ring prisms.
The soak test bounds tick cost, but draw cost must be measured on the laptop with tests/Run-RenderPerf.ps1 / Run-Hidden.ps1, never in a window.
- Mobile: the touch layer is not built yet. Its requirements from this spec: the dash-button glow, the dash assist toward orbs, the 스위프트 parry button, keeping the rift off touch_zones, and the vibration. The deflect press window (about 0.35 s) must be checked on a real phone, where touch latency is 50-80 ms.
- Balance knobs nobody asked for: boss damage is not scaled by difficulty, so on 불가능 meteors hit x1.5 but bosses hit as on 보통. 리퍼's boss execution at ≤ 10% can end the last bar before the 10% 차원 단절; then that trial simply never fires.
- Corrections so nobody builds on the three designs' mistakes:
- The 불가능 unlock is already built.
- 'cooldown' never shortens 연속 돌진's chain.
- A 0.35 s lead or a 0.5 lead share never hits a ship flying straight.
- 4 plates of 80° close 방패's ring.
- Caps of 0.6-0.7 x ship speed on #16 are weaker than 보통.
- The build design's mid-boss bounce lives in dead code.

## Tests

- How to run: ../.tools/godot-4.6.3/Godot_v4.6.3-stable_win64.exe --headless --audio-driver Dummy --path . -s res://tests/<name>.gd, or tests/Run-QuietTest.ps1 -TestScript <name>.gd. No window, no audio. Set s.difficulty_id per case. Emulate ship speeds with apply_ship and dash cells with stats.special_dash (2 to 5).
- tests/meteor_traits_test.gd (new). On 쉬움 and 보통, spawns carry no t_* keys; infected spawns, bosses and kinds 24/26 never do. Behaviour per tier (보통 / 어려움 / 불가능):
- 산탄: 5 / 7 / 9 shots spanning ±0.32 / ±0.48 / ±0.64 rad.
- 단발: radius 5 / 7 / 8, speed ratio 1 / 1.2 / 1.3, and shot_speed() equals the spawned speed.
- 연사: a 3-shot fan on every 4th trigger on 불가능 only.
- 레이저: a ship 21 px off the axis is hit on 어려움 and 불가능 but not on 보통. Firing lasts 0.9 / 1.1 / 1.3 s. On 불가능 the aim turns ≤ 0.25 rad/s. neon_kinds' beam width equals 11 x half / 7.
- 강화: a meteor 290 px away is buffed from 어려움; 340 px away only on 불가능. Recast 3.0 / 2.4 s.
- 블랙홀: a still ship 120 px away moves about 5 / ≥ 15 / ≥ 25 px in 1 s. No drift while dashing. Two lenses together stay ≤ 0.35 x move_speed.
- 지뢰: mine_blast_radius 80 / 100 / 120, while arming stays at 80.
- 프리즘: rings per cast 1,2,3 / 2,3,4,4 / 2,3,4,5; reach 430 / 470 / 520.
- 성운 포격: 24 / 28 / 32 shots; curve_rate only on 불가능; the hit uses pulse_radius 190 / 215 / 240.
- 차원 이동: 10 / 12 / 14; summoned copies 5.
- 혜성: trail 8 / 10 / 12 s with the hit radius computed from its own total; turn and comet share as specified.
- 소환: satellites 5 / 6 / 6 at TAU/total. On 불가능 the hatchlings are kind 4, hatchling, without t_lead, gone within 3.2 s.
- 저격: speed x1 / 1.2 / 1.35. On 불가능 a second shot follows a full 0.805 s warning with the 0.10 s lock.
- 방패: 3 / 4 / 4 plates spaced TAU/n, arcs 100 / 72 / 72°, raw gaps ≥ 18°. On 불가능 plates break on the 2nd hit. Guard reach 100 / 120 / 140.
- 충격파: reach 275 / 330 / 380, and the 불가능 echo uses 380, not 1800.
- 돌진 on 불가능: for a ship flying straight at constant velocity, the locked lane passes within 34 px of where the ship is when the charge arrives. A ship that turns 90° at the lane's reveal is not hit. 연속 돌진 has no lead.
- AI: in-band ranged meteors on 불가능 pick headings roughly perpendicular to the ship (|dot| < 0.5) in ≥ 70% of decisions; on 보통 they do not.
- tests/warning_invariant_test.gd (new). On all four difficulties, measured by simulation at 1/60 s ticks, every warning keeps its 보통 length:
- 레이저 0.85 s
- 저격 0.805 s with the 0.10 s lock, the 불가능 follow-up included
- 차원 이동 1.0 s, 지뢰 fuse 1.0 s, 성운 포격 0.9 s, 충격파 1.0 s
- 돌진 lane 0.85 s, 연속 돌진 0.45 s, 차원 추격자 1.35 s
Also: Patterns.telegraph(id, boss, phase) is identical with and without heat for every id and phase. Trial telegraphs are 1.3 / 1.2 / 1.2 s.
- tests/boss_heat_phase_test.gd (new).
On 쉬움 / 보통 / 어려움, everything matches today:
- phases_of == PHASES, and marks_of == PHASE_THRESHOLDS on bar 1 and [] on bar 2.
- Lowering a boss's health step by step reproduces today's transitions: mid 1→2 at 50%; final 1→2 at 50%; the evolution to 3; the 50% mini cutter on bar 2.
On 불가능, mid boss:
- 1→2 at ≤ 66.7% and 2→3 at ≤ 33.3%, never 4, with phase_up's freeze each time.
- The first phase-3 pattern is #2 with chain_left = 2.
On 불가능, final boss:
- 1→2 at 50%, with #28 first.
- The evolution to 3, with #23 first.
- 3→4 at ≤ 50% of bar 2, with #27 first; no mini cutter; ARENA_SQUEEZE holds 420 after 10 s in phase 4.
Also:
- status_text shows '3/3 페이즈' / '4/4 페이즈'.
- run.gd's bar gets phases 3 / 4 and marks [0.667, 0.333] / [0.5].
- e.awaken_at is 300 / 300 / 375 / 450 s.
- The codex lines appear only when 불가능 is open.
- tests/boss_heat_patterns_test.gd (new).
Rules:
- power_of == phase + 1 only on 불가능.
- For every pattern of every 불가능 phase, begin → fire → finish leaves a hazard. Use boss_moves_test's traces(), extended with boss_sever, orbs and rift cutters. The rest equals REST x 0.88^(power - 1).
- Counts never exceed 1.6 x the base.
- Spiral arms ≤ 5, in both the rule and the telegraph view.
- colour(e) follows the real phase: the mid boss's phase 3 is COLOUR_RAMP[3].
Twists:
- mid #1: echoes fire 0.6 s after the last beam, on the same lines.
- mid #2: chains of 2 / 2 / 3 charges, each with a 0.7 s re-aim locked for its last 0.3 s.
- mid #3: at the last stop every shot is sent at the ship.
- mid #6: a cross follows the ring.
- mid #7: in phase 3 the circle drifts and lies within the reach rule for every ship.
- final #4: the spin reverses at 1.2 s.
- final #10: a second fan of count - 2 at 0.4 s.
- final #21: each wave's ship-star sits where the ship was 1.1 s before landing.
- final #23: the last two slashes pass through the ship at their reveal.
- final #22: gap ≥ 96 px.
Caps:
- For each built ship, #15's speed and #16's pull stay ≤ 0.9 x move_speed().
- #17 always has a shelter within reach, inside the arena and the storm.
Embers:
- A live 불가능 #2 dash leaves ember fields that live 3 s.
- A 보통 dash still leaves none while EMBERS_ALL is false.
Selection (5,000 picks per phase):
- Never heavy after heavy.
- #26 only in final phases 3-4, never within 28 s of its last end.
- 27 and 28 never come from the random engine.
- Scripted marks fire once; when one burst passes several marks, only the lowest fires.
- The same seed gives the same order.
The 보통 snapshot is unchanged: fan 9/11/13, marks 5/6, lasers 3/5, rings 16/19.
- tests/boss_rift_cutter_test.gd (new). #26 on SCREEN (direct call) and on WIDE_FIELD (phases 3 and 4).
Bodies and lanes:
- 2 kind-26 bodies: rift_cutter, untargetable, hp 1, radius 100.
- Gates lie outside s.field.
- Every lethal pass follows a 0.6 s gate and ≥ 1.35 s of locked lane: moving the ship after the lock does not move e.aim.
- At most 2 lanes live at once, at least 40° apart.
- Phase 3 makes 2 passes, phase 4 makes 4.
Hits:
- A ship left on a lane dies through a full shield.
- A ship 120 px off the lane is untouched.
- A body never hurts outside its dash.
Cleanup and interactions:
- Cutters never wait inside the field.
- They are gone after finish, a phase change, the boss's death and #27's call-out.
- They are absent from rushers(), current_rusher() and rusher_count(), and never open the codex.
- A seal pauses them: no unwarned dash.
- 절대영도 freezes them.
- Ultimates._cut cannot kill them.
Bot: a 185 px/s bot with 0.3 s reaction survives 300 seeds without dashing.
- tests/boss_sever_test.gd (new). #27 over 1,000 random states: the ship anywhere in the arena, the boss anywhere, storm time 0-400 s, arena 730 or 420.
Placement:
- The rift lies 280 to min(460, 0.8 x move_speed x 3) px from the ship, or 180-280 in the fallback.
- It is inside player_bounds, the arena and the storm as it will be at the cut, with their margins.
- It is at least boss radius + 160 from the boss, and the straight path to it is clear of the boss.
- Otherwise the trial is skipped, and the phase-4 opener becomes #22.
Call-out:
- Every hazard list, s.hostile, rift cutters and mini cutters are empty.
- No hostile shot exists until the hold ends.
Reachability: a bot flying straight at its own speed from the call-out arrives with ≥ 1.0 s to spare, for every built ship.
Outcomes outside the rift at the cut:
- Dies with a full shield.
- Dies with 0.3 s of invincibility (섬광 대쉬) at the cut.
- Dies with a parry opened at the cut.
- Survives once with 3 무적 charges, with ult_fortress (ult_absorbed unchanged), with ice_stasis, or with a 부활.
- Inside the rift: health unchanged.
Lifecycle:
- A boss death or a phase change during the countdown removes the rift without a cut.
- A seal and ult_freeze both pause the countdown.
- It fires only as the phase-4 opener and at ≤ 10%, once each.
- tests/boss_barrier_test.gd (new). #28 as the 불가능 phase-2 opener and at ≤ 30% of bar 2: at most 2 per fight, never after the awakening.
While up:
- CardEffects.damage leaves health unchanged and emits at most one 'block' per 0.25 s, burns included.
- Ultimates._cut neither cuts nor counts a cast.
- Freeze.freeze does nothing, and reaper _open is false.
- p3_time does not advance.
Salvos (every 1.5 s):
- 13 ring shots (16 minus 3) in the phase colour, plus one orb; at most 2 orbs alive.
- With 240 hostile shots on the field, an orb still spawns (the oldest non-orb is evicted).
Deflect:
- An orb reaching the ship 0.1 s after try_dash returns: a bolt in barrier_returns, one cell refunded once per dash, invincible ≥ 0.3, a 0.12 s slow-mo.
- An orb within 56 px at the press returns at once.
- An orb reaching the ship 0.35 s after the dash hurts it.
- A stub module that blinks 150 px on on_dash catches an orb lying on its line.
- Parry.try with an orb 120 px away returns it without a cell.
Lure: an armed orb entering the shell cracks it; a fresh one does not.
Cracks and break:
- A bolt cracks the shell on arrival, and nothing intercepts it.
- Three cracks: the barrier is down, weak lasts 5 s at x1.5 (100 damage lands as 150), special_lock ≥ 5, orbs and bolts are gone, the boss's shots are cleared.
Timeout and pauses:
- With no input it ends at 14.0 ± 0.05 s without groggy.
- A seal and 절대영도 pause its clock.
Orbs survive gravity wells, nova, singularity and 스웜's guards.
Bots:
- For every ship in Ships.ids(), and stubs with 2-5 cells, a seeded bot that dashes when an orb is inside the reach breaks the barrier before the timeout in ≥ 95% of 20 seeds.
- A 0-stamina bot that keeps the shell between itself and the orb breaks it by luring.
- tests/boss_seal_test.gd (new). On 보통 and 불가능 (the fix is not gated by difficulty), seal a boss during every pattern's telegraph, with seal_until directly, 역행's seal, and 집중 교란's _interrupt_attacks.
- It never fires that pattern without the full remaining telegraph: the telegraph pauses, or the move is cancelled.
- Trials 26-28 are paused, never cancelled.
- A sealed mini or rift cutter keeps its warning and does not dash early.
- tests/boss_impossible_soak_test.gd (new, prof_on). Setup: 불가능, Orion, 400 DPS injected, a bot that moves randomly, flies to rifts and dashes at orbs. Run 900 simulated seconds through both bosses at 15, 60 and 120 fps.
Checks:
- No SCRIPT ERROR.
- Hostile shots ≤ 240 on every tick.
- boss_sever ≤ 1, rift cutters ≤ 2, orbs ≤ 2, bolts ≤ 3.
- The pattern loop never idles more than 20 s.
- No orphan state after each boss dies.
- Every phase of both bosses is reached.
- The p95 of the 'boss' and 'hostile' prof sections stays ≤ 1.3x the same soak on 보통 phase 3.
Plus 불가능 meteor waves at elapsed 600 s for 120 s: enemy caps hold, trails ≤ 900, prism edges ≤ 216.
- tests/awaken_budget_test.gd (new, report only). Plays the 어려움 and 불가능 evolved bar at constant 200, 250, 333 and 400 DPS, with the scripted trials and barrier pauses. It prints the time to kill against e.awaken_at, so the 1.25 / 1.5 knob is settled with the user on numbers.
- Regression (must stay green with unchanged counts):
- difficulty_test, boss_patterns_test, boss_moves_test, boss_attack_patterns_test, boss_special_test, boss_integration_test, boss_finale_test, boss_codex_music_test, boss_fx_test, round1_boss_survival_test
- lethal_rush_test, cutter_shared_sync_test, enter_first_test, enemy_combat_test, special_enemies_test, special_integration_test, special_mixed_soak_test
- swift_freeze_test, mirror_test, lumen_test, feedback_1023_test, verify.gd
Visual readability needs human judgement from tests/Run-Hidden.ps1 captures: flood, shell at 0/1/2 cracks, orbs, gates, lanes. Headless results never count as visual verification.
