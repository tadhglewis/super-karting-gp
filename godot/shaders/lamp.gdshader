shader_type spatial;
render_mode unshaded, shadows_disabled;
// A start light: a lens full of small red lamps. on: 0 or 1
uniform float on = 0.0;
varying vec2 q; varying vec3 n;
void vertex() { q = VERTEX.xz * 5.0; n = NORMAL; }
void fragment() {
	float r = length(q); vec2 g = q * 5.5; g.x += 0.5 * mod(floor(g.y), 2.0); vec2 f = fract(g) - 0.5; float led = smoothstep(0.42, 0.12, length(f)); float rim = smoothstep(0.92, 1.0, r);
	vec3 off = vec3(0.045, 0.010, 0.010) + vec3(0.05, 0.012, 0.012) * led + 0.05 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 lit = mix(vec3(1.5, 0.03, 0.012), vec3(4.2, 0.30, 0.15), led) * (1.15 - 0.45 * r); ALBEDO = mix(mix(off, lit, on), vec3(0.01), rim);
}
