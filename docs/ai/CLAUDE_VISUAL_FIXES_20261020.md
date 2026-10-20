# Stellaria — gameplay readability and visual correction batch

Respond to the user in Korean. Implement the following requests in the actual Godot project, verify them, and update the shared handoff documents. This English brief is the implementation specification. Do not stop after returning another plan.

## Scope and evidence

Project: `C:/Users/김은준PC/Documents/Codex/2026-09-11/new-chat/Stellaria_Godot`

Read `AGENTS.md`, the current task claim, latest handoff, project state, and relevant design documents first. Preserve the current boss redesign and all unrelated changes. Claim ownership before implementation.

This brief was prepared from the user's 14 screenshots and local source inspection on 2026-10-20. Funplay tools were NOT exposed to the preparing Codex session; no live MCP inspection, runtime reproduction, or new test pass is claimed. Do not describe these observations as runtime-verified fixes.

At your work time, use official Funplay MCP `get_project_info`, `get_scene_info`, and `get_scene_tree`, then runtime status, errors, and screenshots as available. Never send direct HTTP to the endpoint. Latest handoff mentions port 8766, but discover the active connection rather than assuming a port or changing configuration blindly. If MCP is unavailable, state that and continue safe local inspection/testing.

Use silent, windowless/off-screen validation without stealing the user's foreground focus. NO GIF generation: this latest instruction supersedes earlier GIF requirements. Use a small number of stills at meaningful animation states and concise logs.

Current source facts:

- `scripts/core/run_state.gd::_volley` fires from `player + aim * 20` with `(i - (count - 1) / 2.0) * 0.12` angular spread. Two shots straddle the aim direction; there is no central shot. This is a plausible source of Splitter's misses, not yet a measured runtime diagnosis.
- `scripts/ui/seg_bar.gd` creates `ceil(max_value / step_unit)` equal-width segments, then fills each using `step_unit` as denominator. A 70/70 bar with 20-point units leaves the last segment half-filled. Correct the last segment's capacity/geometry.
- `scripts/combat/world.gd::_draw_target_outline` adds a translucent polygon fill and a white-mixed inner line. `_drawn_polys` filters captured pieces by distance; `_silhouette` grows/merges/shrinks geometry. These are relevant to omitted satellites/spikes and incorrect outlines.
- `scripts/ui/meteor_preview.gd` already uses a 210×210 logical viewport with 3× oversampling and per-kind ZOOM values. More supersampling alone will not fix clipped animated bounds.
- `scripts/ui/aim_point.gd` explicitly sets `USE_CROSSHAIR = false`.
- `scripts/combat/synergy.gd` already implements `focus_fire` using `focus_id` and `focus_stacks`; `scripts/core/card_lines.gd` defines the card. Extend this rather than duplicating it.
- The CURRENT font system is `scripts/ui/fonts.gd`: IBM Plex Sans KR for body/field text, Black Han Sans titles, Gmarket Sans buttons, Audiowide tags, Orbitron numbers. Do not revert it to an earlier Pretendard recommendation. Prior handoffs mention stale tests for removed Pretendard files; distinguish those from new failures.
- Bosses have recently been redesigned. Preserve current phases, two final-boss health bars, last stand, patterns, arena behavior, and balance unless a requirement below explicitly changes them.

## 1. Splitter aiming and companion projectiles

Fix the actual aiming/hit behavior, not just the projectile artwork. A selected small enemy directly in the firing direction must not consistently sit between both shots.

- Inspect target acquisition, visual muzzle locations, world-space projectile origins, velocity and collision together.
- Preserve Splitter's two-shot identity. Make the two muzzle trajectories converge toward the selected target position at firing time, with sensible behavior when the target is extremely close, gone, or behind a muzzle. Do not grant unlimited homing to solve this.
- Keep additional multishot, mirror, repeat-shot, pierce, crit, and homing effects compatible. Do not silently add damage or extra projectiles.
- Redesign the auto-aim drone and related companion weapon visuals into readable futuristic models consistent with the current ships.
- Give drone shots a distinguishable color AND silhouette/trail from the player's main shots and hostile shots. Keep small-scale readability; do not make every shot a large glow.
- Verify stationary and moving small targets at near/mid/far range, odd/even shot counts, all ship headings, and multiple companions.

