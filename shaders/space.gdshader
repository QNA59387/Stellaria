shader_type canvas_item;
// Backdrop (user direction 2026-10-14): dark navy space, a few nebula masses with inner
// structure in violet, magenta and blue, fine stars of mixed brightness, and a warm star
// whose disc sits mostly outside the upper right corner. The nebula is kept darker behind the
// ship (`focus`) and the whole picture dims a little when the field is crowded (`crowd`).

uniform float time = 0.0;
uniform float crowd = 0.0;
uniform vec2 focus = vec2(640.0, 400.0);
uniform vec2 star = vec2(1350.0, -95.0);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float total = 0.0;
	float weight = 0.5;
	for (int i = 0; i < 5; i++) {
		total += weight * value_noise(p);
		p = p * 2.03 + vec2(17.0, 9.0);
		weight *= 0.5;
	}
	return total;
}

void fragment() {
	vec2 pixel = UV * vec2(1280.0, 720.0);
	vec2 p = pixel / 720.0;
	vec2 drift = vec2(time * 0.0040, time * 0.0015);
	vec3 space = vec3(0.016, 0.020, 0.070);

	// Nebula: warped noise, of which only the upper part shows, so most of the screen stays dark.
	vec2 q = p * 1.30 + drift;
	vec2 warp = vec2(fbm(q + vec2(3.1, 7.7)), fbm(q + vec2(8.3, 2.8)));
	float mass = smoothstep(0.43, 0.72, fbm(q * 1.10 + warp * 1.70));
	float wisps = smoothstep(0.30, 0.85, fbm(q * 2.60 - warp * 1.20 + 5.0));
	float density = mass * (0.45 + 0.55 * wisps);
	float tint = fbm(p * 0.75 + vec2(11.0, 4.0) + drift * 0.5);
	vec3 nebula = mix(vec3(0.13, 0.22, 0.80), vec3(0.44, 0.17, 0.78), smoothstep(0.36, 0.52, tint));
	nebula = mix(nebula, vec3(0.78, 0.15, 0.56), smoothstep(0.54, 0.70, tint));
	nebula = mix(nebula, vec3(0.15, 0.42, 0.82), smoothstep(0.32, 0.20, tint));
	// Quieter behind the ship.
	float calm = smoothstep(300.0, 70.0, length(pixel - focus));
	density *= 1.0 - 0.65 * calm;
	vec3 colour = space + vec3(0.020, 0.014, 0.055) * fbm(p * 0.9 + 3.0);
	colour += nebula * density * 0.62;
	colour += nebula * pow(density, 3.0) * 0.45;

	// Stars: two sparse layers of cells, most of them faint, a few bright.
	for (int layer = 0; layer < 2; layer++) {
		float cells = 20.0 + float(layer) * 17.0;
		vec2 grid = p * cells + float(layer) * 13.7 + vec2(time * 0.0006 * float(layer + 1), 0.0);
		vec2 id = floor(grid);
		float chance = hash(id + float(layer) * 7.0);
		if (chance > 0.84) {
			vec2 offset = (vec2(hash(id + 1.3), hash(id + 2.7)) - 0.5) * 0.7;
			float power = (chance - 0.84) / 0.16;
			float spot = smoothstep(0.07 + 0.06 * power, 0.0, length(fract(grid) - 0.5 - offset));
			colour += mix(vec3(0.70, 0.80, 1.0), vec3(1.0, 0.80, 0.95), hash(id + 5.1)) * spot * (0.10 + 0.70 * power * power * power);
		}
	}

	// The star: a wide low halo and the visible part of its disc.
	float from_star = length(pixel - star);
	float outside = max(from_star - 150.0, 0.0);
	colour += vec3(1.0, 0.40, 0.30) * exp(-outside / 150.0) * 0.55;
	colour += vec3(0.85, 0.22, 0.52) * exp(-outside / 420.0) * 0.16;
	vec3 disc = mix(vec3(1.0, 0.66, 0.32), vec3(0.98, 0.38, 0.34), smoothstep(40.0, 150.0, from_star));
	colour = mix(colour, disc, smoothstep(151.5, 148.5, from_star));

	colour *= 1.0 - 0.18 * clamp(crowd, 0.0, 1.0);
	COLOR = vec4(colour, 1.0);
}
