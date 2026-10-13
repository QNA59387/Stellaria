shader_type canvas_item;
// Per-pixel light for meteors (user direction 2026-10-14). The mesh comes from
// scripts/ui/visuals.gd rock_mesh(): COLOR.rgb is the meteor's own colour, COLOR.a is how
// close a point is to the outline (1 on the edge), UV carries the surface normal's x and y.
// Every meteor is lit from the star outside the upper right corner of the play field.

uniform vec2 star = vec2(1350.0, -95.0);
uniform vec3 warm : source_color = vec3(1.0, 0.80, 0.62);
uniform vec3 night : source_color = vec3(0.045, 0.035, 0.16);

varying vec2 world;

void vertex() {
	world = VERTEX;
}

void fragment() {
	vec3 base = COLOR.rgb;
	float edge = COLOR.a;
	float height = sqrt(max(0.0, 1.0 - dot(UV, UV)));
	vec3 normal = normalize(vec3(UV, height));
	vec2 to_star = star - world;
	float reach = length(to_star);
	vec2 toward = to_star / max(reach, 1.0);
	// The star stands low over the plane of the screen, so faces turned to it catch the light
	// and faces turned away fall into shadow.
	vec3 light = normalize(vec3(toward * 0.84, 0.54));
	float facing = dot(normal, light);
	float lit = smoothstep(-0.50, 0.92, facing);
	// Meteors nearer the star are lit a little more.
	lit = clamp(lit + 0.10 * clamp(1.0 - reach / 1700.0, 0.0, 1.0), 0.0, 1.0);

	// Shadow keeps the meteor's hue but moves toward violet and then the navy of space.
	vec3 dusk = base * vec3(0.60, 0.46, 0.92);
	vec3 deep = mix(base * vec3(0.34, 0.24, 0.66), night, 0.38);
	vec3 body = base * 0.90;
	vec3 bright = mix(base, vec3(1.0), 0.14) * mix(vec3(1.0), warm, 0.24);
	vec3 colour = mix(deep, dusk, smoothstep(0.0, 0.30, lit));
	colour = mix(colour, body, smoothstep(0.26, 0.56, lit));
	colour = mix(colour, bright, smoothstep(0.70, 1.0, lit));
	// A soft glint where a face looks straight at the star.
	colour += warm * pow(max(facing, 0.0), 7.0) * 0.16;

	// Rim: a glowing warm band on the outline that faces the star, a dark band on the far side.
	float side = dot(normalize(UV + vec2(0.0001)), toward);
	float band = smoothstep(0.62, 1.0, edge);
	float glow_side = smoothstep(0.05, 0.85, side);
	colour += warm * band * glow_side * 0.30;
	colour += warm * smoothstep(0.86, 1.0, edge) * glow_side * 0.75;
	colour = mix(colour, night, band * smoothstep(-0.05, -0.75, side) * 0.70);

	COLOR = vec4(colour, 1.0);
}
