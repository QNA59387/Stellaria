shader_type canvas_item;
// Dramatic directional light for meteors (user brief 2026-10-14, third version).
// The mesh comes from scripts/ui/meteor_shapes.gd: COLOR.rgb is the meteor's own colour
// (already darker in crater floors), UV is the x and y of the direction that point of the
// surface faces, turned with the meteor. The star is in the upper right for every meteor.

// Direction to the star: up and to the right on screen, and toward the viewer.
uniform vec3 star_direction = vec3(0.60, -0.60, 0.53);
uniform vec3 star_colour : source_color = vec3(1.0, 0.80, 0.66);
// Weak fill from the opposite side, from the nebula.
uniform vec3 fill_colour : source_color = vec3(0.62, 0.30, 0.78);
uniform vec3 night : source_color = vec3(0.035, 0.03, 0.13);
// 0 shows only the base colour and form, 1 the full light (for the comparison sheet).
uniform float light : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec3 base = COLOR.rgb;
	float up = sqrt(max(0.0, 1.0 - dot(UV, UV)));
	vec3 normal = normalize(vec3(UV, up));
	float facing = dot(normal, normalize(star_direction));

	// Shadow keeps the meteor's hue but drops to plum and indigo; the lit end takes the star's peach.
	vec3 deep = mix(base * vec3(0.16, 0.10, 0.38), night, 0.55);
	vec3 dusk = base * vec3(0.42, 0.30, 0.74);
	vec3 bright = mix(base * 1.08, star_colour, 0.30);
	vec3 glint = mix(base, star_colour, 0.70) * 1.08;
	vec3 colour = mix(deep, dusk, smoothstep(-0.30, 0.12, facing));
	colour = mix(colour, base, smoothstep(0.12, 0.50, facing));
	colour = mix(colour, bright, smoothstep(0.56, 0.86, facing));
	colour = mix(colour, glint, smoothstep(0.90, 1.0, facing) * 0.60);
	// Fill light on what faces away from the star.
	float back = max(dot(normal, normalize(vec3(-0.62, 0.62, 0.30))), 0.0);
	colour += fill_colour * back * back * 0.16;

	COLOR = vec4(mix(base, colour, light), 1.0);
}
