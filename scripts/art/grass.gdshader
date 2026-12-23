shader_type spatial;
render_mode cull_disabled, specular_disabled, skip_vertex_transform;
// Tufts drawn on crossed cards, each with its own blades (tools/make_ground_textures.py). UV.y is height along the blade.
#include "cover.gdshaderinc"
uniform sampler2D blades : filter_linear_mipmap, repeat_disable;
varying vec3 tone;
varying vec4 haze;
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
	open_sun = under_clouds(xz);
	float gleam = clamp(wind(xz, t).x * 0.55, 0.0, 0.5);
	float vary = fract(seed.w * 23.1);
	// Neighbours differ: some tufts are cool and dark, some yellowed.
	float kin = fract(seed.w * 57.3);
	tone *= mix(vec3(0.74, 0.86, 0.92), vec3(1.10, 1.03, 0.72), kin) * (0.84 + 0.26 * fract(seed.w * 131.9));
	tone = mix(tone * 0.56, mix(tone, turf_sun, 0.06 + 0.24 * vary + gleam * 0.3) * (0.90 + 0.28 * vary), smoothstep(0.0, 0.8, tall));
	// Four tufts lie side by side in the picture.
	UV = vec2((UV.x + floor(fract(seed.w * 91.7) * 4.0)) * 0.25, 1.0 - tall);
	haze = air(CAMERA_POSITION_WORLD, at);
	if (grow <= 0.0) {
		at = vec3(0.0, -50.0, 0.0);
	}
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}

void fragment() {
	vec4 blade = texture(blades, UV);
	ALPHA = blade.a;
	ALPHA_SCISSOR_THRESHOLD = 0.36;
	ALBEDO = mix(tone, turf_pale * 0.8, blade.g * 0.30) * (0.36 + 1.05 * blade.r);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL; // Undo the engine's flip: both faces share the soft normal.
	}
	AO = 0.45 + 0.55 * tall;
	AO_LIGHT_AFFECT = 0.0;
	ROUGHNESS = 1.0;
	FOG = haze;
}

void light() {
	DIFFUSE_LIGHT += painted_light(dot(NORMAL, LIGHT), ATTENUATION * open_sun, LIGHT_COLOR * vec3(0.96, 1.08, 0.80), 0.30);
	DIFFUSE_LIGHT += LIGHT_COLOR * vec3(1.05, 1.15, 0.45) / PI * pow(max(dot(-VIEW, LIGHT), 0.0), 3.0) * ATTENUATION * open_sun * 0.55 * tall;
}
