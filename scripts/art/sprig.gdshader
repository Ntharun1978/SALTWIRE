shader_type spatial;
render_mode cull_disabled, specular_disabled, skip_vertex_transform;
// Ferns, broad leaves and flowers from the leaf sheet, placed like the grass. Pebbles use the solid part.
#include "cover.gdshaderinc"
uniform sampler2D leaves : filter_linear_mipmap, repeat_disable;
uniform vec3 tint_a : source_color = vec3(1.0);
uniform vec3 tint_b : source_color = vec3(1.0);
uniform vec3 likes = vec3(0.0); // How much it wants paths, open ground and shade.
uniform float stiff = 0.0;
varying vec3 tone;
varying float solid_part;
varying float open_sun;
varying vec4 haze;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	vec2 xz = place(seed.xy);
	vec4 cover = cover_at(xz);
	float drift = texture(paint, xz * 0.021 + 0.5).r;
	float liked = clamp(dot(likes, cover.rgb), 0.0, 1.0) * smoothstep(0.35, 0.62, drift);
	float grow = reach(xz) * step(seed.z, liked * want) * mix(step(0.12, cover.a), 1.0, stiff);
	float y = ground_at(xz);
	grow *= step(0.4, y);
	float turn = seed.w * 6.2832;
	float big = size * (0.6 + 0.8 * fract(seed.w * 7.3));
	vec3 p = VERTEX * big * grow;
	mat2 spin = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	p.xz = spin * p.xz;
	float t = TIME * (1.0 - calm);
	float bend = COLOR.a * big * (1.0 - stiff);
	p.xz += wind(xz, t) * bend * 0.22;
	vec2 away = xz + p.xz - walker.xz;
	p.xz += normalize(away + 0.001) * smoothstep(1.4, 0.2, length(away)) * step(abs(walker.y - y), 1.6) * bend * 0.5;
	vec3 at = vec3(xz.x, y, xz.y) + p;
	if (grow <= 0.0) {
		at = vec3(0.0, -50.0, 0.0);
	}
	vec3 n = NORMAL;
	n.xz = spin * n.xz;
	n = mix(normalize(n + vec3(0.0, 1.1, 0.0)), n, step(UV.x, -0.5)); // Leaves are lit as part of the turf, never as black cut-outs.
	tone = pow(COLOR.rgb, vec3(2.2)) * mix(tint_a, tint_b, step(0.55, fract(seed.w * 13.7))) * mix(1.0, 0.92, cover.b);
	solid_part = step(UV.x, -0.5);
	open_sun = under_clouds(xz);
	haze = air(CAMERA_POSITION_WORLD, at);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}

void fragment() {
	vec3 col = tone;
	if (solid_part < 0.5) {
		vec4 leaf = texture(leaves, UV);
		ALPHA = leaf.a;
		ALPHA_SCISSOR_THRESHOLD = 0.42;
		col *= 0.36 + 1.02 * leaf.r;
	} else {
		col *= 0.62 + 0.62 * texture(paint, VERTEX.xy * 1.7 + tone.rg * 7.0).g;
	}
	ALBEDO = col;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL; // Undo the engine's flip: both faces share the soft normal.
	}
	AO = 1.0;
	EMISSION = col * (0.05 + 0.05 * air_glow.rgb) * (1.0 - solid_part) * open_sun; // Leaves are thin: some light comes through.
	AO_LIGHT_AFFECT = 0.0;
	ROUGHNESS = 1.0;
	FOG = haze;
}

void light() {
	DIFFUSE_LIGHT += painted_light(dot(NORMAL, LIGHT), ATTENUATION * open_sun, LIGHT_COLOR, 0.5);
}
