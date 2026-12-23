shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// The way ahead: a pale ribbon with soft chevrons that drift towards the goal. UV2.x is metres along the way.
uniform vec3 pearl : source_color = vec3(0.95, 0.92, 0.85);
uniform vec3 brass : source_color = vec3(0.89, 0.80, 0.63);
uniform vec3 hem_tone : source_color = vec3(0.10, 0.24, 0.28);
uniform float hem_strength = 0.6;
uniform float strength = 0.0;
uniform float near_m = 0.0;
uniform float far_m = 40.0;
uniform float gap_m = 2.2;
uniform float flow = 1.0;

void fragment() {
	float side = abs(UV.x * 2.0 - 1.0);
	// Chevrons: the middle runs ahead of the edges.
	float run = (UV2.x + side * gap_m * 0.32 - TIME * 1.5 * flow) / gap_m;
	float wave = fract(-run);
	float chevron = smoothstep(0.0, 0.10, wave) * smoothstep(0.46, 0.16, wave);
	float edge = smoothstep(1.0, 0.72, side);
	float rim = smoothstep(0.62, 0.80, side) * edge;
	float along = smoothstep(near_m, near_m + 2.5, UV2.x) * smoothstep(far_m, far_m - gap_m * 5.0, UV2.x);
	// A dark hem behind each chevron, so that pearl reads on pale sand and paving too.
	float hem = smoothstep(0.36, 0.46, wave) * smoothstep(0.70, 0.54, wave);
	ALBEDO = mix(mix(brass, pearl, clamp(chevron + 0.2, 0.0, 1.0)), hem_tone, hem);
	ALPHA = clamp(0.24 * edge + 0.30 * rim + 0.86 * chevron * edge + hem_strength * hem * edge, 0.0, 0.97) * along * strength;
}
