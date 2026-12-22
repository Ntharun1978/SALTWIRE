shader_type spatial;
render_mode specular_disabled;
// Glazed ceramic and glass: vertex colour under a hard, wet highlight. Brass and leather parts share it.
// `ghost` turns it into an image of itself. `frost` draws a white breath along the outline. `heat` lights it from inside.
#include "paint.gdshaderinc"
uniform float flash = 0.0;
uniform float ghost = 0.0;
uniform float frost = 0.0;
uniform float heat = 0.0;
uniform vec3 frost_colour : source_color = vec3(0.92, 0.97, 1.0);
uniform vec3 molten : source_color;
varying vec3 op;
varying float code;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	code = COLOR.a;
	op = VERTEX;
}

void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float line = step(0.82, fract(FRAGCOORD.y * 0.125 - TIME * 1.6));
	float slip = step(0.985, fract(sin(floor(TIME * 9.0) * 12.99) * 43758.5));
	vec4 cloud = texture(paint, op.xy * 0.23 + op.z * 0.17);
	vec3 col = COLOR.rgb * (0.84 + 0.32 * cloud.g);
	ALBEDO = mix(col, vec3(1.0), flash);
	ROUGHNESS = 0.3;
	EMISSION = col * pow(rim, 3.0) * 0.45 + frost_colour * (frost * smoothstep(0.35, 0.75, rim) * 0.9 + flash * 0.4);
	EMISSION += molten * heat * (0.35 + 0.65 * cloud.r) * (1.0 - rim * 0.6);
	if (code < 0.25) { // Lamps and embers, see Art.GLOW.
		EMISSION += COLOR.rgb * 0.95;
	}
	EMISSION += ghost * col * 0.25 * line;
	AO = sky_open(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz).y);
	AO_LIGHT_AFFECT = 0.0;
	if (ghost > 0.0 && (line * slip > 0.5 || fract(FRAGCOORD.y * 0.5) * ghost > 1.25 - rim * 0.45)) {
		discard;
	}
}

void light() {
	DIFFUSE_LIGHT += painted_light(dot(NORMAL, LIGHT), ATTENUATION, LIGHT_COLOR, 0.10);
	float s = max(dot(normalize(VIEW + LIGHT), NORMAL), 0.0);
	SPECULAR_LIGHT += LIGHT_COLOR / PI * ATTENUATION * (smoothstep(0.955, 0.985, s) * 1.1 + pow(s, 14.0) * 0.22);
}
