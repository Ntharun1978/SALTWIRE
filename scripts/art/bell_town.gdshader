shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Bellwake's boats and tower. Boats rock out of step with each other. Vertex alpha 0.2 marks lamp glass.
// A wave of light runs from the harbour mouth to the spire: glass glows and lamplight pools on the timber.
uniform float bob = 0.0;
uniform float calm = 0.0;
uniform vec2 mouth;
uniform float wave = 0.0;
uniform vec3 lamp : source_color = vec3(0.85, 0.78, 0.93);
varying vec3 wp;
varying float code;
varying float lit;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	code = COLOR.a;
	vec3 foot = MODEL_MATRIX[3].xyz;
	float ph = fract(dot(foot.xz, vec2(0.0731, 0.1173))) * 6.283;
	float t = TIME * (1.0 - calm);
	VERTEX.y += bob * (sin(t * 0.9 + ph) * 0.07 + VERTEX.x * sin(t * 0.73 + ph * 1.7) * 0.024 + VERTEX.z * sin(t * 0.61 + ph * 2.3) * 0.009);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float turn = (distance(wp.xz, mouth) + wp.y) / 330.0 + ph * 0.012;
	lit = smoothstep(turn, turn + 0.05, wave) * (1.0 + 1.4 * smoothstep(turn + 0.16, turn + 0.04, wave));
}

void fragment() {
	float g = noise(wp * vec3(1.7, 3.1, 1.7));
	vec3 col = COLOR.rgb * (0.88 + 0.24 * g);
	float wet = smoothstep(0.55, 0.0, wp.y);
	col = mix(col, col * vec3(0.35, 0.5, 0.6), wet * 0.75);
	ROUGHNESS = 0.95;
	bool glass = code > 0.15 && code < 0.25;
	if (glass) {
		ALBEDO = col * 0.35;
		EMISSION = COLOR.rgb * lit * 1.15;
	} else {
		ALBEDO = col;
		float pool = smoothstep(0.42, 0.85, noise(wp * vec3(0.21, 0.30, 0.21) + 4.0)) * smoothstep(16.0, 1.0, wp.y);
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		EMISSION = col * lamp * min(lit, 1.4) * (0.10 + pool * 0.95) + col * rim * 0.12;
	}
}
