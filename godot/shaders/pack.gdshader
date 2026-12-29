shader_type spatial;
// One picture with slopes in red and green and brightness in blue, tinted. UVs are in metres, or by the place in the world.
uniform sampler2D pack : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 colour : source_color = vec3(0.5);
uniform float scale = 0.5;
uniform float rough = 0.6;
uniform float metal = 0.0;
uniform float depth = 1.0;
uniform float dirt = 0.35;
void fragment() {
	vec3 a = texture(pack, UV * scale).rgb; vec3 n = texture(noise, UV * 0.07).rgb;
	ALBEDO = colour * COLOR.rgb * (0.5 + a.b) * (1.0 - dirt * n.r); ROUGHNESS = rough + 0.2 * (n.g - 0.5); METALLIC = metal;
	NORMAL_MAP = vec3(a.rg, 1.0); NORMAL_MAP_DEPTH = depth;
}
