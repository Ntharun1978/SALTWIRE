shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;
// A pale gap in the fog, narrow at the water and wide in the sky.
uniform vec3 tint : source_color = vec3(0.98, 0.93, 0.86);

void fragment() {
	float up = 1.0 - UV.y;
	float half_width = mix(0.05, 0.3, up);
	float x = abs(UV.x - 0.5) + sin(up * 9.0 + TIME * 0.15) * 0.012;
	ALBEDO = tint;
	ALPHA = (1.0 - smoothstep(half_width * 0.4, half_width, x)) * smoothstep(0.0, 0.06, up) * (1.0 - smoothstep(0.55, 1.0, up)) * 0.55;
}
