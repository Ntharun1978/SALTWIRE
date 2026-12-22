shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;
// Glass on the move. `heat` 1 is molten and flowing, 0 is set, cobalt and clear. UV.x runs across, UV.y along in metres.
uniform vec3 core : source_color = vec3(1.0, 0.94, 0.85);
uniform vec3 body : source_color = vec3(0.97, 0.74, 0.60);
uniform vec3 rim : source_color = vec3(0.85, 0.54, 0.49);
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
	float plates = smoothstep(0.52, 0.62, noise(vec2(UV.x * 5.0, along * 0.55)) * 0.7 + side * 0.32);
	hot = mix(hot, mix(skin, rim, 0.12), plates * crust);
	float edge = pow(1.0 - facing, 2.0);
	vec3 set = mix(cold_deep, cold, 0.35 + 0.65 * facing + (streak - 0.5) * 0.4);
	set = mix(set, cold_light, clamp(edge * 0.8 + smoothstep(0.72, 0.8, streak) * 0.6, 0.0, 1.0));
	vec3 col = mix(set, hot, clamp(heat * 1.15 - streak * 0.15, 0.0, 1.0));
	float far = smoothstep(250.0, 1000.0, length(wp - CAMERA_POSITION_WORLD)) * haze_far;
	ALBEDO = mix(col, haze, far);
}
