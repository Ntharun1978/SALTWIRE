shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Light around each lamp, drawn as a card that faces the camera. With `streak` it lies on the water instead
// and runs towards the viewer, like a reflection. Far lamps keep a minimum size, so the town twinkles from the sea.
uniform vec2 mouth;
uniform float wave = 0.0;
uniform float calm = 0.0;
uniform bool streak = false;
varying float power;

void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	float ph = fract(dot(c.xz, vec2(0.0731, 0.1173))) * 6.283;
	vec3 to = CAMERA_POSITION_WORLD - c;
	float d = length(to);
	float turn = (distance(c.xz, mouth) + c.y) / 330.0 + ph * 0.012;
	float lit = smoothstep(turn, turn + 0.05, wave) * (1.0 + 1.6 * smoothstep(turn + 0.16, turn + 0.04, wave));
	power = lit * (0.92 + 0.08 * sin(TIME * (1.0 - calm) * 2.3 + ph * 5.0)) * smoothstep(1400.0, 300.0, d);
	float grow = max(1.0, d / 85.0);
	power /= mix(1.0, grow, 0.55);
	// A card right in front of the lens would only be a veil.
	power *= smoothstep(1.0, 9.0, d);
	vec3 w;
	if (streak) {
		vec2 dir = normalize(to.xz);
		float len = min(c.y * 2.2 + 2.0, 9.0) * (1.0 + d / 70.0);
		w = vec3(c.x, 0.24, c.z);
		w.xz += dir * (VERTEX.y + 0.5) * len + vec2(-dir.y, dir.x) * VERTEX.x * size * 0.5 * grow;
	} else {
		c.y += sin(TIME * (1.0 - calm) * 0.9 + ph) * 0.05;
		w = c + to / d * 0.4 + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size * grow;
	}
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(w, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a;
	if (streak) {
		float ripple = sin(UV.y * 46.0 + TIME * 1.6 * (1.0 - calm) + sin(UV.y * 17.0) * 2.0) * 0.5 + 0.5;
		float x = abs(p.x + sin(UV.y * 31.0 + TIME) * 0.22);
		a = smoothstep(1.0, 0.0, x) * (0.25 + 0.75 * ripple) * smoothstep(1.0, 0.92, UV.y) * pow(UV.y, 1.3) * 0.42;
	} else {
		float r = length(p);
		a = (exp(-r * r * 6.0) * 0.46 + exp(-r * r * 60.0) * 0.5) * smoothstep(1.0, 0.7, r);
	}
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * a * power;
}
