shader_type spatial;
render_mode unshaded, shadows_disabled;
// Brine over salt. White ridges in between a thin mirror. The mirror is worked out, not rendered: the reflected ray meets
// one tall card on which the glass ribbon and the furnace are drawn, and the painted sky behind it.
#include "paint.gdshaderinc"
#include "surface.gdshaderinc"
uniform sampler2D cells : repeat_enable, filter_linear_mipmap;
uniform sampler2D card : repeat_disable, filter_linear;
uniform sampler2D ground_map : repeat_disable, filter_linear;
uniform vec4 rect; // centre x, centre z, size in metres, samples per side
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
varying flat vec2 mid_at;

void vertex() {
	mid_at = MODEL_MATRIX[3].xz;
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
	vec4 broad = texture(paint, wp.xz * 0.013);
	vec4 crust = texture(grit_tex, wp.xz * 0.31);
	float c1 = texture(cells, wp.xz * 0.062 + (broad.rg - 0.5) * 0.10).r;
	float c2 = texture(cells, wp.xz * 0.17 + 0.3 + (broad.gr - 0.5) * 0.12).r;
	float dist = length(wp - CAMERA_POSITION_WORLD);
	float close = smoothstep(80.0, 18.0, dist);
	// Broken, crumbling rims of salt, some of them already drowned.
	float rim = (1.0 - smoothstep(0.02, 0.13, c1 + (crust.b - 0.5) * 0.09)) * smoothstep(0.25, 0.55, broad.r + 0.1);
	float ridge = max(rim, (1.0 - smoothstep(0.02, 0.09, c2 + (crust.b - 0.5) * 0.07)) * 0.35) * close;
	float deep = smoothstep(0.62, 0.30, texture(cells, wp.xz * 0.011 + 0.1).r * 0.6 + broad.r * 0.4);
	vec3 ray = normalize(wp - CAMERA_POSITION_WORLD);
	float t = TIME;
	vec2 rip = (texture(paint, wp.xz * vec2(0.21, 0.13) + t * vec2(0.013, 0.021)).rg - 0.5) + (texture(paint, wp.zx * vec2(0.09, 0.05) - t * vec2(0.009, 0.006)).gr - 0.5);
	rip *= 0.045 * smoothstep(120.0, 10.0, dist);
	vec3 back = normalize(vec3(ray.x + rip.x, max(-ray.y + rip.y * 0.3, 0.02), ray.z + rip.y));
	float graze = 0.03 + 0.97 * pow(1.0 - clamp(-ray.y, 0.0, 1.0), 4.0);
	// Under the brine the salt floor shows, blue-grey where the water is deeper.
	vec3 dry_salt = mix(salt_shade * 0.72, salt * 0.92, crust.b) * mix(0.82, 1.0, broad.g);
	vec3 under = mix(dry_salt * vec3(0.62, 0.72, 0.74), salt_shade * vec3(0.20, 0.30, 0.34), deep * 0.85);
	// The brine runs out thinly over its shore: no hard line where it meets the ground.
	float under_it = wp.y - texture(ground_map, ((wp.xz - rect.xy) / rect.z * (rect.w - 1.0) + 0.5) / rect.w + 0.5 * (rect.w - 1.0) / rect.w).r;
	// The brine ends in a ragged line of tongues and puddles, never along the edge of the sheet it is drawn on.
	vec2 off = abs(wp.xz - mid_at) + (broad.rg - 0.5) * 26.0 + (crust.b - 0.5) * 2.0;
	if (under_it < 0.012 + (crust.b - 0.40) * 0.13 + (broad.g - 0.5) * 0.10 || max(off.x, off.y) > 54.0 + (c1 - 0.3) * 6.0) {
		discard;
	}
	float shore_k = smoothstep(0.0, 0.16, under_it + (crust.b - 0.5) * 0.10 + (broad.r - 0.5) * 0.06);
	float sheet = clamp((1.0 - ridge * 1.15) * wet, 0.0, 1.0) * mix(0.25, 1.0, shore_k);
	under = mix(dry_salt * vec3(0.80, 0.79, 0.76), under, shore_k);
	vec3 col = mix(under, seen(wp, back), clamp(graze + 0.16 * deep, 0.0, 0.95));
	col = mix(dry_salt * under_clouds(wp.xz), col, smoothstep(0.1, 0.55, sheet));
	float s = max(dot(back, air_sun.xyz), 0.0);
	col += air_glow.rgb * pow(s, 260.0) * 3.0 * sheet;
	ALBEDO = col;
	FOG = air(CAMERA_POSITION_WORLD, wp);
}
