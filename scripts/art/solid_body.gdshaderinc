// Vertex colour with painted detail. Vertex alpha names the material (see Art.mat), so one mesh and one draw
// call can hold plaster, planks, roof tiles, cut stone and brass. Detail is worked out from the face direction.
#include "paint.gdshaderinc"
uniform float flash = 0.0;
uniform vec3 flash_colour : source_color = vec3(1.0);
uniform float grain = 0.10;
varying vec3 op;
varying vec3 on;
varying float world_y;
varying vec2 world_xz;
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
	world_y = in_world.y;
	world_xz = in_world.xz;
}

void fragment() {
	open_sun = under_clouds(world_xz, TIME);
	int kind = int(code * 10.0 + 0.5);
	vec3 n = normalize(on);
	bool flat_face = abs(n.y) > 0.86;
	vec3 along = flat_face ? vec3(1.0, 0.0, 0.0) : normalize(vec3(n.z, 0.0, -n.x));
	vec3 upward = cross(n, along);
	vec2 uv = flat_face ? op.xz : vec2(dot(op, along), dot(op, upward));
	float px = max(fwidth(uv.x), fwidth(uv.y));
	vec4 broad = texture(paint, uv * 0.10 + 0.13);
	vec4 fine = texture(paint, uv * 0.46);
	vec3 col = COLOR.rgb;
	float shade = 1.0 + (broad.r - 0.5) * 1.4 * grain + (fine.g - 0.5) * 1.6 * grain;
	vec3 lean = vec3(0.0);
	float metal = 0.0;
	EMISSION = vec3(0.0);

	if (kind == 9) { // Planks, running up walls.
		float w = 0.24;
		float x = uv.x / w;
		float board = floor(x);
		float e = abs(fract(x) - 0.5);
		float keep = 1.0 - smoothstep(0.05, 0.16, px);
		float streak = texture(paint, vec2(uv.x * 1.9 + board * 0.37, uv.y * 0.11)).g;
		shade *= mix(1.0, (0.84 + 0.32 * hash(vec2(board, 3.0))) * (0.80 + 0.4 * streak), max(keep, 0.25));
		shade *= mix(1.0, 1.0 - 0.55 * smoothstep(0.42, 0.49, e), keep);
	} else if (kind == 8) { // Cut stone.
		vec2 cell = vec2(1.15, 0.52);
		vec2 q = uv / cell;
		q.x += 0.5 * mod(floor(q.y), 2.0) + hash(vec2(floor(q.y), 9.0)) * 0.3;
		vec2 id = floor(q);
		vec2 f = fract(q);
		float keep = 1.0 - smoothstep(0.10, 0.34, px);
		vec2 rim = min(f, 1.0 - f) * cell + (fine.g - 0.5) * 0.035;
		float joint = smoothstep(0.045, 0.015, min(rim.x, rim.y));
		float h = hash(id);
		shade *= mix(1.0, 0.86 + 0.26 * h, max(keep, 0.4));
		col = mix(col, col * vec3(0.90, 0.96, 1.06), step(0.62, h) * 0.8);
		col = mix(col, col * vec3(1.08, 0.98, 0.94), step(h, 0.28) * 0.8);
		shade *= mix(1.0, mix(1.10, 0.92, f.y < 0.5 ? 1.0 : 0.0), keep * smoothstep(0.14, 0.03, min(f.y, 1.0 - f.y)));
		shade *= 1.0 - 0.45 * joint * keep;
	} else if (kind == 7) { // Barrel roof tiles.
		vec2 cell = vec2(0.34, 0.46);
		vec2 q = uv / cell;
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 id = floor(q);
		vec2 f = fract(q);
		float keep = 1.0 - smoothstep(0.07, 0.22, px);
		float h = hash(id);
		shade *= mix(1.0, 0.80 + 0.36 * h, max(keep, 0.35));
		col = mix(col, col * vec3(0.92, 0.98, 1.10), step(0.7, h) * 0.7);
		float curve = f.x * 2.0 - 1.0;
		lean = along * curve * 0.75 * keep;
		shade *= mix(1.0, 1.0 - 0.45 * smoothstep(0.78, 1.0, abs(curve)), keep);
		shade *= mix(1.0, 0.62 + 0.38 * smoothstep(0.98, 0.80, f.y), keep);
		shade *= mix(1.0, 1.12, keep * smoothstep(0.22, 0.02, f.y));
	} else if (kind == 6) { // Lime plaster, patched and weathered.
		float patches = smoothstep(0.52, 0.60, broad.a + (fine.g - 0.5) * 0.25);
		shade *= 0.93 + 0.12 * patches;
		shade *= 0.95 + 0.12 * fine.g;
	} else if (kind == 5) { // Brushed brass.
		metal = 1.0;
		shade *= 0.80 + 0.4 * texture(paint, vec2(uv.x * 0.15, uv.y * 2.2)).g;
	} else if (kind == 3) { // Bark.
		float ridge = texture(paint, vec2(uv.x * 0.42, uv.y * 0.07)).g;
		shade *= 0.66 + 0.68 * ridge;
		col = mix(col, vec3(0.16, 0.33, 0.24), smoothstep(0.55, 0.8, broad.r + n.y * 0.35) * 0.55);
	} else if (kind == 2) { // Lit glass and lamps.
#ifdef TOWN
		EMISSION = COLOR.rgb * lit * 0.92;
		shade *= mix(0.35, 1.0, clamp(lit, 0.0, 1.0));
#else
		EMISSION = COLOR.rgb * 0.95;
#endif
	} else if (kind == 1) { // Flagstones with moss in the joints.
		vec4 slab = texture(paint, uv * 0.15);
		float keep = 1.0 - smoothstep(0.12, 0.5, px);
		float joint = 1.0 - smoothstep(0.05, 0.17, slab.b + (fine.g - 0.5) * 0.08);
		shade *= 0.90 + 0.16 * smoothstep(0.1, 0.6, slab.b) + 0.10 * (texture(paint, uv * 0.031).r - 0.5) * 2.0;
		col = mix(col, vec3(0.30, 0.36, 0.33), joint * keep * 0.5);
	}

	// Stone and timber are dark and green where the tide reaches them.
	if (kind == 9 || kind == 8 || kind == 3 || kind == 1) {
		float wet = smoothstep(0.95, 0.35, world_y + (broad.g - 0.5) * 0.5);
		col = mix(col, vec3(0.10, 0.20, 0.17), wet * 0.72);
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
	EMISSION += ALBEDO * rim * (0.10 + metal * 0.5) + flash_colour * flash * 0.5;
#ifdef TOWN
	if (kind != 2) {
		// Lamplight falls where the lamps really hang. High on the tower only loose pools are left.
		// The left half of the map is the town, the right half the ledges and the landing above it.
		float above = step(12.0, wp.y);
		vec2 where = (wp.xz - glow_rect.xy) / glow_rect.zw;
		vec3 near_lamps = texture(glow_map, vec2((where.x + above) * 0.5, where.y)).rgb * 2.0 * mix(smoothstep(12.0, 2.5, wp.y), 0.8, above);
		float spot = texture(paint, wp.xz * 0.021 + wp.y * 0.013).r * 0.7 + texture(paint, wp.zx * 0.053).a * 0.3;
		vec3 loose = lamp * (0.06 + 0.5 * smoothstep(0.42, 0.66, spot) * smoothstep(6.0, 16.0, wp.y));
		EMISSION += ALBEDO * (near_lamps + loose) * min(lit, 1.4);
	}
#endif
}

void light() {
	DIFFUSE_LIGHT += painted_light(dot(NORMAL, LIGHT), ATTENUATION * open_sun, LIGHT_COLOR, 0.10);
	if (ROUGHNESS < 0.5) {
		float s = max(dot(normalize(VIEW + LIGHT), NORMAL), 0.0);
		SPECULAR_LIGHT += LIGHT_COLOR / PI * ATTENUATION * (smoothstep(0.90, 0.97, s) * 0.55 + pow(s, 9.0) * 0.18);
	}
}
