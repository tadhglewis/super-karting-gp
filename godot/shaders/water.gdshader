shader_type spatial;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 a = texture(noise, w.xz * 0.05 + TIME * 0.004).rg - 0.5; vec2 b = texture(noise, w.zx * 0.09 - TIME * 0.006).rg - 0.5;
	ALBEDO = vec3(0.035, 0.045, 0.028); ROUGHNESS = 0.06; SPECULAR = 0.6; NORMAL = normalize((VIEW_MATRIX * vec4((a.x + b.x) * 0.05, 1.0, (a.y + b.y) * 0.05, 0.0)).xyz);
}
