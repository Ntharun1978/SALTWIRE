shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, blend_mix, fog_disabled, skip_vertex_transform;
// Chimney smoke and sea spray in one draw call. INSTANCE_CUSTOM: x 0 smoke or 1 spray, y place in the cycle, z seed.
#include "paint.gdshaderinc"
uniform float calm = 0.0;
varying vec2 q;
varying vec3 at;
varying float gain;
varying float seed_v;
varying float wet;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	float t = TIME * (1.0 - calm);
	at = MODEL_MATRIX[3].xyz;
	wet = seed.x;
	seed_v = seed.z * 7.0 + seed.y * 3.0;
	float big;
	if (wet < 0.5) {
		float age = fract(t / 11.0 + seed.y + seed.z);
		float gust = 0.7 + 0.5 * sin(t * 0.31 + seed.z * 9.0);
		at += vec3(age * age * 5.2 * gust, age * 5.0 + 0.1, age * age * 2.6 * gust);
		big = mix(0.16, 1.35, age);
		gain = smoothstep(0.0, 0.08, age) * pow(1.0 - age, 1.6) * 0.42;
	} else {
		// One wave in a few breaks high. The three puffs of a spot belong to the same burst.
		float beat = t / mix(4.5, 8.0, seed.z) + seed.z * 5.0;
		float age = fract(beat);
		float high = 0.45 + 0.75 * fract(sin(floor(beat) * 12.9 + seed.z * 78.2) * 43758.5);
		float s = clamp(age * 3.4, 0.0, 1.0);
		at += vec3((seed.y - 0.33) * 2.4 * (0.4 + s), high * 4.4 * s * (1.0 - s) + 0.1, (seed.y - 0.33) * -1.7 * (0.4 + s));
		big = mix(0.35, 1.25, s) * (0.6 + 0.5 * high);
		gain = smoothstep(0.0, 0.12, s) * (1.0 - s) * 0.80 * high;
	}
	float dist = distance(at, CAMERA_POSITION_WORLD);
	gain *= smoothstep(2.0, 7.0, dist);
	q = VERTEX.xy;
	at += (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * big;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
}

void fragment() {
	float r = length(q);
	float torn = texture(paint, q * mix(0.09, 0.21, wet) + seed_v * 0.37).r * 0.65 + texture(paint, q * 0.31 - seed_v * 0.21).g * 0.35;
	float a = smoothstep(1.0, 0.15, r + (torn - 0.45) * -1.1) * smoothstep(1.0, 0.8, r);
	vec4 haze = air(CAMERA_POSITION_WORLD, at);
	vec3 col = mix(air_haze.rgb * 0.62, air_haze.rgb * 1.25 + 0.12, wet) * (0.88 + 0.22 * q.y);
	ALBEDO = mix(col, haze.rgb, haze.a);
	ALPHA = a * gain * (1.0 - haze.a * 0.7);
}
