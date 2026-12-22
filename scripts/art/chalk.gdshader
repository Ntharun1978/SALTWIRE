shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// White chalk with a dark edge, readable on any floor. `fill` runs from 0 to 1 over the warning.
uniform int kind = 0;
uniform vec2 size = vec2(1.0);
uniform float fill = 0.0;
uniform float radius = 1.0;
uniform float width = 0.08;
uniform float arc = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = 0.0;
	float dark = 0.0;
	if (kind == 0) {
		float edge = abs(p.x);
		float along = UV.y * size.y;
		float rail = smoothstep(0.80, 0.86, edge) * step(0.35, fract(along * 0.7));
		float run = 1.0 - UV.y;
		float stripe = step(0.5, fract((along + UV.x * size.x) * 0.55));
		float filled = step(run, fill) * (0.35 + 0.30 * stripe);
		a = max(rail, filled);
		dark = smoothstep(0.93, 0.97, edge);
	} else if (kind == 1) {
		float r = length(p);
		float rim = smoothstep(0.88, 0.92, r) * smoothstep(1.0, 0.97, r);
		float stripe = step(0.5, fract((p.x + p.y) * size.x * 0.4));
		a = max(rim, step(r, fill * 0.9) * (0.30 + 0.30 * stripe));
		a *= step(r, 1.0);
		dark = smoothstep(0.96, 0.98, r) * step(r, 1.0);
	} else if (kind == 2) {
		float r = length(p);
		float d = abs(r - radius);
		a = smoothstep(width, width * 0.6, d);
		dark = smoothstep(width * 0.75, width, d) * step(d, width);
	} else if (kind == 3) {
		float r = length(p);
		float ang = atan(p.y, p.x) / 6.28318;
		float s = fract(r * 3.0 - ang - TIME * 0.8);
		a = step(r, 1.0) * max(smoothstep(0.90, 0.95, r), step(r, max(fill, 0.02)) * step(0.55, s) * 0.8);
	} else if (kind == 4) {
		float r = length(p);
		float ang = abs(atan(p.x, -p.y));
		float in_fan = step(ang, arc) * step(r, 1.0);
		float rim = max(smoothstep(0.93, 0.96, r), smoothstep(arc - 0.05, arc - 0.02, ang));
		a = in_fan * max(rim, step(r, fill) * (0.28 + 0.28 * step(0.5, fract(r * 6.0))));
	} else {
		float zig = abs(fract(UV.y * 7.0) - 0.5) * 2.0;
		a = smoothstep(0.22, 0.12, abs(p.x - (zig - 0.5) * 0.9));
		a = max(a, smoothstep(0.10, 0.05, abs(abs(p.x) - 0.85)));
	}
	ALBEDO = mix(vec3(0.97, 0.98, 0.94), vec3(0.08, 0.12, 0.16), clamp(dark, 0.0, 1.0));
	ALPHA = clamp(max(a, dark * 0.8), 0.0, 1.0) * 0.92;
}
