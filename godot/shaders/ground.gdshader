shader_type spatial;
#include "res://shaders/baked.gdshaderinc"
#include "res://shaders/wet.gdshaderinc"
uniform sampler2D land : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass2 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_n : filter_linear_mipmap, repeat_enable;
uniform sampler2D asphalt : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tarmac = vec3(1.0);
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform bool far_away = false;
uniform float streets = 1.0;
varying vec3 w; varying float sun; varying float gap;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; gap = UV2.x; }
void fragment() {
	vec2 p = w.xz;
	vec3 big = texture(noise, p * 0.006).rgb; vec3 mid = texture(noise, p * 0.047).rgb; vec3 small = texture(noise, p * 0.29).rgb;
	vec3 m = far_away ? vec3(0.0, 0.55, 0.78) : texture(land, vec2(p.x - window.x, -p.y - window.y) / window.zw).rgb;
	if (far_away) m.g = smoothstep(0.40, 0.75, big.r) * 0.42;
	float d = length(w - CAMERA_POSITION_WORLD); float far = smoothstep(6.0, 50.0, d);
	// What can't be seen isn't looked up: no grass under a street, no fallen leaves in a meadow. Lookups behind an `if` need to be told how fast the place changes
	vec2 dx = dFdx(p); vec2 dy = dFdy(p); vec3 c = vec3(0.0); vec3 n = vec3(0.5, 0.5, 1.0); vec3 a = vec3(0.5); float r = 0.95;
	float paved = smoothstep(0.35, 0.65, m.r + (mid.b - 0.5) * 0.25);
	if (paved < 0.999) {
		// Mown in stripes, dry where the scan says the grass is thin, clover in the wet spots, and never the same twice
		float soft = exp2(5.0 - 5.0 * far); vec3 g = textureGrad(grass, p * 0.5, dx * 0.5, dy * 0.5).rgb; g = mix(g, textureGrad(grass, p.yx * 0.093 + 0.4, dx.yx * soft * 0.093, dy.yx * soft * 0.093).rgb, 0.25 + 0.45 * far);     // Close up only its colour: its leaves would be five times too large
		float gm = dot(g, vec3(0.33)); g *= clamp(1.0 + (gm - 0.27) * 3.4 * (1.0 - 0.6 * far), 0.35, 1.9);
		vec3 dry = mix(textureGrad(grass2, p * 0.41, dx * 0.41, dy * 0.41).rgb, textureGrad(grass2, p.yx * 0.11, dx.yx * soft * 0.11, dy.yx * soft * 0.11).rgb, 0.4);
		float worn = clamp((0.80 - m.b) * 2.0 + (mid.g - 0.5) * 1.5 + (big.g - 0.5) * 1.1 + (small.g - 0.5) * 0.5, 0.0, 1.0);
		g *= mix(vec3(0.80, 0.88, 0.75), vec3(1.16, 1.08, 1.0), smoothstep(0.25, 0.75, big.b * 0.6 + mid.r * 0.4));
		g = mix(g, g * vec3(0.62, 0.86, 0.60), smoothstep(0.60, 0.72, mid.b * 0.7 + small.r * 0.3) * 0.8);
		g = mix(g, dry * vec3(0.98, 0.96, 0.86), worn * 0.80);
		g *= 0.93 + 0.14 * smoothstep(0.46, 0.54, abs(fract((p.x * 0.85 + p.y * 0.52) / 5.2) - 0.5) * 2.0);
		float patch_ = smoothstep(0.50, 0.66, mid.r * 0.55 + big.g * 0.25 + small.r * 0.20); g = mix(g, vec3(dot(g, vec3(0.35, 0.55, 0.1))) * vec3(1.42, 1.18, 0.66), patch_ * 0.62);     // Straw where the sun has burnt it
		float lush = smoothstep(0.50, 0.68, mid.g * 0.5 + small.b * 0.3 + big.r * 0.2); g *= mix(vec3(1.0), vec3(0.62, 0.74, 0.55), lush * 0.75);
		g *= 0.72 + 0.56 * small.g;
		c = g; float leafy = smoothstep(0.35, 0.65, m.g + (mid.g - 0.5) * 0.5); if (leafy > 0.0) c = mix(g, textureGrad(leaves, p * 0.37, dx * 0.37, dy * 0.37).rgb * (0.6 + 0.6 * mid.r), leafy);
		n = textureGrad(grass_n, p * 0.5, dx * 0.5, dy * 0.5).rgb;
	}
	// Bare earth, stones and rubber dust along the edge of the track, wider where karts run off
	float strip = 0.0;
	if (!far_away) {
		float wide = 0.45 + 1.1 * smoothstep(0.45, 0.8, mid.b) + 1.7 * smoothstep(0.55, 0.85, big.r * 0.5 + mid.g * 0.5);
		strip = smoothstep(wide + 0.35, wide - 0.25, gap + (small.b - 0.5) * 1.0) * (0.55 + 0.6 * small.g);
		if (strip > 0.0 || paved > 0.001) a = textureGrad(asphalt, p * 0.5, dx * 0.5, dy * 0.5).rgb;
		vec3 soil = mix(vec3(0.150, 0.118, 0.080), vec3(0.27, 0.23, 0.175), a.b) * (0.70 + 0.6 * small.r); soil = mix(soil, vec3(0.045), smoothstep(0.5, 0.0, gap) * 0.45 * small.b);
		c = mix(c, soil, clamp(strip, 0.0, 0.93));
	}
	if (paved > 0.001) {
		vec3 t = mix(vec3(0.075), vec3(0.265, 0.26, 0.25), a.b) * (0.75 + 0.45 * mid.r) * (0.65 + m.b * 0.8) * mix(streets, 1.0, smoothstep(0.02, 0.24, m.b)); t = mix(t, vec3(0.045), smoothstep(0.62, 0.72, small.g * 0.4 + mid.g * 0.6) * 0.5);
		c = mix(c, t * tarmac, paved); r = mix(r, 0.86, paved); n = mix(n, vec3(a.rg, 1.0), paved);
	}
	float gl = dot(c, vec3(0.3, 0.6, 0.1)); c = mix(mix(vec3(gl) * vec3(1.06, 1.0, 0.80), c, 0.86) * vec3(0.72, 0.755, 0.64), c, max(paved, strip * 0.7));
	vec2 b = baked_at(w); sun = b.r; AO = b.g; ALBEDO = c * mix(0.75, 1.0, b.g); ROUGHNESS = r; SPECULAR = mix(0.10, 0.4, paved);
	NORMAL_MAP = n; NORMAL_MAP_DEPTH = mix(1.5, 0.35, far);
	EMISSION = ALBEDO * bounce * (1.0 - sun) * (1.0 - sky_day.y) * (1.0 - 0.8 * sky_day.z);
	if (sky_wet.w > 0.004) {
		float low = clamp(mid.b * 0.8 + (small.r - 0.5) * 0.3 + 0.1, 0.0, 1.0); float hard = max(paved, strip * 0.6); float pool = far_away ? 0.0 : puddle(w, sky_wet.y, low) * hard;
		ALBEDO *= mix(1.0, mix(0.74, 0.50, hard), sky_wet.w) * mix(1.0, 0.7, pool); ROUGHNESS = mix(mix(r, mix(0.72, 0.36, hard), sky_wet.w), 0.05, pool); SPECULAR = mix(SPECULAR, mix(0.22, 0.5, hard), sky_wet.w); NORMAL_MAP_DEPTH *= 1.0 - 0.9 * max(pool, 0.6 * hard * sky_wet.y);
	}
}
#include "res://shaders/lit.gdshaderinc"
