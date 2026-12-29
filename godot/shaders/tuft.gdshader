shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Cards with four strips of real grass (tools/blades.py). UV.y: which card, and up within it
#include "res://shaders/baked.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D grass : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D blades : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 tint; varying float up; varying float sun; varying float row; varying vec3 land; varying float away;
void vertex() {
	vec3 b = MODEL_MATRIX[3].xyz; float d = distance(b, CAMERA_POSITION_WORLD); VERTEX *= smoothstep(44.0, 28.0, d);
	up = step(0.07, VERTEX.y / max(smoothstep(44.0, 28.0, d), 0.01)); float card = UV.y - (1.0 - up);
	row = mod(floor(INSTANCE_CUSTOM.x * 4.0) + card, 4.0); if (fract(INSTANCE_CUSTOM.y * 7.0 + card * 0.5) > 0.5) UV.x = 1.0 - UV.x;
	UV.x = UV.x * 0.5 + fract(INSTANCE_CUSTOM.x * 13.0 + card * 0.37) * 0.40 + 0.05;
	VERTEX.xz += vec2(sin(TIME * 2.1 + b.x * 2.0), cos(TIME * 1.7 + b.z * 2.0)) * 0.012 * up;
	float dry = step(0.72, INSTANCE_CUSTOM.y); tint = mix(vec3(0.54, 0.57, 0.38), vec3(0.80, 0.70, 0.48), dry * 0.55) * INSTANCE_CUSTOM.z; NORMAL = vec3(0.0, 1.0, 0.0); sun = baked_at(b).r;
	// The colour of the ground it grows from, as ground.gdshader paints it, so that a tuft never stands out as a clump
	vec2 p = b.xz; vec3 big = textureLod(noise, p * 0.006, 0.0).rgb; vec3 mid = textureLod(noise, p * 0.047, 0.0).rgb; vec3 g = textureLod(grass, p * 0.5, 5.0).rgb;
	g *= mix(vec3(0.80, 0.88, 0.75), vec3(1.16, 1.08, 1.0), smoothstep(0.25, 0.75, big.b * 0.6 + mid.r * 0.4)); g *= 0.93 + 0.14 * smoothstep(0.46, 0.54, abs(fract((p.x * 0.85 + p.y * 0.52) / 5.2) - 0.5) * 2.0);
	vec3 small = textureLod(noise, p * 0.29, 0.0).rgb; float patch_ = smoothstep(0.50, 0.66, mid.r * 0.55 + big.g * 0.25 + small.r * 0.20); g = mix(g, vec3(dot(g, vec3(0.35, 0.55, 0.1))) * vec3(1.42, 1.18, 0.66), patch_ * 0.62 + 0.25 * dry); g *= mix(vec3(1.0), vec3(0.72, 0.82, 0.64), 0.75 * smoothstep(0.50, 0.68, mid.g * 0.5 + small.b * 0.3 + big.r * 0.2));
	float gl = dot(g, vec3(0.3, 0.6, 0.1)); land = mix(vec3(gl) * vec3(1.06, 1.0, 0.80), g, 0.86) * vec3(0.72, 0.755, 0.64); away = smoothstep(4.0, 26.0, d);
}
void fragment() {
	vec4 t = texture(blades, vec2(UV.x, (row + clamp(1.0 - up, 0.012, 0.985)) * 0.25)); ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALBEDO = mix(vec3(dot(t.rgb, vec3(0.4, 0.5, 0.1))), t.rgb, 0.85) * tint * (0.55 + 1.0 * up); float lum = dot(t.rgb, vec3(0.35, 0.55, 0.1)); vec3 own = land * vec3(0.90, 1.0, 0.86) * clamp(lum * 3.0, 0.55, 1.22) * (0.55 + 0.55 * up); own = mix(vec3(dot(own, vec3(0.3, 0.6, 0.1))) * vec3(1.05, 1.0, 0.72), own, 0.72) * 0.94; ALBEDO = mix(ALBEDO, own, mix(0.90, 1.0, away)); ROUGHNESS = 1.0; if (!FRONT_FACING) NORMAL = -NORMAL;
}
void light() { DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * sun * mix(0.72 + 0.30 * up, 0.85, away) / PI; }
