shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://shaders/day.gdshaderinc"
varying float flooded;
uniform sampler2D trees : source_color, filter_linear_mipmap, repeat_disable;
uniform float reach = 70.0;
uniform vec3 sun = vec3(-0.5, 0.7, 0.5);
varying vec2 at; varying float shade; varying vec3 tint; varying float lift; varying float across;
void vertex() {
	flooded = lamps_at(MODEL_MATRIX[3].xyz);   // Stands upright and faces whoever looks
	vec3 base = MODEL_MATRIX[3].xyz; float size = length(MODEL_MATRIX[1].xyz); vec3 to = CAMERA_POSITION_WORLD - base; to.y = 0.0; to = normalize(to); vec3 side = vec3(to.z, 0.0, -to.x);
	float sway = sin(TIME * 0.9 + base.x * 0.3 + base.z * 0.2) * 0.012 * UV.y * UV.y;
	vec3 v = base + side * (VERTEX.x + sway) * size * INSTANCE_CUSTOM.y + vec3(0.0, VERTEX.y * size, 0.0);
	vec2 u = vec2(INSTANCE_CUSTOM.w > 0.5 ? 1.0 - UV.x : UV.x, 1.0 - UV.y); float k = floor(INSTANCE_CUSTOM.x + 0.5); if (k > 15.5) { k -= 16.0; if (reach > 0.0 && distance(base.xz, CAMERA_POSITION_WORLD.xz) <= reach) v = base; }     // A real tree stands here
	at = (vec2(mod(k, 4.0), floor(k / 4.0)) + clamp(u, 0.004, 0.996)) * vec2(0.25, 0.33333); tint = vec3(INSTANCE_CUSTOM.z); lift = UV.y; across = UV.x;
	vec3 n = normalize(to * 0.75 + side * (UV.x - 0.5) * 1.5 + vec3(0.0, UV.y * 1.1 - 0.15, 0.0));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(v, 1.0)).xyz; NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(n, 0.0)).xyz);
}
void fragment() {
	vec4 t = texture(trees, at); 	ALPHA = clamp(t.a * (1.0 + 0.25 * max(0.0, log2(length(fwidth(at) * vec2(2560.0, 1920.0))))), 0.0, 1.0); ALPHA_SCISSOR_THRESHOLD = 0.45;     // Far crowns keep their leaves
	float l = dot(t.rgb, vec3(0.3, 0.6, 0.1)); vec3 c = mix(vec3(l), t.rgb, 0.92) * vec3(0.80, 0.90, 0.78); ALBEDO = c * tint * (0.50 + 0.60 * lift); ROUGHNESS = 1.0; AO = 0.45 + 0.55 * lift; AO_LIGHT_AFFECT = 0.5;
}
// Leaves let light through: a tree against the sun glows instead of going black
void light() { float nl = dot(NORMAL, LIGHT); float through = pow(clamp(dot(-VIEW, LIGHT) * 0.5 + 0.5, 0.0, 1.0), 3.0); DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * flooded * (clamp(nl * 0.75 + 0.25, 0.0, 1.0) * 0.85 + through * vec3(0.22, 0.26, 0.08)) / PI; }
