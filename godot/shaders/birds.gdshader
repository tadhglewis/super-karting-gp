shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
// Birds that circle over the trees and beat their wings now and then. INSTANCE_CUSTOM: phase, circle, height, speed. UV.x: out along the wing
void vertex() {
	vec4 k = INSTANCE_CUSTOM; float t = TIME * mix(0.055, 0.10, k.w) + k.x * 6.2832; float r = mix(28.0, 120.0, k.y); vec3 mid = vec3(-80.0 + 60.0 * sin(k.y * 30.0), 0.0, -60.0 + 50.0 * cos(k.y * 23.0));
	vec3 at = mid + vec3(cos(t) * r, mix(18.0, 42.0, k.z) + 2.5 * sin(t * 3.0 + k.x * 9.0), sin(t) * r * 0.75); vec3 go = normalize(vec3(-sin(t), 0.0, cos(t) * 0.75)); vec3 side = normalize(cross(go, vec3(0.0, 1.0, 0.0))); vec3 up = normalize(vec3(0.0, 1.0, 0.0) - 0.35 * side * 0.8);
	float beat = sin(TIME * 11.0 + k.x * 60.0) * smoothstep(-0.2, 0.5, sin(TIME * 0.8 + k.x * 25.0)); float lift = UV.x * (0.12 + 0.55 * beat) + max(UV.x - 0.5, 0.0) * (-0.25 - 0.3 * beat); side = normalize(side);
	vec3 w = at + (go * VERTEX.z + side * VERTEX.x + up * (VERTEX.y + lift * 0.45)) * 1.25; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() { ALBEDO = vec3(0.045, 0.042, 0.045); }
