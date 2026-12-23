shader_type spatial;
render_mode cull_back, alpha_to_coverage;
// People: skin, cloth, leather, metal, hair and eyes in one draw call, for the Mobile renderer.
// COLOR.rgb is the paint and COLOR.a the light that reaches the spot. UV is the place on the shared sculpted normals, UV2 the
// close-up grain. CUSTOM0 holds the material (layer of `grain`), gloss, glow (for hair: where strands end) and blood or wear.
uniform float flash = 0.0;
uniform vec3 flash_colour : source_color = vec3(1.0);
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable, hint_default_white;
uniform sampler2DArray grain : filter_linear_mipmap_anisotropic, repeat_enable;
#include "paint.gdshaderinc"
varying flat int kind;
// The air in front of a person, and the shadow of the clouds.
varying vec4 haze;
varying float open_sun;
varying vec4 info;
varying vec3 strand;
varying vec3 smooth_n;
varying vec3 f0;
varying float rough;
varying float open;
varying vec3 fill;

const int SKIN = 0;
const int METAL = 5;
const int LEATHER = 4;
const int HAIR = 6;
const int EYE = 8;
const int GLOW = 9;
const int PLAIN = 10;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	info = CUSTOM0;
	kind = int(CUSTOM0.r * 15.0 + 0.5);
	vec3 at_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	haze = air(CAMERA_POSITION_WORLD, at_world);
	open_sun = under_clouds(at_world.xz, TIME);
}

vec3 eye_paint(vec2 q, vec3 iris) {
	// The iris has radius 1. Fibres, a dark ring at its edge, a pupil and a soft white with a blush in the corners.
	float r = length(q);
	float turn = atan(q.y, q.x) * 0.318;
	float fibre = texture(grain, vec3(turn * 1.5, r * 0.12, 6.0)).b;
	vec3 c = mix(vec3(dot(iris, vec3(0.4))), iris, 0.8) * (0.07 + 0.34 * fibre) * mix(1.5, 0.85, smoothstep(0.40, 0.95, r)) * (1.0 - 0.45 * q.y);
	c *= 1.0 - 0.88 * smoothstep(0.76, 1.0, r);
	c = mix(vec3(0.004), c, smoothstep(0.33, 0.42, r));
	vec3 white = mix(vec3(0.36, 0.33, 0.31), vec3(0.29, 0.14, 0.12), smoothstep(1.4, 2.3, abs(q.x)) * 0.7);
	c = mix(c, white, smoothstep(0.92, 1.08, r));
	return c;
}

