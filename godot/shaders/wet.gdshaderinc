// Water on a surface. Needs day.gdshaderinc.
uniform vec4 pools[12];     // Where it stands: x, z, how wide, and 1. The physics use the same ones (game/weather.gd)
float dice(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
vec3 rings(vec2 p, float n, float pixel) {      // A drop falls into every square now and then and makes a ring: xy. Where it lands a small crown stands up for a moment, from further off a speck: z. pixel: how much of a square one covers
	vec2 at = floor(p); float r = dice(at + n); float t = rain_clock * (0.9 + 0.5 * r) + r * 9.0; float turn = floor(t); t = fract(t); vec2 d = fract(p) - 0.3 - 0.4 * vec2(dice(at + turn), dice(at.yx - turn)); float l = length(d) + 0.001; float falls = step(dice(at + turn + 5.0), sky_wet.z);
	float x = l - t * 0.42; float wide = max(0.035, pixel * 1.1); float crown = smoothstep(wide, 0.0, abs(l - t * 0.55)) * (0.5 + 0.5 * sin(d.x * 90.0 + r * 40.0) * sin(d.y * 90.0)); float splash = mix(crown, smoothstep(wide, 0.0, l) * 0.8, smoothstep(0.05, 0.14, pixel)) * max(1.0 - t * 5.5, 0.0) * min(1.0, 0.14 / wide);
	return vec3(d / l * sin(x * 55.0) * smoothstep(0.09, 0.0, abs(x)) * (1.0 - t), splash) * falls;
}
// How much water stands here, 0 to 1. water: how much there is around here; low: 0 to 1, how deep this spot lies
float puddle(vec3 w, float water, float low) {
	float deep = 0.0; for (int i = 0; i < 12; i++) { vec2 d = w.xz - pools[i].xy; float r = pools[i].z * (0.75 + 0.5 * low); deep = max(deep, pools[i].w * (1.0 - dot(d, d) / max(r * r, 0.01))); }
	return max(smoothstep(0.0, 0.35, deep) * smoothstep(0.30, 0.65, sky_wet.y), smoothstep(0.58, 1.02, low * 0.62 + water * 0.45));
}
