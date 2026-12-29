shader_type spatial;
// A slow brown river: small waves from many sides that carry the sky, and the colour of clay where you look into it
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = length(VERTEX); vec2 q = texture(noise, w.xz * 0.011 + TIME * 0.0012).rg; vec2 p = w.xz + (q - 0.5) * 9.0; float gust = texture(noise, w.xz * 0.0045 + TIME * 0.001).b; vec2 n = vec2(0.0); float a = 0.4; float k = 1.3; float amp = 0.055;
	for (int i = 0; i < 7; i++) { vec2 r = vec2(cos(a), sin(a)); n += r * cos(dot(p, r) * k + TIME * sqrt(9.8 * k) * 0.55 + float(i) * 1.9) * amp / (1.0 + d * k * 0.010); a += 2.4; k *= 1.52; amp *= 0.92; }
	n *= 0.35 + 1.1 * smoothstep(0.30, 0.65, gust); vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); float down = clamp(v.y, 0.0, 1.0);
	ALBEDO = mix(vec3(0.128, 0.092, 0.040), vec3(0.092, 0.066, 0.028), down); ROUGHNESS = 0.05 + 0.10 * smoothstep(20.0, 200.0, d); SPECULAR = 0.13; NORMAL = normalize((VIEW_MATRIX * vec4(n.x, 1.0, n.y, 0.0)).xyz);
}
