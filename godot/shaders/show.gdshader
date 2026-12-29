shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Puts the drawn race on the screen. Without edge smoothing by the graphics card it looks for hard steps and blurs along them, never across.
uniform float smooth_edges = 0.0;
float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
void fragment() {
	vec3 c = textureLod(TEXTURE, UV, 0.0).rgb;
	if (smooth_edges > 0.5) {
		vec2 p = TEXTURE_PIXEL_SIZE; float a = luma(textureLod(TEXTURE, UV + vec2(-p.x, -p.y), 0.0).rgb), b = luma(textureLod(TEXTURE, UV + vec2(p.x, -p.y), 0.0).rgb), d = luma(textureLod(TEXTURE, UV + vec2(-p.x, p.y), 0.0).rgb), e = luma(textureLod(TEXTURE, UV + p, 0.0).rgb), m = luma(c);
		float lo = min(m, min(min(a, b), min(d, e))), hi = max(m, max(max(a, b), max(d, e)));
		if (hi - lo > max(0.03, hi * 0.10)) {
			vec2 way = vec2(-((a + b) - (d + e)), (a + d) - (b + e)); float ease = max((a + b + d + e) * 0.03125, 0.0078); way = clamp(way / (min(abs(way.x), abs(way.y)) + ease), vec2(-8.0), vec2(8.0)) * p;
			vec3 near = 0.5 * (textureLod(TEXTURE, UV + way * (1.0 / 3.0 - 0.5), 0.0).rgb + textureLod(TEXTURE, UV + way * (2.0 / 3.0 - 0.5), 0.0).rgb);
			vec3 wide = near * 0.5 + 0.25 * (textureLod(TEXTURE, UV - way * 0.5, 0.0).rgb + textureLod(TEXTURE, UV + way * 0.5, 0.0).rgb); float l = luma(wide); c = (l < lo || l > hi) ? near : wide;
		}
	}
	COLOR = vec4(c, 1.0);
}
