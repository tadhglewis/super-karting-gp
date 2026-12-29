shader_type sky;
// A photographed sky, true to its brightness. What shiny things and shadows see below the horizon is the land: a dark line of trees, grass and asphalt.
uniform sampler2D photo : filter_linear, repeat_enable;
uniform float turn = 0.0;
uniform float gain = 1.0;
uniform vec3 sun_at = vec3(0.0, 1.0, 0.0);
uniform float web = 0.0;     // The web renderer takes the sky's light for sRGB and cuts it off at 1: hand it over that way, at half strength. World sets the sky's energy to 1.4142, which counts twice for light and once for the eye
void sky() {
	vec3 d = EYEDIR; float a = atan(d.x, -d.z) / TAU;
	vec3 c = texture(photo, vec2(a + 0.5 + turn, clamp(acos(clamp(d.y, -1.0, 1.0)) / PI, 0.0, 0.53) * 2048.0 / 1100.0)).rgb; c = c * c * c * 8.0 * gain;
	if (AT_CUBEMAP_PASS) {
		float trees = 0.085 + 0.030 * sin(a * 61.0) + 0.018 * sin(a * 173.0 + 1.0);
		vec3 land = mix(vec3(0.075, 0.095, 0.045), vec3(0.150, 0.148, 0.145), smoothstep(-0.05, -0.30, d.y)) * 1.1 * gain;
		c = mix(c, vec3(0.055, 0.070, 0.045) * gain, smoothstep(trees + 0.012, trees - 0.012, d.y)); c = mix(c, land, smoothstep(0.004, -0.012, d.y));
	} else {     // Haze: thicker towards the horizon, golden towards the sun
		float near = max(dot(normalize(vec3(d.x, 0.0, d.z)), normalize(vec3(sun_at.x, 0.0, sun_at.z))), 0.0); vec3 haze = mix(vec3(0.98, 0.93, 0.88), vec3(1.45, 1.12, 0.78), pow(near, 6.0));
		c = c * 1.35; float hot = max(c.r, max(c.g, c.b)); c *= hot > 0.9 ? (0.9 + (hot - 0.9) / (1.0 + (hot - 0.9) * 0.55)) / hot : 1.0; c = mix(c, haze, pow(clamp(1.0 - d.y, 0.0, 1.0), 9.0) * 0.75);
	}
	if (AT_CUBEMAP_PASS && web > 0.5) { c = clamp(c * 0.5, 0.0, 1.0); c = mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c)); }
	else if (web > 0.5) c /= 1.4142;
	COLOR = c;
}
