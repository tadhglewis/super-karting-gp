shader_type spatial;
// The front of a tall building, drawn by numbers. UV: metres along the wall and up. COLOR: the stone, brick or metal, and in its alpha a number of its own.
// UV2: how wide and high the wall is, and what the photos say on top (city.py, high_code): width + 256 * (kind + 8 * foot + 32 * round windows under the roof), height + 512 * floors. Kinds: 1 windows in a wall, 2 upright piers with the floors set back between them, 3 bands of glass and wall, 4 a wall of glass in a metal frame, 5 an open car park, 6 triangles of stone, zinc and glass; 0 is a guess. Feet: 1 shops, 2 high arches, 3 columns
#include "res://shaders/town.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 eye; varying flat vec4 own; varying flat vec2 size; varying flat vec4 look;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float slab(float x, float a, float b, float f) { return smoothstep(a - f, a + f, x) * smoothstep(b + f, b - f, x); }
void vertex() {
	vec3 v = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX; vec3 b = cross(NORMAL, vec3(0.0, 1.0, 0.0)); eye = vec3(-dot(v, b), v.y, dot(v, NORMAL)); own = COLOR; vec2 cd = floor(UV2 / vec2(256.0, 512.0) + 0.0001); size = UV2 - cd * vec2(256.0, 512.0); float s = own.a;
	float kind = mod(cd.x, 8.0); if (kind < 0.5) kind = s > 0.72 ? 4.0 : s > 0.45 ? 2.0 : 1.0; look = vec4(kind, max(mod(floor(cd.x / 8.0), 4.0), 1.0), floor(cd.x / 32.0), cd.y);
}
void fragment() {
	vec2 p = UV; vec2 px = fwidth(p) + 1e-4; float seed = own.a; float w = size.x; float h = size.y; float n = texture(noise, p * 0.05 + seed * 7.0).r; float fine = texture(noise, p * 0.6 + seed * 3.0).g;
	float kind = look.x; float piers = step(1.5, kind) * step(kind, 2.5); float bands = step(2.5, kind) * step(kind, 3.5); float curtain = step(3.5, kind) * step(kind, 4.5); float park = step(4.5, kind) * step(kind, 5.5); float arch = step(1.5, look.y) * step(look.y, 2.5); float columns = step(2.5, look.y);
	// The foot of the house: shops, or two floors of arches or columns. Then the floors
	float foot = h < 9.0 ? 0.0 : mix(5.2, 9.0, max(arch, columns)); float floors = look.w > 0.5 ? max(look.w - (foot > 6.0 ? 2.0 : foot > 1.0 ? 1.0 : 0.0), 1.0) : max(1.0, floor((h - foot - 1.0) / 3.8 + 0.5)); float cap = mix(1.0, 0.5, curtain); float fh = max((h - foot - cap) / floors, 2.0);
	float low = step(p.y, foot); float at = low > 0.5 ? -1.0 : floor((p.y - foot) / fh); float up = low > 0.5 ? p.y : p.y - foot - at * fh; float top = low > 0.5 ? foot : fh; float eyes = look.z * step(floors - 1.5, at) * (1.0 - low);
	float want = kind < 1.5 ? mix(2.7, 3.5, hash(vec2(seed, 5.0))) : piers > 0.5 ? mix(2.0, 3.2, hash(vec2(seed, 5.0))) : bands > 0.5 ? 2.4 : curtain > 0.5 ? 1.6 : 6.5; want = mix(want, 5.4, low); float bays = max(1.0, floor(w / want + 0.5)); float bw = w / bays; float bay = floor(p.x / bw); float x = (fract(p.x / bw) - 0.5) * bw; float has = step(1.8, w) * step(p.y, h - cap);
	float pier = kind < 1.5 ? bw * 0.23 : piers > 0.5 ? 0.42 : bands > 0.5 ? 0.04 : curtain > 0.5 ? 0.07 : 0.3; pier = mix(pier, columns > 0.5 ? 0.9 : 0.5, low); float sill = kind < 1.5 ? 0.95 : piers > 0.5 ? 1.05 : bands > 0.5 ? 1.45 : curtain > 0.5 ? 1.15 : 1.15; sill = mix(sill, 0.5, low); float head = kind < 1.5 ? 0.62 : piers > 0.5 ? 0.35 : bands > 0.5 ? 0.25 : curtain > 0.5 ? 0.06 : 0.55; head = mix(head, 1.1, low);
	float half_ = bw * 0.5 - pier; float bend = arch * low; float rise = bend * (half_ - sqrt(max(half_ * half_ - x * x, 0.0))); float open_ = slab(x, -half_, half_, px.x) * slab(up + rise, sill, top - head, px.y) * has; if (eyes > 0.5) { float d = length(vec2(x, up - top * 0.5)); open_ = has * smoothstep(0.95 + px.x, 0.95 - px.x, d); }
	// The wall: blocks, dirt under the sills, the band over the foot and the cornice
	vec3 stone = own.rgb * (0.74 + 0.30 * n + 0.18 * fine); float block = 1.0 - slab(fract(p.y / 0.62), 0.03, 0.97, px.y / 0.62); stone *= 1.0 - 0.20 * block * (1.0 - smoothstep(0.1, 0.5, px.y)) * (1.0 - curtain);
	stone *= 1.0 - 0.28 * slab(up, sill - 0.55, sill - 0.04, px.y) * smoothstep(0.35, 0.65, n) * (1.0 - low) * step(kind, 1.5); float between = (1.0 - low) * piers * slab(x, -half_, half_, px.x); stone *= 1.0 - 0.34 * between; stone = mix(stone, own.rgb * 0.95 + 0.04, slab(up, sill - 0.16, sill, px.y) * 0.55 * (1.0 - low) * (1.0 - curtain));
	vec3 metal = own.rgb * (0.82 + 0.3 * fine); vec3 panel = own.rgb * (seed > 0.5 ? 0.80 : 0.42) * (0.9 + 0.2 * n); vec3 c = mix(stone, mix(panel, metal, 1.0 - slab(x, -half_, half_, px.x) * slab(up, 0.10, top, px.y)), curtain * (1.0 - low)); c = mix(c, own.rgb * 0.55 * (0.8 + 0.4 * fine), curtain * low); c *= 1.0 - 0.40 * smoothstep(1.2, 0.0, p.y + n * 0.6 - 0.3) * (1.0 - open_);
	float lip = slab(p.y, h - cap, h, px.y) + low * slab(p.y, foot - 0.45, foot, px.y); c = mix(c, own.rgb * 1.02 + 0.02, min(lip, 1.0) * 0.8 * (1.0 - curtain)); c *= 1.0 - 0.45 * smoothstep(0.9, 0.0, h - cap - p.y) * step(p.y, h - cap) * (1.0 - curtain) - 0.35 * smoothstep(0.6, 0.0, foot - 0.45 - p.y) * step(p.y, foot - 0.45) * (1.0 - curtain) * low;
	float blue = curtain * smoothstep(1.3, 1.8, own.b / max(own.r, 0.01)); float r = mix(0.85, 0.42, curtain); vec3 lightup = vec3(0.0); float glass = 0.0;
	if (open_ > 0.001) {
		vec3 frame = kind < 1.5 ? vec3(0.09, 0.085, 0.08) : curtain > 0.5 && low < 0.5 ? metal : vec3(0.045, 0.047, 0.05); float bars = max(1.0 - slab(x, -half_ + 0.07, half_ - 0.07, px.x), 1.0 - slab(up + rise, sill + 0.07, top - head - 0.07, px.y)); float cut = low > 0.5 ? half_ * 0.5 : bands > 0.5 || piers > 0.5 ? 0.0 : 99.0; bars = max(bars, 1.0 - smoothstep(0.04, 0.04 + px.x, abs(abs(x) - cut)));
		bars = max(bars, (step(kind, 2.5) * (1.0 - low)) * (1.0 - smoothstep(0.03, 0.03 + px.y, abs(up - (sill + top - head) * 0.5)))); bars = max(bars, low * (1.0 - smoothstep(0.05, 0.05 + px.y, abs(up - (foot > 6.0 ? 5.0 : 3.1))))); bars *= (1.0 - 0.6 * smoothstep(0.3, 1.2, px.x)) * (1.0 - eyes) * (1.0 - park * (1.0 - low));
		vec3 l = -normalize(eye); vec2 q = vec2(x, up) + l.xy * min(5.0 / max(-l.z, 0.05), 7.0); float who = hash(vec2(bay * 3.1 + seed * 17.0, at)); float blind = step(mix(top - head, sill, hash(vec2(bay + 7.0, at + seed * 31.0)) * 0.7), up) * step(0.45, who) * (1.0 - low) * step(kind, 2.5);
		vec3 room = mix(vec3(0.05, 0.05, 0.05), vec3(0.09, 0.08, 0.065), who) * (0.6 + 0.6 * texture(noise, q * 0.09 + who).r); vec3 g = mix(room, vec3(0.34, 0.33, 0.30), blind * 0.6); g = mix(g, vec3(0.030, 0.045, 0.055), max(curtain, bands) * 0.7 * (1.0 - low)); g = mix(g, own.rgb * vec3(0.48, 1.06, 1.38) * (0.75 + 0.5 * who), blue * (1.0 - low));      // Blue glass stays blue, also in the evening sunwhatever the sky behind you is like
		 g = mix(g, vec3(0.02), park * (1.0 - low));
		float lamp = low > 0.5 ? 1.0 : step(0.62, who); lightup = (room + vec3(1.0, 0.80, 0.52) * mix(0.05, 0.16, low)) * lamp * (0.35 + 2.2 * night) * open_ * (1.0 - bars) * (1.0 - blind * 0.5);
		c = mix(c, mix(g, frame, bars), open_); glass = open_ * (1.0 - bars) * (1.0 - park * (1.0 - low)); r = mix(r, 0.07, glass);
	}
	c *= 1.0 - 0.40 * open_ * smoothstep(0.5, 0.0, top - head - up) * (1.0 - curtain);
	if (kind > 5.5) {      // Long right-angled triangles, turned this way and that, in big plates of one material each
		vec2 g = p / vec2(3.6, 1.8); vec2 cell = floor(g); vec2 f = fract(g); f.x = hash(cell + 3.0) > 0.5 ? 1.0 - f.x : f.x; float side = step(f.x, f.y); vec2 a = side > 0.5 ? vec2(f.x, 1.0 - f.y) : vec2(1.0 - f.x, f.y); vec2 pg = px / vec2(3.6, 1.8); float e = min(min(a.x, a.y), abs(f.x - f.y) * 0.7); float seam = 1.0 - smoothstep(0.012, 0.012 + (pg.x + pg.y) * 0.8, e); seam *= 1.0 - 0.75 * smoothstep(0.06, 0.4, pg.x + pg.y);
		vec2 b = p / vec2(14.4, 7.2); vec2 bc = floor(b); vec2 bf = fract(b); bf.x = hash(bc + 11.0) > 0.5 ? 1.0 - bf.x : bf.x; float plate = hash(bc * 1.7 + step(bf.x, bf.y) * 5.0 + seed * 9.0); float one = hash(cell * 1.3 + side * 7.0 + seed); plate = one > 0.86 ? fract(plate + 0.37) : plate;
		vec3 m = plate < 0.42 ? own.rgb : plate < 0.78 ? vec3(0.20, 0.205, 0.21) : vec3(0.035, 0.050, 0.058); glass = step(0.78, plate) * (1.0 - seam); c = mix(m * (0.78 + 0.40 * one) * (0.88 + 0.24 * fine), vec3(0.055), seam * 0.85); r = plate < 0.42 ? 0.8 : plate < 0.78 ? 0.5 : 0.1; lightup = glass * step(0.6, one) * vec3(1.0, 0.8, 0.5) * 0.35 * night;
	}
	c *= mix(vec3(1.0), vec3(0.55, 1.05, 1.32), blue * (1.0 - open_));
	ALBEDO = c; ROUGHNESS = r; EMISSION = lightup * (1.0 - blue * (1.0 - night)); SPECULAR = mix(0.3, 0.8 - 0.45 * blue, glass); NORMAL_MAP = vec3(vec2(0.5) + (texture(noise, p * 0.8).rg - 0.5) * 0.22 * (1.0 - glass), 1.0); NORMAL_MAP_DEPTH = 0.5;
}
