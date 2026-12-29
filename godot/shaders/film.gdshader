shader_type canvas_item;
render_mode unshaded, blend_disabled;
// The looks of the photo screen, for the picture on the screen and for the one that is saved.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform int look = 0;          // 0 as it is, 1 warm, 2 cold, 3 faded, 4 black and white, 5 hard black and white
void fragment() {
	vec3 c = textureLod(screen, SCREEN_UV, 0.0).rgb; float l = dot(c, vec3(0.299, 0.587, 0.114)); vec2 v = UV - 0.5; float edge = dot(v, v);
	if (look == 1) { c = mix(c, vec3(l), 0.10) * vec3(1.10, 1.00, 0.82) + vec3(0.03, 0.012, 0.0) * (1.0 - l); c *= 1.0 - edge * 0.35; }
	else if (look == 2) { c = mix(c, vec3(l), 0.25) * vec3(0.88, 1.00, 1.13) + vec3(0.0, 0.012, 0.035) * (1.0 - l); c *= 1.0 - edge * 0.25; }
	else if (look == 3) { c = mix(c, vec3(l), 0.35); c = c * vec3(0.86, 0.82, 0.76) + vec3(0.095, 0.085, 0.09); }
	else if (look == 4) { c = vec3(mix(l, dot(c, vec3(0.5, 0.4, 0.1)), 0.5)); c *= 1.0 - edge * 0.30; }
	else if (look == 5) { float g = dot(c, vec3(0.6, 0.35, 0.05)); g = clamp((g - 0.5) * 1.5 + 0.48, 0.0, 1.0); c = vec3(g * g * (3.0 - 2.0 * g)) * (1.0 - edge * 0.5); }
	COLOR = vec4(c, 1.0);
}
