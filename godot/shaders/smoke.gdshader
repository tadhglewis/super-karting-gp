shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, depth_draw_never, shadows_disabled;
// Smoke, dust and small bits. INSTANCE_CUSTOM: age 0 to 1, a number of its own, solid (1) or soft (0), height above the road over the size.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_way = vec3(0.4, 0.7, 0.3);
varying vec4 c; varying vec4 q; varying vec3 up; varying float near; varying vec3 sun_v;
void vertex() {
	vec3 m = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz; float s = length(MODEL_MATRIX[0].xyz); near = smoothstep(0.35, 1.4, -m.z) ; float t = INSTANCE_CUSTOM.y * 6.283 + INSTANCE_CUSTOM.x * (INSTANCE_CUSTOM.y - 0.5) * 1.6;
	vec2 p = VERTEX.xy; if (INSTANCE_CUSTOM.z > 0.5) p = mat2(vec2(cos(t * 9.0), sin(t * 9.0)), vec2(-sin(t * 9.0), cos(t * 9.0))) * p * vec2(1.0, 0.45);
	VERTEX = m + vec3(p * s, 0.0); c = COLOR; q = INSTANCE_CUSTOM; up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; sun_v = normalize((VIEW_MATRIX * vec4(sun_way, 0.0)).xyz);
}
void fragment() {
	if (q.z > 0.5) { ALBEDO = c.rgb; ALPHA = c.a; }
	else {
		vec2 p = (UV - 0.5) * vec2(2.0, -2.0); float r = length(p); float t = q.y * 6.283; mat2 turn = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t)));
		vec2 u = turn * p * 0.20 + q.y * vec2(3.7, 9.1); vec3 n = texture(noise, u + vec2(0.0, q.x * 0.05)).rgb; vec3 n2 = texture(noise, u * 2.6 - q.x * 0.10).rgb; float d = n.r * 0.62 + n2.g * 0.38;
		// Thick in the middle, torn at the edges, and it comes apart as it gets older
		float body = smoothstep(1.0, 0.25, r + (0.5 - d) * 0.9); body *= smoothstep(q.x * 0.55 - 0.1, q.x * 0.55 + 0.42, d + 0.16);
		vec3 round_n = normalize(vec3(p + (vec2(n.g, n2.r) - 0.5) * 1.3, sqrt(max(1.0 - r * r, 0.05)))); float lit = clamp(dot(round_n, sun_v) * 0.5 + 0.5, 0.0, 1.0); float sky = dot(round_n, up) * 0.5 + 0.5;
		ALBEDO = c.rgb * (vec3(0.30, 0.34, 0.40) * (0.55 + 0.6 * sky) + vec3(0.86, 0.80, 0.70) * lit * lit);
		ALPHA = clamp(c.a * body * near * smoothstep(-0.05, 0.35, q.w + p.y * 0.5 * up.y), 0.0, 1.0);
	}
}
