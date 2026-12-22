shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, depth_draw_never;
// Gradient, sun and heaped cumulus on a dome that follows the camera.
#include "paint.gdshaderinc"
#include "sky_tone.gdshaderinc"
uniform vec3 cloud_lit : source_color;
uniform vec3 cloud_shade : source_color;
uniform float calm = 0.0;
varying vec3 dir;

// `u` runs once around the sky. Whole numbers of repeats keep the join invisible.
float heap(vec2 p, float n) {
	return textureLod(paint, p * n, 0.0).a * 0.62 + textureLod(paint, p * n * 2.0 + 0.37, 0.0).a * 0.38;
}

// One bank of cloud. Returns light in x and cover in y.
vec2 bank(float u, float y, float base, float tall, float n, float seed, float drift) {
	vec2 p = vec2(u + drift, (y - base) * 0.215 + seed);
	float place = textureLod(paint, vec2(u * 2.0 + seed + drift * 0.5, seed * 0.37), 0.0).r;
	float up = (y - base) / (tall * (0.25 + 1.5 * smoothstep(0.35, 0.8, place)));
	float d = heap(p, n);
	float edge = d - 0.30 - up * 0.62;
	float cover = smoothstep(0.0, 0.035, edge) * smoothstep(-0.02, 0.05, up) * smoothstep(0.34, 0.46, place);
	float shift = heap(p + vec2(0.030, 0.048) / n, n);
	float lit = smoothstep(-0.10, 0.16, d - shift) * 0.65 + smoothstep(0.0, 0.75, up) * 0.45;
	return vec2(clamp(lit, 0.0, 1.0), cover);
}

void vertex() {
	dir = VERTEX;
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	vec3 d = normalize(dir);
	vec3 col = sky_tone(d);
	float s = max(dot(d, sun_dir), 0.0);
	col += sun * smoothstep(0.99955, 0.99975, s) * 0.8;
	float t = TIME * 0.0025 * (1.0 - calm);
	float turn = atan(d.x, d.z) / 6.28318 + 0.5;
	float y = d.y;
	float glow = 0.75 + 0.35 * s;
	// Thin high streaks.
	vec2 high = d.xz / (y + 0.22);
	float wisp = smoothstep(0.50, 0.85, texture(paint, high * 0.075 + t).g * 0.45 + texture(paint, high * 0.034 + t * 0.6).r * 0.62);
	col = mix(col, cloud_lit, wisp * 0.28 * smoothstep(0.14, 0.4, y));
	vec2 a = bank(turn, y, 0.015, 0.16, 5.0, 0.31, t * 0.16);
	vec3 far_shade = mix(cloud_shade, low, 0.45);
	col = mix(col, mix(far_shade, mix(cloud_lit, low, 0.25), a.x) * mix(1.0, glow, 0.4), a.y * 0.85);
	vec2 b = bank(turn, y, 0.055, 0.30, 2.0, 0.78, t * 0.29);
	col = mix(col, mix(cloud_shade, cloud_lit, b.x) * glow, b.y * 0.96);
	// Everything sinks into the haze at the waterline.
	col = mix(low + sun * pow(s, 5.0) * 0.10, col, smoothstep(-0.005, 0.075, y));
	ALBEDO = col;
}
