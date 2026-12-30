// The last step for the picture, like the lab for a film: open middle tones, warm light against cool shade, soft whites and a glow round glints.
// Set against photos of sunny kart races (docs/look.md): half their pixels are brighter than 118 of 255, a tenth brighter than 200.
uniform float lift = 0.79;        // Below 1 opens the middle tones
uniform float bite = 0.34;        // How much the curve bends: contrast
uniform float life = 1.16;        // Colour, more for dull colours than for strong ones
uniform float glow = 0.30;
uniform vec3 warm = vec3(1.030, 1.005, 0.965);
uniform vec3 cool = vec3(0.935, 0.990, 1.085);
uniform float sharp = 0.3;        // Brings back edges that were drawn with fewer pixels than the screen has
uniform float cost = 1.0;         // 0 leaves the glow out, for slow machines
// c: the picture here, n, s, e, w: beside it. Only as far as the neighbours go, so that edges get no halo
vec3 crisp(vec3 c, vec3 n, vec3 s, vec3 e, vec3 w) { vec3 lo = min(min(n, s), min(min(e, w), c)), hi = max(max(n, s), max(max(e, w), c)); return clamp(c + (c - (n + s + e + w) * 0.25) * sharp * 1.6, lo * 0.94, hi * 1.05 + 0.002); }
// b: the glow of what is bright around here, v: from the middle of the screen
vec3 lab(vec3 c, vec3 b, vec2 v) {
	c = min(c, 1.0); vec3 g = pow(c, vec3(lift));
	g = mix(g, g * g * (3.0 - 2.0 * g), bite);
	float l = dot(g, vec3(0.21, 0.72, 0.07)); g *= mix(cool, warm, smoothstep(0.12, 0.62, l));
	float top = max(g.r, max(g.g, g.b)); float sat = (top - min(g.r, min(g.g, g.b))) / max(top, 0.001); g = max(mix(vec3(dot(g, vec3(0.21, 0.72, 0.07))), g, 1.0 + (life - 1.0) * (1.4 - sat)), 0.0);
	g += b * glow * vec3(1.0, 0.95, 0.86);
	g = mix(g, 1.0 - exp(-(g - 0.78) / 0.20) * 0.225, step(0.78, g));      // Whites bend instead of breaking off
	return g * (1.0 - dot(v, v) * 0.16);
}
