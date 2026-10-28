extends "res://scripts/combat/world.gd"
## Runtime-loaded after App registration; isolates flame appearance from gameplay.
func _ready() -> void: pass
func _process(_dt: float) -> void: pass
func _draw() -> void: _draw_flame_area()
