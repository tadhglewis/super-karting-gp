shader_type canvas_item;
render_mode unshaded, blend_disabled;
// The last step over whatever is on the screen already. A race goes through final.gdshader, which does the same in one go: only a photo is put together from more than one picture.
#include "res://shaders/grade.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
void fragment() {
	vec3 c = textureLod(screen, SCREEN_UV, 0.0).rgb; vec2 px = SCREEN_PIXEL_SIZE;
	if (sharp > 0.0) c = crisp(c, textureLod(screen, SCREEN_UV + vec2(0.0, px.y), 0.0).rgb, textureLod(screen, SCREEN_UV - vec2(0.0, px.y), 0.0).rgb, textureLod(screen, SCREEN_UV + vec2(px.x, 0.0), 0.0).rgb, textureLod(screen, SCREEN_UV - vec2(px.x, 0.0), 0.0).rgb);
	vec3 b = vec3(0.0); if (cost > 0.5) for (int i = 3; i < 7; i++) b += max(textureLod(screen, SCREEN_UV, float(i)).rgb - 0.80, 0.0) * 1.25;
	COLOR = vec4(lab(c, b, SCREEN_UV - 0.5), 1.0);
}
