shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
// Islands on the horizon. They sink into the same haze as everything else, but never quite: a landmark must lead a sailor home.
#include "paint.gdshaderinc"
varying vec3 wp;
varying float code;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	code = COLOR.a;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float lit = step(abs(code - 0.2), 0.05);
	vec4 face = texture(paint, vec2(wp.x + wp.z, wp.y * 1.4) * 0.011);
	ALBEDO = COLOR.rgb * (0.62 + 0.62 * face.g) * (1.0 - lit);
	EMISSION = COLOR.rgb * lit * 1.5;
	AO = sky_open((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	AO_LIGHT_AFFECT = 0.0;
	ROUGHNESS = 1.0;
	vec4 haze = air(CAMERA_POSITION_WORLD, wp);
	haze.a = min(haze.a, 0.80 - lit * 0.45);
	FOG = haze;
}

void light() {
	DIFFUSE_LIGHT += painted_light(dot(NORMAL, LIGHT), 1.0, LIGHT_COLOR, 0.2);
}
