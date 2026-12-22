shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;
// A standing bank of fog, folded like cloth. `lift` raises it from the sea like a theatre curtain.
uniform float lift = 0.0;
uniform float dusk = 0.0;
uniform float calm = 0.0;
uniform float high = 150.0;
uniform float layer = 0.0;
uniform vec3 day : source_color = vec3(0.93, 0.95, 0.92);
uniform vec3 day_low : source_color = vec3(0.66, 0.80, 0.82);
uniform vec3 night : source_color = vec3(0.45, 0.44, 0.62);
varying float up;
varying float round_at;
varying float fold;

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
	float a = atan(VERTEX.x, VERTEX.z);
	up = VERTEX.y / high;
	round_at = a;
	float t = TIME * (1.0 - calm);
	// Deep folds show only once the cloth starts to move.
	fold = sin(a * 58.0 + layer * 2.0 + sin(up * 4.0 + t * 0.3) * 1.2);
	float gather = smoothstep(0.0, 0.35, lift);
	// The foot spreads over the water.
	VERTEX.xz *= 1.0 + 0.07 * pow(1.0 - up, 7.0) + fold * 0.012 * gather + sin(a * 9.0 + t * 0.12 + layer) * 0.02;
	float start = 0.16 * (0.5 + 0.5 * sin(a * 7.0 + layer * 1.7)) + layer * 0.05;
	float go = clamp((lift - start) / (1.0 - start), 0.0, 1.0);
	go = go * go * (3.0 - 2.0 * go);
	VERTEX.y = mix(VERTEX.y, high * (0.98 + up * 0.35), go);
}

void fragment() {
	float t = TIME * (1.0 - calm);
	float drift = noise(vec2(round_at * 9.0 + t * 0.03 + layer * 4.0, up * 5.0 - t * 0.02));
	float fine = noise(vec2(round_at * 19.0 - t * 0.05, up * 19.0 + layer * 9.0 + drift * 1.5));
	// Heaped billows, lit from the left like the clouds above them.
	float puff = noise(vec2(round_at * 8.0 + t * 0.03, up * 9.0 + layer * 3.0)) * 0.6 + fine * 0.4;
	float puff_b = noise(vec2(round_at * 8.0 + 0.4 + t * 0.03, up * 9.0 - 0.5 + layer * 3.0)) * 0.6 + fine * 0.4;
	vec3 col = mix(day_low, day, smoothstep(0.0, 0.5, up + drift * 0.2) * 0.7 + clamp((puff - puff_b) * 2.2, -0.45, 0.5));
	col = mix(col, night * (0.75 + 0.55 * up), dusk);
	col += (fold * 0.05 * smoothstep(0.0, 0.3, lift) + (fine - 0.5) * 0.05);
	float crown = smoothstep(0.84, 0.40, up + (drift - 0.5) * 0.5 + (puff - 0.5) * 0.5);
	float hem = smoothstep(0.0, 0.10, up + fine * 0.05 - 0.02 * lift);
	hem = mix(1.0, hem, smoothstep(0.02, 0.2, lift));
	col += vec3(0.85, 0.78, 0.93) * smoothstep(0.16, 0.0, up) * smoothstep(0.05, 0.25, lift) * 0.35;
	ALBEDO = col;
	// The bank thins towards its sides, so it reads as weather and not as a wall.
	float side = smoothstep(0.10, 0.62, abs(dot(NORMAL, VIEW)) + (puff - 0.5) * 0.35);
	ALPHA = side * clamp(crown * hem * (0.86 + 0.14 * drift), 0.0, 1.0) * (1.0 - smoothstep(0.62, 1.0, lift));
}
