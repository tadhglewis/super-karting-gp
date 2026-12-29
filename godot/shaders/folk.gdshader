shader_type spatial;
render_mode cull_disabled, specular_disabled;
// People behind the barriers: sixteen of them in one picture, for those far away, each 1 m by 2 m. They shift their weight, and some bounce.
uniform sampler2D folk : source_color, filter_linear_mipmap, repeat_disable;
uniform float near = 48.0; varying vec2 at; varying vec3 tint; varying flat vec3 shirt;
vec3 dye(float r) {     // The colour of a shirt
	int k = int(fract(r * 13.7) * 10.0);
	return k == 0 ? vec3(0.30, 0.045, 0.04) : k == 1 ? vec3(0.035, 0.06, 0.15) : k == 2 ? vec3(0.03, 0.03, 0.035) : k == 3 ? vec3(0.60, 0.59, 0.56) : k == 4 ? vec3(0.09, 0.14, 0.09) : k == 5 ? vec3(0.36, 0.27, 0.10) : k == 6 ? vec3(0.13, 0.20, 0.28) : k == 7 ? vec3(0.24, 0.25, 0.27) : k == 8 ? vec3(0.27, 0.15, 0.13) : vec3(0.48, 0.44, 0.36);
}
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz; float size = length(MODEL_MATRIX[1].xyz) * 2.0; vec3 to = CAMERA_POSITION_WORLD - base; to.y = 0.0; to = normalize(to); vec3 side = vec3(to.z, 0.0, -to.x);
	if (distance(CAMERA_POSITION_WORLD, base) < near) size = 0.0;
	float r = INSTANCE_CUSTOM.w * 6.283; float hop = step(0.8, INSTANCE_CUSTOM.w) * abs(sin(TIME * 5.0 + r * 9.0)) * 0.05 * step(0.0, sin(TIME * 0.4 + r * 5.0));
	float x = VERTEX.x * 0.5 * INSTANCE_CUSTOM.y + sin(TIME * (0.6 + 0.5 * INSTANCE_CUSTOM.w) + r) * 0.018 * UV.y;
	at = vec2((floor(INSTANCE_CUSTOM.x + 0.5) + clamp(fract(INSTANCE_CUSTOM.w * 3.0) > 0.5 ? 1.0 - UV.x : UV.x, 0.01, 0.99)) / 16.0, (1.0 - UV.y) * 0.5); shirt = dye(INSTANCE_CUSTOM.w) * 1.7; tint = vec3(INSTANCE_CUSTOM.z);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(base + side * x * size + vec3(0.0, VERTEX.y * size + hop, 0.0), 1.0)).xyz; NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(to * 0.6 + side * (UV.x - 0.5) * 4.5 + vec3(0.0, 0.25, 0.0), 0.0)).xyz);
}
void fragment() { vec4 t = texture(folk, at); ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.45; vec3 c = pow(t.rgb, vec3(1.25)); c *= mix(vec3(1.0), shirt, step(0.5, texture(folk, at + vec2(0.0, 0.5)).r)); c = mix(vec3(dot(c, vec3(0.33))), c, 1.35); ALBEDO = max(c, 0.0) * tint * 0.62 * mix(0.55, 1.0, smoothstep(0.0, 0.35, 1.0 - at.y * 2.0)); AO = mix(0.5, 1.0, 1.0 - at.y * 2.0); ROUGHNESS = 1.0; if (!FRONT_FACING) NORMAL = -NORMAL; }
