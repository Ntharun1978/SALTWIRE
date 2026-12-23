shader_type spatial;
// Kiln Sound: warm ash over split basalt, silver salt grass, raked sand, columns of rock, salt where the sea has
// dried, and a glow in the cracks near the kiln. Vertex colour carries the cover map, as in ground.gdshader.
#include "paint.gdshaderinc"
#include "turf.gdshaderinc"
#include "surface.gdshaderinc"
uniform sampler2D cells : repeat_enable, filter_linear_mipmap;
uniform vec3 salt : source_color;
uniform vec3 ash : source_color;
uniform vec3 ash_dark : source_color;
uniform vec3 rock : source_color;
uniform vec3 rock_dark : source_color;
uniform vec3 cliff_warm : source_color;
uniform vec3 yard_sand : source_color;
uniform vec3 yard_sand_dark : source_color;
uniform vec3 ember : source_color;
uniform vec3 hot_at = vec3(0.0);
uniform vec3 flats_at = vec3(0.0);
uniform vec4 yard_at = vec4(0.0, 0.0, 0.0, 13.0);
uniform float heat = 1.0;
varying float open_sun;
varying vec3 wp;
varying vec3 wn;
varying vec4 cover;
varying float gloss;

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
	vec4 big = texture(paint, wp.xz * 0.013 + 0.37);
	vec4 mid = texture(paint, wp.xz * 0.061);
	vec4 fine = texture(paint, wp.xz * 0.29 + 0.17);
	vec4 grit = texture(grit_tex, wp.xz * 0.36);
	float dist = length(wp - CAMERA_POSITION_WORLD);
	float close = smoothstep(90.0, 15.0, dist);
	float mats = mix(grit.a, 0.5, smoothstep(10.0, 45.0, dist));
	float brush = mid.g * 0.30 + fine.g * 0.45 + mid.r * 0.25;
	float plate = texture(cells, wp.xz * 0.083 + 0.21).r;
	vec3 push;
	vec2 face = rock_at(wp, n, 0.17, push);
	vec2 bump = (grit.rg * 2.0 - 1.0) * 0.55;

	// Ash, with bare plates of split stone in patches.
	vec3 top = mix(ash_dark, ash, smoothstep(0.25, 0.75, big.r * 0.6 + brush * 0.5)) * mix(0.62, 1.18, grit.b);
	float bare = smoothstep(0.50, 0.62, texture(paint, wp.xz * 0.019 + 0.11).r + (mid.g - 0.5) * 0.3) * (1.0 - cover.r);
	float split = 1.0 - smoothstep(0.02, 0.13, plate);
	top = mix(top, mix(rock_dark * 0.7, rock * 1.15, face.x), bare * 0.85);
	top = mix(top, rock_dark * 0.7, split * (0.22 + 0.55 * bare) * close);
	// Silver grass takes hold where no one walks.
	float green = smoothstep(0.12, 0.30, cover.a + (brush - 0.5) * 0.3) * (1.0 - bare * 0.7);
	top = mix(top, living * (0.46 + 0.95 * mats), green);
	// Worn ways: pale salt trodden into the ash.
	float worn = smoothstep(0.40, 0.62, cover.r + (brush - 0.5) * 0.42 + (mats - 0.5) * 0.35);
	vec3 earth = mix(yard_sand_dark, yard_sand, smoothstep(0.4, 0.85, cover.r + (fine.r - 0.5) * 0.5));
	float pebble = smoothstep(0.42, 0.62, texture(paint, wp.xz * 0.21).b);
	top = mix(top, mix(earth * mix(0.62, 1.16, grit.b), salt * 0.9, pebble * 0.22), worn * 0.9);
	float px = max(fwidth(wp.x), fwidth(wp.z));
	vec4 fallen = litter(wp.xz, 0.06 + cover.b * 0.6, 0.30 + 0.3 * worn, px, bump);
	top = mix(top, fallen.rgb, fallen.a * 0.92);
	// The yard is raked in rings.
	float r = length(wp.xz - yard_at.xz);
	float in_yard = smoothstep(yard_at.w + 0.6, yard_at.w - 0.4, r + (brush - 0.5)) * step(abs(wp.y - yard_at.y), 0.8);
	float rake = 0.5 + 0.5 * sin(r * 9.0 + mid.r * 1.6);
	top = mix(top, mix(yard_sand_dark, yard_sand * 1.06, 0.35 + 0.65 * rake * smoothstep(40.0, 12.0, dist) + 0.3 * smoothstep(12.0, 40.0, dist)), in_yard);

	// Cliffs: hexagonal columns with lit edges, broken by level beds.
	vec2 side = abs(n.x) > abs(n.z) ? wp.zy : wp.xy;
	float shift = 0.35 * floor(wp.y * 0.21 + big.r * 0.8) + (face.x - 0.5) * 0.10;
	float col = fract(side.x * 0.52 + shift);
	float id = fract(floor(side.x * 0.52 + shift) * 0.618);
	vec3 stone = mix(rock_dark, rock, clamp(0.12 + 0.55 * face.x + (id - 0.5) * 0.45, 0.0, 1.0)) * mix(0.62, 1.18, face.x);
	stone = mix(stone, cliff_warm, smoothstep(0.86, 0.98, col) * 0.22 + smoothstep(0.62, 0.85, face.y) * 0.22);
	stone *= mix(1.0, 0.36, smoothstep(0.10, 0.0, col) * smoothstep(140.0, 40.0, dist));
	stone = mix(stone, turf_deep * mats, smoothstep(0.50, 0.70, n.y * 0.6 + mid.r * 0.4) * 0.6);
	float bed = fract(wp.y * 0.21 + big.r * 0.8);
	stone = mix(stone, cliff_warm * 1.05, smoothstep(0.90, 0.99, bed) * 0.35);
	float flat_part = smoothstep(0.70, 0.86, n.y + (brush - 0.5) * 0.22 + (big.g - 0.5) * 0.12);
	vec3 c = mix(stone, top, flat_part);

	// Salt: a white margin at the sea and round the flats.
	float low = 1.0 - smoothstep(1.0, 2.1, wp.y + (mid.r - 0.5) * 1.8);
	float pan = 1.0 - smoothstep(48.0, 74.0, length(wp.xz - flats_at.xz) + (big.r - 0.5) * 44.0 + (mid.r - 0.5) * 16.0 + (fine.g - 0.5) * 7.0 + (mats - 0.5) * 5.0);
	// Where the brine has shrunk back it leaves a crust, thick at its edge and thin and broken higher up.
	float rise = wp.y - flats_at.y + (mid.r - 0.5) * 0.7 + (fine.g - 0.5) * 0.35;
	float crust = (1.0 - smoothstep(0.02, 0.62, rise)) * (1.0 - smoothstep(78.0, 112.0, length(wp.xz - flats_at.xz)));
	pan = max(pan, crust);
	float white = clamp(max(low, pan * 0.85), 0.0, 1.0) * smoothstep(0.7, 0.85, n.y);
	c = mix(c, salt * mix(0.70, 1.02, grit.b * 0.6 + fine.g * 0.4), white * (1.0 - split * 0.35 * close));
	float dried = clamp(crust * 1.25 - split * 0.5 * close - smoothstep(0.35, 0.75, mid.g * 0.5 + grit.b * 0.5) * (1.0 - crust) * 1.2, 0.0, 1.0) * smoothstep(0.7, 0.85, n.y);
	c = mix(c, vec3(0.80, 0.79, 0.77) * mix(0.70, 1.08, grit.b * 0.5 + fine.g * 0.5), dried * 0.88);
	// Round the brine the ground is dark and wet, with a thin line of fresh crust above it.
	float brine = pan * (1.0 - smoothstep(0.02, 0.22, wp.y - flats_at.y + (grit.b - 0.5) * 0.12));
	c *= 1.0 - 0.18 * brine * flat_part;
	vec3 tide = tide_marks(wp.y, mid.r);
	c = mix(c, vec3(0.045, 0.055, 0.042), tide.y * (1.0 - flat_part) * 0.8);
	c *= mix(1.0, 0.60, tide.x * flat_part) * mix(0.70, 1.0, smoothstep(-1.6, 0.3, wp.y));
	gloss = max(max(tide.x * 0.65, brine * 0.5 * flat_part), split * bare * 0.2);
	vec3 lean = mix(push * 1.1, vec3(bump.x, 0.0, bump.y) * (1.0 - white * 0.5), flat_part);
	n = normalize(n - lean * smoothstep(80.0, 25.0, dist) * 0.8);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float glow = split * smoothstep(75.0, 20.0, length(wp.xz - hot_at.xz)) * heat * step(3.0, wp.y);
	ALBEDO = c * mix(0.64, 1.05, cover.g);
	EMISSION = ember * glow * 0.8 + ALBEDO * thrown_back(n.y);
	AO = sky_open(n.y) * mix(0.66, 1.0, cover.g) * (1.0 - cover.b * 0.35);
	AO_LIGHT_AFFECT = 0.0;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	FOG = air(CAMERA_POSITION_WORLD, wp);
}

void light() {
	DIFFUSE_LIGHT += painted_light(dot(NORMAL, LIGHT), ATTENUATION * open_sun, LIGHT_COLOR, 0.02);
	SPECULAR_LIGHT += glint(NORMAL, VIEW, LIGHT, LIGHT_COLOR, gloss) * ATTENUATION * open_sun;
}
