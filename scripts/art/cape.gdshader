shader_type spatial;
render_mode specular_disabled, cull_disabled;
// Two-sided cloth. The inside is darker and light bleeds through where the sun is behind it.
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 inside : source_color = vec3(0.5);
uniform float flash = 0.0;

void fragment() {
	vec3 n = NORMAL;
	float fold = COLOR.r;
	// UV.y runs from the neck to the hem. A stitched line follows the edge.
	vec3 c = FRONT_FACING ? tint : inside;
	float edge = min(min(UV.x, 1.0 - UV.x) * 14.0, (1.0 - UV.y) * 8.0);
	float seam = smoothstep(0.30, 0.42, edge) * smoothstep(0.66, 0.54, edge);
	c *= 1.0 - seam * 0.28;
	ALBEDO = mix(c * mix(0.72, 1.04, fold), vec3(1.0), flash);
	NORMAL = n;
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	EMISSION = ALBEDO * pow(1.0 - facing, 3.0) * 0.35;
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.25, 0.65, ndl) * 0.88;
	float through = smoothstep(0.1, -0.9, ndl) * 0.28;
	DIFFUSE_LIGHT += (lit + through) * ATTENUATION * LIGHT_COLOR / PI;
}
