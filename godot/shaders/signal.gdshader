shader_type spatial;
// The signal beside a pit box and its lift. COLOR.r: what it is made of, COLOR.g: shade in the corners. UV: metres, seen from the front.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D numbers : filter_linear_mipmap;
uniform vec3 paint : source_color = vec3(0.6, 0.05, 0.04);
uniform vec3 ink : source_color = vec3(0.9);
uniform int number = 7;
uniform float red = 1.0;
uniform float green = 0.0;
varying vec3 q; varying vec3 qn; varying flat int kind;
void vertex() { q = VERTEX; qn = NORMAL; kind = int(COLOR.r * 16.0 + 0.5); }
void fragment() {
	vec3 a = texture(noise, q.xz * 2.3 + q.y * 1.7).rgb; vec3 f = texture(noise, q.zy * 9.0 + q.x * 11.0).rgb; vec3 c = vec3(0.5); float rough = 0.6; float metal = 0.0; float ao = COLOR.g; float dirt = smoothstep(0.55, 0.0, q.y) * 0.45 + 0.12; vec3 glow = vec3(0.0);
	if (kind == 0) { c = vec3(0.47, 0.48, 0.49) * (0.72 + 0.42 * f.r + 0.18 * a.g); rough = 0.40 + 0.25 * f.g; metal = 0.35; }      // Galvanised: a dull grey with crystals in it
	else if (kind == 1) { c = vec3(0.030, 0.031, 0.033) * (0.8 + 0.5 * a.r); rough = 0.42 + 0.25 * f.g; }
	else if (kind == 2) { c = paint * (0.86 + 0.14 * a.g); rough = 0.30 + 0.2 * f.g; }
	else if (kind == 3) { float crumb = smoothstep(0.60, 0.78, f.g); c = mix(vec3(0.040, 0.040, 0.041), vec3(0.11, 0.108, 0.105), crumb); rough = 0.92; dirt += 0.12; }
	else if (kind == 4 || kind == 5) {      // A lens over a field of small lamps
		float on = kind == 4 ? red : green; vec2 p = vec2(UV.x, UV.y - (kind == 4 ? 1.278 : 1.042)) / 0.086; vec2 g = p * 5.0; g.x += 0.5 * mod(floor(g.y), 2.0); vec2 w = fract(g) - 0.5; float led = smoothstep(0.44, 0.10, length(w)); float r = length(p);
		vec3 hue = kind == 4 ? vec3(1.0, 0.025, 0.012) : vec3(0.03, 1.0, 0.30); vec3 heart = kind == 4 ? vec3(1.0, 0.45, 0.30) : vec3(0.65, 1.0, 0.75);
		c = (kind == 4 ? vec3(0.085, 0.010, 0.010) : vec3(0.010, 0.060, 0.030)) * (0.7 + 0.8 * led); rough = 0.12; dirt = 0.0; glow = mix(hue * 1.3, heart * 2.6, led) * on * (1.15 - 0.35 * r * r); }
	else if (kind == 6) { vec2 p = vec2(UV.x, 1.71 - UV.y) / 0.34 + 0.5; float in_ = step(0.0, min(min(p.x, p.y), min(1.0 - p.x, 1.0 - p.y))); float t = textureGrad(numbers, (vec2(float(number % 10), float(number / 10)) + clamp(p, 0.01, 0.99)) * 0.1, dFdx(p) * 0.1, dFdy(p) * 0.1).r;
		c = mix(ink, paint, mix(1.0, t, in_)) * (0.88 + 0.12 * a.g); rough = 0.28; }
	else if (kind == 7) { c = vec3(0.022); rough = 0.5; }
	else if (kind == 8) { c = vec3(0.72, 0.71, 0.68); rough = 0.35; dirt += 0.1; }
	else if (kind == 9) { float s = step(0.5, fract((q.x + q.z) * 5.0)); float worn = smoothstep(0.50, 0.70, a.r * 0.6 + f.g * 0.5); c = mix(mix(vec3(0.72, 0.46, 0.02), vec3(0.03), s), vec3(0.24, 0.235, 0.23), worn * 0.8); rough = 0.6; }
	c = mix(c, vec3(0.13, 0.115, 0.095), clamp(dirt * smoothstep(0.30, 0.75, a.r * 0.55 + f.r * 0.5) + (1.0 - ao) * 0.25 + 0.20 * max(qn.y, 0.0) * smoothstep(0.35, 0.7, f.b), 0.0, 0.7));
	ALBEDO = c * mix(1.0, ao, 0.55); ROUGHNESS = rough; METALLIC = metal; SPECULAR = 0.5 * mix(0.3, 1.0, ao); AO = ao; AO_LIGHT_AFFECT = 0.25; EMISSION = glow;
}
