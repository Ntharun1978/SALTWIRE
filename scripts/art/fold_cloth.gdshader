shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Painted cloth that moves in the wind. Vertex alpha says how loose a corner is. 0 holds still.
uniform float wind = 1.0;
uniform float speed = 2.2;
// Turns loose corners around local Z, for pinwheels and vanes. Radians a second.
uniform float spin = 0.0;
uniform float flash = 0.0;
uniform vec3 flash_colour : source_color = vec3(1.0);

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float loose = 1.0 - COLOR.a;
	if (spin > 0.0 && loose > 0.5) {
		float turn = TIME * spin + at.x * 3.0;
		mat2 r = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
		VERTEX.xy = r * VERTEX.xy;
		NORMAL.xy = r * NORMAL.xy;
		loose = 0.0;
	}
	float a = sin(TIME * speed + at.x * 0.55 + at.z * 0.45 + at.y * 0.3);
	float b = sin(TIME * speed * 1.7 + at.x * 1.3 - at.y * 0.9);
	VERTEX += NORMAL * (a * 0.7 + b * 0.3) * loose * wind;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	ALBEDO = mix(COLOR.rgb, flash_colour, flash);
	ROUGHNESS = 0.95;
	// Light shines through thin cloth a little.
	EMISSION = COLOR.rgb * 0.16 + flash_colour * flash * 0.5;
}
