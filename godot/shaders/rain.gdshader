shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never, fog_disabled;
// Drops that fall around whoever looks, drawn as long as they are blurred. INSTANCE_CUSTOM: a place in a box that comes along
#include "res://shaders/day.gdshaderinc"
uniform vec3 going = vec3(0.0);      // How fast the camera moves
uniform float held = -1.0;           // The time in a replay, so that drops go slowly with it, stand still with it, and stay in a photo
varying vec2 q; varying float thin;
const vec3 ROOM = vec3(11.0, 7.0, 11.0); const vec3 FALL = vec3(1.6, -8.6, 0.7);
void vertex() {
	vec4 k = INSTANCE_CUSTOM; vec3 fall = FALL * (0.86 + 0.28 * k.w); vec3 at = CAMERA_POSITION_WORLD + mod(k.xyz * ROOM + fall * (held < 0.0 ? TIME : held) - CAMERA_POSITION_WORLD, ROOM) - ROOM * vec3(0.5, 0.42, 0.5);
	vec3 way = (fall - going) * 0.022; vec3 to = at - CAMERA_POSITION_WORLD; float d = length(to); vec3 side = normalize(cross(way, to)); float pixel = d * 2.0 / (VIEWPORT_SIZE.y * PROJECTION_MATRIX[1][1]); float wide = max(0.0021, pixel * 1.2); thin = 0.0021 / wide;
	q = UV * 2.0 - 1.0; float here = step(fract(k.w * 61.0), sky_wet.z * 1.05 - 0.02) * smoothstep(0.35, 1.0, d) * smoothstep(5.4, 3.6, d);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at + (way * q.y * 0.5 + side * wide * q.x) * here, 1.0); thin *= here;
}
void fragment() { ALBEDO = vec3(0.86, 0.90, 0.96) * max(daylight, vec3(0.55)); ALPHA = (1.0 - q.x * q.x) * (1.0 - q.y * q.y) * clamp(0.42 + thin * 0.50, 0.0, 0.8) * step(0.001, thin); }
