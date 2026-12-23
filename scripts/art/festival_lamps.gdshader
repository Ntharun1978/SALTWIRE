shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Paper lamps on the water. Each drifts with the tide in INSTANCE_CUSTOM: start x, start z, pace, seed.
// `clock` is driven by the stage, `lit` wakes them one after the other. Vertex alpha 0.2 is the flame.
uniform float clock = 0.0;
uniform float lit : hint_range(0.0, 1.0) = 1.0;
uniform vec2 field = vec2(60.0, 60.0);
varying float fire;
varying float on;

void vertex() {
	fire = step(COLOR.a, 0.5);
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	float seed = INSTANCE_CUSTOM.a;
	vec2 at = INSTANCE_CUSTOM.xy * field;
	at.y = mod(at.y + clock * (0.35 + 0.4 * INSTANCE_CUSTOM.b) + field.y * 0.5, field.y) - field.y * 0.5;
	at.x += sin(clock * 0.21 + seed * 40.0) * 0.8;
	float a = seed * 6.28 + sin(clock * 0.3 + seed * 17.0) * 0.6;
	float roll = sin(clock * 1.4 + seed * 50.0) * 0.10;
	vec3 v = vec3(VERTEX.x * cos(roll) - VERTEX.y * sin(roll), VERTEX.x * sin(roll) + VERTEX.y * cos(roll), VERTEX.z);
	VERTEX = vec3(cos(a) * v.x + sin(a) * v.z + at.x, v.y + 0.05 + 0.05 * sin(clock * 1.1 + seed * 31.0), -sin(a) * v.x + cos(a) * v.z + at.y);
	NORMAL = vec3(cos(a) * NORMAL.x + sin(a) * NORMAL.z, NORMAL.y, -sin(a) * NORMAL.x + cos(a) * NORMAL.z);
	on = smoothstep(seed * 0.8, seed * 0.8 + 0.2, lit) * (0.92 + 0.08 * sin(clock * 7.0 + seed * 90.0));
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * mix(0.55, 2.2, fire) * on;
	ROUGHNESS = 1.0;
}
