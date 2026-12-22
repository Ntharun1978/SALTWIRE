shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled, fog_disabled;
// Light in damp air. Bright near the source, soft at the edges, with slow drifting motes.
uniform vec3 tint : source_color = vec3(1.0);
uniform float power = 0.35;
uniform float fall = 0.75;

void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6);
	float along = 1.0 - UV.y * 2.0 * fall;
	float mote = 0.88 + 0.12 * sin(UV.x * 38.0 + TIME * 0.35) * sin(UV.y * 21.0 - TIME * 0.6);
	ALBEDO = tint * edge * clamp(along, 0.0, 1.0) * mote * power * smoothstep(0.5, 0.40, UV.y);
}
