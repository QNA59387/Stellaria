extends Node2D
## The aiming point, as in the source game (main.py on_draw, restored 2026-10-20 at the user's
## request): the system cursor is hidden and a small red pointer is drawn at the mouse -- the four
## corners of a 20 px square (arms of 6 px, 2 px wide) and a centre dot, colour (255, 72, 86). The
## source draws it last in every state, so here it lives on its own canvas layer above every panel
## and shows during play, pause, the card choice and the end screen alike; only one pointer is ever
## visible. It follows the mouse position, not the target or the aim direction (as in the source).
## Leaving the run scene gives the system cursor back.

const COLOUR := Color8(255, 72, 86)
## [corner x, corner y, arm x, arm y] for the eight strokes, from the source (y flipped for Godot).
const STROKES := [[-10, -10, 6, 0], [-10, -10, 0, 6], [10, -10, -6, 0], [10, -10, 0, 6], [-10, 10, 6, 0], [-10, 10, 0, -6], [10, 10, -6, 0], [10, 10, 0, -6]]

var run # the run scene (scripts/core/run.gd)

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(_dt: float) -> void:
	# Every state of the run shows it; keep the system pointer hidden (a panel or focus change must not bring it back).
	if Input.mouse_mode != Input.MOUSE_MODE_HIDDEN: Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	position = get_viewport().get_mouse_position() # the picture never changes: moving the node is enough (no redraw, 2026-10-23)

func _draw() -> void:
	for stroke: Array in STROKES:
		var corner := Vector2(float(stroke[0]), float(stroke[1]))
		draw_line(corner, corner + Vector2(float(stroke[2]), float(stroke[3])), COLOUR, 2.0)
	draw_circle(Vector2.ZERO, 1.5, COLOUR, true, -1.0, false)
