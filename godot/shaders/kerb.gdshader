shader_type spatial;
#include "res://shaders/baked.gdshaderinc"
#include "res://shaders/wet.gdshaderinc"
uniform sampler2D asphalt : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 paint_a = vec3(0.47, 0.455, 0.41); uniform vec3 paint_b = vec3(0.32, 0.020, 0.014);
varying vec3 w; varying float sun;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {   // UV: 0 to 1 across from the track, metres along
	vec3 a = texture(asphalt, UV * 0.55).rgb; vec3 n = texture(noise, vec2(UV.x * 0.13, UV.y * 0.07)).rgb; vec3 f1 = texture(noise, UV * vec2(0.55, 0.45)).rgb; vec3 f2 = texture(noise, UV * 1.7).rgb; float streak = texture(noise, vec2(UV.x * 0.9, UV.y * 0.012)).b; float s2 = texture(noise, vec2(UV.x * 2.3 + UV.y * 0.05, UV.y * 0.03)).g;
	float y = UV.y + (f1.r - 0.5) * 0.03; float b = fract(y * 0.5); float f = fwidth(y * 0.5) + 0.002; float r = smoothstep(0.0, f, b) * smoothstep(0.5 + f, 0.5, b);
	vec3 bare = mix(vec3(0.20, 0.19, 0.17), vec3(0.42, 0.40, 0.36), a.b);
	vec3 paint = mix(paint_a, paint_b, r) * (0.70 + 0.38 * n.r + 0.18 * f1.g);
	float top = smoothstep(0.15, 0.45, UV.x) * smoothstep(1.0, 0.8, UV.x);
	float chip = smoothstep(0.50, 0.60, f2.b * 0.42 + f1.b * 0.42 + n.g * 0.16 + 0.06 * top); vec3 c = mix(paint, bare, chip * 0.8);
	float rub = smoothstep(0.36, 0.72, streak * 0.6 + s2 * 0.4) * smoothstep(1.0, 0.35, UV.x); c = mix(c, vec3(0.028), rub * 0.80 * (0.6 + 0.4 * a.b));
	c = mix(c, vec3(0.22, 0.17, 0.11), smoothstep(0.80, 1.0, UV.x + (f1.r - 0.5) * 0.35) * 0.75);
	float joint = smoothstep(0.012, 0.004, abs(fract(UV.y) - 0.5) - 0.0); c *= 1.0 - 0.55 * joint;
	vec2 bk = baked_at(w); sun = bk.r; AO = bk.g; ALBEDO = c; ROUGHNESS = mix(0.52, 0.85, chip); NORMAL_MAP = vec3(a.r, a.g + 0.14 * sin(UV.y * 25.13), 1.0); NORMAL_MAP_DEPTH = 0.8;
	EMISSION = ALBEDO * bounce * (1.0 - sun) * (1.0 - sky_day.y) * (1.0 - 0.8 * sky_day.z);
	if (sky_wet.y > 0.004) { float damp = smoothstep(0.0, 0.2, sky_wet.y); ALBEDO *= mix(1.0, 0.66, damp); ROUGHNESS = mix(ROUGHNESS, mix(0.14, 0.40, chip), damp); SPECULAR = 0.55; NORMAL_MAP_DEPTH *= 1.0 - 0.5 * damp; }
}
#include "res://shaders/lit.gdshaderinc"
