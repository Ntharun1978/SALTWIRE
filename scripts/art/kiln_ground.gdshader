shader_type spatial;
render_mode specular_disabled;
// Kiln Sound: warm ash over split basalt, silver salt grass, raked sand, columns of rock, salt where the sea has
// dried, and a glow in the cracks near the kiln. Vertex colour carries the cover map, as in ground.gdshader.
#include "paint.gdshaderinc"
#include "turf.gdshaderinc"
uniform sampler2D cells : repeat_enable, filter_linear_mipmap_anisotropic;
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

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
	cover = COLOR;
	open_sun = under_clouds(wp.xz, TIME);
}

void fragment() {
	vec3 n = normalize(wn);
	vec4 big = texture(paint, wp.xz * 0.013 + 0.37);
	vec4 mid = texture(paint, wp.xz * 0.061);
	vec4 fine = texture(paint, wp.xz * 0.29 + 0.17);
	float brush = mid.g * 0.30 + fine.g * 0.45 + mid.r * 0.25;
	float plate = texture(cells, wp.xz * 0.083 + 0.21).r;
	float dist = length(wp - CAMERA_POSITION_WORLD);
	float close = smoothstep(90.0, 15.0, dist);

	// Ash, with bare plates of split stone in patches.
	vec3 top = mix(ash_dark, ash, smoothstep(0.25, 0.75, big.r * 0.6 + brush * 0.5)) * (0.88 + 0.24 * fine.g);
	float bare = smoothstep(0.50, 0.62, texture(paint, wp.xz * 0.019 + 0.11).r + (mid.g - 0.5) * 0.3) * (1.0 - cover.r);
	float split = 1.0 - smoothstep(0.02, 0.13, plate);
	top = mix(top, mix(rock, rock_dark, 0.45 - 0.35 * fine.g), bare * 0.85);
	top = mix(top, rock_dark * 0.7, split * (0.22 + 0.55 * bare) * close);
	// Silver grass takes hold where no one walks.
	float green = smoothstep(0.12, 0.30, cover.a + (brush - 0.5) * 0.3) * (1.0 - bare * 0.7);
	top = mix(top, turf_tone(wp.xz, cover) * (0.90 + 0.20 * brush), green);
	// Worn ways: pale salt trodden into the ash.
	float worn = smoothstep(0.40, 0.62, cover.r + (brush - 0.5) * 0.42);
	vec3 earth = mix(yard_sand_dark, yard_sand, smoothstep(0.4, 0.85, cover.r + (fine.r - 0.5) * 0.5));
	float pebble = smoothstep(0.42, 0.62, texture(paint, wp.xz * 0.21).b);
	top = mix(top, mix(earth * (0.84 + 0.26 * fine.g), salt * 0.95, pebble * 0.3), worn * 0.9);
	// The yard is raked in rings.
	float r = length(wp.xz - yard_at.xz);
	float in_yard = smoothstep(yard_at.w + 0.6, yard_at.w - 0.4, r + (brush - 0.5)) * step(abs(wp.y - yard_at.y), 0.8);
	float rake = 0.5 + 0.5 * sin(r * 9.0 + mid.r * 1.6);
	top = mix(top, mix(yard_sand_dark, yard_sand * 1.06, 0.35 + 0.65 * rake * smoothstep(40.0, 12.0, dist) + 0.3 * smoothstep(12.0, 40.0, dist)), in_yard);

	// Cliffs: hexagonal columns with lit edges, broken by level beds.
	vec2 side = abs(n.x) > abs(n.z) ? wp.zy : wp.xy;
	vec4 face = texture(paint, side * vec2(0.075, 0.11));
	float col = fract(side.x * 0.52 + 0.35 * floor(wp.y * 0.21 + face.r * 0.8));
	float id = fract(floor(side.x * 0.52 + 0.35 * floor(wp.y * 0.21 + face.r * 0.8)) * 0.618);
	vec3 stone = mix(rock_dark, rock, clamp(0.25 + 0.55 * smoothstep(0.05, 0.55, col) + (id - 0.5) * 0.5 + (face.g - 0.5) * 0.5, 0.0, 1.0));
	stone = mix(stone, cliff_warm, smoothstep(0.80, 0.97, col) * 0.28);
	stone *= mix(1.0, 0.55, smoothstep(0.09, 0.0, col) * smoothstep(120.0, 40.0, dist));
	float bed = fract(wp.y * 0.21 + face.r * 0.8);
	stone = mix(stone, cliff_warm * 1.05, smoothstep(0.90, 0.99, bed) * 0.35);
	vec3 c = mix(stone, top, smoothstep(0.66, 0.82, n.y + (brush - 0.5) * 0.16));

	// Salt: a white margin at the sea and round the flats.
	float low = 1.0 - smoothstep(1.0, 2.1, wp.y + (mid.r - 0.5) * 1.8);
	float pan = 1.0 - smoothstep(48.0, 74.0, length(wp.xz - flats_at.xz) + (big.r - 0.5) * 34.0);
	float white = clamp(max(low, pan * 0.85), 0.0, 1.0) * smoothstep(0.7, 0.85, n.y);
	c = mix(c, salt * (0.86 + 0.18 * fine.g), white * (1.0 - split * 0.35 * close));
	c *= mix(0.70, 1.0, smoothstep(-1.6, 0.3, wp.y));
	float glow = split * smoothstep(75.0, 20.0, length(wp.xz - hot_at.xz)) * heat * step(3.0, wp.y);
	ALBEDO = c * mix(0.82, 1.05, cover.g);
	EMISSION = ember * glow * 0.8;
	AO = sky_open(n.y) * mix(0.70, 1.0, cover.g) * (1.0 - cover.b * 0.25);
	AO_LIGHT_AFFECT = 0.0;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += painted_light(dot(NORMAL, LIGHT), ATTENUATION * open_sun, LIGHT_COLOR, 0.12);
}
