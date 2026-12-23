shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, blend_mix, fog_disabled, skip_vertex_transform;
// A bank of low fog. Each card has a home in a square that repeats around the eye, turns to face it, and rests on the ground
// along its whole foot. Banks lie where the mist lies: low, and thinner on every rise.
#include "paint.gdshaderinc"
uniform sampler2D ground_map : filter_nearest, repeat_disable;
uniform vec4 rect; // centre x, centre z, size in metres, cells per side
uniform vec3 middle;
uniform float span = 170.0;
uniform float thick = 0.4;
uniform float calm = 0.0;
varying float strength;
varying float seed_v;
varying vec3 at;

float ground_at(vec2 xz) {
	vec2 g = (xz - rect.xy + rect.z * 0.5) / (rect.z / rect.w);
	vec2 inside = step(vec2(0.0), g) * step(g, vec2(rect.w));
	return max(texelFetch(ground_map, ivec2(g + 0.5), 0).r * inside.x * inside.y, 0.0);
}

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	float t = TIME * (1.0 - calm);
	vec2 home = seed.xy * span + vec2(0.55, 0.24) * t * (0.6 + 0.8 * seed.z);
	vec2 xz = middle.xz + mod(home - middle.xz + span * 0.5, span) - span * 0.5;
	vec2 to = middle.xz - xz;
	float away = length(to);
	vec2 side = vec2(-to.y, to.x) / max(away, 0.1);
	float wide = mix(34.0, 66.0, seed.w);
	float high = mix(2.6, 5.4, seed.z) * clamp(air_mist.y / 4.0, 0.6, 1.8);
	vec2 foot = xz + side * VERTEX.x * wide;
	float g = ground_at(foot);
	at = vec3(foot.x, g - 0.15 + VERTEX.y * high, foot.y);
	float low = exp(-max(g - air_mist.x, 0.0) / max(air_mist.y, 1.0));
	// It opens in front of the eye and fades before the square repeats.
	strength = thick * low * smoothstep(13.0, 34.0, away) * smoothstep(span * 0.5, span * 0.36, away);
	seed_v = seed.w * 17.0;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
}

void fragment() {
	float t = TIME * (1.0 - calm);
	vec2 p = vec2(UV.x * 0.62 + seed_v, UV.y * 0.11 + seed_v * 0.31);
	float a = texture(paint, p + vec2(t * 0.004, 0.0)).r;
	float b = texture(paint, p * vec2(2.7, 2.2) - vec2(t * 0.007, t * 0.002)).r;
	float body = smoothstep(0.22, 0.86, a * 0.62 + b * 0.46);
	float sides = smoothstep(0.0, 0.30, UV.x) * smoothstep(1.0, 0.70, UV.x);
	float top_edge = smoothstep(1.0, 0.18, UV.y + (b - 0.5) * 0.45);
	float foot = smoothstep(0.0, 0.10, UV.y);
	vec3 dir = normalize(at - CAMERA_POSITION_WORLD);
	ALBEDO = air_colour(dir) * mix(0.95, 1.10, UV.y);
	ALPHA = strength * body * sides * top_edge * mix(0.55, 1.0, foot);
}
