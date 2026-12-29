shader_type spatial;
render_mode cull_disabled;
// People behind the barriers, near ones only: they breathe, move their arms, stand on the other leg, turn to watch you go past, cheer for a pass and hold their heads at a crash.
uniform sampler2D crowd : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform vec3 eye; uniform float near = 45.0;
varying float tint; varying float foot; varying flat vec3 shirt;
vec3 dye(float r) {     // The colour of a shirt
	int k = int(fract(r * 13.7) * 10.0);
	return k == 0 ? vec3(0.30, 0.045, 0.04) : k == 1 ? vec3(0.035, 0.06, 0.15) : k == 2 ? vec3(0.03, 0.03, 0.035) : k == 3 ? vec3(0.60, 0.59, 0.56) : k == 4 ? vec3(0.09, 0.14, 0.09) : k == 5 ? vec3(0.36, 0.27, 0.10) : k == 6 ? vec3(0.13, 0.20, 0.28) : k == 7 ? vec3(0.24, 0.25, 0.27) : k == 8 ? vec3(0.27, 0.15, 0.13) : vec3(0.48, 0.44, 0.36);
}
// What just happened near them: x, z, seconds ago, and 1 a pass or a finish, 2 a crash. `me` is your kart, and how fast it goes.
uniform vec4 news[4]; uniform vec4 me; varying flat float flip;
float wave(float t, float a, float b, float c, float d) { return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t)); }
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz; float r = INSTANCE_CUSTOM.w; float r2 = fract(r * 37.3), r3 = fract(r * 91.7); tint = INSTANCE_CUSTOM.z; shirt = dye(r) * 1.7; flip = r3 > 0.5 ? -1.0 : 1.0;
	float t = TIME * mix(0.8, 1.5, fract(r * 7.0)) + r * 40.0; float beat = CUSTOM0.a > 0.5 ? 5.5 : 0.35;     // Clapping and waving is quick, shifting an arm is slow
	float joy = 0.0, shock = 0.0; vec3 look = eye; float drawn = 0.0;
	for (int i = 0; i < 4; i++) {
		float far = distance(news[i].xy, base.xz); float age = news[i].z - r2 * 0.45 - far * 0.012; if (news[i].w < 0.5 || far > 48.0) continue;
		if (news[i].w < 1.5) { if (r3 * 48.0 > far * 0.8 - 6.0) joy = max(joy, wave(age, 0.0, 0.30, 1.6 + r2 * 1.6, 2.4 + r2 * 1.6)); }
		else { float s_ = wave(age, 0.0, 0.18, 1.5 + r2 * 1.5, 2.6 + r2 * 1.5); shock = max(shock, s_); if (s_ > drawn) { drawn = s_; look = mix(eye, vec3(news[i].x, eye.y, news[i].y), 1.0); } }
	}
	float past = 1.0 - smoothstep(9.0, 19.0, distance(me.xy, base.xz)); joy = max(joy, past * step(9.0, me.z) * step(0.62, r2)); joy *= 1.0 - shock;      // Some always cheer when you fly past
	float on = beat > 1.0 ? (0.5 + 0.5 * sin(t * beat)) * smoothstep(-0.5, 0.0, sin(TIME * 0.31 + r * 20.0)) : smoothstep(0.35, 0.75, sin(t * beat));
	float hop = joy * step(0.35, r2); float jump = abs(sin(TIME * (5.6 + r * 1.6) + r * 30.0)); vec3 p = VERTEX + CUSTOM0.xyz * on * (1.0 - max(joy, shock)) + CUSTOM1.xyz * joy * (r2 < 0.45 ? smoothstep(-0.05, 0.06, VERTEX.x) : 1.0) * (0.80 + 0.20 * sin(TIME * 11.0 + r * 50.0)) + CUSTOM2.xyz * shock; p.x *= flip;
	float up = smoothstep(0.75, 1.65, p.y), hips = smoothstep(0.05, 0.95, p.y); p.y += hop * jump * 0.10;
	float shift = smoothstep(-0.45, 0.45, sin(TIME * (0.16 + 0.10 * r2) + r * 60.0)) - 0.5; p.x += (shift * 0.075 + sin(t * 0.7) * 0.016) * hips; p.x -= shift * 0.045 * up;      // From one leg to the other now and then
	p.z += sin(t * 0.53 + 2.0) * 0.012 * up + shock * 0.05 * up; p.y += sin(t * 1.6) * 0.004 * up;
	vec3 to = (inverse(MODEL_MATRIX) * vec4(look, 1.0)).xyz; float away = smoothstep(0.80, 0.92, sin(TIME * 0.23 + r * 70.0)) * (r3 - 0.5) * 1.6 * (1.0 - max(joy, shock)) * (1.0 - past); float head = smoothstep(1.35, 1.6, p.y);
	float turn = clamp(atan(-to.x, -to.z), -1.25, 1.25) * up * (0.55 + 0.45 * head) + away * head; float c = cos(turn), s = sin(turn); mat3 m = mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c));
	foot = smoothstep(0.13, 0.09, p.y - hop * jump * 0.10);
	VERTEX = distance(eye, base) > near ? vec3(0.0) : m * p; NORMAL = m * vec3(NORMAL.x * flip, NORMAL.yz);
}
void fragment() {
	vec4 t = texture(crowd, UV); ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.4; vec3 c = t.rgb; if (UV.y < 0.75) c = mix(c, c * shirt, step(t.a, 0.86)); ALBEDO = c * tint * 0.80; ALBEDO = mix(ALBEDO, vec3(dot(ALBEDO, vec3(0.4, 0.5, 0.1))) * mix(vec3(0.5, 0.45, 0.42), vec3(2.6, 2.5, 2.4), step(0.5, fract(tint * 37.0))), foot); ROUGHNESS = 0.82; SPECULAR = 0.25;
	float skin = smoothstep(0.05, 0.16, t.r - t.b) * smoothstep(0.10, 0.35, t.r) * step(0.86, t.a); ALBEDO *= mix(vec3(1.0), vec3(1.0, 0.86, 0.76), skin * 0.8); ROUGHNESS = mix(ROUGHNESS, 0.52, skin); BACKLIGHT = vec3(0.10, 0.03, 0.015) * skin;
	if (FRONT_FACING != (flip > 0.0)) NORMAL = -NORMAL;
}
