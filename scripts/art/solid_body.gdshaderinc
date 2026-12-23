// Vertex colour with painted detail. Vertex alpha names the material (see Art.mat), so one mesh and one draw
// call can hold plaster, planks, roof tiles, cut stone and brass. Detail is worked out from the face direction.
// Everything here has stood by the sea for years: grain, stains, moss, tide marks.
#include "paint.gdshaderinc"
uniform sampler2D rock_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float flash = 0.0;
uniform vec3 flash_colour : source_color = vec3(1.0);
uniform float grain = 0.10;
varying vec3 op;
varying vec3 on;
varying vec3 at_world;
varying float gloss;
varying float open_sun;
varying float code;
#ifdef TOWN
// Bellwake: boats rock out of step, and a wave of lamplight runs from the harbour mouth to the spire.
uniform float bob = 0.0;
uniform float calm = 0.0;
uniform vec2 mouth;
uniform float wave = 0.0;
uniform vec3 lamp : source_color = vec3(0.90, 0.80, 0.86);
uniform vec3 hearth : source_color = vec3(1.0, 0.80, 0.60);
uniform sampler2D glow_map : filter_linear, repeat_disable, hint_default_black; // Lamplight seen from above. Half strength.
uniform vec4 glow_rect = vec4(0.0, 0.0, 1.0, 1.0); // west edge x, north edge z, width, depth
varying float lit;
varying vec3 wp;
#endif

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030) + 0.07);
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	code = COLOR.a;
	op = VERTEX;
	on = NORMAL;
#ifdef TOWN
	vec3 foot = MODEL_MATRIX[3].xyz;
	float ph = fract(dot(foot.xz, vec2(0.0731, 0.1173))) * 6.283;
	float t = TIME * (1.0 - calm);
	VERTEX.y += bob * (sin(t * 0.9 + ph) * 0.07 + VERTEX.x * sin(t * 0.73 + ph * 1.7) * 0.024 + VERTEX.z * sin(t * 0.61 + ph * 2.3) * 0.009);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float turn = (distance(wp.xz, mouth) + wp.y) / 330.0 + ph * 0.012;
	lit = smoothstep(turn, turn + 0.05, wave) * (1.0 + 1.4 * smoothstep(turn + 0.16, turn + 0.04, wave));
#endif
	vec3 in_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at_world = in_world;
}

