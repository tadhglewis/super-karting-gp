shader_type spatial;
// Old car tyres in stacks, some painted. INSTANCE_CUSTOM: striped, which colour, brightness, chance. COLOR.r: which of the three
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec4 c; varying vec3 p; varying float k;
float dice(float x) { return fract(sin(x * 91.7 + c.w * 37.3) * 4375.5); }
void vertex() {
	c = INSTANCE_CUSTOM; p = VERTEX; k = floor(COLOR.r * 2.0 + 0.5);
	float out_ = 0.965 + 0.05 * dice(k + 3.0); VERTEX.xz = VERTEX.xz * out_ + (vec2(dice(k), dice(k + 7.0)) - 0.5) * 0.045;      // No stack is ever neat
}
void fragment() {
	float y = clamp((p.y - k * 0.205) / 0.205, 0.0, 1.0); float turn = UV.x + dice(k + 11.0); vec3 n = texture(noise, vec2(turn * 1.5, p.y * 0.8 + c.w)).rgb; vec3 fine = texture(noise, vec2(turn * 7.0, p.y * 4.0)).rgb; float r = length(p.xz);
	float tread = smoothstep(0.290, 0.300, r); float near = 1.0 - smoothstep(5.0, 13.0, -VERTEX.z); float worn = smoothstep(0.35, 0.65, n.g);
	float slant = turn * 44.0 + abs(y - 0.5) * (dice(k + 5.0) > 0.5 ? 2.4 : 0.8); float block_ = smoothstep(0.10, 0.0, abs(fract(slant) - 0.5) - 0.06); float ring = smoothstep(0.022, 0.010, abs(abs(y - 0.5) - 0.13)); float groove = max(block_, ring) * tread * mix(0.35, 1.0, near) * (1.0 - 0.55 * worn);
	vec3 rubber = mix(vec3(0.050, 0.050, 0.052), vec3(0.090, 0.088, 0.085), 0.25 + 0.6 * n.r * fine.g + 0.25 * worn);
	vec3 dust = vec3(0.17, 0.148, 0.115); float lies = clamp(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz).y, 0.0, 1.0);
	rubber = mix(rubber, dust, clamp(0.34 * lies * (0.4 + n.b) + 0.40 * smoothstep(0.14, 0.0, p.y) + 0.14 * n.b * fine.r, 0.0, 0.8));
	vec3 paint = mix(vec3(0.66, 0.65, 0.62), vec3(0.50, 0.022, 0.018), c.y); float on = c.x * smoothstep(0.30, 0.42, n.g + 0.12) * step(0.2, r);
	vec3 a = mix(rubber, paint * (0.65 + 0.5 * n.b), on); a *= 1.0 - 0.72 * groove; float cleft = smoothstep(0.0, 0.17, min(y, 1.0 - y)); float top = step(0.60, p.y); cleft = max(cleft, top);
	if (r < 0.205) a *= 0.12;
	ALBEDO = a * c.z; AO = mix(0.42, 1.0, cleft); AO_LIGHT_AFFECT = 0.6; ROUGHNESS = mix(0.86, 0.6, on); SPECULAR = 0.32;
}
