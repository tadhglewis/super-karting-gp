shader_type spatial;
// UV: metres to the left of the middle, metres along. UV2: metres from the racing line, how hard the tyres work here. COLOR.r, .g: metres to the left and right edge over 2.4, at most 1.
#include "res://shaders/baked.gdshaderinc"
#include "res://shaders/wet.gdshaderinc"
uniform sampler2D asphalt : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D land : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D marks : filter_linear_mipmap_anisotropic, repeat_disable;   // From tools/marks.py: rubber, patches and dust, skid marks
uniform vec2 bricks = vec2(-1.0); uniform vec2 cable = vec2(-1.0); uniform vec2 tram = vec2(-1.0);      // From where to where the road is laid with bricks, and has the rails of a cable car or a tram in it
uniform float length_m = 1203.5;
uniform vec3 tarmac = vec3(1.0);      // How much paler or darker than Mooresville's the asphalt is
uniform vec3 lamp_tone = vec3(0.85, 0.92, 1.0);
uniform vec4 heads[12];      // Where the floodlights hang, and 1
uniform vec4 grid = vec4(0.0, 0.0, 1.0, 0.0);   // A point on the middle of the grid and which way it runs, east and north: dead straight, however the road bends
uniform sampler2D letters : filter_linear_mipmap_anisotropic, repeat_disable;      // From tools/signs.py: a straight arrow, one that bears left, and PIT
uniform vec4 words[2];      // Sprayed on the road: metres to the left, metres along where it begins, -1 if it bears right, and 1 for a straight arrow, 2 for one that bears off
varying vec3 w; varying float sun;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float band(float x, float at, float wide) { float f = fwidth(x) + 0.004; return smoothstep(wide * 0.5 + f, wide * 0.5 - f * 0.2, abs(x - at)) * clamp(wide / f, 0.0, 1.0); }
vec3 left_behind(float x, float s) {   // Four strips, a quarter of a lap each
	float q = clamp(s / length_m, 0.0, 0.99999) * 4.0; float k = floor(q); vec2 u = vec2((k + clamp((5.5 - x) / 11.0, 0.006, 0.994)) * 0.25, clamp(q - k, 0.0002, 0.9998));
	vec2 g = vec2(-0.25 / 11.0, 4.0 / length_m); return textureGrad(marks, u, vec2(dFdx(x), dFdx(s)) * g, vec2(dFdy(x), dFdy(s)) * g).rgb;
}
float sprayed(vec2 at, vec3 rough) {      // How much paint lies here: the word first, the arrow behind it. Thin at the edge, where the can sprayed under the stencil
	vec2 gx = dFdx(at) * vec2(-0.526, -0.151), gy = dFdy(at) * vec2(-0.526, -0.151); float a = 0.0;
	for (int i = 0; i < 2; i++) {
		vec2 q = vec2(words[i].x - at.x, at.y - words[i].y); if (words[i].w < 0.5 || abs(q.x) > 0.95 || q.y < 0.0 || q.y > 5.6) continue;
		bool arrow = q.y > 2.7; float x = q.x / 1.9 * (arrow ? words[i].z : 1.0) + 0.5; float y = arrow ? (words[i].w - 1.0 + clamp((5.6 - q.y) / 2.8, 0.004, 0.996)) / 3.0 : (2.0 + clamp((2.5 - q.y) / 2.4, 0.004, 0.996)) / 3.0;
		float v = textureGrad(letters, vec2(x, y), gx, gy).r; a = smoothstep(0.36, 0.60, v + (rough.g - 0.5) * 0.30) + 0.35 * smoothstep(0.04, 0.45, v) * smoothstep(0.45, 0.70, rough.b);
	}
	return min(a, 1.0);
}
void fragment() {
	vec2 p = w.xz; float d = length(w - CAMERA_POSITION_WORLD); float far = smoothstep(5.0, 40.0, d);
	vec3 a = texture(asphalt, p * 0.5).rgb; vec3 a2 = texture(asphalt, vec2(p.y, -p.x) * 0.137 + 0.3).rgb; vec3 mid = texture(noise, p * 0.031).rgb; vec3 fine = texture(noise, p * 0.21).rgb; vec3 tiny = texture(noise, p * 1.9).rgb;
	vec3 big = texture(noise, p * 0.009 + 0.37).rgb; vec3 crack = texture(noise, p * 0.052 + (fine.rg - 0.5) * 0.012).rgb; vec3 hair = texture(noise, p * 0.34 + (tiny.rg - 0.5) * 0.02).rgb;
	float scan = texture(land, vec2(p.x - window.x, -p.y - window.y) / window.zw).b;
	vec3 m = left_behind(UV.x, UV.y); float rub = m.r; float skid = m.b; float dust = max(m.g - 0.52, 0.0) * 4.0; float tar = max(0.46 - m.g, 0.0) * 3.2;
	// Grey stones in black binder. Traffic polishes the stones bright, rubber fills them up
	float stone = a.b; float grain = mix(stone, a2.b, 0.35);
	vec3 c = mix(vec3(0.050, 0.050, 0.052), vec3(0.258, 0.256, 0.250), smoothstep(0.10, 0.95, grain)) * (0.72 + 0.50 * mid.r) * (0.78 + 0.75 * clamp(scan - 0.2, 0.0, 0.5)) * 1.18;
	c += vec3(0.20) * smoothstep(0.80, 1.0, stone) * (1.0 - far); c *= tarmac;
	if (UV.y > bricks.x && UV.y < bricks.y) {
		vec2 q = UV / vec2(0.21, 0.10); q.x += 0.5 * mod(floor(q.y), 2.0); vec2 f = fract(q); vec2 e = fwidth(UV) / vec2(0.21, 0.10); float see = 1.0 - smoothstep(0.35, 1.0, max(e.x, e.y)); float gap = 1.0 - smoothstep(0.02, 0.06 + e.x, min(f.x, 1.0 - f.x)) * smoothstep(0.04, 0.12 + e.y, min(f.y, 1.0 - f.y));
		vec3 b = vec3(0.34, 0.135, 0.092) * (0.70 + 0.55 * mix(0.5, fract(sin(dot(floor(q), vec2(127.1, 311.7))) * 43758.5), see)) * (0.75 + 0.5 * mid.r) * (0.85 + 0.3 * stone); c = mix(b, vec3(0.16, 0.13, 0.11), mix(0.18, gap * 0.8, see)) * smoothstep(-0.2, 1.0, min(COLOR.r, COLOR.g) * 6.0 + 0.6); }
	c = mix(c, vec3(0.275, 0.258, 0.225) * (0.6 + 0.7 * fine.g), clamp(dust * (0.45 + 0.8 * fine.r), 0.0, 0.50));
	c = mix(c, vec3(0.030), clamp(tar, 0.0, 0.85));
	float laid = clamp(rub * (0.80 + 0.35 * grain) * 1.05, 0.0, 0.90); c = mix(c, vec3(0.046, 0.045, 0.045) * (0.70 + 0.6 * stone), laid);
	float s1 = clamp(skid * 1.35 * (0.60 + 0.75 * smoothstep(0.75, 0.30, stone)), 0.0, 0.92); c = mix(c, vec3(0.013), s1);
	if (UV.y > tram.x && UV.y < tram.y) {      // Each way two rails in a strip of concrete, and a yellow line beside it
		float x = abs(UV.x) - 1.72; float ax = abs(x); vec3 slabs = texture(noise, vec2(UV.x * 0.6, UV.y * 0.16)).rgb; float bed = 1.0 - smoothstep(1.52, 1.55, ax); float ends = smoothstep(tram.x, tram.x + 6.0, UV.y) * smoothstep(tram.y, tram.y - 6.0, UV.y);
		vec3 con = mix(vec3(0.20, 0.195, 0.185), vec3(0.30, 0.29, 0.275), slabs.g) * (0.80 + 0.35 * slabs.r); con *= 1.0 - 0.45 * band(fract(UV.y / 5.0) * 5.0, 2.5, 0.03); c = mix(c, mix(con, c, 0.35), bed * 0.85 * ends);
		c = mix(c, vec3(0.025), band(ax, 0.655, 0.055) * 0.9 * ends); c = mix(c, vec3(0.42, 0.41, 0.40), band(ax, 0.720, 0.060) * 0.85 * ends); c = mix(c, vec3(0.70, 0.36, 0.035) * (0.7 + 0.4 * slabs.b), band(x, 1.70, 0.12) * smoothstep(0.25, 0.42, slabs.r + 0.14) * 0.9 * ends);
	}
	if (UV.y > cable.x && UV.y < cable.y) {      // Each way a strip of concrete with two rails and the slot of the cable, and a double yellow line in the middle
		float x = abs(UV.x) - 1.75; float ax = abs(x); vec3 slabs = texture(noise, vec2(UV.x * 0.6, UV.y * 0.16)).rgb; float bed = 1.0 - smoothstep(0.96, 0.99, ax); vec3 con = mix(vec3(0.27, 0.265, 0.25), vec3(0.38, 0.37, 0.345), slabs.g) * (0.80 + 0.35 * slabs.r); con *= 1.0 - 0.5 * band(fract(UV.y / 6.0) * 6.0, 3.0, 0.025); c = mix(c, mix(con, c, 0.30), bed * 0.85); c = mix(c, vec3(0.05), band(ax, 0.975, 0.03) * 0.8);
		c = mix(c, vec3(0.03), band(ax, 0.485, 0.045) * 0.9); c = mix(c, vec3(0.40, 0.39, 0.38), band(ax, 0.545, 0.05) * 0.85); c = mix(c, vec3(0.34, 0.33, 0.32), band(ax, 0.055, 0.055) * 0.8); c = mix(c, vec3(0.012), band(x, 0.0, 0.022));
		c = mix(c, vec3(0.62, 0.40, 0.05) * (0.7 + 0.4 * slabs.b), band(abs(UV.x), 0.14, 0.055) * smoothstep(0.30, 0.45, slabs.r + 0.12) * 0.9);
	}
	// Cracks: long ones that were filled with tar, and fine open ones where the road is old
	float old = smoothstep(0.42, 0.62, mid.b * 0.6 + big.r * 0.4); float cw = fwidth(crack.g) + 0.0015;
	float sealed = smoothstep(0.011 + cw, 0.011 - cw * 0.3, abs(crack.g - 0.5)) * smoothstep(0.46, 0.54, big.g) * clamp(0.011 / cw, 0.0, 1.0); c = mix(c, vec3(0.022) + 0.02 * stone, sealed * 0.85);
	float hw = fwidth(hair.r) + 0.002; float open_ = max(smoothstep(0.010 + hw, 0.0, abs(hair.r - 0.5)), smoothstep(0.010 + hw, 0.0, abs(hair.b - 0.5))) * old * clamp(0.010 / hw, 0.0, 1.0); c *= 1.0 - 0.72 * open_;
	// Strips the paver laid, and patches of newer asphalt
	c *= 0.94 + 0.12 * smoothstep(0.35, 0.65, big.b);
	// Marbles: crumbs of rubber that lie beside the line
	float x = UV2.x; float marbles = smoothstep(1.3, 2.2, abs(x)) * smoothstep(3.6, 2.4, abs(x)) * smoothstep(0.66, 0.74, tiny.b * 0.75 + fine.g * 0.25) * (0.25 + UV2.y) * (1.0 - far); c = mix(c, vec3(0.018), marbles * 0.9);
	c *= 1.0 - 0.45 * band(UV.x + (mid.g - 0.5) * 0.02, 0.12, 0.022);   // The join between two lanes of asphalt
	// White lines, worn where tyres run over them
	float s = UV.y; float edge = max(band(COLOR.r * 2.4, 0.14 + (fine.r - 0.5) * 0.02, 0.11), band(COLOR.g * 2.4, 0.14 + (fine.r - 0.5) * 0.02, 0.11)); vec3 paint = vec3(0.50, 0.49, 0.455); float white = edge;
	if (s > length_m - 78.0) {
		float back = length_m - s; float q = grid.z * (-w.z - grid.y) - grid.w * (w.x - grid.x); float lanes = band(q, 0.30, 0.09) + band(q, 2.30, 0.09) + band(q, -0.30, 0.09) + band(q, -2.30, 0.09);
		white = max(white, lanes * step(back, 76.0));
		// Grid boxes, eight rows of two
		float row = fract((back - 2.0) / 7.0 + (q > 0.0 ? 0.0 : 0.5)) * 7.0; float in_lane = step(0.55, abs(q)) * step(abs(q), 2.05);
		if (back > 1.5 && back < 60.0) white = max(white, in_lane * band(row, 0.6, 0.10) + band(abs(q), 0.62, 0.08) * step(0.6, row) * step(row, 1.7) + band(abs(q), 1.98, 0.08) * step(0.6, row) * step(row, 1.7));
		float yellow = band(back, 25.0, 0.16) * step(abs(UV.x), 4.0); if (yellow > white) { white = yellow; paint = vec3(0.60, 0.41, 0.05); }
	}
	if (s < 1.0 || s > length_m - 1.0) { float q = s < 1.0 ? s : s - length_m; white = max(white, band(q, 0.0, 0.34)); }
	if (words[0].w + words[1].w > 0.5) white = max(white, sprayed(UV, tiny) * (0.62 + 0.38 * smoothstep(0.30, 0.55, mid.g * 0.5 + fine.r * 0.5)) * (1.0 - 0.75 * smoothstep(0.50, 0.64, fine.g * 0.55 + tiny.r * 0.45)));
	float gone = smoothstep(0.30, 0.62, stone * 0.55 + fine.b * 0.45 - 0.10); white *= clamp(1.12 - gone * 0.75 - rub * 0.55 - smoothstep(0.60, 0.80, mid.b + fine.g * 0.15) * 0.5, 0.0, 1.0);
	c = mix(c, paint * (0.70 + 0.45 * stone) * mix(vec3(1.0), vec3(0.45), clamp(rub * 0.6 + skid * 0.8, 0.0, 1.0)), clamp(white, 0.0, 1.0));
	vec2 b = baked_at(w); sun = b.r; ALBEDO = c * mix(0.86, 1.0, b.g);
	float smooth_ = clamp(laid + s1 * 0.5 + tar * 0.6, 0.0, 1.0); ROUGHNESS = mix(0.92, 0.76, smooth_) + 0.12 * (0.5 - stone) + dust * 0.1; SPECULAR = 0.26; AO = b.g;
	NORMAL_MAP = vec3(mix(a.rg, a2.rg, 0.25), 1.0); NORMAL_MAP_DEPTH = mix(1.25, 0.20, far) * (1.0 - 0.55 * smooth_);
	EMISSION = ALBEDO * bounce * (1.0 - sun) * (1.0 - sky_day.y) * (1.0 - 0.8 * sky_day.z);
	if (sky_wet.y > 0.004) {     // Wet stones are dark, a film of water shines, and the karts sweep a line dry
		float on_line = smoothstep(2.1, 0.7, abs(x + (mid.g - 0.5) * 1.1 + (fine.b - 0.5) * 0.5)); float water = mix(sky_wet.y, sky_wet.x, on_line); float low = clamp(mid.b * 0.75 + clamp((0.62 - scan) * 0.7, -0.14, 0.12) + (fine.r - 0.5) * 0.25, 0.0, 1.0);
		float damp = smoothstep(0.0, 0.16, water + (low - 0.5) * 0.10 * step(0.004, water)); float film = smoothstep(0.12, 0.75, water + (low - 0.45) * 0.35); float pool = puddle(w, water, low) * mix(1.0, 0.55, on_line * (1.0 - sky_wet.x));
		ALBEDO *= mix(1.0, 0.46, damp) * mix(1.0, 0.72, pool); ROUGHNESS = mix(mix(ROUGHNESS, 0.50 - 0.22 * film, damp), 0.045, pool); SPECULAR = mix(SPECULAR, mix(0.24, 0.35, pool), max(damp, pool)); AO = mix(AO, 1.0, 0.4 * pool);
		float still = max(film * 0.72, pool); NORMAL_MAP_DEPTH *= 1.0 - 0.94 * still;
		if (sky_wet.z > 0.02 && d < 22.0) {
			vec3 r1 = rings(p * 5.0, 0.0, fwidth(p.x * 5.0) + fwidth(p.y * 5.0)); vec3 r2 = rings(p.yx * 7.3 + 3.1, 9.0, fwidth(p.x * 7.3) + fwidth(p.y * 7.3)); vec2 r = (r1.xy + r2.yx) * smoothstep(22.0, 7.0, d) * smoothstep(0.15, 0.6, max(film, pool)); NORMAL_MAP = vec3(mix(NORMAL_MAP.rg, vec2(0.5), still) + r * 0.32, 1.0); NORMAL_MAP_DEPTH = max(NORMAL_MAP_DEPTH, 0.55 * still);
			EMISSION += daylight * (r1.z + r2.z) * smoothstep(22.0, 9.0, d) * smoothstep(0.0, 0.3, water) * 0.60;
		}
		if (sky_day.y > 0.5) {      // Floodlights draw long streaks on a wet road
			vec3 to = (w - CAMERA_POSITION_WORLD) / d; vec3 n = normalize(vec3((tiny.r - 0.5) * 0.10 + (fine.g - 0.5) * 0.05, 1.0, (tiny.b - 0.5) * 0.10 + (fine.r - 0.5) * 0.05) * vec3(1.0 - 0.7 * pool, 1.0, 1.0 - 0.7 * pool)); vec3 back = reflect(to, n); float shine = 0.0; float edge_ = pow(1.0 - clamp(-to.y, 0.0, 1.0), 4.0);
			for (int i = 0; i < 12; i++) { vec3 l = heads[i].xyz - w; float far_ = length(l); l /= far_; vec2 flat_ = normalize(l.xz); vec2 off = back.xz - flat_ * dot(back.xz, flat_); float up_ = back.y - l.y; float ahead = step(0.0, dot(back.xz, flat_)); shine += heads[i].w * ahead * exp(-dot(off, off) * mix(900.0, 3500.0, pool)) * exp(-up_ * up_ * mix(9.0, 90.0, pool)) / (1.0 + far_ * far_ * 0.0008); }
			EMISSION += lamp_tone * shine * (0.05 + 0.95 * edge_) * mix(0.10, 0.55, max(pool, film)) * damp;
		}
	}
}
#include "res://shaders/lit.gdshaderinc"
