// The colour of living ground at a point. Grass blades use the same function, so they grow out of the paint.
uniform vec3 turf : source_color;
uniform vec3 turf_sun : source_color;
uniform vec3 turf_pale : source_color;
uniform vec3 turf_deep : source_color;

// cover: r worn path, g openness, b forest shade, a grass density.
vec3 turf_tone(vec2 xz, vec4 cover) {
	float broad = texture(paint, xz * 0.0093).r;
	float mid = texture(paint, xz * 0.043 + 0.31).r;
	float t = broad * 0.62 + mid * 0.38 + (cover.g - 0.5) * 0.45 - cover.b * 0.32;
	vec3 c = mix(turf_deep, turf, smoothstep(0.10, 0.62, t));
	c = mix(c, turf_sun, smoothstep(0.55, 0.86, t) * 0.85);
	return mix(c, turf_pale, smoothstep(0.90, 1.15, t) * 0.5);
}
