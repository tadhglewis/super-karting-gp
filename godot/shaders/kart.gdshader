shader_type spatial;
// Everything on the kart and, until it has its own, the driver. COLOR: colour and what it is made of. CUSTOM0: roughness, metal, shade. CUSTOM1: place on the kart before it moves.
// The bodywork reads the sticker sheet of tools/stickers.py: masks that take the colours of the livery.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kit : filter_linear_mipmap_anisotropic, repeat_disable;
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
varying vec4 mat; varying vec3 q; varying flat int kind; varying vec3 tint; varying vec3 qn;
void vertex() { mat = CUSTOM0; q = CUSTOM1.xyz; kind = int(COLOR.a * 16.0 + 0.5); tint = COLOR.rgb; qn = NORMAL; }
// A texture laid on from the three sides, so that nothing needs its own unwrapping
vec3 around(sampler2D t, vec3 p, vec3 n) { vec3 w = pow(abs(n) + 0.001, vec3(6.0)); w /= w.x + w.y + w.z; return texture(t, p.zy).rgb * w.x + texture(t, p.xz).rgb * w.y + texture(t, p.xy).rgb * w.z; }
// Yellow plate with a number: at c on the sheet (pixels), w wide, h high
float plate(vec2 px, vec2 c, vec2 size, inout vec3 col) {
	vec2 a = (px - c) / size + 0.5; vec2 e = fwidth(a) + 0.0005; vec2 i = smoothstep(vec2(0.0) - e, e, a) * smoothstep(vec2(0.0) - e, e, 1.0 - a); float on = i.x * i.y; if (on <= 0.001) return 0.0;
	vec2 g = clamp((a - 0.5) * vec2(1.0, 1.06) + 0.5, 0.01, 0.99); float t = textureGrad(numbers, (vec2(float(number % 10), float(number / 10)) + g) * 0.1, dFdx(a) * 0.1, dFdy(a) * 0.1).r;
	float rim = max(abs(a.x - 0.5) * size.x - size.x * 0.5, abs(a.y - 0.5) * size.y - size.y * 0.5); vec3 p = mix(vec3(0.012), vec3(0.88, 0.66, 0.02), t); p = mix(p, vec3(0.012), smoothstep(-9.0, -6.0, rim)); col = mix(col, p, on); return on;
}
void fragment() {
	vec3 c = tint; float rough = mat.x; float metal = mat.y; float ao = mat.z; float spec = 0.5; float dusty = dirt; vec2 dent = vec2(0.0); vec3 nq = normalize(qn);
	vec3 n = texture(noise, q.xz * 1.9 + q.y * 1.3).rgb; vec3 fine = texture(noise, q.zy * 6.0 + q.x * 3.0).rgb; float low = smoothstep(0.42, 0.05, q.y); float coat = 0.0; float clean = 0.0;
	if (kind == 1) {
		vec3 d = around(detail, q * 2.3, nq); vec3 d2 = around(detail, q.zxy * 5.7, nq.zxy); vec2 px = vec2(UV.x, UV.y) * 2048.0; vec3 k = texture(kit, UV).rgb; float ink = min(k.r, min(k.g, k.b)); k -= ink;
		c = one * max(1.0 - k.r - k.g - k.b - ink, 0.0) + two * k.r + three * k.g + vec3(0.93) * k.b + vec3(0.012) * ink;
		float yellow = 0.0;
		if (px.y > 1118.0 && px.x < 570.0) yellow = plate(px, vec2(280.0, 1310.0), vec2(330.0, 270.0), c);
		else if (px.y > 654.0 && px.y < 1112.0) yellow = plate(px, vec2(px.x < 1024.0 ? 858.0 : 1190.0, 872.0), vec2(290.0, 270.0), c);
		if (px.y > 1118.0 && px.x < 570.0 && dot(nq, vec3(0.0, 0.7, -0.7)) < -0.05) c = vec3(0.10);     // The driver sees the bare back of the panel
		// Plastic that has raced: fine scratches show the white under the ink, the edges and the belly are scraped and grey
		float near = smoothstep(9.0, 2.0, -VERTEX.z); float rub = 0.10 + scuff; float edge = smoothstep(0.10, 0.045, q.y) * step(0.2, abs(q.z)); float patchy = texture(noise, q.xz * 1.1 + q.y * 0.7).b; float s = smoothstep(0.62 - 0.35 * rub, 1.0 - 0.3 * rub, d.r + 0.25 * edge) * smoothstep(0.50 - 0.4 * rub, 0.75, patchy) * near;
		c = mix(c, mix(c, vec3(0.62, 0.61, 0.58), 0.55), s * 0.65); float scrape = smoothstep(0.66, 0.84, edge * 0.50 + mix(d2.g, patchy, 0.6) * 0.5 + scuff * 0.35 * d.g); c = mix(c, vec3(0.10, 0.098, 0.093), scrape * 0.8);
		rough = 0.17 + 0.10 * patchy + 0.35 * s + 0.5 * scrape; { vec2 g = q.xz * 0.45 + q.y * 0.6; float g0 = textureLod(detail, g, 2.5).b; dent = vec2(textureLod(detail, g + vec2(0.012, 0.0), 2.5).b - g0, textureLod(detail, g + vec2(0.0, 0.012), 2.5).b - g0) * (0.35 + 2.2 * scuff); } coat = 1.0 - scrape; clean = yellow;
	}
	else if (kind == 2) { vec3 d = around(detail, q * 4.0, nq); c = mix(vec3(0.030, 0.030, 0.032), vec3(0.085, 0.083, 0.080), smoothstep(0.35, 0.9, d.r * 0.8 + d.g * 0.35)); rough = 0.46 + 0.3 * d.g; dusty += 0.15; }
	else if (kind == 3) {
		float arm = smoothstep(0.155, 0.16, abs(q.x)); float leg = step(q.z, 0.09) * step(q.y, 0.47); c = mix(one, three, leg);
		if (leg < 0.5) { if (abs(abs(q.x) - 0.105) < 0.018) c = two; if (arm > 0.5 && fract(q.z * 4.0) < 0.22) c = two; if (q.y > 0.56 && arm < 0.5 && abs(q.x) < 0.105) c = three; } else if (abs(q.y - 0.30 - abs(q.x) * 0.2) < 0.012) c = two;
		vec3 w = texture(cloth, q.xy * 9.0 + q.z * 6.0).rgb; c *= 0.72 + 0.55 * w.b; rough = 0.92; spec = 0.2;
	}
	else if (kind == 4) { c = mix(three, one, step(0.6, fract(q.z * 14.0))); vec3 w = texture(cloth, q.xz * 14.0 + q.y * 9.0).rgb; c *= 0.7 + 0.6 * w.b; rough = 0.85; spec = 0.25; }
	else if (kind == 5) { vec4 t = texture(numbers, (vec2(float(number % 10), float(number / 10)) + clamp(UV, 0.01, 0.99)) * 0.1); c = mix(vec3(0.012), vec3(0.88, 0.66, 0.02), t.r); rough = 0.3; }
	else if (kind == 6) { float shine = texture(noise, vec2(q.x * 3.0, atan(q.y, q.z) * 0.9)).g; c = mix(vec3(0.022), vec3(0.055, 0.053, 0.050), shine * 0.6 + worn * 0.5); rough = mix(0.62, 0.85, shine); spec = 0.35; dusty *= 0.6; }
	else if (kind == 7) { vec3 hh = q - vec3(0.0, 0.7862, 0.3783); float a = hh.y * 7.0 + hh.z * 3.0; c = mix(two, one, step(0.35, fract(a * 0.9 + abs(hh.x) * 2.0))); if (abs(hh.x) < 0.022) c = three; rough = 0.08; }
	else if (kind == 8) { c = vec3(0.012, 0.014, 0.02); rough = 0.03; spec = 1.0; metal = 0.35; }
	else if (kind == 9) { vec3 d = around(detail, q * 5.0, nq); c = vec3(0.22, 0.225, 0.235) * (0.8 + 0.5 * d.g); rough = 0.28 + 0.3 * d.g; }
	else if (kind == 10) { float l = step(0.5, fract((q.z + q.y * 0.6) * 62.0)); c = mix(vec3(0.05, 0.045, 0.04), vec3(0.30, 0.27, 0.22), l); rough = 0.4; }
	else if (kind == 11) { vec3 d = around(detail, q * 5.0, nq); float hot = smoothstep(0.30, -0.02, q.z); c = mix(vec3(0.30, 0.285, 0.27), mix(vec3(0.34, 0.20, 0.09), vec3(0.16, 0.15, 0.24), smoothstep(0.35, 0.7, d.g)), hot * 0.7); c = mix(c, vec3(0.15, 0.075, 0.035), smoothstep(0.55, 0.8, d.g + 0.2 * d.r) * 0.75); rough = 0.30 + 0.4 * d.g; metal = 0.85; }
	else if (kind == 12) { vec3 d = around(detail, q * 7.0, nq); c = vec3(0.50, 0.50, 0.505) * (0.65 + 0.6 * d.g); rough = 0.52 + 0.2 * d.g; metal = 0.45; dusty += 0.1; }
	else if (kind == 13) { vec3 d = around(detail, q * 4.0, nq); c = vec3(0.62, 0.63, 0.65) * (0.75 + 0.3 * d.g); c = mix(c, c * 1.35, smoothstep(0.4, 0.9, d.r)); rough = 0.26 + 0.3 * d.g; }
	else if (kind == 14) { vec3 d = around(detail, q * 5.0, nq); c = mix(two, vec3(0.42, 0.43, 0.45), 0.75); c = mix(c, vec3(0.6), smoothstep(0.62, 0.95, d.r) * 0.6); metal = 0.35; rough = 0.2 + 0.25 * d.g; coat = 0.6; }
	else if (kind == 15) { c = mix(vec3(0.62, 0.60, 0.50), vec3(0.50, 0.38, 0.16), smoothstep(0.17, 0.14, q.y) * 0.55); rough = 0.36; dusty += 0.08; }
	// Oily grit low down and in the corners, dust on what faces up
	float grit = clamp((smoothstep(0.40, 0.85, n.r * 0.7 + 0.35 * fine.g) + (1.0 - ao) * 0.6) * dusty * (0.25 + 1.0 * low) + dusty * 0.35 * max(nq.y, 0.0) * smoothstep(0.35, 0.75, fine.r), 0.0, 0.75);
	if (kind == 1 || kind == 5) grit = clamp((smoothstep(0.30, 0.75, texture(noise, q.xz * 0.9 + q.y * 0.6).r) * 0.35 * low + (1.0 - ao) * 0.35 + low * low * 0.22) * (0.3 + dusty * 1.5) * (1.0 - 0.8 * clean), 0.0, 0.6);
	c = mix(c, vec3(0.115, 0.10, 0.082), grit); rough = min(rough + grit * 0.55, 1.0);
	if (kind == 1) NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(dent.x, 0.0, dent.y, 0.0)).xyz);
	ALBEDO = c * mix(1.0, ao, 0.45); ROUGHNESS = rough; METALLIC = metal; SPECULAR = spec * mix(0.25, 1.0, ao); AO = ao; AO_LIGHT_AFFECT = 0.15;
	// The road and grass throw light back up into the shaded places; the sheen mirrors sky, trees and road more sharply than the small sky map can
	vec3 nw = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; float up = nw.y * 0.5 + 0.5; EMISSION = ALBEDO * (kind == 1 || kind == 5 ? 2.5 : 1.7) * mix(vec3(0.135, 0.128, 0.115), vec3(0.03, 0.033, 0.038), up) * mix(0.45, 1.0, ao);
	float gloss = max(coat, smoothstep(0.35, 0.12, rough) * 0.7) * (1.0 - grit);
	if (gloss > 0.02) {
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; float a = atan(r.x, r.z); float trees = 0.055 + 0.05 * texture(noise, vec2(a * 0.6, 0.3)).r + 0.02 * texture(noise, vec2(a * 3.0, 0.7)).g; float cloud = texture(noise, r.xz / (abs(r.y) + 0.35) * 0.16).r;
		vec3 seen = mix(mix(vec3(0.17, 0.165, 0.155), vec3(0.09, 0.10, 0.06), smoothstep(-0.25, -0.03, r.y)), mix(vec3(0.035, 0.045, 0.03), mix(vec3(0.62, 0.68, 0.76), vec3(1.0), smoothstep(0.3, 0.7, cloud)), smoothstep(trees, trees + 0.03, r.y)), smoothstep(-0.012, 0.012, r.y));
		float f = 0.045 + 0.75 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.5); EMISSION += seen * f * gloss * mix(0.4, 1.0, ao) * 0.75;
	}
	if (coat > 0.05) { CLEARCOAT = coat * 0.5 * (1.0 - grit); CLEARCOAT_ROUGHNESS = 0.06; }
}
