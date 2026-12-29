shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D land : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass2 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_n : filter_linear_mipmap, repeat_enable;
uniform sampler2D asphalt : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform bool far_away = false;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = w.xz;
	vec3 big = texture(noise, p * 0.006).rgb; vec3 mid = texture(noise, p * 0.047).rgb;
	vec3 m = far_away ? vec3(0.0, 0.55, 0.78) : texture(land, vec2((p.x + 215.0) / 290.0, (-p.y + 80.0) / 285.0)).rgb;
	if (far_away) m.g = smoothstep(0.40, 0.75, big.r) * 0.42;
	float d = length(w - CAMERA_POSITION_WORLD);
	// Mown in stripes, dry where the scan says the grass is thin, and never the same twice
	vec3 g = texture(grass, p * 0.43).rgb; g = mix(g, texture(grass, p.yx * 0.071).rgb, smoothstep(8.0, 60.0, d) * 0.65);
	vec3 dry = texture(grass2, p * 0.31).rgb;
	float worn = clamp((0.80 - m.b) * 2.0 + (mid.g - 0.5) * 0.9 + (big.g - 0.5) * 0.7, 0.0, 1.0);
	g = mix(g * (0.82 + 0.40 * big.b), dry, worn * 0.72);
	g *= 0.94 + 0.12 * step(0.5, fract((p.x * 0.85 + p.y * 0.52) / 5.2));
	vec3 l = texture(leaves, p * 0.37).rgb * (0.6 + 0.6 * mid.r);
	vec3 c = mix(g, l, smoothstep(0.35, 0.65, m.g + (mid.g - 0.5) * 0.5));
	float r = 0.95;
	vec3 n = texture(grass_n, p * 0.43).rgb;
	float paved = smoothstep(0.35, 0.65, m.r + (mid.b - 0.5) * 0.25);
	if (paved > 0.001) {
		vec3 a = texture(asphalt, p * 0.36).rgb;
		vec3 t = vec3(0.150, 0.150, 0.155) * (0.55 + 0.9 * a.b) * (0.80 + 0.45 * mid.r) * (0.7 + m.b * 0.95);
		c = mix(c, t, paved); r = mix(r, 0.80, paved); n = mix(n, vec3(a.rg, 1.0), paved);
	}
	float lum = dot(c, vec3(0.3, 0.6, 0.1)); c = mix(vec3(lum) * vec3(1.05, 1.0, 0.72), c, mix(0.62, 1.0, paved)) * mix(vec3(0.70, 0.70, 0.74), vec3(1.0), paved);
	ALBEDO = c; ROUGHNESS = r; SPECULAR = mix(0.12, 0.4, paved);
	NORMAL_MAP = n; NORMAL_MAP_DEPTH = mix(1.0, 0.25, smoothstep(6.0, 45.0, d));
}
