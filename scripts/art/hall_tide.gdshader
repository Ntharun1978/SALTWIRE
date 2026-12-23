shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix;
// A hand of water over the sorting floor. Long bright strokes stand in for the lamps it mirrors.
uniform float level = 1.0;
uniform vec3 deep : source_color = vec3(0.06, 0.15, 0.21);
uniform vec3 gleam : source_color = vec3(0.85, 0.78, 0.93);
varying vec3 at;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = noise(at.xz * vec2(1.1, 0.35) + vec2(TIME * 0.35, TIME * 0.12));
	float m = noise(at.xz * vec2(2.6, 0.8) - vec2(TIME * 0.4, 0.0));
	float line = smoothstep(0.62, 0.74, n * 0.6 + m * 0.4);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep, gleam, clamp(line * 0.55 + rim * 0.5, 0.0, 1.0));
	ALPHA = (0.42 + 0.3 * line + 0.25 * rim) * level;
}
