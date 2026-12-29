shader_type spatial;
render_mode cull_disabled;
// Trunks and branches of the trees close by. UV2.x: how much sky reaches it, UV2.y: which bark
#include "res://shaders/baked.gdshaderinc"
uniform sampler2DArray bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float reach = 70.0;
varying float sun; varying float kind; varying float open;
void vertex() { vec3 b = MODEL_MATRIX[3].xyz; if (distance(b.xz, CAMERA_POSITION_WORLD.xz) > reach) VERTEX = vec3(0.0); kind = floor(UV2.y + 0.5); open = UV2.x; sun = mix(0.25, 1.0, UV2.x * UV2.x); }
void fragment() { vec3 c = texture(bark, vec3(UV, kind)).rgb; ALBEDO = mix(vec3(dot(c, vec3(0.33))), c, 0.75) * 0.80; AO = 0.35 + 0.65 * open; AO_LIGHT_AFFECT = 0.0; ROUGHNESS = 0.92; SPECULAR = 0.25; }
#include "res://shaders/lit.gdshaderinc"
