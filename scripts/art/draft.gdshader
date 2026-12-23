shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
// Rising stripes. The pattern reads without colour.
uniform vec3 tint : source_color = vec3(1.0, 0.86, 0.7);
uniform float rise = 1.6;
uniform float burst = 0.0;

void fragment() {
	float up = 1.0 - UV.y;
	float wob = sin(UV.x * 18.85 + TIME * 1.3) * 0.05;
	float s = fract(up * 5.0 + wob - TIME * rise * 0.25);
	float stripe = smoothstep(0.0, 0.12, s) * (1.0 - smoothstep(0.34, 0.5, s));
	float edge = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.4);
	ALBEDO = tint;
	ALPHA = (stripe * 0.34 + edge * 0.22 + burst * 0.4) * smoothstep(0.0, 0.05, up) * (1.0 - smoothstep(0.55, 1.0, up));
}
