shader_type spatial;
render_mode cull_disabled, specular_disabled;
// A lateen sail in cream canvas with teal panels. It gathers up to its yard when furled.
#include "paint.gdshaderinc"
uniform vec3 cream : source_color;
uniform vec3 tile_teal : source_color;
uniform vec3 rope : source_color;
uniform float open = 0.0;
uniform float belly = 0.0;
uniform float calm = 0.0;
varying vec4 haze;

vec3 cloth_at(vec3 p, vec2 uv, float t) {
	// Furling pulls every point back towards the yard and leaves soft folds.
	vec3 yard = mix(vec3(0.0, -1.50, -1.11), vec3(0.0, 1.70, 1.02), uv.x);
	float out_k = mix(0.07, 1.0, open);
	vec3 q = mix(yard, p, out_k);
	float shape = sin(uv.x * 3.1416) * sin(min(uv.y * 1.25, 1.0) * 3.1416 * 0.86 + 0.14);
	float full = open * (0.10 + 0.72 * belly);
	float flap = (1.0 - belly) * open;
	float wave = sin(uv.y * 8.0 - t * 6.0 + uv.x * 3.0) * 0.09 * uv.y * flap + sin(uv.y * 15.0 - t * 11.0) * 0.022 * uv.y;
	float fold = (1.0 - open) * 0.09 * (1.0 + sin(uv.x * 46.0) * 0.5) * sin(uv.y * 3.1416);
	q.x += shape * full + wave * open + fold;
	q.y -= (1.0 - open) * 0.10 * sin(uv.y * 3.1416);
	return q;
}

void vertex() {
	float t = TIME * (1.0 - calm);
	vec3 p = cloth_at(VERTEX, UV, t);
	vec3 low = vec3(0.0, -1.50, -1.11);
	vec3 high = vec3(0.0, 1.70, 1.02);
	vec3 clew = vec3(0.0, -2.05, 1.75);
	vec2 e = vec2(0.03, 0.0);
	vec2 ua = UV + e.xy;
	vec2 ub = UV + e.yx;
	vec3 a = cloth_at(mix(mix(low, high, ua.x), clew, ua.y), ua, t);
	vec3 b = cloth_at(mix(mix(low, high, ub.x), clew, ub.y), ub, t);
	NORMAL = normalize(cross(b - p, a - p) + vec3(0.0001, 0.0, 0.0));
	VERTEX = p;
	haze = air(CAMERA_POSITION_WORLD, (MODEL_MATRIX * vec4(p, 1.0)).xyz);
}

void fragment() {
	// Panels run parallel to the leech, with a seam of stitches between them.
	float strip = UV.x * 6.0;
	float id = floor(strip);
	float seam = smoothstep(0.045, 0.02, abs(fract(strip + 0.5) - 0.5)) * step(UV.y, 0.985);
	vec3 col = mix(cream, tile_teal, step(0.5, mod(id, 5.0) == 1.0 ? 1.0 : 0.0));
	float weave = texture(paint, vec2(UV.x * 2.1, UV.y * 1.7)).g;
	float stain = texture(paint, UV * vec2(0.7, 0.45) + 0.2).r;
	col *= 0.76 + 0.36 * weave;
	col = mix(col, col * vec3(0.72, 0.66, 0.56), smoothstep(0.42, 0.78, stain) * 0.55 + smoothstep(0.75, 1.0, UV.y) * 0.25);
	col = mix(col, rope * 0.72, seam * 0.7);
	ALBEDO = col;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	AO = 0.95;
	FOG = haze;
	ROUGHNESS = 1.0;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += painted_light(max(d, -d * 0.72), ATTENUATION, LIGHT_COLOR, 0.12);
}