Relevant starting points: `run_state.gd`, `card_effects.gd`, `synergy.gd`, `ship_art.gd`, `neon_bullet.gd`, `world.gd`. `combat/muzzle.gd` currently concerns hostile shooter barrels, not automatically Splitter's player muzzle.

## 2. Target outlines and opacity

- Dash and chain-dash enemies: outline must follow the actual rendered shape throughout rotation and dash animation. Match the body transform and any squash/stretch.
- Replace the stacked blue/white/green appearance of the TARGET HIGHLIGHT with one coherent green contour. Do not recolor all enemy bodies green. The requested target contour should remain green across ships; preserve unrelated body colors.
- For void mines and black holes, include spikes and orbiting solid components in the contour. Trace separate detached components individually rather than drawing a giant polygon across empty gaps.
- Void-mine spikes: **0% transparency means fully opaque: alpha = 1.0**, not invisible. Apply to the solid spike geometry in gameplay AND codex; surrounding glow may remain translucent.
- Do not outline particles, trails, attack telegraphs or the whole effect radius as though they were solid body geometry.
- Bosses: remove the pale translucent interior selection fill. Preserve their original saturated surfaces and shading; use boundary lines and restrained exterior glow only.
- Interstellar Shredder / 성간 파쇄자: include orbiting satellites.
- Apocalypse Observer / 종말의 관측자: include shield geometry and crystals; independently fix its faulty contour instead of assuming the mid-boss fix already works.
- For the Observer shield, introduce progressively stronger modeled cracks as HP falls. Inspect current HP/phase logic first. If there are no existing intended thresholds, use configurable 75/50/25% thresholds within the current health bar as a proposed default and report it. Transformation may reset the crack stage for the new bar. This is presentation, not new shield damage mechanics.

Validate every component over a full rotation and relevant boss phases. Avoid triangulation errors, internal seam outlines, missing detached pieces, and huge filled hulls.

## 3. Enemy labels, health bars, and XP bar frame

- Show the correct names beneath the basic small/medium/large meteors, not only special enemies. Resolve kind IDs from current data instead of assuming their numeric order.
- Route field labels through the CURRENT shared font provider, including text rendered by `draw_string`; no accidental engine-default font. Keep Korean legible at actual gameplay scale.
- Restyle normal-enemy HP bars using the player's current slanted segmented health-bar language, scaled for enemies. Preserve readable health ratios and damage feedback. Do not replace the dedicated boss HUD with tiny enemy bars.
- Fix full-health rendering: 70/70, 4/4, 100/100, non-divisible maximum HP, overheal clamping, and changed maximum HP must fill the entire intended track at 100%. Account for partial final segments, dividers and slanted ends.
- Add a continuous pale-green outline around the XP TRACK itself. Keep the LV label's stronger green border; the track border should be slightly lighter and subtle.

Starting points: `enemy_bars.gd`, `seg_bar.gd`, `xp_bar.gd`, `fonts.gd`, `world.gd`.

## 4. Trails and attack effects

- Comet death: stop appending trail positions at death and let the existing trail end/fade in place. It must not lengthen into a beam or snap to a reset/reused position. Give the cut end a rounded cap as indicated by the user's red annotation. Preserve a controlled fade instead of an abrupt long straight cut.
- Cutter / 절단자: align the trail with the actual emitter on its model and movement history. Check orientation, turns, death, teleport and codex pose; eliminate detached or misdirected ribbons.
- Chain lightning: add a visible short-lived electrical arc between the exact enemies hit by the real chain event, with a bright thin core, restrained glow, small branches and impact sparks. Do not add duplicate damage, random fake connections, or long persistent beams.
- Explosion meteor: replace the literal spoke/spike appearance with an explosive visual identity. Add a halo behind the body and improve energy/ember accents. Replace uniform endless grow-shrink pulsing with an intentional eased anticipation -> brief burst -> dissipating aftermath when appropriate to its actual state. Do not confuse an idle aura with an imminent damaging explosion.
- Shockwave meteor: reduce the visual size of its spreading wave animation, particularly in codex. Preserve meaningful hit-zone communication: do not reduce only a gameplay ring while leaving an invisible damaging area. Preview scaling can be separate; any actual gameplay-radius change requires explicit disclosure and must not be silently introduced.
- Rapid-fire meteor's codex preview: remove the unexplained persistent shape/flash in front of the barrel (user screenshot 8). Check whether idle preview is erroneously showing a muzzle flash. Preserve real firing flashes during actual attacks.

