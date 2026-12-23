shader_type spatial;
// Loose rock, from shore boulders to the stones that break up a cliff. The mesh is round and plain; the breaks are in the picture.
#include "paint.gdshaderinc"
#include "surface.gdshaderinc"
varying vec3 wp;
varying vec3 wn;
varying float open_sun;
varying float foot;
varying float gloss;
varying vec4 haze;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	foot = VERTEX.y;
	open_sun = under_clouds(wp.xz, TIME);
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
	// Lichen in pale coins on dry backs.
	col = mix(col, vec3(0.36, 0.37, 0.29), smoothstep(0.66, 0.74, fine.a * 0.6 + fine.g * 0.4) * smoothstep(0.1, 0.6, n.y) * smoothstep(1.4, 2.4, wp.y) * 0.5);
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
