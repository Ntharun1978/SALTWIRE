shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Sand at the shore, grass on gentle ground, layered rock on cliffs.
uniform vec3 sand : source_color = vec3(0.85, 0.81, 0.71);
uniform vec3 grass : source_color = vec3(0.46, 0.67, 0.51);
uniform vec3 grass_deep : source_color = vec3(0.25, 0.50, 0.41);
uniform vec3 rock : source_color = vec3(0.44, 0.49, 0.48);
uniform vec3 rock_dark : source_color = vec3(0.27, 0.33, 0.33);
varying vec3 wp;
varying vec3 wn;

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
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

void fragment() {
	float big = noise(wp.xz * 0.07);
	float small = noise(wp.xz * 1.3);
	float up = normalize(wn).y;
	vec3 g = mix(grass_deep, grass, smoothstep(0.25, 0.75, big * 0.75 + small * 0.25));
	float band = noise(vec2(wp.y * 1.4 + noise(wp.xz * 0.25) * 2.0, (wp.x + wp.z) * 0.09));
	vec3 r = mix(rock_dark, rock, band);
	vec3 col = mix(r, g, smoothstep(0.72, 0.86, up + (small - 0.5) * 0.10));
	col = mix(sand, col, smoothstep(0.7, 1.7, wp.y + big * 0.8));
	col *= mix(0.72, 1.0, smoothstep(-1.4, 0.35, wp.y));
	ALBEDO = col * (0.92 + 0.16 * small);
	ROUGHNESS = 1.0;
}
