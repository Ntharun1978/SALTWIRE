shader_type spatial;
// Black reef: hexagonal basalt pavement on the flats, folded rock on the walls, weed in the damp hollows.
uniform vec3 reef : source_color;
uniform vec3 reef_dark : source_color;
uniform vec3 reef_light : source_color;
uniform vec3 weed : source_color;
uniform vec3 nacre : source_color;
#include "paint.gdshaderinc"
#include "turf.gdshaderinc"
#include "surface.gdshaderinc"
uniform float tile = 1.25;
varying vec3 wp;
varying vec3 wn;
varying float gloss;
varying float open_sun;
varying vec4 cover; // As in ground.gdshader: worn, open, shade, grass.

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

// Cell centre in xy, distance to the seam in z.
vec3 hexes(vec2 p) {
	const vec2 s = vec2(1.0, 1.7320508);
	vec2 a = mod(p, s) - s * 0.5;
	vec2 b = mod(p - s * 0.5, s) - s * 0.5;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	vec2 q = abs(g);
	return vec3(p - g, 0.5 - max(dot(q, s * 0.5), q.x));
}

varying vec3 living;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
	cover = COLOR;
	open_sun = under_clouds(wp.xz);
	living = turf_tone(wp.xz, cover);
}

void fragment() {
	vec3 n = normalize(wn);
	float up = n.y;
	float far = smoothstep(26.0, 80.0, length(VERTEX));
	vec3 push;
	vec2 face = rock_at(wp, n, 0.22, push);
	vec4 grit = texture(grit_tex, wp.xz * 0.36);
	vec2 bent = wp.xz / tile + (vec2(noise(wp.xz * 0.35), noise(wp.zx * 0.35 + 7.0)) - 0.5) * 0.7;
	vec3 h = hexes(bent);
	float pick = hash(floor(h.xy * 7.0 + 0.5));
	float seam = smoothstep(0.015, 0.07, h.z);
	float big = noise(wp.xz * 0.05);
	vec3 flat_col = mix(reef_dark, reef, mix(pick, 0.5, far) * 0.9 + big * 0.25);
	flat_col = mix(flat_col, reef_light, step(0.9, pick) * 0.6 * (1.0 - far));
	flat_col *= mix(mix(0.38, 1.0, seam), 0.90, far) * mix(0.58, 1.22, face.x);
	float damp = smoothstep(0.52, 0.72, noise(wp.xz * 0.11 + 3.0) * 0.7 + noise(wp.xz * 0.9) * 0.3);
	flat_col = mix(flat_col, weed * mix(0.40, 1.15, grit.a), damp * smoothstep(0.9, 2.2, wp.y) * (1.0 - smoothstep(5.0, 9.0, wp.y)) * 0.85);
	// Soil has gathered between the drums where things grow, and feet have ground shells to a pale way over them.
	vec4 grit_b = texture(grit_tex, mat2(vec2(0.081, 0.053), vec2(-0.053, 0.081)) * wp.xz);
	float soil = smoothstep(0.30, 0.75, cover.a + (grit.b - 0.5) * 0.35 + (big - 0.5) * 0.7 - (pick - 0.5) * 0.35 * (1.0 - far));
	vec3 mossy = living * (0.46 + 0.90 * mix(grit.a * 0.65 + grit_b.a * 0.35, 0.5, far));
	flat_col = mix(flat_col, mossy, soil * 0.88);
	float worn = smoothstep(0.34, 0.62, cover.r + (grit_b.b - 0.5) * 0.45 + (grit.b - 0.5) * 0.30);
	vec3 way = mix(vec3(0.19, 0.165, 0.14), vec3(0.42, 0.385, 0.335), grit.b * 0.6 + grit_b.b * 0.4) * mix(0.72, 1.0, seam);
	flat_col = mix(flat_col, way, worn * 0.90);
	vec2 press = (grit.rg * 2.0 - 1.0) * 0.5;
	float px = max(fwidth(wp.x), fwidth(wp.z));
	vec4 fallen = litter(wp.xz, 0.05 + 0.15 * soil, 0.22 + 0.3 * worn, px, press);
	flat_col = mix(flat_col, fallen.rgb, fallen.a * 0.9);
	push = mix(push, vec3(press.x, 0.0, press.y), max(soil, worn) * smoothstep(0.70, 0.84, up));
	seam = mix(seam, 1.0, max(soil, worn) * 0.8);
	float band = noise(vec2(wp.y * 0.9 + noise(wp.xz * 0.21) * 2.4, (wp.x - wp.z) * 0.12));
	vec3 wall = mix(reef_dark, mix(reef, reef_light, 0.25), band * band * 0.7 + face.x * 0.6) * mix(0.50, 1.35, face.x);
	if (air_glow.w > 0.5 && up < 0.84) { // Ledges as big as houses, for arches and far walls.
		vec3 broad_push;
		vec2 broad_face = rock_at(wp.zyx, n.zyx, 0.045, broad_push);
		wall *= 0.62 + 0.80 * broad_face.x;
		push += broad_push.zyx * 1.1 * (1.0 - smoothstep(0.70, 0.84, up));
	}
	wall = mix(wall, reef_light, smoothstep(0.55, 0.82, face.y) * 0.5);
	vec3 col = mix(wall, flat_col, smoothstep(0.70, 0.84, up));
	float edge = wp.y + big * 0.7 + (noise(wp.xz * 0.8) - 0.5) * 0.5;
	col = mix(mix(reef_light, reef, noise(wp.xz * 2.1) * 0.7), col, smoothstep(0.55, 1.25, edge));
	vec3 tide = tide_marks(wp.y, noise(wp.xz * 0.6));
	col = mix(col, vec3(0.040, 0.055, 0.038), tide.y * 0.7);
	col = mix(col, reef_light * 1.3, tide.z * smoothstep(0.55, 0.85, grit.b) * 0.5);
	gloss = max(tide.x * 0.75, 0.42 * (1.0 - max(soil, worn)) * step(0.6, pick) * smoothstep(0.7, 0.84, up) * (1.0 - far));
	n = normalize(n - push * mix(1.0, 0.65, far) * 0.85 * mix(0.5, 1.0, seam));
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	ALBEDO = col;
	EMISSION = col * thrown_back(up) + air_haze.rgb * pow(1.0 - max(dot(n, v), 0.0), 4.0) * gloss * 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	AO = sky_open(up) * mix(0.6, 1.0, face.x);
	AO_LIGHT_AFFECT = 0.0;
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	FOG = air(CAMERA_POSITION_WORLD, wp);
}

void light() {
	DIFFUSE_LIGHT += painted_light(dot(NORMAL, LIGHT), ATTENUATION * open_sun, LIGHT_COLOR, 0.0);
	SPECULAR_LIGHT += glint(NORMAL, VIEW, LIGHT, LIGHT_COLOR, gloss) * ATTENUATION * open_sun;
}
