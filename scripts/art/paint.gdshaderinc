// Shared by every scenery shader: the brush texture, the soft two-tone light and the turf colour.
uniform sampler2D paint : filter_linear_mipmap, repeat_enable;

// Light falls off in one soft step. The turn into shade picks up a little rose, as in gouache.
vec3 painted_light(float d, float atten, vec3 light, float wrap) {
	float k = smoothstep(-wrap, 0.82, d) * atten;
	vec3 turn = mix(vec3(1.0, 0.86, 0.86), vec3(1.0), smoothstep(0.0, 0.7, k));
	return light * turn * k / PI;
}

// Ambient light is strongest from above.
float sky_open(float up) {
	return 0.62 + 0.38 * smoothstep(-0.7, 0.8, up);
}

// Shadows of the clouds, drifting over land and sea together. 1 is full sun.
float under_clouds(vec2 xz, float t) {
	vec2 p = xz * 0.0041 + t * vec2(0.0105, 0.0042);
	float heap = textureLod(paint, p, 0.0).r * 0.70 + textureLod(paint, p * 2.7 + 0.3, 0.0).r * 0.30;
	return 1.0 - 0.52 * smoothstep(0.50, 0.66, heap);
}
