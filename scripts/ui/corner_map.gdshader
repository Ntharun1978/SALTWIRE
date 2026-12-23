shader_type canvas_item;
// The round map in the corner: sea, land, coast line and paths of one island, turned so that ahead is up.
uniform sampler2D island : filter_linear, repeat_disable;
uniform vec4 land : source_color;
uniform vec4 high : source_color;
uniform vec4 sea : source_color;
uniform vec4 ink : source_color;
uniform vec4 road : source_color;
uniform vec4 rim : source_color;
// Where Iri stands on the picture, how much of it the circle spans, and the turn.
uniform vec2 middle = vec2(0.5);
uniform vec2 span = vec2(0.2);
uniform float turn = 0.0;
uniform float radius_px = 48.0;
uniform float ink_width = 0.12;

void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float r = length(d);
	float px = 1.0 / radius_px;
	float c = cos(turn);
	float s = sin(turn);
	vec2 at = middle + vec2(d.x * c + d.y * s, -d.x * s + d.y * c) * span * 0.5;
	vec3 m = texture(island, at).rgb;
	if (at.x < 0.0 || at.y < 0.0 || at.x > 1.0 || at.y > 1.0) {
		m = vec3(0.0);
	}
	float soft = max(fwidth(m.r), 0.012);
	float on_land = smoothstep(0.5 - soft, 0.5 + soft, m.r);
	float coast = 1.0 - smoothstep(ink_width * 0.5, ink_width * 0.5 + soft * 1.5, abs(m.r - 0.5));
	float shoal = smoothstep(0.12, 0.45, m.r) * (1.0 - on_land);
	vec3 col = mix(sea.rgb, mix(sea.rgb, ink.rgb, 0.22), shoal);
	// Height lines every ten metres, as on the large chart.
	float step_m = fract(m.b * 5.0);
	float line = (1.0 - smoothstep(0.0, 0.16, min(step_m, 1.0 - step_m))) * step(0.1, m.b) * 0.16;
	vec3 ground = mix(mix(land.rgb, high.rgb, m.b), ink.rgb, line);
	ground = mix(ground, road.rgb, smoothstep(0.15, 0.6, m.g) * 0.75);
	col = mix(col, ground, on_land);
	col = mix(col, ink.rgb, coast * 0.8);
	col *= 1.0 - 0.18 * smoothstep(0.72, 1.0, r);
	float edge = smoothstep(1.0 - 4.6 * px, 1.0 - 3.6 * px, r);
	col = mix(col, vec3(0.043, 0.118, 0.157), edge);
	col = mix(col, rim.rgb, smoothstep(1.0 - 2.6 * px, 1.0 - 1.8 * px, r));
	COLOR = vec4(col, (1.0 - smoothstep(1.0 - 1.4 * px, 1.0, r)) * COLOR.a);
}
