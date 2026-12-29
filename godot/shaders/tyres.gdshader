shader_type spatial;
// Old tyres, some painted. INSTANCE_CUSTOM: striped, which colour, brightness, chance
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec4 c; varying vec3 p;
void vertex() { c = INSTANCE_CUSTOM; p = VERTEX; }
void fragment() {
	float y = mod(p.y, 0.205) / 0.205; vec3 n = texture(noise, vec2(UV.x * 1.5 + c.w, p.y * 0.8)).rgb; float r = length(p.xz);
	float groove = step(0.72, fract(UV.x * 36.0 + step(0.5, y) * 0.5)) * step(0.27, r) * step(0.18, y) * step(y, 0.84);
	vec3 rubber = vec3(0.030, 0.030, 0.031) + 0.05 * n.r * n.r; vec3 paint = mix(vec3(0.66, 0.65, 0.62), vec3(0.50, 0.022, 0.018), c.y);
	float on = c.x * smoothstep(0.30, 0.42, n.g + 0.12) * step(0.2, r);
	vec3 a = mix(rubber, paint * (0.65 + 0.5 * n.b), on); a *= 1.0 - 0.55 * groove; float cleft = smoothstep(0.0, 0.16, min(y, 1.0 - y)); a *= 0.25 + 0.75 * cleft;
	a = mix(a, vec3(0.16, 0.13, 0.09), 0.35 * smoothstep(0.18, 0.0, p.y) + 0.08 * n.r); if (r < 0.2) a *= 0.2;
	ALBEDO = a * c.z; ROUGHNESS = mix(0.8, 0.6, on); SPECULAR = 0.35;
}
