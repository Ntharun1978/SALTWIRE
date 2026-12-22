shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
// White lines that stream along the wind. `strength` is 0 in calm air, about 0.5 as a warning and 1 in a gust.
uniform float strength = 0.0;
uniform vec2 size = vec2(10.0);
uniform float clock = 0.0;

void fragment() {
	float lane = floor(UV.x * size.x * 1.6);
	float seed = fract(sin(lane * 12.9898) * 43758.5453);
	float across = abs(fract(UV.x * size.x * 1.6) - 0.5) * 2.0;
	float run = fract(UV.y * size.y / 7.0 + clock * (0.6 + 0.5 * seed) + seed * 7.0);
	float dash = smoothstep(0.0, 0.12, run) * (1.0 - smoothstep(0.35 + 0.25 * seed, 0.5 + 0.3 * seed, run));
	float line = (1.0 - smoothstep(0.10, 0.26, across)) * step(0.3, seed);
	float ends = smoothstep(0.0, 0.08, UV.y) * (1.0 - smoothstep(0.92, 1.0, UV.y));
	ALBEDO = vec3(0.97, 0.99, 1.0);
	ALPHA = line * dash * ends * strength * 0.9;
}
