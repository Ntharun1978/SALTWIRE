shader_type spatial;
render_mode unshaded, shadows_disabled;
// Lamps, windows and charged parts. Vertex colour at full strength, with a slow flicker that differs by place.
uniform float power = 1.0;
uniform float flicker = 0.06;
varying float seed;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	seed = dot((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, vec3(0.31, 0.17, 0.43));
}

void fragment() {
	float f = 1.0 + flicker * sin(TIME * 5.0 + seed * 9.0) * sin(TIME * 2.3 + seed);
	ALBEDO = COLOR.rgb * power * f;
}
