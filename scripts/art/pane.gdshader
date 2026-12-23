shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
// One sheet of old glass. `fog` runs from clear to steamed over, from the edges inwards.
uniform vec3 tint : source_color = vec3(0.65, 0.8, 0.9);
uniform vec3 mist : source_color = vec3(0.90, 0.95, 0.97);
uniform float fog = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float streak = smoothstep(0.06, 0.0, abs(fract(UV.x * 1.1 + UV.y * 0.7) - 0.32)) * 0.35;
	float edge = max(abs(p.x), abs(p.y));
	float blot = 0.5 + 0.5 * sin(p.x * 5.0 + 1.3) * sin(p.y * 4.0 + p.x * 2.0);
	float f = smoothstep(0.0, 0.35, fog * 1.5 - (1.0 - edge) * 0.5 - blot * 0.18);
	ALBEDO = mix(tint, mist, f);
	ALPHA = mix(0.16 + streak, 0.86, f);
}
