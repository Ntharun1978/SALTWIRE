shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, blend_mix;
// A round puff that always faces the camera.
void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p) + 0.12 * sin(atan(p.y, p.x) * 5.0);
	ALBEDO = mix(vec3(0.86, 0.90, 0.92), vec3(1.0), 0.5 - p.y * 0.5);
	ALPHA = COLOR.a * smoothstep(1.0, 0.35, r);
}
