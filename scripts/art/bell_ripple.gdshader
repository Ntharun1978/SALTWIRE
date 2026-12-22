shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// One ring of sound running over the water.
uniform float age = 1.0;
uniform vec3 tint : source_color = vec3(0.85, 0.78, 0.93);

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float a = 0.0;
	for (int i = 0; i < 3; i++) {
		float at = age * 1.0 - float(i) * 0.09;
		a += smoothstep(0.022, 0.0, abs(r - at)) * step(0.0, at) * (1.0 - float(i) * 0.3);
	}
	ALBEDO = tint * a * (1.0 - age) * 0.9;
}
