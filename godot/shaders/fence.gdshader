shader_type spatial;
render_mode cull_disabled;
void fragment() {   // Chain link, thinning out far away instead of flickering
	vec2 p = vec2(UV.x + UV.y, UV.x - UV.y) * 11.0; vec2 f = fwidth(p); vec2 g = abs(fract(p) - 0.5); vec2 l = smoothstep(0.44 - f, vec2(0.47) , g + f * 0.25);
	float a = max(l.x, l.y); float blur = clamp(max(f.x, f.y) * 1.2, 0.0, 1.0); a = mix(a, 0.13, blur); a = max(a, smoothstep(1.77, 1.79, UV.y));
	ALBEDO = vec3(0.42, 0.44, 0.45); METALLIC = 0.6; ROUGHNESS = 0.5; ALPHA = a;
}
