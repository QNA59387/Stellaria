extends RefCounted
## Damage indicators (user request 2026-10-16): numbers that pop, rise and fade with a squash-and-stretch hit, merge when the same
## enemy is struck again within a moment (the number bumps instead of piling up), and carry a character by kind:
##   ""       ordinary shot: white, pops
##   crit     gold, big, with a CRIT tag and a burst of rays
##   burn     small orange, merged into one number per enemy
##   shock    yellow, chain lightning
##   blast    red-orange, explosions
##   seeker   violet
##   frost    ice blue (freeze, shatter)
##   summon   mint (orbiting and drone hits)
##   execute  pink "처형!"
##   block    grey "막힘" (an ally shield or a boss shield took the shot)
## A killing blow adds a ring and flying shards. Pure model and drawing; the world owns one and feeds it from `state.damaged`.

const MAX := 56
const MERGE_WINDOW := 0.32

const LOOK := {
	"": {"fill": Color(1.0, 1.0, 1.0), "edge": Color(0.04, 0.12, 0.30), "pop": 0.9, "life": 0.85, "scale": 1.0},
	"crit": {"fill": Color(1.0, 0.86, 0.22), "edge": Color(0.55, 0.14, 0.0), "pop": 1.7, "life": 1.25, "scale": 1.4},
	"burn": {"fill": Color(1.0, 0.58, 0.20), "edge": Color(0.38, 0.06, 0.0), "pop": 0.4, "life": 0.7, "scale": 0.72},
	"shock": {"fill": Color(1.0, 0.96, 0.45), "edge": Color(0.30, 0.22, 0.0), "pop": 0.9, "life": 0.8, "scale": 0.9},
	"blast": {"fill": Color(1.0, 0.42, 0.30), "edge": Color(0.34, 0.03, 0.0), "pop": 1.1, "life": 0.9, "scale": 1.05},
	"seeker": {"fill": Color(0.84, 0.66, 1.0), "edge": Color(0.20, 0.04, 0.38), "pop": 0.9, "life": 0.8, "scale": 0.92},
	"execute": {"fill": Color(1.0, 0.45, 0.70), "edge": Color(0.36, 0.0, 0.16), "pop": 1.6, "life": 1.1, "scale": 1.3},
	"drain": {"fill": Color(0.82, 0.5, 1.0), "edge": Color(0.2, 0.0, 0.35), "pop": 0.6, "life": 0.7, "scale": 0.85},
	"frost": {"fill": Color(0.62, 0.92, 1.0), "edge": Color(0.02, 0.18, 0.40), "pop": 0.8, "life": 0.8, "scale": 0.9},
	"summon": {"fill": Color(0.55, 1.0, 0.82), "edge": Color(0.0, 0.26, 0.20), "pop": 0.5, "life": 0.7, "scale": 0.78},
	"block": {"fill": Color(0.72, 0.80, 0.90), "edge": Color(0.08, 0.12, 0.2), "pop": 0.5, "life": 0.55, "scale": 0.8},
	# A meteor thrown into the wall (2026-10-29): dark grey.
	"wall": {"fill": Color(0.30, 0.30, 0.34), "edge": Color(0.85, 0.85, 0.9), "pop": 1.3, "life": 1.0, "scale": 1.15},
	# Held hack damage (2026-10-29): the small drip in the hack colour, the release big.
	"hack_drip": {"fill": Color(0.86, 0.45, 1.0), "edge": Color(0.2, 0.05, 0.3), "pop": 1.0, "life": 0.6, "scale": 0.75},
	"hack_burst": {"fill": Color(0.95, 0.6, 1.0), "edge": Color(0.25, 0.0, 0.35), "pop": 1.6, "life": 1.2, "scale": 1.35},
	# Hits on the ship (2026-10-29): blue on the shield, red on health.
	"player_shield": {"fill": Color(0.45, 0.75, 1.0), "edge": Color(0.02, 0.08, 0.30), "pop": 1.1, "life": 0.95, "scale": 1.05},
	"player_hp": {"fill": Color(1.0, 0.32, 0.32), "edge": Color(0.30, 0.0, 0.02), "pop": 1.3, "life": 1.05, "scale": 1.15},
}

var numbers: Array[Dictionary] = []
var shards: Array[Dictionary] = []
var _seed := 1
## Tiny hits (damage over time arrives every frame) are collected per enemy and kind and shown once they add up to something readable.
var _carry := {}

func _noise() -> float:
	_seed = (_seed * 1103515245 + 12345) & 0x7fffffff
	return float(_seed % 10000) / 10000.0

static func format_amount(amount: float) -> String:
	if amount >= 1000000.0: return "%.1fM" % (amount / 1000000.0)
	if amount >= 10000.0: return "%dK" % int(amount / 1000.0)
	if amount >= 1000.0: return "%.1fK" % (amount / 1000.0)
	return "%d" % maxi(1, int(round(amount)))

