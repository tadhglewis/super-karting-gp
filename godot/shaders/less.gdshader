shader_type canvas_item;
render_mode unshaded, blend_disabled;
// The picture made smaller, with four looks into it for each point, so that small lights don't flicker
void fragment() { vec2 q = vec2(dFdx(UV.x), dFdy(UV.y)) * 0.25; COLOR = vec4(0.25 * (textureLod(TEXTURE, UV + q, 0.0).rgb + textureLod(TEXTURE, UV - q, 0.0).rgb + textureLod(TEXTURE, UV + vec2(q.x, -q.y), 0.0).rgb + textureLod(TEXTURE, UV + vec2(-q.x, q.y), 0.0).rgb), 1.0); }
