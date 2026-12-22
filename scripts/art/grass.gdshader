shader_type spatial;
render_mode cull_disabled, specular_disabled, skip_vertex_transform;
// Tufts of tapered blades. UV.y is height along the blade.
#include "cover.gdshaderinc"
varying vec3 tone;
varying float tall;
varying float open_sun;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	vec2 xz = place(seed.xy);
	vec4 cover = cover_at(xz);
	float grow = reach(xz) * step(seed.z, cover.a * want);
	float y = ground_at(xz);
	float turn = seed.w * 6.2832;
	float big = size * (0.65 + 0.7 * fract(seed.w * 7.3)) * mix(0.75, 1.25, cover.b) * smoothstep(0.02, 0.5, cover.a);
	vec3 p = VERTEX * big * grow;
	p.xz = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p.xz;
	tall = UV.y;
	float bend = tall * tall * big;
	float t = TIME * (1.0 - calm);
	p.xz += wind(xz, t) * bend * 0.42;
	vec2 away = xz + p.xz - walker.xz;
	float push = smoothstep(1.3, 0.2, length(away)) * step(abs(walker.y - y), 1.6);
	p.xz += normalize(away + 0.001) * push * bend * 0.8;
	p.y -= push * bend * 0.35;
	// Blade feet follow the slope.
	float foot = ground_at(xz + p.xz * (1.0 - tall));
	vec3 at = vec3(xz.x, mix(y, foot, 1.0 - tall), xz.y) + p;
	float e = 0.6;
	vec3 n = normalize(vec3(ground_at(xz - vec2(e, 0.0)) - ground_at(xz + vec2(e, 0.0)), 2.0 * e, ground_at(xz - vec2(0.0, e)) - ground_at(xz + vec2(0.0, e))));
	tone = turf_tone(xz, cover);
	open_sun = under_clouds(xz, TIME);
	float gleam = clamp(wind(xz, t).x * 0.55, 0.0, 0.5);
	float vary = fract(seed.w * 23.1);
	tone = mix(tone * 0.66, mix(tone, turf_pale, 0.12 + 0.30 * vary + gleam * 0.5) * (0.86 + 0.26 * vary), smoothstep(0.0, 0.8, tall));
	if (grow <= 0.0) {
		at = vec3(0.0, -50.0, 0.0);
	}
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}

void fragment() {
	ALBEDO = tone;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL; // Undo the engine's flip: both faces share the soft normal.
	}
	AO = 0.72 + 0.28 * tall;
	AO_LIGHT_AFFECT = 0.0;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += painted_light(dot(NORMAL, LIGHT), ATTENUATION * open_sun, LIGHT_COLOR, 0.12);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * pow(max(dot(-VIEW, LIGHT), 0.0), 3.0) * ATTENUATION * open_sun * 0.25 * tall;
}
