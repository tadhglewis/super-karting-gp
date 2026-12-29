shader_type spatial;
// Paint on the ground of a pit box, worn where wheels go
uniform vec3 tint : source_color; uniform sampler2D noise : filter_linear_mipmap, repeat_enable; varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 n = texture(noise, at.xz * 0.45).rgb; vec3 f = texture(noise, at.xz * 2.7).rgb; vec2 e = min(UV, 1.0 - UV) / fwidth(UV);
	ALBEDO = tint * (0.62 + 0.25 * n.g); ROUGHNESS = 0.75; SPECULAR = 0.3;
	ALPHA = 0.90 * smoothstep(0.24, 0.42, n.r * 0.6 + f.g * 0.55) * clamp(min(e.x, e.y), 0.0, 1.0);
}
