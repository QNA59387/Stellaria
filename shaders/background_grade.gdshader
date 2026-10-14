shader_type canvas_item;
render_mode unshaded;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
void fragment() {
	vec4 original = texture(TEXTURE, UV);
	vec2 step_uv = TEXTURE_PIXEL_SIZE * 2.0;
	vec3 soft = original.rgb * 0.40;
	soft += texture(TEXTURE, UV + vec2(step_uv.x, 0.0)).rgb * 0.15;
	soft += texture(TEXTURE, UV - vec2(step_uv.x, 0.0)).rgb * 0.15;
	soft += texture(TEXTURE, UV + vec2(0.0, step_uv.y)).rgb * 0.15;
	soft += texture(TEXTURE, UV - vec2(0.0, step_uv.y)).rgb * 0.15;
	float grey = dot(soft, vec3(0.2126, 0.7152, 0.0722));
	vec3 graded = mix(vec3(grey), soft, 0.78) * 0.72;
	// Preserve the warm upper-right star and its glow; never grade foreground/UI.
	float warm = smoothstep(0.02, 0.20, original.r - original.b);
	float star_zone = smoothstep(0.62, 0.85, UV.x) * (1.0 - smoothstep(0.10, 0.40, UV.y));
	float preserve = warm * star_zone;
	COLOR = vec4(mix(original.rgb, graded, strength * (1.0 - preserve)), original.a);
}
