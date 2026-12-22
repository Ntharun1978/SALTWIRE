shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Canvas, flags and sails. Vertex alpha is how loose the cloth is. The sun shows through it.
#include "paint.gdshaderinc"
uniform float calm = 0.0;
uniform float speed = 1.0;
uniform float depth = 0.16;
varying vec2 thread;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	thread = VERTEX.xz + VERTEX.yy * vec2(0.7, 0.4);
	float t = TIME * (1.0 - calm) * speed;
	float w = sin(t * 2.6 + wp.x * 1.7 + wp.z * 1.4 + wp.y * 0.8) + 0.5 * sin(t * 4.7 + wp.x * 3.1 - wp.y * 2.0);
	VERTEX += NORMAL * w * depth * COLOR.a;
	VERTEX.y += 0.4 * depth * COLOR.a * sin(t * 1.9 + wp.x + wp.z);
}

void fragment() {
	vec4 weave = texture(paint, thread * 0.31);
	ALBEDO = COLOR.rgb * (0.93 + 0.12 * weave.g);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL; // Undo the engine's flip: both faces share the soft normal.
	}
	AO = 0.95;
	ROUGHNESS = 1.0;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += painted_light(d, ATTENUATION, LIGHT_COLOR, 0.15);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * max(-d, 0.0) * ATTENUATION * 0.55 * vec3(1.0, 0.93, 0.86);
}
