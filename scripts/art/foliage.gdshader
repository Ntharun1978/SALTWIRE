shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Trunks and leaf sprays in one mesh. UV.x below zero marks solid wood. Vertex alpha is how far the wind moves it.
#include "paint.gdshaderinc"
uniform sampler2D leaves : filter_linear_mipmap, repeat_disable;
uniform float calm = 0.0;
varying vec3 tint;
varying float solid_part;
varying float open_sun;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * (1.0 - calm);
	float gust = sin(t * 0.7 + wp.x * 0.04 + wp.z * 0.03) * 0.5 + 0.5;
	float sway = sin(t * 1.3 + wp.x * 0.21 + wp.y * 0.3) + 0.5 * sin(t * 2.9 + wp.z * 0.6 + wp.y);
	VERTEX.xz += vec2(0.16, 0.10) * sway * COLOR.a * (0.4 + gust);
	VERTEX.y += 0.07 * sin(t * 2.3 + wp.x * 0.9 + wp.z * 0.7) * COLOR.a;
	tint = COLOR.rgb * (0.90 + 0.2 * fract(dot(MODEL_MATRIX[3].xz, vec2(0.137, 0.219))));
	solid_part = step(UV.x, -0.5);
	open_sun = under_clouds(wp.xz, TIME);
}

void fragment() {
	vec3 col = tint;
	if (solid_part > 0.5) {
		vec4 mark = texture(paint, vec2(atan(NORMAL.x, NORMAL.z) * 0.3, VERTEX.y * 0.08) + UV * 0.21);
		col *= 0.72 + 0.56 * mark.g;
	} else {
		vec4 leaf = texture(leaves, UV);
		ALPHA = leaf.a;
		ALPHA_SCISSOR_THRESHOLD = 0.42;
		col *= 0.42 + 0.92 * leaf.r;
	}
	ALBEDO = col;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL; // Undo the engine's flip: both faces share the soft normal.
	}
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	AO = sky_open(dot(NORMAL, up));
	AO_LIGHT_AFFECT = 0.0;
	ROUGHNESS = 1.0;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += painted_light(d, ATTENUATION * open_sun, LIGHT_COLOR, 0.32);
	// Leaves glow a little when the sun is behind them.
	float through = pow(max(dot(-VIEW, LIGHT), 0.0), 3.0) * (1.0 - solid_part);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * through * ATTENUATION * open_sun * 0.35;
}