void fragment() {
	open_sun = under_clouds(at_world.xz);
	int kind = int(code * 10.0 + 0.5);
	vec3 n = normalize(on);
	bool boards = kind == 7 && n.y < -0.25; // Roofs seen from below.
	kind = boards ? 9 : kind;
	bool flat_face = abs(n.y) > 0.86;
	vec3 along = flat_face ? vec3(1.0, 0.0, 0.0) : normalize(vec3(n.z, 0.0, -n.x));
	vec3 upward = cross(n, along);
	vec2 uv = flat_face ? op.xz : vec2(dot(op, along), dot(op, upward));
	float px = max(fwidth(uv.x), fwidth(uv.y));
	vec4 broad = texture(paint, uv * 0.10 + 0.13);
	vec4 fine = texture(paint, uv * 0.46);
	vec3 col = boards ? vec3(0.17, 0.125, 0.09) : COLOR.rgb;
	float shade = 1.0 + (broad.r - 0.5) * 1.4 * grain + (fine.g - 0.5) * 1.6 * grain;
	vec3 lean = vec3(0.0);
	float metal = 0.0;
	EMISSION = vec3(0.0);

	// Two finer looks at the same grain. The rock picture also holds slopes, for anything rough.
	vec4 stone = texture(rock_tex, uv * 0.42 + 0.07);
	vec2 rough = (stone.rg * 2.0 - 1.0) * (1.0 - smoothstep(0.012, 0.05, px));
	gloss = 0.0;

	if (kind == 9) { // Planks, running up walls: silvered, split and nailed.
		float w = 0.24;
		float x = uv.x / w;
		float board = floor(x);
		float e = abs(fract(x) - 0.5);
		float own = hash(vec2(board, 3.0));
		float keep = 1.0 - smoothstep(0.04, 0.11, px);
		vec4 fibre = texture(paint, vec2(uv.x * 2.6 + board * 0.37, uv.y * 0.085 + own));
		float split = smoothstep(0.34, 0.16, fibre.g) * (1.0 - smoothstep(0.02, 0.06, px));
		shade *= mix(1.0, (0.72 + 0.46 * own) * (0.62 + 0.76 * fibre.g), max(keep, 0.3));
		col = mix(col, vec3(dot(col, vec3(0.33))) * vec3(1.05, 1.02, 0.96), 0.30 + 0.35 * broad.r);
		shade *= 1.0 - 0.45 * split;
		shade *= mix(1.0, 1.0 - 0.72 * smoothstep(0.40, 0.49, e), keep);
		lean = along * (smoothstep(0.34, 0.49, e) * sign(fract(x) - 0.5) * 0.55 + (fibre.g - 0.5) * 0.5) * keep;
	} else if (kind == 8) { // Cut stone.
		vec2 cell = vec2(1.15, 0.52);
		vec2 q = uv / cell;
		q.x += 0.5 * mod(floor(q.y), 2.0) + hash(vec2(floor(q.y), 9.0)) * 0.3;
		vec2 id = floor(q);
		vec2 f = fract(q);
		float keep = 1.0 - smoothstep(0.08, 0.24, px);
		vec2 rim = min(f, 1.0 - f) * cell + (stone.b - 0.5) * 0.05;
		float edge = min(rim.x, rim.y);
		float joint = smoothstep(0.040, 0.012, edge);
		float h = hash(id);
		shade *= mix(1.0, 0.74 + 0.44 * h, max(keep, 0.4)) * (0.62 + 0.66 * stone.b);
		col = mix(col, col * vec3(0.86, 0.94, 1.04), step(0.62, h) * 0.8);
		col = mix(col, col * vec3(1.08, 0.97, 0.88), step(h, 0.28) * 0.8);
		shade *= 1.0 - 0.52 * joint * keep;
		vec2 roll = sign(f - 0.5) * smoothstep(0.075, 0.015, rim) * keep;
		lean = along * (roll.x * 0.7 + rough.x * 0.75) + upward * (roll.y * 0.7 + rough.y * 0.75);
		col = mix(col, vec3(0.10, 0.13, 0.07), smoothstep(0.60, 0.82, broad.r + joint * 0.18 + (fine.g - 0.5) * 0.2) * 0.45);
	} else if (kind == 7) { // Barrel roof tiles, bleached, sooty and mossy in turn.
		vec2 cell = vec2(0.34, 0.46);
		vec2 q = uv / cell;
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 id = floor(q);
		vec2 f = fract(q);
		float keep = 1.0 - smoothstep(0.05, 0.15, px);
		float h = hash(id);
		shade *= mix(1.0, 0.66 + 0.56 * h, max(keep, 0.35)) * (0.74 + 0.5 * fine.g);
		col = mix(col, col * vec3(0.90, 0.98, 1.08), step(0.7, h) * 0.7);
		col = mix(col, vec3(dot(col, vec3(0.34))), 0.18 + 0.30 * broad.g);
		float curve = f.x * 2.0 - 1.0;
		lean = along * (curve * 0.9 * keep + rough.x * 0.4) + upward * rough.y * 0.4;
		shade *= mix(1.0, 1.0 - 0.60 * smoothstep(0.74, 1.0, abs(curve)), keep);
		shade *= mix(1.0, 0.46 + 0.54 * smoothstep(1.0, 0.80, f.y), keep);
		shade *= mix(1.0, 1.16, keep * smoothstep(0.18, 0.02, f.y));
		col = mix(col, vec3(0.13, 0.16, 0.08), smoothstep(0.62, 0.84, broad.r + (fine.g - 0.5) * 0.35) * 0.6 * smoothstep(0.0, 0.3, n.y)); // Never on the underside.
	} else if (kind == 6) { // Lime plaster: patched, streaked by rain, damp at the foot.
		float patches = smoothstep(0.55, 0.62, broad.a + (fine.g - 0.5) * 0.35);
		float streak = texture(paint, vec2(uv.x * 0.45, uv.y * 0.028 + 0.2)).g;
		shade *= (0.86 + 0.16 * patches) * (0.84 + 0.30 * fine.g);
		// Where it has fallen off, the stones of the wall look out from under a ragged lip.
		float lost = texture(paint, uv * vec2(0.071, 0.083) + 0.57).r + (fine.g - 0.5) * 0.10 + (stone.b - 0.5) * 0.06;
		float gone = smoothstep(0.865, 0.875, lost);
		vec2 course = uv / vec2(0.62, 0.26);
		course.x += 0.5 * mod(floor(course.y), 2.0);
		vec2 gap = (0.5 - abs(fract(course) - 0.5)) * vec2(0.62, 0.26);
		vec3 bare = vec3(0.30, 0.25, 0.20) * (0.62 + 0.6 * hash(floor(course))) * mix(0.55, 1.0, smoothstep(0.008, 0.035, min(gap.x, gap.y)));
		col = mix(col * (1.0 - 0.35 * smoothstep(0.845, 0.865, lost) * (1.0 - gone)), bare, gone);
		shade *= 1.0 - 0.20 * smoothstep(0.52, 0.80, streak);
		col = mix(col, col * vec3(0.86, 0.80, 0.68), smoothstep(0.42, 0.75, broad.r) * 0.55);
		lean = (along * rough.x + upward * rough.y) * 0.32;
	} else if (kind == 5) { // Brushed brass, brown in the hollows.
		metal = 1.0;
		shade *= 0.62 + 0.62 * texture(paint, vec2(uv.x * 0.15, uv.y * 2.2)).g;
		col = mix(col, col * vec3(0.52, 0.50, 0.42), smoothstep(0.50, 0.78, broad.r + (fine.g - 0.5) * 0.4) * 0.65);
	} else if (kind == 4) { // Canvas: strips sewn side by side, hanging in folds, patched, bleached and streaked by rain.
		float w = 1.3;
		float x = uv.x / w;
		float strip = floor(x);
		float own = hash(vec2(strip, 5.0));
		float e = (0.5 - abs(fract(x) - 0.5)) * w;
		float keep = 1.0 - smoothstep(0.03, 0.12, px);
		vec2 hang = vec2(uv.x * 0.10, uv.y * 0.012 + own * 0.21); // Wide, soft folds: the calm part of the grain, drawn out.
		float fold = texture(paint, hang).r;
		float next = texture(paint, hang + vec2(0.012, 0.0)).r;
		float weave = texture(paint, uv * 1.9).b;
		shade *= (0.86 + 0.20 * own) * mix(1.0, 0.62 + 0.62 * fold, 0.55 + 0.45 * keep) * mix(1.0, 0.86 + 0.26 * weave, keep);
		col = mix(col, vec3(dot(col, vec3(0.36))) * vec3(1.07, 1.02, 0.92), 0.16 + 0.42 * broad.r);
		// A patch here and there, in cloth of another age.
		vec2 q = vec2(uv.x + own * 2.0, uv.y) / vec2(2.3, 1.7);
		vec2 inside = (0.5 - abs(fract(q) - 0.5)) * vec2(2.3, 1.7) - 0.45;
		float patch_edge = min(inside.x, inside.y);
		float patched = step(0.86, hash(floor(q) + 0.5)) * step(0.0, patch_edge);
		col = mix(col, mix(vec3(0.46, 0.41, 0.33), col, 0.45), patched * 0.8);
		float stitch = smoothstep(0.016, 0.008, abs(min(e - 0.035, mix(9.0, patch_edge - 0.03, patched)))) * step(0.42, fract((uv.x + uv.y) * 11.0));
		shade *= 1.0 - keep * max(0.42 * smoothstep(0.030, 0.006, e), 0.32 * stitch * (1.0 - smoothstep(0.006, 0.02, px)));
		// Rain and rust run down from the ropes.
		float run = texture(paint, vec2(uv.x * 0.52, uv.y * 0.024 + 0.4)).r;
		col = mix(col, col * vec3(0.62, 0.55, 0.46), smoothstep(0.58, 0.82, run) * 0.40);
		lean = along * ((fold - next) * 3.0 + sign(fract(x) - 0.5) * smoothstep(0.07, 0.0, e) * 0.4 * keep) + upward * rough.y * 0.10;
	} else if (kind == 0) { // Bare rock, split along its beds.
		vec4 broken = texture(rock_tex, uv.yx * vec2(0.13, -0.13) + 0.31);
		float keep = 1.0 - smoothstep(0.05, 0.2, px);
		float bed = uv.y * 0.82 + (broken.b - 0.5) * 0.34 + hash(floor(op.xz * 0.7)) * 2.0 * (flat_face ? 0.0 : 0.3);
		float crack = flat_face ? 0.0 : smoothstep(0.055, 0.015, abs(fract(bed) - 0.5)) * smoothstep(0.35, 0.6, stone.b + broken.a * 0.4);
		shade *= (0.44 + 0.66 * stone.b + 0.42 * broken.b) * (1.0 - 0.5 * crack * keep) * (0.88 + 0.24 * hash(vec2(floor(bed + 0.5), 2.0)));
		col = mix(col, col * vec3(1.14, 0.98, 0.82), smoothstep(0.55, 0.85, broken.a) * 0.6);
		col = mix(col, vec3(0.34, 0.35, 0.28), smoothstep(0.62, 0.72, fine.a * 0.6 + fine.g * 0.4) * smoothstep(-0.1, 0.7, n.y) * 0.45);
		lean = (along * (rough.x + broken.r * 2.0 - 1.0) + upward * (rough.y + broken.g * 2.0 - 1.0)) * 0.75;
	} else if (kind == 3) { // Bark.
		vec4 ridge = texture(rock_tex, vec2(uv.x * 0.62, uv.y * 0.16));
		shade *= 0.34 + 1.05 * ridge.b;
		lean = (along * (ridge.r * 2.0 - 1.0) + upward * (ridge.g * 2.0 - 1.0) * 0.4) * (1.0 - smoothstep(0.02, 0.09, px)) * 1.1;
		col = mix(col, vec3(0.13, 0.19, 0.08), smoothstep(0.50, 0.78, broad.r + n.y * 0.35 + (fine.g - 0.5) * 0.3) * 0.65);
	} else if (kind == 2) { // Lit glass and lamps.
#ifdef TOWN
		EMISSION = COLOR.rgb * lit * 0.92;
		shade *= mix(0.35, 1.0, clamp(lit, 0.0, 1.0));
#else
		EMISSION = COLOR.rgb * 0.95;
#endif
	} else if (kind == 1) { // Flagstones, worn smooth, with moss and grit in the joints.
		vec4 slab = texture(paint, uv * 0.31 + (broad.rg - 0.5) * 0.05);
		float keep = 1.0 - smoothstep(0.12, 0.5, px);
		float lip = slab.b + (fine.g - 0.5) * 0.10;
		float joint = 1.0 - smoothstep(0.03, 0.13, lip);
		float tone_b = texture(paint, uv * 0.031).r;
		shade *= (0.70 + 0.34 * smoothstep(0.05, 0.5, slab.b)) * (0.72 + 0.5 * stone.b) * (0.80 + 0.4 * tone_b);
		col = mix(col, vec3(0.12, 0.13, 0.08), joint * keep * 0.72);
		lean = (along * rough.x + upward * rough.y) * 0.45 * (1.0 - joint);
		gloss = 0.30 * air_drift.z * smoothstep(0.55, 0.35, tone_b);
	} else { // Painted wood, iron and paper: scuffed and handled.
		float worn = smoothstep(0.60, 0.80, fine.g * 0.6 + stone.b * 0.5);
		shade *= 0.77 + 0.20 * stone.b + 0.22 * fine.g;
		col = mix(col, vec3(dot(col, vec3(0.34))) * 1.10, worn * 0.16);
		lean = (along * rough.x + upward * rough.y) * 0.24;
	}

	// The sea leaves its marks: black and wet, then green, then pale with salt.
	if (kind == 9 || kind == 8 || kind == 3 || kind == 1) {
		float h = at_world.y + (broad.g - 0.5) * 0.5;
		float wet = 1.0 - smoothstep(0.35, 0.95, h);
		col = mix(col, vec3(0.045, 0.062, 0.035), wet * 0.86);
		shade = mix(shade, 1.0, wet * 0.4);
		col = mix(col, vec3(0.42, 0.42, 0.38), smoothstep(0.8, 1.1, h) * (1.0 - smoothstep(1.15, 1.7, h)) * smoothstep(0.50, 0.85, fine.g) * 0.22);
		gloss = max(gloss, 0.62 * wet);
	}
	ALBEDO = mix(col * shade, flash_colour, flash);
	if (dot(lean, lean) > 0.0) {
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(lean, 0.0)).xyz);
	}
	ROUGHNESS = metal > 0.5 ? 0.35 : 1.0;
	SPECULAR = 0.0;
	METALLIC = 0.0;
	AO = sky_open(n.y);
	AO_LIGHT_AFFECT = 0.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION += ALBEDO * rim * metal * 0.5 + flash_colour * flash * 0.5 + ALBEDO * thrown_back(n.y) + air_haze.rgb * rim * gloss * 0.6;
	FOG = air(CAMERA_POSITION_WORLD, at_world);
