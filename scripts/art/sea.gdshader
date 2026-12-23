shader_type spatial;
render_mode unshaded, shadows_disabled;
// One moving sheet. One shore map of the whole world tells it how deep the water is, so it needs no depth buffer. Light that
// enters dies away with depth, red first; what is left mirrors the sky more the lower one looks.
#include "paint.gdshaderinc"
#include "sky_tone.gdshaderinc"
uniform sampler2D water : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 deep : source_color;
uniform vec3 mid : source_color;
uniform vec3 shallow : source_color;
uniform vec3 bed : source_color;
uniform vec3 foam : source_color;
uniform sampler2D shore : filter_linear, repeat_disable; // Ground from -6 to +2 m for the whole world.
uniform vec4 shore_rect; // west edge x, north edge z, width, depth
uniform float calm = 0.0;
varying vec3 wp;
varying float swell;
varying float open_sun;
varying float surf; // 1 on coasts that face open water, 0 in canals and pools

float floor_at(vec2 p) {
	return textureLod(shore, (p - shore_rect.xy) / shore_rect.zw, 0.0).r * 8.0 - 6.0;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * (1.0 - calm);
	float open = smoothstep(-0.6, -4.0, floor_at(wp.xz));
	swell = sin(wp.x * 0.13 + wp.z * 0.06 + t * 0.95) * 0.55 + sin(wp.z * 0.21 - t * 1.25 + wp.x * 0.07) * 0.45;
	open_sun = under_clouds(wp.xz, TIME);
	float lowest = min(min(floor_at(wp.xz + vec2(26.0, 0.0)), floor_at(wp.xz - vec2(26.0, 0.0))), min(floor_at(wp.xz + vec2(0.0, 26.0)), floor_at(wp.xz - vec2(0.0, 26.0))));
	surf = smoothstep(-1.6, -4.2, lowest);
	VERTEX.y += swell * mix(0.05, 0.17, open);
}

void fragment() {
	float t = TIME * (1.0 - calm);
	vec2 xz = wp.xz;
	float h = floor_at(xz);
	float dist = distance(wp, CAMERA_POSITION_WORLD);
	float near = 1.0 - smoothstep(20.0, 190.0, dist);
	float mids = 1.0 - smoothstep(120.0, 700.0, dist);
	// Long swell, wind waves and ripples, each turned against the others so that no square repeats.
	vec4 w1 = texture(water, mat2(vec2(0.0214, 0.0065), vec2(-0.0065, 0.0214)) * xz + t * vec2(0.0095, 0.0055));
	vec4 w2 = texture(water, mat2(vec2(0.061, -0.041), vec2(0.041, 0.061)) * xz - t * vec2(0.009, 0.015));
	vec4 w3 = texture(water, xz * 0.0043 + t * 0.0016);
	vec4 w4 = texture(water, mat2(vec2(0.17, 0.13), vec2(-0.13, 0.17)) * xz + t * vec2(0.021, -0.017));
	vec2 lean = (w3.rg - 0.5) * 0.55 + (w1.rg - 0.5) * 0.75 * mids + (w2.rg - 0.5) * 0.46 * near + (w4.rg - 0.5) * 0.20 * near * near;
	float still = mix(0.45, 1.0, smoothstep(-0.1, -2.5, h)) * mix(0.42, 1.0, surf);
	vec3 n = normalize(vec3(-lean.x * 0.42 * still, 1.0, -lean.y * 0.42 * still));
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);

	// What the water itself looks like: the bed through it, then its own colour.
	float down = max(-h, 0.0) + 0.02;
	float path = down * (1.0 + 0.9 * (1.0 - v.y));
	vec3 left = exp(-path * vec3(1.35, 0.42, 0.36));
	float gust = smoothstep(0.30, 0.75, w3.b * 0.7 + w1.b * 0.3);
	vec3 body = mix(deep, mid, gust * 0.55 + 0.10);
	body = mix(body, shallow, exp(-down * 0.42) * 0.62);
	float net = min(texture(water, xz * 0.085 + lean * 0.05 + t * 0.013).a, w4.a + 0.35);
	vec3 seen = bed * (0.66 + 0.75 * net * near) * mix(0.80, 1.1, w2.b);
	vec3 col = mix(body, seen * mix(shallow, vec3(1.0), left), left.g);
	col *= mix(0.62, 1.0, (open_sun - 0.48) / 0.52);
	// Light comes through the backs of the waves.
	col += shallow * max(swell, 0.0) * smoothstep(0.52, 0.80, w1.b) * 0.10 * near;

	// Fresnel for water, softened far away where the waves are smaller than a pixel.
	float facing = max(dot(n, v), 0.0);
	float mirror = 0.02 + 0.98 * pow(1.0 - facing, 5.0);
	mirror = min(mirror, mix(0.62, 0.90, near));
	vec3 r = reflect(-v, n);
	r.y = abs(r.y) + 0.02;
	vec3 sky = sky_tone(normalize(r)) * mix(0.86, 1.04, w3.r);
	col = mix(col, sky, mirror);

	// The sun's road: many small mirrors near by, one soft sheen far off.
	float spec = max(dot(normalize(v + sun_dir), n), 0.0);
	float road = pow(spec, 420.0) * 3.2 * near + pow(spec, 90.0) * 0.30;
	road *= 0.4 + 1.2 * smoothstep(0.35, 0.75, w4.b * 0.6 + w2.b * 0.4);
	col += sun * road * open_sun;

	// Foam: a thin lace at the lip, lines that roll in and break up, and torn crests in open water.
	float lace = texture(water, xz * 0.12 + lean * 0.10 + t * vec2(0.007, -0.004)).a * 0.6 + texture(water, xz * 0.31 - t * 0.006).a * 0.55;
	float bubbles = lace * 0.75 + (w4.b - 0.5) * 0.7;
	float d = -h + ((w1.b - 0.5) * 1.1 + (w2.b - 0.5) * 0.4) * 0.55 * mix(0.35, 1.0, surf);
	float lap = 0.10 * sin(t * 0.8 + w3.b * 20.0);
	float lip = smoothstep(0.0, 0.05, d + lap) * (1.0 - smoothstep(0.05, 0.24, d + lap)) * smoothstep(0.18, 0.58, bubbles) * mix(0.35, 1.0, surf);
	float roll = fract(d * 0.62 + t * 0.085 + w3.b * 2.0);
	float line = smoothstep(0.62, 0.93, roll) * smoothstep(1.0, 0.95, roll) * smoothstep(2.2, 0.3, d) * step(0.0, d);
	float wash = line * smoothstep(0.26, 0.74, bubbles + smoothstep(1.0, 0.1, d) * 0.22);
	float spread = smoothstep(0.7, 0.05, d) * smoothstep(0.36, 0.82, bubbles) * 0.40;
	float crest = smoothstep(0.86, 0.99, w1.b * 0.62 + w3.b * 0.25 + swell * 0.12 + 0.05) * smoothstep(0.30, 0.74, bubbles) * mids * smoothstep(-2.5, -4.5, h);
	float white = clamp(max(max(lip, wash * surf), max(spread * surf, crest * 0.55)), 0.0, 1.0);
	col = mix(col, foam * mix(0.70, 0.96, (open_sun - 0.48) / 0.52), white * 0.86);
	ALBEDO = col;

	vec4 haze = air(CAMERA_POSITION_WORLD, wp);
	haze.a = max(haze.a, smoothstep(520.0, 1450.0, dist));
	FOG = haze;
}
