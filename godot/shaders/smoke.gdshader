shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, depth_draw_never, shadows_disabled;
// Smoke, dust and small bits. INSTANCE_CUSTOM: age 0 to 1, a number of its own, soft (0), a chip (1) or a glowing spark (2), height above the road over the size.
#include "res://shaders/day.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_way = vec3(0.4, 0.7, 0.3);
varying vec4 c; varying vec4 q; varying vec3 up; varying float near; varying vec3 sun_v; varying float face;
void vertex() {
	vec3 m = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz; float s = length(MODEL_MATRIX[0].xyz); near = smoothstep(0.35, 1.4, -m.z) ; float t = INSTANCE_CUSTOM.y * 6.283 + INSTANCE_CUSTOM.x * (INSTANCE_CUSTOM.y - 0.5) * 1.6;
	vec2 p = VERTEX.xy; vec2 p0 = p; float tumble = 1.0;
	if (INSTANCE_CUSTOM.z > 0.5) { float a = t + INSTANCE_CUSTOM.x * (14.0 + 20.0 * INSTANCE_CUSTOM.y); tumble = cos(a * 1.7); p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * (p * vec2(1.0, 0.18 + 0.72 * abs(tumble))); }
	VERTEX = m + vec3(p * s, 0.0); face = tumble;
	if (INSTANCE_CUSTOM.z > 1.5) {      // Along the way it flies, never thinner than most of a pixel
		vec3 w = (VIEW_MATRIX * vec4(MODEL_MATRIX[0].xyz, 0.0)).xyz; vec3 out_ = normalize(cross(w, m)); float wide = max(length(MODEL_MATRIX[1].xyz), -m.z * 2.0 / (VIEWPORT_SIZE.y * PROJECTION_MATRIX[1][1])); VERTEX = m + w * p0.x + out_ * wide * p0.y * 2.0; }
 c = COLOR; q = INSTANCE_CUSTOM; up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; sun_v = normalize((VIEW_MATRIX * vec4(sun_way, 0.0)).xyz);
}
void fragment() {
	if (q.z > 1.5) {      // White hot, then yellow, orange and a dull red, and it is gone
		float a = q.x; vec3 heat = mix(mix(vec3(1.0, 0.43, 0.05), vec3(1.0, 0.24, 0.015), smoothstep(0.0, 0.35, a)), vec3(0.75, 0.14, 0.02), smoothstep(0.35, 1.0, a));
		float across = 1.0 - abs(UV.y - 0.5) * 2.0; ALBEDO = heat * 1.7; ALPHA = smoothstep(0.0, 0.35, across) * smoothstep(0.0, 0.45, UV.x) * smoothstep(1.0, 0.92, UV.x) * (1.0 - a * a);
	} else if (q.z > 0.5) {      // A chip of plastic or rubber with a broken edge, one side in the light and the other not
		vec2 p = UV - 0.5; float a = atan(p.y, p.x); float r = 0.34 + 0.09 * sin(a * 2.0 + q.y * 40.0) + 0.06 * sin(a * 5.0 + q.y * 91.0); if (length(p) > r) discard;
		ALBEDO = c.rgb * (vec3(0.30, 0.34, 0.40) + vec3(0.80, 0.74, 0.62) * max(face, 0.0)) + vec3(0.30) * pow(max(face, 0.0), 24.0); ALPHA = c.a * smoothstep(1.0, 0.85, q.x); ALBEDO *= daylight;
	}
	else {
		vec2 p = (UV - 0.5) * vec2(2.0, -2.0); float r = length(p); float t = q.y * 6.283; mat2 turn = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t)));
		vec2 u = turn * p * 0.20 + q.y * vec2(3.7, 9.1); vec3 n = texture(noise, u + vec2(0.0, q.x * 0.05)).rgb; vec3 n2 = texture(noise, u * 2.6 - q.x * 0.10).rgb; float d = n.r * 0.62 + n2.g * 0.38;
		// Thick in the middle, torn at the edges, and it comes apart as it gets older
		float body = smoothstep(1.0, 0.25, r + (0.5 - d) * 0.9); body *= smoothstep(q.x * 0.55 - 0.1, q.x * 0.55 + 0.42, d + 0.16);
		vec3 round_n = normalize(vec3(p + (vec2(n.g, n2.r) - 0.5) * 1.3, sqrt(max(1.0 - r * r, 0.05)))); float lit = clamp(dot(round_n, sun_v) * 0.5 + 0.5, 0.0, 1.0); float sky = dot(round_n, up) * 0.5 + 0.5;
		ALBEDO = c.rgb * (vec3(0.30, 0.34, 0.40) * (0.55 + 0.6 * sky) + vec3(0.86, 0.80, 0.70) * lit * lit) * daylight;
		ALPHA = clamp(c.a * body * near * smoothstep(0.0, 0.30, q.w - 0.5 + p.y * 0.5 * up.y), 0.0, 1.0);
	}
}
