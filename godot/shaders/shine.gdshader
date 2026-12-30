shader_type canvas_item;
render_mode unshaded, blend_disabled;
// What glows around bright spots, for final.gdshader. The picture under it is a quarter of the screen each way, so its steps 1 to 4 are as wide as 3 to 6 of the whole screen.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
void fragment() { vec3 b = vec3(0.0); for (int i = 1; i < 5; i++) b += max(textureLod(screen, SCREEN_UV, float(i)).rgb - 0.80, 0.0) * 1.25; COLOR = vec4(b * 0.25, 1.0); }
