shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Cards with four strips of real grass (tools/blades.py). UV.y: which card, and up within it
#include "res://shaders/baked.gdshaderinc"
uniform sampler2D blades : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 tint; varying float up; varying float sun; varying float row;
void vertex() {
	vec3 b = MODEL_MATRIX[3].xyz; float d = distance(b, CAMERA_POSITION_WORLD); VERTEX *= smoothstep(44.0, 28.0, d);
	up = step(0.07, VERTEX.y / max(smoothstep(44.0, 28.0, d), 0.01)); float card = UV.y - (1.0 - up);
	row = mod(floor(INSTANCE_CUSTOM.x * 4.0) + card, 4.0); if (fract(INSTANCE_CUSTOM.y * 7.0 + card * 0.5) > 0.5) UV.x = 1.0 - UV.x;
	UV.x = UV.x * 0.5 + fract(INSTANCE_CUSTOM.x * 13.0 + card * 0.37) * 0.40 + 0.05;
	VERTEX.xz += vec2(sin(TIME * 2.1 + b.x * 2.0), cos(TIME * 1.7 + b.z * 2.0)) * 0.012 * up;
	float dry = step(0.72, INSTANCE_CUSTOM.y); tint = mix(vec3(0.54, 0.57, 0.38), vec3(0.80, 0.70, 0.48), dry * 0.55) * INSTANCE_CUSTOM.z; NORMAL = vec3(0.0, 1.0, 0.0); sun = baked_at(b).r;
}
void fragment() {
	vec4 t = texture(blades, vec2(UV.x, (row + clamp(1.0 - up, 0.012, 0.985)) * 0.25)); ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALBEDO = mix(vec3(dot(t.rgb, vec3(0.4, 0.5, 0.1))), t.rgb, 0.85) * tint * (0.55 + 1.0 * up); ROUGHNESS = 1.0; if (!FRONT_FACING) NORMAL = -NORMAL;
}
void light() { DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * sun * (0.72 + 0.30 * up) / PI; }
