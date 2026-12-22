shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// The pale arc behind a swing. UV.x is age from 0 new to 1 gone, UV.y runs from the grip to the tip.
uniform vec3 tint : source_color = vec3(0.94, 0.92, 0.86);
uniform float strength = 0.75;

void fragment() {
	float age = UV.x;
	float edge = smoothstep(0.0, 0.85, UV.y) * smoothstep(1.0, 0.97, UV.y);
	float strand = 0.72 + 0.28 * sin(UV.y * 34.0) * smoothstep(0.2, 0.8, UV.y);
	float a = pow(1.0 - age, 1.6) * edge * strand;
	a += smoothstep(0.90, 0.97, UV.y) * smoothstep(1.0, 0.985, UV.y) * (1.0 - age) * 0.8;
	ALBEDO = mix(tint, vec3(1.0), pow(1.0 - age, 6.0) * 0.6);
	ALPHA = clamp(a * strength, 0.0, 1.0);
}
