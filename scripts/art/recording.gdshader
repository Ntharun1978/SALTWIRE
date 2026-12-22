shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;
// A recorded person: pale light in thin horizontal lines, brighter at the edges, with a slow roll like an old film.
uniform vec3 light : source_color = vec3(0.65, 0.80, 0.90);
uniform vec3 dark : source_color = vec3(0.25, 0.45, 0.71);
uniform float show = 1.0;
varying vec3 wp;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	float jump = step(0.985, fract(sin(floor(TIME * 9.0)) * 43758.5)) * 0.05;
	VERTEX.x += jump * sin(VERTEX.y * 40.0);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	float line = step(0.38, fract(wp.y * 26.0 - TIME * 0.7));
	float roll = smoothstep(0.0, 0.08, fract(wp.y * 0.35 - TIME * 0.12));
	float grey = dot(COLOR.rgb, vec3(0.3, 0.6, 0.1));
	ALBEDO = mix(mix(dark, light, clamp(grey * 1.3 + 0.25, 0.0, 1.0)), vec3(1.0), edge * 0.7) * (0.75 + 0.25 * roll);
	if (line * show < 0.5 && edge < 0.8) {
		discard;
	}
	if (show < 0.5) {
		discard;
	}
}
