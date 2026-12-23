shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Cloth fixed along one edge. Vertex alpha says how free a point is. Without wind it hangs straight down.
uniform float wind = 1.0;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	float free = 1.0 - COLOR.a;
	float beat = sin(TIME * 7.0 - free * 7.0 + VERTEX.y * 1.5);
	VERTEX.z += beat * 0.32 * free * wind;
	float limp = 1.0 - wind;
	VERTEX.y -= free * free * 1.15 * limp;
	VERTEX.x *= mix(1.0, 1.0 - 0.62 * free, limp);
	VERTEX.y += beat * 0.06 * free * wind;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * 0.18;
	ALPHA = 1.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 1.0;
}
