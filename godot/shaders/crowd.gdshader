shader_type spatial;
render_mode cull_disabled;
// People behind the barriers, near ones only: they breathe, move their arms, and turn to watch you go past.
uniform sampler2D crowd : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform vec3 eye; uniform float near = 45.0;
varying float tint;
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz; float r = INSTANCE_CUSTOM.w; tint = INSTANCE_CUSTOM.z;
	float t = TIME * mix(0.8, 1.5, fract(r * 7.0)) + r * 40.0; float beat = INSTANCE_CUSTOM.x > 5.5 && INSTANCE_CUSTOM.x < 7.5 || INSTANCE_CUSTOM.x > 10.5 ? 5.5 : 0.35;     // Clapping and waving is quick, shifting an arm is slow
	float on = beat > 1.0 ? (0.5 + 0.5 * sin(t * beat)) * smoothstep(-0.5, 0.0, sin(TIME * 0.31 + r * 20.0)) : smoothstep(0.35, 0.75, sin(t * beat)); vec3 p = VERTEX + CUSTOM0.xyz * on;
	float up = smoothstep(0.75, 1.65, p.y); p.x += sin(t * 0.7) * 0.022 * smoothstep(0.1, 1.2, p.y); p.z += sin(t * 0.53 + 2.0) * 0.012 * up; p.y += sin(t * 1.6) * 0.004 * up;
	vec3 to = (inverse(MODEL_MATRIX) * vec4(eye, 1.0)).xyz; float turn = clamp(atan(-to.x, -to.z), -1.25, 1.25) * up * (0.55 + 0.45 * smoothstep(1.35, 1.6, p.y)); float c = cos(turn), s = sin(turn); mat3 m = mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c));
	VERTEX = distance(eye, base) > near ? vec3(0.0) : m * p; NORMAL = m * NORMAL;
}
void fragment() {
	vec4 t = texture(crowd, UV); ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.4; ALBEDO = t.rgb * tint * 0.80; ROUGHNESS = 0.82; SPECULAR = 0.25;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
