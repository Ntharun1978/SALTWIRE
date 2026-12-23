shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix, shadows_disabled;
// Still water. Clear from above, a mirror at low angles, with a slow ring of light.
#include "paint.gdshaderinc"
uniform vec3 tint : source_color = vec3(0.3, 0.45, 0.55);
uniform vec3 mirror : source_color = vec3(0.62, 0.74, 0.8);
uniform float body = 0.35;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float low = pow(1.0 - clamp(dot(vec3(0.0, 1.0, 0.0), normalize(CAMERA_POSITION_WORLD - at)), 0.0, 1.0), 2.4);
	vec2 slow = texture(paint, at.xz * 0.16 + TIME * vec2(0.008, 0.011)).rg;
	vec2 quick = texture(paint, at.zx * 0.41 - TIME * vec2(0.013, 0.006)).gr;
	float glint = smoothstep(1.16, 1.34, slow.x + quick.y);
	low = clamp(low + (slow.x - 0.5) * 0.22 * (0.3 + low), 0.0, 1.0);
	ALBEDO = mix(tint, mirror, clamp(low + glint * 0.5, 0.0, 1.0));
	ALPHA = clamp(body + low * 0.6 + glint * 0.25, 0.0, 0.96);
	FOG = air(CAMERA_POSITION_WORLD, at);
}
