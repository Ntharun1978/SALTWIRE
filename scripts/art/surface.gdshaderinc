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
