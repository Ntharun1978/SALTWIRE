shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Vertex colour with a faint painted grain and a soft rim, so flat shapes read as cut paper and wood.
uniform float flash = 0.0;
uniform vec3 flash_colour : source_color = vec3(1.0);
uniform float grain = 0.10;
varying vec3 world_pos;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float g = noise(world_pos * vec3(1.7, 3.1, 1.7));
	ALBEDO = COLOR.rgb * (1.0 - grain + 2.0 * grain * g);
	ALBEDO = mix(ALBEDO, flash_colour, flash);
	ROUGHNESS = 0.95;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = ALBEDO * rim * 0.22 + flash_colour * flash * 0.5;
}
