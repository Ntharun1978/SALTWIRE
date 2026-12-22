shader_type spatial;
render_mode unshaded, shadows_disabled;
// Lit windows in the reef. Each has its own habits. A room goes dark while the beam looks at it.
uniform vec3 lit_colour : source_color = vec3(1.0, 0.83, 0.58);
uniform vec3 dark_colour : source_color = vec3(0.07, 0.09, 0.15);
uniform vec3 beam_from = vec3(0.0);
uniform float beam_angle = 0.0;
uniform float beam_wide = 0.45;
uniform float beam_on = 0.0;
// 0: watched. 1: shutters belong to the people inside.
uniform float restored = 0.0;
varying float on;
varying float fall;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float id = fract(sin(dot(at.xz + at.y, vec2(12.98, 78.23))) * 43758.5);
	float habit = smoothstep(-0.1, 0.1, sin(TIME * (0.12 + id * 0.16) + id * 40.0) + 0.55);
	vec2 to = normalize(at.xz - beam_from.xz);
	float off = acos(clamp(dot(to, vec2(cos(beam_angle), sin(beam_angle))), -1.0, 1.0));
	float seen = (1.0 - smoothstep(beam_wide, beam_wide + 0.25, off)) * beam_on;
	on = habit * (1.0 - seen);
	fall = VERTEX.y;
}

void fragment() {
	float bars = step(0.12, abs(fract(UV.x * 2.0) - 0.5)) * step(0.1, abs(fract(UV.y * 2.0) - 0.5));
	ALBEDO = mix(dark_colour, lit_colour * (0.75 + 0.35 * UV.y), on) * mix(0.35, 1.0, bars);
}
