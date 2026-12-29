shader_type sky;
// A photographed sky, true to its brightness. What shiny things and shadows see below the horizon is the land: a dark line of trees, grass and asphalt.
uniform sampler2D photo : filter_linear, repeat_enable;
uniform float turn = 0.0;
uniform float gain = 1.0;
void sky() {
	vec3 d = EYEDIR; float a = atan(d.x, -d.z) / TAU;
	vec3 c = texture(photo, vec2(a + 0.5 + turn, clamp(acos(clamp(d.y, -1.0, 1.0)) / PI, 0.0, 0.53) * 2048.0 / 1100.0)).rgb; c = c * c * c * 8.0 * gain;
	if (AT_CUBEMAP_PASS) {
		float trees = 0.085 + 0.030 * sin(a * 61.0) + 0.018 * sin(a * 173.0 + 1.0);
		vec3 land = mix(vec3(0.075, 0.095, 0.045), vec3(0.150, 0.148, 0.145), smoothstep(-0.05, -0.30, d.y)) * 1.1 * gain;
		c = mix(c, vec3(0.055, 0.070, 0.045) * gain, smoothstep(trees + 0.012, trees - 0.012, d.y)); c = mix(c, land, smoothstep(0.004, -0.012, d.y));
	} else c = mix(c, vec3(0.95, 1.02, 1.12) * gain, smoothstep(0.16, 0.0, d.y) * 0.4) * 0.62;     // The camera is set for the land, a filter holds the sky back
	COLOR = c;
}
