shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Coated nylon over a frame: the sun shines through it, and it bags a little between the seams.
uniform sampler2D cloth : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 w = texture(cloth, UV * 9.0 + at.xz * 3.0).rgb; float n = texture(noise, at.xz * 0.35).r; float stain = smoothstep(0.55, 0.85, texture(noise, at.zx * 0.9 + 0.3).g);
	vec3 c = COLOR.rgb * (0.80 + 0.30 * n) * (0.94 + 0.12 * w.b); c = mix(c, c * vec3(0.72, 0.68, 0.58), stain * 0.5); ALBEDO = c * 0.62;
	ROUGHNESS = 0.62; SPECULAR = 0.30; BACKLIGHT = c * 0.75; if (!FRONT_FACING) { ALBEDO *= 0.55; NORMAL = -NORMAL; }
}
