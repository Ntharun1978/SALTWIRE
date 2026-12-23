shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;
// Glass on the move. `heat` 1 is molten and flowing, 0 is set, cobalt and clear. UV.x runs across, UV.y along in metres.
uniform vec3 core : source_color = vec3(1.0, 0.94, 0.85);
uniform vec3 body : source_color = vec3(0.98, 0.70, 0.52);
uniform vec3 rim : source_color = vec3(0.80, 0.45, 0.42);
uniform vec3 skin : source_color = vec3(0.21, 0.20, 0.23);
uniform vec3 cold : source_color = vec3(0.25, 0.45, 0.71);
uniform vec3 cold_deep : source_color = vec3(0.14, 0.26, 0.43);
uniform vec3 cold_light : source_color = vec3(0.65, 0.80, 0.90);
uniform vec3 haze : source_color = vec3(0.66, 0.81, 0.81);
uniform float heat = 1.0;
uniform float crust = 0.0;
uniform float flow = 0.35;
uniform float haze_far = 0.0;
varying vec3 wp;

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

vec2 plate(vec2 p) {
	// Distance to the crack between two cooled plates, and a shade that belongs to the plate.
	vec2 cell = floor(p);
	float near = 8.0;
	float next = 8.0;
	float tone = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			vec2 d = c + 0.15 + 0.7 * vec2(hash(c), hash(c + 17.3)) - p;
			float l = length(d);
			if (l < near) {
				next = near;
				near = l;
				tone = hash(c + 5.1);
			} else {
				next = min(next, l);
			}
		}
	}
	return vec2(next - near, tone);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float side = abs(UV.x * 2.0 - 1.0);
	float along = UV.y - TIME * flow * heat;
	float streak = noise(vec2(UV.x * 7.0, along * 0.22));
	float fine = noise(vec2(UV.x * 15.0 + 3.0, along * 0.7));
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float cool = side * 0.8 + (streak - 0.5) * 0.9 + (fine - 0.5) * 0.25;
	vec3 hot = mix(core, body, smoothstep(0.05, 0.55, cool));
	hot = mix(hot, rim, smoothstep(0.6, 1.0, cool));
	if (crust > 0.0) {
		// Thin threads run through the bright glass. Towards the banks it skins over and cracks into plates.
		vec2 p = vec2(UV.x * 6.0, along * 0.62);
		p += 0.55 * vec2(noise(p * 0.7), noise(p * 0.7 + 9.0));
		float thread = abs(noise(p * vec2(2.2, 0.6)) - 0.5);
		hot = mix(mix(rim, body, 0.35), hot, smoothstep(0.0, 0.09, thread) * 0.75 + 0.25);
		vec2 c = plate(p);
		float cover = smoothstep(0.50, 0.58, noise(p * 0.55 + 3.0) * 0.62 + side * 0.46 + c.y * 0.12);
		float solid = cover * smoothstep(0.05, 0.13, c.x);
		vec3 top = mix(skin, rim, 0.05 + 0.16 * c.y + 0.35 * (1.0 - smoothstep(0.10, 0.34, c.x)));
		hot = mix(mix(hot, mix(core, body, 0.6), cover), top, solid * crust);
	}
	float edge = pow(1.0 - facing, 2.0);
	vec3 set = mix(cold_deep, cold, 0.35 + 0.65 * facing + (streak - 0.5) * 0.4);
	set = mix(set, cold_light, clamp(edge * 0.8 + smoothstep(0.72, 0.8, streak) * 0.6, 0.0, 1.0));
	vec3 col = mix(set, hot, clamp(heat * 1.15 - streak * 0.15, 0.0, 1.0));
	float far = smoothstep(250.0, 1000.0, length(wp - CAMERA_POSITION_WORLD)) * haze_far;
	ALBEDO = mix(col, haze, far);
}
