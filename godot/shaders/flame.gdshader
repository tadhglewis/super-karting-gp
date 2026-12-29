shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
// What comes out of the exhaust when fuel burns late. The x axis of each piece is where the flame shoots and how long it is, y is how wide.
// INSTANCE_CUSTOM: age 0 to 1, a number of its own, how strong, a tongue of flame (0) or the light around it (1)
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec4 q;
void vertex() {
	q = INSTANCE_CUSTOM; vec3 m = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz; float wide = length(MODEL_MATRIX[1].xyz);
	if (q.w > 0.5) { float k = max(1.0 - 1.3 / max(length(m), 0.3), 0.3); VERTEX = (m + vec3(VERTEX.xy * wide, 0.0)) * k; }      // Drawn nearer to the eye, so that the road does not cut it
	else {      // Turned to the eye around its own axis. Seen end on it is still a ball of fire
		vec3 w = (VIEW_MATRIX * vec4(MODEL_MATRIX[0].xyz, 0.0)).xyz; float l = length(w); vec2 flat_ = w.xy; float seen = length(flat_) / max(l, 0.001); vec3 way = seen > 0.05 ? w : vec3(0.05 * l, 0.0, 0.0);
		way = normalize(way) * max(l * 1.0, wide); vec3 out_ = normalize(cross(way, m)); VERTEX = m + way * (VERTEX.x + 0.5) + out_ * wide * VERTEX.y; }
}
void fragment() {
	float a = q.x; float power = q.z;
	if (q.w > 0.5) { float r = length(UV - 0.5) * 2.0; float g = max(1.0 - r, 0.0); ALBEDO = vec3(1.0, 0.42, 0.10) * g * g * power * (1.0 - a) * 0.55; }
	else {
		float x = UV.x; float y = (UV.y - 0.5) * 2.0; vec2 u = vec2(x * 0.32 - a * 0.5, y * 0.16) + q.y * vec2(5.3, 2.9);
		float n = texture(noise, u).r; float n2 = texture(noise, u * 2.7 + 0.3).g; float t = n * 0.65 + n2 * 0.35;
		// Narrow at the pipe, a belly, and torn tongues at the end
		float shape = 0.16 + 0.62 * smoothstep(0.0, 0.42, x) * (1.0 - smoothstep(0.45, 1.05, x)); float body = 1.0 - smoothstep(shape * 0.35, shape, abs(y + (t - 0.5) * 0.7 * x));
		body *= 1.0 - smoothstep(0.35, 1.0, x + (0.5 - t) * 1.3 + a * 0.6); body *= smoothstep(0.0, 0.03, x);
		float heat = clamp(body * (1.25 - x * 0.9) * (1.0 - a * 0.7), 0.0, 1.0);
		vec3 c = mix(vec3(0.75, 0.10, 0.01), vec3(1.0, 0.40, 0.06), smoothstep(0.05, 0.40, heat)); c = mix(c, vec3(1.0, 0.86, 0.55), smoothstep(0.42, 0.85, heat));
		c += vec3(0.05, 0.16, 0.75) * smoothstep(0.24, 0.0, x) * body;      // Blue where it leaves the pipe
		ALBEDO = c * body * power * (1.0 - a * a) * 1.5;
	}
}
