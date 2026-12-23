shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Gulls on wide circles: a few beats, then a long glide.
#include "paint.gdshaderinc"
uniform float calm = 0.0;
varying vec3 at;
varying float tip;
varying float over;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	float t = TIME * (1.0 - calm * 0.6);
	float r = mix(14.0, 42.0, seed.x);
	float turn = seed.y > 0.5 ? 1.0 : -1.0;
	float a = t * 6.5 / r * turn + seed.z * 40.0;
	float beat = smoothstep(0.1, 0.5, sin(t * 0.55 + seed.w * 30.0)) * sin(t * 9.0 + seed.w * 60.0);
	tip = UV.x;
	vec3 p = VERTEX;
	p.y += tip * tip * 0.10 + (tip * 0.34 + tip * tip * 0.10) * beat;
	// Bank into the turn, then fly along the circle.
	float bank = 0.42 * turn;
	p.xy = mat2(vec2(cos(bank), sin(bank)), vec2(-sin(bank), cos(bank))) * p.xy;
	vec3 ahead = vec3(-sin(a), 0.0, cos(a)) * turn;
	vec3 side = vec3(-ahead.z, 0.0, ahead.x);
	at = MODEL_MATRIX[3].xyz + vec3(cos(a) * r, sin(t * 0.23 + seed.w * 20.0) * 2.4, sin(a) * r) + (side * p.x + vec3(0.0, p.y, 0.0) - ahead * p.z) * 1.15;
	over = step(CAMERA_POSITION_WORLD.y, at.y);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}

void fragment() {
	vec3 col = mix(vec3(0.62, 0.65, 0.68), vec3(0.30, 0.33, 0.37), over);
	ALBEDO = mix(col, vec3(0.05), smoothstep(0.86, 0.97, tip));
	FOG = air(CAMERA_POSITION_WORLD, at);
}