#ifdef TOWN
	if (kind != 2) {
		// Lamplight falls where the lamps really hang. High on the tower only loose pools are left.
		// The left half of the map is the town, the right half the ledges and the landing above it.
		float above = step(12.0, wp.y);
		vec2 where = (wp.xz - glow_rect.xy) / glow_rect.zw;
		vec3 near_lamps = texture(glow_map, vec2((where.x + above) * 0.5, where.y)).rgb * vec3(3.5, 2.75, 2.05) * mix(smoothstep(12.0, 2.5, wp.y), 0.8, above);
		float spot = texture(paint, wp.xz * 0.021 + wp.y * 0.013).r * 0.7 + texture(paint, wp.zx * 0.053).a * 0.3;
		vec3 loose = lamp * (0.06 + 0.5 * smoothstep(0.42, 0.66, spot) * smoothstep(6.0, 16.0, wp.y));
		EMISSION += ALBEDO * (near_lamps + loose) * min(lit, 1.4);
	}
#endif
}

void light() {
	DIFFUSE_LIGHT += painted_light(dot(NORMAL, LIGHT), ATTENUATION * open_sun, LIGHT_COLOR, 0.0);
	SPECULAR_LIGHT += glint(NORMAL, VIEW, LIGHT, LIGHT_COLOR, gloss) * ATTENUATION * open_sun;
	if (ROUGHNESS < 0.5) {
		float s = max(dot(normalize(VIEW + LIGHT), NORMAL), 0.0);
		SPECULAR_LIGHT += LIGHT_COLOR / PI * ATTENUATION * (smoothstep(0.90, 0.97, s) * 0.55 + pow(s, 9.0) * 0.18);
	}
}
