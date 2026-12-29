shader_type sky;
uniform sampler2D sky : filter_linear, repeat_enable;
uniform float turn = 0.0;
uniform vec3 haze : source_color = vec3(0.70, 0.78, 0.87);
void sky() {
	vec3 d = EYEDIR;
	float u = atan(d.x, -d.z) / TAU + 0.5 + turn;
	float v = clamp(acos(clamp(d.y, -1.0, 1.0)) / PI, 0.0, 0.525) * 2048.0 / 1100.0;
	vec3 c = textureLod(sky, vec2(u, v), 0.0).rgb; c = c * c * 6.0;
	COLOR = mix(c, haze * 0.95, smoothstep(0.10, -0.02, d.y) * 0.75);
	if (d.y < -0.02) COLOR = vec3(0.16, 0.19, 0.11);
}
