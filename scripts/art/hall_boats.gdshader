shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Hundreds of folded boats. Each one keeps its own orbit in INSTANCE_CUSTOM: radius, height, phase, pace.
// `clock` is driven by the hall, so the whole flight can hurry, stop dead or come down to rest.
uniform float clock = 0.0;
uniform float settle = 0.0;
uniform float spread = 1.0;
uniform float rise = 0.0;
varying float glow;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	float r = INSTANCE_CUSTOM.r * spread;
	float phase = INSTANCE_CUSTOM.b;
	float a = phase + clock * INSTANCE_CUSTOM.a;
	float bob = sin(clock * 0.9 + phase * 5.0) * 0.35;
	float down = clamp(settle * 1.7 - fract(phase * 3.7) * 0.7, 0.0, 1.0);
	down = down * down * (3.0 - 2.0 * down);
	float y = mix(INSTANCE_CUSTOM.g + bob + rise * step(3.2, r * length(MODEL_MATRIX[1].xyz)) / length(MODEL_MATRIX[1].xyz), 0.12, down);
	float bank = (1.0 - down) * (0.35 + 0.2 * sin(clock * 1.3 + phase * 9.0));
	float ca = cos(bank);
	float sa = sin(bank);
	vec3 v = vec3(VERTEX.x * ca - VERTEX.y * sa, VERTEX.x * sa + VERTEX.y * ca, VERTEX.z);
	vec3 n = vec3(NORMAL.x * ca - NORMAL.y * sa, NORMAL.x * sa + NORMAL.y * ca, NORMAL.z);
	float cb = cos(-a);
	float sb = sin(-a);
	VERTEX = vec3(cb * v.x + sb * v.z, v.y, -sb * v.x + cb * v.z) + vec3(cos(a) * r, y, sin(a) * r);
	NORMAL = vec3(cb * n.x + sb * n.z, n.y, -sb * n.x + cb * n.z);
	glow = 0.12 + 0.1 * smoothstep(9.0, 2.0, r);
}

void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * glow;
	ROUGHNESS = 1.0;
}
