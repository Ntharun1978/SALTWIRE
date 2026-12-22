// The painted air. The dome, the sea's reflection and the horizon all ask this one function.
uniform vec3 top : source_color;
uniform vec3 middle_air : source_color;
uniform vec3 low : source_color;
uniform vec3 sun : source_color;
uniform vec3 sun_dir = vec3(0.5, 0.5, 0.5);

vec3 sky_tone(vec3 dir) {
	float y = max(dir.y, 0.0);
	vec3 col = mix(low, middle_air, smoothstep(0.0, 0.20, y));
	col = mix(col, top, smoothstep(0.12, 0.72, y));
	float s = max(dot(dir, sun_dir), 0.0);
	return col + sun * (pow(s, 5.0) * 0.10 + pow(s, 40.0) * 0.16);
}
