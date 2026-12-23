shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A soft beam of sun through leaves, or a halo. UV.x runs across, UV.y from top to foot.
#include "paint.gdshaderinc"
uniform vec3 tint : source_color = vec3(1.0, 0.95, 0.82);
uniform float power = 0.16;
uniform float calm = 0.0;

void fragment() {
	float t = TIME * (1.0 - calm);
	float across = sin(UV.x * 3.1416);
	float rays = 0.55 + 0.45 * texture(paint, vec2(UV.x * 0.35 + t * 0.006, 0.2 + t * 0.004)).r;
	float along = smoothstep(0.0, 0.18, UV.y) * smoothstep(1.0, 0.45, UV.y);
	float facing = abs(dot(NORMAL, VIEW));
	float near = smoothstep(1.5, 9.0, -VERTEX.z) * smoothstep(110.0, 60.0, -VERTEX.z);
	ALBEDO = tint * across * across * rays * along * smoothstep(0.05, 0.6, facing) * near * power;
}
