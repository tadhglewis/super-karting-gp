shader_type spatial;
render_mode unshaded;
// A light panel that shows the flags, made of small lamps
uniform int post = 0;   // The number of the marshal post, shown while nothing happens
uniform int flag = 0;   // 0 off, 1 green, 2 yellow, 3 double yellow, 4 blue, 5 red, 6 slippery, 7 chequered, 8 white, 9 SLOW board
const int DIGIT[10] = int[10](0x7B6F, 0x2C97, 0x73E7, 0x73CF, 0x5BC9, 0x79CF, 0x79EF, 0x7249, 0x7BEF, 0x7BCF);
float digit(int d, vec2 p) { ivec2 q = ivec2(floor(p * vec2(3.0, 5.0))); if (p.x < 0.0 || p.y < 0.0 || q.x > 2 || q.y > 4) return 0.0; return float((DIGIT[d] >> (14 - q.y * 3 - q.x)) & 1); }
void fragment() {
	vec2 u = UV; vec3 c = vec3(0.0); float blink = step(0.5, fract(TIME * 1.6)); 
	if (flag == 1) c = vec3(0.02, 0.95, 0.12); else if (flag == 2) c = vec3(1.0, 0.72, 0.0) * blink; else if (flag == 3) c = vec3(1.0, 0.72, 0.0) * abs(step(0.5, u.x) - blink);
	else if (flag == 4) c = vec3(0.02, 0.12, 1.0) * (0.3 + 0.7 * blink); else if (flag == 5) c = vec3(1.0, 0.02, 0.01); else if (flag == 6) c = mix(vec3(1.0, 0.72, 0.0), vec3(1.0, 0.02, 0.0), step(0.5, fract(u.x * 3.0)));
	else if (flag == 7) c = vec3(mod(floor(u.x * 6.0) + floor(u.y * 5.0), 2.0)); else if (flag == 8) c = vec3(0.9);
	else if (flag == 9) c = vec3(1.0, 0.72, 0.0) * step(0.2, abs(u.x - 0.5) + abs(u.y - 0.5)) * blink;
	else { vec2 p = (u - vec2(0.5, 0.16)) / vec2(0.36, 0.68); c = vec3(1.0, 0.46, 0.03) * 0.42 * (post > 9 ? max(digit(post / 10, (p + vec2(1.12, 0.0))), digit(post % 10, p - vec2(0.12, 0.0))) : digit(post, p + vec2(0.5, 0.0))); }
	vec2 g = fract(u * vec2(32.0, 28.0)) - 0.5; float w = fwidth(u.x) * 32.0; float dots = mix(smoothstep(0.5, 0.25, length(g)) * 1.5, 0.8, clamp(w, 0.0, 1.0));
	ALBEDO = vec3(0.012) + vec3(0.035) * dots + c * dots * 2.2;
}