Starting points: `world.gd`, `neon_specials.gd`, `neon_kinds.gd`, `neon_cut.gd`, `special_enemies.gd`, `card_effects.gd`.

## 5. Codex previews and icon consistency

- Audit ALL meteor/boss entries over their animation cycles. Fit complete intended models, spikes, satellites, shields and bounded effects within the preview plus padding. Do not simply clip off offending components.
- Fit against maximum animated bounds; avoid scale pumping each frame. Long-lived trails need bounded preview lifetimes and centered preview composition.
- Use consistent render resolution, antialiasing, line weight and filtering for buff icons. Some currently look crisp while others look low-resolution. Identify whether each icon is raster, custom drawing, or viewport-based; enlarging a small raster alone is insufficient.
- Multishot buff icon: fix the mismatched triangle/arrowhead sizes so each head matches its shaft and intentional symmetry.
- Add the **Special grade** and **Perks / 특전** to the enhancement codex with accurate names, effects, constraints and descriptions from current data. Show perks as the actual mechanic/category, not a fabricated ordinary rarity. Do not inadvertently add them to ordinary random draws or alter unlock rules.

Starting points: `meteor_preview.gd`, `buff_preview.gd`, `timer_icon.gd`, `icons.gd`, `codex_book.gd`, `codex_data.gd`, `panel_view.gd`, `perk_panel.gd`, `card_lines.gd`.

## 6. Consecutive-hit marks and attack-speed counterpart

- Add a clear persistent mark to the enemy currently benefiting from the existing same-target damage stacking effect (`focus_fire`). The reference is Belle's target-mark readability in Brawl Stars, not copying its asset.
- The mark follows a stable enemy ID, shows the active target and preferably stack progress, and disappears from the old target immediately when a qualifying hit lands on a different enemy.
- Reset/clean up on target death, removal and run reset. Hovering over another enemy alone should not count as a hit.
- Add the requested sibling effect: consecutive hits against the same enemy increase attack speed. First check whether an equivalent already exists; extend it if present, otherwise implement it as a new card/effect and include it in the codex.
- Define configurable increment and cap consistent with current card balance, and explicitly report chosen values as new design decisions. Keep damage/rate marks distinguishable if both are active.
- Specify which hits qualify (main shots, drone shots, piercing, chain, DoT) consistently with existing stack semantics. Do not let incidental chain/DoT hits silently make the main-target mark flicker between enemies. Any intentional change to existing qualification rules must be documented.
- Verify target switching, simultaneous hits, pierce, target death, zero stacks, max stacks and combined effects.

## 7. Arcade XP pickups and original aim indicator

- Read `reference/arcade/` directly to identify XP pickup rendering, value/grade thresholds, merging, palette and higher-grade effects. Restore that visual progression in Godot: higher-value/grade XP becomes progressively more elaborate and recognizable. Do not interpret this as every pickup upgrading merely because player level increased unless the source actually does that.
- Keep XP amounts, pickup range, attraction, merging and economy unchanged unless correcting a verified parity issue.
- Reproduce the original Arcade aim indicator's actual shape/behavior. Inspect `main.py`, `visuals.py` and rendering helpers to establish whether it follows mouse position, selected enemy, or aim direction. Do not blindly enable Godot's currently disabled ring and call it restored.
- Ensure the aiming indicator and OS cursor have correct visibility during gameplay, pause, menus, card choice and game over, without duplicate cursors.

## 8. Level-up presentation and deliberate card selection

Sequence: XP threshold reached -> visible level-up effect centered on the player -> card-dealing/reveal animation -> explicit card selection.

