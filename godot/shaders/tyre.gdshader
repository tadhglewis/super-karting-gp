shader_type spatial;
// A wheel: the rubber changes with wear, heat and dirt. Works from the shape itself: x across the tyre, the angle around it.
// COLOR.a * 16 = 6 is rubber, the rest is the rim (COLOR its colour, CUSTOM0 roughness, metal, shade).
uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D letters : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float radius = 0.127;
uniform float half_width = 0.0585;
uniform float worn = 0.0;      // 0 new to 1 gone
uniform float hot = 0.0;       // 0 cold to 1 far too hot
uniform float blister = 0.0;
uniform float burst = 0.0;     // 1 when it has blown: hanging in rags around the rim
uniform float dirt = 0.0;
uniform float grooved = 0.0;   // 1 for a rain tyre
uniform float soaked = 0.0;    // Water on it
#include "res://shaders/day.gdshaderinc"
uniform float spin = 0.0;      // radians per frame
uniform vec2 down = vec2(-1.0, 0.0);   // the way to the ground, as the wheel sees it (y, z)
uniform float squash = 0.0;    // how deep it is pressed in, metres
uniform float push = 0.0;      // how far its foot is dragged sideways, metres
varying vec3 p; varying vec4 mat; varying float rubber; varying vec3 tint; varying vec3 axis; varying float far;
void vertex() { p = VERTEX; mat = CUSTOM0; tint = COLOR.rgb; rubber = abs(COLOR.a * 16.0 - 6.0) < 0.5 ? 1.0 : 0.0; axis = (MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz; far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	if (rubber > 0.5 && burst < 0.5) {
		float d = dot(p.yz, down); float rim = radius * 0.55; float wall = smoothstep(rim, radius * 0.98, length(p.yz)); float foot = smoothstep(0.0, radius, d);
		float over = max(d - (radius - squash) + 0.0004, 0.0); VERTEX.yz -= down * over;
		float near = smoothstep(radius * 0.45, radius * 0.95, d); VERTEX.x += sign(p.x) * squash * 0.9 * near * (1.0 - smoothstep(0.85, 1.0, wall)) * smoothstep(0.0, 0.3, wall) + push * wall * foot * foot;
	}
	if (rubber > 0.5 && burst > 0.5) {     // No air: it lies on the rim in folds, off its seat here and there, and spreads where the kart stands on it
		float r = length(p.yz); float a = atan(p.y, p.z); float rim = radius * 0.60; float out_ = clamp((r - rim) / (radius - rim), 0.0, 1.0); vec2 way = p.yz / max(r, 0.001);
		float sag = 0.30 + 0.13 * sin(a * 2.0 + 0.7) + 0.09 * sin(a * 5.0 + 2.0) + 0.05 * sin(a * 11.0); VERTEX.yz -= way * out_ * (radius - rim) * sag;
		VERTEX.x += out_ * (0.013 * sin(a + 0.4) + 0.008 * sin(a * 3.0 + 1.0)) + sign(p.x) * sin(out_ * 3.14159) * 0.010 + 0.004 * out_ * sin(a * 9.0 + sign(p.x));
		float d = dot(VERTEX.yz, down); float over = max(d - (radius - 0.028 - squash) + 0.002, 0.0); VERTEX.yz -= down * over; VERTEX.x += sign(p.x) * over * 0.8 * out_;
		NORMAL = normalize(NORMAL + vec3(0.0, vec2(-way.y, way.x)) * out_ * (0.30 * cos(a * 5.0 + 2.0) + 0.30 * cos(a * 11.0) + 0.18 * cos(a * 2.0 + 0.7)));
	}
}
vec4 look(sampler2D t, vec2 u, vec2 dx, vec2 dy, vec2 size) { return textureGrad(t, u * size, dx * size, dy * size); }
void fragment() {
	float r = length(p.yz); float a = atan(p.y, p.z) / TAU; float dax = dFdx(a); float day = dFdy(a); dax -= round(dax); day -= round(day);
	vec2 u = vec2(p.x * 8.0, a); vec2 dx = vec2(dFdx(p.x) * 8.0, dax); vec2 dy = vec2(dFdy(p.x) * 8.0, day);
	float smear = min(abs(spin) / TAU * 0.5, 0.5); float fast = smoothstep(0.02, 0.25, smear); dy.y += smear * 0.35 * sign(day + 0.00001);
	vec3 big = look(noise, u, dx, dy, vec2(0.45, 1.0)).rgb; vec3 mid = look(noise, u, dx, dy, vec2(1.0, 4.0)).rgb; vec3 fine = look(noise, u, dx, dy, vec2(3.2, 11.0)).rgb;
	vec3 c; float rough; float metal = 0.0; float spec = 0.42; float ao = 1.0; vec3 n = NORMAL;
	if (rubber > 0.5) {
		float across = abs(p.x) / half_width; float tread = smoothstep(radius * 0.935, radius * 0.965, r) * smoothstep(0.99, 0.93, across); float shoulder = tread * smoothstep(0.52, 0.86, across);
		float fresh = 1.0 - smoothstep(0.03, 0.14, worn + (mid.g - 0.5) * 0.05); float scrub = smoothstep(0.02, 0.12, worn); float grain = smoothstep(0.22, 0.45, worn) * (1.0 - smoothstep(0.82, 0.97, worn)); float bald = smoothstep(0.78, 0.98, worn);
		// New: black and shiny, with the lines the mould left. A slick has no pattern, only two rows of little wear holes
		float seams = smoothstep(0.86, 1.0, abs(sin(p.x * 420.0))) * smoothstep(3.0, 0.6, far); float seam = smoothstep(0.0016, 0.0006, abs(p.x));
		c = vec3(0.0125, 0.0124, 0.0128) * (0.8 + 0.4 * mid.g); rough = 0.60 + 0.12 * fine.g; float h = 0.018 * (seams + 2.5 * seam) * fresh + 0.05 * (fine.r - 0.5);
		// Scrubbed: matt, grey-brown, scratched sideways where it slides
		float scratch = look(noise, u, dx, dy, vec2(0.55, 26.0)).b; vec3 scrubbed = mix(vec3(0.036, 0.034, 0.032), vec3(0.090, 0.084, 0.076), scratch * 0.75 + mid.r * 0.35);
		c = mix(c, scrubbed, scrub); rough = mix(rough, 0.80 - 0.20 * hot + 0.12 * scratch, scrub); h += scratch * 0.22 * scrub;
		// Grained: the top rolls up into little waves, worst near the shoulders
		float wave = look(noise, u + vec2(mid.r * 0.05, mid.b * 0.012), dx, dy, vec2(1.3, 17.0)).r; float ridge = smoothstep(0.42, 0.62, wave); float rolls = grain * (0.55 + 0.45 * shoulder);
		c = mix(c, mix(vec3(0.012), vec3(0.135, 0.126, 0.114), ridge), rolls * 0.85); rough = mix(rough, 0.92, rolls); h += ridge * 0.95 * rolls; ao *= 1.0 - 0.45 * rolls * (1.0 - ridge);
		// Blistered: boiled from inside, holes with a shiny edge on the shoulders
		float pits = look(noise, u, dx, dy, vec2(0.95, 6.0)).g; float hole = smoothstep(0.60, 0.68, pits + 0.10 * shoulder) * blister * smoothstep(0.30, 0.75, across); c = mix(c, vec3(0.006), hole); rough = mix(rough, 0.30, hole); h -= hole * 1.3;
		// Gone: smooth and dull, and the threads come through
		float cord = smoothstep(0.56, 0.66, big.r + 0.22 * (1.0 - across) - 0.05) * smoothstep(0.90, 1.0, worn); float thread = 0.5 + 0.5 * sin(p.x * 1400.0 + a * TAU * 60.0);
		c = mix(c, vec3(0.110, 0.104, 0.097) * (0.75 + 0.5 * mid.g), bald * 0.85); rough = mix(rough, 0.62, bald); h *= 1.0 - 0.7 * bald; c = mix(c, vec3(0.30, 0.27, 0.21) * mix(0.55 + 0.6 * thread, 0.85, smoothstep(0.8, 3.0, far)), cord * 0.9);
		if (grooved > 0.5) {      // A rain tyre: two channels around it and slanted cuts from them to the edges
			float s_ = p.x / half_width; float ring_ = smoothstep(0.075, 0.045, abs(abs(s_) - 0.26)); float cut = abs(fract(a * 26.0 + abs(s_) * 0.95 + step(0.0, s_) * 0.5) - 0.5); float soft = 0.05 + 0.45 * smoothstep(0.02, 0.12, smear) ; float slant = smoothstep(0.20 + soft, 0.20 - soft, cut) * smoothstep(0.24, 0.32, abs(s_));
			float deep = max(ring_, slant * mix(1.0, 0.55, smoothstep(0.02, 0.12, smear))) * tread; c = mix(c, vec3(0.003), deep * 0.92); rough = mix(rough, 0.95, deep); h -= deep * 2.4 * (1.0 - fast); ao *= 1.0 - 0.6 * deep;
		}
		c *= 1.0 - 0.45 * soaked * tread; rough = mix(rough, 0.22, soaked * 0.8 * tread);
		// The sidewall keeps its paint and gets dull and scuffed
		float face = smoothstep(0.075, 0.082, r) * (1.0 - smoothstep(radius * 0.90, radius * 0.93, r)); vec3 wall = mix(vec3(0.011), vec3(0.030, 0.029, 0.028), 0.25 + 0.5 * worn + 0.3 * (mid.r - 0.5)); float wall_rough = 0.46 + 0.22 * worn + 0.10 * mid.g;
		vec2 t = vec2(a * 2.0 * sign(p.x), 1.0 - (r - radius * 0.655) / (radius * 0.215)); vec2 tx = vec2(dax * 2.0, dFdx(r) / (radius * 0.215)); vec2 ty = vec2((day + smear * 0.25) * 2.0, dFdy(r) / (radius * 0.215));
		float word = t.y > 0.02 && t.y < 0.98 ? textureGrad(letters, t, tx, ty).r : 0.0; wall = mix(wall, vec3(0.62, 0.47, 0.055), word * (0.90 - 0.45 * worn) * mix(1.0, 0.6, fast) * (0.75 + 0.35 * mid.g)); 
		float rings = smoothstep(0.7, 1.0, sin(r * 2600.0)) * smoothstep(radius * 0.86, radius * 0.92, r) * smoothstep(2.0, 0.5, far); h = mix(h, rings * 0.4, 1.0 - tread);
		c = mix(wall, c, tread); rough = mix(wall_rough, rough, tread);
		// Grass and dust stick to warm rubber
		float muck = clamp(dirt * 1.35 * smoothstep(0.75 - 0.75 * dirt, 1.0, mid.b * 0.6 + fine.r * 0.35 + 0.35 * tread), 0.0, 0.92); c = mix(c, mix(vec3(0.150, 0.118, 0.074), vec3(0.075, 0.092, 0.030), step(0.62, fine.b)), muck); rough = mix(rough, 0.96, muck);
		if (burst > 0.5) {      // Torn open along the shoulder, with frayed cord along the tear, and ground grey where it drags
			float g0 = abs(fract(a - 0.13 + 0.5) - 0.5) * TAU; float jag = (mid.r - 0.5) * 0.9 + (fine.g - 0.5) * 0.35; float gash = smoothstep(0.10, 0.0, g0 - 0.55 - jag * 0.5) * smoothstep(0.25, 0.12, abs(p.x / half_width - 0.45 + (mid.b - 0.5) * 0.7) - 0.10) * step(radius * 0.8, r);
			float fray = smoothstep(0.02, 0.35, gash) * smoothstep(0.95, 0.55, gash); c = mix(c, vec3(0.055, 0.052, 0.049) * (0.6 + 0.8 * fine.b), 0.55 * tread); c = mix(c, vec3(0.20, 0.18, 0.145) * (0.5 + fine.r), fray * 0.8); c = mix(c, vec3(0.002), smoothstep(0.7, 0.95, gash)); rough = mix(rough, 0.9, max(gash, 0.6)); h -= gash * 1.5; }
		float close = smoothstep(5.0, 0.8, far) * (1.0 - fast); vec3 ax = normalize(axis); vec3 round_dir = normalize(cross(ax, NORMAL));
		vec3 view_x = dFdx(VERTEX); vec3 view_y = dFdy(VERTEX); vec3 r1 = cross(view_y, NORMAL); vec3 r2 = cross(NORMAL, view_x); float det = dot(view_x, r1); vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2) * 0.0011;
		n = normalize(abs(det) * NORMAL - g * close); if (abs(det) < 1e-12) n = NORMAL;
		spec = mix(0.34, 0.28, scrub);
	} else {
		mid = texture(noise, p.yz * 5.0 + p.x * 2.0).rgb; ao = mix(0.72, 1.0, mat.z); c = tint * (0.85 + 0.3 * mid.g); rough = mat.x + 0.18 * mid.r * (0.4 + worn); metal = mat.y * 0.45; c = mix(c, vec3(0.045, 0.040, 0.035), clamp(0.15 + 0.5 * worn, 0.0, 0.7) * smoothstep(0.35, 0.75, mid.b)); c = mix(c, vec3(0.13, 0.105, 0.068), clamp(dirt * mid.b, 0.0, 0.6)); spec = 0.5;
	}
	ALBEDO = c * mix(1.0, ao, 0.6); ROUGHNESS = clamp(rough, 0.05, 1.0); if (COLOR.a * 16.0 < 5.5 || COLOR.a * 16.0 > 6.5) { vec3 nw = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz; EMISSION = daylight * c * mix(vec3(0.48, 0.46, 0.42), vec3(0.20), nw.y * 0.5 + 0.5); } METALLIC = metal; SPECULAR = spec; AO = ao; NORMAL = n;
}
