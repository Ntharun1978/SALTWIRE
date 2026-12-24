shader_type spatial;
render_mode cull_back, alpha_to_coverage;
// A face: skin, eyes, lashes, teeth and tongue in one draw call, for the Mobile renderer. The body is drawn by figure.gdshader.
// COLOR.rgb is the paint and COLOR.a the open sky over the spot. `relief` holds the fine shape of the skin and `touch` where it is
// lip, blood, hair and grain. For eyes UV2 is the direction on the ball, for lashes the place along the lid and along the hair.
uniform float flash = 0.0;
uniform vec3 flash_colour : source_color = vec3(1.0);
uniform vec2 gaze = vec2(0.0);
uniform vec3 brow_colour : source_color = vec3(0.1);
uniform vec3 root_colour : source_color = vec3(0.1);
// How much of the scalp's hair and of a beard shows on the skin itself.
uniform float crown = 1.0;
uniform float beard = 0.0;
uniform sampler2D relief : filter_linear_mipmap, repeat_disable, hint_default_white;
uniform sampler2D touch : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform sampler2D coils : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform sampler2DArray grain : filter_linear_mipmap, repeat_enable;
#include "paint.gdshaderinc"
varying flat int kind;
varying vec4 info;
varying vec4 haze;
varying float open_sun;
varying vec3 smooth_n;
varying vec3 fill;
varying float rough;
varying float shine;
varying float open;

const int SKIN = 0;
const int HAIR = 6;
const int EYE = 8;
const int COIL = 11;
const int STRAND = 12;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	info = CUSTOM0;
	kind = int(CUSTOM0.r * 15.0 + 0.5);
	vec3 at_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	haze = air(CAMERA_POSITION_WORLD, at_world);
	open_sun = under_clouds(at_world.xz);
}

float speck(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5);
}

float ripple(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(speck(i), speck(i + vec2(1, 0)), f.x), mix(speck(i + vec2(0, 1)), speck(i + vec2(1, 1)), f.x), f.y);
}

vec3 eye_paint(vec2 d, vec3 hue) {
	// Turn the ball: `d` is seen from the front, the iris has moved to where the person looks.
	vec2 q = (d - gaze * vec2(-0.30, 0.22)) / 0.485;
	float r = length(q);
	float a = atan(q.y, q.x);
	float fibre = ripple(vec2(a * 13.0, r * 2.6)) * 0.55 + ripple(vec2(a * 31.0, r * 4.0 + 7.0)) * 0.45;
	vec3 c = hue * (0.22 + 0.95 * fibre) * mix(0.75, 1.25, smoothstep(0.80, 0.45, r));
	// Light that falls through the clear front gathers at the far side of the iris.
	c *= 0.72 + 0.60 * smoothstep(0.5, -0.8, q.y);
	c *= 1.0 - 0.80 * smoothstep(0.76, 1.0, r);
	c = mix(vec3(0.003), c, smoothstep(0.35, 0.43, r));
	vec3 white = mix(vec3(0.47, 0.43, 0.40), vec3(0.36, 0.17, 0.14), smoothstep(0.55, 1.0, abs(d.x)) * 0.6);
	return mix(c, white, smoothstep(0.90, 1.08, r));
}

