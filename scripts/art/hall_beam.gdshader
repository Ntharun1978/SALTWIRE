shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// Light in dusty air. Used for the shaft from the roof and for the scanner, which carries stripes.
uniform vec3 tint : source_color = vec3(0.85, 0.78, 0.95);
uniform float strength = 0.16;
uniform float stripes = 0.0;

void fragment() {
	float up = 1.0 - UV.y;
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float band = mix(1.0, 0.35 + 0.65 * step(0.5, fract(UV.y * 9.0 - TIME * 0.35)), stripes);
	ALBEDO = tint * band;
	ALPHA = strength * edge * smoothstep(0.0, 0.25, UV.y) * (0.45 + 0.55 * up);
}