- Use MapleStory as a reference for the celebratory level-up moment: a brief rising light/ring and clear level-up text, adapted to this game's neon style. Do not copy assets or introduce a long repeated interruption.
- Integrate with pause/time and UI state so the effect can finish while combat is safely suspended according to the current leveling flow; avoid animation deadlock on a paused clock.
- Preserve multiple queued levels and their rewards. Skip/shorten options may accelerate celebration but must not select a card.
- Fix the center-mouse issue: simply having the mouse over the middle card when the modal appears must NEVER choose it.
- Hover may highlight or reveal, but selection requires a fresh intentional press after the choice stage is ready. Consume/block the opening input and held mouse/keyboard confirm. Require release before rearming. Prevent a release from a gameplay click, key repeat, stale focus or a newly enabled button from confirming.
- Route mouse and keyboard through the same selection gate, guarantee exactly one reward, and test mouse stationary at center, held fire, held confirm, rapid clicks, reveal animation, opening/closing other panels, and consecutive queued level-ups.

Starting points: `core/run.gd` (`_select_card`, `_card_pickable`, `_reveal_card` and input/modal flow), `core/progression_flow.gd`, `ui/card_view.gd`, `core/run_state.gd`.

## Screenshot key

All files were supplied by the user under `C:/Users/김은준PC/AppData/Local/Temp/`. If the files have expired, use the attached screenshots and ask only for the unavailable visual evidence needed.

1. `codex-clipboard-a6e6eff5-b86f-417f-9750-66af6f39bf4e.png`: Splitter shots bypassing the small target.
2. `codex-clipboard-fe971e92-d3f5-49c5-8cca-ea9b80378700.png`: layered target contour.
3. `codex-clipboard-a09d3553-04b2-4125-b7c6-d77d7ad796ef.png`: 70/70 bar not visually full.
4. `codex-clipboard-ca18f25f-b74a-43ce-910f-fda402a74c6c.png`: comet trail artifact.
5. `codex-clipboard-95c62294-666f-45fb-9dac-70e7834b8ffb.png`: red annotation for rounded trail termination.
6. `codex-clipboard-d487c8d3-590d-4363-b735-2be7322aaccb.png`: buff icon rendering quality.
7. `codex-clipboard-539991f6-fe64-4de8-a393-74f1c3becc1a.png`: multishot arrowheads.
8. `codex-clipboard-df41d633-643c-4989-b81f-84eae004174f.png`: unwanted rapid-fire preview muzzle shape.
9. `codex-clipboard-16f96d8c-9f35-4b80-9679-fcd6c6472c11.png`: spiky explosion model.
10. `codex-clipboard-c890dfab-b1ee-4326-85ae-6bcd8c6df24a.png`: translucent void-mine spikes.
11. `codex-clipboard-83532eb5-b2d2-42d3-9171-ab65702a5e84.png`: cutter/trail alignment and preview framing.
12. `codex-clipboard-46004256-cd2d-4c44-af0a-51dc386a7f6a.png`: Shredder tint/outline and satellites.
13. `codex-clipboard-81473be2-6598-45ec-b191-9c802c384e1e.png`: Observer shield/crystals/outline.
14. `codex-clipboard-97ce2b04-ac4b-43df-88c7-783623ebab3a.png`: LV frame versus unframed XP track.

## Execution and acceptance

Work in coherent batches: (1) shot accuracy, health fill and input gate; (2) shared contours, field labels and bars; (3) enemy/drone models, trails, lightning and codex framing; (4) stacking effects, codex additions, XP/aim restoration and level-up presentation. Do not omit later batches merely because earlier ones pass.

For each batch, inspect latest changes before editing, make targeted modifications, validate affected scripts, run relevant behavior tests, and inspect still captures at actual gameplay and codex scales. Headless test passes alone do not prove contour, antialiasing or animation quality. Diagnose pre-existing failures separately rather than claiming the entire project is clean.

Keep the Arcade reference and Funplay addon read-only. Do not alter unrelated boss patterns, progression, balance or user settings. No external automatic messages, no new task/thread creation, no GIFs.

Final report in Korean: each requested item completed/partial/not done, exact behavioral changes, files changed, test and screenshot evidence, unresolved issues, any new balance defaults, and remaining user playtest items. Update shared state and handoff with evidence; release the task claim. Never mark an untested visual item VERIFIED.
