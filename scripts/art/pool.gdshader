shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
// Small water: pools, channels and falls. UV runs in metres; UV2.x is foam at an edge, UV2.y is fall speed.
#include "paint.gdshaderinc"
uniform sampler2D water : filter_linear_mipmap, repeat_enable;
uniform vec3 body : source_color;
uniform vec3 light_tone : source_color;
uniform vec3 foam : source_color;
uniform float calm = 0.0;
uniform float flow = 1.0;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * (1.0 - calm);
	float fall = UV2.y;
	vec2 run = vec2(0.0, -t * fall * flow);
	vec4 a = texture(water, UV * mix(vec2(0.11), vec2(0.30, 0.045), min(fall, 1.0)) + run * 0.30 + t * 0.008);
	vec4 b = texture(water, UV * mix(vec2(0.23), vec2(0.55, 0.09), min(fall, 1.0)) + run * 0.55 - t * 0.011);
	float net = max(a.a * 0.7, b.a * 0.5);
	float pour = min(fall, 1.0);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec2 lean = (a.rg - 0.5) * 0.10 + (b.rg - 0.5) * 0.07;
	vec3 n = normalize(vec3(-lean.x, 1.0, -lean.y));
	float mirror = 0.03 + 0.97 * pow(1.0 - max(dot(n, v), 0.0), 5.0);
	vec3 r = reflect(-v, n);
	vec3 sky = mix(air_haze.rgb, vec3(0.13, 0.26, 0.46), smoothstep(0.0, 0.7, r.y)) * 0.92;
	// Still water is dark and clear, a little green, and shows its stony rim.
	vec3 still = mix(body * 0.55, light_tone * 0.42, smoothstep(0.2, 0.95, UV2.x) * 0.8 + net * 0.10);
	vec3 col = mix(still, sky, clamp(mirror, 0.0, 0.85));
	col = mix(col, mix(body, light_tone, 0.35 + b.b * 0.4) * 0.9, pour);
	float streak = smoothstep(0.46, 0.74, a.b * 0.6 + b.b * 0.5) * pour;
	float edge = smoothstep(0.80, 1.05, UV2.x + (b.b - 0.5) * 0.7) * mix(0.30, 1.0, pour);
	float white = clamp(max(streak * 0.75, edge), 0.0, 1.0);
	ALBEDO = mix(col, foam * 0.86, white);
	ALPHA = mix(mix(0.93, 0.72, pour), 0.95, white) * mix(1.0, smoothstep(0.0, 0.25, b.b + 0.15), pour) * mix(smoothstep(1.02, 0.90, UV2.x), 1.0, pour);
	FOG = air(CAMERA_POSITION_WORLD, wp);
}
