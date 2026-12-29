shader_type spatial;
// Soft orange plastic with white bands, scuffed near the ground. The height says which part it is.
varying vec3 at; varying float r;
void vertex() { at = VERTEX; r = fract(MODEL_MATRIX[3].x * 3.7 + MODEL_MATRIX[3].z * 1.3); }
void fragment() {
	float band = step(0.17, at.y) * step(at.y, 0.25) + step(0.32, at.y) * step(at.y, 0.38); vec3 c = mix(vec3(0.72, 0.105, 0.012), vec3(0.70, 0.70, 0.66), band);
	float rub = fract(sin(dot(floor(at.xz * 60.0 + at.y * 25.0), vec2(12.9, 78.2))) * 43758.5); c *= 0.86 + 0.14 * rub; c = mix(vec3(0.05, 0.045, 0.04), c, smoothstep(0.03, 0.10 + 0.05 * rub, at.y));
	ALBEDO = at.y < 0.036 ? vec3(0.018) : c; ROUGHNESS = 0.55; SPECULAR = 0.4;
}
