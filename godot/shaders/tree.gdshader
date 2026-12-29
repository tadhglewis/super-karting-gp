shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform sampler2D trees : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 sun = vec3(-0.5, 0.7, 0.5);
varying vec2 at; varying float shade; varying vec3 tint; varying float lift;
void vertex() {   // Stands upright and faces whoever looks
	vec3 base = MODEL_MATRIX[3].xyz; float size = length(MODEL_MATRIX[1].xyz); vec3 to = CAMERA_POSITION_WORLD - base; to.y = 0.0; to = normalize(to); vec3 side = vec3(to.z, 0.0, -to.x);
	float sway = sin(TIME * 0.9 + base.x * 0.3 + base.z * 0.2) * 0.012 * UV.y * UV.y;
	vec3 v = base + side * (VERTEX.x + sway) * size * INSTANCE_CUSTOM.y + vec3(0.0, VERTEX.y * size, 0.0);
	vec2 u = vec2(INSTANCE_CUSTOM.w > 0.5 ? 1.0 - UV.x : UV.x, 1.0 - UV.y); float k = floor(INSTANCE_CUSTOM.x + 0.5);
	at = (vec2(mod(k, 4.0), floor(k / 4.0)) + clamp(u, 0.004, 0.996)) * vec2(0.25, 0.5); tint = vec3(INSTANCE_CUSTOM.z); lift = UV.y;
	vec3 n = normalize(to * 0.75 + side * (UV.x - 0.5) * 1.5 + vec3(0.0, UV.y * 1.1 - 0.15, 0.0));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(v, 1.0)).xyz; NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(n, 0.0)).xyz);
}
void fragment() {
	vec4 t = texture(trees, at); if (t.a < 0.42) discard;
	ALBEDO = t.rgb * tint * (0.40 + 0.60 * lift) * vec3(0.72, 0.80, 0.56); ROUGHNESS = 1.0; EMISSION = ALBEDO * vec3(0.30, 0.34, 0.22);
}
