shader_type spatial;
render_mode cull_disabled;
// The people who work in the pits. INSTANCE_CUSTOM: how far into their work (0 waits, 1 at the wheel), how hard the gun shakes, 0, chance. COLOR: their overalls.
uniform sampler2D crowd : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying float foot; varying flat vec3 cloth;
void vertex() {
	float r = INSTANCE_CUSTOM.w; float t = TIME * mix(0.8, 1.3, r) + r * 40.0; vec3 p = VERTEX + CUSTOM0.xyz * INSTANCE_CUSTOM.x; cloth = COLOR.rgb;
	float up = smoothstep(0.55, 1.45, p.y); p.x += (sin(t * 0.7) * 0.014 + sin(t * 1.9) * 0.004) * up; p.z += sin(t * 0.53 + 2.0) * 0.010 * up; p.y += sin(t * 1.6) * 0.004 * up;
	p += vec3(sin(TIME * 171.0), sin(TIME * 143.0 + 1.0), 0.0) * 0.0035 * INSTANCE_CUSTOM.y * smoothstep(0.25, 0.7, -p.z);
	float look = sin(t * 0.41) * 0.28 * (1.0 - INSTANCE_CUSTOM.x) * smoothstep(1.15, 1.35, p.y); float c = cos(look), s = sin(look); mat3 m = mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c));
	foot = smoothstep(0.11, 0.07, p.y); VERTEX = m * p; NORMAL = m * NORMAL;
}
void fragment() {
	vec4 t = texture(crowd, UV); ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.4; vec3 c = t.rgb;
	if (UV.y < 0.75 && t.a < 0.86) c = c / 0.26 * mix(cloth, vec3(dot(cloth, vec3(0.3, 0.5, 0.2))), 0.30) * 0.42;
	ALBEDO = c * 0.80 * mix(1.0, 0.7, foot); ROUGHNESS = 0.85; SPECULAR = 0.25;
	float skin = smoothstep(0.05, 0.16, t.r - t.b) * smoothstep(0.10, 0.35, t.r) * step(0.86, t.a); ALBEDO *= mix(vec3(1.0), vec3(1.0, 0.86, 0.76), skin * 0.8); ROUGHNESS = mix(ROUGHNESS, 0.52, skin); BACKLIGHT = vec3(0.10, 0.03, 0.015) * skin;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
