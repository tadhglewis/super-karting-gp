shader_type spatial;
render_mode cull_disabled;
// Cast iron. UV: metres along, and 0 to 1 up. From 1 to 2 it is the plain fence of a park, from 2 to 3 the frieze under a gallery
float ringy(vec2 p, float r, float w, float f) { float d = abs(length(p) - r); return smoothstep(w + f, w - f, d); }
void fragment() {
	float kind = floor(UV.y * 0.9999); vec2 p = vec2(UV.x, UV.y - kind); vec2 f = fwidth(vec2(UV.x, UV.y)) + 1e-4; float a = 0.0; float thin;
	if (kind == 1.0) { float x = fract(p.x / 0.15) - 0.5; float g = f.x / 0.15; a = smoothstep(0.075 + g, 0.075 - g * 0.3, abs(x)) * step(p.y, 0.97 - 0.14 * abs(x)); a = max(a, step(abs(p.y - 0.12), 0.014)); a = max(a, step(abs(p.y - 0.84), 0.014)); thin = 0.20; a = mix(a, thin, smoothstep(0.35, 0.9, g)); }
	else {
		float cell = kind == 0.0 ? 0.44 : 0.50; float high = kind == 0.0 ? 1.02 : 0.52; vec2 q = vec2((fract(p.x / cell) - 0.5) * cell, (p.y - 0.5) * high); float g = max(f.x, f.y * high); float w = 0.011; vec2 m = vec2(abs(q.x), q.y);
		a = max(ringy(m - vec2(0.11, 0.10), 0.095, w, g), ringy(m - vec2(0.11, -0.10), 0.095, w, g)); a = max(a, ringy(q, 0.065, w, g)); a = max(a, ringy(m - vec2(0.11, 0.10), 0.040, w, g)); a = max(a, ringy(m - vec2(0.11, -0.10), 0.040, w, g));
		if (kind == 0.0) { a = max(a, ringy(m - vec2(0.0, 0.30), 0.10, w, g)); a = max(a, ringy(m - vec2(0.0, -0.30), 0.10, w, g)); a = max(a, ringy(m - vec2(0.21, 0.31), 0.10, w, g)); a = max(a, ringy(m - vec2(0.21, -0.31), 0.10, w, g)); }
		a = max(a, smoothstep(cell * 0.5 - 0.016 - g, cell * 0.5 - 0.010, m.x)); thin = 0.42; a = mix(a, thin, smoothstep(0.02, 0.06, g)); float e = 0.5 - abs(p.y - 0.5); a = max(a, smoothstep(0.05 + f.y, 0.05 - f.y, e));
	}
	ALBEDO = vec3(0.022, 0.030, 0.028); ROUGHNESS = 0.55; METALLIC = 0.2; SPECULAR = 0.5; ALPHA = a; ALPHA_SCISSOR_THRESHOLD = 0.36;
}
