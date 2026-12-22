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
	float grazing = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	vec3 col = mix(body, light_tone, clamp(b.b * 0.45 + net * 0.45 + grazing * 0.45, 0.0, 1.0));
	float streak = smoothstep(0.50, 0.72, a.b * 0.6 + b.b * 0.5) * min(fall, 1.0);
	float edge = smoothstep(0.35, 0.75, UV2.x + (b.b - 0.5) * 0.7);
	float white = clamp(max(streak * 0.75, edge), 0.0, 1.0);
	ALBEDO = mix(col, foam, white);
	ALPHA = mix(0.80, 0.95, white) * mix(1.0, smoothstep(0.0, 0.25, b.b + 0.15), min(fall, 1.0));
}
