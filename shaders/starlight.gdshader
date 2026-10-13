shader_type canvas_item;
// A weak warm tint from the star in the upper right, laid over meteors whose light, base and
// shadow faces are already painted by scripts/ui/meteor_shapes.gd. It mixes with the meteor's
// own colour and never replaces it. UV is the place inside the meteor in units of its radius.

uniform vec2 light_direction = vec2(0.7071, -0.7071);
uniform vec3 star_colour : source_color = vec3(1.0, 0.78, 0.64);
// Share of the star colour mixed in where a meteor faces the star most (brief: 0.08 to 0.14).
uniform float strength : hint_range(0.0, 0.3) = 0.12;
// 0 switches the tint off, for comparing with the plain design.
uniform float enabled : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	float toward = smoothstep(-0.15, 1.0, dot(UV, light_direction));
	COLOR = vec4(mix(COLOR.rgb, star_colour, strength * toward * enabled), 1.0);
}
