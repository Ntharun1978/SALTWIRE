shader_type spatial;
render_mode cull_disabled, specular_disabled, fog_disabled, shadows_disabled;
// Islands on the horizon. They keep their colour through the air: the haze is painted here, thick at the
// waterline and thin at the top, and fades out when the player sails close.
#include "paint.gdshaderinc"
uniform vec3 fog : source_color;
uniform vec3 mid : source_color;
uniform float grain = 0.0;
varying float up;
varying float code;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	code = COLOR.a;
	up = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float far = smoothstep(120.0, 620.0, -VERTEX.z);
	float haze = far * mix(0.74, 0.26, smoothstep(0.0, 95.0, up));
	vec3 air = mix(fog, mid, smoothstep(10.0, 130.0, up));
	float lit = step(abs(code - 0.2), 0.05);
	haze *= 1.0 - lit * 0.75;
	ALBEDO = COLOR.rgb * (1.0 - haze) * (1.0 - lit);
	EMISSION = air * haze + COLOR.rgb * lit * 1.5 + COLOR.rgb * (1.0 - haze) * 0.10;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += painted_light(dot(NORMAL, LIGHT), 1.0, LIGHT_COLOR, 0.35);
}
