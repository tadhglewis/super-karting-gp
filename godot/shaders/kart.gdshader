shader_type spatial;
// Everything on the kart and its driver. COLOR: colour and what it is made of. CUSTOM0: roughness, metal, shade. CUSTOM1: place on the kart before it moves.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D cloth : filter_linear_mipmap, repeat_enable;
uniform sampler2D numbers : filter_linear_mipmap;
uniform vec3 one : source_color = vec3(0.80, 0.05, 0.03);
uniform vec3 two : source_color = vec3(0.92, 0.92, 0.90);
uniform vec3 three : source_color = vec3(0.03, 0.03, 0.035);
uniform int style = 0;
uniform int number = 7;
uniform float dirt = 0.15;
uniform float scuff = 0.0;
uniform float worn = 0.0;
varying vec4 mat; varying vec3 q; varying flat int kind; varying vec3 tint;
void vertex() { mat = CUSTOM0; q = CUSTOM1.xyz; kind = int(COLOR.a * 16.0 + 0.5); tint = COLOR.rgb; }
vec3 livery(vec3 p) {
	float x = abs(p.x); float s = p.z * 1.0 + x * 0.55 + p.y * 0.35;
	if (style == 0) return mix(mix(one, two, step(0.50, fract(s * 2.6 + 0.2)) * step(fract(s * 2.6 + 0.2), 0.66)), three, step(0.70, fract(s * 2.6 + 0.2)));
	if (style == 1) return mix(one, two, smoothstep(-0.005, 0.005, p.y * 1.6 - 0.22 + p.z * 0.35 + 0.02 * sin(x * 30.0)));
	if (style == 2) return mix(one, mix(two, three, step(0.085, x)), step(x, 0.125) );
	if (style == 3) return mix(one, two, step(0.5, fract((p.z + p.x) * 5.0)) * step(0.5, fract((p.z - p.x) * 5.0 + 0.5)));
	return mix(one, two, step(0.0, p.x * 0.9 + p.z * 0.25 + 0.1));
}
void fragment() {
	vec3 c = tint; float rough = mat.x; float metal = mat.y; float ao = mat.z; vec3 n = texture(noise, q.xz * 1.9 + q.y * 1.3).rgb; vec3 fine = texture(noise, q.zy * 6.0 + q.x * 3.0).rgb;
	float spec = 0.5; vec3 bump = vec3(0.5, 0.5, 1.0); float dusty = dirt;
	if (kind == 1) { c = livery(q); rough = 0.20 + 0.25 * n.g * dirt * 3.0; float s = smoothstep(0.80 - 0.45 * scuff, 0.90 - 0.35 * scuff, fine.r * 0.6 + n.b * 0.5) * (scuff + 0.12); c = mix(c, vec3(0.06), s * 0.85); rough = mix(rough, 0.75, s); }
	else if (kind == 3) {
		float arm = smoothstep(0.155, 0.16, abs(q.x)); float leg = step(q.z, 0.09) * step(q.y, 0.47); c = mix(one, three, max(arm * 0.0, leg)); 
		if (leg < 0.5) { if (abs(abs(q.x) - 0.105) < 0.018) c = two; if (arm > 0.5 && fract(q.z * 4.0) < 0.22) c = two; if (q.y > 0.56 && arm < 0.5 && abs(q.x) < 0.105) c = three; } else if (abs(q.y - 0.30 - abs(q.x) * 0.2) < 0.012) c = two;
		vec3 w = texture(cloth, q.xy * 9.0 + q.z * 6.0).rgb; c *= 0.72 + 0.55 * w.b; bump = vec3(w.rg, 1.0); rough = 0.92; spec = 0.2;
	}
	else if (kind == 4) { c = mix(three, one, step(0.6, fract(q.z * 14.0))); vec3 w = texture(cloth, q.xz * 14.0 + q.y * 9.0).rgb; c *= 0.7 + 0.6 * w.b; rough = 0.85; spec = 0.25; }
	else if (kind == 5) { vec4 t = texture(numbers, (vec2(float(number % 10), float(number / 10)) + clamp(UV, 0.01, 0.99)) * 0.1); c = mix(vec3(0.78, 0.62, 0.03), vec3(0.015), 1.0 - t.r) ; rough = 0.35; }
	else if (kind == 6) { float shine = texture(noise, vec2(q.x * 3.0, atan(q.y, q.z) * 0.9)).g; c = mix(vec3(0.022), vec3(0.055, 0.053, 0.050), shine * 0.6 + worn * 0.5); rough = mix(0.62, 0.85, shine); spec = 0.35; dusty *= 0.6; }
	else if (kind == 7) { vec3 h = q - vec3(0.0, 0.7862, 0.3783); float a = h.y * 7.0 + h.z * 3.0; c = mix(two, one, step(0.35, fract(a * 0.9 + abs(h.x) * 2.0))); if (abs(h.x) < 0.022) c = three; rough = 0.08; }
	else if (kind == 8) { c = vec3(0.012, 0.014, 0.02); rough = 0.03; spec = 1.0; metal = 0.35; }
	c = mix(c, vec3(0.17, 0.14, 0.10), clamp(smoothstep(0.35, 0.8, n.r + 0.25 * fine.g) * dusty * (0.4 + 0.8 * smoothstep(0.4, 0.05, q.y)), 0.0, 0.8)); rough = min(rough + dusty * 0.25 * n.r, 1.0);
	ALBEDO = c * mix(1.0, ao, 0.55); ROUGHNESS = rough; METALLIC = metal; SPECULAR = spec * mix(0.3, 1.0, ao); AO = ao; AO_LIGHT_AFFECT = 0.35;
}
