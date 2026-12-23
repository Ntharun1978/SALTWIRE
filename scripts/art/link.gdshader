shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_always;
// Active link: signal yellow, a white core and a moving dash, so colour is never the only cue.
global uniform vec4 air_haze;
uniform vec3 tint : source_color = vec3(1.0, 0.83, 0.0);
uniform float reveal = 1.0;
uniform float dash = 6.0;
uniform float speed = 1.6;
uniform bool dotted = false;

void fragment() {
	if (UV.y > reveal) {
		discard;
	}
	float edge = abs(UV.x * 2.0 - 1.0);
	float move = fract(UV2.y * dash * 0.1 - TIME * speed);
	float core = smoothstep(0.42, 0.22, edge);
	float strand = 0.86 + 0.14 * sin((UV2.y * 5.0 + UV.x * 9.0));
	vec3 col = mix(tint * strand, vec3(1.0), core * 0.85);
	col = mix(col, vec3(1.0), smoothstep(0.80, 0.86, move) * smoothstep(1.0, 0.94, move) * 0.9);
	if (dotted && fract(UV2.y * 0.8 - TIME * 0.7) > 0.5) {
		discard;
	}
	ALBEDO = col;
	// Haze and mist must never hide what can be threaded: only a trace of the thin haze reaches it.
	FOG = vec4(air_haze.rgb, 0.3 * (1.0 - exp(-length(VERTEX) * air_haze.a)));
	ALPHA = 1.0; // Solid, but drawn after the standing banks of mist (see MistBanks.OVER).
}
