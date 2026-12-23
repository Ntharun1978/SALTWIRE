shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
// A soft, dark tunnel with slow diagonal bands. It thins out before it ends.
uniform float strength = 1.0;
uniform vec3 tint : source_color = vec3(0.05, 0.07, 0.13);

void fragment() {
	float band = smoothstep(0.35, 0.65, abs(fract((UV.x + UV.y) * 6.0 + TIME * 0.12) - 0.5) * 2.0);
	ALBEDO = tint + band * 0.03;
	ALPHA = (0.3 + band * 0.14) * strength;
}
