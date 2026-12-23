shader_type spatial;
// Loose rock, from shore boulders to the stones that break up a cliff. The mesh is round and plain; the breaks are in the picture.
#include "paint.gdshaderinc"
#include "surface.gdshaderinc"
varying vec3 wp;
varying vec3 wn;
uniform float column = 0.0; // 1 for basalt that stands in drums. The mesh is then 1 m high and scaled.
varying float open_sun;
varying float own;
varying float foot;
varying float gloss;
varying vec4 haze;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Stones are stretched, columns by ten times and more, so the slope has to be stretched the other way.
	mat3 m = mat3(MODEL_MATRIX);
	wn = normalize(m * (NORMAL / vec3(dot(m[0], m[0]), dot(m[1], m[1]), dot(m[2], m[2]))));
	foot = VERTEX.y * mix(1.0, length(MODEL_MATRIX[1].xyz), column);
	own = fract(dot(MODEL_MATRIX[3].xz, vec2(0.731, 1.173)));
	open_sun = under_clouds(wp.xz);
	haze = air(CAMERA_POSITION_WORLD, wp);
}

void fragment() {
	vec3 n = normalize(wn);
	float dist = length(wp - CAMERA_POSITION_WORLD);
	vec3 push;
	vec2 face = rock_at(wp, n, 0.30, push);
	vec4 fine = texture(paint, wp.xz * 0.31 + wp.y * 0.23);
	vec3 col = COLOR.rgb * mix(0.36, 1.32, face.x) * mix(0.82, 1.14, face.y);
	col = mix(col, col * vec3(1.12, 0.96, 0.80), smoothstep(0.55, 0.85, face.y) * 0.7);
	if (column > 0.5) { // It cooled in drums, cracked across, and the edges have worn pale.
		float drum = foot * 0.62 + own * 7.0 + (face.y - 0.5) * 0.30;
		float crack = smoothstep(0.06, 0.012, abs(fract(drum) - 0.5)) * (1.0 - smoothstep(0.5, 0.8, abs(n.y))) * (1.0 - smoothstep(40.0, 110.0, dist));
		float tone = fract(sin(floor(drum + 0.5) * 12.7 + own * 91.0) * 43.7);
		col *= (0.80 + 0.42 * tone) * (1.0 - 0.55 * crack);
		n = normalize(n + vec3(0.0, sign(fract(drum) - 0.5) * 0.35, 0.0) * smoothstep(0.16, 0.04, abs(fract(drum) - 0.5)) * (1.0 - abs(n.y)));
	}
	// Lichen in pale coins on dry backs.
	col = mix(col, vec3(0.36, 0.37, 0.29), smoothstep(0.66, 0.74, fine.a * 0.6 + fine.g * 0.4) * smoothstep(0.1, 0.6, wn.y) * smoothstep(1.4, 2.4, wp.y) * 0.5);
	vec3 tide = tide_marks(wp.y, fine.r);
	col = mix(col, vec3(0.040, 0.055, 0.034), tide.y * 0.84);
	col = mix(col, vec3(0.44, 0.43, 0.38), tide.z * smoothstep(0.55, 0.72, fine.g) * 0.5);
	n = normalize(n - push * (1.0 - smoothstep(25.0, 90.0, dist)) * 0.95);
	gloss = max(tide.x * 0.72, air_drift.z * 0.25);
	ALBEDO = col;
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	EMISSION = col * thrown_back(n.y) + air_haze.rgb * pow(1.0 - max(dot(n, v), 0.0), 4.0) * gloss * 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// Dark where it sinks into the ground.
	AO = sky_open(n.y) * mix(0.42, 1.0, smoothstep(-0.25, 0.55, foot)) * mix(0.55, 1.0, face.x);
	AO_LIGHT_AFFECT = 0.25;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	FOG = haze;
}

void light() {
	DIFFUSE_LIGHT += painted_light(dot(NORMAL, LIGHT), ATTENUATION * open_sun, LIGHT_COLOR, 0.0);
	SPECULAR_LIGHT += glint(NORMAL, VIEW, LIGHT, LIGHT_COLOR, gloss) * ATTENUATION * open_sun;
}
