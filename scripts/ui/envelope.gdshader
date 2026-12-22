shader_type canvas_item;
// Four paper flaps close over the view like an envelope: the sides first, then the lower flap, then the upper one.
uniform float closed : hint_range(0.0, 1.0) = 0.0;
uniform bool plain = false;
uniform vec4 paper : source_color = vec4(0.93, 0.89, 0.80, 1.0);
uniform vec4 lining : source_color = vec4(0.09, 0.31, 0.36, 1.0);
uniform vec2 dp = vec2(800.0, 360.0);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

float part(float from, float to) {
	return smoothstep(0.0, 1.0, clamp((closed - from) / (to - from), 0.0, 1.0));
}

// Lays one flap over what is there. d is how far inside its edge the point lies.
void lay(inout vec4 c, float d, vec3 tone) {
	float shadow = smoothstep(-0.07, 0.0, d) * (1.0 - step(0.0, d));
	c = mix(c, vec4(0.02, 0.06, 0.08, max(c.a, 0.45)), shadow * 0.45);
	float on = smoothstep(-0.002, 0.002, d);
	vec3 lit = tone + vec3(0.10) * (1.0 - smoothstep(0.0, 0.008, d));
	c = mix(c, vec4(lit, 1.0), on);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	if (plain) {
		COLOR = vec4(0.05, 0.12, 0.17, closed);
	} else {
		vec4 c = vec4(0.0);
		float side = mix(-0.08, 1.12, part(0.0, 0.55));
		float low = mix(-0.08, 1.16, part(0.2, 0.75));
		float top = mix(-0.08, 1.24, part(0.4, 1.0));
		vec3 t = paper.rgb;
		float ax = abs(p.x);
		// Each flap is a shallow triangle that grows from its own edge.
		lay(c, side - (1.0 - ax) - abs(p.y) * 0.34 * side, t * 0.90);
		lay(c, low - (1.0 - p.y) - ax * 0.52 * low, t * 0.96);
		lay(c, top - (1.0 + p.y) - ax * 0.60 * top, t);
		vec4 g = texture(grain, UV * dp / 256.0);
		c.rgb = mix(c.rgb, g.rgb, g.a * c.a);
		// A coloured lining glimpsed along the outer rim, like airmail.
		vec2 e = (1.0 - abs(p)) * dp * 0.5;
		float rim = min(e.x, e.y);
		float slant = step(0.5, fract((UV.x * dp.x + UV.y * dp.y) / 44.0));
		c.rgb = mix(c.rgb, mix(lining.rgb, vec3(0.75, 0.54, 0.39), slant), (1.0 - smoothstep(8.0, 9.0, rim)) * c.a * 0.85);
		c.a *= step(0.001, closed);
		COLOR = c;
	}
}
