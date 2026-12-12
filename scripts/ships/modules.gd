extends RefCounted
## The ships whose rules live in their own module (scripts/ships/<id>.gd, extending ShipModule). The original six keep theirs in
## ship_kits.gd, start_upgrades.gd and ultimates.gd; 스위프트's perks are in scripts/ships/swift.gd (static helpers).

const SCRIPTS := {
	"flare": preload("res://scripts/ships/flare.gd"), # the original ship: its own perks only (the flame stays in RunState)
	"splitter": preload("res://scripts/ships/splitter.gd"), # the original ship: its own perks only
	"titan": preload("res://scripts/ships/titan.gd"), # the original ship: its own perks only (the shotgun, rams and 철벽 요새 stay put)
	"piercer": preload("res://scripts/ships/piercer.gd"), # the original ship: its own perks only (the lance and its trait stay put)
	"swarm": preload("res://scripts/ships/swarm.gd"),
	"lumen": preload("res://scripts/ships/lumen.gd"),
	"mirror": preload("res://scripts/ships/mirror.gd"),
	"reaper": preload("res://scripts/ships/reaper.gd"),
	"oracle": preload("res://scripts/ships/oracle.gd"),
	"phantom": preload("res://scripts/ships/phantom.gd"),
	"graviton": preload("res://scripts/ships/graviton.gd"),
	"spectre": preload("res://scripts/ships/spectre.gd"),
}

## The module for `ship_id`, or null for a ship without one.
static func make(s: RefCounted, ship_id: String) -> RefCounted:
	var script: GDScript = SCRIPTS.get(ship_id)
	return script.new(s) if script != null else null
