shader_type spatial;
render_mode specular_schlick_ggx, shadows_disabled;
// One moving plane. Two height maps tell it where the shore is, for shallows and foam.
uniform vec3 deep : source_color;
uniform vec3 mid : source_color;
uniform vec3 shallow : source_color;
uniform vec3 foam : source_color;
uniform sampler2D ground_a : filter_linear, repeat_disable;
uniform sampler2D ground_b : filter_linear, repeat_disable;
uniform vec4 rect_a; // centre x, centre z, size, unused
uniform vec4 rect_b;
uniform float calm = 0.0;
varying vec3 wp;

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

float ground(sampler2D t, vec4 r, vec2 p) {
	vec2 uv = (p - r.xy) / r.z + 0.5;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return -6.0;
	}
	return texture(t, uv).r * 8.0 - 6.0;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * (1.0 - calm);
	float w = sin(wp.x * 0.11 + t * 0.9) * 0.10 + sin(wp.z * 0.17 - t * 1.2 + wp.x * 0.05) * 0.07;
	VERTEX.y += w;
}

void fragment() {
	float t = TIME * (1.0 - calm);
	float h = max(ground(ground_a, rect_a, wp.xz), ground(ground_b, rect_b, wp.xz));
	float dist = length(wp.xz - CAMERA_POSITION_WORLD.xz);
	float near = smoothstep(260.0, 20.0, dist);
	vec2 q = wp.xz * 0.22;
	float n1 = noise(q + vec2(t * 0.25, t * 0.12));
	float n2 = noise(q * 2.3 - vec2(t * 0.3, -t * 0.22));
	float ripple = n1 * 0.6 + n2 * 0.4;
	vec3 col = mix(deep, mid, smoothstep(0.35, 0.75, noise(wp.xz * 0.012 + t * 0.01)));
	col = mix(col, shallow, smoothstep(-3.6, -0.3, h) * 0.85);
	col *= 0.9 + 0.2 * mix(0.5, ripple, near);
	float streak = smoothstep(0.71, 0.76, noise(vec2(wp.x * 0.09 + t * 0.15, wp.z * 0.55)) * 0.6 + ripple * 0.4);
	col = mix(col, foam, streak * 0.35 * near);
	float lap = h + 0.16 * sin(t * 1.1 + noise(wp.xz * 0.3) * 7.0) + (n2 - 0.5) * 0.35;
	float edge = smoothstep(-0.55, -0.12, lap);
	float line = smoothstep(-1.15, -1.0, lap) * smoothstep(-0.8, -0.95, lap);
	col = mix(col, foam, clamp(edge + line * 0.55, 0.0, 1.0) * 0.9);
	ALBEDO = col;
	ROUGHNESS = 0.28;
	SPECULAR = 0.35;
	vec3 bump = normalize(vec3((n1 - 0.5) * 0.35 * near, 1.0, (n2 - 0.5) * 0.35 * near));
	NORMAL = normalize((VIEW_MATRIX * vec4(bump, 0.0)).xyz);
}
