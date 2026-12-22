shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// A wall of flying paper that runs outwards. One mesh, a strip of sheets around a circle:
// UV.x is the angle, UV.y the height inside the sheet, UV2.x a random number per sheet.
uniform float radius = 4.0;
uniform float tall = 1.0;
uniform float gap_at = 0.0;
uniform float gap_width = 0.0;
uniform float fade = 1.0;
varying float gone;
varying float up;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	float a = UV.x * 6.2831853;
	float rnd = UV2.x;
	float lift = UV2.y;
	float d = abs(mod(a - gap_at + 3.14159265, 6.2831853) - 3.14159265);
	gone = step(d, gap_width);
	float h = (lift + VERTEX.y) * tall;
	float curl = sin(lift * 3.0 + TIME * 9.0 + rnd * 20.0) * 0.12 + lift * lift * 0.5;
	float r = radius + VERTEX.z + curl + (rnd - 0.5) * 0.7;
	float side = VERTEX.x * (0.8 + 0.4 * rnd);
	float spin = rnd * 6.0 + TIME * (3.0 + rnd * 5.0);
	vec3 out_dir = vec3(sin(a), 0.0, cos(a));
	vec3 tan_dir = vec3(cos(a), 0.0, -sin(a));
	VERTEX = out_dir * (r + sin(spin) * 0.16 * UV.y) + tan_dir * side + vec3(0.0, h + sin(spin * 0.7) * 0.08, 0.0);
	NORMAL = normalize(-out_dir + vec3(0.0, 0.5 + 0.4 * sin(spin), 0.0));
	up = lift;
}

void fragment() {
	if (gone > 0.5 || fade < up) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * 0.22;
	ROUGHNESS = 1.0;
}
