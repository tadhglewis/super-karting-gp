shader_type spatial;
uniform sampler2D asphalt : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
void fragment() {   // UV: 0 to 1 across from the track, metres along
	float b = fract(UV.y * 0.5); float f = fwidth(UV.y * 0.5); float r = smoothstep(0.0, f, b) * smoothstep(0.5 + f, 0.5, b);
	vec3 a = texture(asphalt, vec2(UV.x * 0.4, UV.y * 0.4)).rgb; vec3 n = texture(noise, vec2(UV.x * 0.13, UV.y * 0.07)).rgb; float streak = texture(noise, vec2(UV.x * 0.9, UV.y * 0.01)).b;
	vec3 c = mix(vec3(0.62, 0.61, 0.58), vec3(0.46, 0.022, 0.018), r);
	c *= 0.62 + 0.5 * n.r + 0.25 * a.b; c = mix(c, vec3(0.05), smoothstep(0.42, 0.85, streak) * 0.75 * smoothstep(0.9, 0.2, UV.x));
	ALBEDO = c; ROUGHNESS = 0.62; NORMAL_MAP = vec3(a.r, a.g + 0.16 * sin(UV.y * 14.0) , 1.0); NORMAL_MAP_DEPTH = 0.7;
}
