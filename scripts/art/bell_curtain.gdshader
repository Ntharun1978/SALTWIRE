shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;
// A standing bank of fog, folded like cloth. `lift` raises it from the sea like a theatre curtain.
uniform float lift = 0.0;
uniform float dusk = 0.0;
uniform float calm = 0.0;
uniform float high = 150.0;
uniform float layer = 0.0;
uniform vec3 cloud_lit : source_color;
uniform vec3 cloud_shade : source_color;
uniform vec3 low : source_color;
uniform vec3 night : source_color = vec3(0.45, 0.44, 0.62);
#include "paint.gdshaderinc"
varying float up;
varying float round_at;
varying float fold;
varying vec3 at_world;

// The same heaped cloud as in the painted sky, so the bank belongs to the weather.
float heap(vec2 p) {
	return texture(paint, p).a * 0.62 + texture(paint, p * 2.0 + 0.37).a * 0.38;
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
	go = pow(go, 2.4); // Slow at first: on the third note only hulls and feet show under the hem.
	VERTEX.y = mix(VERTEX.y, high * (0.98 + up * 0.35), go);
	at_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * (1.0 - calm);
	// Eight repeats round the ring: whole numbers keep the join invisible.
	vec2 p = vec2((round_at / 6.28318 + 0.5) * 8.0 + t * 0.0025 + layer * 0.31, up * 1.03 - t * 0.0015 + layer * 0.17);
	float d = heap(p);
	float shift = heap(p + vec2(0.030, 0.048));
	float broad = texture(paint, p * vec2(0.5, 0.31) + 0.2).r;
	float lit = clamp(smoothstep(-0.10, 0.16, d - shift) * 0.6 + smoothstep(0.05, 0.85, up) * 0.5, 0.0, 1.0);
	vec3 col = mix(cloud_shade, cloud_lit, lit);
	// The foot dissolves in the same haze as the horizon.
	col = mix(low, col, smoothstep(0.02, 0.34, up + (broad - 0.5) * 0.2) * 0.9);
	col = mix(col, night * (0.62 + 0.45 * up + 0.35 * lit), dusk);
	col += fold * 0.05 * smoothstep(0.0, 0.3, lift);
	float crown = smoothstep(0.0, 0.07, d + broad * 0.35 - 0.30 - max(up - 0.42, 0.0) * 1.5);
	float hem = mix(1.0, smoothstep(0.0, 0.10, up + (d - 0.5) * 0.10), smoothstep(0.02, 0.2, lift));
	// Lamplight from the town catches the lifting hem.
	col += vec3(0.85, 0.74, 0.90) * smoothstep(0.18, 0.0, up) * smoothstep(0.05, 0.25, lift) * 0.4;
	ALBEDO = col;
	// The bank thins towards its sides, so it reads as weather and not as a wall.
	float facing = abs(dot(NORMAL, VIEW));
	float side = smoothstep(0.12, 0.60, facing + (d - 0.5) * 1.1) * smoothstep(0.04, 0.42, facing + (broad - 0.5) * 0.25);
	// Across the sea it is one more pale bank on the horizon.
	float away = smoothstep(220.0, 900.0, length(VERTEX)) * (1.0 - dusk);
	vec3 ahead = normalize(at_world - CAMERA_POSITION_WORLD);
	ALBEDO = mix(col, air_colour(ahead), away * 0.62);
	side *= mix(1.0, smoothstep(1.0, 0.55, up + (d - 0.5) * 0.5), away);
	ALPHA = side * clamp(crown * hem, 0.0, 1.0) * (1.0 - smoothstep(0.62, 1.0, lift));
}