void fragment() {
	vec3 face_n = normalize(NORMAL);
	vec3 hue = COLOR.rgb;
	float ao = COLOR.a;
	float gloss = info.g;
	f0 = vec3(0.04);
	rough = 1.0 - gloss * 0.8;
	vec3 n = face_n;
	vec3 deep = texture(atlas, UV).rgb;
	float hold = 1.0;
	if (kind < 8) {
		vec4 g = texture(grain, vec3(UV2, float(kind)));
		if (kind == HAIR) {
			// Every strand ends at its own length. Finer strands between the broad ones break up the ends.
			float thin = texture(grain, vec3(UV2 * vec2(2.7, 1.0) + vec2(0.37, 0.21), 6.0)).a;
			float reach = min(g.a, thin + 0.30);
			// Strands thinner than a pixel would flicker, so from afar they melt into one soft lock.
			reach = mix(reach, 0.46, 0.8 * smoothstep(0.6, 2.4, length(fwidth(UV2)) * 74.0));
			// Near the roots hair is dense.
			hold = clamp(0.52 + reach - info.b + 0.24 * (1.0 - smoothstep(0.10, 0.42, info.b)), 0.0, 1.0);
		} else if (kind > SKIN && kind < LEATHER) {
			// An armpit is never as black as the baked shade has it.
			deep.b = max(deep.b, 0.58);
		}
		vec2 big = deep.rg * 2.0 - 1.0;
		vec2 fine = g.rg * 2.0 - 1.0;
		float bite = kind == SKIN ? 0.42 : (kind == METAL ? 0.35 : 0.75);
		vec2 xy = big + fine * bite;
		n = normalize(TANGENT * xy.x + BINORMAL * xy.y + face_n * max(1.0 - dot(big, big) * 0.5, 0.3));
		ao *= deep.b;
		if (kind > SKIN && kind < LEATHER) {
			ao = max(ao, 0.50);
		}
		vec3 flat_n = cross(dFdx(VERTEX), dFdy(VERTEX));
		if (kind > SKIN && kind < LEATHER && dot(face_n, flat_n) * dot(VIEW, flat_n) < 0.0) {
			// The inside of a hem or a collar: the triangle faces us, its cloth faces away.
			n = -n;
			face_n = -face_n;
			ao *= 0.5;
		}
		if (kind == SKIN) {
			float blood = info.a;
			float tone = 0.60 + 0.50 * g.b;
			// The game's colour grade adds a little saturation, which would turn skin orange.
			hue = mix(vec3(dot(hue, vec3(0.3, 0.5, 0.2))), hue, 0.84);
			vec3 red = hue * vec3(0.84, 0.50, 0.56) + vec3(0.012, 0.002, 0.005);
			hue = mix(hue * vec3(0.98, 1.02, 1.0), red, blood) * tone;
			// Deep shade on skin is brown, not orange.
			hue = mix(vec3(dot(hue, vec3(0.3, 0.5, 0.2))) * vec3(1.28, 0.95, 0.80), hue, 0.40 + 0.60 * smoothstep(0.15, 0.80, ao));
			rough = mix(0.70, 0.42, gloss) + (g.a - 0.5) * 0.22;
			f0 = vec3(0.024);
		} else if (kind == HAIR) {
			hue *= 0.45 + 1.3 * g.b;
			strand = normalize(BINORMAL + n * (g.b - 0.5) * 0.35);
		} else {
			hue *= (0.56 + 0.80 * g.b) * mix(0.66, 1.0, deep.b);
			if (kind < LEATHER) {
				// Dyed cloth is never as clean as a colour chart.
				hue = mix(vec3(dot(hue, vec3(0.3, 0.55, 0.15))), hue, 0.90);
			}
			if (kind == METAL) {
				// Metal mirrors a plain sky and ground, so that it reads without a reflection probe.
				vec3 bounce = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
				float sky = smoothstep(-0.30, 0.55, bounce.y);
				f0 = hue;
				rough = clamp(0.52 - 0.28 * gloss + (0.5 - g.b) * 0.5, 0.16, 0.8);
				hue *= mix(vec3(0.16, 0.14, 0.13), vec3(0.95, 1.0, 1.08), sky * sky);
			} else if (kind == LEATHER) {
				rough = 0.72 - 0.35 * gloss * g.a - 0.12 * g.a;
			} else {
				rough = 0.92;
				f0 = vec3(0.02);
			}
		}
	} else if (kind == EYE) {
		hue = eye_paint(UV2, hue);
		vec3 bounce = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, face_n), 0.0)).xyz;
		// The sky in the wet front of the eye.
		hue += vec3(0.16, 0.19, 0.22) * smoothstep(0.30, 0.62, bounce.y) * ao;
		hue *= ao * ao;
		rough = 0.13;
		f0 = vec3(0.045);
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
	AO = ao * mix(0.58, 1.0, up);
	AO_LIGHT_AFFECT = 0.0;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = (kind == GLOW ? hue * info.b * 0.55 : vec3(0.0)) + flash_colour * flash * 0.4;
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
	float ldh = clamp(dot(LIGHT, h), 0.0, 1.0);
	if (kind == HAIR) {
		// Two highlights along the strand: a pale one towards the tip and a tinted one towards the root (Kajiya-Kay, Scheuermann).
		vec3 t1 = normalize(strand + smooth_n * 0.10);
		vec3 t2 = normalize(strand - smooth_n * 0.16);
		float s1 = sqrt(max(1.0 - pow(dot(t1, h), 2.0), 0.0));
		float s2 = sqrt(max(1.0 - pow(dot(t2, h), 2.0), 0.0));
		float side = smoothstep(-0.3, 0.5, dot(smooth_n, LIGHT));
		DIFFUSE_LIGHT += c * mix(clamp(ndl, 0.0, 1.0), sqrt(max(1.0 - pow(dot(strand, LIGHT), 2.0), 0.0)) * side, 0.45) * 0.95;
		SPECULAR_LIGHT += c * side * (0.045 * pow(s1, 60.0) + (ALBEDO * 0.8 + 0.004) * pow(s2, 16.0)) * (0.04 + 2.0 * info.g);
	} else {
		vec3 lit = vec3(clamp(ndl, 0.0, 1.0));
		if (kind == SKIN) {
			// Light travels under the skin, red the furthest: a softer normal and a wider falloff for red than for blue.
			float soft = dot(smooth_n, LIGHT);
			vec3 wrap = vec3(0.24, 0.13, 0.09);
			vec3 way = vec3(mix(ndl, soft, 0.75), mix(ndl, soft, 0.40), mix(ndl, soft, 0.20));
			lit = clamp((way + wrap) / (1.0 + wrap), 0.0, 1.0);
			lit *= lit * (3.0 - 2.0 * lit) * 0.35 + 0.65;
		} else if (kind < LEATHER) {
			// Loose fibres catch light at grazing angles.
			float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
			lit += edge * edge * edge * 0.35 * clamp(ndl + 0.4, 0.0, 1.0);
		}
		DIFFUSE_LIGHT += c * lit;
		float a = rough * rough;
		float ndh = clamp(dot(NORMAL, h), 0.0, 1.0);
		float d = ndh * ndh * (a * a - 1.0) + 1.0;
		float spec = a * a / (4.0 * d * d * max(0.1, ldh * ldh) * (rough + 0.5));
		SPECULAR_LIGHT += c * clamp(ndl, 0.0, 1.0) * f0 * spec * mix(0.4, 1.0, open);
	}
}
