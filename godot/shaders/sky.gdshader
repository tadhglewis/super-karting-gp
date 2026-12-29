shader_type sky;
uniform sampler2D photo : filter_linear, repeat_enable;
uniform float turn = 0.0;
uniform vec3 haze : source_color = vec3(0.70, 0.78, 0.87);
void sky() {
	vec3 d = EYEDIR;
	float u = atan(d.x, -d.z) / TAU + 0.5 + turn;
	float v = clamp(acos(clamp(d.y, -1.0, 1.0)) / PI, 0.0, 0.525) * 2048.0 / 1100.0;
	vec3 c = textureLod(photo, vec2(u, v), 0.0).rgb; c = c * c * 6.0; float lum = dot(c, vec3(0.25, 0.6, 0.15)); c = mix(vec3(lum), c, 0.80) * mix(2.1, 1.25, smoothstep(0.35, 1.2, lum)) + vec3(0.02, 0.035, 0.05);
	COLOR = mix(c, haze, smoothstep(0.32, -0.02, d.y) * 0.62);
	if (d.y < -0.02) COLOR = vec3(0.34, 0.40, 0.36);
}
