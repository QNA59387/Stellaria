extends Node2D
## The aiming point, as in the source game (main.py on_draw, restored 2026-10-20 at the user's
## request): the system cursor is hidden and a hollow aiming reticle is drawn at the mouse. Its
## dark outer stroke stays precise while the thin inner stroke selects one stable contrasting
## accent from the screen below it, so it remains visible over red enemies and crowded effects. The
## source draws it last in every state, so here it lives on its own canvas layer above every panel
## and shows during play, pause, the card choice and the end screen alike; only one pointer is ever
## visible. It follows the mouse position, not the target or the aim direction (as in the source).
## Leaving the run scene gives the system cursor back.

const STROKES := [[-13, -13, 8, 0], [-13, -13, 0, 8], [13, -13, -8, 0], [13, -13, 0, 8], [-13, 13, 8, 0], [-13, 13, 0, -8], [13, 13, -8, 0], [13, 13, 0, -8]] # 2026-10-28: larger

const CONTRAST_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform vec2 sample_uv = vec2(0.5);
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * 5.0;
	vec3 bg = texture(screen_texture, sample_uv).rgb;
	bg += texture(screen_texture, sample_uv + vec2(px.x, 0.0)).rgb;
	bg += texture(screen_texture, sample_uv - vec2(px.x, 0.0)).rgb;
	bg += texture(screen_texture, sample_uv + vec2(0.0, px.y)).rgb;
	bg += texture(screen_texture, sample_uv - vec2(0.0, px.y)).rgb;
	bg *= 0.2;
	// 2026-10-28 (user: the colour jumped between a few fixed ones): a continuous complementary hue -- red gives cyan, green
	// magenta, blue amber, and every colour between them its own in-between -- blended toward amber as the background loses
	// colour, so the corners glide through intermediate colours instead of switching.
	float hi = max(bg.r, max(bg.g, bg.b));
	float lo = min(bg.r, min(bg.g, bg.b));
	float chroma = hi - lo;
	float hue = 0.0;
	if (chroma > 0.0001) {
		if (hi == bg.r) hue = mod((bg.g - bg.b) / chroma, 6.0);
		else if (hi == bg.g) hue = (bg.b - bg.r) / chroma + 2.0;
		else hue = (bg.r - bg.g) / chroma + 4.0;
		hue /= 6.0;
	}
	float h = fract(hue + 0.5);
	vec3 complement = clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
	complement = mix(vec3(1.0), complement, 0.85); // bright, a little pastel so it reads on dark and light alike
	vec3 accent = mix(vec3(1.00, 0.78, 0.18), complement, smoothstep(0.08, 0.35, chroma));
	// Red input is the adaptive corner accent; green input is the fixed-colour centre dot (2026-10-28 user request:
	// only the corners change colour, no outline).
	// Black input is the dark outline (2026-10-28 user request: a clear outline again).
	vec3 result = COLOR.g > 0.5 ? vec3(1.0) : (COLOR.r > 0.5 ? accent : vec3(0.02, 0.02, 0.06));
	COLOR = vec4(result, COLOR.a);
}
"""

var run # the run scene (scripts/core/run.gd)

func _ready() -> void:
	var shader := Shader.new()
	shader.code = CONTRAST_SHADER
	var shader_material := ShaderMaterial.new()
	shader_material.shader = shader
	material = shader_material
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(_dt: float) -> void:
	# Every state of the run shows it; keep the system pointer hidden (a panel or focus change must not bring it back).
	if Input.mouse_mode != Input.MOUSE_MODE_HIDDEN: Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	position = get_viewport().get_mouse_position()
	var viewport_size := get_viewport_rect().size
	if viewport_size.x > 0.0 and viewport_size.y > 0.0:
		(material as ShaderMaterial).set_shader_parameter("sample_uv", position / viewport_size)

func _draw() -> void:
	# Every outline first, then every colour stroke: where two arms meet, the second arm's outline no longer cuts into the first
	# arm's colour (2026-10-28 user report).
	for stroke: Array in STROKES:
		var corner := Vector2(float(stroke[0]), float(stroke[1]))
		var tip := corner + Vector2(float(stroke[2]), float(stroke[3]))
		var along := (tip - corner).normalized()
		draw_line(corner - along * 1.5, tip + along * 1.5, Color.BLACK, 5.5)
	draw_circle(Vector2.ZERO, 4.6, Color.BLACK, true, -1.0, false) # the centre dot's own outline: hard pixels, no soft edge (2026-10-28)
	for stroke: Array in STROKES:
		var corner := Vector2(float(stroke[0]), float(stroke[1]))
		draw_line(corner, corner + Vector2(float(stroke[2]), float(stroke[3])), Color.RED, 2.5)
	draw_circle(Vector2.ZERO, 2.6, Color.GREEN, true, -1.0, false)
