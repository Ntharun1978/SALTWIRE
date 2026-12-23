// Real grain for ground and stone: broken rock, grit and matted grass, with the slope of the surface in RG.
uniform sampler2D rock_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit_tex : filter_linear_mipmap_anisotropic, repeat_enable;

// Rock on a face of any direction. Returns how high the spot lies in x and its blotch in y; `lean` is the bump in the world.
vec2 rock_at(vec3 p, vec3 n, float scale, out vec3 lean) {
	vec3 an = abs(n);
	vec2 uv;
	vec3 u_way;
	vec3 v_way;
	if (an.y > 0.72) {
		uv = p.xz;
		u_way = vec3(1.0, 0.0, 0.0);
		v_way = vec3(0.0, 0.0, 1.0);
	} else if (an.x > an.z) {
		uv = p.zy;
		u_way = vec3(0.0, 0.0, 1.0);
		v_way = vec3(0.0, 1.0, 0.0);
	} else {
		uv = p.xy;
		u_way = vec3(1.0, 0.0, 0.0);
		v_way = vec3(0.0, 1.0, 0.0);
	}
	vec4 far = texture(rock_tex, uv * scale * 0.27 + 0.13);
	vec4 near = texture(rock_tex, uv.yx * vec2(scale, -scale) + 0.41);
	vec2 b1 = far.rg * 2.0 - 1.0;
	vec2 b2 = near.rg * 2.0 - 1.0;
	lean = u_way * (b1.x - b2.y * 0.8) + v_way * (b1.y + b2.x * 0.8);
	return vec2(far.b * 0.55 + near.b * 0.45, far.a);
}

// Where the sea reaches: x wet, y the green and black of weed, z salt and barnacles above it.
vec3 tide_marks(float y, float wobble) {
	float h = y + (wobble - 0.5) * 0.9;
	return vec3(1.0 - smoothstep(0.35, 0.85, h), 1.0 - smoothstep(0.55, 1.15, h), smoothstep(0.75, 1.1, h) * (1.0 - smoothstep(1.2, 1.9, h)));
}

vec4 cell_hash(vec2 c) {
	vec4 p = fract(vec4(c.xyx, c.y + 1.7) * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	p += dot(p, p.wzxy + 33.33);
	return fract((p.xxyz + p.yzzw) * p.zywx);
}

// Fallen leaves and small stones pressed into the ground, one place in a cell. Returns their colour and how much of the
// ground they cover; `lean` gets the round back of a stone. They fade out before they are too small to draw steadily.
vec4 litter(vec2 xz, float leaves, float stones, float px, inout vec2 lean) {
	vec2 grid = xz * 2.6;
	vec4 h = cell_hash(floor(grid));
	float near = air_glow.w * (1.0 - smoothstep(0.012, 0.035, px));
	bool stone = h.w > 0.5;
	if (near <= 0.0 || h.z > (stone ? stones : leaves)) {
		return vec4(0.0);
	}
	vec2 q = fract(grid) - 0.28 - 0.44 * h.xy;
	float a = h.w * 61.0;
	q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q / (0.7 + 0.6 * fract(h.z * 17.0));
	if (stone) {
		q.y *= 1.35;
		float r = length(q) / 0.17;
		float on = smoothstep(1.0, 0.86, r);
		lean = mix(lean, (xz - (floor(grid) + 0.28 + 0.44 * h.xy) / 2.6) * -9.0, on);
		float rim = smoothstep(1.45, 0.95, r) * (1.0 - on);
		return vec4(mix(vec3(0.05, 0.045, 0.035), vec3(0.27, 0.255, 0.235) * (0.7 + 0.7 * h.x), on), max(on, rim * 0.55) * near);
	}
	float width = 0.095 * (1.0 - pow(abs(q.x) / 0.21, 2.0));
	float on = smoothstep(0.0, 0.018, width - abs(q.y));
	vec3 dry = mix(vec3(0.150, 0.108, 0.062), vec3(0.165, 0.152, 0.082), h.x) * (0.55 + 0.8 * h.y);
	return vec4(dry * mix(0.72, 1.0, smoothstep(0.004, 0.012, abs(q.y))), on * near);
}
