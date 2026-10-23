# CPU bottlenecks, 2026-10-23 (findings only, nothing optimised yet)

Measured on the development PC, 1920x1080, no fps cap, 타이탄, a crowd of 28 enemies (10 ordinary, 10 minions, special kinds).
Tools: `tests/cpu_split.gd` (switches parts off in turn) and `tests/perf.gd` (scenes, GPU time). The school laptop (i5-1135G7, Iris Xe)
is slower on both CPU and GPU; read the numbers as proportions.

## Whole frame (crowd)
| Part | ms/frame | How found |
|---|---|---|
| World (meteor bodies, shots, effects, glow) | **~9-10** | world hidden: 11.8 -> 1.3 ms |
| Run HUD (bars, gauge, labels, panels) | ~1-3 | HUD hidden: 11.8 -> 8.7-10 ms |
| Simulation (RunState.advance_frame) | ~1.0 | timed directly |
| Render CPU (engine cull and batching) | ~2.6 (inside the above) | viewport render time |
| GPU | ~2.9 | viewport render time |

Scenes without the fps cap: crowd 74 fps (13.6 ms), mid boss 169 fps, final boss 136 fps. **The crowd is the worst case, and its cost is
CPU-side drawing scripts, not the GPU.**

## Inside the world (crowd, script time)
| Section | ms/frame | Note |
|---|---|---|
| `cached_bodies` (BodyNode redraws) | **2.62** | the body cache redraws every 2-4 frames per meteor, but each redraw runs the full 3D gem/kind painter |
| `world` other drawing (`_draw_world`) | ~2.5 | |
| `body` (bodies drawn directly: aimed, flashing, coat refresh, bosses, dashing) | 0.88 | |
| prism (17) / pulse (18) kinds | 0.41 / 0.39 | the heaviest kinds per body |
| `outline_flash` (target outline, hit flash, shape capture) | 0.30 | |
| bars, glow, numbers, status | ~0.2 each | already optimised in round 1-4 |
| engine render CPU | ~2.6 | ~1,400 draw calls, ~35,000 primitives per frame |

Glow layers: switching them off saved only ~0.8-1 ms (wall), so they are not the main cost on this PC (they may be on Iris Xe: fill).

## Ranked suspects and what would fix them (not done)
1. **Meteor body painting (cached_bodies + body ≈ 3.5 ms)**: the painters rebuild 3D facet geometry in GDScript every redraw. Fix: bake each
   meteor's body once into a texture (or keep its triangle arrays and only re-colour/rotate them), redraw only on hit flash/shape change.
   This is the handoff's "prerender bodies" idea, now justified by CPU, not GPU. Care: rotation and rocklight shading.
2. **`_draw_world` remainder (~2.5 ms)**: many small draw calls per enemy (names, rings, markers, status, bars) each a separate command.
   Fix: batch more per frame (one triangle array for all bars/names' plates), skip names in crowds, fewer per-enemy extras.
3. **Engine render CPU (~2.6 ms) from ~1,400 draw calls**: fewer, larger batches (same as 1-2) bring this down too.
4. **HUD (~1-3 ms)**: several Controls redraw every frame (`queue_redraw` in _process: ultimate gauge, stamina bar, edge alert, aim point,
   boss bar, parry chip). Fix: redraw only when their value changes.
5. **Simulation (~1 ms)**: fine for now.

Also seen: an "Invalid polygon data, triangulation failed" error from `NeonKinds.prism_edge` (neon_kinds.gd:555) in crowds; errors are
printed each time and cost CPU — worth guarding.

## Pass 1 done (2026-10-23)
- Cached meteor pictures turn and move with the meteor and are redrawn every `_body_every * 2` frames (was every `_body_every`):
  cached_bodies 2.62 -> 1.38 ms.
- Glow replay appends in place (the `a + b` copies were quadratic in a crowd).
- HUD: the aim point no longer redraws (it only moves); the stamina bar, edge alert and parry chip redraw only when they change.
- The prism shine sliver no longer prints triangulation errors.
- Results: crowd 74 -> 97 fps (13.6 -> 10.4 ms); old probe 40 mixed 20.8 -> 15.4 ms, all burning 31.8 -> 21.1 ms.
- Section timers in `_draw_world` (sec_*): the enemy loop 1.6 ms, the player ship 0.7 ms are the next targets. Tests 0 failures
  (verify 28, combat_gate 30, combat_parity 194, ultimates 29, display_settings 11, death_sequence 58).

## Pass 2 (2026-10-23)
- Engine trail triangles in one batch; timers for names (0.13 ms), ship trail (0.36), shield (0.19).
- HUD after pass 1 costs under 1 ms; enemy loop 1.2 ms; render CPU ~2.5 ms; cached bodies ~1.4 ms.
- Crowd now 8.4-10.5 ms per frame (96-107 fps, run-to-run spread), from 13.6 ms (74 fps) before pass 1.
- Remaining work has smaller returns: per-enemy extras in the loop, engine batching (~1,100-1,500 draw calls). The auto quality
  levels still step down on a weak machine. A school-laptop reading would decide whether more is needed.

## GPU (2026-10-23, the school laptop is GPU-bound; tests/gpu_split.gd)
- Crowd GPU by quality on this PC: q0 3.8 ms, q1 3.2, q2 (720p) 3.0, q3 2.5 -- the resolution saved only ~30%: the cost is the many small
  faceted shapes and ~1,300 draw calls (vertex/draw-call bound), the meteor bodies most of it.
- Quality 3 (저사양 and auto's floor) now draws light meteors: a two-tone gem per meteor, all in one triangle batch and one line batch
  (bosses keep their art). Crowd q3 GPU 2.5 -> 1.3 ms, draw calls ~1,300 -> ~670. Still: validation/lite-meteors.png.
