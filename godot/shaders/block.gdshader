shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec4 c; varying vec3 p;
void vertex() { c = INSTANCE_CUSTOM; p = VERTEX; }
void fragment() {
	vec3 n = texture(noise, vec2(p.x * 0.5 + c.w * 7.0, p.y * 0.9 + p.z)).rgb; vec3 a = mix(vec3(0.52, 0.505, 0.46), vec3(0.40, 0.022, 0.016), c.y);
	if (c.x > 0.5) a = c.x < 1.5 ? vec3(0.018, 0.055, 0.36) : c.x < 2.5 ? vec3(0.66, 0.49, 0.10) : c.x < 3.5 ? vec3(0.60, 0.60, 0.57) : c.x < 4.5 ? vec3(0.055, 0.36, 0.05) : vec3(0.26, 0.030, 0.045);      // Plastic ones: blue, yellow, white, green, dark red
	float scuff = smoothstep(0.55, 0.8, texture(noise, vec2(p.x * 0.35 + c.w * 3.0, p.y * 3.0)).b) * smoothstep(0.5, 0.2, p.y);
	a *= 0.62 + 0.55 * n.r; a = mix(a, vec3(0.12, 0.11, 0.08), smoothstep(0.50, 0.80, texture(noise, vec2(p.x * 0.7 + c.w * 9.0, p.y * 0.25 + p.z)).g) * 0.55); a = mix(a, vec3(0.05), scuff * 0.7); a = mix(a, vec3(0.20, 0.16, 0.11), 0.5 * smoothstep(0.12, 0.0, p.y) * n.g); a *= 0.45 + 0.55 * smoothstep(0.0, 0.03, 0.49 - abs(p.x));
	ALBEDO = a * c.z; ROUGHNESS = 0.48 + 0.3 * n.g;
}
