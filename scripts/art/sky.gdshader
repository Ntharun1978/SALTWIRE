shader_type sky;
render_mode use_half_res_pass;
// Painted gradient with heaped cumulus near the horizon.
uniform vec3 top : source_color;
uniform vec3 middle : source_color;
uniform vec3 low : source_color;
uniform vec3 sun : source_color;
uniform float drift = 1.0;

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

float fbm(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.1 + 3.7) * 0.27 + noise(p * 4.3 + 1.2) * 0.15 + noise(p * 8.9) * 0.08;
}

void sky() {
	float y = max(EYEDIR.y, 0.0);
	vec3 col = mix(low, middle, smoothstep(0.0, 0.22, y));
	col = mix(col, top, smoothstep(0.15, 0.75, y));
	float a = atan(EYEDIR.x, EYEDIR.z);
	if (AT_CUBEMAP_PASS) {
		COLOR = col;
	} else {
		vec2 p = vec2(a * 3.2 + TIME * 0.004 * drift, y * 7.0);
		float base = noise(vec2(a * 2.4 + 5.0, 1.5)) * 0.30 + 0.06;
		float puff = fbm(p * vec2(1.6, 1.5));
		float cover = smoothstep(0.0, 0.10, puff * 0.62 + base - y * 1.25 - 0.18) * smoothstep(0.0, 0.05, y);
		float lit = smoothstep(0.25, 0.75, fbm(p * vec2(1.6, 1.5) + vec2(0.10, -0.16)) - puff + 0.5);
		vec3 cloud = mix(vec3(0.63, 0.74, 0.76), vec3(1.0, 0.96, 0.88), lit);
		col = mix(col, cloud, cover * 0.92);
		float wisp = smoothstep(0.55, 0.8, fbm(vec2(EYEDIR.x, EYEDIR.z) / (y + 0.25) * 1.6 + TIME * 0.003 * drift)) * smoothstep(0.25, 0.5, y);
		col = mix(col, vec3(1.0), wisp * 0.4);
		float s = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		col += sun * (pow(s, 900.0) * 1.2 + pow(s, 14.0) * 0.18);
		COLOR = col;
	}
}
