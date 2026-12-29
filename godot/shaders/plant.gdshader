shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Garden plants on cards, from art/plants.png, and clipped hedges with a picture that repeats. COLOR: a tint. UV2.y: how much light gets there
#include "res://shaders/day.gdshaderinc"
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool solid = false;
varying float open; varying float flooded;
void vertex() { open = UV2.y; flooded = lamps_at((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz); if (!solid) VERTEX += vec3(sin(TIME * 1.4 + VERTEX.x), 0.0, cos(TIME * 1.1 + VERTEX.z)) * 0.012 * open; }
void fragment() {
	vec4 t = texture(sheet, UV); if (!solid) { ALPHA = clamp(t.a * (1.0 + 0.25 * max(0.0, log2(length(fwidth(UV) * vec2(1024.0))))), 0.0, 1.0); ALPHA_SCISSOR_THRESHOLD = 0.45; }
	ALBEDO = t.rgb * COLOR.rgb * mix(0.55, 1.0, open); ROUGHNESS = 1.0; AO = mix(0.5, 1.0, open); AO_LIGHT_AFFECT = 0.3; if (!FRONT_FACING) NORMAL = -NORMAL;
}
void light() { float nl = dot(NORMAL, LIGHT); float through = pow(clamp(dot(-VIEW, LIGHT) * 0.5 + 0.5, 0.0, 1.0), 3.0); DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * flooded * (clamp(nl * 0.75 + 0.25, 0.0, 1.0) + through * vec3(0.20, 0.24, 0.08)) / PI; }
