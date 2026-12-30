shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Puts the drawn race on the screen: makes it as big as the screen, sharpens it and gives it its look, all in one go. A phone's screen has four times as many pixels as the race is drawn with, so every step over the whole of it costs more than it looks.
#include "res://shaders/grade.gdshaderinc"
uniform sampler2D shine : filter_linear, repeat_disable;      // From shine.gdshader
void fragment() {
	vec3 c = textureLod(TEXTURE, UV, 0.0).rgb; vec2 px = SCREEN_PIXEL_SIZE;
	if (sharp > 0.0) c = crisp(c, textureLod(TEXTURE, UV + vec2(0.0, px.y), 0.0).rgb, textureLod(TEXTURE, UV - vec2(0.0, px.y), 0.0).rgb, textureLod(TEXTURE, UV + vec2(px.x, 0.0), 0.0).rgb, textureLod(TEXTURE, UV - vec2(px.x, 0.0), 0.0).rgb);
	COLOR = vec4(lab(c, cost > 0.5 ? textureLod(shine, UV, 0.0).rgb * 4.0 : vec3(0.0), UV - 0.5), 1.0);
}
