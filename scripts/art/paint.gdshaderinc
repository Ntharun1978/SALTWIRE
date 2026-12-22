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
