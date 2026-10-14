shader_type canvas_item;
// Dramatic directional light for meteors (user brief 2026-10-14, third version).
// The mesh comes from scripts/ui/meteor_shapes.gd: COLOR.rgb is the meteor's own colour
// (already darker in crater floors), UV is the x and y of the direction that point of the
// surface faces, turned with the meteor. The star is in the upper right for every meteor.

// Direction to the star: up and to the right on screen, and toward the viewer.
uniform vec3 star_direction = vec3(0.60, -0.60, 0.53);
uniform vec3 star_colour : source_color = vec3(1.0, 0.65, 0.79);
// Weak fill from the opposite side, from the nebula.
uniform vec3 fill_colour : source_color = vec3(0.61, 0.22, 0.86);
uniform vec3 night : source_color = vec3(0.035, 0.03, 0.13);
// 0 shows only the base colour and form, 1 the full light (for the comparison sheet).
uniform float light : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec3 base = COLOR.rgb;
	float up = sqrt(max(0.0, 1.0 - dot(UV, UV)));
	vec3 normal = normalize(vec3(UV, up));
	float facing = dot(normal, normalize(star_direction));

	// Shadow keeps the meteor's hue but drops to plum and indigo; the lit end takes the star's peach.
	float pigment = max(max(base.r, base.g), base.b);
	float mint = smoothstep(0.06, 0.20, base.g - max(base.r, base.b));
	// User direction 2026-10-14: brighter and more saturated; shadows go to magenta and
	// violet instead of sinking into navy.
	vec3 deep = mix(base * vec3(0.42, 0.24, 0.66), vec3(0.42, 0.10, 0.52) * pigment, 0.40);
	vec3 dusk = mix(base * 0.80, vec3(0.78, 0.26, 0.86) * pigment, 0.30);
	vec3 bright = mix(base * 1.28, star_colour * pigment, 0.30);
	vec3 glint = mix(base, vec3(1.0, 0.90, 0.97) * pigment, 0.70) * 1.30;
	vec3 colour = mix(deep, dusk, smoothstep(-0.32, 0.20, facing));
	colour = mix(colour, base, smoothstep(0.20, 0.64, facing));
	colour = mix(colour, bright, smoothstep(0.52, 0.88, facing));
	colour = mix(colour, glint, smoothstep(0.83, 1.0, facing) * 0.78);
	// Fill light on what faces away from the star.
	float back = max(dot(normal, normalize(vec3(-0.62, 0.62, 0.30))), 0.0);
	colour += fill_colour * back * back * pigment * 0.22;
	// A violet-magenta grazing reflection on the lower-right bevel complements
	// the warm stellar key. It fades on front-facing planes and inside hollows.
	float grazing = pow(1.0 - up, 1.5);
	float bounce = max(dot(normal.xy, normalize(vec2(0.70, 0.72))), 0.0);
	colour += vec3(0.94, 0.10, 0.54) * grazing * bounce * pigment * 0.95 * (1.0 - 0.7 * mint);
	float reflected_edge = smoothstep(0.66, 0.90, length(UV)) * smoothstep(0.18, 0.78, dot(UV, normalize(vec2(0.70, 0.72))));
	colour = mix(colour, vec3(0.83, 0.10, 0.57) * pigment, reflected_edge * 0.56 * (1.0 - mint));
	// Reflected starlight (user direction 2026-10-14): a hot glint where a face mirrors the star
	// toward the viewer, plus a warm sheen on edges that turn to the star.
	vec3 halfway = normalize(normalize(star_direction) + vec3(0.0, 0.0, 1.0));
	float mirror = max(dot(normal, halfway), 0.0);
	vec3 shine = mix(star_colour, vec3(1.0, 0.95, 0.90), 0.5);
	colour += shine * (pow(mirror, 90.0) * 0.75 + pow(mirror, 12.0) * 0.10);
	colour += star_colour * smoothstep(0.55, 0.92, length(UV)) * max(facing, 0.0) * 0.45;
	// Clear, saturated colour: push each pixel away from its own grey.
	float grey = dot(colour, vec3(0.30, 0.55, 0.15));
	colour = max(mix(vec3(grey), colour, 1.30), vec3(0.0));
	// Small meteors must stay clearly mint: pull their colour back toward the base hue.
	colour = mix(colour, max(colour, base * 1.10), mint * 0.55);

	COLOR = vec4(mix(base, colour, light), 1.0);
}
