extends RefCounted
## Optional C++ GDExtension bridge (`StellariaFast` in `native/stellaria_fast/`).
## - Automatically accelerates batched collision / spatial queries when the native DLL is compiled and registered.
## - Falls back 100% identically to GDScript on machines without native binaries compiled (zero breakage!).

static var _checked := false
static var _native: Object = null

static func _ensure() -> Object:
	if not _checked:
		_checked = true
		if ClassDB.class_exists("StellariaFast"):
			_native = ClassDB.instantiate("StellariaFast")
	return _native

static func is_native_active() -> bool:
	return _ensure() != null

static func segment_hits_batch(from: Vector2, to: Vector2, positions: PackedVector2Array, radii: PackedFloat32Array, beam_radius: float) -> PackedInt32Array:
	var nat := _ensure()
	if nat != null:
		return nat.call("segment_hits_batch", from, to, positions, radii, beam_radius)
	var hits := PackedInt32Array()
	var count := mini(positions.size(), radii.size())
	if count <= 0: return hits
	var ab := to - from
	var ab_len_sq := ab.length_squared()
	var inv_ab := 1.0 / ab_len_sq if ab_len_sq > 1e-6 else 0.0
	var min_x := minf(from.x, to.x); var max_x := maxf(from.x, to.x)
	var min_y := minf(from.y, to.y); var max_y := maxf(from.y, to.y)
	for i in count:
		var r := radii[i] + beam_radius
		var p := positions[i]
		if p.x < min_x - r or p.x > max_x + r or p.y < min_y - r or p.y > max_y + r: continue
		var c := from
		if inv_ab > 0.0:
			var t := clampf((p - from).dot(ab) * inv_ab, 0.0, 1.0)
			c += ab * t
		if p.distance_squared_to(c) <= r * r:
			hits.append(i)
	return hits

static func radius_query_batch(positions: PackedVector2Array, radii: PackedFloat32Array, query_pos: Vector2, query_radius: float) -> PackedInt32Array:
	var nat := _ensure()
	if nat != null:
		return nat.call("radius_query_batch", positions, radii, query_pos, query_radius)
	var hits := PackedInt32Array()
	var count := mini(positions.size(), radii.size())
	for i in count:
		var r := query_radius + radii[i]
		if positions[i].distance_squared_to(query_pos) <= r * r:
			hits.append(i)
	return hits

static func step_positions_batch(positions: PackedVector2Array, velocities: PackedVector2Array, dt: float) -> PackedVector2Array:
	var nat := _ensure()
	if nat != null:
		return nat.call("step_positions_batch", positions, velocities, dt)
	var count := mini(positions.size(), velocities.size())
	var out := PackedVector2Array()
	out.resize(count)
	for i in count:
		out[i] = positions[i] + velocities[i] * dt
	return out
