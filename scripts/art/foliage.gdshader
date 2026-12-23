shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Trunks and leaf sprays in one mesh. UV.x below zero marks solid wood. Vertex alpha is how far the wind moves it.
#include "paint.gdshaderinc"
uniform sampler2D leaves : filter_linear_mipmap, repeat_disable;
uniform float calm = 0.0;
varying vec3 tint;
varying float solid_part;
varying float open_sun;
varying vec4 haze;
varying float vary;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * (1.0 - calm);
	float gust = sin(t * 0.7 + wp.x * 0.04 + wp.z * 0.03) * 0.5 + 0.5;
	float sway = sin(t * 1.3 + wp.x * 0.21 + wp.y * 0.3) + 0.5 * sin(t * 2.9 + wp.z * 0.6 + wp.y);
	VERTEX.xz += vec2(0.16, 0.10) * sway * COLOR.a * (0.4 + gust);
	VERTEX.y += 0.07 * sin(t * 2.3 + wp.x * 0.9 + wp.z * 0.7) * COLOR.a;
	solid_part = step(UV.x, -0.5);
	// No two trees are the same green: one leans to yellow, the next to blue, some are darker.
	float kin = fract(dot(MODEL_MATRIX[3].xz, vec2(0.137, 0.219)));
	float age = fract(dot(MODEL_MATRIX[3].xz, vec2(0.571, 0.327)));
	tint = COLOR.rgb * (0.88 + 0.32 * age);
	tint *= mix(vec3(1.0), mix(vec3(0.74, 0.96, 1.12), vec3(1.16, 1.04, 0.80), kin), (1.0 - solid_part) * step(COLOR.r, COLOR.g));
	open_sun = under_clouds(wp.xz);
	haze = air(CAMERA_POSITION_WORLD, wp);
	vary = fract(dot(floor(wp * 0.9), vec3(0.371, 0.713, 0.531)));
}

void fragment() {
	vec3 col = tint;
	if (solid_part > 0.5) {
		vec4 mark = texture(paint, vec2(atan(NORMAL.x, NORMAL.z) * 0.3, VERTEX.y * 0.08) + UV * 0.21);
		col *= 0.42 + 0.98 * mark.g;
	} else {
		vec4 leaf = texture(leaves, UV);
		ALPHA = leaf.a;
		ALPHA_SCISSOR_THRESHOLD = 0.42;
		col *= 0.26 + 1.16 * leaf.r;
		// Young leaves are paler, old ones a little brown.
		col = mix(col, col * vec3(1.22, 1.06, 0.72), smoothstep(0.55, 0.95, leaf.r) * 0.6 + vary * 0.22);
	}
	ALBEDO = col;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL; // Undo the engine's flip: both faces share the soft normal.
	}
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	AO = sky_open(dot(NORMAL, up));
	AO_LIGHT_AFFECT = 0.0;
	EMISSION = ALBEDO * thrown_back(dot(NORMAL, up)) * 0.7;
	if (solid_part < 0.5 && tint.r < tint.g) { // Daylight soaks through a green crown from every side, so its shade is never black.
		EMISSION += vec3(0.0105, 0.0190, 0.0045) * AO * (0.4 + 1.2 * ALPHA);
	}
	ROUGHNESS = 1.0;
	FOG = haze;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float green = (1.0 - solid_part) * step(tint.r, tint.g * 1.04);
	DIFFUSE_LIGHT += painted_light(d, ATTENUATION * open_sun, LIGHT_COLOR * mix(vec3(1.0), vec3(0.96, 1.06, 0.80), green), 0.32);
	// Leaves glow a little when the sun is behind them.
	float through = pow(max(dot(-VIEW, LIGHT), 0.0), 3.0) * (1.0 - solid_part);
	DIFFUSE_LIGHT += LIGHT_COLOR * mix(vec3(1.05, 0.92, 0.90), vec3(1.05, 1.15, 0.50), green) / PI * through * ATTENUATION * open_sun * 0.75;
}
