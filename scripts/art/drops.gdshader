shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, blend_add, skip_vertex_transform, fog_disabled;
// Rain that climbs, drifting motes and spray. Each speck has a home in a box that repeats around the camera.
uniform vec3 middle;
uniform vec3 box = vec3(40.0, 24.0, 40.0);
uniform vec3 drift = vec3(0.0, 1.0, 0.0); // Metres a second.
uniform vec2 stretch = vec2(0.02, 0.5); // Half width and half height in metres.
uniform vec3 tint : source_color;
uniform float power = 0.5;
uniform float wander = 0.0;
uniform float calm = 0.0;
uniform bool fixed_box = false;
varying vec2 q;
varying float gain;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	float t = TIME * (1.0 - calm * 0.7);
	vec3 p = seed.xyz * box + drift * t * (0.7 + 0.6 * seed.w);
	p += wander * vec3(sin(t * 0.7 + seed.w * 40.0), sin(t * 0.5 + seed.x * 40.0), cos(t * 0.6 + seed.z * 40.0));
	p = middle + mod(p - (fixed_box ? vec3(0.0) : middle) + box * 0.5, box) - box * 0.5;
	vec3 to = CAMERA_POSITION_WORLD - p;
	vec3 along = wander > 0.0 ? INV_VIEW_MATRIX[1].xyz : normalize(drift + vec3(0.0001));
	vec3 side = normalize(cross(along, to));
	float dist = length(to);
	float blink = wander > 0.0 ? 0.35 + 0.65 * pow(sin(t * 1.1 + seed.w * 50.0) * 0.5 + 0.5, 2.0) : 1.0;
	vec3 edge = abs(p - middle) / (box * 0.5);
	gain = power * blink * smoothstep(1.0, 0.8, max(edge.x, max(edge.y, edge.z))) * smoothstep(1.2, 6.0, dist);
	p += side * VERTEX.x * stretch.x * (0.6 + 0.8 * seed.w) + along * VERTEX.y * stretch.y * (0.6 + 0.8 * seed.w);
	q = VERTEX.xy;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
}

void fragment() {
	float r = wander > 0.0 ? length(q) : abs(q.x);
	float a = smoothstep(1.0, 0.0, r);
	a *= wander > 0.0 ? a : smoothstep(1.0, 0.2, abs(q.y));
	ALBEDO = tint * a * gain;
}
