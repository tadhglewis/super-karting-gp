shader_type spatial;
// The front of a tall building, drawn by numbers: stone or terracotta with wide windows between piers, brick, or a wall of glass. UV: metres along the wall and up. UV2: how wide and high the wall is. COLOR: the stone, and in its alpha a number of its own: above 0.72 a wall of glass
#include "res://shaders/town.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 eye; varying flat vec4 own; varying flat vec2 size;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float slab(float x, float a, float b, float f) { return smoothstep(a - f, a + f, x) * smoothstep(b + f, b - f, x); }
void vertex() { vec3 v = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX; vec3 b = cross(NORMAL, vec3(0.0, 1.0, 0.0)); eye = vec3(-dot(v, b), v.y, dot(v, NORMAL)); own = COLOR; size = UV2; }
void fragment() {
	vec2 p = UV; vec2 px = fwidth(p) + 1e-4; float seed = own.a; float w = size.x; float h = size.y; float n = texture(noise, p * 0.05 + seed * 7.0).r; float fine = texture(noise, p * 0.6 + seed * 3.0).g; float curtain = step(0.72, seed);
	// A shop floor of 5.2 m, then floors of about 3.8 m
	float floors = max(1.0, floor((h - 5.8) / 3.8 + 0.5)); float fh = max((h - 5.8) / floors, 2.0); float shop = step(p.y, 5.2) * step(6.0, h); float at = shop > 0.5 ? -1.0 : floor((p.y - 5.2) / fh); float up = shop > 0.5 ? p.y : p.y - 5.2 - at * fh; float top = shop > 0.5 ? 5.2 : fh;
	float want = mix(mix(4.6, 6.2, hash(vec2(seed, 5.0))), 1.55, curtain); want = mix(want, 5.4, shop); float bays = max(1.0, floor(w / want + 0.5)); float bw = w / bays; float bay = floor(p.x / bw); float x = (fract(p.x / bw) - 0.5) * bw; float has = step(2.2, w) * step(p.y, h - 0.9);
	float pier = mix(mix(0.42, 0.75, hash(vec2(seed, 9.0))), 0.05, curtain); pier = mix(pier, 0.45, shop); float sill = mix(0.95, 0.85 * curtain, curtain); sill = mix(sill, 0.55, shop); float head = mix(0.42, 0.10, curtain); head = mix(head, 1.15, shop);
	float open_ = slab(x, -bw * 0.5 + pier, bw * 0.5 - pier, px.x) * slab(up, sill, top - head, px.y) * has;
	vec3 stone = own.rgb * (0.70 + 0.35 * n + 0.18 * fine); float block = 1.0 - slab(fract(p.y / 0.62), 0.03, 0.97, px.y / 0.62); stone *= 1.0 - 0.22 * block * (1.0 - smoothstep(0.1, 0.5, px.y));
	stone *= 1.0 - 0.30 * slab(up, sill - 0.50, sill - 0.04, px.y) * smoothstep(0.35, 0.65, n) * (1.0 - shop); stone = mix(stone, own.rgb * 0.95 + 0.04, slab(up, sill - 0.14, sill, px.y) * 0.6 * (1.0 - shop)); vec3 metal = mix(vec3(0.05, 0.055, 0.06), own.rgb * 0.5, 0.35); vec3 c = mix(stone, metal * (0.8 + 0.4 * fine), curtain * (1.0 - shop)); c *= 1.0 - 0.45 * smoothstep(1.2, 0.0, p.y + n * 0.6 - 0.3) * (1.0 - open_);
	c = mix(c, own.rgb * 0.8, step(h - 0.9, p.y) * (1.0 - curtain)); float r = mix(0.85, 0.45, curtain); vec3 lightup = vec3(0.0); float glass = 0.0;
	if (open_ > 0.001) {
		float mid = bw * 0.5 - pier; float cut = mix(mid * 0.46, 99.0, curtain); float bars = max(1.0 - smoothstep(0.045, 0.045 + px.x, abs(abs(x) - cut)), 1.0 - slab(x, -mid + 0.07, mid - 0.07, px.x)); bars = max(bars, 1.0 - slab(up, sill + 0.07, top - head - 0.07, px.y)); bars = max(bars, (1.0 - curtain) * (1.0 - shop) * step(cut, abs(x)) * (1.0 - smoothstep(0.03, 0.03 + px.y, abs(up - (sill + top - head) * 0.5))));
		bars *= 1.0 - 0.6 * smoothstep(0.3, 1.2, px.x); vec3 l = -normalize(eye); vec2 q = vec2(x, up) + l.xy * min(5.0 / max(-l.z, 0.05), 7.0); float who = hash(vec2(bay * 3.1 + seed * 17.0, at)); float blind = step(up, top) * step(mix(top - head, sill, hash(vec2(bay + 7.0, at + seed * 31.0)) * 0.7), up) * step(0.45, who) * (1.0 - shop);
		vec3 room = mix(vec3(0.05, 0.05, 0.05), vec3(0.09, 0.08, 0.065), who) * (0.6 + 0.6 * texture(noise, q * 0.09 + who).r); vec3 g = mix(room, vec3(0.34, 0.33, 0.30), blind * 0.6 * (1.0 - curtain)); g = mix(g, vec3(0.030, 0.045, 0.055), curtain * 0.7 * (1.0 - shop));
		float lamp = shop > 0.5 ? 1.0 : step(0.62, who); lightup = (room + vec3(1.0, 0.80, 0.52) * mix(0.05, 0.16, shop)) * lamp * (0.35 + 2.2 * night) * open_ * (1.0 - bars) * (1.0 - blind * 0.5);
		c = mix(c, mix(g, metal, bars), open_); glass = open_ * (1.0 - bars); r = mix(r, 0.07, glass);
	}
	c *= 1.0 - 0.40 * open_ * smoothstep(0.5, 0.0, top - head - up) * (1.0 - curtain);
	ALBEDO = c; ROUGHNESS = r; EMISSION = lightup; SPECULAR = mix(0.3, 0.8, glass); NORMAL_MAP = vec3(vec2(0.5) + (texture(noise, p * 0.8).rg - 0.5) * 0.22 * (1.0 - glass), 1.0); NORMAL_MAP_DEPTH = 0.5;
}
