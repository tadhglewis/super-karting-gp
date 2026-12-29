shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, depth_draw_never, shadows_disabled;
// One piece of a tyre mark. The instance's matrix holds: how wide it is at the start and at the end, the way from start to end, and where it starts.
// So pieces share their edges and make one ribbon. COLOR: how dark at the start and the end, how muddy, a number of its own. CUSTOM: metres along at the start and the end.
#include "res://shaders/day.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec4 k; varying vec2 at; varying float far;
void vertex() {
	float z = VERTEX.z; vec3 side = mix(MODEL_MATRIX[0].xyz, MODEL_MATRIX[1].xyz, z);
	vec3 w = MODEL_MATRIX[3].xyz + MODEL_MATRIX[2].xyz * z + side * VERTEX.x;
	vec3 v = (VIEW_MATRIX * vec4(w, 1.0)).xyz; far = length(v); VERTEX = v * 0.9975; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	k = vec4(mix(COLOR.r, COLOR.g, z), COLOR.b, COLOR.a, 0.0); at = vec2(VERTEX.x, 0.0) * 0.0 + vec2((UV.x - 0.5) * 2.0, mix(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.y, z));
}
void fragment() {
	float x = abs(at.x); float streak = texture(noise, vec2(at.x * 0.33 + k.b * 7.0, at.y * 0.012)).g; float fine = texture(noise, vec2(at.x * 0.9 + k.b * 3.0, at.y * 0.35)).b;
	float a = k.r * (1.0 - smoothstep(0.80, 1.0, x)) * (0.72 + 0.28 * smoothstep(0.35, 0.85, x)) * mix(0.35 + 1.15 * streak, 1.0, smoothstep(8.0, 40.0, far) * 0.7) * (0.70 + 0.6 * fine);
	ALBEDO = mix(vec3(0.010, 0.010, 0.011), vec3(0.120, 0.094, 0.060), k.g); ALBEDO *= daylight; ALPHA = clamp(a, 0.0, 0.93) * (1.0 - 0.8 * smoothstep(0.1, 0.6, sky_wet.y)) * (1.0 - smoothstep(90.0, 150.0, far));
}
