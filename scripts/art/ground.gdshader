shader_type spatial;
render_mode specular_disabled;
// Beach, turf, worn paths and layered cliffs in one pass. Vertex colour carries the cover map.
#include "paint.gdshaderinc"
#include "turf.gdshaderinc"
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

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
	cover = COLOR;
	open_sun = under_clouds(wp.xz, TIME);
}

void fragment() {
	vec3 n = normalize(wn);
	vec4 mid = texture(paint, wp.xz * 0.061);
	vec4 fine = texture(paint, wp.xz * 0.29 + 0.17);
	float brush = mid.g * 0.30 + fine.g * 0.45 + mid.r * 0.25;
	vec3 col = turf_tone(wp.xz, cover) * (0.90 + 0.20 * brush);

	// Paths: packed earth with pale stones and a ragged grass edge.
	float worn = smoothstep(0.40, 0.62, cover.r + (brush - 0.5) * 0.42 + (mid.r - 0.5) * 0.25);
	vec3 earth = mix(path_edge, path, smoothstep(0.42, 0.85, cover.r + (fine.r - 0.5) * 0.5));
	float pebble = smoothstep(0.42, 0.62, texture(paint, wp.xz * 0.21).b);
	earth = mix(earth * (0.84 + 0.26 * fine.g), path * 1.08, pebble * 0.35);
	col = mix(col, earth, worn);

	// Beach up to about a metre, broken by the brush marks.
	float shore = wp.y + (mid.r - 0.5) * 1.1 + (brush - 0.5) * 0.7;
	vec3 sand = beach * (0.93 + 0.12 * fine.g);
	float ripple = sin(wp.y * 26.0 + mid.r * 14.0) * 0.5 + 0.5;
	sand = mix(sand, beach_wet, smoothstep(0.62, 0.10, wp.y + (mid.r - 0.5) * 0.4));
	sand *= 1.0 - 0.07 * ripple * smoothstep(0.9, 0.1, wp.y);
	col = mix(sand, col, smoothstep(0.85, 1.35, shore));

	// Cliffs: tilted beds of rock, each with a lit lip and a shaded foot.
	vec3 an = abs(n);
	vec2 side = an.x > an.z ? wp.zy : wp.xy;
	vec4 face = texture(paint, side * vec2(0.075, 0.11));
	vec4 chip = texture(paint, side * vec2(0.17, 0.23) + 0.4);
	float steep = 1.0 - smoothstep(0.66, 0.80, n.y + (brush - 0.5) * 0.16);
	float bed = wp.y * 0.42 + mid.r * 1.3 + face.r * 0.9 + wp.x * 0.012;
	float b = fract(bed);
	float id = fract(floor(bed) * 0.381966 + 0.2);
	vec3 rock = mix(cliff_warm, cliff, smoothstep(0.25, 0.55, id));
	rock = mix(rock, cliff_lilac, smoothstep(0.72, 0.86, id) * 0.8);
	float facet = chip.b * 0.55 + face.b * 0.45;
	rock = mix(cliff_dark, rock, clamp(0.22 + b * 0.75 + (facet - 0.35) * 0.9, 0.0, 1.0));
	rock = mix(rock, cliff_warm * 1.18, smoothstep(0.80, 0.97, b) * 0.55);
	rock *= 0.90 + 0.2 * chip.g;
	float mossy = smoothstep(0.52, 0.70, mid.r * 0.5 + n.y * 0.55 + (chip.g - 0.5) * 0.35) * smoothstep(1.0, 2.6, wp.y);
	rock = mix(rock, moss * (0.8 + 0.3 * chip.g), mossy * 0.75);
	col = mix(col, rock, steep);

	// Bumps from the same marks, by screen derivatives, so no extra texture is read.
	float bump = steep * (facet * 0.55 + b * 0.30) + (1.0 - steep) * fine.r * 0.05;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 slope = sign(det) * (dFdx(bump) * r1 + dFdy(bump) * r2);
	float close = 1.0 - smoothstep(30.0, 90.0, -VERTEX.z);
	NORMAL = normalize(abs(det) * NORMAL - slope * close * 0.8 + NORMAL * 0.00001);

	col *= mix(0.70, 1.0, smoothstep(-1.6, 0.1, wp.y));
	ALBEDO = col * mix(0.80, 1.06, cover.g);
	AO = sky_open(n.y) * mix(0.66, 1.0, cover.g) * (1.0 - cover.b * 0.25);
	AO_LIGHT_AFFECT = 0.0;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += painted_light(dot(NORMAL, LIGHT), ATTENUATION * open_sun, LIGHT_COLOR, 0.12);
}
