shader_type spatial;
// Beach, turf, trodden earth and cliffs in one pass. Vertex colour carries the cover map: worn, open, shade, grass.
#include "paint.gdshaderinc"
#include "turf.gdshaderinc"
#include "surface.gdshaderinc"
uniform vec3 path : source_color;
uniform vec3 path_edge : source_color;
uniform vec3 beach : source_color;
uniform vec3 beach_wet : source_color;
uniform vec3 cliff : source_color;
uniform vec3 cliff_warm : source_color;
uniform vec3 cliff_dark : source_color;
uniform vec3 cliff_lilac : source_color;
uniform vec3 moss : source_color;
varying float open_sun;
varying vec3 wp;
varying vec3 wn;
varying vec4 cover;
varying float gloss;
varying vec3 living; // The tone of the turf changes over metres, so the corners of the ground know enough.

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
	cover = COLOR;
	open_sun = under_clouds(wp.xz);
	living = turf_tone(wp.xz, cover);
}

void fragment() {
	vec3 n = normalize(wn);
	float dist = length(wp - CAMERA_POSITION_WORLD);
	vec4 broad = texture(paint, wp.xz * 0.019 + 0.37);
	vec4 mid = texture(paint, wp.xz * 0.083);
	vec4 grit = texture(grit_tex, wp.xz * 0.34);
	vec4 grit_b = texture(grit_tex, mat2(vec2(0.081, 0.053), vec2(-0.053, 0.081)) * wp.xz);
	float stones = grit.b * 0.65 + grit_b.b * 0.35;
	vec2 bump = (grit.rg * 2.0 - 1.0) * 0.9 + (grit_b.rg * 2.0 - 1.0) * 0.5;

	// Turf: matted blades over earth, thin and dry where it is open, dark where it is damp.
	float mat_near = mix(grit.a, 0.5, smoothstep(10.0, 45.0, dist));
	float mats = mat_near * 0.7 + grit_b.a * 0.3;
	vec3 grass = living * (0.50 + 0.92 * mats) * mix(0.88, 1.10, broad.g);

	// Trodden earth: darker and packed in the middle, loose stones towards its ragged edge.
	float rag = (mid.r - 0.5) * 0.42 + (mid.g - 0.5) * 0.22 + (mats - 0.5) * 0.50;
	float worn = smoothstep(0.42, 0.60, cover.r + rag);
	vec3 earth = mix(path_edge, path, smoothstep(0.28, 0.78, stones * 0.8 + (broad.r - 0.5) * 0.7 + 0.10));
	earth *= mix(0.66, 1.16, stones) * mix(0.80, 1.08, broad.g);
	float damp = smoothstep(0.62, 0.36, broad.r + (mid.g - 0.5) * 0.12) * air_drift.z;
	earth *= mix(1.0, 0.58, damp);
	vec3 col = mix(grass, earth, worn);
	bump *= mix(0.25, 0.75, worn);

	float px = max(fwidth(wp.x), fwidth(wp.z));
	vec4 fallen = litter(wp.xz, 0.10 + cover.b * 0.8 + 0.25 * (1.0 - cover.g), 0.16 + worn * (1.0 - worn) * 2.0 + 0.2 * worn, px, bump);
	col = mix(col, fallen.rgb, fallen.a * 0.92);

	// Sand: dry and pale above the last tide, dark and shining below it, a line of shells and weed between.
	float reach = wp.y + (broad.r - 0.5) * 0.8 + (mid.g - 0.5) * 0.22;
	float on_sand = 1.0 - smoothstep(0.95, 1.45, reach + (mats - 0.5) * 0.5);
	vec3 tide = tide_marks(wp.y, mid.r);
	vec3 sand = mix(beach_wet, beach, smoothstep(0.15, 0.85, mid.g * 0.5 + stones * 0.5)) * (0.80 + 0.30 * mid.g);
	float ripple = sin(wp.y * 34.0 + mid.r * 11.0 + broad.r * 21.0);
	float wrack = smoothstep(0.16, 0.0, abs(reach - 0.92 - (mid.r - 0.5) * 0.3)) * smoothstep(0.48, 0.72, grit_b.b * 0.5 + mid.g * 0.5);
	sand = mix(sand, sand * vec3(0.48, 0.44, 0.40), wrack);
	sand *= mix(1.0, 0.56, tide.x);
	float shells = smoothstep(0.80, 0.95, grit.b) * smoothstep(0.2, 0.7, reach) * 0.5;
	sand = mix(sand, beach * 1.15, shells);
	col = mix(col, sand, on_sand);
	bump = mix(bump, bump * 0.35 + vec2(ripple * 0.05 * smoothstep(30.0, 8.0, dist)), on_sand);

	// Slopes slip and wash out: earth, scree and roots show between the turf, and runnels cut the sand.
	float slope = smoothstep(0.94, 0.80, n.y);
	float slipped = slope * smoothstep(0.62, 0.74, mid.r * 0.55 + broad.g * 0.30 + grit_b.b * 0.30) * (1.0 - on_sand);
	vec3 scree = mix(path_edge * 0.62, mix(cliff, cliff_warm, broad.r), smoothstep(0.35, 0.75, stones)) * mix(0.55, 1.15, grit.b);
	col = mix(col, scree, slipped * 0.85);
	float bank = slope * on_sand;
	if (bank * air_glow.w > 0.01) {
		float across = (wp.x * n.z - wp.z * n.x) / max(length(n.xz), 0.05);
		float runnel = texture(paint, vec2(across * 0.16, wp.y * 0.035 + broad.r * 0.2)).g;
		col *= mix(1.0, 0.62 + 0.62 * runnel, bank);
		col = mix(col, cliff_dark * (0.7 + 0.8 * stones), bank * smoothstep(0.66, 0.80, grit_b.b * 0.6 + mid.g * 0.4) * 0.8);
	}
	bump = mix(bump, bump * 1.5, max(slipped, bank));

	// Bare rock wherever the ground stands too steep for soil, and ribs of it break through lower down.
	float steep = 1.0 - smoothstep(0.63 + 0.15 * on_sand, 0.81 + 0.13 * on_sand, n.y + (mid.g - 0.5) * 0.26 + (mats - 0.5) * 0.10 + (broad.r - 0.5) * 0.18);
	vec3 lean = vec3(bump.x, 0.0, bump.y);
	if (steep > 0.002) {
		vec3 push;
		vec2 face = rock_at(wp, n, 0.16, push);
		float beds = texture(paint, vec2((wp.x + wp.z) * 0.006, wp.y * 0.058 + broad.r * 0.12)).r;
		vec3 rock = mix(cliff_dark, cliff, smoothstep(0.10, 0.55, face.x));
		rock = mix(rock, cliff_warm, smoothstep(0.42, 0.72, beds * 0.6 + face.y * 0.4) * 0.75);
		rock = mix(rock, cliff_lilac, smoothstep(0.62, 0.86, face.y) * 0.45);
		rock *= mix(0.42, 1.24, face.x);
		// Water runs down the face and leaves dark tracks.
		float track = texture(paint, vec2((wp.x - wp.z) * 0.11, wp.y * 0.012)).g;
		rock *= mix(1.0, 0.66, smoothstep(0.55, 0.80, track) * 0.7);
		float mossy = smoothstep(0.54, 0.74, n.y * 0.55 + mid.r * 0.40 + (face.x - 0.5) * 0.25) * smoothstep(1.0, 2.6, wp.y);
		rock = mix(rock, mix(moss, cliff_warm, 0.45) * (0.32 + 0.75 * mats), mossy * 0.8);
		rock = mix(rock, vec3(0.075, 0.090, 0.060), tide.y * 0.62);
		rock = mix(rock, beach * 0.80, tide.z * smoothstep(0.52, 0.80, grit.b) * 0.35);
		col = mix(col, rock, steep);
		lean = mix(lean, push * 1.15, steep);
	}

	float close = 1.0 - smoothstep(25.0, 80.0, dist);
	// Puddles lie flat in the worn hollows and hold the sky.
	float pool = smoothstep(0.80, 0.98, damp) * worn * smoothstep(0.96, 0.99, n.y) * (1.0 - on_sand) * smoothstep(0.50, 0.38, mid.r);
	n = normalize(n - lean * close * (1.0 - pool) * 0.85);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float grazing = pow(1.0 - max(dot(n, v), 0.0), 4.0);
	col *= mix(1.0, 0.45, pool);
	col *= mix(0.62, 1.0, smoothstep(-1.6, 0.1, wp.y));
	float wet = max(max(tide.x * max(on_sand, steep), damp * worn * 0.55), pool);
	gloss = wet * mix(0.55, 0.95, pool);
	float up = n.y;
	ALBEDO = col * mix(0.74, 1.05, cover.g);
	EMISSION = air_haze.rgb * grazing * wet * mix(0.35, 0.80, pool) + ALBEDO * thrown_back(up);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	AO = sky_open(up) * mix(0.66, 1.0, cover.g) * (1.0 - cover.b * 0.32) * mix(0.80, 1.0, stones);
	AO_LIGHT_AFFECT = 0.0;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	FOG = air(CAMERA_POSITION_WORLD, wp);
}

void light() {
	DIFFUSE_LIGHT += painted_light(dot(NORMAL, LIGHT), ATTENUATION * open_sun, LIGHT_COLOR, 0.02);
	SPECULAR_LIGHT += glint(NORMAL, VIEW, LIGHT, LIGHT_COLOR, gloss) * ATTENUATION * open_sun;
}
