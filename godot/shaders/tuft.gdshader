shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_burley;
varying vec3 tint; varying float up;
void vertex() {
	vec3 b = MODEL_MATRIX[3].xyz; float d = distance(b, CAMERA_POSITION_WORLD); VERTEX *= smoothstep(44.0, 30.0, d); VERTEX.x *= 1.0 + d * 0.05; VERTEX.z *= 1.0 + d * 0.05;
	VERTEX.xz += vec2(sin(TIME * 2.1 + b.x * 2.0), cos(TIME * 1.7 + b.z * 2.0)) * 0.02 * UV.y * UV.y; up = UV.y;
	tint = mix(vec3(0.095, 0.120, 0.038), vec3(0.23, 0.205, 0.105), step(0.72, fract(UV.x * 7.0 + INSTANCE_CUSTOM.x)) * 0.9) * INSTANCE_CUSTOM.z; NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() { ALBEDO = tint * (0.40 + 0.95 * up); ROUGHNESS = 1.0; if (!FRONT_FACING) NORMAL = -NORMAL; }
