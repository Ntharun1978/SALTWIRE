shader_type spatial;
render_mode unshaded, shadows_disabled;
// Lamp glass and lit windows. `power` dims or brightens the painted colour.
uniform float power = 1.0;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	ALBEDO = COLOR.rgb * power;
}
