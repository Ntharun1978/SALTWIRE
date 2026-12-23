// Shared by every scenery shader: the grain texture, the fall of light and the shadows of the clouds.
uniform sampler2D paint : filter_linear_mipmap, repeat_enable;
#include "air.gdshaderinc"

// Plain daylight. `wrap` lets it reach a little round the edge of soft things such as leaves and cloth.
vec3 painted_light(float d, float atten, vec3 light, float wrap) {
	float k = clamp((d + wrap) / (1.0 + wrap), 0.0, 1.0);
	return light * (1.06 * k * atten / PI);
}

// Ambient light is strongest from above.
float sky_open(float up) {
	return 0.50 + 0.50 * smoothstep(-0.8, 0.9, up);
}

// Sunlit ground throws a little warm light back under things.
vec3 thrown_back(float up) {
	return vec3(1.0, 0.86, 0.68) * (0.5 - 0.5 * up) * air_drift.w;
}

// A highlight for wet and polished things. `gloss` runs from 0 to 1.
vec3 glint(vec3 n, vec3 view, vec3 to_light, vec3 light, float gloss) {
	float s = max(dot(normalize(view + to_light), n), 0.0);
	float tight = exp2(3.0 + 7.0 * gloss);
	return light * (pow(s, tight) * (tight + 8.0) * 0.0045 * gloss);
}

// Shadows of the clouds, moving over land and sea with the wind that moves the clouds themselves. 1 is full sun.
float under_clouds(vec2 xz) {
	vec2 p = (xz - sky_drift.xy) * 0.0041;
	float heap = textureLod(paint, p, 0.0).r * 0.70 + textureLod(paint, p * 2.7 + 0.3, 0.0).r * 0.30;
	return 1.0 - 0.52 * smoothstep(sky_drift.z, sky_drift.z + 0.15, heap);
}
