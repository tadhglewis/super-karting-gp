shader_type spatial;
// Scanned things from tools/props.py. INSTANCE_CUSTOM: hue change (rgb), dirt.
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bumps : filter_linear_mipmap, repeat_disable;
varying flat vec4 own; varying float high;
void vertex() { own = INSTANCE_CUSTOM; high = VERTEX.y; }
void fragment() {
	vec3 c = texture(sheet, UV).rgb; vec3 n = texture(bumps, UV).rgb; float foot = smoothstep(0.0, 0.22, high);
	ALBEDO = c * own.rgb * mix(vec3(0.50, 0.44, 0.36), vec3(1.0), foot); ROUGHNESS = clamp(n.b, 0.22, 1.0); NORMAL_MAP = vec3(n.rg, 1.0);
	AO = mix(0.45, 1.0, foot); AO_LIGHT_AFFECT = 0.3;
}
