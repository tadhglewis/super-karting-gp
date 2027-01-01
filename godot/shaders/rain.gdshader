shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never, fog_disabled;
// Rain in front of whoever looks: some drops close by, and most of them further off, which together read as a veil. All are short, soft and faint, and there are many: a few long hard ones look like scratches on the screen. INSTANCE_CUSTOM: a place in a box that comes along, and a die
#include "res://shaders/day.gdshaderinc"
uniform vec3 going = vec3(0.0);      // How fast the camera moves
varying vec2 q; varying float thin;
const vec3 FALL = vec3(1.3, -8.2, 0.6); const float OPEN = 0.0100;      // How long the shutter is open, in seconds
void vertex() {
	vec4 k = INSTANCE_CUSTOM; float off = step(0.36, fract(k.w * 7.0)); vec3 room = mix(vec3(8.0, 5.5, 8.0), vec3(17.0, 9.0, 17.0), off); vec3 fall = FALL * (0.82 + 0.36 * fract(k.w * 23.0));
	vec3 from = CAMERA_POSITION_WORLD - INV_VIEW_MATRIX[2].xyz * room.x * 0.40 - room * 0.5; vec3 at = from + mod(k.xyz * room + fall * rain_clock - from, room);      // The box lies ahead, where somebody looks
	vec3 to = at - CAMERA_POSITION_WORLD; float d = length(to); to /= d; vec3 way = fall - going; way -= to * dot(way, to); float long_ = length(way); vec3 up = way / max(long_, 0.01); vec3 side = cross(up, to); float pixel = d * 2.0 / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]));
	float fat = mix(0.0022, 0.0085, off) * (0.7 + 0.7 * fract(k.w * 131.0)); float wide = max(fat, pixel * 1.1); float tall = clamp(long_ * OPEN * 0.5, max(wide * 1.6, d * 0.0055), d * 0.019);      // Further off they are a little fatter than real ones, or nobody would see them
	float here = step(fract(k.w * 61.0), sky_wet.z * 1.1 - 0.02) * mix(smoothstep(0.9, 1.7, d) * smoothstep(4.6, 3.0, d), smoothstep(3.0, 4.6, d) * smoothstep(12.0, 7.0, d), off);
	q = UV * 2.0 - 1.0; thin = min(fat / wide, 1.0) * here * (0.45 + 0.55 * fract(k.w * 311.0)); POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at + (up * tall * q.y + side * wide * q.x) * step(0.004, here), 1.0);
}
void fragment() { float e = max(1.0 - q.x * q.x, 0.0) * max(1.0 - q.y * q.y, 0.0); ALBEDO = vec3(0.84, 0.88, 0.94) * max(daylight, vec3(0.44)); ALPHA = e * 0.74 * thin; }
