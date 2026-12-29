shader_type spatial;
// Glass with a room behind it. UV: metres in the window. COLOR: two numbers of its own, and its height over 4
#include "res://shaders/day.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 eye; varying flat vec2 own;
void vertex() { vec3 v = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX; vec3 b = cross(NORMAL, vec3(0.0, 1.0, 0.0)); eye = vec3(-dot(v, b), v.y, dot(v, NORMAL)); own = COLOR.rg; }
void fragment() {
	// Follow the look into a room 4 m wide, 2.9 m high and 4.5 m deep
	vec3 r = -normalize(eye); r.x = abs(r.x) < 1e-4 ? 1e-4 : r.x; r.y = abs(r.y) < 1e-4 ? 1e-4 : r.y; vec3 room = vec3(4.0, 2.9, 4.5); vec3 o = vec3(mod(UV.x + own.x * 4.0, 4.0), clamp(UV.y + 0.95, 0.0, 2.88), 0.0);
	vec3 t = vec3(((r.x > 0.0 ? room.x : 0.0) - o.x) / r.x, ((r.y > 0.0 ? room.y : 0.0) - o.y) / r.y, room.z / max(-r.z, 1e-3)); float k = min(t.x, min(t.y, t.z)); vec3 h = o + r * k; float deep = clamp(-h.z / room.z, 0.0, 1.0);
	vec3 wall = mix(vec3(0.34, 0.31, 0.27), vec3(0.26, 0.29, 0.32), step(0.5, own.y)); vec3 c = wall; float lit = step(0.35, own.x);
	if (k == t.y) c = r.y > 0.0 ? wall * 1.3 : vec3(0.13, 0.11, 0.09);
	else if (h.y < 0.95) c *= 0.55;      // Desks and cupboards along the walls
	else { vec2 q = vec2(k == t.z ? h.x : h.z + 20.0, h.y) / vec2(0.62, 0.45); vec2 f = fract(q); float pic = step(0.12, f.x) * step(f.x, 0.88) * step(0.14, f.y) * step(f.y, 0.86) * step(0.62, fract(sin(dot(floor(q), vec2(12.98, 78.23)) + own.y * 40.0) * 43758.5)); c = mix(c, 0.5 * fract(sin(floor(q.x) * vec3(3.1, 7.7, 5.3) + own.x * 9.0) * 91.7), pic * 0.8); }
	vec3 light = c * (0.05 + 0.10 * (1.0 - deep)) ; light += c * lit * vec3(1.0, 0.82, 0.58) * 0.42;
	if (k == t.y && r.y > 0.0) { vec2 q = abs(vec2(mod(h.x, 2.0) - 1.0, mod(-h.z, 1.5) - 0.75)); light += lit * step(q.x, 0.55) * step(q.y, 0.09) * vec3(1.0, 0.88, 0.68) * 1.6; }
	float blind = own.y > 0.55 ? smoothstep(0.0, 0.02, UV.y - COLOR.b * 4.0 * (1.35 - own.y)) : 0.0; light = mix(light, vec3(0.34, 0.32, 0.28) * (0.35 + 0.35 * smoothstep(0.2, 0.8, abs(fract(UV.y * 22.0) - 0.5) * 2.0)), blind * 0.9);
	float grime = texture(noise, UV * 0.4 + own).r; ALBEDO = vec3(0.02) + vec3(0.05, 0.045, 0.035) * smoothstep(0.5, 0.9, grime); EMISSION = mix(light * 0.75, light * (0.10 + 0.75 * lit), sky_day.y); ROUGHNESS = 0.05 + 0.10 * grime; SPECULAR = 0.75;
	NORMAL_MAP = vec3(0.5 + (texture(noise, UV * 0.11 + own).rg - 0.5) * 0.035, 1.0); NORMAL_MAP_DEPTH = 1.0;
}
