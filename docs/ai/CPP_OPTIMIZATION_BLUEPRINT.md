# C++ GDExtension Optimization Blueprint (Handoff for Claude)

## 1. Current Scaffold Layout (`native/stellaria_fast/`)
Ready-to-compile Godot 4.6 GDExtension skeleton with zero runtime breakage before compilation:
- `native/stellaria_fast/SConstruct` — SCons build script targeting `godot-cpp` 4.6 (Windows/Linux/Android).
- `native/stellaria_fast/stellaria_fast.gdextension.template` — rename to `stellaria_fast.gdextension` once compiled.
- `native/stellaria_fast/src/register_types.{h,cpp}` — GDExtension entry symbol `stellaria_fast_library_init`.
- `native/stellaria_fast/src/combat_accel.{h,cpp}` — `StellariaFast` (`RefCounted`) with 3 batched kernels:
  1. `segment_hits_batch(from, to, positions, radii, beam_radius) -> PackedInt32Array`
  2. `radius_query_batch(positions, radii, query_pos, query_radius) -> PackedInt32Array`
  3. `step_positions_batch(positions, velocities, dt) -> PackedVector2Array`
- `scripts/core/native_accel.gd` — Runtime GDScript bridge (`ClassDB.class_exists("StellariaFast")`) with bit-identical GDScript fallback.

## 2. Recommended Migration Priority (Highest ROI First)
1. **Priority 1 — Spatial Grid & Bullet-vs-Enemy Sweeps (`scripts/core/run_state.gd` `_grid_near`, `segment_hits`, `card_effects.gd` `hostile_step`)**:
   - Pack active enemy positions/radii into reusable `PackedVector2Array` / `PackedFloat32Array` once per tick in `RunState.tick()`.
   - Replace per-beam/per-laser/per-explosion loops (`nova_core.gd`, `eclipse.gd`, `synergy.gd` `_beam_segment`, `world.gd` queries) with `NativeAccel.segment_hits_batch` & `NativeAccel.radius_query_batch`.
2. **Priority 2 — Hostile Bullet & Particle Advection (`card_effects.gd` `hostile_step`, `run_state.gd` bullet loop)**:
   - Migrate bulk bullet movement & bounds culling to `NativeAccel.step_positions_batch` (eliminating GDScript Dictionary `pos`/`vel` lookups per bullet per frame when 300+ bullets are active in Impossible Bosses / Versus escalation).
3. **Priority 3 — Meteor Boids / Separation & Draw Batching (`meteor_ai.gd`, `world.gd`)**:
   - Move `O(N^2)` meteor-meteor soft separation and `MultiMesh2D` transform packing into `StellariaFast` once 3D/high-count waves arrive.

## 3. Build Commands (Windows MSVC / MinGW)
```powershell
cd native\stellaria_fast
git clone --depth 1 -b 4.6 https://github.com/godotengine/godot-cpp.git
scons platform=windows target=template_release -j8
scons platform=windows target=template_debug -j8
Copy-Item stellaria_fast.gdextension.template stellaria_fast.gdextension
```

## 4. Verification Gate for Claude
- `NativeAccel.is_native_active()` returns `true` inside Godot when the DLL is loaded.
- Re-run `tests/bgm_mp_native_test.gd` and `tests/perf_boss_pixel.gd` (or `render-perf` benchmark) before/after to measure frame-time delta (`logic_usec`).
