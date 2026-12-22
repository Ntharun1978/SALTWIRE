shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Kiln Sound: warm ash over split basalt, layered cliffs, salt where the sea has dried, and a glow in the cracks near the kiln.
uniform sampler2D cells : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 salt : source_color;
uniform vec3 ash : source_color;
uniform vec3 ash_dark : source_color;
uniform vec3 rock : source_color;
uniform vec3 rock_dark : source_color;
uniform vec3 ember : source_color;
uniform vec3 hot_at = vec3(0.0);
uniform vec3 flats_at = vec3(0.0);
uniform float heat = 1.0;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

void fragment() {
	float up = normalize(wn).y;
	float broad = texture(cells, wp.xz * 0.0065 + 0.37).r;
	float mid = texture(cells, wp.xz * 0.031).r;
	float fine = texture(cells, wp.xz * 0.17).r;
	float plate = texture(cells, wp.xz * 0.083 + 0.21).r;
	float dist = length(wp - CAMERA_POSITION_WORLD);
	float near = smoothstep(90.0, 15.0, dist);
	vec3 top = mix(ash_dark, ash, smoothstep(0.15, 0.7, broad * 0.7 + mid * 0.45));
	// Bare plates of split stone show through the ash in patches.
	float bare = smoothstep(0.46, 0.60, texture(cells, wp.xz * 0.013 + 0.11).r + (mid - 0.4) * 0.35);
	float split = 1.0 - smoothstep(0.02, 0.13, plate);
	vec3 stone = mix(rock, rock_dark, 0.35 + 0.4 * (1.0 - fine));
	top = mix(top, stone, bare * 0.85);
	top = mix(top, rock_dark * 0.7, split * (0.30 + 0.5 * bare) * near);
	// Cliffs: columns below, strata above.
	float col = texture(cells, vec2((wp.x + wp.z) * 0.11, wp.y * 0.012)).r;
	float strata = texture(cells, vec2((wp.x - wp.z) * 0.012, wp.y * 0.13)).r;
	vec3 cliff = mix(rock_dark, rock, smoothstep(0.1, 0.75, col * 0.65 + strata * 0.5));
	vec3 c = mix(cliff, top, smoothstep(0.74, 0.88, up + (mid - 0.5) * 0.12));
	// Salt: a white margin at the sea and round the flats.
	float low = 1.0 - smoothstep(1.0, 2.1, wp.y + (mid - 0.45) * 1.6);
	float pan = 1.0 - smoothstep(48.0, 74.0, length(wp.xz - flats_at.xz) + (broad - 0.4) * 34.0);
	float white = clamp(max(low, pan * 0.85), 0.0, 1.0) * smoothstep(0.7, 0.85, up);
	c = mix(c, salt * (0.86 + 0.16 * fine), white * (1.0 - split * 0.35 * near));
	c *= mix(0.72, 1.0, smoothstep(-1.4, 0.35, wp.y));
	float glow = split * smoothstep(75.0, 20.0, length(wp.xz - hot_at.xz)) * heat * step(3.0, wp.y);
	ALBEDO = c * (0.93 + 0.14 * fine);
	EMISSION = ember * glow * 0.8;
	ROUGHNESS = 1.0;
}
