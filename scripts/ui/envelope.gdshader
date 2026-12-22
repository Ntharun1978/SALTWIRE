shader_type canvas_item;
// Four paper flaps close over the view like an envelope.
uniform float closed : hint_range(0.0, 1.0) = 0.0;
uniform bool plain = false;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = max(abs(p.x), abs(p.y));
	float reach = 1.0 - closed * 1.02;
	float inside = smoothstep(reach - 0.01, reach + 0.01, edge);
	float side = abs(p.x) > abs(p.y) ? 0.93 : (p.y < 0.0 ? 1.0 : 0.88);
	float crease = 1.0 - 0.18 * smoothstep(0.02, 0.0, abs(abs(p.x) - abs(p.y)));
	vec3 paper = vec3(0.93, 0.90, 0.82) * side * crease;
	COLOR = plain ? vec4(0.05, 0.12, 0.17, closed) : vec4(paper, inside * step(0.001, closed));
}
