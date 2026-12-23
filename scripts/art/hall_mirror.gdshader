shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Silvered glass that keeps moving, so a mirror is never mistaken for a wall.
uniform float shine = 0.0;
varying vec3 local;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	local = VERTEX;
}

void fragment() {
	float slant = local.x * 0.8 + local.y * 0.5;
	float s1 = smoothstep(0.10, 0.0, abs(fract(slant * 0.32 - TIME * 0.12) - 0.5) - 0.06);
	float s2 = smoothstep(0.04, 0.0, abs(fract(slant * 0.32 - TIME * 0.12 + 0.17) - 0.5) - 0.02);
	float down = clamp(local.y * 0.28 + 0.5, 0.0, 1.0);
	vec3 c = mix(vec3(0.05, 0.10, 0.17), vec3(0.42, 0.52, 0.66), down);
	c += vec3(0.75, 0.78, 0.86) * (s1 * 0.32 + s2 * 0.5);
	ALBEDO = mix(c * COLOR.rgb, vec3(1.0), shine);
}
