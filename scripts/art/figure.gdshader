shader_type spatial;
render_mode specular_disabled;
// Skin, cloth, hair and brass for people. Soft wrapped light with a warm edge, a sky rim and a stylised highlight.
// COLOR is the paint, UV.x the gloss and UV.y how much a part lights itself.
uniform float flash = 0.0;
uniform vec3 flash_colour : source_color = vec3(1.0);
uniform vec3 warm : source_color = vec3(0.62, 0.36, 0.28);
uniform float rim_strength = 0.55;
varying float gloss;
varying float glow;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	gloss = UV.x;
	glow = UV.y;
}

void fragment() {
	// Metal mirrors a simple sky and ground, which reads as polished brass without a reflection probe.
	float metal = smoothstep(0.55, 0.80, gloss);
	vec3 bounce = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float sky = smoothstep(-0.25, 0.55, bounce.y) * 0.75 + smoothstep(0.35, 0.50, bounce.y) * smoothstep(0.80, 0.62, bounce.y) * 0.85;
	vec3 shine = COLOR.rgb * mix(vec3(0.42, 0.36, 0.34), vec3(1.40, 1.36, 1.28), sky);
	ALBEDO = mix(mix(COLOR.rgb, shine, metal), flash_colour, flash);
	ROUGHNESS = 1.0 - gloss * 0.7;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.5;
	float rim = pow(1.0 - facing, 3.5) * rim_strength * mix(0.35, 1.0, up);
	EMISSION = (ALBEDO * 0.7 + vec3(0.05, 0.07, 0.08)) * rim * (1.0 - glow) + ALBEDO * glow * 0.55 + flash_colour * flash * 0.4;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.22, 0.62, ndl);
	float shade = ATTENUATION * lit * 0.88;
	// The edge of the shadow warms up, as light does under skin and in cloth.
	float edge = smoothstep(0.0, 0.35, lit) * smoothstep(1.0, 0.45, lit) * ATTENUATION;
	vec3 c = vec3(shade) + warm * edge * 0.30;
	DIFFUSE_LIGHT += c * LIGHT_COLOR / PI * (1.0 - glow * 0.6);
	vec3 h = normalize(LIGHT + VIEW);
	float ndh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float spec = pow(ndh, mix(6.0, 70.0, gloss)) * gloss;
	DIFFUSE_LIGHT += spec * ATTENUATION * LIGHT_COLOR / PI * (vec3(0.8) / max(ALBEDO, vec3(0.12))) * mix(ALBEDO, vec3(1.0), 0.35) * 0.9;
}
