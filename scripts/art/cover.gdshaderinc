// Ground cover that never leaves the camera's side. Every plant has a fixed place in a repeating square;
// the vertex shader finds which copy of that place is near the camera, reads the ground there and hides
// the plant where the cover map says nothing grows. It costs no processor time and no load time.
#include "paint.gdshaderinc"
#include "turf.gdshaderinc"
uniform sampler2D ground_map : filter_nearest, repeat_disable;
uniform sampler2D cover_map : filter_linear, repeat_disable;
uniform vec4 rect; // centre x, centre z, size in metres, cells per side
uniform vec3 middle;
uniform vec3 walker;
uniform float span = 60.0;
uniform float calm = 0.0;
uniform float size = 1.0;
uniform float want = 1.0; // Share of places that hold a plant.

float ground_at(vec2 xz) {
	vec2 g = (xz - rect.xy + rect.z * 0.5) / (rect.z / rect.w);
	ivec2 i = ivec2(floor(g));
	vec2 f = fract(g);
	float a = texelFetch(ground_map, i, 0).r;
	float b = texelFetch(ground_map, i + ivec2(1, 0), 0).r;
	float c = texelFetch(ground_map, i + ivec2(0, 1), 0).r;
	float d = texelFetch(ground_map, i + ivec2(1, 1), 0).r;
	// The same two triangles the ground mesh is cut into.
	return f.x + f.y < 1.0 ? a + (b - a) * f.x + (c - a) * f.y : d + (c - d) * (1.0 - f.x) + (b - d) * (1.0 - f.y);
}

vec4 cover_at(vec2 xz) {
	return texture(cover_map, (xz - rect.xy) / (rect.z + rect.z / rect.w) + 0.5);
}

vec2 place(vec2 spot) {
	vec2 at = spot * span;
	return middle.xz + mod(at - middle.xz + span * 0.5, span) - span * 0.5;
}

float reach(vec2 xz) {
	return 1.0 - smoothstep(span * 0.36, span * 0.49, distance(xz, middle.xz));
}

vec2 wind(vec2 xz, float t) {
	float gust = texture(paint, xz * 0.012 - t * vec2(0.021, 0.012)).r;
	float flutter = sin(t * 3.1 + xz.x * 1.7 + xz.y * 1.3);
	return vec2(0.8, 0.45) * ((gust - 0.35) * 1.5 + flutter * 0.10);
}
