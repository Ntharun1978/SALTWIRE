// The air between the eye and what it sees. Every scenery shader asks this one function and writes the answer to FOG, so
// land, sea, trees and the foot of the sky sink into the same haze. SeaSky sets the numbers once a frame.
// Thin haze grows with distance. Mist lies on low ground and water, thins with height, and drifts in banks. Both turn
// bright towards the sun. Nothing here reads the depth buffer, which is slow on a phone.
global uniform vec4 air_haze; // colour, and thickness for each metre
global uniform vec4 air_glow; // sunlight caught in the haze, and 0 when simple graphics leave the fine ground detail out
global uniform vec4 air_sun; // direction to the sun or moon, and the metres around the eye that stay clear
global uniform vec4 air_mist; // foot in metres, depth in metres, thickness at the foot, share that drifts in banks
global uniform vec4 air_drift; // how far the banks have moved, wet weather from 0 to 1, light thrown back by the ground
global uniform vec4 sky_drift; // metres the clouds have moved, how heaped a spot must be to lie in shade, turn of the drifting sky from 0 to 1

vec3 air_colour(vec3 dir) {
	float s = max(dot(dir, air_sun.xyz), 0.0);
	return air_haze.rgb + air_glow.rgb * (0.22 * s * s + 0.55 * pow(s, 9.0));
}

float air_bank(vec2 xz) {
	float slow = textureLod(paint, xz * 0.0047 + air_drift.xy, 0.0).r;
	float quick = textureLod(paint, xz * 0.0151 - air_drift.yx * 1.7, 0.0).r;
	return smoothstep(0.34, 0.72, slow * 0.68 + quick * 0.32);
}

vec4 air(vec3 eye, vec3 at) {
	vec3 ray = at - eye;
	float dist = length(ray);
	float run = max(dist - air_sun.w, 0.0);
	// The mean of the mist along the ray has a closed form, because it thins exponentially with height.
	float haze = run * air_haze.a * run / (run + 170.0); // Near things stay crisp, far ones sink back layer by layer.
	float a = max(eye.y - air_mist.x, 0.0) / air_mist.y;
	float b = max(at.y - air_mist.x, 0.0) / air_mist.y;
	float mean = abs(a - b) < 0.01 ? exp(-a) : (exp(-b) - exp(-a)) / (a - b);
	float mist = min(run, 240.0) * air_mist.z * mean;
	// Banks cost two texture reads: none near by, in clear air, or with simple graphics.
	if (air_mist.w * mist > 0.02 && run > 4.0) {
		mist *= mix(1.0, air_bank(at.xz) * 1.9, air_mist.w * smoothstep(4.0, 26.0, run));
	}
	return vec4(air_colour(ray / max(dist, 0.01)), 1.0 - exp(-haze - mist));
}

// How much of the haze stands in front of the sky itself, by the height of the view direction.
float air_skyline(float y) {
	return exp(-max(y, 0.0) * 19.0);
}
