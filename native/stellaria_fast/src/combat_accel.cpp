#include "combat_accel.h"
#include <godot_cpp/core/class_db.hpp>
#include <algorithm>
#include <cmath>

using namespace godot;

void StellariaFast::_bind_methods() {
	ClassDB::bind_method(
			D_METHOD("segment_hits_batch", "from", "to", "positions", "radii", "beam_radius"),
			&StellariaFast::segment_hits_batch);
	ClassDB::bind_method(
			D_METHOD("radius_query_batch", "positions", "radii", "query_pos", "query_radius"),
			&StellariaFast::radius_query_batch);
	ClassDB::bind_method(
			D_METHOD("step_positions_batch", "positions", "velocities", "dt"),
			&StellariaFast::step_positions_batch);
}

PackedInt32Array StellariaFast::segment_hits_batch(
		const Vector2 &from,
		const Vector2 &to,
		const PackedVector2Array &positions,
		const PackedFloat32Array &radii,
		float beam_radius) const {
	PackedInt32Array hits;
	const int64_t count = std::min(positions.size(), radii.size());
	if (count <= 0) {
		return hits;
	}

	const Vector2 *pos_ptr = positions.ptr();
	const float *rad_ptr = radii.ptr();

	const float ab_x = to.x - from.x;
	const float ab_y = to.y - from.y;
	const float ab_len_sq = ab_x * ab_x + ab_y * ab_y;
	const float inv_ab_len_sq = (ab_len_sq > 1e-6f) ? (1.0f / ab_len_sq) : 0.0f;

	const float min_x = std::min(from.x, to.x);
	const float max_x = std::max(from.x, to.x);
	const float min_y = std::min(from.y, to.y);
	const float max_y = std::max(from.y, to.y);

	for (int64_t i = 0; i < count; ++i) {
		const float r = rad_ptr[i] + beam_radius;
		const float px = pos_ptr[i].x;
		const float py = pos_ptr[i].y;

		// Fast AABB reject before projection math
		if (px < min_x - r || px > max_x + r || py < min_y - r || py > max_y + r) {
			continue;
		}

		float cx = from.x;
		float cy = from.y;
		if (inv_ab_len_sq > 0.0f) {
			float t = ((px - from.x) * ab_x + (py - from.y) * ab_y) * inv_ab_len_sq;
			t = std::clamp(t, 0.0f, 1.0f);
			cx += ab_x * t;
			cy += ab_y * t;
		}

		const float dx = px - cx;
		const float dy = py - cy;
		if (dx * dx + dy * dy <= r * r) {
			hits.push_back(static_cast<int32_t>(i));
		}
	}
	return hits;
}

PackedInt32Array StellariaFast::radius_query_batch(
		const PackedVector2Array &positions,
		const PackedFloat32Array &radii,
		const Vector2 &query_pos,
		float query_radius) const {
	PackedInt32Array hits;
	const int64_t count = std::min(positions.size(), radii.size());
	if (count <= 0) {
		return hits;
	}

	const Vector2 *pos_ptr = positions.ptr();
	const float *rad_ptr = radii.ptr();
	const float qx = query_pos.x;
	const float qy = query_pos.y;

	for (int64_t i = 0; i < count; ++i) {
		const float r = query_radius + rad_ptr[i];
		const float dx = pos_ptr[i].x - qx;
		const float dy = pos_ptr[i].y - qy;
		if (dx * dx + dy * dy <= r * r) {
			hits.push_back(static_cast<int32_t>(i));
		}
	}
	return hits;
}

PackedVector2Array StellariaFast::step_positions_batch(
		const PackedVector2Array &positions,
		const PackedVector2Array &velocities,
		float dt) const {
	const int64_t count = std::min(positions.size(), velocities.size());
	PackedVector2Array out;
	out.resize(count);
	if (count <= 0) {
		return out;
	}

	const Vector2 *pos_ptr = positions.ptr();
	const Vector2 *vel_ptr = velocities.ptr();
	Vector2 *out_ptr = out.ptrw();

	for (int64_t i = 0; i < count; ++i) {
		out_ptr[i].x = pos_ptr[i].x + vel_ptr[i].x * dt;
		out_ptr[i].y = pos_ptr[i].y + vel_ptr[i].y * dt;
	}
	return out;
}
