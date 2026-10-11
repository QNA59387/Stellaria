extends RefCounted
## Minimal port of Arcade gem merging and normal chest reveal states.
## Special (tier 7) chests skip this reveal/confirm flow; see RunState.apply_special.
const MERGE_INTERVAL := 1.0
const MERGE_DURATION := 1.4
const CELL_SIZE := 130.0
const MIN_CLUSTER := 6
const MAX_MERGES := 4
const CHEST_CONFIRM_TIME := 1.55

static func tick_merges(s: RefCounted, dt: float) -> void:
	for merge: Dictionary in s.gem_merges.duplicate():
		merge.age += dt
		var progress: float = minf(1.0, pow(float(merge.age) / MERGE_DURATION, 2.6))
		for orb: Dictionary in merge.orbs:
			orb.pos = orb.from.lerp(merge.pos, progress)
		if progress >= 1.0:
			s.gems.append({"pos":merge.pos,"value":merge.value,"velocity":Vector2.ZERO,"attract":0.0})
			s.gem_merges.erase(merge)
	s.gem_merge_timer -= dt
	if s.gem_merge_timer > 0: return
	s.gem_merge_timer = MERGE_INTERVAL
	var cells: Dictionary = {}
	var attraction_radius: float = 140.0 * (1.0 + s.stat("magnet"))
	for gem: Dictionary in s.gems:
		if float(gem.get("attract",0)) > 0 or s.player.distance_to(gem.pos) <= attraction_radius: continue
		var key := Vector2i(floori(gem.pos.x/CELL_SIZE),floori(gem.pos.y/CELL_SIZE))
		if not cells.has(key): cells[key] = []
		cells[key].append(gem)
	var reserved: Array[Dictionary] = []
	for group: Array in cells.values():
		if group.size() < MIN_CLUSTER or s.gem_merges.size() >= MAX_MERGES: continue
		var center := Vector2.ZERO
		var value := 0.0
		var orbs: Array[Dictionary] = []
		for gem: Dictionary in group:
			center += gem.pos
			value += float(gem.value)
			orbs.append({"pos":gem.pos,"from":gem.pos,"value":gem.value})
			reserved.append(gem)
		center /= group.size()
		s.gem_merges.append({"pos":center,"age":0.0,"value":value,"orbs":orbs})
	for gem: Dictionary in reserved: s.gems.erase(gem)

static func tick_chest_reveal(s: RefCounted, dt: float) -> void:
	if s.chest_choices and not s.special_draw and s.chest_selected >= 0:
		s.chest_reveal_timer = minf(3.0, s.chest_reveal_timer + dt)

static func chest_ready(s: RefCounted) -> bool:
	return s.chest_choices and not s.special_draw and s.chest_selected >= 0 and s.chest_reveal_timer >= CHEST_CONFIRM_TIME
