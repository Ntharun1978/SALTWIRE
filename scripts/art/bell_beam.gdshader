shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The lamp's beam: a hollow cone of dusty light, strongest at the lens. UV.y runs from the lens to the far end.
uniform float power = 1.0;
uniform float alarm = 0.0;
uniform float calm = 0.0;
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float edge = abs(dot(NORMAL, VIEW));
	float dust = 0.82 + 0.18 * sin(at.z * 1.3 - TIME * 2.0 * (1.0 - calm) + at.x * 0.8);
	vec3 col = mix(vec3(0.80, 0.80, 1.0), vec3(1.0, 0.72, 0.80), alarm);
	ALBEDO = col * pow(edge, 1.6) * dust * mix(0.34, 0.05, UV.y) * power;
}
