shader_type spatial;
render_mode unshaded, shadows_disabled;
// Brine over salt. White ridges in between a thin mirror. The mirror is worked out, not rendered: the reflected ray meets
// one tall card on which the glass ribbon and the furnace are drawn, and the painted sky behind it.
uniform sampler2D cells : repeat_enable, filter_linear_mipmap;
uniform sampler2D card : repeat_disable, filter_linear;
uniform vec3 card_at;
uniform vec3 card_side;
uniform vec2 card_size = vec2(180.0, 140.0);
uniform vec3 salt : source_color;
uniform vec3 salt_shade : source_color;
uniform vec3 sky_low : source_color;
uniform vec3 sky_mid : source_color;
uniform vec3 sky_top : source_color;
uniform vec3 dark : source_color;
uniform vec3 hot : source_color;
uniform vec3 cold : source_color;
uniform float heat = 1.0;
uniform float wet = 1.0;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 seen(vec3 from, vec3 ray) {
	vec3 col = mix(sky_low, sky_mid, smoothstep(0.0, 0.25, ray.y));
	col = mix(col, sky_top, smoothstep(0.2, 0.9, ray.y));
	vec3 ahead = normalize(cross(vec3(0.0, 1.0, 0.0), card_side));
	float d = dot(card_at - from, ahead) / dot(ray, ahead);
	if (d > 0.0) {
		vec3 hit = from + ray * d;
		vec2 uv = vec2(dot(hit - card_at, card_side) / card_size.x + 0.5, 1.0 - hit.y / card_size.y);
		if (uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0) {
			vec4 c = texture(card, uv);
			col = mix(col, dark, c.g);
			col = mix(col, mix(cold, hot, heat), c.r);
		}
	}
	return col;
}

void fragment() {
	float c1 = texture(cells, wp.xz * 0.062).r;
	float c2 = texture(cells, wp.xz * 0.17 + 0.3).r;
	float dist = length(wp - CAMERA_POSITION_WORLD);
	float ridge = max(1.0 - smoothstep(0.03, 0.12, c1), (1.0 - smoothstep(0.02, 0.09, c2)) * 0.45);
	ridge *= smoothstep(70.0, 20.0, dist);
	float dry = smoothstep(0.42, 0.75, texture(cells, wp.xz * 0.011 + 0.1).r);
	vec3 ray = normalize(wp - CAMERA_POSITION_WORLD);
	vec2 rip = vec2(sin(wp.x * 1.3 + TIME * 0.8 + wp.z * 0.4), sin(wp.z * 1.1 - TIME * 0.7 + wp.x * 0.3)) * 0.006;
	vec3 back = normalize(vec3(ray.x + rip.x, max(-ray.y, 0.015), ray.z + rip.y));
	float gloss = mix(0.45, 0.94, pow(1.0 - clamp(-ray.y, 0.0, 1.0), 3.0)) * wet;
	vec3 floor_col = mix(salt_shade, salt, 0.35 + 0.65 * c2);
	gloss *= 1.0 - max(ridge * 0.85, dry * 0.55);
	ALBEDO = mix(floor_col, seen(wp, back), gloss);
}
