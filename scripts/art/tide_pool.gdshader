shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix, shadows_disabled;
// Still water. Clear from above, a mirror at low angles, with a slow ring of light.
uniform vec3 tint : source_color = vec3(0.3, 0.45, 0.55);
uniform vec3 mirror : source_color = vec3(0.62, 0.74, 0.8);
uniform float body = 0.35;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float low = pow(1.0 - clamp(dot(vec3(0.0, 1.0, 0.0), normalize(CAMERA_POSITION_WORLD - at)), 0.0, 1.0), 2.4);
	float wave = sin(at.x * 2.3 + TIME * 0.7) * sin(at.z * 2.9 - TIME * 0.5) + 0.5 * sin((at.x + at.z) * 4.7 + TIME * 1.1);
	float glint = smoothstep(1.02, 1.3, wave);
	ALBEDO = mix(tint, mirror, clamp(low + glint * 0.5, 0.0, 1.0));
	ALPHA = clamp(body + low * 0.6 + glint * 0.25, 0.0, 0.96);
}
