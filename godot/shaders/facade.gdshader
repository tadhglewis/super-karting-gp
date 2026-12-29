shader_type spatial;
// The front of an old town house, drawn by numbers: plaster or brick, tall openings with shutters on every floor, a cornice. UV: metres along the wall and up. UV2: how wide and high the wall is. COLOR: the plaster, and in its alpha a number of its own, above 0.8 for brick
#include "res://shaders/town.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 eye; varying flat vec4 own; varying flat vec2 size;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float slab(float x, float a, float b, float f) { return smoothstep(a - f, a + f, x) * smoothstep(b + f, b - f, x); }
void vertex() { vec3 v = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX; vec3 b = cross(NORMAL, vec3(0.0, 1.0, 0.0)); eye = vec3(-dot(v, b), v.y, dot(v, NORMAL)); own = COLOR; size = UV2; }
void fragment() {
	vec2 p = UV; vec2 px = fwidth(p) + 1e-4; float seed = own.a; float h = size.y; float w = size.x; vec3 n = texture(noise, p * 0.05 + seed * 7.0).rgb; vec3 fine = texture(noise, p * 0.55 + seed * 3.0).rgb;
	// As tools/city.py counts them: a ground floor of 4.1 m and floors of 3.7 m above, all stretched by the same bit
	float floors = max(1.0, floor((h - 4.7) / 3.7 + 0.5) + 1.0); float k = (h - 0.6) / (4.1 + 3.7 * (floors - 1.0)); float y = p.y / k; float at = y < 4.1 ? 0.0 : floor((y - 4.1) / 3.7) + 1.0; float up = at < 0.5 ? y : y - 4.1 - 3.7 * (at - 1.0);
	float bays = max(1.0, floor(w / 2.55 + 0.5)); float bw = w / bays; float bay = floor(p.x / bw); float x = (fract(p.x / bw) - 0.5) * bw; float has = step(1.9, w) * step(at, floors - 0.5) * step(4.0, h);
	float tall = at < 0.5 ? 2.95 : 2.55; float low = at < 0.5 ? 0.18 : 0.22; float shop = at < 0.5 ? step(0.62, hash(vec2(seed * 91.0, 3.0))) : 0.0; float half_ = mix(0.52, bw * 0.40, shop);
	vec3 c = own.rgb; float r = 0.9;
	// Plaster that has come off here and there, or brick with pale joints
	vec2 q = p / vec2(0.215, 0.075); q.x += 0.5 * mod(floor(q.y), 2.0); vec2 f = fract(q); vec2 fw = px / vec2(0.215, 0.075); float see = 1.0 - smoothstep(0.35, 0.9, max(fw.x, fw.y)); float joint = 1.0 - slab(f.x, 0.05, 0.95, fw.x * 0.5) * slab(f.y, 0.12, 0.88, fw.y * 0.5); vec3 brick = vec3(0.33, 0.165, 0.12) * (0.72 + 0.6 * hash(floor(q))) * mix(1.0, 1.0, see); brick = mix(brick, vec3(0.46, 0.42, 0.36), mix(0.22, joint * 0.85, see));
	float bare = seed > 0.8 ? 1.0 : smoothstep(0.72, 0.76, n.g * 0.7 + fine.r * 0.3 + 0.10 * smoothstep(1.5, 0.0, p.y)); c = mix(c * (0.80 + 0.35 * fine.g), seed > 0.8 ? brick * (0.75 + 0.8 * dot(own.rgb, vec3(0.33))) : brick, bare);
	c *= 0.72 + 0.45 * n.r; c = mix(c, c * vec3(0.52, 0.50, 0.44), smoothstep(0.9, 0.0, p.y + n.b * 0.8 - 0.4) * 0.7); c *= 1.0 - 0.35 * smoothstep(0.6, 0.0, h - p.y - 0.35 + (n.b - 0.5)) ;
	// The band between two floors
	float band = at > 0.5 ? slab(up, -0.02, 0.16, px.y) : 0.0; c = mix(c, own.rgb * 0.95 + 0.05, band * 0.7);
	vec3 paint = seed < 0.18 ? vec3(0.020, 0.075, 0.055) : seed < 0.36 ? vec3(0.030, 0.095, 0.11) : seed < 0.52 ? vec3(0.13, 0.022, 0.020) : seed < 0.68 ? vec3(0.018, 0.02, 0.024) : seed < 0.84 ? vec3(0.045, 0.11, 0.05) : vec3(0.05, 0.065, 0.11);
	float open_ = slab(abs(x), -1.0, half_, px.x) * slab(up, low, low + tall, px.y) * has; float frame = slab(abs(x), -1.0, half_ + 0.13, px.x) * slab(up, low - 0.10, low + tall + 0.16, px.y) * has; c = mix(c, vec3(0.62, 0.60, 0.54), frame * 0.85);
	// Shutters: beside the opening, or now and then closed over it
	float shut_ = step(0.80, hash(vec2(bay + seed * 53.0, at + 1.0))) * (1.0 - shop); float leaf = max(slab(abs(x), half_ + 0.05, half_ + 0.57, px.x) * step(0.4, bw * 0.5 - half_ - 0.05), shut_ * slab(abs(x), 0.012, half_, px.x)) * slab(up, low, low + tall, px.y) * has * (1.0 - shop);
	float lv = fract(up * 14.0); float ls = 1.0 - smoothstep(0.3, 0.9, px.y * 14.0); float rail = 1.0 - slab(fract((up - low) / tall * 2.0), 0.05, 0.95, px.y); vec3 lc = paint * mix(0.85, 0.55 + 0.75 * lv, ls * (1.0 - rail)) * (0.8 + 0.5 * fine.b); c = mix(c, lc, leaf); r = mix(r, 0.55, leaf);
	vec3 nrm = vec3(0.5, 0.5, 1.0); float glass = open_ * (1.0 - shut_); vec3 lightup = vec3(0.0);
	if (glass > 0.001) {
		// French doors: two leaves of small panes, a panel at the foot, and a room behind them
		float bars = max(1.0 - smoothstep(0.022, 0.022 + px.x, abs(abs(x) - half_ * 0.5) * 1.0), 1.0 - smoothstep(0.035, 0.035 + px.x, abs(x))); bars = max(bars, 1.0 - slab(fract((up - low) / 0.52), 0.045, 0.955, px.y / 0.52)); bars = max(bars, 1.0 - slab(abs(x), -1.0, half_ - 0.05, px.x)); bars = max(bars, step(up, low + 0.62) * (1.0 - shop)); 
		vec3 l = -normalize(eye); float deep = 3.6; vec2 h2 = vec2(x, up) + l.xy * min(deep / max(-l.z, 0.05), 5.0); float back = hash(vec2(bay * 3.1 + seed * 17.0, at)); vec3 room = mix(vec3(0.10, 0.075, 0.05), vec3(0.05, 0.05, 0.055), back) * (0.6 + 0.5 * texture(noise, h2 * 0.13 + back).r);
		float on = max(step(0.55, back), shop); float lamp = exp(-dot(h2 - vec2(0.0, 2.5), h2 - vec2(0.0, 2.5)) * 0.35); lightup = (room * 1.4 + vec3(1.0, 0.62, 0.28) * 0.20 * lamp) * on * (0.55 + 1.9 * night);
		vec3 g = room * 0.4; c = mix(c, mix(g, paint * (0.8 + 0.4 * fine.r), bars), glass); r = mix(r, mix(0.06, 0.5, bars), glass); lightup *= glass * (1.0 - bars); SPECULAR = mix(0.35, 0.75, glass * (1.0 - bars));
	} else SPECULAR = 0.3;
	// A little shade at the edge of every opening, and under the eaves
	float shade_ = frame * (1.0 - open_) * smoothstep(low + tall - 0.1, low + tall + 0.2, up) + open_ * smoothstep(0.35, 0.0, low + tall - up) * 0.6; c *= 1.0 - 0.45 * shade_;
	nrm.xy = vec2(0.5) + (texture(noise, p * 0.9).rg - 0.5) * 0.25 * (1.0 - glass); 
	ALBEDO = c; ROUGHNESS = r; EMISSION = lightup; NORMAL_MAP = nrm; NORMAL_MAP_DEPTH = 0.6;
}
