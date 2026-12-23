shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_always;
// Thread rings keep their colour in any light. A selected ring gets a white pulse.
global uniform vec4 air_haze;
uniform float lit = 0.0;
uniform float live = 1.0;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	VERTEX *= 1.0 + lit * 0.12 * (1.0 + sin(TIME * 7.0));
}

void fragment() {
	float shade = 0.62 + 0.38 * clamp(NORMAL.y * 0.5 + 0.6, 0.0, 1.0);
	vec3 c = mix(vec3(0.16, 0.13, 0.08), COLOR.rgb * shade, live);
	ALBEDO = mix(c, vec3(1.0), lit * (0.45 + 0.3 * sin(TIME * 7.0)));
	// Haze and mist must never hide what can be threaded: only a trace of the thin haze reaches it.
	FOG = vec4(air_haze.rgb, 0.3 * (1.0 - exp(-length(VERTEX) * air_haze.a)));
	ALPHA = 1.0; // Solid, but drawn after the standing banks of mist (see MistBanks.OVER).
}
