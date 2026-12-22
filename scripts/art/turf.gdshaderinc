// The colour of living ground at a point. Grass blades use the same function, so they grow out of the paint.
uniform vec3 turf : source_color;
uniform vec3 turf_sun : source_color;
uniform vec3 turf_pale : source_color;
uniform vec3 turf_deep : source_color;

// cover: r worn path, g openness, b forest shade, a grass density.
vec3 turf_tone(vec2 xz, vec4 cover) {
	float land = texture(paint, xz * 0.0031 + 0.7).r;
	float broad = texture(paint, xz * 0.0117).r;
	float mid = texture(paint, xz * 0.052 + 0.31).r;
	float t = land * 0.45 + broad * 0.40 + mid * 0.30 + (cover.g - 0.5) * 0.5 - cover.b * 0.40;
	vec3 c = mix(turf_deep, turf, smoothstep(0.18, 0.60, t));
	c = mix(c, turf_sun, smoothstep(0.58, 0.82, t));
	return mix(c, turf_pale, smoothstep(0.86, 1.10, t) * 0.6);
}
