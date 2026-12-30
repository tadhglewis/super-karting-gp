// Water on a surface. Needs day.gdshaderinc.
uniform vec4 pools[12];     // Where it stands: x, z, and 1 over how wide squared. Air.look sets them, and the physics use the same ones (game/weather.gd). One that is not there lies far away
float dice(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
vec2 rings(vec2 p, float n) {      // A drop falls into every square now and then and makes a ring
	vec2 at = floor(p); float r = dice(at + n); float t = TIME * (0.9 + 0.5 * r) + r * 9.0; float turn = floor(t); t = fract(t); vec2 d = fract(p) - 0.3 - 0.4 * vec2(dice(at + turn), dice(at.yx - turn)); float l = length(d) + 0.001;
	float x = l - t * 0.42; return d / l * sin(x * 55.0) * smoothstep(0.09, 0.0, abs(x)) * (1.0 - t) * step(dice(at + turn + 5.0), sky_wet.z);
}
// How much water stands here, 0 to 1. water: how much there is around here; low: 0 to 1, how deep this spot lies
float puddle(vec3 w, float water, float low) {
	float close = 1e6; for (int i = 0; i < 12; i++) { vec2 d = w.xz - pools[i].xy; close = min(close, dot(d, d) * pools[i].z); } float k = 0.75 + 0.5 * low; float deep = max(1.0 - close / (k * k), 0.0);
	return max(smoothstep(0.0, 0.35, deep) * smoothstep(0.30, 0.65, sky_wet.y), smoothstep(0.58, 1.02, low * 0.62 + water * 0.45));
}
