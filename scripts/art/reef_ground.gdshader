shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Black reef: hexagonal basalt pavement on the flats, folded rock on the walls, weed in the damp hollows.
uniform vec3 stone : source_color = vec3(0.30, 0.34, 0.42);
uniform vec3 stone_dark : source_color = vec3(0.17, 0.20, 0.28);
uniform vec3 stone_pale : source_color = vec3(0.45, 0.50, 0.57);
uniform vec3 weed : source_color = vec3(0.27, 0.42, 0.40);
uniform vec3 shore : source_color = vec3(0.50, 0.53, 0.57);
uniform float tile = 1.25;
varying vec3 wp;
varying vec3 wn;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// Cell centre in xy, distance to the seam in z.
vec3 hexes(vec2 p) {
	const vec2 s = vec2(1.0, 1.7320508);
	vec2 a = mod(p, s) - s * 0.5;
	vec2 b = mod(p - s * 0.5, s) - s * 0.5;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	vec2 q = abs(g);
	return vec3(p - g, 0.5 - max(dot(q, s * 0.5), q.x));
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

void fragment() {
	float up = normalize(wn).y;
	float far = smoothstep(26.0, 80.0, length(VERTEX));
	vec2 bent = wp.xz / tile + (vec2(noise(wp.xz * 0.35), noise(wp.zx * 0.35 + 7.0)) - 0.5) * 0.7;
	vec3 h = hexes(bent);
	float pick = hash(floor(h.xy * 7.0 + 0.5));
	float seam = smoothstep(0.015, 0.07, h.z);
	float big = noise(wp.xz * 0.05);
	vec3 flat_col = mix(stone_dark, stone, mix(pick, 0.5, far) * 0.9 + big * 0.25);
	flat_col = mix(flat_col, stone_pale, step(0.9, pick) * 0.6 * (1.0 - far));
	flat_col *= mix(mix(0.55, 1.0, seam), 0.94, far);
	float damp = smoothstep(0.52, 0.72, noise(wp.xz * 0.11 + 3.0) * 0.7 + noise(wp.xz * 0.9) * 0.3);
	flat_col = mix(flat_col, weed * (0.75 + 0.4 * noise(wp.xz * 2.7)), damp * smoothstep(0.9, 2.2, wp.y) * (1.0 - smoothstep(5.0, 9.0, wp.y)) * 0.85);
	float band = noise(vec2(wp.y * 0.9 + noise(wp.xz * 0.21) * 2.4, (wp.x - wp.z) * 0.12));
	vec3 wall = mix(stone_dark * 0.85, stone, band * band * 1.3);
	wall = mix(wall, stone_pale, smoothstep(0.78, 0.84, band) * 0.35);
	vec3 col = mix(wall, flat_col, smoothstep(0.70, 0.84, up));
	float edge = wp.y + big * 0.7 + (noise(wp.xz * 0.8) - 0.5) * 0.5;
	col = mix(mix(shore, stone, noise(wp.xz * 2.1) * 0.7), col, smoothstep(0.55, 1.25, edge));
	float wet = 1.0 - smoothstep(-0.1, 0.45, wp.y);
	col *= mix(1.0, 0.6, wet);
	ALBEDO = col;
	SPECULAR = 0.25;
	ROUGHNESS = mix(mix(0.86, 0.5, step(0.6, pick) * smoothstep(0.7, 0.84, up)), 0.45, wet);
}
