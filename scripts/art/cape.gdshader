shader_type spatial;
render_mode cull_back, specular_disabled;
// Heavy wool. The simulated points arrive in `cloth`; this lays a much finer sheet over them with smooth curves between, adds the
// small folds that are too fine to simulate, and lights it. UV is the place on the cloth, UV2.x is 1 on the lining.
const int COLS = 13;
const int ROWS = 7;
uniform vec3 cloth[91];
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 inside : source_color = vec3(0.5);
uniform float flash = 0.0;
uniform sampler2DArray grain : filter_linear_mipmap_anisotropic, repeat_enable;
#include "paint.gdshaderinc"
varying float hollow;
varying vec4 haze;
varying float open_sun;

vec4 bend(float t) {
	return vec4(((-0.5 * t + 1.0) * t - 0.5) * t, (1.5 * t - 2.5) * t * t + 1.0, ((-1.5 * t + 2.0) * t + 0.5) * t, (0.5 * t - 0.5) * t * t);
}

vec4 bend_slope(float t) {
	return vec4((-1.5 * t + 2.0) * t - 0.5, (4.5 * t - 5.0) * t, (-4.5 * t + 4.0) * t + 0.5, (1.5 * t - 1.0) * t);
}

void vertex() {
	vec2 at = UV * vec2(float(COLS - 1), float(ROWS - 1));
	ivec2 cell = min(ivec2(at), ivec2(COLS - 2, ROWS - 2));
	vec2 f = at - vec2(cell);
	vec4 wu = bend(f.x);
	vec4 wv = bend(f.y);
	vec4 su = bend_slope(f.x);
	vec4 sv = bend_slope(f.y);
	vec3 p = vec3(0.0);
	vec3 du = vec3(0.0);
	vec3 dv = vec3(0.0);
	vec3 near = vec3(0.0);
	for (int j = 0; j < 4; j++) {
		int row = clamp(cell.y + j - 1, 0, ROWS - 1) * COLS;
		for (int i = 0; i < 4; i++) {
			vec3 q = cloth[row + clamp(cell.x + i - 1, 0, COLS - 1)];
			p += q * wu[i] * wv[j];
			du += q * su[i] * wv[j];
			dv += q * wu[i] * sv[j];
			near += q * 0.0625;
		}
	}
	vec3 n = normalize(cross(du, dv));
	// Narrow falls of cloth between the simulated ones, deeper towards the hem.
	float loose = smoothstep(0.18, 0.95, UV.y);
	float a = UV.x * 74.0 + 2.2 * sin(UV.x * 23.0) + 1.3 * UV.y;
	float b = UV.x * 41.0 - 2.0 * UV.y + 1.7;
	float deep = 0.0052 * loose;
	p += n * deep * (sin(a) + 0.8 * sin(b));
	du += n * deep * (cos(a) * (74.0 + 50.6 * cos(UV.x * 23.0)) + 0.8 * cos(b) * 41.0) / float(COLS - 1);
	n = normalize(cross(du, dv));
	hollow = dot(near - p, n) * 16.0 - (sin(a) + 0.8 * sin(b)) * 0.10 * loose;
	VERTEX = p - n * 0.0045 * UV2.x;
	vec3 at_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	haze = air(CAMERA_POSITION_WORLD, at_world);
	open_sun = under_clouds(at_world.xz, TIME);
	NORMAL = UV2.x > 0.5 ? -n : n;
	TANGENT = normalize(du);
	BINORMAL = normalize(cross(NORMAL, TANGENT));
}

void fragment() {
	vec2 place = UV * vec2(17.0, 8.0);
	vec4 g = texture(grain, vec3(place, 2.0));
	vec2 fine = (g.rg * 2.0 - 1.0) * 0.55;
	vec3 n = normalize(NORMAL);
	// A turned hem with its row of stitches.
	float edge = min(min(UV.x, 1.0 - UV.x) * 1.25, (1.0 - UV.y) * 0.60);
	float fold = smoothstep(0.022, 0.018, edge);
	float stitch = smoothstep(0.0022, 0.0008, abs(edge - 0.0155)) * step(0.35, fract((UV.x + UV.y) * 90.0));
	float line = smoothstep(0.004, 0.0, abs(edge - 0.021));
	vec3 c = mix(tint, inside, step(0.5, UV2.x));
	// The colour grade adds saturation. The vermilion stays vermilion when a little is taken out first.
	c = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, 0.98);
	c *= (0.52 + 0.66 * g.b) * (1.0 - 0.45 * line) * (1.0 - 0.22 * stitch) * (1.0 + 0.05 * fold);
	float open = clamp(0.92 - hollow, 0.35, 1.0);
	NORMAL = normalize(n + TANGENT * fine.x + BINORMAL * fine.y);
	ALBEDO = mix(c, vec3(1.0), flash);
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.5;
	AO = open * mix(0.58, 1.0, up) * mix(1.0, 0.6, UV2.x);
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = 1.0;
	FOG = haze;
	EMISSION = ALBEDO * flash * 0.4;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// Loose fibres at grazing angles, and a little sun that comes through from the other side.
	float lit = clamp(ndl, 0.0, 1.0) + edge * edge * edge * 0.40 * clamp(ndl + 0.4, 0.0, 1.0) + 0.16 * clamp(-ndl, 0.0, 1.0);
	DIFFUSE_LIGHT += lit * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? open_sun : 1.0) * LIGHT_COLOR / PI;
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * 0.20;
	}
}
