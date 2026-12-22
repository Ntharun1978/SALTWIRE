shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;
// Bellwake's night, drawn on a dome in front of the ordinary sky, so it can fall and lift by itself.
uniform float night = 0.0;
uniform float calm = 0.0;
uniform vec3 low : source_color = vec3(0.42, 0.40, 0.58);
uniform vec3 mid : source_color = vec3(0.12, 0.23, 0.35);
uniform vec3 high : source_color = vec3(0.05, 0.10, 0.18);
uniform vec3 moon_dir = vec3(-0.52, 0.42, -0.74);
varying vec3 dir;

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

float around(float turns, float y, float n) {
	// Noise that closes on itself after `n` cells, so the sky has no seam.
	float x = turns * n;
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(noise(vec2(mod(i, n), y)), noise(vec2(mod(i + 1.0, n), y)), f);
}

void vertex() {
	dir = normalize(VERTEX);
}

void fragment() {
	float t = TIME * (1.0 - calm);
	vec3 d = normalize(dir);
	float y = max(d.y, 0.0);
	vec3 col = mix(low, mid, smoothstep(0.0, 0.26, y));
	col = mix(col, high, smoothstep(0.18, 0.8, y));
	float a = atan(d.x, d.z);
	// Long lilac banks, lit from below by the town.
	float turns = a / 6.28318 + 0.5;
	float bank = around(turns + t * 0.0002, y * 11.0, 17.0) * 0.6 + around(turns - t * 0.0001, y * 26.0 + 9.0, 47.0) * 0.4;
	float cloud = smoothstep(0.52, 0.72, bank) * smoothstep(0.55, 0.05, y);
	col = mix(col, mix(low, vec3(0.60, 0.54, 0.74), 0.35), cloud * 0.55);
	// Stars, few and large enough to read on a phone.
	vec2 g = vec2(turns * 163.0, asin(clamp(d.y, -1.0, 1.0)) * 26.0);
	vec2 c = floor(g);
	float seed = hash(c + 7.0);
	vec2 off = vec2(hash(c + 3.1), hash(c + 9.7)) * 0.6 + 0.2;
	float star = smoothstep(0.11 * seed, 0.0, length((g - c - off) * vec2(cos(asin(clamp(d.y, -1.0, 1.0))), 1.0))) * step(0.52, seed);
	col += vec3(0.86, 0.88, 1.0) * star * smoothstep(0.08, 0.3, y) * (0.7 + 0.3 * sin(t * 1.5 + seed * 40.0)) * (1.0 - cloud);
	float m = dot(d, normalize(moon_dir));
	float disc = smoothstep(0.99885, 0.9991, m);
	float bite = smoothstep(0.9986, 0.9990, dot(d, normalize(moon_dir + vec3(0.018, 0.012, 0.0))));
	col = mix(col, vec3(0.96, 0.93, 0.98), disc * (1.0 - bite * 0.82));
	col += vec3(0.55, 0.52, 0.72) * (pow(max(m, 0.0), 220.0) * 0.32 + pow(max(m, 0.0), 18.0) * 0.12);
	ALBEDO = col;
	ALPHA = night * smoothstep(-0.06, 0.0, d.y);
}
