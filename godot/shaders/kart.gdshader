shader_type spatial;
// Everything on the kart and, until it has its own, the driver. COLOR: colour and what it is made of. CUSTOM0: roughness, metal, shade, which loose part it belongs to. CUSTOM1: place on the kart before it moves.
// The bodywork reads the sticker sheet of tools/stickers.py: masks that take the colours of the livery.
uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kit : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D cloth : filter_linear_mipmap, repeat_enable;
uniform sampler2D numbers : filter_linear_mipmap;
uniform vec3 one : source_color = vec3(0.80, 0.05, 0.03);
uniform vec3 two : source_color = vec3(0.92, 0.92, 0.90);
uniform vec3 three : source_color = vec3(0.03, 0.03, 0.035);
uniform int style = 0;
uniform int number = 7;
uniform vec3 paper = vec3(0.88, 0.66, 0.02);      // The number plates, and the digits on them
uniform vec3 ink_colour = vec3(0.012);
uniform float flake = 0.0;      // Metal in the paint, for the colours you win
uniform float dirt = 0.15;
uniform float scuff = 0.0;
uniform float worn = 0.0;
uniform float twist = 0.0;     // of the front of the frame against the back, radians
uniform float run = 0.0;       // how far the chain is on its way to the next pair of links
uniform vec4 dents[6];          // Where it was struck: across, along, how deep, which way it buckled
uniform vec4 loose_turn[5];     // Bodywork that has come loose, in the order of LOOSE in tools/bake_kart.gd: how it is turned, a quaternion. All zero is not at all
uniform vec4 loose_move[5];     // and how far it is moved. w is 1 when it has come off
varying float harm; varying vec4 mat; varying vec3 q; varying flat int kind; varying vec3 tint; varying vec3 qn;
void vertex() { mat = CUSTOM0; q = CUSTOM1.xyz; kind = int(COLOR.a * 16.0 + 0.5); tint = COLOR.rgb; qn = NORMAL; vec3 whole = VERTEX;
	harm = 0.0; float rim = max(smoothstep(0.40, 0.52, abs(q.x)), smoothstep(0.60, 0.72, abs(q.z)));
	if (rim > 0.0 && kind != 10 && kind != 11 && kind != 3 && kind != 4) for (int i = 0; i < 6; i++) if (dents[i].z > 0.0) {
		vec2 d = q.xz - dents[i].xy; vec2 inward = -normalize(dents[i].xy); vec2 along = vec2(-inward.y, inward.x); float l = dot(d, along); float a = dents[i].w; float deep = min(dents[i].z, 0.075);
		float far = length(vec2(l * 1.15, dot(d, inward) * 0.8)); float w = clamp((0.21 + 0.02 * sin(a) - far) / 0.17, 0.0, 1.0) * rim; if (w <= 0.0) continue;      // Hard plastic: pushed in flat where it was struck, with a crease around that, and the rest keeps its shape
		float fold = abs(fract(l * 6.3 + q.y * 2.6 + a) - 0.5) * 2.0 - 0.5;
		VERTEX.xz += inward * deep * w * (0.80 + 0.22 * fold); VERTEX.y -= deep * w * 0.16;
		NORMAL.xz += along * sign(l) * step(w, 0.98) * deep * 5.0; NORMAL.y += (fold > 0.0 ? 1.0 : -1.0) * deep * w * 1.4;
		harm = max(harm, w * clamp(deep * 14.0, 0.0, 1.0));
	}
	NORMAL = normalize(NORMAL);
	if (kind == 10) { VERTEX += q * run; q = VERTEX; }
	else if (distance(VERTEX, q) < 0.002) { float a = twist * clamp((0.447 - q.z) / 1.04, 0.0, 1.25); VERTEX.xy += vec2((q.y - 0.07) * a, -q.x * a); }      // The frame is the only spring a kart has
	int part = int(mat.w * 255.0 + 0.5) - 1;
	if (part >= 0 && part < 5) {
		vec4 t = loose_turn[part]; vec3 k = q + VERTEX - whole;
		VERTEX += 2.0 * cross(t.xyz, cross(t.xyz, k) + t.w * k) + loose_move[part].xyz; NORMAL += 2.0 * cross(t.xyz, cross(t.xyz, NORMAL) + t.w * NORMAL);
		if (loose_move[part].w > 0.5) VERTEX = vec3(0.0);
	}
}
// A texture laid on from the three sides, so that nothing needs its own unwrapping
vec3 around(sampler2D t, vec3 p, vec3 n) { vec3 w = pow(abs(n) + 0.001, vec3(6.0)); w /= w.x + w.y + w.z; return texture(t, p.zy).rgb * w.x + texture(t, p.xz).rgb * w.y + texture(t, p.xy).rgb * w.z; }
// Yellow plate with a number: at c on the sheet (pixels), w wide, h high
float plate(vec2 px, vec2 c, vec2 size, inout vec3 col) {
	vec2 a = (px - c) / size + 0.5; vec2 e = fwidth(a) + 0.0005; vec2 i = smoothstep(vec2(0.0) - e, e, a) * smoothstep(vec2(0.0) - e, e, 1.0 - a); float on = i.x * i.y; if (on <= 0.001) return 0.0;
	vec2 g = clamp((a - 0.5) * vec2(1.0, 1.06) + 0.5, 0.01, 0.99); float t = textureGrad(numbers, (vec2(float(number % 10), float(number / 10)) + g) * 0.1, dFdx(a) * 0.1, dFdy(a) * 0.1).r;
	float rim = max(abs(a.x - 0.5) * size.x - size.x * 0.5, abs(a.y - 0.5) * size.y - size.y * 0.5); vec3 p = mix(ink_colour, paper, t); p = mix(p, vec3(0.012), smoothstep(-9.0, -6.0, rim)); col = mix(col, p, on); return on;
}
void fragment() {
	vec3 c = tint; float rough = mat.x; float metal = mat.y; float ao = mat.z; float spec = 0.5; float dusty = dirt; vec2 dent = vec2(0.0); vec3 nq = normalize(qn);
	vec3 n = texture(noise, q.xz * 1.9 + q.y * 1.3).rgb; vec3 fine = texture(noise, q.zy * 6.0 + q.x * 3.0).rgb; float low = smoothstep(0.42, 0.05, q.y); float coat = 0.0; float clean = 0.0;
	if (kind == 1) { float rubbed = min(scuff + harm * 0.8, 1.0);
		vec3 d = around(detail, q * 2.3, nq); vec3 d2 = around(detail, q.zxy * 5.7, nq.zxy); vec2 px = vec2(UV.x, UV.y) * 2048.0; vec3 k = texture(kit, UV).rgb; float ink = min(k.r, min(k.g, k.b)); k -= ink;
		c = one * 0.86 * max(1.0 - k.r - k.g - k.b - ink, 0.0) + two * 0.86 * k.r + three * k.g + vec3(0.80) * k.b + vec3(0.012) * ink;
		float yellow = 0.0;
		if (px.y > 1118.0 && px.x < 570.0) yellow = plate(px, vec2(280.0, 1310.0), vec2(330.0, 270.0), c);
		else if (px.y > 654.0 && px.y < 1112.0) yellow = plate(px, vec2(px.x < 1024.0 ? 858.0 : 1190.0, 872.0), vec2(290.0, 270.0), c);
		// The tops of the side pods and what lies outside the stickers: slashes in the team colours that run on from the sides
		if (abs(q.x) > 0.43 && px.y > 645.0 && px.y < 1118.0) { float top = smoothstep(0.55, 0.80, nq.y); float a = q.z * 1.0 + (abs(q.x) - 0.60) * 0.9; float e = fwidth(a) + 0.0008; vec3 g = two; g = mix(g, one, smoothstep(-e, e, a + 0.02) * smoothstep(e, -e, a - 0.21)); g = mix(g, vec3(0.012), smoothstep(-e, e, a + 0.045) * smoothstep(e, -e, a + 0.022)); g = mix(g, three, smoothstep(-e, e, a - 0.225)); g = mix(g, vec3(0.93), smoothstep(-e, e, a + 0.14) * smoothstep(e, -e, a + 0.125)); c = mix(c, g, top * (1.0 - yellow)); }
		if (px.y > 1118.0 && px.x < 570.0) c = mix(vec3(0.034), c, smoothstep(0.02, 0.12, dot(nq, vec3(0.0, 0.42, -0.91))));     // The driver sees the bare back of the panel
		if (px.y < 652.0) c = mix(c, vec3(0.034), smoothstep(0.35, 0.65, nq.z));     // Behind the front spoiler: bare black plastic
		// Plastic that has raced: fine scratches show the white under the ink, the edges and the belly are scraped and grey
		float near = smoothstep(9.0, 2.0, -VERTEX.z); float rub = 0.10 + rubbed; float edge = smoothstep(0.10, 0.045, q.y) * step(0.2, abs(q.z)); float patchy = texture(noise, q.xz * 1.1 + q.y * 0.7).b; float s = smoothstep(0.62 - 0.35 * rub, 1.0 - 0.3 * rub, d.r + 0.25 * edge) * smoothstep(0.50 - 0.4 * rub, 0.75, patchy) * near;
		c = mix(c, mix(c, vec3(0.62, 0.61, 0.58), 0.55), s * 0.65); float scrape = smoothstep(0.66, 0.84, edge * 0.50 + mix(d2.g, patchy, 0.6) * 0.5 + rubbed * 0.35 * d.g); c = mix(c, vec3(0.10, 0.098, 0.093), scrape * 0.8);
		if (harm > 0.12) {      // Where it folded it went white, and it cracked
			float vein = abs(texture(noise, q.xy * 1.7 + q.z * 1.3).r - 0.5); float stress = smoothstep(0.10, 0.02, vein) * smoothstep(0.12, 0.6, harm); c = mix(c, vec3(0.66, 0.65, 0.62), stress * 0.45); float crack = smoothstep(0.012, 0.005, vein) * smoothstep(0.35, 0.6, harm); c = mix(c, vec3(0.008), crack); }
		rough = 0.17 + 0.10 * patchy + 0.35 * s + 0.5 * scrape; { vec2 g = q.xz * 0.45 + q.y * 0.6; float g0 = textureLod(detail, g, 2.5).b; dent = vec2(textureLod(detail, g + vec2(0.012, 0.0), 2.5).b - g0, textureLod(detail, g + vec2(0.0, 0.012), 2.5).b - g0) * (0.35 + 2.2 * rubbed); } coat = 1.0 - scrape; clean = yellow; metal = flake * 0.72 * (1.0 - yellow) * (1.0 - scrape) * (1.0 - ink); rough = mix(rough, rough + 0.10, flake * (1.0 - yellow));
	}
	else if (kind == 2) { vec3 d = around(detail, q * 4.0, nq); c = mix(vec3(0.030, 0.030, 0.032), vec3(0.085, 0.083, 0.080), smoothstep(0.35, 0.9, d.r * 0.8 + d.g * 0.35)); rough = 0.46 + 0.3 * d.g; dusty += 0.15; }
	else if (kind == 3 || kind == 4) {   // Suede: a nap that lies one way here and another there, dark where hands polish it, a seam on the inside
		vec2 u = vec2(UV.x * 9.0, UV.y); vec3 nap = texture(noise, vec2(UV.x * 26.0, UV.y * 2.2)).rgb; vec3 fur = texture(cloth, q.xz * 26.0 + q.y * 21.0).rgb; vec3 hair = around(noise, q * 41.0, nq);
		vec3 base = kind == 3 ? vec3(0.034, 0.034, 0.036) : mix(one, vec3(dot(one, vec3(0.33))), 0.15) * 0.46; c = base * (0.62 + 0.55 * nap.r + 0.75 * (hair.r - 0.35)); rough = 0.93; spec = 0.22; dusty *= 0.35;
		float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5); c += (base * 1.6 + 0.018) * edge; dent = (hair.rg - 0.5) * 0.55;
	}
	else if (kind == 5) { vec4 t = texture(numbers, (vec2(float(number % 10), float(number / 10)) + clamp(UV, 0.01, 0.99)) * 0.1); c = mix(ink_colour, paper, t.r); rough = 0.3; }
	else if (kind == 6) { float shine = texture(noise, vec2(q.x * 3.0, atan(q.y, q.z) * 0.9)).g; c = mix(vec3(0.022), vec3(0.055, 0.053, 0.050), shine * 0.6 + worn * 0.5); rough = mix(0.62, 0.85, shine); spec = 0.35; dusty *= 0.6; }
	else if (kind == 7) { vec3 d = around(detail, q * 5.0, nq); float brushed = texture(noise, vec2((q.x + q.y) * 1.1, (q.x - q.y - q.z) * 60.0)).r; c = vec3(0.33, 0.333, 0.34) * (0.62 + 0.62 * brushed); rough = 0.34 + 0.22 * brushed + 0.15 * d.g; metal = 0.75; dusty *= 0.5; }
	else if (kind == 8) { c = vec3(0.010, 0.012, 0.014); rough = 0.05; spec = 0.6; dusty *= 0.3; }
	else if (kind == 9) { vec3 d = around(detail, q * 5.0, nq); c = vec3(0.22, 0.225, 0.235) * (0.8 + 0.5 * d.g); rough = 0.28 + 0.3 * d.g; }
	else if (kind == 10) { vec3 g = texture(noise, q.zy * 9.0 + q.x * 40.0).rgb; c = mix(vec3(0.20, 0.185, 0.16), vec3(0.42, 0.40, 0.37), g.g); c = mix(c, vec3(0.030, 0.026, 0.022), smoothstep(0.45, 0.75, g.r)); rough = 0.28 + 0.3 * g.b; metal = 0.6; }
	else if (kind == 11) { vec3 d = around(detail, q * 5.0, nq); float hot = smoothstep(0.30, -0.02, q.z); c = mix(vec3(0.30, 0.285, 0.27), mix(vec3(0.34, 0.20, 0.09), vec3(0.16, 0.15, 0.24), smoothstep(0.35, 0.7, d.g)), hot * 0.7); c = mix(c, vec3(0.15, 0.075, 0.035), smoothstep(0.55, 0.8, d.g + 0.2 * d.r) * 0.75); rough = 0.30 + 0.4 * d.g; metal = 0.85; }
	else if (kind == 12) { vec3 d = around(detail, q * 7.0, nq); c = vec3(0.50, 0.50, 0.505) * (0.65 + 0.6 * d.g); rough = 0.52 + 0.2 * d.g; metal = 0.45; dusty += 0.1; }
	else if (kind == 13) { vec3 d = around(detail, q * 4.0, nq); c = vec3(0.62, 0.63, 0.65) * (0.75 + 0.3 * d.g); c = mix(c, c * 1.35, smoothstep(0.4, 0.9, d.r)); rough = 0.26 + 0.3 * d.g; }
	else if (kind == 14) { vec3 d = around(detail, q * 5.0, nq); c = mix(two, vec3(0.42, 0.43, 0.45), 0.94); c = mix(c, vec3(0.6), smoothstep(0.62, 0.95, d.r) * 0.6); metal = 0.35; rough = 0.2 + 0.25 * d.g; coat = 0.6; }
	else if (kind == 0 && mat.x > 0.77 && mat.x < 0.83 && tint.r > 0.45) {   // Thread. Thinner than a pixel it would sparkle, so it takes on the colour of the suede around it
		float px = -VERTEX.z * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y); float cover = clamp(0.00062 / px, 0.0, 1.0); c = mix(vec3(0.05), tint * 0.8, cover * cover); spec = 0.2; dusty *= 0.3;
	}
	else if (kind == 15) { c = mix(vec3(0.62, 0.60, 0.50), vec3(0.50, 0.38, 0.16), smoothstep(0.17, 0.14, q.y) * 0.55); rough = 0.36; dusty += 0.08; }
	// Oily grit low down and in the corners, dust on what faces up
	float grit = clamp((smoothstep(0.40, 0.85, n.r * 0.7 + 0.35 * fine.g) + (1.0 - ao) * 0.6) * dusty * (0.25 + 1.0 * low) + dusty * 0.35 * max(nq.y, 0.0) * smoothstep(0.35, 0.75, fine.r), 0.0, 0.75);
	if (kind == 1 || kind == 5) grit = clamp((smoothstep(0.30, 0.75, texture(noise, q.xz * 0.9 + q.y * 0.6).r) * 0.35 * low + (1.0 - ao) * 0.35 + low * low * 0.22) * (0.3 + dusty * 1.5) * (1.0 - 0.8 * clean), 0.0, 0.6);
	c = mix(c, vec3(0.115, 0.10, 0.082), grit); rough = min(rough + grit * 0.55, 1.0);
	if (kind == 1 || kind == 3 || kind == 4) NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(dent.x, 0.0, dent.y, 0.0)).xyz);
	ALBEDO = c * mix(1.0, ao, 0.45) * 0.78 / (1.0 + 0.30 * max(c.r, max(c.g, c.b))); ROUGHNESS = rough; METALLIC = metal; SPECULAR = spec * mix(0.25, 1.0, ao); AO = ao; AO_LIGHT_AFFECT = 0.15;
	if (coat > 0.05) { CLEARCOAT = coat * (1.0 - grit); CLEARCOAT_ROUGHNESS = 0.05 + 0.25 * grit; }
}
