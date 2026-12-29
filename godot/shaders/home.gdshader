shader_type spatial;
// Town houses (tools/homes.py) and landmarks (tools/stone.py) made of real shapes. COLOR: the paint, and in its alpha what a thing is made of. UV: metres. UV2: a number of its own, and how much light gets there
#include "res://shaders/town.gdshaderinc"
#include "res://shaders/day.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaster : filter_linear_mipmap_anisotropic, repeat_enable;
varying flat vec4 own; varying float light_; varying flat float seed; varying vec3 wn; varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float slab(float x, float a, float b, float f) { return smoothstep(a - f, a + f, x) * smoothstep(b + f, b - f, x); }
void vertex() { own = COLOR; seed = UV2.x; light_ = UV2.y; wn = NORMAL; wp = VERTEX; }
void fragment() {
	int k = int(own.a * 16.0); vec2 p = UV; vec2 px = fwidth(p) + 1e-4; vec3 c = own.rgb; float r = 0.85; vec3 e = vec3(0.0); vec3 nrm = vec3(0.5, 0.5, 1.0); SPECULAR = 0.3;
	if (k == 3) {      // A window: the street in the glass, and behind it a dark room, a blind or curtains
		vec2 s = own.rg * 6.0; int style = int(own.b * 8.0); vec3 v = normalize(wp - (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz); vec3 n = normalize(wn); vec3 m = reflect(v, n); float f = 0.06 + 0.94 * pow(1.0 - clamp(dot(-v, n), 0.0, 1.0), 4.0);
		vec2 in_ = p + vec2(dot(v, normalize(cross(vec3(0.0, 1.0, 0.0), n))), v.y) * 0.5 / max(-dot(v, n), 0.15); float x = p.x / s.x; float y = p.y / s.y; float pick = hash(vec2(seed * 91.0, 4.0)); vec3 room = vec3(0.030, 0.027, 0.024) * (0.6 + texture(noise, in_ * 0.2 + seed).r);
		float cloth = 0.0; vec3 cc = mix(vec3(0.42, 0.40, 0.35), vec3(0.34, 0.31, 0.25), hash(vec2(seed, 2.0)));
		if (style < 6) { if (pick < 0.38) cloth = step(0.34 - 0.08 * sin(y * 2.0), abs(x - 0.5)); else if (pick < 0.62) cloth = step(0.35 + 0.5 * hash(vec2(seed, 7.0)), y); else if (pick < 0.78) cloth = 0.85; }
		cc *= 0.78 + 0.30 * sin(p.x * 34.0 + seed * 40.0) * (1.0 - smoothstep(0.02, 0.09, px.x)); room = mix(room, cc * 0.55, cloth);
		float on = step(0.42, hash(vec2(seed * 13.0, 1.0))); e = room * night * on * vec3(9.0, 6.2, 3.4) + vec3(1.0, 0.62, 0.30) * night * on * 0.10; if (style > 5) { room = mix(vec3(0.05, 0.045, 0.04), vec3(0.20, 0.17, 0.13), texture(noise, in_ * vec2(0.35, 0.22) + seed).g); e = room * (0.35 + 3.0 * night) * vec3(1.0, 0.8, 0.55); }
		float sky = smoothstep(-0.05, 0.40, m.y + 0.10 * (texture(noise, wp.xz * 0.05 + m.xz * 0.4).r - 0.5)); vec3 out_ = mix(vec3(0.16, 0.15, 0.14), mix(vec3(0.50, 0.60, 0.74), vec3(0.20, 0.34, 0.60), smoothstep(0.2, 0.9, m.y)), sky); c = room; e += out_ * clamp(f * 1.5 + 0.16, 0.0, 0.9) * daylight * (1.0 - night) * 0.75;
		float bar = 0.0; if (style == 1) { vec2 g = s / max(round(s / vec2(0.36, 0.42)), vec2(1.0)); vec2 q = abs(fract(p / g) - 0.5); bar = max(smoothstep(0.5 - 0.030 / g.x - px.x / g.x, 0.5 - 0.030 / g.x + px.x / g.x, q.x), smoothstep(0.5 - 0.030 / g.y - px.y / g.y, 0.5 - 0.030 / g.y + px.y / g.y, q.y)); }
		if (style == 2 && y > 0.52) { float g = s.x / max(round(s.x / 0.30), 1.0); bar = smoothstep(0.5 - 0.025 / g - px.x / g, 0.5 - 0.025 / g + px.x / g, abs(fract(p.x / g) - 0.5)); }
		c = mix(c, vec3(0.62, 0.61, 0.57), bar); e *= 1.0 - bar; r = mix(0.08, 0.6, bar); SPECULAR = mix(0.6, 0.3, bar);
	} else {
		vec3 n = texture(noise, wp.xz * 0.045 + wp.y * vec2(0.031, 0.017)).rgb; vec3 fine = texture(noise, p * 0.6 + seed).rgb; 
		if (k == 0) { vec3 a = texture(plaster, p * 0.55).rgb; nrm = vec3(mix(vec2(0.5), a.rg, 0.9), 1.0); c *= 0.88 + 0.16 * a.b + 0.10 * (fine.g - 0.5); }
		else if (k == 1) { float b = fract(p.y / 0.135); float see = 1.0 - smoothstep(0.10, 0.32, px.y / 0.135); c *= mix(0.95, 0.62 + 0.40 * smoothstep(0.0, 0.16, b) , see); nrm = vec3(0.5, 0.5 + 0.10 * see, 1.0); r = 0.7; c *= 0.94 + 0.12 * fine.r; }
		else if (k == 2) { vec2 q = p / vec2(0.215, 0.075); q.x += 0.5 * mod(floor(q.y), 2.0); vec2 f = fract(q); vec2 fw = px / vec2(0.215, 0.075); float see = 1.0 - smoothstep(0.35, 0.9, max(fw.x, fw.y)); float j = 1.0 - slab(f.x, 0.05, 0.95, fw.x * 0.5) * slab(f.y, 0.12, 0.88, fw.y * 0.5); c = mix(c * mix(1.0, 0.70 + 0.6 * hash(floor(q)), see), c * 0.6 + vec3(0.16, 0.15, 0.135), mix(0.18, j * 0.8, see)); }
		else if (k == 4) { vec2 g = vec2(seed / max(round(seed / 0.62), 1.0), 0.52); vec2 q = abs(fract(p / g) - 0.5) * g; vec2 h = g * 0.5; float line = smoothstep(0.012 + px.y, 0.0, h.y - q.y); float pan = slab(q.x, -1.0, h.x - 0.07, px.x) * slab(q.y, -1.0, h.y - 0.08, px.y); float rim = pan * (1.0 - slab(q.x, -1.0, h.x - 0.10, px.x) * slab(q.y, -1.0, h.y - 0.11, px.y)); c *= (1.0 - 0.65 * line) * (1.0 - 0.32 * rim) * (0.94 + 0.08 * pan); r = 0.55; }
		else if (k == 5) { c *= 0.93 + 0.10 * fine.g; r = 0.65; }
		else if (k == 6) { float u = fract(p.x / 0.24) - 0.5; float row = fract(p.y / 0.36 + 0.10 * hash(vec2(floor(p.x / 0.24), 1.0))); float see = 1.0 - smoothstep(0.2, 0.7, px.x / 0.24); float seey = 1.0 - smoothstep(0.2, 0.7, px.y / 0.36); c *= mix(0.80, 0.42 + 0.78 * sqrt(max(1.0 - 4.0 * u * u, 0.0)), see) * mix(1.0, 0.72 + 0.34 * smoothstep(0.0, 0.25, row), seey) * (0.75 + 0.5 * hash(floor(p / vec2(0.24, 0.36)))); nrm = vec3(0.5 + 0.42 * u * see, 0.5, 1.0); r = 0.8; }
		else if (k == 7) { vec2 q = vec2(abs(fract(p.x / 0.5) - 0.5) * 0.5, abs(fract(p.y / 0.7) - 0.5) * 0.7); float pan = slab(q.x, -1.0, 0.17, px.x) * slab(q.y, -1.0, 0.26, px.y); float in2 = slab(q.x, -1.0, 0.14, px.x) * slab(q.y, -1.0, 0.23, px.y); c *= 1.0 - 0.45 * (pan - in2); r = 0.4; SPECULAR = 0.5; }
		else if (k == 8) { c *= 0.75 + 0.5 * fine.g; r = 0.95; }
		else if (k == 9) { r = 0.5; }
		else if (k == 10) { c = mix(c, vec3(0.62, 0.60, 0.55), step(0.5, fract(p.x / 0.5)) * step(0.5, seed)); }
		else if (k == 12) { float f = fract(p.y / 0.62); float see = 1.0 - smoothstep(0.10, 0.45, px.y / 0.62); float g = smoothstep(0.10 + px.y, 0.0, abs(f - 0.05) * 0.62); c *= 1.0 - 0.48 * g * see; nrm = vec3(0.5, 0.5 + 0.35 * see * (smoothstep(0.10, 0.16, f) - smoothstep(0.0, 0.10, f)) * step(f, 0.16), 1.0); c *= 0.92 + 0.12 * fine.g; r = 0.8; }
		else if (k == 13) { float run_ = texture(noise, vec2(p.x * 0.55 + seed, wp.y * 0.05)).g; float old = texture(noise, wp.xz * 0.11 + wp.y * 0.07).r; c = mix(c, vec3(0.150, 0.098, 0.066), smoothstep(0.46, 0.66, run_ * 0.6 + old * 0.4) * 0.85); c *= 0.80 + 0.4 * fine.g; r = 0.55; }
		else if (k == 14) {      // Small stone or metal triangles with open joints
			vec2 q = p / vec2(1.55, 1.25); vec2 id = floor(q); vec2 f = fract(q); float h0 = hash(id + 3.0); if (h0 > 0.5) f.x = 1.0 - f.x; float d1 = abs(f.x - f.y) * 0.707; float side = step(f.y, f.x); vec2 g = side > 0.5 ? f : f.yx; float lean = 0.25 + 0.5 * hash(id * 1.7 + side); float d2 = abs((g.x - 1.0) * lean + g.y * (1.0 - 0.0) - 0.0 * lean) / sqrt(1.0 + lean * lean); float part = step((1.0 - g.x) * lean, g.y);
			float dm = min(min(d1, d2), min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y))); float w_ = max(px.x, px.y) / 1.4; float see = 1.0 - smoothstep(0.10, 0.45, w_); c *= mix(1.0, 0.80 + 0.36 * hash(id + side * 7.0 + part * 13.0), see); c *= 1.0 - 0.42 * see * smoothstep(0.012 + w_, 0.004, dm); r = seed > 0.5 ? 0.42 : 0.8; }
		else if (k == 15) {      // Upright sheets of zinc
			float x = p.x / 0.62 + p.y * 0.012; float i_ = floor(x); float f = fract(x); float y = p.y / 3.1 + hash(vec2(i_, 2.0)); float see = 1.0 - smoothstep(0.10, 0.40, px.x / 0.62); c *= mix(1.0, 0.90 + 0.18 * hash(vec2(i_, floor(y))), see); c *= 1.0 - 0.40 * see * max(smoothstep(0.035 + px.x, 0.0, min(f, 1.0 - f) * 0.62), smoothstep(0.02 + px.y, 0.0, abs(fract(y) - 0.5) * 3.1)); c *= 0.86 + 0.28 * n.g; r = 0.48; }
		else { c *= 0.75 + 0.4 * fine.g; }
		if (k < 3 || k == 5 || k == 11 || k == 12) { c *= mix(1.0, 0.86 + 0.20 * n.r, 0.8); float run = texture(noise, vec2((wp.x + wp.z) * 0.42, wp.y * 0.035)).g; float old = texture(noise, wp.xz * 0.013 + wp.y * 0.011).b; c *= 1.0 - (0.05 + 0.11 * old) * smoothstep(0.46, 0.80, run); vec3 blot = texture(noise, vec2(wp.x + wp.z, wp.y) * 0.11).rgb; c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(1.04, 1.0, 0.92) * 0.86, 0.22 * smoothstep(0.50, 0.70, blot.r * 0.6 + old * 0.4)); c *= mix(0.72, 1.0, smoothstep(0.0, 0.9, light_ - 0.72 + 0.6 * blot.b)); }      // Weather: rain that ran down, patches that have faded, dirt near the ground
		c *= mix(0.55, 1.0, light_); e = c * vec3(1.12, 1.07, 1.0) * daylight * (1.0 - night) * light_ * mix(1.0, 0.25, smoothstep(0.0, 0.35, dot(normalize(wn), vec3(-0.72, 0.40, 0.58))) * sky_day.x);      // Light from the street and the houses across
	}
	r = mix(r, r * 0.55, sky_wet.w * step(0.3, r)); ALBEDO = c; ROUGHNESS = r; EMISSION = e; AO = light_; AO_LIGHT_AFFECT = 0.55; NORMAL_MAP = nrm; NORMAL_MAP_DEPTH = 0.7;
}
