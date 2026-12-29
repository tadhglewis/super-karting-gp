shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
// Seeds, dust and a few leaves that drift through the low sun around you. INSTANCE_CUSTOM: a place in a box that comes along, and what it is
#include "res://shaders/day.gdshaderinc"
uniform vec3 sun_at = vec3(0.0, 1.0, 0.0);
varying flat float leaf; varying float shine; varying vec2 q; varying flat vec3 own;
const vec3 ROOM = vec3(26.0, 5.0, 26.0);
void vertex() {
	vec4 k = INSTANCE_CUSTOM; leaf = step(0.80, k.w); vec3 wind = vec3(0.75, mix(-0.03, -0.22, leaf), 0.42) * mix(1.0, 1.9, leaf) * TIME;
	vec3 sway = vec3(sin(TIME * 0.9 + k.x * 40.0), 0.35 * sin(TIME * 1.3 + k.y * 50.0), cos(TIME * 0.7 + k.z * 45.0)) * mix(0.25, 0.5, leaf);
	vec3 at = CAMERA_POSITION_WORLD + mod(k.xyz * ROOM + wind + sway - CAMERA_POSITION_WORLD, ROOM) - vec3(13.0, 1.6, 13.0); vec3 to = at - CAMERA_POSITION_WORLD; float d = length(to);
	q = UV * 2.0 - 1.0; float size = (1.0 - sky_wet.w) * mix(0.0045 + 0.006 * fract(k.x * 17.0), 0.030, leaf) * smoothstep(0.7, 1.6, d); float t = TIME * (2.0 + 3.0 * k.y) + k.z * 30.0;
	vec3 a = mix(INV_VIEW_MATRIX[0].xyz, vec3(cos(t), sin(t * 0.7), 0.0), leaf); vec3 b = mix(INV_VIEW_MATRIX[1].xyz, normalize(vec3(-sin(t) * 0.4, cos(t * 0.7), sin(t))), leaf);
	vec3 w = at + (a * q.x + b * q.y) * size; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
	shine = pow(max(dot(normalize(to), sun_at), 0.0), 3.0) * smoothstep(13.0, 7.0, d); own = mix(vec3(0.33, 0.15, 0.03), vec3(0.34, 0.27, 0.05), fract(k.y * 9.0));
}
void fragment() {
	float r = length(q); float dot_ = smoothstep(1.0, 0.1, r) * (0.10 + 0.75 * shine); float shape = step(abs(q.x), 0.62 * (1.0 - q.y * q.y));
	ALBEDO = mix(vec3(1.5, 1.2, 0.8), own * (0.8 + 1.4 * shine), leaf) * daylight; ALPHA = mix(dot_, shape, leaf);
}
