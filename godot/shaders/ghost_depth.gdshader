shader_type spatial;
render_mode unshaded, shadows_disabled, blend_mix, depth_draw_always, cull_back;
void fragment() { ALBEDO = vec3(0.0); ALPHA = 0.0; }
