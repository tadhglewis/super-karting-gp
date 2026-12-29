shader_type spatial;
// Vans, cars and trailers from tools/cars.py. INSTANCE_CUSTOM.rgb: the colour of the paint
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D what : filter_linear_mipmap_anisotropic, repeat_disable;   // Own paint, roughness, glass
varying flat vec3 own; varying float high;
void vertex() { own = INSTANCE_CUSTOM.rgb; high = VERTEX.y; }
void fragment() {
	vec3 c = texture(sheet, UV).rgb; vec3 m = texture(what, UV).rgb;
	ALBEDO = c * mix(vec3(1.0), own, m.r); ROUGHNESS = clamp(m.g, 0.06, 1.0); SPECULAR = mix(0.5, 1.0, m.b); CLEARCOAT = 0.6 * m.r; CLEARCOAT_ROUGHNESS = 0.12;
	AO = smoothstep(-0.2, 0.7, high); AO_LIGHT_AFFECT = 0.2;
}