## Feeds one hit. `lethal` marks the killing blow. Returns the number's record (merged or new), or {} when nothing is shown.
func add(at: Vector2, amount: float, tag: String, id: int, lethal: bool) -> Dictionary:
	if not LOOK.has(tag): tag = ""
	if tag not in ["execute", "block"]:
		var key := "%d:%s" % [id, tag]
		amount += float(_carry.get(key, 0.0))
		if amount < 0.5 and not lethal:
			_carry[key] = amount
			return {}
		_carry.erase(key)
		if amount < 0.5: return {}
	if tag not in ["crit", "execute"]:
		for n: Dictionary in numbers:
			if int(n.id) == id and n.tag == tag and float(n.age) < MERGE_WINDOW + (0.25 if tag == "burn" else 0.0):
				n.amount = float(n.amount) + amount
				n.pos = at + Vector2(n.get("offset", Vector2.ZERO)) # follows a moving target (a burning boss), 2026-10-23 fix
				n.age = minf(float(n.age), 0.04) # the number jumps again instead of a new one appearing
				n.bump = 0.45
				n.lethal = bool(n.lethal) or lethal
				return n
	var look: Dictionary = LOOK[tag]
	var size: float = clampf(15.0 + 5.0 * log(1.0 + amount / 7.0) / log(2.0), 15.0, 46.0) * float(look.scale)
	var offset := Vector2((_noise() - 0.5) * 22.0, -4.0 - _noise() * 6.0)
	var record := {"pos": at + offset, "offset": offset, "amount": amount, "tag": tag, "id": id, "age": 0.0,
		"life": float(look.life), "size": size, "drift": (_noise() - 0.5) * 38.0, "bump": 0.0, "lethal": lethal, "seed": _seed}
	numbers.append(record)
	if numbers.size() > MAX: numbers.pop_front()
	if lethal: _spawn_shards(at, tag == "crit")
	return record

func _spawn_shards(at: Vector2, big: bool) -> void:
	for k in (11 if big else 7):
		var angle := _noise() * TAU
		shards.append({"pos": at, "velocity": Vector2.from_angle(angle) * (90.0 + _noise() * 190.0) * (1.25 if big else 1.0), "age": 0.0, "life": 0.5 + _noise() * 0.3, "size": 1.6 + _noise() * 2.2})
	if shards.size() > 160: shards = shards.slice(shards.size() - 160)

func step(dt: float) -> void:
	for index in range(numbers.size() - 1, -1, -1):
		var n: Dictionary = numbers[index]
		n.age = float(n.age) + dt
		n.bump = maxf(0.0, float(n.bump) - dt * 3.2)
		if n.age >= n.life: numbers.remove_at(index)
	for index in range(shards.size() - 1, -1, -1):
		var shard: Dictionary = shards[index]
		shard.age = float(shard.age) + dt
		shard.velocity = shard.velocity * (1.0 - minf(1.0, dt * 3.0)) + Vector2(0, 340.0) * dt
		shard.pos += shard.velocity * dt
		if shard.age >= shard.life: shards.remove_at(index)

## The text shown for a record.
static func text_of(n: Dictionary) -> String:
	match String(n.tag):
		"execute": return "처형!"
		"block": return "막힘"
		_: return format_amount(float(n.amount))

func draw(canvas: CanvasItem, font: Font) -> void:
	for shard: Dictionary in shards:
		var fade := 1.0 - float(shard.age) / float(shard.life)
		canvas.draw_circle(shard.pos, float(shard.size) * fade + 0.4, Color(1.0, 0.9, 0.6, 0.9 * fade))
	for n: Dictionary in numbers:
		var look: Dictionary = LOOK[n.tag]
		var t: float = n.age
		var k: float = t / float(n.life)
		var rise := 36.0 * (1.0 - pow(1.0 - minf(1.0, t / 0.6), 3.0))
		var at: Vector2 = n.pos + Vector2(float(n.drift) * minf(t, 0.6), -rise)
		var alpha := 1.0 if k < 0.62 else 1.0 - (k - 0.62) / 0.38
		var pop: float = 1.0 + float(look.pop) * exp(-t * 14.0) + float(n.bump) * 0.5
		var squash: float = 1.0 + 0.35 * exp(-t * 22.0) * float(look.pop) # a quick vertical stretch on impact
		var fill: Color = look.fill
		var edge: Color = look.edge
		fill.a = alpha
		edge.a = alpha
		var text := text_of(n)
		var size := int(n.size)
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		# Burst decorations of the strong kinds.
		if n.tag == "crit" and t < 0.32:
			var spread := t / 0.32
			for ray in 10:
				var angle := float(ray) * TAU / 10.0 + float(n.seed % 7)
				canvas.draw_line(at + Vector2.from_angle(angle) * (14.0 + 30.0 * spread), at + Vector2.from_angle(angle) * (22.0 + 62.0 * spread), Color(1.0, 0.9, 0.4, 0.9 * (1.0 - spread)), 3.0 * (1.0 - spread) + 0.8, false)
			canvas.draw_arc(at, 12.0 + 54.0 * spread, 0.0, TAU, 28, Color(1.0, 0.75, 0.2, 0.8 * (1.0 - spread)), 3.0 * (1.0 - spread) + 1.0, false)
		if n.lethal and t < 0.4:
			var ring := t / 0.4
			canvas.draw_arc(at + Vector2(0, 6), 10.0 + 46.0 * ring, 0.0, TAU, 28, Color(fill.r, fill.g, fill.b, 0.8 * (1.0 - ring)), 2.5 * (1.0 - ring) + 0.8, false)
		canvas.draw_set_transform(at, 0.0, Vector2(pop, pop * squash))
		var origin := Vector2(-width * 0.5, size * 0.36)
		if n.tag == "crit":
			canvas.draw_string(font, Vector2(-16.0, -size * 0.78), "CRIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.95, 0.6, alpha))
		canvas.draw_string_outline(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, edge)
		canvas.draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, fill)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
