shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// A soft disc of light that always faces the camera. The instance colour sets tint and strength.
uniform float power = 1.0;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	mat4 face = mat4(vec4(INV_VIEW_MATRIX[0].xyz * size.x, 0.0), vec4(INV_VIEW_MATRIX[1].xyz * size.y, 0.0), vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float g = pow(clamp(1.0 - d, 0.0, 1.0), 2.4);
	ALBEDO = COLOR.rgb * power;
	ALPHA = g * COLOR.a;
}
