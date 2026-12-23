shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, depth_draw_never;
// Clear air, sun, and clouds photographed once from a real slab of cloud (tools/make_sky.py), on a dome that follows the camera.
#include "paint.gdshaderinc"
#include "sky_tone.gdshaderinc"
uniform sampler2D clouds : filter_linear, repeat_disable;
uniform vec3 cloud_lit : source_color;
uniform vec3 cloud_shade : source_color;
uniform float calm = 0.0;
varying vec3 dir;

// The two halves of the sky lie one above the other in the picture.
vec4 clouds_at(float turn, float row) {
	turn = fract(turn);
	float half_no = step(0.5, turn);
	vec2 uv = vec2(turn * 2.0 - half_no, clamp(1.0 - row, 0.002, 0.998));
	uv.x = clamp(uv.x, 0.0006, 0.9994);
	return textureLod(clouds, vec2(uv.x, (uv.y + half_no) * 0.5), 0.0);
}

void vertex() {
	dir = VERTEX;
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	vec3 d = normalize(dir);
	float y = max(d.y, 0.0);
	vec3 col = sky_tone(d);
	float s = max(dot(d, sun_dir), 0.0);
	float t = TIME * (1.0 - calm);

	float turn = atan(d.x, d.z) / 6.28318 + 0.5 + t * 0.000045;
	float row = pow(y, 0.6667);
	// Small billows that turn slowly keep the picture sharp and alive.
	vec2 fine = vec2(turn * 24.0, row * 6.0);
	vec4 curl = textureLod(paint, fine + t * 0.0011, 0.0);
	vec4 curl_b = textureLod(paint, fine * 2.3 - t * 0.0017, 0.0);
	vec2 bend = vec2(curl.a + curl_b.a * 0.5 - 0.75, curl_b.a + curl.r * 0.5 - 0.7);
	vec4 c = clouds_at(turn + bend.x * 0.0016, row + bend.y * 0.010 * smoothstep(0.02, 0.2, row));
	float cover = smoothstep(0.02, 0.98, c.b + (curl_b.a - 0.5) * 0.16 * c.b * (1.0 - c.b) * 4.0);

	// Thin edges in front of the sun light up.
	float rim = pow(s, 14.0) * (1.0 - c.b) * 0.9 + pow(s, 3.0) * 0.16;
	vec3 cloud = cloud_shade * c.g * 0.80 + cloud_lit * (pow(c.r, 0.80) * 0.92 + rim);
	cloud = mix(cloud, mix(low, middle_air, 0.35), c.a * 0.72);
	float disc = smoothstep(0.99952, 0.99972, s);
	col += sun * disc * 1.6;
	col = mix(col, cloud, cover * (1.0 - disc * 0.3));

	// The foot of the sky sinks into the same haze as the land.
	ALBEDO = mix(col, air_colour(normalize(vec3(d.x, 0.0, d.z) + 0.00001)), air_skyline(d.y));
}
