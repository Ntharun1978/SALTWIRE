shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// One-shot effect. Every piece flies along NORMAL and is drawn by its corner in UV.
// COLOR is its paint. CUSTOM0 is reach, size, stretch and spin.
uniform float age = 0.0;
uniform float fall = 1.0;
uniform float soft = 0.0;
varying float kind;

void vertex() {
	float far = 1.0 - pow(1.0 - age, 3.0);
	vec3 dir = NORMAL;
	vec3 centre = VERTEX + dir * CUSTOM0.x * far + vec3(0.0, -fall * age * age * CUSTOM0.x, 0.0);
	vec4 view = MODELVIEW_MATRIX * vec4(centre, 1.0);
	vec2 along = (MODELVIEW_MATRIX * vec4(dir, 0.0)).xy;
	float n = length(along);
	along = n > 0.05 ? along / n : vec2(0.0, 1.0);
	float turn = CUSTOM0.w * (1.0 + age * 3.0);
	along = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * along;
	vec2 across = vec2(-along.y, along.x);
	float size = CUSTOM0.y * (soft > 0.5 ? 0.45 + far * 0.9 : smoothstep(0.0, 0.10, age) * (1.0 - smoothstep(0.35, 1.0, age)));
	vec2 c = UV * 2.0 - 1.0;
	view.xy += (along * c.y * CUSTOM0.z + across * c.x) * size;
	POSITION = PROJECTION_MATRIX * view;
	kind = COLOR.a;
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float d = length(c);
	float a;
	if (kind < 0.25) {
		// A soft puff.
		a = smoothstep(1.0, 0.25, d) * (1.0 - age) * 0.55;
	} else if (kind < 0.6) {
		// A star flash with four points.
		float star = 0.055 / max(abs(c.x) * abs(c.y) * 6.0 + d * d * 0.22, 0.02) - 0.16;
		a = clamp(star, 0.0, 1.0) * (1.0 - smoothstep(0.15, 0.7, age)) * smoothstep(1.0, 0.6, d);
	} else {
		// A shard: a long lens shape.
		a = step(abs(c.x), (1.0 - c.y * c.y) * 0.9) * (1.0 - smoothstep(0.75, 1.0, age));
	}
	ALBEDO = COLOR.rgb;
	ALPHA = a;
}