void fragment() {
	vec3 face_n = normalize(NORMAL);
	vec3 n = face_n;
	vec3 hue = COLOR.rgb;
	float ao = COLOR.a;
	float hold = 1.0;
	shine = 0.024;
	rough = 0.5;
	if (kind == SKIN) {
		vec4 deep = texture(relief, UV);
		vec4 on = texture(touch, UV);
		vec2 xy = (deep.rg * 2.0 - 1.0);
		n = normalize(TANGENT * xy.x + BINORMAL * xy.y + face_n);
		ao = deep.b;
		// The game's colour grade adds a little saturation, which would turn skin orange.
		hue = mix(vec3(dot(hue, vec3(0.3, 0.5, 0.2))), hue, 0.86);
		vec3 red = hue * vec3(0.90, 0.50, 0.50) + vec3(0.016, 0.002, 0.003);
		hue = mix(hue, red, on.g);
		vec3 lip = hue * vec3(0.62, 0.40, 0.46) + vec3(0.022, 0.006, 0.010);
		hue = mix(hue, lip, on.r * 0.85);
		hue *= (0.10 + 1.80 * on.a) * 0.86;
		// Hair roots above, the shadow of a beard below. A shaven chin only turns a little darker and cooler.
		float roots = mix(mix(deep.a, smoothstep(0.05, 0.55, deep.a), beard) * beard, deep.a * crown, info.a);
		hue = mix(hue, mix(brow_colour * 0.8, root_colour, info.a), clamp(roots * 0.94, 0.0, 1.0));
		hue = mix(hue, brow_colour, clamp(on.b * 0.94, 0.0, 1.0));
		// Deep shade on skin is brown, not orange.
		hue = mix(vec3(dot(hue, vec3(0.3, 0.5, 0.2))) * vec3(1.30, 0.93, 0.78), hue, 0.45 + 0.55 * smoothstep(0.10, 0.70, ao));
		rough = mix(0.56 + (0.5 - on.a) * 0.4, 0.36, on.r);
		rough = mix(rough, 0.75, max(on.b, roots));
		// A thin ear or nose lets a little light through where one looks along the skin.
		float edge = 1.0 - clamp(dot(face_n, VIEW), 0.0, 1.0);
		hue *= 1.0 + 0.25 * edge * edge * edge;
	} else if (kind == EYE) {
		hue = eye_paint(UV2, hue);
		vec3 bounce = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, face_n), 0.0)).xyz;
		// The upper lid and its lashes shade the ball, and the sky shows in its wet front.
		float lid = mix(0.40, 1.0, smoothstep(0.42, 0.02, UV2.y)) * mix(0.55, 1.0, smoothstep(0.05, 0.55, ao));
		hue = hue * lid + vec3(0.10, 0.12, 0.14) * smoothstep(0.25, 0.75, bounce.y) * lid * ao;
		// The brightest patch of sky, always there: an eye without it looks lifeless.
		vec2 spark = (UV2 - gaze * vec2(-0.30, 0.22)) / 0.485 - vec2(-0.26, 0.30);
		hue += vec3(0.75, 0.80, 0.85) * smoothstep(0.24, 0.10, length(spark * vec2(1.0, 0.85))) * smoothstep(0.62, 0.40, UV2.y);
		ao = max(ao, 0.35);
		rough = 0.12;
		shine = 0.04;
	} else if (kind == HAIR) {
		// Single lashes, thinner towards their tips.
		float low = step(1.5, UV2.x);
		float many = mix(38.0, 19.0, low);
		float t = (UV2.x - 2.0 * low) * many + UV2.y * UV2.y * 0.8;
		float one = abs(fract(t) - 0.5) * 2.0;
		float wide = mix(0.85, 0.0, clamp(UV2.y * (1.0 + 0.7 * low), 0.0, 1.0)) * mix(0.75, 1.0, speck(vec2(floor(t), low)));
		float far = clamp(fwidth(t) * 1.2, 0.0, 1.0);
		hold = mix(smoothstep(wide, wide - 0.35, one), mix(0.62, 0.25, low) - UV2.y * 0.6, far);
		hold = max(hold, step(UV2.y, 0.20) * (1.0 - low));
		rough = 0.8;
	} else if (kind == STRAND) {
		// The strands of a beard, cut where each one ends, as in figure.gdshader.
		vec4 g = texture(grain, vec3(UV2, 6.0));
		float thin = texture(grain, vec3(UV2 * vec2(2.7, 1.0) + vec2(0.37, 0.21), 6.0)).a;
		float reach = mix(min(g.a, thin + 0.30), 0.46, 0.8 * smoothstep(0.6, 2.4, length(fwidth(UV2)) * 74.0));
		hold = clamp(0.52 + reach - info.b + 0.24 * (1.0 - smoothstep(0.10, 0.42, info.b)), 0.0, 1.0);
		vec2 fine = (g.rg * 2.0 - 1.0) * 0.75;
		n = normalize(TANGENT * fine.x + BINORMAL * fine.y + face_n);
		hue *= 0.45 + 1.3 * g.b;
		rough = 0.75;
		shine = 0.010;
	} else if (kind == COIL) {
		// Shells of a ball of curls. UV.x is the height of the shell: only the hairs that reach it show. The core is solid.
		vec4 curl = texture(coils, UV2);
		float near = 1.0 - smoothstep(0.02, 0.10, fwidth(UV2.x));
		hold = UV.x < 0.0 ? 1.0 : clamp(0.42 + (mix(0.55, curl.r, 0.3 + 0.7 * near) - 0.02 - UV.x * 0.93) * 6.0, 0.0, 1.0);
		hue *= mix(0.9, 0.35 + 1.1 * curl.g, near) * (0.30 + 1.15 * max(UV.x, 0.0));
		n = normalize(face_n + (curl.g - 0.5) * 0.5 * TANGENT);
		rough = 0.8;
		shine = 0.006;
	} else {
		// Teeth and tongue are wet, and dark towards the throat.
		hue *= mix(0.10, 1.0, smoothstep(0.02, 0.45, ao));
		rough = 0.24;
		shine = 0.04;
	}
	FOG = haze;
	NORMAL = n;
	smooth_n = face_n;
	open = ao;
	float up = (INV_VIEW_MATRIX * vec4(n, 0.0)).y * 0.5 + 0.5;
	fill = mix(vec3(0.30, 0.27, 0.24), vec3(0.28, 0.30, 0.33), up) * ao;
	ALPHA = hold;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALPHA_ANTIALIASING_EDGE = 0.10;
	ALPHA_TEXTURE_COORDINATE = UV2 * 64.0;
	ALBEDO = mix(hue, flash_colour, flash);
	AO = ao * mix(0.62, 1.0, up);
	AO_LIGHT_AFFECT = 0.0;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = flash_colour * flash * 0.4;
}

void light() {
	float sun = LIGHT_IS_DIRECTIONAL ? open_sun : 1.0;
	vec3 c = ATTENUATION * sun * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	if (LIGHT_IS_DIRECTIONAL) {
		// Sunlight thrown back by the ground and the air. It reaches the shaded side too.
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * fill;
	}
	float ndl = dot(NORMAL, LIGHT);
	vec3 lit = vec3(clamp(ndl, 0.0, 1.0));
	if (kind == SKIN) {
		// Light travels under the skin, red the furthest: a softer normal and a wider falloff for red than for blue.
		float soft = dot(smooth_n, LIGHT);
		vec3 wrap = vec3(0.34, 0.16, 0.10);
		vec3 way = vec3(mix(ndl, soft, 0.80), mix(ndl, soft, 0.45), mix(ndl, soft, 0.25));
		lit = clamp((way + wrap) / ((1.0 + wrap) * (1.0 + wrap * 0.5)), 0.0, 1.0);
	}
	DIFFUSE_LIGHT += c * lit;
	float a = rough * rough;
	float ndh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float ldh = clamp(dot(LIGHT, h), 0.0, 1.0);
	float d = ndh * ndh * (a * a - 1.0) + 1.0;
	float spec = a * a / (4.0 * d * d * max(0.1, ldh * ldh) * (rough + 0.5));
	SPECULAR_LIGHT += c * clamp(ndl, 0.0, 1.0) * shine * spec * mix(0.4, 1.0, open);
}
