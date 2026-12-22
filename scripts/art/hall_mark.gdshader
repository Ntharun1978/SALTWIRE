shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Chalk under a paper wave: a running ring with an opening, and two posts that show where the opening is.
uniform float radius = 0.3;
uniform float width = 0.03;
uniform float gap_at = 0.0;
uniform float gap_width = 0.0;
uniform float fade = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.x, p.y);
	float d = abs(mod(a - gap_at + 3.14159265, 6.2831853) - 3.14159265);
	float ring = smoothstep(width, width * 0.6, abs(r - radius)) * step(gap_width, d);
	float lane = step(d, gap_width) * step(r, 1.0) * step(0.18, r);
	float chevron = step(0.55, fract(r * 9.0 - TIME * 1.4 + d * 1.6)) * 0.42;
	float rail = smoothstep(0.05, 0.02, abs(d - gap_width) * r) * step(0.18, r) * 0.85;
	float alpha = max(ring, gap_width > 0.0 ? max(lane * chevron, rail) : 0.0);
	ALBEDO = vec3(0.97, 0.98, 0.94);
	ALPHA = alpha * fade * step(r, 1.0) * 0.92;
}
