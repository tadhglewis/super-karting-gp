shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Sprays of real leaves on cards. UV2.x: how open the crown is here, UV2.y: chance per card (whole part) and height in the tree. Not COLOR: a MultiMesh without colours makes it 0 in the web renderer
#include "res://shaders/day.gdshaderinc"
varying float flooded;
uniform sampler2D sprays : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float reach = 70.0;
varying float open; varying float rnd; varying vec3 tint;
void vertex() {
	flooded = lamps_at(MODEL_MATRIX[3].xyz);
	vec3 b = MODEL_MATRIX[3].xyz; if (distance(b.xz, CAMERA_POSITION_WORLD.xz) > reach) VERTEX = vec3(0.0); open = UV2.x; rnd = floor(UV2.y) / 31.0;
	float t = TIME * 1.3 + b.x + rnd * 6.28; VERTEX += vec3(sin(t), sin(t * 1.7) * 0.4, cos(t * 0.8)) * 0.0022 * fract(UV2.y); tint = vec3(INSTANCE_CUSTOM.z) * mix(vec3(0.88, 0.94, 0.90), vec3(1.14, 1.06, 1.0), fract(INSTANCE_CUSTOM.w * 7.0));
}
void fragment() {
	vec4 t = texture(sprays, UV); ALPHA = clamp(t.a * (1.0 + 0.09 * max(0.0, log2(length(fwidth(UV) * vec2(1536.0, 1920.0))))), 0.0, 1.0); ALPHA_SCISSOR_THRESHOLD = 0.42;
	vec3 c = mix(vec3(dot(t.rgb, vec3(0.3, 0.6, 0.1))), t.rgb, 1.0) * 0.62; ALBEDO = c * tint * (0.86 + 0.28 * rnd) * (0.60 + 0.40 * open); ROUGHNESS = 1.0; AO = 0.35 + 0.65 * open; AO_LIGHT_AFFECT = 0.0; if (!FRONT_FACING) NORMAL = -NORMAL;
}
void light() { float nl = dot(NORMAL, LIGHT); float through = pow(clamp(dot(-VIEW, LIGHT) * 0.5 + 0.5, 0.0, 1.0), 3.0); float lit = pow(open, 1.7); DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * flooded * lit * (clamp(nl * 0.75 + 0.25, 0.0, 1.0) + through * vec3(0.30, 0.34, 0.10)) / PI; }
