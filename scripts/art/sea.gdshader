shader_type spatial;
render_mode unshaded, shadows_disabled;
// One moving sheet. One shore map of the whole world tells it how deep the water is, so it needs no depth buffer: clear jade
// shallows with a net of light, lapping foam at the shore, and a sheen of the real sky further out.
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

float floor_at(vec2 p) {
	return textureLod(shore, (p - shore_rect.xy) / shore_rect.zw, 0.0).r * 8.0 - 6.0;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * (1.0 - calm);
	float open = smoothstep(-0.6, -4.0, floor_at(wp.xz));
	swell = sin(wp.x * 0.13 + wp.z * 0.06 + t * 0.95) * 0.55 + sin(wp.z * 0.21 - t * 1.25 + wp.x * 0.07) * 0.45;
	open_sun = under_clouds(wp.xz, TIME);
	VERTEX.y += swell * mix(0.05, 0.17, open);
}

void fragment() {
	float t = TIME * (1.0 - calm);
	vec2 xz = wp.xz;
	float h = floor_at(xz);
	float dist = distance(wp, CAMERA_POSITION_WORLD);
	float near = 1.0 - smoothstep(30.0, 260.0, dist);
	vec4 w1 = texture(water, xz * 0.021 + t * vec2(0.010, 0.006));
	vec4 w2 = texture(water, xz * 0.067 - t * vec2(0.009, 0.014));
	vec4 w3 = texture(water, xz * 0.0043 + t * 0.0016);
	vec2 lean = (w1.rg - 0.5) * 0.9 + (w2.rg - 0.5) * 0.9 * near + (w3.rg - 0.5) * 0.5;
	vec3 n = normalize(vec3(-lean.x * 0.55, 1.0, -lean.y * 0.55));
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);

	// Body colour by depth, with slow drifting shoals of tone.
	float drift = w3.b;
	vec3 col = mix(deep, mid, smoothstep(0.25, 0.75, drift * 0.6 + w1.b * 0.4));
	float lagoon = smoothstep(-5.0, -0.9, h + (w1.b - 0.5) * 0.7);
	col = mix(col, shallow, lagoon * 0.92);
	float clear = smoothstep(-1.9, -0.12, h);
	float net = min(texture(water, xz * 0.085 + lean * 0.05 + t * 0.013).a, texture(water, xz * 0.074 + 0.4 - t * 0.011).a + 0.25);
	vec3 seen = bed * (0.80 + 0.55 * net * near);
	col = mix(col, seen, clear * mix(0.62, 0.95, smoothstep(-0.7, 0.0, h)));
	col += shallow * net * near * lagoon * (1.0 - clear) * 0.16;
	col *= 0.90 + 0.16 * (swell * 0.5 + 0.5) + (w2.b - 0.5) * 0.12 * near;

	col *= mix(0.72, 1.0, (open_sun - 0.48) / 0.52);

	// Sky sheen.
	float grazing = pow(1.0 - max(dot(n, v), 0.0), 4.0);
	vec3 r = reflect(-v, n);
	r.y = abs(r.y);
	col = mix(col, sky_tone(normalize(r)), clamp(grazing * 0.80 + 0.04, 0.0, 0.80) * (1.0 - clear * 0.5));

	// Sun on the ripples, as a broken path of glints.
	float spec = max(dot(normalize(v + sun_dir), normalize(vec3(n.x * 1.6, n.y, n.z * 1.6))), 0.0);
	float chips = w1.b * w2.b;
	chips *= open_sun;
	col += sun * smoothstep(0.985, 0.998, spec) * smoothstep(0.24, 0.42, chips) * 0.85;
	col += sun * pow(spec, 60.0) * 0.10;

	// Foam: a solid lip at the shore, two lacy lines rolling in, and a few crests in open water.
	float lace = texture(water, xz * 0.12 + lean * 0.10 + t * vec2(0.007, -0.004)).a * 0.6 + texture(water, xz * 0.27 - t * 0.006).a * 0.55;
	float wob = (w1.b - 0.5) * 1.1 + (w2.b - 0.5) * 0.4;
	float d = -h + wob * 0.55;
	float lap = 0.10 * sin(t * 0.8 + w3.b * 20.0);
	float lip = smoothstep(0.02, 0.07, d + lap) * (1.0 - smoothstep(0.10, 0.24, d + lap)) * smoothstep(0.12, 0.42, lace + 0.12);
	float roll = fract(d * 0.62 + t * 0.085 + w3.b * 2.0);
	float line = smoothstep(0.70, 0.90, roll) * smoothstep(1.0, 0.965, roll) * smoothstep(2.9, 0.4, d) * step(0.0, d);
	float wash = line * smoothstep(0.10, 0.50, lace + (0.5 - w2.b) * 0.3 + smoothstep(1.4, 0.2, d) * 0.3);
	float spread = smoothstep(1.1, 0.1, d) * smoothstep(0.38, 0.66, lace) * 0.55;
	float crest = smoothstep(0.80, 0.93, w1.b * 0.62 + w3.b * 0.25 + swell * 0.12 + 0.05) * smoothstep(0.22, 0.60, lace) * near * smoothstep(-2.5, -4.5, h);
	float white = clamp(max(max(lip, wash), max(spread, crest * 0.75)), 0.0, 1.0);
	col = mix(col, foam, white * 0.94);
	ALBEDO = col;

	// The far edge melts into the painted horizon.
	vec3 flat_dir = normalize(vec3(-v.x, 0.001, -v.z));
	float haze = 1.0 - exp(-dist * 0.00135);
	haze = max(haze, smoothstep(700.0, 1450.0, dist));
	FOG = vec4(sky_tone(flat_dir), haze);
}
