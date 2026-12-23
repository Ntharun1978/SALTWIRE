shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
// Furnace breath along -Z, one metre long before scaling. `ghost` leaves only thin lines of light: a picture of a flame.
uniform vec3 molten : source_color;
uniform vec3 molten_core : source_color;
uniform vec3 molten_rim : source_color;
uniform vec3 glass_light : source_color;
uniform float power = 1.0;
uniform float ghost = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

varying vec2 way;

void vertex() {
	way = vec2(atan(VERTEX.y, VERTEX.x), -VERTEX.z);
	VERTEX.xy *= 0.9 + 0.2 * noise(vec2(way.x * 2.0, way.y * 6.0 - TIME * 11.0));
}

void fragment() {
	float rim = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	float n = noise(vec2(way.x * 1.8, way.y * 9.0 - TIME * 13.0)) * 0.65 + noise(vec2(way.x * 4.0, way.y * 22.0 - TIME * 21.0)) * 0.35;
	float body = smoothstep(way.y * 0.85 - 0.25, way.y * 0.85 + 0.12, n) * (1.0 - rim * 0.75);
	vec3 col = mix(molten_core, molten, smoothstep(0.1, 0.55, way.y + (0.5 - n) * 0.5));
	col = mix(col, molten_rim, smoothstep(0.55, 1.05, way.y + rim * 0.3));
	float line = step(0.93, fract(way.y * 12.0 - TIME * 2.0)) + smoothstep(0.8, 0.95, rim) * 0.6;
	ALBEDO = mix(col, glass_light, ghost);
	ALPHA = clamp(mix(body * 0.95, line * 0.55, ghost), 0.0, 1.0) * power;
}
