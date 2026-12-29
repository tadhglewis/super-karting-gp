shader_type spatial;
render_mode cull_disabled, specular_disabled;
// People behind the barriers: twelve of them in one picture, for those far away, each 1 m by 2 m. They shift their weight, and some bounce.
uniform sampler2D folk : source_color, filter_linear_mipmap, repeat_disable;
uniform float near = 48.0; varying vec2 at; varying vec3 tint;
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz; float size = length(MODEL_MATRIX[1].xyz) * 2.0; vec3 to = CAMERA_POSITION_WORLD - base; to.y = 0.0; to = normalize(to); vec3 side = vec3(to.z, 0.0, -to.x);
	if (distance(CAMERA_POSITION_WORLD, base) < near) size = 0.0;
	float r = INSTANCE_CUSTOM.w * 6.283; float hop = step(0.8, INSTANCE_CUSTOM.w) * abs(sin(TIME * 5.0 + r * 9.0)) * 0.05 * step(0.0, sin(TIME * 0.4 + r * 5.0));
	float x = VERTEX.x * 0.5 * INSTANCE_CUSTOM.y + sin(TIME * (0.6 + 0.5 * INSTANCE_CUSTOM.w) + r) * 0.018 * UV.y;
	at = vec2((floor(INSTANCE_CUSTOM.x + 0.5) + clamp(fract(INSTANCE_CUSTOM.w * 3.0) > 0.5 ? 1.0 - UV.x : UV.x, 0.01, 0.99)) / 12.0, 1.0 - UV.y); tint = vec3(INSTANCE_CUSTOM.z);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(base + side * x * size + vec3(0.0, VERTEX.y * size + hop, 0.0), 1.0)).xyz; NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(to * 0.6 + side * (UV.x - 0.5) * 4.5 + vec3(0.0, 0.25, 0.0), 0.0)).xyz);
}
void fragment() { vec4 t = texture(folk, at); ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.45; vec3 c = pow(t.rgb, vec3(1.25)); c = mix(vec3(dot(c, vec3(0.33))), c, 1.35); ALBEDO = max(c, 0.0) * tint * 0.62 * mix(0.55, 1.0, smoothstep(0.0, 0.35, 1.0 - at.y)); AO = mix(0.5, 1.0, 1.0 - at.y); ROUGHNESS = 1.0; if (!FRONT_FACING) NORMAL = -NORMAL; }
