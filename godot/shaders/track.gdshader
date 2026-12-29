shader_type spatial;
render_mode diffuse_burley;
// UV: metres to the left of the middle, metres along. UV2: metres from the racing line, how hard the tyres work here. COLOR.r, .g: metres to the left and right edge over 8.
uniform sampler2D asphalt : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D land : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float length_m = 1203.5;
uniform float rubber = 0.75;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float band(float x, float at, float wide) { float f = fwidth(x) + 0.004; return smoothstep(wide * 0.5 + f, wide * 0.5 - f * 0.2, abs(x - at)) * clamp(wide / f, 0.0, 1.0); }
void fragment() {
	vec2 p = w.xz; vec3 a = texture(asphalt, p * 0.42).rgb; vec3 mid = texture(noise, p * 0.031).rgb; vec3 fine = texture(noise, p * 0.21).rgb;
	float scan = texture(land, vec2((p.x + 215.0) / 290.0, (-p.y + 80.0) / 285.0)).b;
	float d = length(w - CAMERA_POSITION_WORLD);
	float grain = mix(a.b, 0.5, smoothstep(10.0, 50.0, d) * 0.6);
	vec3 c = vec3(0.158, 0.156, 0.155) * (0.50 + grain) * (0.82 + 0.36 * mid.r) * (0.80 + 0.8 * clamp(scan - 0.2, 0.0, 0.5));
	// Rubber goes down along the racing line, most where karts brake and turn. Beside it lie the marbles
	float x = UV2.x; float streak = texture(noise, vec2(x * 0.55, UV.y * 0.006)).b * 0.65 + texture(noise, vec2(x * 1.9, UV.y * 0.011)).b * 0.35;
	float laid = exp(-x * x / 1.5) * (0.45 + 0.75 * UV2.y) * (0.55 + 0.9 * streak) * rubber;
	c = mix(c, vec3(0.040, 0.040, 0.043), clamp(laid, 0.0, 0.86));
	float marbles = smoothstep(1.6, 2.6, abs(x)) * step(0.80, fine.b) * UV2.y; c *= 1.0 - 0.35 * marbles;
	// Joins between two lanes of asphalt
	c *= 1.0 - 0.35 * band(UV.x + (mid.g - 0.5) * 0.02, 0.12, 0.022);
	// White lines, worn where tyres run over them
	float s = UV.y; float edge = max(band(COLOR.r * 8.0, 0.13, 0.11), band(COLOR.g * 8.0, 0.13, 0.11)); vec3 paint = vec3(0.72); float white = edge;
	if (s > length_m - 78.0) {
		float back = length_m - s; float q = UV.x - (COLOR.b - 0.5) * 8.0; float lanes = band(q, 0.30, 0.09) + band(q, 2.30, 0.09) + band(q, -0.30, 0.09) + band(q, -2.30, 0.09);
		white = max(white, lanes * step(back, 76.0));
		// Grid boxes, eight rows of two
		float row = fract((back - 2.0) / 7.0 + (q > 0.0 ? 0.0 : 0.5)) * 7.0; float in_lane = step(0.55, abs(q)) * step(abs(q), 2.05);
		if (back > 1.5 && back < 60.0) white = max(white, in_lane * band(row, 0.6, 0.10) + band(abs(q), 0.62, 0.08) * step(0.6, row) * step(row, 1.7) + band(abs(q), 1.98, 0.08) * step(0.6, row) * step(row, 1.7));
		float yellow = band(back, 25.0, 0.16) * step(abs(UV.x), 4.0); if (yellow > white) { white = yellow; paint = vec3(0.75, 0.52, 0.05); }
	}
	if (s < 1.0 || s > length_m - 1.0) { float q = s < 1.0 ? s : s - length_m; white = max(white, band(q, 0.0, 0.34)); }
	white *= clamp(1.05 - laid * 0.55 - smoothstep(0.62, 0.85, fine.b) * 0.7, 0.0, 1.0) * (0.75 + 0.5 * grain);
	c = mix(c, paint, clamp(white, 0.0, 1.0));
	ALBEDO = c; ROUGHNESS = mix(0.86, 0.60, clamp(laid, 0.0, 1.0)); SPECULAR = 0.42;
	NORMAL_MAP = vec3(a.rg, 1.0); NORMAL_MAP_DEPTH = mix(0.9, 0.12, smoothstep(4.0, 32.0, d)) * (1.0 - 0.5 * clamp(laid, 0.0, 1.0));
}
