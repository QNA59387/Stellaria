#pragma once
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/rect2.hpp>
#include <godot_cpp/variant/vector2.hpp>

namespace godot {

// High-frequency combat & collision kernels for Stellaria (Godot 4.6 GDExtension).
// Keep methods pure & array-batched (Packed*Array) to minimize GDScript <-> C++ call overhead.
class StellariaFast : public RefCounted {
	GDCLASS(StellariaFast, RefCounted)

protected:
	static void _bind_methods();

public:
	StellariaFast() = default;
	~StellariaFast() override = default;

	// Batch segment-vs-circle intersection (lasers, beams, pierced lines, Eclipse trails).
	// Returns indices of targets hit by segment [from, to] with combined radius (radii[i] + beam_radius).
	PackedInt32Array segment_hits_batch(
			const Vector2 &from,
			const Vector2 &to,
			const PackedVector2Array &positions,
			const PackedFloat32Array &radii,
			float beam_radius) const;

	// Batch radial neighbor query (replaces GDScript _grid_near / AoE blasts / magnet / shockwaves).
	// Returns indices where dist(positions[i], query_pos) <= query_radius + radii[i].
	PackedInt32Array radius_query_batch(
			const PackedVector2Array &positions,
			const PackedFloat32Array &radii,
			const Vector2 &query_pos,
			float query_radius) const;

	// Tight C++ loop advancing projectile positions and reporting indices still inside `bounds`.
	// Mutates nothing in-place across Godot Variant COW: returns updated PackedVector2Array.
	PackedVector2Array step_positions_batch(
			const PackedVector2Array &positions,
			const PackedVector2Array &velocities,
			float dt) const;
};

} // namespace godot
