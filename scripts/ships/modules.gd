extends RefCounted
## Every ship's own rules live in its module (scripts/ships/<id>.gd, extending ShipModule). P3-01 (2026-12-13) moved the original
## six in as well, with no change of behaviour (tests/ship_snapshot_test.gd): their guns, traits and rams still run in RunState /
## ShipKits / Ultimates, but which ship has which rule is now read from the module's KIT table (kit()), and the bodies that belong to
## one ship (the flame's ignition, the lance's growth, 분열, the ultimates) are module hooks. Code outside scripts/ships never asks
## which ship flies (tests/ship_branch_lint_test.gd).

const SCRIPTS := {
	"orion": preload("res://scripts/ships/orion.gd"),
	"flare": preload("res://scripts/ships/flare.gd"),
	"splitter": preload("res://scripts/ships/splitter.gd"),
	"titan": preload("res://scripts/ships/titan.gd"),
	"swift": preload("res://scripts/ships/swift.gd"),
	"piercer": preload("res://scripts/ships/piercer.gd"),
	"swarm": preload("res://scripts/ships/swarm.gd"),
	"lumen": preload("res://scripts/ships/lumen.gd"),
	"mirror": preload("res://scripts/ships/mirror.gd"),
	"reaper": preload("res://scripts/ships/reaper.gd"),
	"oracle": preload("res://scripts/ships/oracle.gd"),
	"phantom": preload("res://scripts/ships/phantom.gd"),
	"graviton": preload("res://scripts/ships/graviton.gd"),
	"spectre": preload("res://scripts/ships/spectre.gd"),
	"nova_core": preload("res://scripts/ships/nova_core.gd"),
	"valkyrie": preload("res://scripts/ships/valkyrie.gd"),
	"eclipse": preload("res://scripts/ships/eclipse.gd"),
	"bastion": preload("res://scripts/ships/bastion.gd"),
	"virus": preload("res://scripts/ships/virus.gd"),
	"chronos": preload("res://scripts/ships/chronos.gd"),
	"colossus": preload("res://scripts/ships/colossus.gd"),
	"seraphim": preload("res://scripts/ships/seraphim.gd"),
	"venom": preload("res://scripts/ships/venom.gd"),
	"flasker": preload("res://scripts/ships/flasker.gd"),
}

## The module for `ship_id`, or null for no ship (the empty id: plain stats in headless tests).
static func make(s: RefCounted, ship_id: String) -> RefCounted:
	var script: GDScript = SCRIPTS.get(ship_id)
	return script.new(s) if script != null else null

static var _kits := {}

## The ship's KIT table: the traits the shared code reads (flame_gun, focus, storm ...; each module documents its own). Empty for
## a ship without one and for no ship. Read once per ship, then kept.
static func kit(ship_id: String) -> Dictionary:
	if _kits.has(ship_id): return _kits[ship_id]
	var script: GDScript = SCRIPTS.get(ship_id)
	var found: Dictionary = script.get_script_constant_map().get("KIT", {}) if script != null else {}
	_kits[ship_id] = found
	return found
